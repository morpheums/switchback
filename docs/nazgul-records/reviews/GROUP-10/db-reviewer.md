---
verdict: APPROVE
confidence: 85
review_token: 23b9af38300ae1f3
---
Test-only change; no lib/ or priv/ edits. Blocking findings: none.

Non-blocking:
1. Lost FK guards, LOW, confidence 70. learners_test ("skills.learner_id references learners") and schemas_test ("SQLite reports a missing parent as a raised constraint error") were removed. The constraints still exist (priv/repo/migrations/20261205175100_create_learners.exs:19-21, create_skills.exs:9), but no test proves the FK is enforced on SQLite. Optional: restore one FK-raises test for learner_id.
2. Lost unique_constraint test, LOW, confidence 70. "kit_id is unique" was removed; lib/switchback/skills/skill.ex:48 and the kit_id unique index (create_skills.exs:21) are untested. Seed idempotency is still guarded by seed_test.exs:45-50. Optional one-line re-add.
3. Table-name interpolation in the CV scan (start_live_test.exs:70-78) builds SELECT * FROM "table" from sqlite_master; names come from the catalogue, not user input. Acceptable.
4. Plug internals in the CV test (start_live_test.exs:283-292) could break on a Plug upgrade. LOW, confidence 50.

Checked: every DB-touching test module is async: false (DataCase/ConnCase modules, plus skill_icon_test); async: true modules do not call Repo. No hunk adds async: true. Agent.start_link replaced by start_supervised! (anthropic_test:139, loop_test, CoachScript). Remaining coverage: slug uniqueness incl. case (schemas_test), shared-name uniqueness (skills_test:14), prerequisite self/duplicate (schemas_test:60,67), transfer self/duplicate (:96,101), percent 1-90 (:78), learner scoping (profile_skills_test:131, skills_test:81-128). The CV-never-stored scan asserts the evidence "CV: five years" is found before asserting the marker is absent, so an empty scan cannot pass; it runs in the sandbox connection of an async: false module. Row-10 deadline test makes exactly 3 requests; row-5 loop test asserts the write is kept (one transaction per tool call). README failure-row names match.
