#!/usr/bin/env bash
# Cold-queue test, runner. From a start time it tries cold-send.sh once a minute until
# SQS has stopped publishing metrics for the queue (the queue is idle) and the one
# message goes out. Then it watches the two alarms through CloudWatch only and ends with
# cold-read.sh. If this process is stopped, the two steps can still be run by hand: the
# alarm history stays in CloudWatch.
#
#   ACCOUNT=<account-id> ./cold-run.sh <first-try-epoch> <give-up-epoch> <watch-minutes>
set -uo pipefail
export MSYS_NO_PATHCONV=1
export TZ=UTC
STACK="expiry-cold-queue-test"
HERE=$(cd "$(dirname "$0")" && pwd)
MARK="$HERE/cold-sent-at.txt"
FIRST="${1:?epoch seconds of the first try}"
GIVE_UP="${2:?epoch seconds after which no more tries are made}"
MINUTES="${3:-30}"
: "${ACCOUNT:?Set ACCOUNT}"
now() { date -u +%H:%M:%S; }
text() { aws "$@" --output text | tr -d '\r'; }

echo "$(now) runner started; first try at $(date -u -d "@$FIRST" +%H:%M:%S) UTC"
while [ "$(date +%s)" -lt "$FIRST" ]; do sleep 20; done
tries=0
while [ ! -f "$MARK" ]; do
  tries=$((tries + 1))
  out=$(/usr/bin/bash "$HERE/cold-send.sh" 2>&1); rc=$?
  if [ "$rc" -eq 0 ]; then printf '%s\n' "$out"; break; fi
  if [ "$rc" -ne 2 ]; then
    printf '%s\n' "$out"
    echo "$(now) cold-send.sh stopped with an error (exit $rc); no more tries."
    exit 1
  fi
  printf '%s\n' "$out" | tail -1
  if [ "$(date +%s)" -ge "$GIVE_UP" ]; then
    echo "$(now) gave up after $tries tries: the queue was still active."
    exit 1
  fi
  sleep 60
done

output() { text cloudformation describe-stacks --stack-name "$STACK" --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue"; }
depth_alarm=$(output DepthAlarm)
new_alarm=$(output NewMessageAlarm)
state() { text cloudwatch describe-alarms --alarm-names "$1" --query "MetricAlarms[0].StateValue"; }
previous=""; depth_fired=0; new_fired=0; new_back=0
end=$(( $(date +%s) + MINUTES * 60 ))
while [ "$(date +%s)" -lt "$end" ]; do
  d=$(state "$depth_alarm"); n=$(state "$new_alarm")
  current="depth-alarm=$d new-message-alarm=$n"
  if [ "$current" != "$previous" ]; then echo "$(now) $current"; previous="$current"; fi
  [ "$d" = "ALARM" ] && depth_fired=1
  [ "$n" = "ALARM" ] && new_fired=1
  [ "$new_fired" -eq 1 ] && [ "$n" = "OK" ] && new_back=1
  # Both alarms fired and the new-message alarm is back to OK: nothing more to wait for.
  [ "$depth_fired" -eq 1 ] && [ "$new_back" -eq 1 ] && break
  sleep 13
done
echo "$(now) finished watching (depth alarm fired: $depth_fired, new-message alarm fired: $new_fired)."
sleep 45   # give the alarm history and the last datapoints time to appear
/usr/bin/bash "$HERE/cold-read.sh" 2>&1
