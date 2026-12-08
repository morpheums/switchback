# GROUP-4 consolidated feedback, round 1
Re-opened: TASK-022 only. Others remain approved for this unit and go to DONE on re-review.

## Blocking, fix in lib/switchback_web/live/gap_live.ex
1. Undo handler (lines 183-197): match the result of Learners.add_goal_skill / Learners.remove_goal_skill. On {:ok, _} clear the toast and load(); on {:error, _} keep the toast and put_flash(:error, "Could not undo that. Nothing changed."). Pattern: path_live.ex:89-95. Add a test for the error branch if it can be reached with a real producer; otherwise skip the test (rule 13).
2. Delete gap_path/1 (lines 309-310) and use navigate={~p"/path"} at line 374.

## Dropped after verification
- Frontend "Add a skill panel never opens": JS.toggle_attribute with a 2-tuple removes a present attribute (js.js:534-546); works, same pattern as goal_live/profile_live.

## Non-blocking, worth later tasks
- phx-disable-with on #custom-submit, search and budget forms (or once in button/1).
- parse_minutes(nil) crash in path_live budget_change (two reviewers); clear `rule` on {:plan_changed,_}; keep pushback alternative in request_move; distinguish reorder save errors from :not_in_path.
- Skills.get_skill!/1 unscoped public API: remove or scope. Learners.get_learner/1 bare id: add scope-first accessor.
- Learners.set_order validation has no direct test (waiver pair not in order returns :unknown_skill and stores nothing).
- Red-run evidence entries name no failing case; pin the runner in scripts/red-run.sh.
- Store plan version with transaction mode: :immediate; limit versions/1 query; batch Repo calls in goal writes.
- Test cleanups: gap_live_test.exs:333-350 name; padding in estimate_test/gap_test; move changeset test out of path_live_test.
- Design 5.3 skip-credit taxonomy and stack-tier sources not used by Planning.with_credit/3: decide or log.
- Schedule chart slot is empty until TASK-030..032.
