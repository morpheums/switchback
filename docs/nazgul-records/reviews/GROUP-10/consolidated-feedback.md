# GROUP-10 round 1 consolidated feedback

Verdicts: architect APPROVE, security APPROVE, db APPROVE, frontend APPROVE (partial coverage, re-dispatched once after a turn-limit stall), code CHANGES_REQUESTED, qa CHANGES_REQUESTED.
Pre-checks passed: mix test (791), format, compile --warnings-as-errors, credo --strict, smoke.

## Blocking, both land on TASK-059 (TASK-058 has none)
1. session_components.ex:71 hardcodes `step 1 of N` (code-reviewer, MEDIUM 90, verified). Compute `step_number` in Paths.today/3 (index of current step in path_steps(plan) + 1), render `step {@today.step_number} of {@today.steps}`, make ProgressLive's today_info come from Paths.today/3, and add a test with a learner past step 1 (guards the text; none exists today).
2. start_live_test.exs:382-412 hand-builds {:retrying, ...} and {:tool, ...} progress messages and uses :sys.get_state and raw-HTML match (qa-reviewer, HIGH 85). Drive a real retry with Req.Test.expect (500/429 retry-after 0 then 200) and injected sleep via coach_run_opts; assert with has_element?. Adversarial cross-check REFUTED at 70 (below 80), so it stays blocking.

## Non-blocking, worth a later task
- skill.ex: `unique_constraint(:name, name: :skills_shared_name_index)`; migration 2 duplicate handling; migration 1 delete not reversed.
- current_with_version takes an immediate write lock on every read; prune_waivers outside the store transaction.
- discard_unstarted swallows delete failure; its refusal guard, Start skipped-repo count, tool-call single transaction, and :not_started branch are unguarded or dead.
- Paths.progress/today/alternative_budget read the stale scope learner copy; use refresh_learner.
- Style: inverted with/else in parse_date and parse_visit, step_from_number, StartController.skills/1 shared with a LiveView, SessionComponents use macro, start_github with.
- Padding/overclaiming tests: phx-disable-with attribute tests, clipboard-failure test name, pushback test injects the broadcast.
- Commit gate success line does not say what it scanned; red-run evidence file-level only.
- Out-of-scope: calendar_controller reads the clock directly; mix runner pinning for red-run evidence.
