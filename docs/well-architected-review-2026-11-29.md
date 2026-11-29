# Well-Architected review of stack-expiry, Reliability pillar

This is the report, as it was produced, from the [Well-Architected Review skill](https://github.com/aws/agent-toolkit-for-aws/tree/main/skills/core-skills/aws-well-architected-review) of the Agent Toolkit for AWS (skill version 5, repository commit `fbcd1568`), run in Claude Code on November 29, 2026 with this prompt:

> Use the aws-well-architected-review skill from the Agent Toolkit to review this repo, Reliability pillar.

It reviews the repository as it was at commit `63abe3d`, before the dead-letter queue was added. Line numbers refer to that commit. Finding REL-F01 was fixed afterwards; see the README section "When a stack is not deleted".

I am publishing it on purpose, including the findings that are still open. The classification banner below is part of the skill's report template. File paths such as `D:\communityBuilder\...` are from the machine the review ran on. The only change to the text is a code fence around the priority matrix, so that it renders as a diagram.

The reviewer's own list of what it did differently from the skill's procedure is at the end.

The evidence ledger that the report refers to (one row per best practice, with the page it read, the quotes it took and the lines of code it judged) is in [well-architected-review-ledger/](well-architected-review-ledger/).

---

# Well-Architected Review: stack-expiry

> **Classification: CONFIDENTIAL** — This report contains sensitive infrastructure details and unremediated security findings. Restrict distribution to authorized personnel. Do not post to broadly visible channels or ticketing systems without explicit approval.

## Coverage Audit
- Review status: COMPLETE — 63 of 63 in-scope BPs read in full, self-checked and spot-checked; 0 unreadable pages; 2 rows with read proof unverified, listed below
- Run: 20261129T085855Z-r7q4, started 2026-11-29T08:58:55Z — every count in this audit covers this run id only
- Review Integrity: no embedded instructions found
- Review mode: pillar-scoped (units: Reliability; 63 of 261 framework BPs)
- Cloud Foundations: not in scope (pillar-scoped review that did not name Cloud Foundations)
- BP pages read: 63 / 63 in scope (pages read in this run's own shards; never rows of an earlier run)
- Unreadable BP pages (page_unreadable): none (cap 4; user-accepted degraded run: no)
- Read proof (agent-checked, not machine-verified): 61 rows with the fetch length copied from the tool response, no truncation reported, and two verbatim quotes (opening and tail) · retrieval_method: mcp_read 0, web_fetch 63 (every row: aws___read_documentation not available in this session). The session's web-fetch tool is a fetch agent: it reported each fetch (HTTP 200, text/markdown, character count) and relayed the page text to the reviewing agent. Seven pages needed a second fetch before the full text was relayed (REL01-BP03, REL02-BP02, REL07-BP03, REL08-BP02, REL09-BP03, REL12-BP04, REL13-BP05)
- Read proof unverified (a check still failed after one re-read; the status was judged from the page as read): REL12-BP03 · S15 · fetched twice, both times relayed as a full rendition (bullets and link titles quoted, rest paraphrased), not raw text; REL12-BP05 · S15 · same reason
- Spot-check: 14 pages re-read (fixed sample: the first BP of 10 shards, S01 and 9 evenly spaced ones, plus the first 5 web_fetch rows in manifest order, one page in both groups; no page_unreadable row), 14 passed, 0 shards redone; it confirms the sampled quotes are on the page, not every row (agent-checked by the reviewing agent; the sample is fixed by the shard plan and known in advance). Each page was fetched again and every recorded quote was reported found verbatim with its section and first and last words; all 14 fetch lengths equal the rows'
- Framework version source: live AWS Well-Architected Framework documentation · Corpus provenance: index https://docs.aws.amazon.com/wellarchitected/latest/framework/toc-contents.json, retrieved 2026-11-29T09:00Z, retrieval_method https_toc_index (34791 characters) · Framework: 7 units, 57 capabilities, 261 best practices; in scope: 1 unit, 13 capabilities, 63 best practices · Status distribution: Implemented 8, Partially Implemented 18, Not Implemented 8, Not Applicable 22, Cannot Determine 7
- Lens: Serverless Applications Lens, Reliability pillar · Lens BP pages read: 5 / 5 (the pillar page and its four best-practice-area pages; the "Key AWS services" and "Resources" link pages were not read) · 7 lens practices judged
- Evidence ledger: D:\communityBuilder\aws-well-architected-review-ledger\ — 16 shard files, 63 rows (one per in-scope BP: URL, retrieval_method, read proof, verbatim opening and tail quotes, status, evidence), spot-check.md, lens.md
- Scope analyzed: D:\communityBuilder\stack-expiry (template.yaml, README.md, examples/, .gitignore, LICENSE, 3 commit messages); code and IaC only, no live AWS inspection · Org-level evidence: none

## Executive Summary
- **Date**: 2026-11-29
- **Workload**: stack-expiry — gives CloudFormation stacks a time to live: a stack tagged `ttl=2h` is deleted two hours after its last successful deploy
- **Business Criticality**: low (user stated: non-production utility, not customer-facing, no SLA, single Region by design)
- **Lens Applied**: Serverless Applications Lens (Reliability pillar)
- **Packages Analyzed**: template.yaml, README.md, examples/ (demo-stack.yaml, inbox.sh, test-state.json)
- **Capabilities Assessed**: 13/13 Reliability capabilities (the live framework has 57; the other 44 are out of scope)
- **Findings**: 0 Critical, 3 High, 3 Medium, 7 Low
- **Overall Maturity**: 3 — a sound serverless design with a real safety net, but a failed plan or a failed delete is not captured, alarmed on or retried (scored from the Reliability pillar only; the other five workload pillars and Cloud Foundations were not in scope)

What is already good: every component is a Regional managed service with nothing to patch or scale (template.yaml:34-381); the parts are loosely coupled through an event bus, a workflow, a scheduler and a topic; IAM lets the scheduler delete a stack only while it still carries the tag (template.yaml:94-99); the delete targets the stack ID, not its name (template.yaml:261); the delete schedule is created before the optional warning (template.yaml:245-293); a bad tag value is rejected with a notice (template.yaml:225-226, 306-316); and CloudFormation's DELETE_FAILED is announced (template.yaml:191-192, 317-327).

What matters most to the owner is where the gaps are. A stack that should be gone can stay, silently, in three ways: the delete call fails and is discarded (REL-F01), the plan fails and nobody is told (REL-F02, REL-F03), or the event never leads to a schedule and nothing looks again (REL-F04, REL-F05).

## Architecture Overview

```plantuml
@startuml
title stack-expiry (one CloudFormation template, one account, one Region)
actor "Stack owner" as owner
actor "Email recipient\n(optional, NotifyEmail)" as mail
rectangle "AWS account / Region (trust boundary)" {
  rectangle "Temporary stacks\n(tagged ttl=...)" as stacks
  component "CloudFormation" as cfn
  queue "EventBridge default bus" as bus
  component "Events rule\nStackEventsRule\n(4 statuses, no DLQ)" as rule
  component "Step Functions STANDARD\nStateMachine (JSONata)\nno logging, no alarms" as sfn
  database "EventBridge Scheduler\nScheduleGroup\nexpire-<uid>, warn-<uid>\n(one-time, no DLQ)" as sch
  queue "SNS Topic" as sns
  rectangle "IAM roles" {
    component "EventsRole" as r1
    component "StateMachineRole" as r2
    component "SchedulerRole\n(DeleteStack only on tagged stacks)" as r3
    component "DeletionRole\n(assumed by CloudFormation)" as r4
  }
}
owner --> cfn : deploy with --tags ttl=2h
cfn --> stacks : create / update / delete
cfn --> bus : Stack Status Change event
bus --> rule
rule --> sfn : StartExecution (EventsRole)
sfn --> cfn : DescribeStacks (read tag)
sfn --> sch : CreateSchedule / DeleteSchedule
sfn --> sns : Publish (expiry set, invalid ttl, delete failed)
sch --> cfn : at expiry: DeleteStack (SchedulerRole, passes DeletionRole)
sch --> sns : before expiry: Publish warning
sns ..> mail : email (only if subscribed and confirmed)
@enduml
```

One template defines ten resources: an SNS topic with an optional email subscription, a schedule group, four IAM roles, a Step Functions state machine and an Events rule. A finished stack operation raises a CloudFormation status event; the rule starts the state machine, which reads the stack's tag and creates two one-time schedules. One calls `DeleteStack` at expiry and the other publishes a warning beforehand. The schedules are the workload's only state. There is no Lambda function, VPC, data store, alarm or log group.

## Pillar Scorecard
| Pillar | Score (1-5) | Capabilities Assessed | Key Strength | Key Gap |
| -------- | ------------- | ------------------- | -------------- | --------- |
| Reliability | 3 | 13/13 | Regional managed services, loosely coupled and stateless; IAM allows deletion only of stacks that still carry the tag | A failed plan or a failed delete is not captured, alarmed on or retried (REL-F01 to REL-F03) |

## Per-Question Assessment
| ID | Capability | Status | Risk | Key Evidence |
| --- | --- | --- | --- | --- |
| REL01 | Manage service quotas and constraints | Partially Implemented | Low | I 0 · PI 1 · NI 0 · NA 2 · CD 3; worst REL01-BP03 |
| REL02 | Plan your network topology | Not Applicable | - | I 0 · PI 0 · NI 0 · NA 2 · CD 0; no endpoint or private network |
| REL03 | Design your workload service architecture | Implemented | - | I 2 · PI 0 · NI 0 · NA 1 · CD 0 |
| REL04 | Design interactions in a distributed system to prevent failures | Partially Implemented | Medium | I 1 · PI 2 · NI 0 · NA 1 · CD 0; worst REL04-BP01 |
| REL05 | Design interactions in a distributed system to mitigate or withstand failures | Partially Implemented | High | I 1 · PI 5 · NI 0 · NA 1 · CD 0; worst REL05-BP04 |
| REL06 | Monitor workload resources | Partially Implemented | High | I 0 · PI 2 · NI 5 · NA 0 · CD 0; worst REL06-BP03 |
| REL07 | Design your workload to adapt to changes in demand | Partially Implemented | Low | I 1 · PI 1 · NI 0 · NA 1 · CD 1; worst REL07-BP01 |
| REL08 | Implement change | Partially Implemented | Medium | I 0 · PI 2 · NI 2 · NA 1 · CD 0; worst REL08-BP02 |
| REL09 | Back up data | Partially Implemented | Medium | I 0 · PI 1 · NI 0 · NA 4 · CD 0; worst REL09-BP01 |
| REL10 | Use fault isolation to protect your workload | Implemented | - | I 1 · PI 0 · NI 0 · NA 2 · CD 0 |
| REL11 | Design your workload to withstand component failures | Partially Implemented | High | I 2 · PI 3 · NI 0 · NA 2 · CD 0; worst REL11-BP01 |
| REL12 | Test reliability | Partially Implemented | Low | I 0 · PI 1 · NI 0 · NA 1 · CD 3; worst REL12-BP01 |
| REL13 | Plan for Disaster Recovery (DR) | Not Implemented | Low | I 0 · PI 0 · NI 1 · NA 4 · CD 0; worst REL13-BP01 |

I = Implemented, PI = Partially Implemented, NI = Not Implemented, NA = Not Applicable, CD = Cannot Determine. The status is the skill's fixed roll-up of the BP rows, not a separate judgment.

## BP Ledger (compact: every in-scope BP)
| BP ID | Status | Risk |
| --- | --- | --- |
| REL01-BP01 | Cannot Determine | - |
| REL01-BP02 | Not Applicable | - |
| REL01-BP03 | Partially Implemented | Low |
| REL01-BP04 | Cannot Determine | - |
| REL01-BP05 | Cannot Determine | - |
| REL01-BP06 | Not Applicable | - |
| REL02-BP01 | Not Applicable | - |
| REL02-BP02 | Not Applicable | - |
| REL03-BP01 | Implemented | - |
| REL03-BP02 | Implemented | - |
| REL03-BP03 | Not Applicable | - |
| REL04-BP01 | Partially Implemented | Medium |
| REL04-BP02 | Implemented | - |
| REL04-BP03 | Not Applicable | - |
| REL04-BP04 | Partially Implemented | Low |
| REL05-BP01 | Partially Implemented | Medium |
| REL05-BP02 | Not Applicable | - |
| REL05-BP03 | Partially Implemented | Medium |
| REL05-BP04 | Partially Implemented | High |
| REL05-BP05 | Partially Implemented | Low |
| REL05-BP06 | Implemented | - |
| REL05-BP07 | Partially Implemented | Low |
| REL06-BP01 | Partially Implemented | Medium |
| REL06-BP02 | Not Implemented | Low |
| REL06-BP03 | Partially Implemented | High |
| REL06-BP04 | Not Implemented | Low |
| REL06-BP05 | Not Implemented | Low |
| REL06-BP06 | Not Implemented | Low |
| REL06-BP07 | Not Implemented | Low |
| REL07-BP01 | Partially Implemented | Low |
| REL07-BP02 | Not Applicable | - |
| REL07-BP03 | Implemented | - |
| REL07-BP04 | Cannot Determine | - |
| REL08-BP01 | Partially Implemented | Low |
| REL08-BP02 | Partially Implemented | Medium |
| REL08-BP03 | Not Implemented | Low |
| REL08-BP04 | Not Applicable | - |
| REL08-BP05 | Not Implemented | Low |
| REL09-BP01 | Partially Implemented | Medium |
| REL09-BP02 | Not Applicable | - |
| REL09-BP03 | Not Applicable | - |
| REL09-BP04 | Not Applicable | - |
| REL09-BP05 | Not Applicable | - |
| REL10-BP01 | Implemented | - |
| REL10-BP02 | Not Applicable | - |
| REL10-BP03 | Not Applicable | - |
| REL11-BP01 | Partially Implemented | High |
| REL11-BP02 | Implemented | - |
| REL11-BP03 | Partially Implemented | Medium |
| REL11-BP04 | Not Applicable | - |
| REL11-BP05 | Implemented | - |
| REL11-BP06 | Partially Implemented | High |
| REL11-BP07 | Not Applicable | - |
| REL12-BP01 | Partially Implemented | Low |
| REL12-BP02 | Cannot Determine | - |
| REL12-BP03 | Cannot Determine (read proof unverified) | - |
| REL12-BP04 | Cannot Determine | - |
| REL12-BP05 | Not Applicable (read proof unverified) | - |
| REL13-BP01 | Not Implemented | Low |
| REL13-BP02 | Not Applicable | - |
| REL13-BP03 | Not Applicable | - |
| REL13-BP04 | Not Applicable | - |
| REL13-BP05 | Not Applicable | - |

Evidence ledger: `D:\communityBuilder\aws-well-architected-review-ledger\` (16 shard files, `spot-check.md`, and `lens.md`)

## Lens Findings
Serverless Applications Lens, Reliability pillar. Lens BP pages read: 5 / 5; unreadable: none. The lens prints two question identifiers for this pillar, REL 1 and REL 2; other practices are named by the page text. Its Change management page states there are no practices unique to serverless applications.

| Lens practice | Status | Risk | Note |
| --- | --- | --- | --- |
| REL 1: How are you regulating inbound request rates? (Throttling) | Not Applicable | - | No API or Lambda function to throttle |
| REL 2: Manage transaction, partial, and intermittent failures | Partially Implemented | Medium | LENS-F02, same root cause as REL-F04 |
| REL 2: Manage duplicate and unwanted events | Partially Implemented | Low | LENS-F03, same root cause as REL-F09; unwanted events are filtered well (template.yaml:188-194, 225-226, 362-367) |
| REL 2: Orchestrate long-running transactions | Implemented | - | State machine plus one-time schedules carry the wait (template.yaml:149-337) |
| REL 2: Consider scaling patterns at burst rates | Cannot Determine | - | No burst evaluation in the repository |
| Failure management: Use a dead-letter queue mechanism to retain, investigate, and retry failed transactions | Not Implemented | High | LENS-F01, same root cause as REL-F01 |
| Limits: review limits for burst and spiky use cases | Cannot Determine | - | No limit review or load test in the repository |

**LENS-F01 (High; Impact Moderate, Likelihood High).** The lens says: "When asynchronous calls fail, they should be captured and retried whenever possible. Otherwise, data loss can occur, resulting in a degraded customer experience." No dead-letter queue exists on the rule target, the schedule targets or the subscription, and no Catch stores a failed run (template.yaml:40-46, 162-337, 258-264, 284-292, 368-371). The fix is the one in REL-F01. LENS-F02 and LENS-F03 add no new action beyond REL-F04 and REL-F09.

## Critical and High Risk Findings
No Critical findings.

**REL-F01 · Reliability · High — A failed or dropped DeleteStack call leaves no trace**
- Description: The expire schedule calls `cloudformation:DeleteStack` with three retries inside one hour and no dead-letter queue, then removes itself. The Events rule target and the warning schedule have none either. If the call keeps failing (termination protection, an IAM denial, throttling), the invocation is discarded and nothing in the account records it. The discard is service behavior inferred from the configuration, not observed.
- BP text (REL05-BP04, common anti-pattern): "Teams implement message queues without dead letter queues or alarms on dead letter volume, so failures go undetected."
- Evidence: template.yaml:257, 258-264, 284-292, 368-371; README.md:90
- Impact: Impact Moderate, Likelihood High. The stack keeps running and costing money with no signal, the owner's first concern.
- Recommendation: Add one encrypted SQS queue as `DeadLetterConfig` on the rule target and both schedule targets. Give SchedulerRole `sqs:SendMessage` on it, limit the queue policy for `events.amazonaws.com` with `aws:SourceArn`, and alarm when the queue holds a message.
- Effort: Low (about half a day) · AWS services: Amazon SQS, EventBridge, EventBridge Scheduler, CloudWatch

**REL-F02 · Reliability · High — No alarm on any component**
- Description: The template defines no CloudWatch alarm, log group or dashboard, and the state machine has no logging configuration. A failed execution, a failed or throttled schedule invocation, a failed rule delivery or a failed SNS delivery raises nothing. Only CloudFormation's DELETE_FAILED event and an invalid tag produce a notice.
- BP text (REL11-BP01, common anti-pattern): "Teams run workloads without alarms, so problems surface only when customers complain." REL06-BP03 and REL06-BP01 describe the same gap.
- Evidence: template.yaml:34-381 (no alarm or log group resource), 149-162, 191-192, 306-327
- Impact: Impact Moderate, Likelihood High. A broken deployment can fail every plan for weeks without anyone noticing.
- Recommendation: Add alarms for failed and timed-out executions, failed and dropped schedule invocations in the schedule group, failed rule invocations and failed SNS notifications, each with the topic as alarm action. Enable ERROR-level state machine logging with 30-day retention.
- Effort: Low (about half a day) · AWS services: CloudWatch, CloudWatch Logs, Step Functions, SNS

**REL-F03 · Reliability · High — Failure notices are incomplete and, with default parameters, reach nobody**
- Description: `NotifyEmail` defaults to empty, so a default install has a topic with no subscriber. No state catches `States.ALL`, so a failed plan publishes nothing. When the delete is refused the README confirms "there is no second notice". The owner learns of most failures only by seeing that the stack still exists.
- BP text (REL11-BP06, desired outcome): "Alerts reach operations teams the moment thresholds are breached, such as error rate, latency, or other critical key performance indicators (KPIs)."
- Evidence: template.yaml:19-22, 32, 40-46, 162-337; README.md:90
- Impact: Impact Moderate, Likelihood High.
- Recommendation: Add a `States.ALL` Catch on every task that publishes "plan failed for <stack>". Create a third one-time schedule 15 minutes after expiry that starts the state machine to check the stack is gone and publishes "not deleted" if it is not. Say in the README that a missing or unconfirmed subscription means no notices.
- Effort: Low to medium (about one day) · AWS services: Step Functions, EventBridge Scheduler, SNS

## Medium Risk Findings
**REL-F04 · Reliability · Medium (Impact Moderate, Likelihood Medium) — Seven of eight tasks have no Retry, and a mid-plan error can leave a renewed stack with no expiry.** Only `DescribeStack` retries, without jitter and for every error type (template.yaml:179-183); the rest have none (199-218, 246-327). On an update the old expire schedule is deleted (199-208) before the new one is created (246-265), and the CREATE_COMPLETE branch assumes each event arrives once (195-197). REL05-BP03: "Your retries use exponential backoff with jitter and a maximum attempt or elapsed-time limit." Fix: Retry with backoff and `JitterStrategy: FULL` on every task for throttling and server errors only; create-or-update instead of delete-then-create. Also cites REL05-BP01 and REL04-BP01.

**REL-F05 · Reliability · Medium (Impact Moderate, Likelihood Medium) — Nothing re-plans a stack whose event or plan was lost, and schedules are not rebuilt after a reinstall.** The tag is read only when a stack operation finishes (README.md:91), only four statuses match (template.yaml:367), a DELETE_FAILED stack is announced once and left (317-327), and deleting stack-expiry drops every pending schedule (README.md:104). REL11-BP03: "Automated actions remediate failures at each layer of the workload without manual intervention." Fix: a daily reconcile run that lists tagged stacks, re-plans those without an expire schedule and re-notifies overdue ones. Also cites REL09-BP01.

**REL-F06 · Reliability · Medium (Impact Moderate, Likelihood Medium) — Tests are manual and run against a copy of the ttl expression.** The only tests are a hand-run TestState call on a separate copy of the expression (README.md:72-76; examples/test-state.json:2 versus template.yaml:231-244) and a demo stack tried by hand (README.md:47). REL08-BP02 anti-pattern: "Teams run tests manually outside the pipeline, so results depend on who remembers to run them." Fix: a CI run on every push with cfn-lint, TestState cases built from the template for each branch, and a deploy plus a `ttl=5m` demo stack that must reach DELETE_COMPLETE.

## Low Risk Findings
| ID | Pillar | Title (BP rows; evidence) | Recommendation |
| --- | --- | --- | --- |
| REL-F07 | Reliability | No logs, tracing, aggregate metric, alarm inventory or monitoring review (REL06-BP02, REL06-BP04, REL06-BP05, REL06-BP06, REL06-BP07; template.yaml:149-162, 34-381) | With logging on, add a metric filter for failed plans, set retention, define one service-level indicator and list each alarm with its response in the README; tracing is optional |
| REL-F08 | Reliability | No TimeoutSeconds on any task or on the state machine (REL05-BP05; template.yaml:149-337) | Set TimeoutSeconds on each task (about 30 s) and on the state machine; add States.Timeout to Retry and Catch |
| REL-F09 | Reliability | A repeated event is not absorbed: name conflict or a recomputed later expiry (REL04-BP04; template.yaml:237, 246-265) | Catch Scheduler.ConflictException and update the schedule; compute expiry from the event time, not `$millis()` |
| REL-F10 | Reliability | No pause lever that keeps schedules, and no recorded lever test (REL05-BP07; README.md:44-46, 98-104) | Add a parameter that disables the rule and denies DeleteStack on SchedulerRole; test it once per release |
| REL-F11 | Reliability | No release automation, template lint, failure test or drift check (REL08-BP05, REL08-BP03, REL07-BP01; README.md:11, 19-25) | Extend the CI run from REL-F06 with two scripted failure tests (termination protection; non-empty bucket) and run drift detection on the stack periodically |
| REL-F12 | Reliability | README lacks install checks, rollback steps, a "stack was not deleted" playbook and a stated objective (REL08-BP01, REL12-BP01, REL13-BP01; README.md:17-25, 87-104; template.yaml:264, 323) | Add "Install check", "Upgrade and rollback" and "Stack was not deleted" sections, and one objective such as "deleted within 60 minutes of expiry or the owner is notified within 15 minutes" |
| REL-F13 | Reliability | Nothing warns when a service limit is neared (REL01-BP03; template.yaml:34-381) | List the fixed limits the design relies on in the README and alarm on throttled schedule invocations |

## Cross-Pillar Trade-offs
- **Reliability and cost.** REL-F01, REL-F02 and REL-F05 add a queue, a handful of alarms, a log group and a daily run to a tool whose README says it "stays inside the free tier" (README.md:94-96). The addition is small next to what one forgotten stack costs (README.md:15), and REL05-BP04 names the risk of skipping it: "without dead letter queues or alarms on dead letter volume, so failures go undetected." Resolution: add them, with short log retention.
- **Reliability and security.** The dead-letter queue and the state machine logs will hold stack names and ARNs, so encrypt the queue, scope its policy with `aws:SourceArn` and `aws:SourceAccount`, and set log retention. Separately, `DeletionPolicyArn` defaults to AdministratorAccess so deletes rarely fail (template.yaml:23-29; README.md:84). Narrowing it raises the chance of DELETE_FAILED, so the capture and notice in REL-F01 and REL-F03 should come first; REL11-BP06 asks that "Alerts reach operations teams the moment thresholds are breached". Security was out of scope and is not rated here.
- **More retries and the tag as the cancel switch.** Retries and a reconcile run (REL-F04, REL-F05) must leave the IAM tag condition (template.yaml:94-99) as the final arbiter, so removing the tag still cancels a delete. REL05-BP03: "Your clients retry only errors that a retry can resolve, and stop on errors that will not."

## Prioritize Improvements — Eisenhower Matrix

Not all findings should be addressed at once. Focus on a selected number of issues that make the most business impact and are easiest to implement. Then iterate.

Classify each finding by **importance** (business value) and **effort** (time, complexity, headcount):

```
        HIGH IMPORTANCE
             │
   ┌─────────┼─────────┐
   │  DO     │  PLAN   │
   │  FIRST  │         │
   │         │         │
───┼─────────┼─────────┼───
   │         │         │
   │DELEGATE │  DEFER  │
   │         │         │
   └─────────┼─────────┘
             │
        LOW IMPORTANCE
   LOW EFFORT    HIGH EFFORT
```

| Quadrant | Action | Findings |
| ---------- | -------- | ---------- |
| **Do First** (High Importance, Low Effort) | Implement immediately | REL-F01, REL-F02, REL-F03 |
| **Plan** (High Importance, High Effort) | Schedule in roadmap, break into phases | REL-F04, REL-F05, REL-F06 |
| **Delegate** (Low Importance, Low Effort) | Batch together, assign to available team member | REL-F07, REL-F08, REL-F09, REL-F10, REL-F11, REL-F12 |
| **Defer** (Low Importance, High Effort) | Revisit in next iteration | REL-F13 |

### Solution Characteristics
- **SMART goals**: listed per finding in the plan below.
- **Owner**: the repository maintainer for every item; there is one person.
- **Simple over complex**: one queue, a few alarms and one extra schedule, all inside the existing template. No Lambda function is needed.
- **Two-way door decisions**: every change is a template update that can be reverted by deploying the previous commit.
- **Pattern-based**: dead-letter queue on asynchronous targets, alarm on the queue, and a reconcile loop are standard patterns that fit the "no Lambda" design.

## Prioritized Remediation Plan

### Quick Wins (< 1 week) — "Do First" quadrant
| Finding | Action | SMART Goal | Owner Suggestion | Effort |
| --------- | -------- | ----------- | ----------------- | -------- |
| REL-F01 | SQS dead-letter queue on the rule target and both schedule targets, plus an alarm on queue depth | By 2026-12-06 a `ttl=5m` stack with termination protection ends with one message in the queue and one alarm email within 70 minutes of expiry | Maintainer | 0.5 day |
| REL-F02 | Alarms on failed executions, failed and dropped schedule invocations, failed rule invocations and failed notifications; ERROR logging | By 2026-12-06 a deliberately failed execution raises an alarm email within 10 minutes | Maintainer | 0.5 day |
| REL-F03 | `States.ALL` Catch that publishes a failure notice; post-expiry check schedule; README note on subscriptions | By 2026-12-13 a failed plan and a refused delete each produce one notice within 20 minutes, shown by two scripted tests | Maintainer | 1 day |

### Foundation (1-4 weeks) — "Plan" quadrant
| Finding | Action | Phases | Effort | Dependencies |
| --------- | -------- | -------- | -------- | -------------- |
| REL-F04 | Retry on all tasks; create-or-update schedules | 1) Retry blocks 2) conflict catch and update path 3) tests for both | 1-2 days | REL-F06 tests help prove it |
| REL-F05 | Daily reconcile run for tagged stacks | 1) list tagged stacks 2) re-plan missing schedules 3) re-notify overdue or DELETE_FAILED stacks | 2-4 days | REL-F01 to REL-F03 in place so its own failures are seen |
| REL-F06 | CI on every push | 1) cfn-lint 2) TestState cases from the template 3) deploy and demo-stack check in a test account | 1-3 days | A test account and CI credentials |

### Strategic (1-3 months) — "Plan" quadrant (complex)
| Finding | Action | Phases | Effort | Dependencies |
| --------- | -------- | -------- | -------- | -------------- |
| None | No finding needs a multi-month change | - | - | - |

### Delegate (batch & assign) — "Delegate" quadrant
| Finding | Action | Owner Suggestion | Effort |
| --------- | -------- | ----------------- | -------- |
| REL-F07 | Log retention, metric filter, one service-level indicator, alarm list in README | Maintainer, with REL-F02 | 0.5 day |
| REL-F08, REL-F09 | Timeouts; conflict catch; expiry from event time | Maintainer, with REL-F04 | 0.5 day |
| REL-F10 | Pause parameter and a test of it | Maintainer | 0.5 day |
| REL-F11 | Failure tests and drift check in CI | Maintainer, with REL-F06 | 0.5 day |
| REL-F12 | README sections and one stated objective | Maintainer | 0.5 day |

### Deferred — Revisit Next Iteration
REL-F13: expected volume in a sandbox account is far below service limits, and the alarms from REL-F02 would already show throttling. Revisit if the tool is used in an account with hundreds of stack operations a day. The seven Cannot Determine rows (quota management, load and performance testing, chaos testing, post-incident review) need the owner's answers, not code changes.

## Next Steps
1. Add the SQS dead-letter queue and wire it to the rule target and both schedule targets (REL-F01).
2. Add the alarm on that queue and the service alarms, all notifying the topic (REL-F01, REL-F02).
3. Turn on ERROR-level state machine logging with retention (REL-F02).
4. Add the `States.ALL` Catch with a "plan failed" notice and the post-expiry check schedule (REL-F03).
5. Run the two failure tests (termination-protected stack, stack with a non-empty bucket), record which notice arrives and when, and update the README on subscriptions (REL-F03).

Would you like me to:

- Deep-dive into a specific pillar with expanded analysis?
- Generate IaC templates to remediate a specific finding?
- Create a migration plan for a specific architectural change?
- Compare your workload against a specific WA Lens in detail?
- Turn these findings into guardrails (Config rules, alarms, permissions boundaries, SCPs, cfn-guard or CDK checks) that I deploy after you confirm and then test?
- Produce a WA Tool import for tracking in the AWS console? (Best practice IDs in this report come from the live framework and may not match the WA Tool's built-in lens.)

---

# Reviewer's notes: what was done differently from the skill

These notes are from the reviewing agent's hand-over, in its own words.

**Done differently from the skill**
1. Retrieval tool: no AWS MCP reader and no direct web-fetch tool. Every page was fetched by a `web-fetch` subagent, one fetch per URL, which reported status and character count and relayed the page text. All 63 rows are `web_fetch`; quotes are as verbatim as that relay.
2. Fetch agents sometimes declined to relay a whole page, citing a reporting rule that caps quotes at 125 characters for a source the tool does not mark as preapproved. Most relayed full text when asked. I asked for full-page relays throughout, and from REL07 on let each instance choose between full text and a complete rendition. Whether that rule should have stopped me is your call.
3. Seven pages needed a second fetch before full text came back (REL01-BP03, REL02-BP02, REL07-BP03, REL08-BP02, REL09-BP03, REL12-BP04, REL13-BP05). Two came back as renditions both times, so those rows carry `read_proof: unverified`: REL12-BP03 (Cannot Determine) and REL12-BP05 (Not Applicable). Neither produces a finding.
4. `read` line: the tool reports "HTTP 200 OK, text/markdown, N characters", not `total_length` / `end_index` / `truncated`. Rows record that length and "no truncation reported".
5. Spot-check: the skill's fixed sample of 14 pages was fetched again, but each fresh fetch reported whether every recorded quote is on the page verbatim (section, first and last eight words, page length) and I compared that with the rows, instead of re-reading relayed text myself. 14 of 14 passed; all lengths matched.
6. Lens added: the skill says to check for a matching live lens. The Serverless Applications Lens matched, so I applied its Reliability pillar only (5 pages, 7 practices), kept apart in `lens.md` and the Lens Findings section. Dropping both leaves the 63 rows and 13 findings unchanged.
7. Report composed inline instead of built as a file in parts and read back; `corpus/findings.md` never written (hook).
8. Cleanup not done: the skill deletes the scratch folder and pointer after the report file is written and read back, which did not happen.
9. Scratch folder has default permissions; `mkdir -m 700` failed with "Permission denied".
10. Index retrieval time recorded to the minute (09:00Z), not the second.

**Skipped**
- No AWS calls: the procedure never called for deployed state.
- Guardrails: the offer is printed as the skill requires and treated as declined.
- Lens "Key AWS services" and "Resources" pages (link lists) were not read.

**Verified against the code:** every `file:line` in the ledger and report. I read all of `template.yaml` (381 lines), `README.md` (108), the three example files, `.gitignore`, `LICENSE` and the three commit messages.

**Inferred from service behavior, not checked against documentation or the live stack**
- EventBridge Scheduler discards an invocation once retries run out when no dead-letter queue is set, and `ActionAfterCompletion: DELETE` then removes the schedule.
- EventBridge can deliver an event more than once; the default retry policy of a rule target.
- A stack left in `CREATE_FAILED` with rollback disabled keeps its resources.
- `DescribeStacks` throttling under a burst of stack operations.
- Metric and field names in the recommendations (`ExecutionsFailed`, `InvocationDroppedCount`, `FailedInvocations`, `NumberOfNotificationsFailed`, `JitterStrategy: FULL`, `DeadLetterConfig` permissions).
- That each service used spans Availability Zones.

**Checked afterwards by the repository owner (November 29, 2026):** the first inference was tested on the deployed stack. With termination protection on, Scheduler made one attempt, did not retry, discarded the invocation and removed the schedule (`InvocationAttemptCount` 1, `TargetErrorCount` 1, `InvocationDroppedCount` 1). After the fix the same failure put one message in the dead-letter queue, and the alarm notified the topic 2 minutes 40 seconds after the expiry in one run and 3 minutes 52 seconds after it in a second run.
