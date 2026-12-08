---
verdict: APPROVE
confidence: 78
review_token: 4d2406a5953e2a2b
---
# TASK-080 round 2 review (code-reviewer)
Round-1 findings all FIXED: dead Rubric.names/0 now used (skills.ex:128-129, profile_live.ex:25, goal_live.ex:15); GoalLive duplicate names removed; defdelegate placement fixed; cv_test assertions strengthened.
- Rescue (learners.ex:196-212): PASS on placement (outside Repo.transaction, which rolls back and re-raises), narrowness (Exqlite.Error only), visibility (count reaches the page).
- CONCERN (MEDIUM, conf 65) learners.ex:210-211: `_ in Exqlite.Error -> :error` drops the message/statement and logs nothing. Fix: log Exception.message(e) once (Exqlite messages carry no credentials), or drop the rescue and let it crash to the handle_async {:exit,_} path. Silent counting alone is the weaker option.
- Nil safety for years: PASS at every consumer (profile_live.ex:465, 508, 520, 1042, 1132; coach/tools.ex:442; api_json.ex:59; learners.ex:241; profile_skill.ex:35; evidence.ex computes its own span).
- Tests/comments PASS (one added comment intake.ex:140, one line).
