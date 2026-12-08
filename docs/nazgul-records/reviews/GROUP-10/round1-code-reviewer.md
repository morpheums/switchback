---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 261c21224d6b5515
---
Whole diff read. One blocking finding (verified by the review-gate against the file: lib/switchback_web/components/session_components.ex:71 reads `step 1 of {@today.steps}`; current_number/1 is gone).
BLOCKING (MEDIUM, 90): session meta hardcodes "step 1 of N" on Progress check and Learning path. A learner on step 3 of 5 reads "step 1 of 5". Regression with no test pinning the text. Fix: compute step_number in Paths.today/3 (index of the current step in path_steps(plan) + 1, same order as progress_rows/4), render `step {@today.step_number} of {@today.steps}`, and make ProgressLive's today_info come from Paths.today/3 so the map carries step_number. Add a test with a learner past step 1.
Non-blocking:
- LOW (70): learners.ex:30 discard_unstarted discards the Repo.delete result and returns :ok; return the result and log in StartLive.
- LOW (60): Paths.progress/3, today/3, alternative_budget/1 read minutes/weekdays from the scope copy; use Learners.refresh_learner(scope).
- LOW (55): `with {:error,_} <- ...` success-in-else in Signals.parse_date and LearnerAuth.parse_visit; use case.
- LOW (75): params.ex:24-30 step_from_number uses `with true <- is_binary` and finds twice; use a guard head.
- LOW (65): StartController.skills/1 made public for StartLive; move to a shared web helper.
- LOW (60): session_components.ex wires use Phoenix.Component by hand; use `use SwitchbackWeb, :html`.
- LOW (60): start_live.ex start_github `|| {:invalid, name}` inside a with clause; use a check_username/1 helper.
Verified holding: record_session idempotency, store_if_changed transaction and post-commit broadcast, GitHub cache, atomic batched import, Retry/bounded sleep, stage_path verified routes, ActionError order, Undo, enforce_keys, Step.open?/1, Calendar.fold, CV docx recheck, one-line comments.
(Persisted by review-gate from the reviewer's returned report; the reviewer ran as an agent and has no Write tool.)
