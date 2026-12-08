---
verdict: CHANGES_REQUESTED
confidence: 88
review_token: d44ee243d1505777
---
# QA review GROUP-3 (condensed)
BLOCKING:
1. TASK-007 test/switchback_web/design_system_test.exs:2 uses ConnCase async: true, which starts the SQLite sandbox (HIGH, 92). Use async: false.
2. TASK-013 test/switchback_web/live/start_live_test.exs:20-24 CV door focus assertion matches focus-visible classes and cannot fail for JS.focus (85). Assert the phx-click attr on #door-cv.
Non-blocking: layouts "in order" test never asserts order (TASK-008); raw-HTML assertions; sticky test does not compare pids; red-run entries file-level only; untested error branches; add_result overwrites an already-held skill at level 1 (real bug, TASK-014, 70) with no test; base changeset boundaries 9/241 untested; GoalBand not mounted by a page.
