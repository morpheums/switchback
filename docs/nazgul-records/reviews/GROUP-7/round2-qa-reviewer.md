---
verdict: CHANGES_REQUESTED
confidence: 80
review_token: 87a676aba8f79999
---
# QA review GROUP-7 round 2
Fixed: F2 (row 10 name), F3 (@await 2_000 on every render_async), F4 (deleted), F6 (padding trimmed). New spend-limit (row 4) and stale-reply tests guard real behaviour and can fail. Design 5.7 rows 1-14 each have a "failure row N:" test; spend limit is row 4 (rate limit row, "not retried when the spend limit is reached").
Blocking (conf 80): TASK-037, loop_test.exs:183-200 (row 12). Loop.run is a pure function of history, so rerunning it with the same argument always sends [Earlier, Hello]; the test cannot fail for the regression it names. Pin the seam instead: a tool_use turn then a 529 cut-off through Coach.run or CoachLive, then a follow-up send whose request carries only the completed prior history; assert the request messages.
Non-blocking: describe "rows no LiveView test reaches" is misnamed (only :timeout is unreached); retry_test.exs:67 grouped name (F10); row-4 live test title "stops at once" needs a request count or a rename; F7, F8, F9, F11, F13, F14 carried forward.
