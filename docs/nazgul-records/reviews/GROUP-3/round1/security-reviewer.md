---
verdict: APPROVE
confidence: 82
review_token: d44ee243d1505777
---
# Security review GROUP-3 (condensed from the returned review)
No blocking issue. Learner scoping holds in every Learners function (scope-first, learner_id never from params). put_profile_skill, add_goal_skill, resolve_rows and set_order_preferences all refuse another learner custom skill (skill_visible?). get_skill! is reached from client input only in ProfileLive add_result, then gated by put_profile_skill; get_by_name and search filter learner_id IS NULL. Resume token: Phoenix.Token, own salt, 180d, stateless; login renews session; POST /start and DELETE /start-over behind CSRF. Program-set fields never cast on Goal/GoalSkill/Learner. No raw/1.
Non-blocking:
- TASK-011 profile_skill.ex:30 casts source/confidence/evidence (conf 60); keep out of cast before coach tools land.
- TASK-010 GET /resume/:token puts a bearer token in the logged path (55); filter it.
- TASK-010 endpoint.ex:7-12 cookie has no secure/max_age (55).
- TASK-014/015 String.to_integer and get_skill! on client ids crash the LiveView (70, availability only).
- TASK-014 update_row upserts for any visible skill, own learner only (50).
- Out-of-scope candidate: add a learner-scoped Skills.fetch_skill/2 before coach tools.
