---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 9c76b7ba063af7f9
---

GROUP-10 round 4 QA review (TASK-060, docs only). Read-only.

BLOCKING (HIGH, confidence 85): docs/owner-todo.md:85 reads "Two empty folders sit next to the project: ~/[folder] and ~/[folder]" Home-folder paths in a tracked file. Base file had it; rewrite carried it over. Fix: path-free sentence, e.g. "Two empty folders sit beside the project's parent folder, dated before the build. Delete them if they are yours; the build may not write outside this folder." Rest of the four files: no /Users/, /home/, emails, sk-, ghp_, github_pat_ (agent-decisions.md:315 /Users/<name>/ is a placeholder).

PASS: README failure rows 14 of 14, each cited test exists and asserts its behaviour (anthropic_test:80,88,98,108,119,126,138,153,166; retry_test:24-45; loop_test:167,183,191,204,212; coach_live_test:210,401,434,445; tools_test:295; coach_history_test:58; github_test:192-202,215,252,270; import_test:100). Extensions built/not-built and the work log row are true (tiers.ex, distance_badge.ex, paths.ex, planning/diff.ex, calendar.ex, api_controller.ex, telemetry.ex; routes router.ex:20-25, 34, 47-53; no focus timer, streaming or goal-from-repo). Work log 182 lines. README covers design 8. GoalBand gone from lib/, TASK-009 learner_id index dropped by migration 20261205175100, @keyframes draw at assets/css/app.css:183.

CONCERN (LOW-MEDIUM, confidence 70): dropped owner items that may still be open: TASK-047 browser check (skipped line and "Helped by" column at 1440 and 390 px); TASK-057 recorded learner (use Express.js and React.js for the recording); TASK-032 (deleted have-against-need chart, restore?); UX-21 and UX-28 notes; TASK-005 rough edges (defensible, D12); smaller: smoke-run "429 not provoked", TASK-059 pass 3b "Goal trail" check, unpinned mix note. TASK-063 rule question dropped with reason "in review" (matches tasks/TASK-063.md IN_REVIEW). Suggested: restore TASK-047 and TASK-057 items and name the other dropped items in the agent-decisions entry.

CONCERN (confidence 60): loop_test.exs:204 and coach_live_test.exs:434 are both labelled "step cap" but the loop-cap test uses max_turns; label mismatch only.
