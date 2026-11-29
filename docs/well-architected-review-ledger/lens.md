# Lens rows — Serverless Applications Lens, Reliability pillar — run 20261129T085855Z-r7q4 — CONFIDENTIAL

Lens index read: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/toc-contents.json (web-fetch tool: HTTP 200 OK, application/json, 5966 characters). Lens scope page read: welcome.html (2439 characters). Lens pages read for the Reliability pillar: 5 of 5 (reliability-pillar.html 779 characters, rel-foundations.html 9273, change-management.html 115, failure-management.html 3753, limits.html 398). The pillar's "Key AWS services" and "Resources" pages are link lists and were not read.

The lens prints two question identifiers for this pillar, REL 1 and REL 2; the other practices are named by the page text. Two pages carry no practice to judge: the pillar introduction, and Change management, whose whole body is the sentence "There are no operational practices unique to serverless applications for this best practice." The lens pages list no anti-patterns, so `antipattern_hit` is `none` on every row. Rows were checked by the reviewing agent, not machine-verified.

## REL 1: How are you regulating inbound request rates? (Throttling)
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/rel-foundations.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 9273 characters reported by the web-fetch tool (HTTP 200 OK, text/markdown) · no truncation reported
- outcome_quote: "In a microservices architecture, API consumers may be in separate teams or even outside the organization. This creates a vulnerability due to unknown access patterns, as well as the risk of consumer credentials being compromised."
- tail_quote: "Use an external service (for example, AWS Step Functions) to coordinate business transactions across multiple services, to control states, and handle error handling that occurs along the request lifecycle."
- antipattern_hit: none
- status: Not Applicable
- evidence: [Observed in code/IaC] The workload has no API, API key, usage plan or Lambda function to throttle (template.yaml:34-381); its only input is CloudFormation status-change events through one rule (358-371).
- reason: The practice targets API consumers and Lambda concurrency; neither exists in this workload.

## REL 2: Manage transaction, partial, and intermittent failures
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/rel-foundations.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 9273 characters reported by the web-fetch tool (HTTP 200 OK, text/markdown) · no truncation reported
- outcome_quote: "Manage transaction, partial, and intermittent failures: Transaction failures might occur when components are under high load. Partial failures can occur during batch processing, while intermittent failures might occur due to network or other transient issues."
- tail_quote: "Alternatively, when synchronous calls are necessary, it’s recommended at a minimum to ensure that the total run time doesn’t exceed the API Gateway or AWS AppSync maximum timeout."
- antipattern_hit: none
- status: Partially Implemented
- risk_level: Medium
- evidence: [Observed in code/IaC] Only DescribeStack retries (template.yaml:179-183); the other seven tasks have no Retry (199-218, 246-327), and on an update the old expire schedule is deleted (199-208) before the new one is created (246-265).
- reason: Impact Moderate, Likelihood Medium: the lens asks to manage intermittent and partial failures; one transient error ends the plan and can leave a renewed stack with no expiry.
- recommendation: Add Retry with backoff and jitter to every task and replace delete-then-create with create-or-update, as in framework findings REL05-BP03 and REL05-BP01.

## REL 2: Manage duplicate and unwanted events
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/rel-foundations.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 9273 characters reported by the web-fetch tool (HTTP 200 OK, text/markdown) · no truncation reported
- outcome_quote: "Manage duplicate and unwanted events: Duplicate events can occur when a request is retried, multiple consumers process the same message from a queue or stream, or when a request is sent twice at different time intervals with the same parameters."
- tail_quote: "The frontend becomes a key element in asynchronous calls as it becomes more robust with custom retries and caching."
- antipattern_hit: none
- status: Partially Implemented
- risk_level: Low
- evidence: [Observed in code/IaC] Unwanted events are filtered: four statuses only (template.yaml:362-367), nested and untagged stacks ignored (188-194), bad ttl rejected (225-226). Duplicates: deterministic names (250, 276) but no conflict catch on createSchedule (246-265).
- reason: Impact Minor, Likelihood Low: the lens wants identical requests to have the effect of one; a repeated event fails on a name conflict instead of being absorbed.
- recommendation: Catch Scheduler.ConflictException and update the schedule, and compute the expiry from the event time so a redelivered event gives the same result.

## REL 2: Orchestrate long-running transactions
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/rel-foundations.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 9273 characters reported by the web-fetch tool (HTTP 200 OK, text/markdown) · no truncation reported
- outcome_quote: "Orchestrate long-running transactions: Long-running transactions can be processed by one or multiple components. Favor state machines for long-running transaction instead of handling them within application code in a single component or multiple synchronous dependency call chains."
- tail_quote: "Event-driven architectures enable streamlining asynchronous initiations of code, thus limiting consumer wait cycles."
- antipattern_hit: none
- status: Implemented
- evidence: [Observed in code/IaC] The plan runs as a Step Functions state machine (template.yaml:149-337) and the wait of minutes to days is held by one-time EventBridge Scheduler schedules (246-293), not by code or a waiting execution.
- reason: Outcome met: a state machine orchestrates the steps and a managed scheduler carries the long wait.

## REL 2: Consider scaling patterns at burst rates
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/rel-foundations.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 9273 characters reported by the web-fetch tool (HTTP 200 OK, text/markdown) · no truncation reported
- outcome_quote: "Consider scaling patterns at burst rates: In addition to your baseline performance, consider evaluating how your workload handles initial burst rates that may be expected or unexpected peaks."
- tail_quote: "Multiple synchronous calls, as well as long-running wait cycles, may result in timeouts and locked code that prevents retry logic."
- antipattern_hit: none
- status: Cannot Determine
- evidence: [Not observed within declared scope] No burst evaluation or load test among the 7 tracked files; README.md:96 estimates usage per stack operation only.
- reason: Burst behavior is never mentioned; needs the expected peak of simultaneous stack operations and any test result.

## Failure management: Use a dead-letter queue mechanism to retain, investigate, and retry failed transactions
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/failure-management.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 3753 characters reported by the web-fetch tool (HTTP 200 OK, text/markdown) · no truncation reported
- outcome_quote: "When asynchronous calls fail, they should be captured and retried whenever possible. Otherwise, data loss can occur, resulting in a degraded customer experience."
- tail_quote: "If you need to automate long-running workflows and want to have additional durability and audit go with Step Functions Standard."
- antipattern_hit: none
- status: Not Implemented
- risk_level: High
- evidence: [Observed in code/IaC] No dead-letter queue anywhere: no DeadLetterConfig on the rule target (template.yaml:368-371) or schedule targets (258-264, 284-292), no Catch that stores a failed run (162-337), no RedrivePolicy on the subscription (40-46).
- reason: Impact Moderate, Likelihood High: the lens says failed asynchronous calls "should be captured and retried whenever possible"; here a failed delete or a failed plan is dropped.
- recommendation: Add one encrypted SQS dead-letter queue for the rule target, both schedule targets and a States.ALL Catch branch, alarm when it is not empty, and document how to replay it.

## Limits: review limits for burst and spiky use cases
- url: https://docs.aws.amazon.com/wellarchitected/latest/serverless-applications-lens/limits.html
- retrieval_method: web_fetch
- mcp_error: aws___read_documentation not available in this session
- read: length 398 characters reported by the web-fetch tool (HTTP 200 OK, text/markdown) · no truncation reported
- outcome_quote: "In addition to what is covered in the Well-Architected Framework, consider reviewing limits for burst and spiky use cases. For example, API Gateway and Lambda have different limits for steady and burst request rates."
- tail_quote: "Use scaling layers and asynchronous patterns when possible, and perform load testing to ensure that your current account limits can sustain your actual customer demand."
- antipattern_hit: none
- status: Cannot Determine
- evidence: [Not observed within declared scope] Asynchronous patterns are used throughout (template.yaml:246-293, 358-371), but the repository records no review of burst limits and no load test (7 tracked files).
- reason: Limit review and load testing are never mentioned; needs account quota data and the expected burst size.

Self-check: 7 of 7 rows checked; unverified: none
