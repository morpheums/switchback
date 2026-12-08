# GROUP-2 review: TASK-061 CHANGES_REQUESTED (cycle 1)
Required changes (all docs/design only; owner look unchanged):
1. docs/design/screens.html:383 and :402: row dim opacity .8 drops muted and transfer text below 4.5:1. Use .9 (or dim by colour). Update DESIGN.md 1.6 and 3.14 and docs/design/README.md to the same value and claim.
2. docs/design/screens.html:843-850 (Have against need): change ul/li to a table with caption and th scope; add sr-only "level N of target M" per row; make DESIGN.md 3.16 and 3.19 match the markup.
3. DESIGN.md:531 and docs/design/screens.html:762: "Read 10 of 10 repos · 1 skipped" becomes "Read 9 of 10 repos · 1 skipped: timed out".
4. DESIGN.md:301: continue heading "18/600" becomes "`lead` 17/600" (matches 1.4 and the mock).
Non-blocking (fix if cheap): DESIGN 1.1 1:1 token claim vs mock (--text-figure, line-height and weight tokens); learning-path.html role=status on path-changed banner (:593), aria-label state on AI toggle (:554), focus after keyboard reorder (move()), aria-describedby for disabled composer, 24x24 hit area on level meter cells, inert behind the <1180px drawer, rail__label as span.
Architect notes for later tasks: TASK-030 should skip or amend Planning.Layout (6.1) since route rows replace the map; route-row data should be a pure Planning shape; connected highlighting driven by one assign (pinned step).
Security: APPROVE, no leaks, D12 accurate, worklog 181 lines.

## Cycle 2: APPROVED
Non-blocking, fix when convenient: DESIGN.md:15 rule 3 headline too broad; Progress numeric column heads lack units (screens.html:851); dimmed step badges lack line-graph ring (screens.html:362-363, learning-path.html:363-364); name dim rule missing on learning-path .toc__name h3 or narrow DESIGN.md:242; ellipsised names lack title.
