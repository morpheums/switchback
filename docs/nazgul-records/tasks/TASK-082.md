---
status: DONE
---
# TASK-082: TASK-076 review follow-ups (coach answers what its starters ask)

## Metadata
- **ID**: TASK-082
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-078
- **Files modified**: ["lib/switchback/coach/tools.ex", "lib/switchback/paths.ex", "lib/switchback/progress.ex", "lib/switchback_web/coach_page.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/components/layouts.ex", "test/switchback/coach/tools_test.exs", "test/switchback_web/live/coach_live_test.exs", "docs/agent-decisions.md", "lib/switchback/coach/loop.ex", "lib/switchback/intake/cv.ex", "lib/switchback/learners.ex", "test/e2e/coach_test.exs", "test/e2e/failure_rows_test.exs", "test/switchback_web/live/profile_live_test.exs", "lib/switchback_web/components/core_components.ex", "assets/css/app.css", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/live/gap_live.ex", "test/switchback_web/live/gap_live_test.exs", ".worklog/README.md", "lib/mix/tasks/switchback.live.ex", "test/mix/tasks/switchback_live_test.exs", "config/runtime.exs"]
- **Traces to**: TASK-076 review findings
- **Retry count**: 1/3
- **Base SHA**: f25bc803b77a4902da08eef8a6251787e5462c74
- **Created at**: 2026-12-06T15:48:58Z
- **Source**: manual (via /nazgul:task add)

## Description
TASK-076 review follow-ups: the coach must be able to answer what its starters ask. Depends on TASK-078 (one implementer at a time).

1. **Ground the Progress and Gap starters.** The starters "How far along am I?", "I missed a day. What changes?", "Which gap should I close first?" and "Explain my biggest gap" rely on the coach's read tools (`path_view` / `read_overview` in `lib/switchback/coach/tools.ex`), which return no minutes per day, sessions done, dates or hours. Widen the read tool results with those facts: minutes_per_day, study days, sessions done vs planned, finish date, hours per gap/step. Results stay scoped to the learner (`%Scope{}` first, never from model input) and bounded in size. If a starter still cannot be grounded, reword it.
2. **Hide the whole divider when the coach is off.** The "Now on X" divider caption shows while the coach is off though its starters are hidden (`coach_live.ex` ~292-300).
3. **Explicit log item kind.** Tag log items with an explicit kind (marker vs turn) instead of `Map.has_key?(item, :page)` in `coach_live.ex`.
4. **Named page fields.** `CoachPage` `@pages`: named fields instead of positional tuples read with `elem/2`.
5. **Forged starter events.** A starter event whose text is not in the current divider's list sends nothing.

## Acceptance Criteria
- [ ] Read tool results carry minutes_per_day, study days, sessions done vs planned, finish date and hours per gap/step, scoped to the learner and bounded in size; a `tools_test` per widened field the starters need
- [ ] A scripted coach test shows a Progress starter's run receives those facts in the tool result
- [ ] Any starter that still cannot be grounded is reworded
- [ ] With the coach off, no divider (caption or starters) renders; a test covers it
- [ ] Log items carry an explicit kind (marker vs turn); no `Map.has_key?(item, :page)` dispatch remains
- [ ] `CoachPage` pages use named fields; no `elem/2` reads remain
- [ ] A test shows a forged starter event (text not in the current divider's list) sends nothing
- [ ] Judgment calls logged in `docs/agent-decisions.md`
- [ ] Tests follow the meaningful-tests rule (plan standing rule 13); `mix precommit` passes

## Implementation Notes
Coordinator (2026-12-06), also fold in the TASK-083 review's low concerns (nazgul/reviews/TASK-083/consolidated-feedback.md): trim each kept message in `Coach.Loop.run_text/1` (lib/switchback/coach/loop.ex ~139) so a leading newline adds no extra blank line, as one comprehension; delete `CV.instruction/0` (lib/switchback/intake/cv.ex ~20) if only tests use it; tests that build the expected date with `Date.utc_today()` use `Switchback.Clock.today()` instead (test/e2e/coach_test.exs ~43, test/e2e/failure_rows_test.exs ~112, test/switchback_web/live/coach_live_test.exs ~295). Add those paths to Files modified.
Also from the TASK-084 review (nazgul/reviews/TASK-084/consolidated-feedback.md): soften the "no row data in the log" wording in docs/agent-decisions.md (TASK-084 section) or log only the first line of `Exception.message(e)` in `Learners.insert_imported` (lib/switchback/learners.ex ~209), since a bind-time error could inspect a value; consider rescuing `DBConnection.ConnectionError` there too; point the old width-0 fold entry (docs/agent-decisions.md ~728) to the TASK-084 entry; rename the awkward test at test/switchback_web/live/profile_live_test.exs ~541.
Also from the TASK-085 review (nazgul/reviews/TASK-085/consolidated-feedback.md): the undo toast (lib/switchback_web/components/core_components.ex ~570, `left-4`) anchors at the frame's left edge with `left-(--gutter)` like the copy toast; the copy toast's `max-w-[calc(100vw-2rem)]` (layouts.ex ~403) drops `100vw` for a scrollbar-safe width; scope the banner rule `#connection-bar [role], #app-bars [role]` in assets/css/app.css to direct children (`> [role]`) so nested roles keep their own padding. Add those paths to Files modified.
Also from the TASK-081 review (nazgul/reviews/TASK-081/consolidated-feedback.md and the reviewer files), the first item is a must, since it breaks D18:
- **D18 hole (must):** the coach's `update_profile` `confirm` and `confirm_all` actions (lib/switchback/coach/tools.ex ~46-48, ~193-194) can still confirm a row with no reply from the person. Make the coach confirm only through a set with basis `answer` after the person's reply, or remove those actions from the coach's tool (the hand buttons stay), and test that the coach cannot confirm without an answer.
- The scripted "confirming answer" test in coach_live_test.exs (~675-695) gets a real person-reply turn before the set.
- "Check my levels" must not drop silently when the coach is busy or the starter is empty (coach_live.ex `:check_levels`, profile_live.ex ~199-204): say so in the panel. Replace the `with true <-` with a plain `if` or `case`.
- `openDrawer` (layouts.ex ~278-293) sets `aria-expanded` on `#check-levels`, which is not the drawer toggle. Set it on `#coach-toggle` only.
- profile_live.ex: "Confirm all 1 estimates" pluralisation; the Continue condition is written twice, so write it once.
- Rename the stale "Inferred" test names (profile_live_test.exs ~52, ~257).
- Gap test (gap_live_test.exs ~48-66): make "the route counts estimated levels" a test that can fail, or drop that claim from its name.
- From the TASK-078 review (nazgul/reviews/TASK-078/consolidated-feedback.md), a must because it fails open: `verdict!/1` in lib/mix/tasks/switchback.live.ex counts a missing number as 0, so an empty or garbled `summary.txt` passes as clean. Require the full "N PASS, N FAIL, N UNAVAILABLE" line and raise otherwise, and add an empty-summary test. Also rename the test "the run exits non-zero..." in test/mix/tasks/switchback_live_test.exs to say it checks `check_summary!/1`.
- .worklog/README.md D14-D17: the TASK-081 squeeze left a stray `- **Context:**` and When and Context joined on one line. Restore a clean format and stay under 200 lines by tightening wording, never by deleting a decision.

### Implementer notes (TASK-082, worktree .worktrees/TASK-082)
- **D18 hole (must):** `update_profile` takes only `set` and `remove` (lib/switchback/coach/tools.ex spec enum ~48, `run("update_profile")` ~190); `confirm`/`confirm_all` and `confirm_profile/2` deleted. The hand buttons (profile_live.ex) are untouched. Confirmation is only `set` with basis `answer`. Limit: the tool cannot prove a reply preceded the `answer` set, so the starter text and prompt carry that rule. Logged under D18 in docs/agent-decisions.md ("TASK-082: coach follow-ups"). Test: tools_test "the coach cannot confirm a level without an answer".
- **Fail-open (must):** `verdict!/1` in lib/mix/tasks/switchback.live.ex needs the full "N PASS, N FAIL, N UNAVAILABLE" match, else `Mix.raise` with a message naming the missing line. Test: empty and garbled summaries in switchback_live_test; test renamed to say `check_summary!`.
- **Item 1 grounding:** `read_overview` now returns `path` (rows with hours_left, sessions_done, sessions_planned) and `schedule` (finish_date, hours_left, sessions_done/planned, days_with_a_session, study_days_behind, next_session), from `Paths.current/1` + `Paths.progress/3`, at most 40 rows, learner from the scope. Field is `hours_left` because the plan's hours already net out logged minutes. No starter reworded. `lib/switchback/paths.ex` and `lib/switchback/progress.ex` (the latter does not exist) were not touched.
- **Items 2-5:** divider hidden when the coach is off (coach_live.ex render); `kind: :marker | :turn` on log items; `@pages` maps with `name`/`starters`; forged starter test added (guard existed already).
- **Follow-ups done:** run_text one comprehension with trim (loop.ex); import log keeps only the first line and rescues `DBConnection.ConnectionError` (learners.ex), TASK-084 wording and width-0 pointer in docs; the awkward profile test renamed; Clock.today in the three tests; undo toast at `left-(--gutter)`, both toasts `max-w-[calc(100%-2rem)]`; banner rule is `#connection-bar > div > [role], #app-bars > [role]` (the app_bar sits inside the conn-wait/conn-fail wrappers, so a bare `> [role]` would have matched nothing there); `openDrawer` sets aria-expanded on `#coach-toggle` only; plural fix ("Confirm this estimate" for one) and the Continue condition written once (`check_levels?`); "Check my levels" notes in the panel (`coach-levels-note`) for busy/off and for no estimate left, `with true <-` gone; stale "Inferred" test names renamed; gap test now counts 2, 1, none; worklog D14-D18 formatted one field per line, under 200 lines (186) by dropping the blank line after each decision heading, no decision removed.
- **Skipped:** deleting `CV.instruction/0`. Its tests live in test/switchback/intake/cv_test.exs and test/switchback_web/live/start_live_test.exs, outside Files modified. Not forced. Also `lib/switchback/paths.ex` and `lib/switchback/progress.ex` needed no change.
- **Tests:** default suite 795 passed (761 tests, 16 doctests, 18 properties), `mix test --only e2e` 19 passed, `mix precommit` clean.
- Main tree note: `lib/switchback_web/live/profile_live.ex` shows modified in the main checkout; not from this task.

### Round 2 (implementer)
- **qa blocker:** tools_test pins the clock to Monday 2030-01-07 (offset from `Date.utc_today()`, asserted) and asserts literal `study_days_behind` 0 then 2 and `next_session` "2030-01-08" for a session logged on 2030-01-02, weekdays Mon-Fri.
- **D18 on the server:** `Tools.dispatch` takes `:replied`; a `set` with basis `answer` confirms only when it is true, otherwise it is saved as the `coach` basis (an estimate). `CoachLive` sets it true for typed messages and reply buttons, false for divider and levels-check starters; it rides on the turn so Retry keeps it. `Loop.run` defaults it to `history != []` (keeps interview_test, outside Files modified, valid) and passes it to every call. Never from model input. Tests: tools_test "a set with basis answer before any reply stays an estimate" and the confirms-after-reply case; coach_live_test starter-run set stays an estimate, and the existing reply-then-set test confirms. Logged under D18.
- **Clean summary:** `verdict!/1` raises on "0 PASS, 0 FAIL, 0 UNAVAILABLE"; case added to the summary test.
- **Forged starter:** positive control (valid gap starter sends), then a gap starter on the Progress divider and "Delete my profile" with `render_async`, refute.
- **Offset test:** oracle back to `Date.add(Date.utc_today(), 3)`.
- **openDrawer:** `target` parameter dropped at the definition and both call sites.
- **Levels note:** distinct wording for off, rejected (key) and busy; "Try again" only for busy.
- **No-estimate test:** renamed to say it covers a stale button, the only way that note is reached.
- **offer_replies description (coordinator):** says the buttons render below the whole reply, so the question goes in the text and the buttons come after it. No test, since it would be a copy test.
- **Red-run (round 2):** red-run.sh captured RED at base for tools_test, switchback_live_test and coach_live_test. No tightened-only test files this round.
- **Tests:** default suite 798 passed, e2e 19 passed, `mix precommit` clean.

## Commits
e7b431ca172110647c2ff5d1d86bfccf4d8b19a8
2bc9a7e0b8f88e16706ce1fd3d673cd7fc05ae59
bbe726f7fc14870e34bb81fd343bd566d7e3af41
174c448fe97df96bbd597b7b19f8a678b2551cec
d8bc5441fd9a34c1e6e7e5ead0da9d976b0a2a6e

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: f25bc803b77a4902da08eef8a6251787e5462c74
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs` in a detached worktree at `f25bc803b77a4902da08eef8a6251787e5462c74`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 18s
  - captured-by: scripts/red-run.sh at 2026-12-07T00:20:13Z
- red-run: test/mix/tasks/switchback_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: f25bc803b77a4902da08eef8a6251787e5462c74
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/mix/tasks/switchback_live_test.exs` in a detached worktree at `f25bc803b77a4902da08eef8a6251787e5462c74`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 18s
  - captured-by: scripts/red-run.sh at 2026-12-07T00:20:32Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: f25bc803b77a4902da08eef8a6251787e5462c74
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coach_live_test.exs` in a detached worktree at `f25bc803b77a4902da08eef8a6251787e5462c74`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-07T00:20:52Z
<!-- red-run.sh:end -->

Hand captures (the runner named no case). Run by the implementer at base f25bc80 in a throwaway detached worktree with the three new test files copied in; 9 of 84 cases failed there, every one a case written for this task:
- test/switchback/coach/tools_test.exs "the coach cannot confirm a level without an answer": `assert update.input_schema.properties.action.enum == ["set", "remove"]`, left `["set", "remove", "confirm", "confirm_all"]`.
- test/switchback/coach/tools_test.exs, three cases under "read_overview facts for the Progress and Gap starters" (hours and sessions, logged minutes count as sessions done, another learner's progress never shows): `assert {:ok, %{path: [step], schedule: schedule}} = Tools.dispatch(scope, "read_overview", %{})` fails to match, since base returns no `schedule` and `path` rows with no hours or sessions.
- test/switchback_web/live/coach_live_test.exs "a Progress starter's run reads the sessions, hours and finish date it asks about": `assert %{"path" => [step], "schedule" => schedule} = Jason.decode!(json)` fails to match.
- test/switchback_web/live/coach_live_test.exs "with the coach off the page change shows no divider at all": `refute has_element?(coach, "#coach-page-divider")` fails (base renders the caption).
- test/switchback_web/live/coach_live_test.exs "the button says so in the panel when the coach is busy" and "... when no estimate is left": `assert has_element?(coach, "#coach-levels-note")` fails.
- test/mix/tasks/switchback_live_test.exs "check_summary! raises on a FAIL ...": the empty-summary loop (`""`, `"Live run: 8 PASS\n"`, ...) fails, `assert_raise Mix.Error` gets no raise at base.

Tightened or renamed test files (tightened-tests rule; passed at base, so red-run.sh reports VACUOUS, which is expected): test/switchback_web/live/gap_live_test.exs (the estimates test now asserts the count 2, then 1, then no note, and drops the lede claim it could not fail), test/switchback_web/live/profile_live_test.exs (three renames only), test/e2e/coach_test.exs and test/e2e/failure_rows_test.exs (`Date.utc_today()` replaced by `Switchback.Clock.today()`, same value; e2e is tagged out of the red-run filter). Inside coach_live_test.exs, "the button starts the coach ... only by a set after the person's reply" (now has a real person-reply turn), "a starter event whose text is not in the divider's list sends nothing" (the guard already existed at base) and tools_test "the step list stays bounded" (the cap already existed) also pass at base; they pin existing behaviour.
