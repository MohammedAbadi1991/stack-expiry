# Idle-queue test

Measures how long the two dead-letter alarms take when the first message arrives in a queue that Amazon SQS treats as inactive. SQS stops publishing metrics for a queue that nothing has touched for six hours, and its documentation says metrics can be delayed by up to 15 minutes when such a queue becomes active again.

The test uses its own stack: one queue and two alarms with the same settings as `DeadLetterAlarm` and `NewDeadLetterAlarm` in `template.yaml`. The alarms have no actions, so nothing is notified.

## Run it

1. Deploy the test stack and note the time:

   ```bash
   aws cloudformation deploy --stack-name expiry-cold-queue-test --template-file cold-queue.yaml
   ```

2. Leave the queue alone for at least six hours and ten minutes. Any SQS call on it, even a read of its attributes, makes it active again.

3. Start the runner. It takes the time of the first try, the time to give up, and how many minutes to watch the alarms:

   ```bash
   ACCOUNT=<account-id> ./cold-run.sh "$(date -d '+1 minute' +%s)" "$(date -d '+90 minutes' +%s)" 30
   ```

   It can also be started right after step 1, with a first try six hours and twelve minutes ahead.

4. Delete the stack when you have the result:

   ```bash
   aws cloudformation delete-stack --stack-name expiry-cold-queue-test
   ```

## What the scripts do

- `cold-send.sh` sends one message, and only if the queue is idle. It checks that through CloudWatch: the newest datapoint SQS published for the queue must be at least 12 minutes old. If it is not, it prints `NOT SENT` and exits with code 2. It refuses to send a second message.
- `cold-run.sh` calls `cold-send.sh` once a minute until the message goes out, then reads the state of the two alarms every 13 seconds, and ends with `cold-read.sh`.
- `cold-read.sh` prints the state changes of both alarms from the CloudWatch alarm history, the datapoints since the send, and the calls on the queue that CloudTrail recorded (management events only).

Before the send, the scripts call only CloudFormation and CloudWatch, so they do not make the queue active themselves.

After a send, `cold-send.sh` leaves a file `cold-sent-at.txt` and a folder `cold-send.lock` next to the scripts. Delete both before you run the test again on a new stack.

## Result of the run on November 29, 2026

The log is [`docs/evidence/idle-queue.txt`](../../docs/evidence/idle-queue.txt).

| Event | Time (UTC) |
|---|---|
| Queue created | 12:11:55 |
| Last datapoint SQS published before the send | 18:30 |
| Message sent (start of the call) | 18:42:27 |
| Alarm on arrivals goes to ALARM | 18:45:40, 3 min 13 s after the send |
| Alarm on depth goes to ALARM | 18:45:47, 3 min 20 s after the send |

This is one run, on a queue that had been idle for about 12 minutes. A queue that has been idle for days may behave differently.
