# Lens rows — Serverless Applications Lens, Reliability pillar — run 20261129T111914Z-r7k2 — CONFIDENTIAL

Lens found on the live landing page https://docs.aws.amazon.com/wellarchitected/ (listed there as "Serverless Applications Lens"); its Reliability pages come from the lens index https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/toc-contents.json (HTTP 200, application/json, 5966 characters). Reliability practice pages in that index: Foundations, Change management, Failure management, Limits. Lens BP pages read: 4 / 4 (the pillar landing page, 779 characters, was also read; the "Key AWS services" and "Resources" pages are link lists and were not read). The Change management page (115 characters) reads in full "There are no operational practices unique to serverless applications for this best practice.", so it has no row. The lens prints question IDs REL 1 and REL 2 on the Foundations page and no other practice IDs; practices without an ID are named by the title the page gives. These rows are kept out of the framework shard files and counts.

## REL 1: How are you regulating inbound request rates? (Foundations, Throttling)
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/rel-foundations.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 9273 characters reported by the web-fetch tool (HTTP 200, text/markdown, no truncation reported); no end_index or truncated field
- outcome_quote: "Throttling should be enabled at the API level to enforce access patterns established by a service contract."
- tail_quote: "Use an external service (for example, AWS Step Functions) to coordinate business transactions across multiple services, to control states, and handle error handling that occurs along the request lifecycle."
- antipattern_hit: none
- status: Not Applicable
- evidence: [Observed in code/IaC] template.yaml:34-452 no API and no Lambda function; the only input is the account's own CloudFormation stack events through one rule (433-452); the workload's own deletes end in one bounded execution, no recursion
- reason: No API or function concurrency exists to regulate, so the lens practice on throttling has no object here.

## REL 2: How are you building resiliency into your serverless application? — Manage transaction, partial, and intermittent failures
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/rel-foundations.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 9273 characters reported by the web-fetch tool (same page as REL 1)
- outcome_quote: "Manage transaction, partial, and intermittent failures: Transaction failures might occur when components are under high load."
- tail_quote: "The frontend becomes a key element in asynchronous calls as it becomes more robust with custom retries and caching."
- antipattern_hit: none
- status: Partially Implemented
- risk_level: Medium
- evidence: [Observed in code/IaC] template.yaml:249-253 only DescribeStack retries; 269-402 seven other Task states have no Retry and no general Catch; 269-288 then 316-338 an update clears the old schedule before the new one exists
- reason: Impact Moderate, Likelihood Low: the practice is to manage intermittent and partial failures; one transient error on a Scheduler or SNS call ends the execution half-way, with no retry.
- recommendation: Add Retry (throttling and server errors, backoff, jitter, capped attempts) and a Catch on States.ALL that notifies, on every Task state.

## REL 2 — Manage duplicate and unwanted events
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/rel-foundations.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 9273 characters reported by the web-fetch tool (same page as REL 1)
- outcome_quote: "Design your applications to process multiple identical requests to have the same effect as making a single request. Events not adhering to your schema should be discarded."
- tail_quote: "Event-driven architectures enable streamlining asynchronous initiations of code, thus limiting consumer wait cycles."
- antipattern_hit: none
- status: Partially Implemented
- risk_level: Low
- evidence: [Observed in code/IaC] template.yaml:442 only four stack statuses pass the rule; 258-268 nested and untagged stacks are ignored; 295, 381-391 an invalid ttl is rejected with a notice; 316-338 a repeated CREATE_COMPLETE event fails on ConflictException
- reason: Impact Minor, Likelihood Low: unwanted events are discarded as the practice asks; a duplicate create event is not absorbed, it fails the execution on the existing schedule.
- recommendation: Catch Scheduler.ConflictException on both create states and treat it as success.

## REL 2 — Orchestrate long-running transactions
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/rel-foundations.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 9273 characters reported by the web-fetch tool (same page as REL 1)
- outcome_quote: "Favor state machines for long-running transaction instead of handling them within application code in a single component or multiple synchronous dependency call chains."
- tail_quote: "Asynchronous calls reduce the latency on HTTP responses. Multiple synchronous calls, as well as long-running wait cycles, may result in timeouts and *locked* code that prevents retry logic."
- antipattern_hit: none
- status: Implemented
- evidence: [Observed in code/IaC] template.yaml:218-232 a Step Functions state machine holds the logic; 316-338 the wait until expiry (minutes to days) is a durable one-time schedule, not a waiting execution or code
- reason: The long wait is handed to a state machine and a durable schedule, which is what the practice favors.

## REL 2 — Consider scaling patterns at burst rates
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/rel-foundations.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 9273 characters reported by the web-fetch tool (same page as REL 1)
- outcome_quote: "Consider scaling patterns at burst rates: In addition to your baseline performance, consider evaluating how your workload handles initial burst rates that may be expected or unexpected peaks."
- tail_quote: "This decoupling allows the frontend to be more efficient by using event loops, parallel, or concurrency techniques while making such requests and lazily loading parts of the application when a response is partially or completely available."
- antipattern_hit: none
- status: Cannot Determine
- evidence: [Not observed within declared scope] nothing in README.md or examples\ evaluates a burst of stack events (many stacks deployed or expiring at once); needed: a test or estimate of the Scheduler and CloudFormation API rates in that case
- reason: Behavior at burst rates is not addressed in the repository, so it cannot be judged.

## Failure management
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/failure-management.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 3753 characters reported by the web-fetch tool (HTTP 200, text/markdown, no truncation reported); no end_index or truncated field
- outcome_quote: "When asynchronous calls fail, they should be captured and retried whenever possible. Otherwise, data loss can occur, resulting in a degraded customer experience."
- tail_quote: "If you need to automate long-running workflows and want to have additional durability and audit go with Step Functions Standard."
- antipattern_hit: none
- status: Partially Implemented
- risk_level: Medium
- evidence: [Observed in code/IaC] template.yaml:53-57, 336-337, 366-367, 451-452 dead-letter queue on the schedules and the rule; 222 STANDARD workflow; 237-402 no state sends a failed run to the queue or to the topic (no general Catch), and no alarm watches executions
- reason: Impact Moderate, Likelihood Medium: the practice is to capture and retry failed asynchronous calls; the queue covers the scheduled calls and the rule, but a failed state machine run is not captured.
- recommendation: Add a Catch on States.ALL to each Task state that sends the stack and the error to the dead-letter queue (the page's "state machine with DLQ step"), so the existing alarm covers failed runs too.

## Limits
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/limits.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 398 characters reported by the web-fetch tool (HTTP 200, text/markdown, no truncation reported); no end_index or truncated field
- outcome_quote: "In addition to what is covered in the Well-Architected Framework, consider reviewing limits for burst and spiky use cases."
- tail_quote: "Use scaling layers and asynchronous patterns when possible, and perform load testing to ensure that your current account limits can sustain your actual customer demand."
- antipattern_hit: none
- status: Cannot Determine
- evidence: [Not observed within declared scope] asynchronous patterns are used throughout (template.yaml:433-452, 316-368), but no review of burst limits and no load test appears in the repository; needed: the account limits checked against a burst
- reason: A review of limits for burst use is not shown in scope, so the practice cannot be judged from the repository.

Self-check: 7 of 7 lens rows checked; unverified: none. Agent-checked, not machine-verified.
