---
verdict: CHANGES_REQUESTED
confidence: 80
review_token: 0da8677febef354b
---
QA review of TASK-072.
BLOCKING (HIGH, conf 80) nazgul/tasks/TASK-072.md:37 and :66 vs :82/:89/:96 and :104-174: red-run evidence does not show behavioural reds. Every capture reads "FAILED (exit 1) ... without naming a case", per-file section absent, run in a detached base worktree (4-24 s, mix from /opt/homebrew, no deps prepared), so it fits a compile/dependency failure rather than a failing assertion. Line 37 says E4/E7/E11 behavioural reds are "backed by the RED captures" of path_live_test, tools_test, goal_live_test; they are not. Line 66 says no red runs were made for test/e2e/* yet entries exist, and claims journeys "pass at base except E4/E7/E11", which cannot have been observed. Fix: re-capture the three product-fix tests (cases: "a budget saved elsewhere updates the minutes the page states", "a tool that changes the plan tells the open pages", "with no saved goal, picking the stack sends focus on to the next step") with deps present so each names its case; rewrite lines 37 and 66 to say exactly what each capture shows.
Non-blocking:
- motion_and_theme_test.exs:37-44 E8 compares raw token oklch(...) with computed backgroundColor; serialisation mismatch risk (conf 55).
- failure_rows_test.exs:95,70-77 row 12 assertion (budget stays 20) cannot fail since the held stub never returns a tool call; rename or add a partial tool use (conf 60).
- tools_test covers 1 of 6 @plan_inputs tools (conf 65).
- two_tabs_test.exs:6-22 uses PlaywrightEx directly (transitive dep) (conf 45).
PASS: ids not sleeps; 11 s toast wait bounded (undo_toast_test.exs:26, 8 s timer + 3 s margin); fixtures synthetic; fake key; async: false; product-fix tests guard the named bugs; artifacts under _build.
