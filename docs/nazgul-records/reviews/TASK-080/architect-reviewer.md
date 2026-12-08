---
verdict: APPROVE
confidence: 80
review_token: 4d2406a5953e2a2b
---
# TASK-080 round 2: architecture review
No blocking issue. Claims checked against learners.ex, intake.ex, profile_live.ex. Reviewer could not read the design 5.7 table directly; did not check Skills.level_names/0 or years: nil.

- CONCERN (LOW, conf 70) lib/switchback/learners.ex:210-212: the Exqlite.Error rescue is not logged; the cause is lost. Narrow (one clause, one insert_all, driver error only, so a KeyError/FunctionClauseError cannot be hidden) and not silent: reported as `failed` (line 163), "N skills could not be saved." via Intake.problem_text/1, "no skills saved" at profile_live.ex:376. Fix: `e in Exqlite.Error` plus Logger.warning(Exception.message(e)). Pattern: coach/tools.ex:157.
- CONCERN (LOW, conf 60) learners.ex:201-209: Repo.transaction around one insert_all is redundant; the {:error,_} branch is nearly unreachable.
- Focus answers: rescue is right against design 7 (environmental failure, not a bug; visible failure state exists). Only one caller of import_profile_skills/2 (intake.ex:113), no coach tool calls it, so deleting the partial-save test leaves no path uncovered. Invalid rows still dropped while valid ones save; doc at 147-149 matches. Boundary Intake -> Learners kept; learner id from scope; visible_skill_ids checks visibility.
- PASS: boundary, scope-first, single caller, narrow rescue. REJECT: none.
