---
verdict: CHANGES_REQUESTED
confidence: 82
review_token: 87a676aba8f79999
---
QA review, GROUP-7. Rows 1-12 have passing tests in this group; rows 13-14 live in github_test/import_test (outside the group).
Blocking: F2 row-10 test mislabelled "failure row 9" (coach_live_test.exs:334, TASK-038); F3 render_async default 100 ms flaky, fix now for the whole file (TASK-038); F4 vacuous "every kind gets a decision" (retry_test.exs:73, TASK-034); F5 vacuous assertion loop_test.exs:184 (TASK-037); F6 copy/icon/CSS-class padding coach_live_test.exs:364-412 (TASK-038); F1 red-run entries name no case (process; coordinator-owned, see rule 14, not a task code fix).
Non-blocking: F7 stub tasks never released; F8 session seam not pinned by a learner effect; F9 Agent.start_link instead of start_supervised!; F10 misnamed tests, Enum.random([:bogus]), grouped "rows 8,10,11,12" name; F11 deadline assertion weakened; F12 loop-level invalid-input assertion; F13 commit gate silent on success, smoke fixture test duplicate, CI has no evidence; F14 owner-todo overclaims demo test.
