# stack-expiry

Tag a CloudFormation stack with `ttl=2h` and it deletes itself two hours later.

```bash
aws cloudformation deploy --stack-name my-experiment --template-file app.yaml --tags ttl=2h
```

That is the whole interface. It works the same for anything that deploys through CloudFormation: `sam deploy --tags ttl=2h`, `cdk deploy --tags ttl=2h`, or the console.

stack-expiry is one CloudFormation template with no Lambda functions, no containers, no build step and no pipeline. You deploy it once per account and Region.

## Why

Sandbox and demo stacks are easy to create and easy to forget. A NAT gateway or a database left running over a weekend costs more than the experiment was worth. Cleanup scripts that run on a timer have to guess which stacks are safe to remove. Here the person who creates the stack says how long it should live, at the moment they create it.

## Install

```bash
aws cloudformation deploy \
  --stack-name stack-expiry \
  --template-file template.yaml \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides NotifyEmail=you@example.com
```

| Parameter | Default | Meaning |
|---|---|---|
| `TagKey` | `ttl` | The stack tag that holds the time to live. |
| `WarnMinutes` | `15` | A warning is sent this many minutes before deletion. |
| `NotifyEmail` | empty | Optional email subscription to the notification topic. |
| `DeletionPolicyArn` | `AdministratorAccess` | Managed policy for the role CloudFormation uses to delete expired stacks. |

## Use

| Tag value | Meaning |
|---|---|
| `ttl=30m` | 30 minutes |
| `ttl=2h` | 2 hours |
| `ttl=3d` | 3 days |

The value is a number from 1 to 9999 followed by `m`, `h` or `d`.

- **Renew:** every successful deploy of the stack restarts the timer. Deploy again with `ttl=8h` to change it.
- **Cancel:** deploy the stack without the tag. The schedule is removed.
- **Keep for good:** turn on termination protection, or remove the tag.
- **Try it:** `aws cloudformation deploy --stack-name demo --template-file examples/demo-stack.yaml --capabilities CAPABILITY_IAM --tags ttl=5m`

You get a message on the SNS topic when an expiry is set, a warning before deletion, a notice when a tag value is not valid, and a notice when a delete fails (for example, a bucket that is not empty). If the delete call itself is refused, an alarm tells the same topic. See [When a stack is not deleted](#when-a-stack-is-not-deleted).

No email handy? `./examples/inbox.sh setup` subscribes a queue to the topic, and `./examples/inbox.sh` prints the notices received so far.

## How it works

```mermaid
flowchart LR
  CFN[CloudFormation<br/>stack status change] --> EB[EventBridge rule]
  EB --> SFN[Step Functions<br/>JSONata state machine]
  SFN -->|describeStacks| CFN
  SFN -->|createSchedule| SCH[EventBridge Scheduler<br/>one-time schedule]
  SFN --> SNS[SNS topic]
  SCH -->|at expiry: deleteStack| CFN
  SCH -->|before expiry: publish| SNS
  SCH -.->|a call that fails| DLQ[SQS dead-letter queue]
  EB -.->|an event that cannot start it| DLQ
  DLQ --> ALARM[CloudWatch alarms]
  ALARM --> SNS
```

1. CloudFormation sends a status change event to the default EventBridge bus whenever a stack operation finishes. A rule matches `CREATE_COMPLETE`, `UPDATE_COMPLETE`, `DELETE_COMPLETE` and `DELETE_FAILED`.
2. The rule starts a Step Functions state machine. It calls `DescribeStacks` to read the stack's tags. The event itself does not carry them.
3. A JSONata expression parses the tag value and computes the expiry time. No Lambda function is involved.
4. The state machine creates two one-time schedules in EventBridge Scheduler. One calls `cloudformation:DeleteStack` directly through Scheduler's universal target. The other publishes the warning to SNS.
5. Schedules delete themselves after they run. If you delete the stack yourself, or remove the tag, the state machine removes them.

To try the tag parsing on its own, without deploying anything, run one state through the `TestState` API. Change the `ttl` value in the file's `input` to test other values:

```bash
aws stepfunctions test-state --cli-input-json file://examples/test-state.json --query output
```

Nested stacks inherit their parent's tags. The state machine ignores them and schedules only the root stack.

## When a stack is not deleted

There are two ways a delete can fail, and each one produces a notice.

- **CloudFormation accepts the delete and a resource blocks it**, for example a bucket that is not empty. The stack goes to `DELETE_FAILED` and the state machine publishes a "Delete failed" notice.
- **The delete call itself is refused**, for example because termination protection is on or an IAM change removed a permission. EventBridge Scheduler does not retry an error like that. The failed call is kept in an SQS dead-letter queue with the error, and two CloudWatch alarms on that queue notify the topic: one when the queue holds a message, and one each time a new message arrives. The same queue catches a warning that could not be published and a stack event that could not start the state machine.

To see which stack it was and why (the helper needs Node.js to format the message):

```bash
./examples/dead-letters.sh
```

```
1 message(s) in the dead-letter queue
2026-11-29T10:45:12Z DeleteStack refused after 0 retries
  stack: arn:aws:cloudformation:us-east-1:111122223333:stack/expiry-refused-after/50cc20c0-ebe1-11f1-9e20-0afff2184917
  error: ValidationError: Stack [arn:aws:cloudformation:us-east-1:111122223333:stack/expiry-refused-after/50cc20c0-ebe1-11f1-9e20-0afff2184917] cannot be deleted while TerminationProtection is enabled
```

Fix the cause, delete or redeploy the stack, then run `./examples/dead-letters.sh purge`. The first alarm stays in ALARM while anything is waiting and returns to OK when the queue is empty.

**How long the notice takes.** In four tests on November 29, 2026, the first notice arrived between two and a half and four minutes after the expiry time (the alarm fired 2 min 34 s after the expiry at best and 4 min 1 s at worst). The alarms evaluate once a minute on one-minute metrics, so the wait varies. Before this queue existed, the same failure left the stack running with no notice at all. `./examples/refused-delete-test.sh` repeats that test.

In all of those tests the queue was already in use, because the test script reads it every half minute. Amazon SQS stops sending metrics for a queue that nothing has touched for six hours, and [its documentation](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/monitoring-using-cloudwatch.html) says metrics can be delayed by up to 15 minutes when such a queue becomes active again. So the first notice after a long quiet period can take longer than four minutes.

I tested that case once, on the same day. I left a copy of the queue and its two alarms untouched for six and a half hours, and sent one message about 12 minutes after SQS had stopped publishing the queue's metrics. The alarms went into ALARM 3 min 13 s and 3 min 20 s after the send, inside the range of the four tests above. So this idle queue was no slower, but it is one run on a queue that had only just gone idle, and I still treat the documented 15 minutes as the worst case. [`examples/idle-queue-test`](examples/idle-queue-test) repeats that test, and the log of the run is [`docs/evidence/idle-queue.txt`](docs/evidence/idle-queue.txt).

**More than one failure.** The first alarm stays in ALARM until the queue is emptied, and CloudWatch runs an alarm's actions only when its state changes. On its own it would announce the first failed call and stay silent about every later one. The second alarm counts arrivals, so a failure that happens while an earlier one is still waiting sends its own notice. In a test with two refused deletes six minutes apart, the second notice arrived 2 minutes 38 seconds after the second expiry. With only the first alarm, the same test produced no second notice in the eight and a half minutes it was watched. `./examples/two-refused-deletes-test.sh` repeats that test.

Two things to expect from the pair of alarms:

- The first failure after a quiet period sends two notices, one from each alarm. In the test they were 32 seconds apart.
- Failed calls that arrive in the same minute or in consecutive minutes can share one notice. `./examples/dead-letters.sh` always lists every call that is waiting.

This came out of two reviews with the [Well-Architected Review skill](https://github.com/aws/agent-toolkit-for-aws/tree/main/skills/core-skills/aws-well-architected-review) of the Agent Toolkit for AWS. The first one (finding REL-F01, best practice REL05-BP04) led to the queue and the first alarm. A second run on the fixed code rated REL05-BP04 as Implemented and pointed out that one waiting dead letter hides the next (its finding F02), which led to the second alarm. Both reports, including the findings that are still open, are in `docs/`: [the first](docs/well-architected-review-2026-11-29.md) and [the second](docs/well-architected-review-2026-11-29-second-run.md).

## Safety

- The Scheduler role can call `DeleteStack` only on stacks that carry the tag. The IAM policy has a condition on `aws:ResourceTag/ttl`, so if the tag is removed, IAM refuses the delete even if a schedule still exists.
- The role that deletes resources can be assumed only by the CloudFormation service, and only the Scheduler role may pass it.
- `DeletionPolicyArn` defaults to `AdministratorAccess` because a stack can contain any resource type. If your temporary stacks use a known set of services, pass a narrower policy.
- A stack without the tag is never touched.

## Limits

- Times are relative to the last successful deploy, not to the first creation.
- If termination protection is on, the delete is refused and the stack stays. You get the warning beforehand and an alarm notice a few minutes after the expiry time. Nothing tries the delete again.
- Notices go to the SNS topic. With no subscriber, nobody is told. Pass `NotifyEmail` or subscribe something else.
- Only stack operations trigger a re-read of the tag. Changing the tag is itself a stack update, so this is normally invisible.
- Deploy once in each Region where you want it.

## Cost

Each stack operation uses about nine Step Functions state transitions and at most two Scheduler invocations. For a typical sandbox account this stays inside the free tier. Without the free tier, a thousand stack deploys cost about 25 cents.

The dead-letter queue costs nothing while it is empty. Its two alarms are standard CloudWatch alarms, $0.10 a month each outside the free tier.

## Remove

```bash
aws cloudformation delete-stack --stack-name stack-expiry
```

Pending schedules are deleted with the schedule group, so nothing is deleted after you remove it.

## License

MIT
