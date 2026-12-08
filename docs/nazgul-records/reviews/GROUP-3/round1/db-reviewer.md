---
verdict: CHANGES_REQUESTED
confidence: 88
review_token: d44ee243d1505777
---
# DB review GROUP-3 (condensed)
BLOCKING:
1. (REFUTED by orchestrator, not blocking) claim that skills FK test cannot pass: test sets learner_id on the struct, not via cast, and the suite passes (217). Real, non-blocking residue: skill.ex:17 keeps field :learner_id rather than belongs_to.
2. TASK-011/TASK-012 missing unique_constraint on ProfileSkill [:learner_id,:skill_id], GoalSkill [:goal_id,:skill_id], Goal :learner_id; set_goal with duplicate skill ids raises via insert! inside transaction (learners.ex resolve_rows/insert_goal_skill) (MED-HIGH, 85).
3. N+1 in list_profile/list_goal_skills consumers (92).
4. minutes range mismatch, no DB check (known).
Non-blocking: last_seen_at in Learner cast (TASK-009); set_order_preferences one exists? per id; get_by_name inside for-loop; two non-transactional writes in update_row/add_skill; lossy down migration; no DB range checks.
