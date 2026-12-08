# GROUP-10 round 4 consolidated feedback (TASK-060, token 9c76b7ba063af7f9)

Pre-checks: mix test --exit-status 1 exit 0 (797 passed), mix format --check-formatted exit 0. No other mix process was running.
Verdicts: architect APPROVE 90, security APPROVE 88, code CHANGES_REQUESTED 88, qa CHANGES_REQUESTED 85, db CHANGES_REQUESTED 88, frontend CHANGES_REQUESTED 85.

## Blocking (4 of 6 reviewers; verified against the file)
1. docs/owner-todo.md:85 names `~/[folder]` and `~/[folder]` (home-folder paths in a tracked file; carried over from the old list). Fix: remove both paths and keep the point, e.g. "Two empty folders sit next to the project's parent folder, left by an earlier unquoted path with a space. Delete them if they are yours; the build may not write outside this folder." Then grep README.md, .worklog/README.md, docs/owner-todo.md, docs/agent-decisions.md for `~/`, `/Users/`, `/home/`.
   Note: security and architect did not flag it and judged the tilde paths user-free; the four others treat them as home paths per CLAUDE.md. Not overruled.

## Non-blocking, fix in the same pass (cheap)
- owner-todo "Review concerns": the shared-name unique index exists (migration 20261206023146, skills_shared_name_index); only CHECK constraints are missing. Reword (db).
- owner-todo "History popover": it is an inline toggled list (#history-toggle, #history-list, #restore-N). Reword (frontend).
- Restore dropped owner look items that are still open: TASK-047 "Skipped, you know it:" / "Helped by" column at 1440 and 390 px (not in the new list; the recorded-learner item is kept); TASK-049 "I already know X" / "Drop Y" buttons. Consider the unpinned mix note and TASK-032 chart question; name any deliberately dropped items in the agent-decisions entry (qa, code).

## Out of scope / later
- skill.ex:49 unique_constraint(:name) uses default name skills_name_index but the index is skills_shared_name_index (pre-existing; duplicate shared name would raise). Needs a code task and test (db, MEDIUM, 70).
- loop_test.exs:204 and coach_live_test.exs:434 both labelled "step cap" (qa, 60).
- The old owner list with the same path stays in history (a2ce360, 80b7732 and earlier); owner should know before going public.

## Verified OK by all
README failure rows 14/14 with real tests; Extensions built (distance badge, path history with Restore, .ics, JSON API, LiveDashboard coach metrics) and not built (target-repo goal, focus timer, streaming) true; work log 182 lines, D1-D12 each have a commit whose last line is `Decision: Dn`; README matches design 8; no emails, tokens or keys.
