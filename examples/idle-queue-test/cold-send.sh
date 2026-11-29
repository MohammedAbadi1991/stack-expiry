#!/usr/bin/env bash
# Cold-queue test, step 1 of 2: send ONE message to a queue that nothing has touched
# since it was created. Step 2 (cold-read.sh) reads from CloudWatch what the two alarms
# did. cold-run.sh runs both steps in order; they are separate files so that each can
# also be run by hand.
#
# Before sending, the script checks that the queue is really idle: SQS stops publishing
# metrics for a queue it treats as inactive, so the newest datapoint must be old. This
# check and everything else here except the one send go through CloudFormation and
# CloudWatch, not SQS, so they do not make the queue active.
#
#   ACCOUNT=<account-id> ./cold-send.sh
set -euo pipefail
export MSYS_NO_PATHCONV=1
export TZ=UTC   # so that the AWS CLI prints CloudWatch timestamps in UTC
STACK="expiry-cold-queue-test"
HERE=$(cd "$(dirname "$0")" && pwd)
MARK="$HERE/cold-sent-at.txt"
MIN_AGE_SECONDS=$((6 * 3600 + 600))   # six hours since the stack was created, plus ten minutes
MIN_QUIET_SECONDS=$((12 * 60))        # the newest metric datapoint must be at least this old

text() { aws "$@" --output text | tr -d '\r'; }
now() { date -u +%H:%M:%S; }
: "${ACCOUNT:?Set ACCOUNT}"
actual=$(text sts get-caller-identity --query Account)
[ "$actual" = "$ACCOUNT" ] || { echo "$(now) Credentials belong to account $actual, expected $ACCOUNT." >&2; exit 1; }
[ ! -f "$MARK" ] || { echo "$(now) A message was already sent at $(cat "$MARK"); not sending another." >&2; exit 1; }

output() { text cloudformation describe-stacks --stack-name "$STACK" --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue"; }
queue_url=$(output QueueUrl)
queue_name=$(output QueueName)
depth_alarm=$(output DepthAlarm)
new_alarm=$(output NewMessageAlarm)
created=$(text cloudformation describe-stacks --stack-name "$STACK" --query "Stacks[0].CreationTime")
age=$(( $(date +%s) - $(date -u -d "$created" +%s) ))
[ "$age" -ge "$MIN_AGE_SECONDS" ] || { echo "$(now) The stack is only $((age / 60)) minutes old; too early to send." >&2; exit 1; }

state() { text cloudwatch describe-alarms --alarm-names "$1" --query "MetricAlarms[0].StateValue"; }
stat() { # metric, statistic, JMESPath query: datapoints from the creation of the stack until now
  text cloudwatch get-metric-statistics --namespace AWS/SQS --metric-name "$1" \
    --dimensions "Name=QueueName,Value=$queue_name" --start-time "$created" \
    --end-time "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --period 60 --statistics "$2" --query "$3"
}
count=$(stat ApproximateNumberOfMessagesVisible Maximum "length(Datapoints)")
newest=$(stat ApproximateNumberOfMessagesVisible Maximum "sort_by(Datapoints,&Timestamp)[-1].Timestamp")
sent_count=$(stat NumberOfMessagesSent Sum "length(Datapoints)")
sent_newest=$(stat NumberOfMessagesSent Sum "sort_by(Datapoints,&Timestamp)[-1].Timestamp")
echo "$(now) stack created $created, $((age / 60)) minutes ago"
echo "$(now) before sending: depth-alarm=$(state "$depth_alarm") new-message-alarm=$(state "$new_alarm")"
echo "$(now) datapoints since the stack was created: depth=$count (newest $newest) sent=$sent_count (newest $sent_newest)"
for stamp in "$newest" "$sent_newest"; do
  case "$stamp" in None|"") continue ;; esac
  quiet=$(( $(date +%s) - $(date -u -d "$stamp" +%s) ))
  if [ "$quiet" -lt "$MIN_QUIET_SECONDS" ]; then
    echo "$(now) NOT SENT: the newest datapoint ($stamp) is only $((quiet / 60)) minutes old, so SQS still treats the queue as active."
    exit 2
  fi
done

# Only one sender may get past this line (mkdir either creates the directory or fails).
mkdir "$HERE/cold-send.lock" 2>/dev/null || { echo "$(now) Another send is in progress or done; not sending." >&2; exit 1; }
sent_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)
before=$(date -u +%H:%M:%S.%3N)
if ! aws sqs send-message --queue-url "$queue_url" --message-body '{"test":"cold queue"}' > /dev/null; then
  rmdir "$HERE/cold-send.lock"
  echo "$(now) The send call failed with an error; nothing was sent." >&2
  exit 1
fi
after=$(date -u +%H:%M:%S.%3N)
echo "$sent_at" > "$MARK"
echo "$(now) message sent (the call started at $before and returned at $after UTC)"
