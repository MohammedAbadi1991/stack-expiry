#!/usr/bin/env bash
# Cold-queue test, step 2 of 2: read what the two alarms did after cold-send.sh sent its
# one message. Everything comes from CloudWatch and CloudTrail. No SQS call is made.
# It can be run more than once.
#
#   ACCOUNT=<account-id> ./cold-read.sh
set -euo pipefail
export MSYS_NO_PATHCONV=1
export TZ=UTC   # so that the AWS CLI prints CloudWatch timestamps in UTC
STACK="expiry-cold-queue-test"
HERE=$(cd "$(dirname "$0")" && pwd)
MARK="$HERE/cold-sent-at.txt"

text() { aws "$@" --output text | tr -d '\r'; }
now() { date -u +%H:%M:%S; }
: "${ACCOUNT:?Set ACCOUNT}"
actual=$(text sts get-caller-identity --query Account)
[ "$actual" = "$ACCOUNT" ] || { echo "$(now) Credentials belong to account $actual, expected $ACCOUNT." >&2; exit 1; }
[ -f "$MARK" ] || { echo "$(now) No message has been sent yet (no $MARK)." >&2; exit 1; }
sent_at=$(tr -d '\r\n' < "$MARK")

output() { text cloudformation describe-stacks --stack-name "$STACK" --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue"; }
queue_name=$(output QueueName)
depth_alarm=$(output DepthAlarm)
new_alarm=$(output NewMessageAlarm)
created=$(text cloudformation describe-stacks --stack-name "$STACK" --query "Stacks[0].CreationTime")
end=$(date -u +%Y-%m-%dT%H:%M:%SZ)
elapsed=$(( $(date +%s) - $(date -u -d "$sent_at" +%s) ))

state() { text cloudwatch describe-alarms --alarm-names "$1" --query "MetricAlarms[0].StateValue"; }
points() { # metric, statistic, start time
  text cloudwatch get-metric-statistics --namespace AWS/SQS --metric-name "$1" \
    --dimensions "Name=QueueName,Value=$queue_name" --start-time "$3" --end-time "$end" \
    --period 60 --statistics "$2" --query "sort_by(Datapoints,&Timestamp)[].[Timestamp,$2]"
}

echo "$(now) reading $((elapsed / 60)) min $((elapsed % 60)) s after the send. Message sent at $sent_at."
echo "$(now) now: depth-alarm=$(state "$depth_alarm") new-message-alarm=$(state "$new_alarm")"
for alarm in "$depth_alarm" "$new_alarm"; do
  echo "State changes of $alarm since the send:"
  text cloudwatch describe-alarm-history --alarm-name "$alarm" --history-item-type StateUpdate \
    --start-date "$sent_at" --query "reverse(AlarmHistoryItems)[].[Timestamp,HistorySummary]" | sed "s/^/  /"
done
echo "NumberOfMessagesSent datapoints (Sum) since the send:"
points NumberOfMessagesSent Sum "$sent_at" | sed "s/^/  /"
echo "ApproximateNumberOfMessagesVisible datapoints (Maximum) since the send:"
points ApproximateNumberOfMessagesVisible Maximum "$sent_at" | sed "s/^/  /"
echo "Calls on the queue recorded by CloudTrail (management events) since the stack was created:"
text cloudtrail lookup-events --lookup-attributes AttributeKey=EventSource,AttributeValue=sqs.amazonaws.com \
  --start-time "$created" --end-time "$end" \
  --query "reverse(Events[?contains(CloudTrailEvent, '$queue_name')])[].[EventTime,EventName]" | sed "s/^/  /"
