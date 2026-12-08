---
verdict: APPROVE
confidence: 72
review_token: 4d2406a5953e2a2b
---
# TASK-080 round 2 QA review (verified in test source, nothing run)
- CONCERN (MEDIUM, conf 70) learners.ex:158-163; intake.ex:113-125; start_live.ex:185-210; import_test.exs:124-167: the deleted partial-save test was right about the write side, but a mixed saved+failed result can still come from validation; only the context test learners_test.exs:192-199 (years: 500.0) covers it, and GitHub rows (years nil) can no longer produce that invalid row. Page-level "Added N ... M could not be saved" wording untested. Not design-required (5.7 has no such row). Fix: an Intake-level mixed test via a real producer, or note in agent-decisions that the branch is defence only. Do not reintroduce the old test as it was.
- CONCERN (LOW, 65) import_test.exs:134,146 assert only "could not be saved", not "3 skills could not be saved."
- CONCERN (LOW, 60) import_test.exs:21-26,124-136: trigger test proves nothing saved, not rollback of earlier rows; rename or trigger on the last skill.
- CONCERN (LOW, 60) learners.ex:210-211: rescue silent and broad.
- CONCERN (LOW, 80) import_test.exs:151-167: test name "counts the failure apart from skills outside the catalogue" sets up no outside skill (asserts outside: 0).
- CONCERN (MEDIUM, 55) manifest red-run block: import_test.exs generated entry names no case; case attribution is hand-capture only (tooling gap).
- PASS: trigger tests are real red tests (async: false, sandbox DDL); years-nil test (import_test.exs:211-222) and #skills-table[data-no-years] (line 61) guard behaviour; Req.Test stubs; no sleeps; no keys.
Out-of-scope candidate: red-run block never names cases for .exs files (tooling).
