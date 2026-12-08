# GROUP-3 consolidated feedback (CHANGES_REQUESTED)

Cross-check note: adversarial cross-checks were not dispatched. The orchestrator checked DB finding 1 itself and refuted it: the test sets learner_id on the struct, so the cast is not involved, and the suite passes. All other blockers are cheap, verifiable fixes and stay blocking.
No security finding is blocking, so block_on_security_reject does not apply.

## Blocking, by owning task
- TASK-007: design_system_test.exs:2 async: true on a ConnCase (SQLite). Use async: false.
- TASK-009: learner.ex changeset/2 minutes 1..480. Make 10..240 (drop minutes/weekdays from its cast; only budget_changeset sets them). Add 9/241 boundary tests.
- TASK-011: list_profile/1 preload :skill; ProfileSkill unique_constraint([:learner_id,:skill_id]).
- TASK-012: list_goal_skills/2 preload :skill; unique_constraint on GoalSkill [:goal_id,:skill_id] and Goal :learner_id; dedupe rows in set_goal and use Repo.insert with rollback, not insert!.
- TASK-013: start_live_test.exs:20-24 CV focus assertion cannot fail; assert #door-cv phx-click attr.
- TASK-014 (profile_live.ex): read row.skill, drop get_skill! in build_row; match every Learners write result and flash on error; Integer.parse and non-bang skill lookup for client ids; add_result must refuse an already-held skill (it resets the level to 1); #search-empty state plus test.
- TASK-015 (goal_live.ex): same four items (row.skill, match remove_goal_skill result, safe id parsing, #search-empty plus test).
- TASK-008, TASK-010: no blocking findings; stay IN_REVIEW.

## Non-blocking
See each reviewer file. Notable: resume token in logged path and cookie secure/max_age (TASK-010); casts of source/confidence/evidence (TASK-011); order-preference exists? per id; set_goal drops missing template skills silently; GoalBand not mounted and does string parsing; error shown beside field, 24px radio targets, focus after remove; ~p for stage paths; layouts order test; red-run attribution is file-level.
