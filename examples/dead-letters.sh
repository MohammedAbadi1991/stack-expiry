#!/usr/bin/env bash
# Show the calls stack-expiry could not deliver, with the reason for each.
#   ./examples/dead-letters.sh          print what is in the dead-letter queue
#   ./examples/dead-letters.sh purge    empty the queue after you have dealt with it
#
# A scheduled DeleteStack that was refused shows the stack and the error, for example:
#   2026-11-29T10:45:12Z DeleteStack refused after 0 retries
#     stack: arn:aws:cloudformation:us-east-1:111122223333:stack/demo/50cc20c0-...
#     error: ValidationError: Stack [arn:...:stack/demo/50cc20c0-...] cannot be deleted while TerminationProtection is enabled
# (Scheduler does not retry an error like this one, so the call fails once and is kept here.)
set -euo pipefail
export MSYS_NO_PATHCONV=1 # Git Bash on Windows would otherwise rewrite the queue URL
STACK="${STACK_EXPIRY_STACK:-stack-expiry}"

url=$(aws cloudformation describe-stacks --stack-name "$STACK" \
  --query "Stacks[0].Outputs[?OutputKey=='DeadLetterQueueUrl'].OutputValue" --output text)

if [ "${1:-}" = "purge" ]; then
  aws sqs purge-queue --queue-url "$url"
  echo "purged $url"
  exit 0
fi

count=$(aws sqs get-queue-attributes --queue-url "$url" --attribute-names ApproximateNumberOfMessages \
  --query Attributes.ApproximateNumberOfMessages --output text)
echo "$count message(s) in the dead-letter queue"
[ "$count" = "0" ] && exit 0

# Reading does not delete: the messages become visible again after 5 seconds.
aws sqs receive-message --queue-url "$url" --max-number-of-messages 10 --wait-time-seconds 2 \
  --visibility-timeout 5 --message-attribute-names All --attribute-names SentTimestamp \
  --output json | node -e '
    let raw = "";
    process.stdin.on("data", (c) => (raw += c)).on("end", () => {
      for (const m of JSON.parse(raw || "{}").Messages || []) {
        const attr = Object.fromEntries(Object.entries(m.MessageAttributes || {}).map(([k, v]) => [k, v.StringValue]));
        const when = new Date(Number(m.Attributes.SentTimestamp)).toISOString().replace(/\.\d+Z$/, "Z");
        let body = {};
        try { body = JSON.parse(m.Body); } catch { /* keep the raw body below */ }
        if (body.StackName) {
          console.log(`${when} DeleteStack refused after ${attr["RETRY_ATTEMPTS"] ?? "?"} retries`);
          console.log(`  stack: ${body.StackName}`);
        } else if (body.TopicArn) {
          console.log(`${when} warning not sent: ${body.Subject}`);
        } else if (body.detail && body.detail["stack-id"]) {
          console.log(`${when} stack event not processed: ${body.detail["status-details"]?.status} ${body.detail["stack-id"]}`);
        } else {
          console.log(`${when} ${m.Body.slice(0, 300)}`);
        }
        const error = [attr["ERROR_CODE"], attr["ERROR_MESSAGE"]].filter(Boolean).join(": ");
        if (error) console.log(`  error: ${error}`);
      }
    });'
