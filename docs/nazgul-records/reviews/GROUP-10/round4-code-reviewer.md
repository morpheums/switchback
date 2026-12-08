---
verdict: CHANGES_REQUESTED
confidence: 88
review_token: 9c76b7ba063af7f9
---

GROUP-10 round 4 (TASK-060, docs only). Read-only.

BLOCKING (HIGH, confidence 90): docs/owner-todo.md:85 "Two empty folders sit next to the project: ~/[folder] and ~/[folder]" carries tilde home-folder paths from the old list (old line 113) into the rewritten file. Fix: drop the two paths, keep the point, e.g. "Two empty folders sit next to the project's parent, left by an earlier unquoted path with a space. Delete them if they are yours; the build may not write outside this folder." Re-grep the four files for ~/[folder] /Users/, /home/, /private/.

PASS: README failure table 14/14, every cited test name exists (rows 1-14 across coach_live_test, anthropic_test, retry_test, loop_test, tools_test, coach_history_test, github_test, import_test); Extensions built/not-built true (tiers.ex, distance_badge.ex, paths.ex, planning/diff.ex, path_live.ex:605-612, router.ex:34, 20-26, 47-53, calendar.ex, api_controller.ex:38, telemetry.ex:74-85; no target-repo goal, focus timer or streaming); work log consistent; README covers design 8, defaults match config/runtime.exs:5-7, /tidewave 403 matches keyless_dev_tools.ex; draw-in note accurate (app.css:182-184). Resolved and correctly dropped: UX-21, UX-28, GoalBand, learner_id index, seed.ex. TASK-063 drop recorded in agent-decisions, task IN_REVIEW.

CONCERN (LOW, confidence 60): minor dropped owner checks: TASK-049 "I already know X" / "Drop Y" buttons, TASK-047 "Skipped, you know it:" check, "Start redesign pending" note, TASK-005 rough edges, unpinned mix concern, one-letter a in validate_not_self (still at prerequisite.ex:23, transfer.ex:26).
