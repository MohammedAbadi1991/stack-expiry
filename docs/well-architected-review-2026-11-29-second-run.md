# Well-Architected review of stack-expiry, Reliability pillar: second run, after the fix

This is the report, as it was produced, of a second run of the [Well-Architected Review skill](https://github.com/aws/agent-toolkit-for-aws/tree/main/skills/core-skills/aws-well-architected-review) of the Agent Toolkit for AWS (skill version 5, repository commit `fbcd1568`) in Claude Code on November 29, 2026, with the same prompt as the first run:

> Use the aws-well-architected-review skill from the Agent Toolkit to review this repo, Reliability pillar.

It reviews the repository at commit `deadd44`, after the dead-letter queue and its alarm were merged ([pull request #1](https://github.com/MohammedAbadi1991/stack-expiry/pull/1)). Line numbers refer to that commit. The first report, on the code before the fix, is [well-architected-review-2026-11-29.md](well-architected-review-2026-11-29.md).

How this run was set up, so that you can judge how independent it is:

- It ran in a new agent session that did not have the first run's conversation.
- I told it not to open this `docs/` folder, which holds the first report and its ledger, and not to read the first run's working files.
- It got the same answers to the skill's intake questions as the first run: what the tool is for, and that the failure that matters most is a stack that silently stays.
- It was not fully blind. As its own notes at the end say, the README and two commit messages mention the earlier finding REL-F01.

What changed between the two runs is summarised in the README section "When a stack is not deleted". In short: the three High findings of the first run are gone, the score is still 3 out of 5, and this run found a gap in the fix itself (finding F02: one waiting dead letter hides the next). I tested that gap and closed it in [pull request #2](https://github.com/MohammedAbadi1991/stack-expiry/pull/2). The other findings of this run are open.

Two runs of an agent are not a controlled experiment. Of the 63 best-practice rows, 22 have a different status or risk level in this run. Nine of those follow from things the change added (the queue, the alarm, the test script, the README section): REL05-BP04, REL06-BP03, REL06-BP04, REL08-BP03, REL11-BP01, REL11-BP06, REL12-BP01, REL12-BP02 and REL12-BP04. I cannot attribute the other 13 to the change. Several of them are rows about code that did not change, judged differently the second time, and some of those came out stricter.

The classification banner below is part of the skill's report template. File paths such as `D:\communityBuilder\...` are from the machine the review ran on. The report text is unchanged. After it come the reviewer's notes to the session that started it ("the team lead"), also unchanged: what it verified, what it inferred, what it did differently from the skill's procedure, and which of its own judgement calls deserve a second look.

The evidence ledger that the report refers to is in [well-architected-review-second-run-ledger/](well-architected-review-second-run-ledger/).

---

# Well-Architected Review: stack-expiry

> **Classification: CONFIDENTIAL** — This report contains sensitive infrastructure details and unremediated security findings. Restrict distribution to authorized personnel. Do not post to broadly visible channels or ticketing systems without explicit approval.

## Coverage Audit
- Review status: COMPLETE — 63 of 63 in-scope BPs read in full, self-checked and spot-checked
- Run: 20261129T111914Z-r7k2, started 2026-11-29T11:19:14Z — every count in this audit covers this run id only
- Review Integrity: no embedded instructions found
- Review mode: pillar-scoped (units: Reliability; 63 of 261 framework BPs)
- Cloud Foundations: not in scope (pillar-scoped review that did not name Cloud Foundations)
- BP pages read: 63 / 63 in scope (pages read in this run's own shards; never rows of an earlier run)
- Unreadable BP pages (page_unreadable): none (cap 4; user-accepted degraded run: no)
- Read proof (agent-checked, not machine-verified): 63 rows with the page length the web-fetch tool reported (HTTP 200, text/markdown, no truncation reported) and two verbatim quotes (opening and tail); no row has end_index, total_length or truncated fields, because the session had no MCP documentation reader · retrieval_method: mcp_read 0, web_fetch 63: every row: aws___read_documentation not available in this session. The web-fetch tool of this client is a fetch subagent that passes the fetched page text on, so each quote was copied from the text it returned. Seven fetch requests (six for framework pages, one for lens pages) first came back as a summary and were repeated until the page text was returned; no status was judged from a summary. One reply was cut by a message length limit inside REL11-BP04 and the rest of that page was sent again from the same fetch
- Read proof unverified (a check still failed after one re-read; the status was judged from the page as read): none
- Spot-check: 14 pages re-read (fixed sample: the first BP of 10 shards, `S01` and 9 evenly spaced ones, up to 5 web_fetch rows and every page_unreadable row), 14 passed, 0 shards redone; it confirms the sampled quotes are on the page, not every row (agent-checked by the reviewing agent; the sample is fixed by the shard plan and known in advance)
- Framework version source: live index `https://docs.aws.amazon.com/wellarchitected/latest/framework/toc-contents.json`, read 2026-11-29 at about 11:18 UTC (time approximate), retrieval_method `https_toc_index`, 34,791 characters, manifest self-check valid. Units 7, Capabilities 57, Best practices 261; in scope: Reliability, 13 capabilities, 63 best practices. Status distribution: Implemented 12, Partially Implemented 21, Not Implemented 4, Not Applicable 18, Cannot Determine 8
- Evidence scope: code and IaC only, no AWS call was made. Org-level evidence: none. The `docs\` folder was excluded at the user's request and not opened. The run's scratch directory was created inside the working directory and its permissions were not restricted (owner-only mode could not be set on this file system)
- Evidence ledger: `D:\communityBuilder\wa-review-rerun\aws-well-architected-review-ledger\` — 16 shard files, 63 rows (one per in-scope BP: URL, retrieval_method, read proof, verbatim opening and tail quotes, status, evidence), spot-check.md

## Executive Summary
- **Date**: 2026-11-29
- **Workload**: stack-expiry, one CloudFormation template that gives stacks a time to live (EventBridge rule, Step Functions, EventBridge Scheduler, SNS, an SQS dead-letter queue and one CloudWatch alarm)
- **Business Criticality**: low (open-source utility for non-production accounts, not customer-facing, no SLA, single Region by design)
- **Lens Applied**: Serverless Applications Lens, Reliability pages only (the workload is fully serverless; see Lens Findings)
- **Packages Analyzed**: `D:\communityBuilder\stack-expiry` at `main` deadd44: `template.yaml`, `README.md`, `examples\` (5 files), `.gitignore`, `LICENSE` and the 8 commit messages
- **Capabilities Assessed**: 13/13 Reliability capabilities per live documentation (the framework has 57)
- **Findings**: 0 Critical, 0 High, 5 Medium, 7 Low
- **Overall Maturity**: 3 — the failure paths of a scheduled delete are covered (bounded retries, dead-letter queue, alarm, playbook) on managed multi-AZ services, but a failed state machine run, a missing subscriber or lost schedules can still leave a stack running with no notice (scored from Reliability, the only workload pillar in scope; Cloud Foundations is not included)

On the owner's two concerns: a delete that is refused or fails is now kept and announced, but three paths still end with a stack that silently stays (F01, F02, F04).

## Architecture Overview
```plantuml
@startuml
title stack-expiry (one account, one Region)

actor "Stack owner" as Owner

rectangle "AWS account / Region (trust boundary)" {
  component "CloudFormation\n(any stack tagged ttl)" as CFN
  queue "EventBridge default bus" as BUS
  component "StackEventsRule\n(4 stack statuses)" as RULE
  component "StateMachine\nStep Functions STANDARD, JSONata" as SFN
  component "EventBridge Scheduler\nScheduleGroup, one-time schedules" as SCH
  queue "SNS Topic" as SNS
  queue "SQS DeadLetterQueue\n(14 days)" as DLQ
  component "CloudWatch DeadLetterAlarm\n(queue depth > 0)" as ALARM
  component "IAM roles: EventsRole, StateMachineRole,\nSchedulerRole, DeletionRole" as IAM
}

Owner --> CFN : deploy with --tags ttl=2h
CFN --> BUS : Stack Status Change event
BUS --> RULE
RULE --> SFN : StartExecution (retry 5 / 3600 s)
RULE ..> DLQ : event that could not start it
SFN --> CFN : DescribeStacks (read tags)
SFN --> SCH : DeleteSchedule / CreateSchedule
SFN --> SNS : expiry set / invalid ttl / delete failed
SCH --> CFN : at expiry: DeleteStack (retry 3 / 3600 s)
SCH --> SNS : before expiry: warning
SCH ..> DLQ : call that failed
DLQ --> ALARM : ApproximateNumberOfMessagesVisible
ALARM --> SNS : ALARM state change
SNS --> Owner : email (optional subscription)
IAM .. SFN
IAM .. SCH

note right of SFN
  No alarm, log or trace on executions.
  A failed execution is not in the DLQ.
end note
@enduml
```
One template (`template.yaml`, 12 resources) and no functions or servers. A rule on the default bus sends finished stack operations to a Standard state machine, which reads the stack's `ttl` tag and creates two one-time schedules: one calls `cloudformation:DeleteStack` at expiry, one publishes a warning. Failed scheduled calls and undeliverable events go to an SQS queue watched by the only alarm; every notice goes to one SNS topic whose email subscription is optional. The schedules are the only state.

## Pillar Scorecard
| Pillar | Score (1-5) | Capabilities Assessed | Key Strength | Key Gap |
| -------- | ------------- | ------------------- | -------------- | --------- |
| Reliability | 3 | 13/13 | Every asynchronous hand-off has bounded retries and a dead-letter queue with an alarm, on Regional managed services declared in one template | A state machine run that fails after it starts is not retried, captured or announced |

## Per-Question Assessment
| ID | Capability | Status | Risk | Key Evidence |
| --- | --- | --- | --- | --- |
| REL01 | Manage service quotas and constraints | Partially Implemented | Low | 1 Implemented, 1 Partially Implemented, 2 Not Applicable, 2 Cannot Determine; worst REL01-BP01 |
| REL02 | Plan your network topology | Not Applicable | - | 2 Not Applicable (no public endpoint, no private network) |
| REL03 | Design your workload service architecture | Implemented | - | 1 Implemented, 2 Not Applicable |
| REL04 | Design interactions in a distributed system to prevent failures | Partially Implemented | Medium | 1 Implemented, 2 Partially Implemented, 1 Not Applicable; worst REL04-BP01 |
| REL05 | Design interactions in a distributed system to mitigate or withstand failures | Partially Implemented | Medium | 2 Implemented, 3 Partially Implemented, 1 Not Implemented, 1 Not Applicable; worst REL05-BP05 |
| REL06 | Monitor workload resources | Partially Implemented | Medium | 3 Partially Implemented, 3 Not Implemented, 1 Cannot Determine; worst REL06-BP03 |
| REL07 | Design your workload to adapt to changes in demand | Partially Implemented | Low | 1 Implemented, 1 Partially Implemented, 1 Not Applicable, 1 Cannot Determine; worst REL07-BP01 |
| REL08 | Implement change | Partially Implemented | Medium | 1 Implemented, 4 Partially Implemented; worst REL08-BP02 |
| REL09 | Back up data | Partially Implemented | Medium | 1 Partially Implemented, 4 Not Applicable; worst REL09-BP01 |
| REL10 | Use fault isolation to protect your workload | Implemented | - | 1 Implemented, 2 Not Applicable |
| REL11 | Design your workload to withstand component failures | Partially Implemented | Medium | 2 Implemented, 3 Partially Implemented, 2 Not Applicable; worst REL11-BP01 |
| REL12 | Test reliability | Partially Implemented | Low | 2 Implemented, 1 Partially Implemented, 2 Cannot Determine; worst REL12-BP04 |
| REL13 | Plan for Disaster Recovery (DR) | Partially Implemented | Medium | 2 Partially Implemented, 1 Not Applicable, 2 Cannot Determine; worst REL13-BP02 |

## BP Ledger (compact: every in-scope BP)
Reliability, 63 best practices in manifest order.

| BP ID | Status | Risk |
| --- | --- | --- |
| REL01-BP01 | Partially Implemented | Low |
| REL01-BP02 | Not Applicable | - |
| REL01-BP03 | Implemented | - |
| REL01-BP04 | Cannot Determine | - |
| REL01-BP05 | Cannot Determine | - |
| REL01-BP06 | Not Applicable | - |
| REL02-BP01 | Not Applicable | - |
| REL02-BP02 | Not Applicable | - |
| REL03-BP01 | Implemented | - |
| REL03-BP02 | Not Applicable | - |
| REL03-BP03 | Not Applicable | - |
| REL04-BP01 | Partially Implemented | Medium |
| REL04-BP02 | Implemented | - |
| REL04-BP03 | Not Applicable | - |
| REL04-BP04 | Partially Implemented | Low |
| REL05-BP01 | Partially Implemented | Medium |
| REL05-BP02 | Not Applicable | - |
| REL05-BP03 | Partially Implemented | Medium |
| REL05-BP04 | Implemented | - |
| REL05-BP05 | Not Implemented | Medium |
| REL05-BP06 | Implemented | - |
| REL05-BP07 | Partially Implemented | Low |
| REL06-BP01 | Partially Implemented | Medium |
| REL06-BP02 | Not Implemented | Low |
| REL06-BP03 | Partially Implemented | Medium |
| REL06-BP04 | Partially Implemented | Low |
| REL06-BP05 | Not Implemented | Low |
| REL06-BP06 | Cannot Determine | - |
| REL06-BP07 | Not Implemented | Low |
| REL07-BP01 | Partially Implemented | Low |
| REL07-BP02 | Not Applicable | - |
| REL07-BP03 | Implemented | - |
| REL07-BP04 | Cannot Determine | - |
| REL08-BP01 | Partially Implemented | Low |
| REL08-BP02 | Partially Implemented | Medium |
| REL08-BP03 | Partially Implemented | Low |
| REL08-BP04 | Implemented | - |
| REL08-BP05 | Partially Implemented | Medium |
| REL09-BP01 | Partially Implemented | Medium |
| REL09-BP02 | Not Applicable | - |
| REL09-BP03 | Not Applicable | - |
| REL09-BP04 | Not Applicable | - |
| REL09-BP05 | Not Applicable | - |
| REL10-BP01 | Implemented | - |
| REL10-BP02 | Not Applicable | - |
| REL10-BP03 | Not Applicable | - |
| REL11-BP01 | Partially Implemented | Medium |
| REL11-BP02 | Implemented | - |
| REL11-BP03 | Partially Implemented | Low |
| REL11-BP04 | Not Applicable | - |
| REL11-BP05 | Implemented | - |
| REL11-BP06 | Partially Implemented | Medium |
| REL11-BP07 | Not Applicable | - |
| REL12-BP01 | Implemented | - |
| REL12-BP02 | Implemented | - |
| REL12-BP03 | Cannot Determine | - |
| REL12-BP04 | Partially Implemented | Low |
| REL12-BP05 | Cannot Determine | - |
| REL13-BP01 | Cannot Determine | - |
| REL13-BP02 | Partially Implemented | Medium |
| REL13-BP03 | Cannot Determine | - |
| REL13-BP04 | Not Applicable | - |
| REL13-BP05 | Partially Implemented | Medium |

Evidence ledger: `D:\communityBuilder\wa-review-rerun\aws-well-architected-review-ledger\` (16 shard files, `spot-check.md`, and `lens.md`)

## Lens Findings (only if a lens was applied)
Lens: Serverless Applications Lens, found on the live Well-Architected documentation landing page and applied to its Reliability pages only, because this review is scoped to Reliability. Lens BP pages read: 4 / 4 (Foundations, Change management, Failure management, Limits; the Change management page says it has no practice unique to serverless applications). The lens prints the question IDs REL 1 and REL 2 only; other practices are named by their page title. Quotes and read proof are in `lens.md` in the ledger folder.

| Lens practice | Status | Risk | Key evidence |
| --- | --- | --- | --- |
| REL 1: How are you regulating inbound request rates? | Not Applicable | - | No API or function; the only input is the account's own stack events (`template.yaml:433-452`) |
| REL 2: Manage transaction, partial, and intermittent failures | Partially Implemented | Medium | Only DescribeStack retries (`template.yaml:249-253`); seven Task states have no Retry or general Catch |
| REL 2: Manage duplicate and unwanted events | Partially Implemented | Low | Unwanted events are filtered (`template.yaml:442`, `258-268`, `295`); a repeated create event fails on ConflictException (`316-338`) |
| REL 2: Orchestrate long-running transactions | Implemented | - | A state machine plus durable one-time schedules (`template.yaml:218-232`, `316-338`) |
| REL 2: Consider scaling patterns at burst rates | Cannot Determine | - | No burst test or estimate in the repository |
| Failure management | Partially Implemented | Medium | Dead-letter queue on the schedules and the rule (`template.yaml:336-337`, `366-367`, `451-452`); a failed state machine run is not captured |
| Limits | Cannot Determine | - | No review of burst limits and no load test in the repository |

Lens scorecard: 7 practices, 1 Implemented, 3 Partially Implemented, 1 Not Applicable, 2 Cannot Determine. The lens adds no finding of its own. Its gaps are those of F01 (the Failure management page describes "a Step Functions integration to save failed state runs and their state into a DLQ"), F03 and F06.

## Critical and High Risk Findings
None. No row in the BP ledger carries a Critical or High risk level, and discovery found no embedded instruction, so there is no review-integrity finding.

## Medium Risk Findings
**F01 — Reliability — A state machine run that fails is not noticed** (REL11-BP01, REL06-BP01, REL06-BP03). BP outcome (REL11-BP01): "You monitor every workload component independently across the application, infrastructure, and network layers." Evidence: `template.yaml:89-109` is the only alarm and watches the dead-letter queue; `template.yaml:218-232` gives the state machine no alarm, log or trace; no Task state in `237-402` has a general Catch. A run that fails after it started, for example on CreateExpireSchedule, leaves the tagged stack with no schedule and sends nothing. Impact Moderate, Likelihood Medium. Recommendation: alarm on ExecutionsFailed, ExecutionsTimedOut and ExecutionsAborted with the topic as action, and add a Catch on States.ALL that reports the stack and the error. Effort: low. Services: CloudWatch, Step Functions, SNS.

**F02 — Reliability — Notices may reach nobody, and one open dead letter hides the next** (REL11-BP06, REL06-BP03). BP outcome (REL11-BP06): "Alerts reach operations teams the moment thresholds are breached, such as error rate, latency, or other critical key performance indicators (KPIs)." Evidence: the email subscription exists only when `NotifyEmail` is passed (`template.yaml:19-22`, `40-46`; `README.md:121`); the alarm notifies on the change to ALARM only and stays there until a manual purge (`template.yaml:97-109`, `README.md:104`), so a second failed delete adds no notice. Impact Moderate, Likelihood Medium. Recommendation: require a subscriber and add an alarm on new dead letters (NumberOfMessagesSent). Effort: low. Services: SNS, CloudWatch, SQS.

**F03 — Reliability — A transient error or a half-finished update ends a run with no retry** (REL05-BP01, REL05-BP03, REL05-BP05, REL04-BP01). BP anti-pattern (REL05-BP01): "A partial transaction failure leaves the system in an inconsistent state." BP outcome (REL05-BP03): "Your retries use exponential backoff with jitter and a maximum attempt or elapsed-time limit." Evidence: only DescribeStack retries, on any error and without jitter (`template.yaml:249-253`); an update deletes the old schedules (`269-288`) before CreateExpireSchedule (`316-338`), which has no Retry or Catch; no TimeoutSeconds anywhere (`218-412`); the warning target has no RetryPolicy (`357-367`). Impact Moderate, Likelihood Low. Recommendation: Retry with backoff, jitter and a cap plus TimeoutSeconds on every Task state, and update the schedule instead of delete-then-create. Effort: low to medium. Services: Step Functions, EventBridge Scheduler.

**F04 — Reliability — Lost schedules are never rebuilt** (REL09-BP01, REL13-BP02, REL13-BP05). BP outcome (REL09-BP01): "Your recovery strategy defines, for each source, whether you back it up or reproduce it from another source." Evidence: the schedules in one group are the workload's only state (`template.yaml:111-114`); they are deleted with the stack (`README.md:137`), and only a new stack event creates one (`template.yaml:433-452`). After a remove-and-reinstall, or after a run lost under F01, tagged stacks stay with no schedule and no notice. Impact Moderate, Likelihood Low. Recommendation: a reconcile run that lists stacks carrying the tag and recreates missing schedules, written into a recovery section. Effort: medium. Services: Step Functions, EventBridge Scheduler, CloudFormation.

**F05 — Reliability — Nothing tests or gates a deploy** (REL08-BP02, REL08-BP05). BP anti-pattern (REL08-BP02): "Teams run tests manually outside the pipeline, so results depend on who remembers to run them." Evidence: `README.md:11` "no build step and no pipeline"; a deploy is a hand-typed command with parameters on the command line (`README.md:19-25`); the only functional test is a hand-run TestState copy of the ttl expression (`examples/test-state.json:2`, `README.md:76-80`). A broken definition would fail at run time, unseen because of F01. Impact Moderate, Likelihood Medium. Recommendation: CI that runs cfn-lint and TestState against the real state definitions on every commit. Effort: medium. Services: Step Functions TestState, CloudFormation.

## Low Risk Findings
| ID | Pillar | Title | Recommendation |
| --- | --- | --- | --- |
| F06 | Reliability | A repeated create event fails on the existing schedule (REL04-BP04; `template.yaml:316-338`) | Catch Scheduler.ConflictException on both create states and treat it as success; compute the expiry from the event time |
| F07 | Reliability | After its retries, a failed or refused delete waits for a person, and the alarm triggers no action (REL11-BP03, REL06-BP04; `README.md:120`) | Schedule one automatic later re-attempt before leaving it to the owner |
| F08 | Reliability | No logs, log analysis or tracing for the state machine (REL06-BP02, REL06-BP05, REL06-BP07; `template.yaml:218-232`) | Turn on execution logging at ERROR level with a retention period, and tracing |
| F09 | Reliability | No pause lever that keeps the schedules (REL05-BP07; `README.md:131-137`) | Document and test a pause, for example an explicit Deny of cloudformation:DeleteStack on SchedulerRole |
| F10 | Reliability | Failure tests are manual and cover one case (REL08-BP03, REL12-BP04; `examples/refused-delete-test.sh:34-64`) | Add cases for a failed run, a DELETE_FAILED stack and a rejected publish, and run them before each release |
| F11 | Reliability | The check after a deploy and the rollback step are not written down, and deploys are manual (REL08-BP01, REL07-BP01; `README.md:17-25`) | Add the post-deploy check and the rollback step to the README |
| F12 | Reliability | No list of the service quotas the tool depends on (REL01-BP01; `README.md:117-129`) | Add a short quota table with the usage per tagged stack |

## Cross-Pillar Trade-offs
1. **Reliability and cost or simplicity.** The design goal is one template with no functions and no pipeline (`README.md:11`) at close to no cost (`README.md:125-129`). F01, F05 and F08 add alarms, logs and a CI job, against REL11-BP01 ("You monitor every workload component independently across the application, infrastructure, and network layers."). Resolution: stay with configuration only. Each standard alarm costs what the existing one costs (`README.md:129`), and ERROR-level logging writes only when something fails.
2. **Automatic recovery and keeping a stack on purpose.** REL11-BP03 asks that "Automated actions remediate failures at each layer of the workload without manual intervention.", but termination protection and removing the tag are how an owner keeps a stack (`README.md:44-46`). Resolution: re-attempt automatically only after DELETE_FAILED, never after a delete refused by termination protection, and only once (F07).
3. **More detection and alert volume.** REL11-BP06 asks that "Alarms are actionable, and their volume is low enough that teams do not ignore them." An alarm on failed runs (F01) would also fire for the harmless duplicate-event failure of F06. Resolution: fix F06 together with F01.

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
| **Do First** (High Importance, Low Effort) | Implement immediately | F01, F02, F03 |
| **Plan** (High Importance, High Effort) | Schedule in roadmap, break into phases | F04, F05 |
| **Delegate** (Low Importance, Low Effort) | Batch together, assign to available team member | F06, F08, F09, F11, F12 |
| **Defer** (Low Importance, High Effort) | Revisit in next iteration | F07, F10 |

Importance follows what the owner said matters: a stack that silently stays, and being told when something fails.

### Solution Characteristics

- **F01** — SMART goal: by 2026-12-06 a run of the state machine that fails produces a notice on the topic within 5 minutes, shown by one forced failing run. Owner: repository owner. Simple: one alarm resource and one Catch per state. Two-way door: yes, configuration only. Pattern: CloudWatch alarm on the state machine's execution metrics.
- **F02** — SMART goal: by 2026-12-06 a deploy without a subscriber is refused or warned about, and two refused deletes ten minutes apart produce two notices. Owner: repository owner. Simple: a parameter rule and a second alarm. Two-way door: yes. Pattern: alarm on new messages, not only on depth.
- **F03** — SMART goal: by 2026-12-13 a search of `template.yaml` shows Retry and TimeoutSeconds on 8 of 8 Task states, and an update never leaves a stack without a schedule. Owner: repository owner. Simple: Step Functions' own Retry, no custom logic. Two-way door: yes. Pattern: retry with backoff, jitter and a cap.
- **F04** — SMART goal: by 2026-12-27 one reconcile run recreates the schedule of a tagged stack whose schedule was deleted by hand. Owner: repository owner. Simple: on demand first, scheduled later. Two-way door: yes, it only adds missing schedules. Pattern: reconcile derived state from its source.
- **F05** — SMART goal: by 2026-12-27 every commit to main runs cfn-lint and at least 6 TestState cases, and a failing case blocks the merge. Owner: repository owner. Simple: one workflow file. Two-way door: yes. Pattern: test and lint infrastructure as code in the pipeline.

## Prioritized Remediation Plan

### Quick Wins (< 1 week) — "Do First" quadrant
| Finding | Action | SMART Goal | Owner Suggestion | Effort |
| --------- | -------- | ----------- | ----------------- | -------- |
| F01 | Add an alarm on ExecutionsFailed, ExecutionsTimedOut and ExecutionsAborted with the topic as action; add a Catch on States.ALL to each Task state that reports the stack and the error | By 2026-12-06 a forced failing run yields a notice within 5 minutes | Repository owner | About 2 hours |
| F02 | Require a subscriber when deploying; add an alarm on NumberOfMessagesSent for the dead-letter queue | By 2026-12-06 two refused deletes ten minutes apart yield two notices | Repository owner | About 2 hours |
| F03 | Add Retry (throttling and server errors, BackoffRate, MaxAttempts, JitterStrategy FULL) and TimeoutSeconds to all 8 Task states; update the schedule instead of delete-then-create; set RetryPolicy on the warning target | By 2026-12-13 Retry and TimeoutSeconds are on 8 of 8 Task states | Repository owner | About half a day |

### Foundation (1-4 weeks) — "Plan" quadrant
| Finding | Action | Phases | Effort | Dependencies |
| --------- | -------- | -------- | -------- | -------------- |
| F04 | Reconcile run: list the stacks that carry the tag, recreate missing schedules, report the count; describe it as the recovery step in the README | 1 on-demand run; 2 daily schedule; 3 a metric and alarm for stacks past their expiry | 2 to 3 days | F06 (a create must accept an existing schedule) |
| F05 | CI workflow: cfn-lint, TestState cases for the ttl expression and each Choice, then deploy with parameters read from a committed file | 1 lint; 2 TestState cases; 3 deploy from CI | 1 to 2 days | A test account or TestState permissions for CI |

### Strategic (1-3 months) — "Plan" quadrant (complex)
| Finding | Action | Phases | Effort | Dependencies |
| --------- | -------- | -------- | -------- | -------------- |
| None | No finding needs a strategic programme at this size | - | - | - |

### Delegate (batch & assign) — "Delegate" quadrant
| Finding | Action | Owner Suggestion | Effort |
| --------- | -------- | ----------------- | -------- |
| F06 | Catch Scheduler.ConflictException on both create states | Repository owner | 30 minutes |
| F08 | Add LoggingConfiguration (ERROR level, a retention period) and TracingConfiguration to the state machine | Repository owner | 1 hour |
| F09 | README: how to pause all deletions and how to resume | Repository owner | 30 minutes |
| F11 | README: the check to run after each deploy and the rollback step | Repository owner | 30 minutes |
| F12 | README: quota table with the usage per tagged stack | Repository owner | 30 minutes |

### Deferred — Revisit Next Iteration
- F07: an automatic re-attempt changes behavior that owners rely on, because termination protection is how a stack is kept. Decide after F01 and F02 show how often deletes fail.
- F10: more failure tests are worth their cost once F05 gives them a place to run.

## Next Steps
1. Add the CloudWatch alarm on failed, timed-out and aborted runs of the state machine (F01).
2. Add a Catch on States.ALL to every Task state that publishes which stack could not be processed and why (F01).
3. Add Retry with backoff, jitter and a cap, and TimeoutSeconds, to every Task state (F03).
4. Require a subscriber and add the alarm on new dead letters (F02).
5. Run `examples/refused-delete-test.sh` twice in a row without purging, and once with a forced failing run, to confirm that each failure now sends its own notice (F01, F02).

Would you like me to:

- Deep-dive into a specific pillar with expanded analysis?
- Generate IaC templates to remediate a specific finding?
- Create a migration plan for a specific architectural change?
- Compare your workload against a specific WA Lens in detail?
- Turn these findings into guardrails (Config rules, alarms, permissions boundaries, SCPs, cfn-guard or CDK checks) that I deploy after you confirm and then test?
- Produce a WA Tool import for tracking in the AWS console? (Best practice IDs in this report come from the live framework and may not match the WA Tool's built-in lens.)

---

# Notes for the team lead (not part of the skill's report)

The review is complete: 63 of 63 Reliability pages read live, 0 unreadable, 0 unverified, spot-check 14 of 14. The report above was also sent to `main` in 4 numbered parts.

## The repository moved while I was reviewing
My review covers `main` at deadd44, which I read at about 13:15 local time when the working tree was clean. Since then:
- **13:46 local:** a new commit a7da4c7 landed on `main` ("Report both measured runs of the refused-delete test"), changing one line in `README.md` and one in `docs\`.
- **14:09 local:** the working tree was switched to branch `notify-each-dead-letter`, with 30 uncommitted added lines in `template.yaml` and a new untracked `examples/two-refused-deletes-test.sh`.

I did not make these changes and did not review them. The branch name suggests it addresses the second half of F02. Line numbers in this report refer to deadd44; I confirmed a sample of them with `git show deadd44:template.yaml` and `git show deadd44:README.md`. They will not match the current `template.yaml`.

## Ledger files written
All under `D:\communityBuilder\wa-review-rerun\aws-well-architected-review-ledger\`:
- `index.md`
- `S01.md` to `S16.md` (16 files, 63 rows)
- `spot-check.md`
- `lens.md`

## Coverage audit, scorecard and distribution
- **Framework source:** live `toc-contents.json`, read 2026-11-29 at about 11:18 UTC; 7 units, 57 capabilities, 261 best practices (FND 45, OPS 28, SEC 52, REL 63, PERF 26, COST 33, SUS 14).
- **Pages read:** 63 / 63 in scope, all by web fetch.
- **Unreadable or unverified:** none.
- **Scorecard:** Reliability 3 of 5, 13/13 capabilities.
- **Status distribution:** Implemented 12, Partially Implemented 21, Not Implemented 4, Not Applicable 18, Cannot Determine 8.
- **Gap rows:** 13 Medium, 12 Low, 0 High, 0 Critical.

## The six rows you asked for

| BP | Status | Risk | Evidence (as written in the row) | Recommendation |
| --- | --- | --- | --- | --- |
| REL05-BP04 | Implemented | none (not a gap row) | [Observed in code/IaC] template.yaml:53-57 dead-letter queue; 336-337, 366-367, 451-452 DeadLetterConfig on all three async targets; 89-109 alarm on depth > 0; 334, 450 event age 3600 s; 295, 381-391 ttl validated | none |
| REL11-BP01 | Partially Implemented | Medium | [Observed in code/IaC] template.yaml:89-109 the only alarm (dead-letter queue depth); 218-232 no alarm, log or trace on the state machine; 261-262, 392-402 DELETE_FAILED notice; a failed execution reaches neither the queue nor the alarm | Add a CloudWatch alarm on the state machine's ExecutionsFailed, ExecutionsTimedOut and ExecutionsAborted metrics that notifies the topic; also alarm on Scheduler calls that could not reach the dead-letter queue. |
| REL11-BP06 | Partially Implemented | Medium | [Observed in code/IaC] template.yaml:108-109 alarm notifies on the change to ALARM only; 19-22, 40-46 email subscription optional, empty by default; README.md:121 'With no subscriber, nobody is told'; README.md:104 cleared by a purge | Require a subscriber (make NotifyEmail or another endpoint mandatory) and add an alarm on the queue's NumberOfMessagesSent (Sum > 0) so each new dead letter notifies. |
| REL06-BP03 | Partially Implemented | Medium | [Observed in code/IaC] template.yaml:89-109 one alarm: queue depth > 0, Maximum, 60 s, AlarmActions only; it stays in ALARM until a manual purge (README.md:104), so a second dead letter raises no notice; none on failed executions (218-232) | Alarm on new dead letters (NumberOfMessagesSent Sum > 0) as well as on depth, add an alarm on ExecutionsFailed for the state machine, and send both to the topic. |
| REL11-BP03 | Partially Implemented | Low | [Observed in code/IaC] template.yaml:249-253, 332-334, 448-450 retries only; 392-402 DELETE_FAILED ends in a notice; README.md:120 "Nothing tries the delete again"; README.md:104 dead letters are fixed and purged by hand | After a DELETE_FAILED or a dead-lettered delete, schedule one later re-attempt automatically (for example a new one-time schedule in 1 hour) before leaving it to the owner. |
| REL05-BP03 | Partially Implemented | Medium | [Observed in code/IaC] template.yaml:249-253 the only Retry: any error (States.TaskFailed), 3 attempts, backoff 2, no jitter; 269-402 seven other Task states have none; 357-367 warning target has no RetryPolicy; caps 332-334, 448-450 | Add a Retry for throttling and server errors (BackoffRate, MaxAttempts, JitterStrategy FULL) to every Task state; do not retry validation or access errors; set RetryPolicy on the warning target. |

## Verified against the code versus inferred
- **Verified by reading the files at deadd44:** every `file:line` in the report and ledger, the 12 resources, the single alarm, the single Retry, the two Catch blocks, and the absence of TimeoutSeconds, LoggingConfiguration, TracingConfiguration, JitterStrategy, ClientToken and OKActions (searched in `template.yaml`).
- **Inferred, not verified (no AWS call was made):**
  - A CloudWatch alarm notifies only on a state change.
  - `States.TaskFailed` matches any task error except a timeout.
  - The Scheduler default retry policy applies to the warning target.
  - `NumberOfMessagesSent` rises for each dead letter sent directly to the queue.
  - A duplicate CreateSchedule returns ConflictException.
  - The managed services span Availability Zones.
  - All Impact and Likelihood ratings.
- **Taken from the README, not tested by me:** that Scheduler does not retry a refused delete, and the 2 minutes 40 seconds measurement.

## What I skipped, could not do, or did differently from the skill
1. **Page reads went through a relay.** There is no WebFetch tool in my tool list, only the harness's `web-fetch` subagent. I never saw the raw bytes; the read proof rests on the reported character counts, the quotes and the spot-check through the same path. Seven requests first returned a summary and were repeated.
2. **The index was read about a minute before the run id was assigned.** I fetched its first part as a capability test, so the index time is approximate.
3. **`corpus/findings.md` was not written.** The harness refused it ("Subagents should return findings as text, not write report files"), and I did not work around the refusal. The findings exist only in the report.
4. **`aws-well-architected-review-report.md` was not written**, per your instruction. The skill's "build in parts, read back" step was therefore not done; I composed the report directly and checked every cited BP ID against the progress file.
5. **The final message is not only the report.** The skill wants the report and its closing offer and nothing else; I appended these notes because you asked for them.
6. **I applied the Serverless Applications Lens (Reliability pages only).** The skill says to apply a lens when the workload clearly matches its documented scope, and I judged that it does. You did not ask for it; the Lens Findings section and `lens.md` can be ignored without affecting the 63 rows.
7. **Tail quotes were adapted in a few rows.** Where two pages in a shard ended with the same final list, I took another item from the same Resources section. Five tail quotes are under 80 characters because the final list has one short item. Five lens rows share one page and use different sentences of its last section.
8. **The `read:` line differs for web-fetch rows.** It gives the reported character count, since the tool has no end_index or truncated field.
9. **I cross-checked my hand counts of the inventory with the Grep tool.** The checks are still agent-checked, not machine-verified.
10. **The scratch directory could not be made owner-only** (`mkdir -m 700` failed on this volume). It sat inside `wa-review-rerun\`.
11. **Scratch directory and `.wa-review-run` pointer are deleted**, as the skill's cleanup step requires. The manifest, inventory and progress file are no longer on disk; their counts are in the report.
12. **Guardrails offer:** declined as instructed. The offer text is printed because the report format ends with it; nothing was created or deployed.
13. **Earlier review:** I did not open `docs\` or the other excluded folders. `git ls-files` listed the `docs\` file names, and `README.md:108` and two commit messages mention an earlier finding "REL-F01" on REL05-BP04. I saw those because they are in scope and did not use them as evidence.

## Judgement calls you may want to check
- **REL05-BP04 is Implemented.** All three asynchronous targets have a dead-letter queue, there is a depth alarm, and event age is capped. The remaining weakness (a failed run is not captured, one dead letter hides the next) is recorded under REL11-BP01, REL06-BP03 and REL11-BP06.
- **No High or Critical finding.** I rated "a tagged stack silently stays" as Impact Moderate and did not apply the skill's "consumer with no dead-letter queue, Likelihood High" anchor to failed runs, because the delivery path does have a queue and an alarm. Applying it would make F01 High.
- **REL12-BP02 is Implemented on the strength of one documented cycle** (failure written up, cause, fix, new test).
