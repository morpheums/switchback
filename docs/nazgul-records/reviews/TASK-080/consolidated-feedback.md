# TASK-080 round 2: consolidated feedback
Verdicts: architect APPROVE 80, code APPROVE 78, security APPROVE 93, qa APPROVE 72, db APPROVE 82, frontend APPROVE 74. No CHANGES_REQUESTED; no findings dropped. No blockers.

Non-blocking concerns (by weight):
1. The Exqlite.Error rescue (lib/switchback/learners.ex:210-211) logs nothing (architect, code, db, qa). Fix: `e in Exqlite.Error` + Logger.warning(Exception.message(e)). DB also: it catches every Exqlite.Error (busy, disk full, bugs); narrow it or record in agent-decisions that this is deliberate.
2. Repo.transaction around the single insert_all is redundant with a dead {:error,_} arm (architect, db, learners.ex:198-209).
3. QA: a mixed saved+failed result from validation is still possible and untested at Intake/LiveView level; LiveView "could not be saved" tests do not pin the count ("3 skills ..."); trigger test shows nothing saved, not rollback; test "counts the failure apart from skills outside the catalogue" overclaims; red-run case attribution for import tests is hand-only.
4. Frontend a11y: bare "—" in Years and Last used cells (profile_live.ex:1041-1046, 1132) lacks an sr-only label; folded column stays in the accessibility tree.
5. DB: design 5.2 line 128 still says GitHub rows carry years; update the spec or note the owner decision supersedes it.
