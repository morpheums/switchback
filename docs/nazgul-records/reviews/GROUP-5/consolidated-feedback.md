# GROUP-5 consolidated feedback, round 1

Verdict: CHANGES_REQUESTED. Re-opened: TASK-026, TASK-027. TASK-024, TASK-025, TASK-028 have no blocking finding and stay IN_REVIEW. Pre-checks passed (test, format, compile, credo, smoke); the only test failure was the known coach_live_test flake, which passed on rerun.

## Blocking (each verified against the tree)

### B1 (TASK-027) Business logic in ProgressLive. Frontend HIGH 85, code concern 72
Design section 7: "Contexts are the only public API. No business logic in LiveViews or components."
lib/switchback_web/live/progress_live.ex holds session/2, rows/3, finished/3, behind/3, strip/3, week_sum/3, next_session/2, percent/2, plus study_day?/between that duplicate Paths.missed_days/4.
Fix: add one Paths function (for example Paths.progress(scope, today)) returning the view-ready map: session (done, planned, number, step, prompt?), rows, strip, week sum, behind count, next_session, finished summary, and bar percentages (done_pct, planned_pct, late_pct). Keep one study-day/between implementation shared with missed_days/4. ProgressLive then only assigns and formats (short_date, day_name). Keep the existing element ids so progress_live_test.exs keeps passing; add a pure Paths test for the strip/behind/next_session rules (those are behaviours worth a test), and drop UI tests only if they became redundant.

### B2 (TASK-026) Topic isolation untested. QA HIGH 85
test/switchback/paths/versions_test.exs only subscribes the owner. Add one test: learner B subscribes (Paths.subscribe(Scope.for_learner(b))), learner A's plan changes, refute_receive {:plan_changed, _} for B, with a positive assert_receive for A in the same test so the refute cannot pass by accident.

### B3 (TASK-027) Vacuous refute. QA MEDIUM 90
test/switchback_web/live/progress_live_test.exs:71 refutes "#today-session", an id this page never renders. Replace with refute has_element? on "#done-today" and "#done-early".

## Non-blocking, worth a later task
- Account popover duplicates toast timing/hover logic in the .Account hook instead of CoreComponents.toast/1 (code 80, gate: needs a client-to-server round trip for the copy confirmation); .Account wrapper lacks phx-update="ignore" (72/65); clipboard failure shows nothing.
- Double click on "Done for today" inserts two session rows: add phx-disable-with, and consider idempotence per skill per day in Paths.record_session/2 (75/70).
- store_version/3 should use Repo.transaction(mode: :immediate) (65).
- previous_visit stored as a date only, so the since-last-visit diff compares with midnight; keep the full ISO8601 timestamp (60/60).
- undo_session result and complete_step no-session clause are silent; surface errors like log_session does (70).
- recent_versions/1 and path_change_since/2 load every version; use a limited query (65). Plan is rebuilt about three times per load (55).
- Restore one nil-contract test for since_last_visit (no sessions, no earlier visit gives nil, no #since-banner) (65).
- Hard-coded oklch hatch colour (progress_live.ex:9); assigns passed into template helpers; no changesets on SessionLog/PlanVersion; prune_waivers ignores set_order result; GET /resume is a bearer link (note in work log).
- Process: red-run.sh resolves mix from PATH outside the pre-change tree and captures file-level failures only.
- Dropped by gate: for={%{}} forms (StartLive forms are not in this group's diff).
