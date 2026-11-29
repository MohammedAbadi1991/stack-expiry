#!/usr/bin/env bash
# Failure test from the Well-Architected review (finding REL-F01):
# a stack whose delete call is refused at expiry. Termination protection makes
# CloudFormation reject DeleteStack, so the scheduled call fails every time.
#
#   ACCOUNT=111122223333 ./examples/refused-delete-test.sh <demo-stack-name> <ttl> <watch-minutes>
#
# Run it from the repository root. It needs the notice inbox: ./examples/inbox.sh setup
# Afterwards, turn termination protection off again and delete the demo stack.
#
# It deploys the demo stack with a ttl tag, turns on termination protection, then
# prints what exists every 30 seconds: the stack, its schedules, the notices that
# arrived, and (if stack-expiry has one) the dead-letter queue and the alarm.
set -euo pipefail
export MSYS_NO_PATHCONV=1

EXPIRY_STACK="${STACK_EXPIRY_STACK:-stack-expiry}"
DEMO="${1:-expiry-refused-demo}"
TTL="${2:-3m}"
MINUTES="${3:-15}"
TEMPLATE="${DEMO_TEMPLATE:-examples/demo-stack.yaml}"

: "${ACCOUNT:?Set ACCOUNT to the 12-digit AWS account ID stack-expiry is deployed in}"
ACTUAL=$(aws sts get-caller-identity --query Account --output text)
[ "$ACTUAL" = "$ACCOUNT" ] || { echo "Credentials belong to account $ACTUAL, expected $ACCOUNT." >&2; exit 1; }

now() { date -u +%H:%M:%S; }
inbox_url=$(aws sqs get-queue-url --queue-name "$EXPIRY_STACK-inbox" --query QueueUrl --output text)
dlq_url=$(aws cloudformation describe-stacks --stack-name "$EXPIRY_STACK" \
  --query "Stacks[0].Outputs[?OutputKey=='DeadLetterQueueUrl'].OutputValue" --output text)
alarm=$(aws cloudformation describe-stacks --stack-name "$EXPIRY_STACK" \
  --query "Stacks[0].Outputs[?OutputKey=='DeadLetterAlarm'].OutputValue" --output text)

if [ "${SKIP_DEPLOY:-0}" != "1" ]; then
echo "$(now) deploying $DEMO with ttl=$TTL"
aws cloudformation deploy --stack-name "$DEMO" --template-file "$TEMPLATE" \
  --capabilities CAPABILITY_IAM --tags "ttl=$TTL" > /dev/null
aws cloudformation update-termination-protection --enable-termination-protection --stack-name "$DEMO" > /dev/null
echo "$(now) $DEMO is deployed and termination protection is ON"
fi

end=$(( $(date +%s) + MINUTES * 60 ))
while [ "$(date +%s)" -lt "$end" ]; do
  status=$(aws cloudformation describe-stacks --stack-name "$DEMO" --query "Stacks[0].StackStatus" --output text 2>/dev/null || echo GONE)
  schedules=$(aws scheduler list-schedules --group-name "$EXPIRY_STACK" --query "Schedules[].Name" --output text | tr '\t' ' ')
  line="$(now) stack=$status schedules=[${schedules:-none}]"
  if [ -n "$dlq_url" ] && [ "$dlq_url" != "None" ]; then
    depth=$(aws sqs get-queue-attributes --queue-url "$dlq_url" --attribute-names ApproximateNumberOfMessages --query Attributes.ApproximateNumberOfMessages --output text)
    state=$(aws cloudwatch describe-alarms --alarm-names "$alarm" --query "MetricAlarms[0].StateValue" --output text)
    line="$line dead-letter-queue=$depth alarm=$state"
  else
    line="$line dead-letter-queue=(none in this version)"
  fi
  echo "$line"
  # Print notices as they arrive, once each.
  aws sqs receive-message --queue-url "$inbox_url" --max-number-of-messages 10 --wait-time-seconds 1 \
    --query "Messages[].[ReceiptHandle,Body]" --output text 2>/dev/null | { grep -v "^None" || true; } | while IFS=$'\t' read -r handle body; do
      [ -n "$handle" ] || continue
      echo "$(now) NOTICE: $(echo "$body" | cut -c1-260)"
      aws sqs delete-message --queue-url "$inbox_url" --receipt-handle "$handle"
    done
  sleep 28
done
echo "$(now) finished watching. Stack $DEMO is $(aws cloudformation describe-stacks --stack-name "$DEMO" --query "Stacks[0].StackStatus" --output text 2>/dev/null || echo GONE)."
