---
verdict: APPROVE
confidence: 82
review_token: 4d2406a5953e2a2b
---
# TASK-080 round 2 database review
No blocking finding. Verified in learners.ex, intake.ex, profile_skill.ex, the migration, import_test.exs, data_case.ex, db_connection, exqlite, ecto_sqlite3.
- PASS (conf 90): rescue around Repo.transaction is sound; DBConnection rolls back and re-raises, connection stays clean; rescue scoped to the insert clause only.
- CONCERN (MEDIUM, 70) learners.ex:210-211: catches every Exqlite.Error (busy/locked, disk full, SQL bugs, FK) and reports "could not be saved". Narrow to the RAISE/constraint messages or record in agent-decisions that busy/full are reported as unsaved on purpose.
- CONCERN (MEDIUM, 88) learners.ex:210-211: not logged, unlike Logger.warning at github.ex:121, coach/tools.ex:159, start_live.ex:171. Fix: bind e, Logger.warning(Exception.message(e)).
- CONCERN (LOW, 75) learners.ex:198-209: transaction around one insert_all redundant; {:error,_} arm dead.
- CONCERN (LOW, 60) learners.ex:210: context names the adapter exception Exqlite.Error (transitive dep); pool-checkout errors not covered.
- PASS (90): years: nil valid (nullable float, no check, cast/validate skip nil, all readers pass nil through).
- PASS (88): trigger tests safe (shared sandbox, transactional DDL, no leak). Optionally assert the trigger message.
- CONCERN (LOW, 70, out of DB domain): design 5.2 line 128 still says each inferred skill gets years; owner decision is logged in agent-decisions.md but the spec text is not updated.
