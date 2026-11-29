# Spot-check — run 20261129T111914Z-r7k2 — CONFIDENTIAL

Fixed sample: the first BP of shards S01, S04, S05, S07, S08, S10, S12, S13, S15 and S16 (S = 16; S01 plus positions ceil(i x 16 / 10) for i = 2..10), plus the first 5 web_fetch rows in manifest order (REL01-BP01 to REL01-BP05; REL01-BP01 is already in the first group). No page_unreadable row exists. Each page was fetched again in full with the web-fetch tool (the tool that read it; this session has no aws___read_documentation) and the row's quotes were compared with the text returned. Every sampled row is a web_fetch row, so the length column compares the character count the tool reported for the first read with the count it reported for the re-read. Agent-checked, not machine-verified.

| BP ID | shard | outcome quote found | tail quote found | total_length row / now | pass |
|---|---|---|---|---|---|
| REL05-BP01 | S01 | yes (also antipattern_hit found) | yes | 7841 / 7841 | pass |
| REL11-BP05 | S04 | yes | yes | 7921 / 7921 | pass |
| REL06-BP01 | S05 | yes (also antipattern_hit found) | yes | 9304 / 9304 | pass |
| REL04-BP01 | S07 | yes | yes | 9893 / 9893 | pass |
| REL01-BP01 | S08 | yes | yes | 9892 / 9892 | pass |
| REL02-BP01 | S10 | yes | yes | 12221 / 12221 | pass |
| REL08-BP01 | S12 | yes | yes | 8452 / 8452 | pass |
| REL09-BP01 | S13 | yes | yes | 9141 / 9141 | pass |
| REL12-BP01 | S15 | yes | yes | 8180 / 8180 | pass |
| REL13-BP01 | S16 | yes | yes | 7535 / 7535 | pass |
| REL01-BP02 | S08 | yes | yes | 8306 / 8306 | pass |
| REL01-BP03 | S08 | yes | yes | 7756 / 7756 | pass |
| REL01-BP04 | S09 | yes | yes | 8532 / 8532 | pass |
| REL01-BP05 | S09 | yes | yes | 7417 / 7417 | pass |

Totals: 14 sampled, 14 passed, 0 failed, 0 shards redone, 0 unreadable lines.

Notes: REL12-BP01 and REL13-BP01 were re-read within about 15 minutes of their first read, so the web-fetch tool may have answered those two from its own cache. Two re-read requests (covering REL09-BP01, REL01-BP02, REL01-BP03, REL01-BP04 and REL01-BP05) first came back as a summary, not page text; they were repeated and the repeat returned the full pages used above.
