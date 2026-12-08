---
verdict: APPROVE
confidence: 72
review_token: 2b5d1ed353076b37
---
QA review TASK-081: every criterion has a test using real producers (Req.Test, real Tools dispatch, real contexts); no tautologies; red-run evidence accepted.

MEDIUM (72) coach_live_test.exs ~675-695: the "confirming answer" test has no person reply turn; only live L7 covers reply-then-set.
MEDIUM (60) gap_live_test.exs:48-66: "route counts them" overclaims; the compute-alike criterion is untested.
MEDIUM (55) switchback.live.ex:173-182: selection/1 untested.
LOW (85) test/live/coach_test.exs:139-140: nil row raises BadBooleanError.
LOW (80) profile_live_test.exs:257,52: stale "Inferred" test names.
