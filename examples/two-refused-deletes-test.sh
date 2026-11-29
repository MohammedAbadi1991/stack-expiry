#!/usr/bin/env bash
# Second-failure test: two stacks whose delete calls are refused a few minutes apart.
#
# The first refused delete puts a message in the dead-letter queue, and the alarm on
# the queue's depth goes to ALARM. That alarm stays in ALARM until someone empties
# the queue. This test shows whether the second refused delete, which arrives while
# the first is still unhandled, sends a notice of its own.
#
#   ACCOUNT=111122223333 ./examples/two-refused-deletes-test.sh <name-prefix> <ttl-a> <ttl-b> <watch-minutes>
#
# Run it from the repository root. It needs the notice inbox: ./examples/inbox.sh setup
# Afterwards: ./examples/dead-letters.sh purge, then turn termination protection off
# on <name-prefix>-a and <name-prefix>-b and delete both stacks.
set -euo pipefail
export MSYS_NO_PATHCONV=1

EXPIRY_STACK="${STACK_EXPIRY_STACK:-stack-expiry}"
PREFIX="${1:-expiry-second}"
TTL_A="${2:-3m}"
TTL_B="${3:-9m}"
MINUTES="${4:-17}"
TEMPLATE="${DEMO_TEMPLATE:-examples/demo-stack.yaml}"

# aws.exe on Windows ends each line with CR LF, so strip the CR.
text() { aws "$@" --output text | tr -d '\r'; }
now() { date -u +%H:%M:%S; }
clock() { date -u -d "@$1" +%H:%M:%S 2>/dev/null || date -u -r "$1" +%H:%M:%S; }
output() {
  text cloudformation describe-stacks --stack-name "$EXPIRY_STACK" \
    --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue"
}
status_of() {
  text cloudformation describe-stacks --stack-name "$1" --query "Stacks[0].StackStatus" 2>/dev/null || echo GONE
}
state_of() {
  if [ -n "$1" ] && [ "$1" != "None" ]; then
    text cloudwatch describe-alarms --alarm-names "$1" --query "MetricAlarms[0].StateValue"
  else
    echo "(none in this version)"
  fi
}

: "${ACCOUNT:?Set ACCOUNT to the 12-digit AWS account ID stack-expiry is deployed in}"
ACTUAL=$(text sts get-caller-identity --query Account)
[ "$ACTUAL" = "$ACCOUNT" ] || { echo "Credentials belong to account $ACTUAL, expected $ACCOUNT." >&2; exit 1; }

inbox_url=$(text sqs get-queue-url --queue-name "$EXPIRY_STACK-inbox" --query QueueUrl)
dlq_url=$(output DeadLetterQueueUrl)
depth_alarm=$(output DeadLetterAlarm)
new_alarm=$(output NewDeadLetterAlarm)
started=$(date -u +%Y-%m-%dT%H:%M:%SZ)

echo "$(now) deploying $PREFIX-a with ttl=$TTL_A and $PREFIX-b with ttl=$TTL_B"
pids=()
aws cloudformation deploy --stack-name "$PREFIX-a" --template-file "$TEMPLATE" \
  --capabilities CAPABILITY_IAM --tags "ttl=$TTL_A" > /dev/null &
pids+=($!)
aws cloudformation deploy --stack-name "$PREFIX-b" --template-file "$TEMPLATE" \
  --capabilities CAPABILITY_IAM --tags "ttl=$TTL_B" > /dev/null &
pids+=($!)
for pid in "${pids[@]}"; do wait "$pid"; done
for s in a b; do
  aws cloudformation update-termination-protection --enable-termination-protection \
    --stack-name "$PREFIX-$s" > /dev/null
done
echo "$(now) both stacks are deployed and termination protection is ON"

end=$(( $(date +%s) + MINUTES * 60 ))
while [ "$(date +%s)" -lt "$end" ]; do
  expire=$(text scheduler list-schedules --group-name "$EXPIRY_STACK" --name-prefix expire- \
    --query "length(Schedules)")
  depth=$(text sqs get-queue-attributes --queue-url "$dlq_url" --attribute-names ApproximateNumberOfMessages \
    --query Attributes.ApproximateNumberOfMessages)
  echo "$(now) a=$(status_of "$PREFIX-a") b=$(status_of "$PREFIX-b") expire-schedules=$expire" \
    "dead-letter-queue=$depth depth-alarm=$(state_of "$depth_alarm") new-letter-alarm=$(state_of "$new_alarm")"
  # Print notices as they arrive, once each, with the time SNS delivered them.
  text sqs receive-message --queue-url "$inbox_url" --max-number-of-messages 10 --wait-time-seconds 1 \
    --attribute-names SentTimestamp --query "Messages[].[ReceiptHandle,Attributes.SentTimestamp,Body]" 2>/dev/null \
    | { grep -v "^None" || true; } | while IFS=$'\t' read -r handle sent body; do
      [ -n "$handle" ] || continue
      echo "$(now) NOTICE delivered $(clock $((sent / 1000))): $(echo "$body" | cut -c1-170)"
      aws sqs delete-message --queue-url "$inbox_url" --receipt-handle "$handle"
    done || true
  sleep 26
done

echo "$(now) finished watching. $PREFIX-a is $(status_of "$PREFIX-a"), $PREFIX-b is $(status_of "$PREFIX-b")."
echo "Failed calls stored in the dead-letter queue since $started:"
text cloudwatch get-metric-statistics --namespace AWS/SQS --metric-name NumberOfMessagesSent \
  --dimensions "Name=QueueName,Value=${dlq_url##*/}" --start-time "$started" \
  --end-time "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --period 60 --statistics Sum \
  --query "sort_by(Datapoints,&Timestamp)[?Sum > \`0\`].[Timestamp,Sum]" | sed "s/^/  /"
for alarm in "$depth_alarm" "$new_alarm"; do
  [ -n "$alarm" ] && [ "$alarm" != "None" ] || continue
  echo "State changes of $alarm since $started:"
  text cloudwatch describe-alarm-history --alarm-name "$alarm" --history-item-type StateUpdate \
    --start-date "$started" --query "reverse(AlarmHistoryItems)[].[Timestamp,HistorySummary]" | sed "s/^/  /"
done
