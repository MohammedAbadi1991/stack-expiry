# Raw test logs

The output of the test scripts, as printed, for the runs the README and the reviews refer to. All runs: November 29, 2026, US East (N. Virginia). Times are UTC.

| File | Script | Version under test | What it shows |
|---|---|---|---|
| `refused-delete-before.txt` | `examples/refused-delete-test.sh` | before the dead-letter queue (commit `63abe3d`) | The delete is refused at 10:14:45. The schedule is gone seven seconds later, and no notice arrives in the next fifteen minutes. |
| `refused-delete-after.txt` | `examples/refused-delete-test.sh` | with the dead-letter queue and its alarm | The delete is refused at 10:44:49. The queue holds the failed call, the alarm goes to ALARM, and the notice is printed at 10:47:29. After a purge the alarm returns to OK. |
| `two-refused-deletes-before.txt` | `examples/two-refused-deletes-test.sh` | with the dead-letter queue and one alarm | Two deletes are refused, at 12:12:41 and 12:18:41. The first produces a notice at 12:16:42. The second produces none. |
| `two-refused-deletes-after.txt` | `examples/two-refused-deletes-test.sh` | with the second alarm | Two deletes are refused, at 12:35:33 and 12:41:32. The first produces two notices (12:39:10 and 12:39:42), the second produces its own (12:44:10). |
| `idle-queue.txt` | `examples/idle-queue-test/cold-run.sh` | a copy of the queue and its two alarms, without actions | The queue is created at 12:11:55 and then left alone. SQS publishes its metrics every minute until 18:30 and then stops. One message is sent at 18:42:27. The alarm on arrivals goes to ALARM at 18:45:40 and the alarm on depth at 18:45:47. |

Notes:

- In the two `refused-delete` logs, the time at the start of a `NOTICE` line is when the polling loop printed it. In the two `two-refused-deletes` logs, a `NOTICE` line also gives the time SNS delivered the notice to the inbox queue, and that is the time to go by: one read of the inbox does not always return every waiting message, so a notice can be printed a minute or two after it was delivered.
- `refused-delete-after.txt` is from the first run with the queue. The alarm description at that point still said "even after retrying". That was wrong, because Scheduler did not retry, and the text was corrected before the change was merged.
- In `idle-queue.txt`, the first two lines are from an earlier runner script that was replaced before it sent anything; it is not in this repository. The `NOT SENT` lines are tries that `cold-send.sh` refused because SQS was still publishing metrics for the queue.
- The `refused-delete` test was repeated later the same day for the video, on each version. The outcome was the same and the timing differed: the alarm fired 3 min 41 s after the expiry, against 2 min 34 s in the run logged here. Those logs are not here.
