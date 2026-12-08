---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 2719563adb83217f
---
GROUP-18 test review (TASK-110..120). Read-only; sampled e2e, LiveView, coach, anthropic, design-system and data-case hunks, the Red-Run Evidence blocks, and agent-decisions.

Seams (test side): Coach LiveView to Coach.Tools.dispatch to Learners/Paths (the four "elsewhere" tests drive the real dispatch, select by id): PASS. Paths PubSub to Goal/Profile LiveViews: PASS. Coach producer via Req.Test: PASS. Anthropic failure rows: PASS.

REQUIRED FIXES (as returned)
1. Missing red-run evidence for the gap and progress "elsewhere" tests (gap_live_test.exs, progress_live_test.exs; TASK-118). Confidence 80.
   Orchestrator note: TASK-118's manifest records that these two tests pass at the base because those pages already subscribed, that the evidence is the full base pass at 3c2ef35 (55 of 55), and that the one-move gate switch was logged in docs/agent-decisions.md under the tightened/working-behaviour tests rule. This is covered by the standing evidence rule, so the orchestrator downgrades it to non-blocking.
2. test/e2e/motion_and_theme_test.exs (reduced-motion E8 test, diff ~16155): `assert computed(conn, @watch_animate) >= 0` cannot fail (row count). Delete or make it a real check. Confidence 90. CONFIRMED against the diff.
3. test/e2e/motion_and_theme_test.exs (E8 "a goal row put back after mount fades in, and the rows of the first render do not", diff ~16109-16124): the name claims first-render rows do not fade but nothing asserts it. Assert first-render ids absent from window.animated, or rename. Confidence 85. CONFIRMED against the diff.

NON-BLOCKING
- Known item 3 (goal-row e2e teardown noise, motion_and_theme_test.exs ~16056-16109): CONCERN (60). The undo broadcast triggers a plan-changed reload that may still be querying when the sandbox owner exits; end on a DOM state set after the reload.
- Known item 1: PASS as documented (docs/agent-decisions.md C2). Known item 2: PASS; limit logged, tests do not claim it.
- profile_live_test.exs ~18451 "profile page keeps the CV line" asserts only #coach-starter-0 (75): assert the CV line id or rename.
- progress_live_test.exs ~20891: expected value from Rubric.levels(), same data the page renders (55).
- progress_live_test.exs ~20976: th[scope=col]:nth-child(4):last-child restates the column layout (low); prefer data-col ids.
- coach_live_test.exs ~18441: `CoachPage.empty(:gap) != CoachPage.empty(:profile)` asserts the module's own data (low).
- layout_test.exs ~15944-15964: three near-duplicate bordered-box tests (low); merge with a parameter.
- design_system_test.exs ~17920: signal-red test pins file names (low); font-served test is a static licence guard (acceptable).
- Red-run entries are mechanical (no case named); hand-run lists in Implementation Notes carry case-level evidence.
