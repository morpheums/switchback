# GROUP-1 consolidated feedback, round 2 (TASK-001..004)

Pre-checks: test (81 passed), format, compile --warnings-as-errors, smoke all pass.
Verdict: APPROVED. Six of six reviewers APPROVE (architect 93, code 86, security 92, qa 82, db 88, frontend 96). Round-1 blocking finding resolved and confirmed by security. Round-1 reviews kept in round1/.

## Non-blocking concerns (logged to docs/owner-todo.md)
- skill.ex: dead validate_number(:kit_id) in changeset/2 (db 85).
- validate_not_self: rename one-letter a (code 70).
- Migration comment: TASK-009 must drop the learner_id index before rebuilding skills (db 70).
- Red-run evidence for round-2 tests has no case lines and points at the base SHA (qa 70).
- Hard-coded 53/41 overlay counts in seed_test; stale goal_templates! doc (code/qa 55-60).
- ProfileSkill casts source/confidence; recheck with coach tools (security).
