# Spot-check — run 20261129T085855Z-r7q4 — CONFIDENTIAL

Fixed sample from the shard plan (16 shards): the first BP of shards S01, S04, S05, S07, S08, S10, S12, S13, S15 and S16, plus the first 5 web_fetch rows in manifest order (REL01-BP01 to REL01-BP05; REL01-BP01 is in both groups). No page_unreadable row exists. 14 distinct pages, each fetched again with the web-fetch tool (one fresh fetch per page). For each page the fetch agent reported the fetch status and length and, for every recorded quote, whether it is on the page verbatim, in which section, and its first and last eight words; the reviewing agent compared those with the ledger row. Agent-checked, not machine-verified.

| BP ID | shard | outcome quote found | tail quote found | total_length row / now | pass |
| --- | --- | --- | --- | --- | --- |
| REL11-BP01 | S01 | yes (Desired outcome); anti-pattern quote also found | yes (end of Resources, page ends there) | 11091 / 11091 | pass |
| REL06-BP05 | S04 | yes (Desired outcome) | yes (end of Resources, page ends there) | 6393 / 6393 | pass |
| REL05-BP01 | S05 | yes (Desired outcome); anti-pattern quote also found | yes (Related videos, page ends there) | 7841 / 7841 | pass |
| REL04-BP01 | S07 | yes (Desired outcome); anti-pattern quote also found | yes (end of Resources, page ends there) | 9893 / 9893 | pass |
| REL01-BP01 | S08 | yes (Desired outcome) | yes (Related tools, page ends there) | 9892 / 9892 | pass |
| REL02-BP01 | S10 | yes (Desired outcome) | yes (Related workshops, page ends there) | 12221 / 12221 | pass |
| REL08-BP01 | S12 | yes (Desired outcome) | yes (Related tools, page ends there) | 8452 / 8452 | pass |
| REL09-BP01 | S13 | yes (Desired outcome) | yes (end of Resources, page ends there) | 9141 / 9141 | pass |
| REL12-BP01 | S15 | yes (Desired outcome) | yes (Related examples, page ends there) | 8180 / 8180 | pass |
| REL13-BP01 | S16 | yes (Desired outcome); anti-pattern quote also found | yes (Related videos, page ends there) | 7535 / 7535 | pass |
| REL01-BP02 | S08 | yes (Desired outcome) | yes (Related tools, page ends there) | 8306 / 8306 | pass |
| REL01-BP03 | S08 | yes (Desired outcome); anti-pattern quote also found | yes (Related tools, page ends there) | 7756 / 7756 | pass |
| REL01-BP04 | S09 | yes (Desired outcome) | yes (Related tools, page ends there) | 8532 / 8532 | pass |
| REL01-BP05 | S09 | yes (Desired outcome) | yes (Related tools, page ends there) | 7417 / 7417 | pass |

Totals: 14 sampled, 14 passed, 0 failed, 0 shards redone; unreadable lines: 0. No sampled page has a "See also" section after its Resources section.
