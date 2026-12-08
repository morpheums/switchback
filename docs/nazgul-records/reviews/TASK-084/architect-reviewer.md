---
verdict: APPROVE
confidence: 88
review_token: d1953248afb7f5dc
---
TASK-084 architecture review. PASS: Repo.transaction removal (single INSERT..ON CONFLICT atomic in SQLite; rescue now does the exception-to-error job; @doc says single statement). PASS: module boundaries (Logger/Exqlite.Error stay in Switchback.Learners; profile_live change is markup only; scope-first kept). PASS (82): mixed saved+failed unreachable; sole caller Intake.save/3 (intake.ex:113), Skills.by_names/1 shared-only, coach/tools.ex:282 uses record_profile_skill per row. CONCERN LOW (60) learners.ex:209-212: catch-all Exqlite.Error rescue also swallows constraint bugs; acceptable, deliberate and logged with a reversal path. Residual: did not re-read Evidence.build for program_changeset validity (QA reviewer did). Out-of-scope candidate: none.
