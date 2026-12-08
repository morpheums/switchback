---
status: DONE
---
# TASK-067: Test audit to the owner's "meaningful tests only" rule (plan.md Standing rule 13)

## Metadata
- **ID**: TASK-067
- **Group**: 10
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-028
- **Delegates to**: none
- **Files modified**: ["test/**/*_test.exs", "test/support/**/*.ex", "test/support/coach_script.ex", "test/support/import_helpers.ex", "test/support/demo_clock.ex", "docs/agent-decisions.md", "docs/owner-todo.md", "README.md"]
- **Wave**: 17 (sequential, after TASK-028)
- **Traces to**: plan.md Standing rule 13; design 5.7 (failure table), design 7 (required tests)
- **Retry count**: 0/3
- **Created at**: 2026-12-05T22:00:00Z
- **Source**: manual (via /nazgul:task add)

## Description
Test audit to the owner's "meaningful tests only" rule (plan.md Standing rule 13).

Go through every test file and remove or merge:
- tests that only check static copy, CSS classes or bare element existence (unless the element is itself the behaviour: an a11y role, a disabled state with its reason);
- near-duplicates that fail for the same reason;
- tests that restate the implementation.

Keep every test the design requires: one per design 5.7 failure row (`"failure row N: ..."`), the planner properties, learner scoping, key-absent-from-logs, the commit gate, CV file never stored. Keep every test guarding a user outcome, domain rule or security property.

No production code changes.

Carried in from the Group 3 round-3 review (coordinator, 2026-12-05):
- Drop the class-based duplicate tests (plum button, `size-6`).
- Rename or drop the overclaiming toast test, the four-stage static copy test and the sprite slug-list restatement.
- Tighten the Goal focus-after-remove assertion, which is a disjunction.
- Add an endpoint-level 404/500 test and an icon-key-resolves-to-a-skill test, only if each guards a real behaviour.
- From the Group 4 review: padding or misnamed tests at `gap_live_test.exs:333-350`, `estimate_test.exs:76-78` and `:149-157`, and `gap_test.exs:37`, plus the duplicate determinism tests in `gap_test.exs`.
- Second flake of the same kind: the Profile import test at `import_test.exs:71` timed out in `render_async` once under load (TASK-045, 2026-12-05). Look at every `render_async` that waits on more than one stubbed round trip, and give it an explicit timeout.
- From the Group 5 round-2 review: the no-goal refute at `progress_live_test.exs:71-72` passes structurally, so tighten it with a goal set. In `progress_test.exs`, move `alias StudyDays` to the module top and match the `set_goal` result.
- From the Group 7 review:
  - Tests start an `Agent` with `start_link` instead of `start_supervised!`.
  - The loop deadline assertion was weakened, so restore its meaning.
- From the Group 6 review:
  - The "Esc clears" tests only fire `clear_pin`, so rename them.
  - `gap_live_test` asserts the CSS class `.hero-light-bulb-mini`.
  - The "Saves and Time add up" test is a tautology.
  - The schedule alternative test should assert the finish date and the week count.
- From the Group 7 round-2 review:
  - In `coach_live_test.exs`, the describe "rows no LiveView test reaches" is misnamed: only `:timeout` is unreached, and it still asserts bold copy strings.
  - `retry_test.exs:67` keeps the grouped name "failure rows 8, 10, 11, 12".
  - The row-4 live test title says "stops at once". Assert the request count, or rename the test.
- From the Group 6 round-2 review: the freed-span test at `schedule_view_test.exs:97-104` restates the formula and never tests the one-week floor. Add a case where the ghost lands under 7 days past the finish.
- From the Group 7 round-3 review: share the Req.Test script helper between `loop_test.exs` and `coach_history_test.exs`. Also, the history test's three 529 steps match the current retry budget. Derive the count from the budget, so changing the retries doesn't silently break the test.
- **Must fix, from the independent code review of Group 7 round 3.** The gate wrote the round-3 verdicts itself; the real code reviewer then rejected the change:
  - `coach_history_test.exs:36` starts its counter with `Agent.start_link`. Use `counter = start_supervised!({Agent, fn -> 0 end})`. `loop_test.exs:167` has the same problem.
  - Removing the weak loop test lost one Loop-level check. Add a short test: a tool_use turn, then 529s, asserting `{:error, %Error{kind: :server}, ["add_custom_skill"]}`, so the `done` list after a server error is tested again.
  - In `coach_history_test.exs`:
    - At about line 80, `assert has_element?(coach, "#coach-log [data-line=done]")` proves nothing about the failed turn. Assert the failure notice instead, or delete the line.
    - Rename the `send` variable (about line 74), which shadows `Kernel.send/2`.
    - Its setup and mount helpers copy `coach_live_test.exs:12-60`. Move the test into that file, or share a support module.
    - Stop coupling the test to the retry count: once "Second" has failed, re-stub with `[Fixture.text("Fine.")]` before sending "Third". Then assert that "Second" really failed, by its not-done line or the failure notice (check the marker renders first). This replaces the earlier item that derives the 529 count from the budget.
  - Leave the `Process.get(:no_such_key, :bogus)` indirection in `retry_test.exs`. A literal `:bogus` brings back the Elixir 1.20 type warning (it was in the suite until TASK-034 round 3), and credo rejects `apply/3`. If it reads better, move it into a named helper such as `unknown_kind/0` with the same comment.
- From TASK-052: the Goal page's distance badge test checks only the far badge, not its stated effect. In `goal_live_test.exs`, assert that the badge's effect text matches `Tiers.factor(:far)`. The scope guard blocked TASK-052 from making this change.
- **Must add, from the Group 8 review:** design 7 requires a test that the CV file is never stored, and none exists under `test/`. Add one that uploads a CV through the real intake path, then asserts that no file is written (check the upload dir and tmp entries the code controls) and that no CV bytes reach the database.
- From the Group 8 review:
  - Add a test that the GitHub token is never logged, using `capture_log` around an import with a fake token.
  - Add a page-level test for design row 14.
  - `arguing_test` compares against `Paths.refusal_text`, the function that produces the text. Assert one literal sentence instead.
  - `busy?` is timing-based.
  - The import and Start test helpers are duplicated.
- From TASK-045 round 2: the `render_async(view)` calls in `start_live_test.exs` still use the 100 ms default. Give each one `2_000`. The scope guard kept TASK-045 out of that file.
- From the Group 8 round-2 review, in `import_test.exs` "a write that fails":
  - Change `failed >= 1` to `failed: 1`.
  - `refute summary.home_stack_failed?` is a tautology, and the home-stack arm of `Intake.problem_text/1` is untested. Unit-test that arm.
  - The first case is a duplicate of the happy path.
  - The running bar's cap of 99 is untested.
- The test name at `import_test.exs:123`, "the bar fills with the repos read…", is stale: the test now asserts a full bar. Rename it.
- `coach_live_test.exs:77` failed once in the Group 9 round-1 pre-check (706/707) and passed on three reruns, with no other mix process running. Find the timing it depends on and fix it.
- A `coach_live_test.exs` case asserting "Hello, Ana." also failed once in a full run during TASK-057 and passed 20 out of 20 on rerun.
- From the Group 9 round 2 review:
  - `path_live_test.exs:108` lost the level numbers from its assertion; put them back.
  - `path_live_test.exs:120-138` repeats ribbon assertions covered in `layouts_test.exs` and `profile_live_test.exs`; merge them.
  - Add tests for the narrow-January year mark and the Path steps list year logic.
  - Add tests for TASK-053's `:no_change` flash and the missing-number clause (`path_live.ex:152-161`).
  - Add a test for `ApiJSON`'s `hours(nil)` guard.
- Fix the flaky `coach_live_test.exs` "failure row 9" if TASK-038's Group 7 rework has not already done it.
- Already done (coordinator, 2026-12-06):
  - TASK-059 pass 3b fixed the "Hello, Ana." flake at `coach_live_test.exs:77` with `render_async`; it passed 10 of 10 runs.
  - "Failure row 9" was fixed by TASK-038 (00531db).
- From the Group 10 round 3 review, these paths have no test. Add one for each only if it can be driven without mocking the Repo:
  - the `cv_failure/2` changeset clause in `start_live.ex` ("could not be started");
  - the Goal empty-title `sb:focus` push (`goal_live.ex`, about line 94);
  - `Paths.step_number/2` returning nil, and the session line it then renders;
  - the `discard_unstarted/1` error arm other than `:has_goal`.
- From the Group 10 round 1 and 2 reviews:
  - the pushback test sends a bare `{:plan_changed, 99}`; cause a real change instead;
  - the `coming_back_test.exs:98` name overclaims;
  - the `clock_offset_days` save and restore repeats across tests; move it into a helper;
  - drive the 429 path through StartLive;
  - the Tool error rollback (an error in a later tool undoes an earlier write in the same call) has no test.

## Acceptance Criteria
- [x] Every file under `test/` reviewed against Standing rule 13
- [x] Tests that only check static copy, CSS classes or bare element existence are removed or merged into a test that guards a behaviour
- [x] Near-duplicates failing for the same reason are merged into one test
- [x] Tests that restate the implementation are removed
- [x] Every design-required test is kept: each design 5.7 failure row, the planner properties, learner scoping, key-absent-from-logs, the commit gate, CV file never stored
- [x] No file under `lib/`, `assets/`, `priv/` or `config/` changes
- [x] Implementation Notes hold a short table of each removed or merged test and why, plus the before/after test count
- [x] `mix test` and `mix precommit` pass
- [ ] Red-run: N/A for deletions only; record it per removed file if the guard requires it. Never fabricate evidence

## Commits
21678dfff38df989b8315a64421ab49c0d52536c
9fe4c72f903a4a34896e66e6bb70aa54f1665dbc
90b53b844bcba2fd12ed308d1de03a6078bd29f9
9db7b5059130c8a8e68517da3fd8d42fc09c3341
02330eba389fff78dbef513a2c5a5aacac547e25
095eb88239a90174e6711c701cd4b1f66876fc27
047c47751dcabd504a41bdf692c87211c109103d
afcfd674952238f8fc148e8acbf4eda948830c7e

## Implementation Notes

### Pass 1 (coach tests)

| Test | Change | Why |
|---|---|---|
| `test/support/coach_script.ex` (new `Switchback.CoachScript`) | added | One Req.Test script helper (`script/1`: replies in order, nil or past the end is a 529; `last_request/0`). Counter under `start_supervised!` with a unique id. Now used by loop, interview, arguing and coach_live tests, replacing three local copies. |
| `coach_history_test.exs` "failure row 12: a turn cut off after a tool call..." | moved into `coach_live_test.exs` (describe "history"); file deleted | Its setup and mount helpers copied `coach_live_test.exs`. Dropped the meaningless `[data-line=done]` check and the `send` variable. Now scripts only "Hello." and a tool_use, so every later request is a 529 whatever the retry budget. It asserts that "Second" really failed (its done line plus the "The API did not answer" notice) and re-scripts a single good reply before "Third". |
| loop "failure row 10: the overall deadline stops the run" | restored | `done != []` became exact again (`done == 3 x "search_skills"`, 3 requests). The clock now moves 1 s per request instead of per `now/0` read, so the count does not depend on how often Loop reads the clock. |
| loop "failure row 5: a server error after a tool ran still reports that tool as done" | added | The Loop-level check the reviewer asked for: `{:error, %Error{kind: :server}, ["add_custom_skill"]}`, and the tool's own write is kept (one transaction per tool call). |
| anthropic "failure row 5: a retry that succeeds", loop deadline | Agent moved to `start_supervised!` | Group 7 review. |
| retry "failure rows 8, 10, 11, 12: every other outcome..." | split into "failure row 8/10/11/12: ..." | One `failure row N` test per row. `Process.get` indirection left untouched. |
| coach_live describe "notice rows drawn alone" (component render of five rows' bold copy) | removed | Four of its rows are reached by LiveView tests (row 4 retrying, row 8, row 10, row 12 Stop). It only asserted copy. |
| coach_live "failure row 6: a timeout after its one retry offers Try again" | added | Row 6 had no LiveView test. It is driven by `Req.Test.transport_error(:timeout)` and asserts 2 requests, the notice, Try again and the open input. |
| coach_live "failure row 4: the spend limit stops at once and says so" | tightened | Now asserts exactly one request. `stub_json` reports each request. |
| coach_live "the sticky coach gets its learner from the session" | trimmed | Dropped the bare-existence checks (`#coach-panel`, `#coach-empty`). Kept the status and the enabled input. |
| arguing "a hard-prerequisite move is refused..." | tightened | Compares against one literal sentence instead of `Paths.refusal_text`. Dropped the `atomize/1` helper. |
| tools "update_profile set records a coach-sourced row" | merged into "update_profile set whitelists what the model sends" | Near-duplicate: the whitelist test already sets level 3 and checks source :coach and confirmed false. It now also checks the level. |
| tools "reorder of a skill outside the path is an error" | fixed | It used a nonexistent id, so it really tested an unknown skill. It now uses a real skill outside the path and asserts the "not in the learning path" error. |

- Tool error rollback: not added. Each tool call is its own transaction (design 5.7), so an error in a later tool does not undo an earlier tool's write. The new loop row 5 test asserts that the write is kept. Within one call, no tool writes before a step that can still fail. `set_goal` validates its rows before deleting anything, and "a failing multi-row call changes nothing" already covers that. A test claiming rollback would be false.
- Counts: before 797 (763 tests, 16 doctests, 18 properties). After 800 (766 tests, 16 doctests, 18 properties). `mix test` and `mix precommit` pass.
- `coach_live_test.exs` takes about 21 s of wall time, both at base and after this pass. The tests themselves total under 0.5 s, so the time goes to teardown after the `stub_hang` tests (the request process blocks in `receive`). This pass does not change it.

### Pass 2 (Start, GitHub import, CV intake)

| Test | Change | Why |
|---|---|---|
| start_live "the CV file is never stored: its upload is deleted once read and no byte reaches the database" | added | Design 7. Uploads a TXT CV through Start, finds its Plug.Upload temp file by content (so the check can see a stored CV), monitors the owning upload channel, reads the CV, then asserts the file is gone and no text column in any SQLite table holds the CV's marker (while the model's evidence text is found, so the scan reaches the rows). |
| start_live "the GitHub token never reaches the log, even when a repo read crashes" | moved from github_test (unit) to Start | `capture_log` around a whole Start import with a fake token and a crashing repo, so the crash report, Intake and StartLive logs are all covered. Env restored on exit. |
| import "failure row 14: a repo that crashes is named as skipped, and the rest still import" | added | Page-level row 14 on Skill profile: the repo chip says "could not be read", the summary says "Read 1 of 2 repos · 1 skipped", no error, and the other repo's skills are saved. |
| start_live "a GitHub 429 is not the username's fault..." | replaces the 403 Start test | Drives the 429 arm through StartLive (message without a reset time, field unmarked, no learner left). The 403-with-reset path stays at page level in import "failure row 13". |
| start_live GitHub happy path, import Profile happy path | `busy?` replaced | `Fx.stub(hold: true)` holds the account request until released, so `aria-busy` is checked while the import is known to be running. |
| import "the bar fills with the repos read and the status region holds only the summary" | merged into the Profile happy path, dropped | Duplicated the happy path. Its own checks (bar aria-hidden at 100, `#import-line` not a status region, no problem line) moved into it; the stale name goes with it. |
| import "Intake counts the failure apart..." | tightened | Exact `failed: 1` (one Elixir skill from an ancient repo), exact problem text; dropped the tautological `refute summary.home_stack_failed?`. |
| import "a home stack that could not be saved is named, alone or after failed skills" | added | Unit test of `Intake.problem_text/1`'s home-stack arm (not drivable through an import: the stacks are short tiers-table names). |
| import "the running bar is a percentage..., capped at 99" | kept | Already a unit test of the cap; it is a real behaviour (the bar only reaches 100 when the summary lands). |
| start_live heading / "three plum buttons" / "three cards are sections" | merged into "Start offers the three ways in as named sections, before any coach or path chrome" | Dropped the `.btn-go--solid` class and count checks and the heading copy; kept the `aria-labelledby` sections and the absent coach, ribbon, running head and continue field. |
| start_live "the GitHub field has its label..." | merged into the empty-username test | Same field; label and limits line kept as one check each. |
| start_live "How it goes is four stages on one grid" | removed | Static structure (Group 3 "four-stage static copy test"). |
| start_live "a chosen file shows its row..." + "Remove drops the chosen file" | merged | One choose-then-remove flow; dropped the class check on Read my CV. |
| start_live "a TXT file goes to the coach...", "a DOCX goes to the coach..." | removed | Same wiring as the PDF page test; the per-format shapes are unit tests in cv_test. |
| start_live "a file with no text says so" | removed | Same Start path as the unreadable DOCX test; `:empty` is a cv_test unit test. |
| start_live over-5-MB test | trimmed | Dropped the `.drop--err` class check. |
| start_live "a failed read leaves no learner row behind" | merged into the unknown-user test | Same stub and same failure. |
| start_live "Choose skills posts to Start, which opens Skill profile's add-skill search" | trimmed to "Choose skills posts to Start, and opening Start makes no learner" | The redirect and the open search are start_controller and profile_live tests already. |
| start_live "a returning learner is reused, not duplicated" | moved to start_controller_test | A controller behaviour; now also asserts the session keeps the same learner. |
| start_live all `render_async(view)` | `render_async(view, @await)` (2_000) | TASK-045 flake. No other file in the suite still uses the 100 ms default. |
| start_controller "a forged token falls back..." + "a token that does not verify says nothing was added..." | merged | Same forged token. |
| start_controller "a singular count reads as one skill" | removed | Pluralisation copy, already shown by the CV happy path's "Found 1 skill" and "Added 1 skill from ana-cv.txt". |
| cv_test "supported?/1 and kind/1 go by the extension" | removed | Restated `kind/1`; the capitals case is in the TXT test (`ana-cv.TXT`), unsupported types in "any other type is refused". |
| coming_back "a learner without a goal sees Start" + "no cookie shows Start" | merged | One behaviour, two openers. |
| coming_back "the popover keeps a hidden failure notice and a field..." | renamed | Now "the popover's fallback field holds the copy control's resume link, with an alert for a failed copy". |
| missed_day, clock, calendar_controller clock offset save/restore | shared | `Switchback.DemoClock.restore_on_exit/0` in `test/support/demo_clock.ex`. |
| import + start_live helpers (skills, mount, rate-limit stub, `busy?`) | shared | `SwitchbackWeb.ImportHelpers` in `test/support/import_helpers.ex`; `:hold` added to `Switchback.GitHubFixtures.stub/1`. |

- Not added, not drivable without mocking the Repo: the `cv_failure/2` changeset clause (`Learners.create_learner/0` casts no fields, so its insert fails only on a database error) and the `discard_unstarted/1` changeset arm (`Repo.delete(allow_stale: true)`; every table referencing learners cascades).
- Production note for the owner (not changed, lib is out of scope): `Switchback.Intake.CV.supported?/1` has no caller.
- Counts: before 800 (766 tests, 16 doctests, 18 properties). After 789 (755 tests, 16 doctests, 18 properties). `mix test --exit-status 1` and `mix precommit` pass.

### Pass 3 (Gap analysis, Learning path, schedule, estimates, Goal, Progress check)

| Test | Change | Why |
|---|---|---|
| estimate "REST API to GraphQL has no authored transfer" | removed | Checked the overlay data, not a behaviour (Group 4 padding). |
| estimate property "the breakdown adds up" | renamed | Kept: the printed breakdown must sum to the total, and the 1 h floor's credit cap is what keeps it true. The new name says so. |
| gap "classifies missing, partial and held" | trimmed | Dropped the default-value line (`skip_credit == nil`, `auto_added == false`), which was Group 4 padding. |
| gap "output order does not depend on input order" | merged into the determinism property | Duplicate. The property now also asserts that goal skills come before the automatic prerequisites. |
| gap_live "a click pins... Esc clear it", connected_views "...Esc clears it" | renamed to "clear_pin" | They fire `clear_pin`, not a key press. Esc stays a browser check. |
| gap_live custom skill flow | trimmed, renamed | Dropped the `.hero-light-bulb-mini` class check. The name now states the same-name reuse that the test asserts. |
| gap_live "two mistakes... focus to the summary" + "...lists them in a summary" | merged | Same submission. Dropped the static help-text line. |
| gap_live glyph test | renamed | Now "keeps its chosen kind and no other learner sees it". It asserted no glyph. |
| gap_live / path_live no-goal tests | trimmed | Dropped the heading copy checks. |
| layout "Saves and Time add up to the plan's figures" | removed | Tautology: `saves` is that sum and `hours` is copied from the plan. The per-row saves are pinned by the helper, part-way and skipped tests. The page test checks the total against an independent figure. |
| schedule_view freed test | rewritten | Literal `%{days: 21, weeks: 3}`, plus the one-week floor: a ghost 2 days past the finish gives `weeks: 1`. |
| schedule_view "the summary names the weeks and the finish date" | removed | Same string as the chart's text-alternative test, which already asserts the finish date and the week count. |
| schedule_chart "a month that starts a year names it, in full when wide and short when narrow" | added | Narrow-January year mark (`’27`, `’28`) against the wide full year. |
| core_components toast "...holds it at least 8 seconds" | renamed | The hold time is JS; the test only sees the hook wiring. |
| goal_live heading/three-ways, "removing... drops it", "the running head leads back" | removed or merged | Bare existence. The remove is the Undo test's first half (it now checks the DB count). The back link moved into the "where you are" test. |
| goal_live continue-field and table tests | trimmed | Dropped the plum `bg-primary` count and the `label.size-6` class check (Group 3 class duplicates). |
| goal_live "a manual goal needs a title" | tightened | Asserts the `sb:focus` push to `#manual-title` (Group 10 round 3). |
| goal_live distance badge | tightened | The effect text must read `x#{Tiers.factor(:far)} hours` (TASK-052). |
| goal_live "focus moves on after a remove" | tightened | Was a disjunction. Now, by order: a middle row goes to the next row's Remove, the last row to the previous one. |
| profile_live heading/empty state, "removing a skill drops its row", "level radios... 24 px" | removed or merged | Bare existence, a duplicate of the Undo test (which now checks the empty state and the DB), and a `size-6` class check. |
| profile_live continue-field tests | trimmed | Dropped the plum count and the stage-tab ribbon lines, which the stage-marks test and `layouts_test` cover. |
| progress_live "before a path exists" | split and tightened | The no-goal test keeps the copy and the link. A new test sets a goal with no skills and refutes the session buttons, so the refute no longer passes structurally. |
| progress_live week strip | trimmed | Dropped the bare `#last-week` check. |
| progress_live "a session whose step has no number leaves the step out of its line" | added | The `step_number: nil` branch of the session line. |
| progress_test | tidied, extended | `StudyDays` alias at the module top (`set_goal` already matched `{:ok, _}`). The "today" test now also asserts `%{session: nil, step_number: nil}` once every step is done. |
| path_live "lists the steps..." | tightened | The level numbers are back (`held → to target`). Dropped the heading copy and the bare chart and finish-date existence checks. |
| path_live "a step's dates carry the year only when they cross one" | added | A 400 h step always crosses a year. Every row shows a year exactly when its own dates cross one, on any run date. |
| path_live "only the current step says Today, and the ribbon..." | trimmed | Ribbon lines removed: `layouts_test` and the profile stage-marks test cover them. |
| path_live open-step test | trimmed | Needs-first and helper lines duplicated the test above it; move-button existence dropped. |
| path_live two "changing minutes per day" tests | merged | Same change. One test asserts the saved budget, the label, the finish, the bars and the flag. |
| path_live "insisting does not move a step past a hard prerequisite" | merged into the refusal test | Same move. |
| path_live pushback cleared from elsewhere | real change | A real `set_order_preferences` and replan replace the bare `{:plan_changed, 99}`. |
| path_live "Move anyway saves the learner's order as their preference" | tightened | Asserts the stored waiver; dropped the duplicate status line. |
| path_live "History lists the stored versions, newest first" | removed | Duplicate of the path_history popover test. |
| path_history restore | extended, added | Restoring v1 twice gives the `:no_change` flash and stores nothing. A new test covers the missing-number and bad-number restore, which fails inline and stores nothing. |
| api_controller "a path step with no estimate reports 0 hours..." | added | `ApiJSON`'s `hours(nil)` guard, plus the normal hours value. |
| tiers "stacks lists every home stack" | removed | It only checked the table's row count. |
| goal_test "list_goal_skills preloads the skill", profile_skills "list_profile preloads the skill" | removed | They restated the query. Every page that shows a skill name depends on the preload. |

- Swept with no change: calendar, calendar_controller, paths, planner, planner/planning/schedule properties (design 7 keeps both determinism properties), diff, skip_credit, versions and schedule tests. Those test domain rules or learner scoping.
- Counts: before 789 (755 tests, 16 doctests, 18 properties). After 778 (744 tests, 16 doctests, 18 properties). `mix test --exit-status 1` and `mix precommit` pass.

### Pass 4 (shell, components, controllers, auth, skills, learners, the rest)

| Test | Change | Why |
|---|---|---|
| layouts "four rubric tabs in order", "only the active tab carries aria-current", "done tabs say so...", "no active tab leaves every tab unmarked" | merged into one tab test | One nav, one behaviour: links in order, exactly one `aria-current`, done in text, none disabled. Tab label copy dropped. No-active is goal_live's "where you are" test. |
| layouts "on the Goal page the Skill profile tab shows the trail", "off the Goal page no tab shows a trail" | removed | goal_live's page test asserts the trail and no current tab; it now also asserts the screen-reader words "you are on Goal". |
| layouts "no daisyUI classes are rendered", "the shell has a coach toggle..." | removed | A CSS-class check (design_system_test keeps daisyUI out of the CSS) and bare existence. |
| layouts ribbon "a page with nothing to continue, like Start, has none" | removed | start_live already refutes `[data-ribbon]` on Start. |
| layouts `stage_marks/2` nothing-yet + Gap-hands-on | merged | One test of the ribbon moving from Gap analysis to Learning path; the path-exists case stays. |
| layouts running head "absent without a goal", "absent without a learner" | removed | profile_live and start_live assert both at page level. The "names who, from and to" test stays (name, home stack, distance badge). |
| layouts input error / no error | merged | aria-invalid and aria-describedby appear with an error and only then. |
| screens_smoke_test (6) | file removed | Heading and hero existence on pages that each have their own LiveView test file mounting them. |
| error_json_test (2) | file removed | Restated the generated `ErrorJSON`. The JSON 404 is now checked through the endpoint. |
| error_html "404 says nothing is there..." | replaced | Endpoint level (carried item): an unknown address answers 404 with the app's page and its way home, and an unknown `/api` address a JSON 404. |
| error_html "the page stands alone..." | merged into the 500 test | One line: no stage tabs or account on the error page. |
| skill_icon "the sprite holds the 15 marks of the slug map, and no brand colour" | renamed, slug list dropped | Carried item 2: the list restated the sprite. Now "its marks carry no colour of their own". The overlay-slug test keeps the sprite honest. |
| skill_icon "takes the glyph of its kind, in muted" | removed | Restated the kind-to-glyph map and a `.text-muted` class; the Profile page test covers the fallback glyph. The custom-skill concept glyph test stays. |
| skill_icon "user params cannot set a skill's icon" | merged into schemas "params cannot set..." | Same cast whitelist; `:icon` added there. |
| skill_icon GitHub chip, Goal rows, Start card marks | removed | Static decoration and the same component wiring as the Profile rows test. |
| seed "every name in the overlay resolves to a skill" | extended | Icon keys added (carried item 1): an icon keyed by an unknown name would never be applied. |
| seed "seeding stores..." | trimmed | Literal 110, 10, 53, 41 counts restated the data files; counts now compare against the overlay, with the kit's 100. |
| schemas: Skill "accepts valid input", "requires name, slug...", "unique slug" + "slug ignores case", "kit_id is unique", "seed_changeset/2 sets...", "SQLite reports a missing parent..." | removed or merged | Restated `validate_required`, the indexes and SQLite. One test keeps "a taken slug, in any case, is a slug error". |
| schemas: Prerequisite "accepts valid input", "requires every field..."; Transfer bounds + range, "requires...", "a nil pair..." | removed or merged | Restatements; one "percent is 1 to 90" test keeps the domain bound. Self and duplicate pair tests stay. |
| skills "get_by_name/1 finds a seeded skill", "get_template/1 finds by slug" | removed | Thin lookups every other test and the Goal template test exercise. |
| skills "graph/1 carries..." | trimmed | Dropped `map_size == 110`, `is_list`, `is_map` shape checks. |
| learners "for_learner/1 wraps...", "touch_last_seen/2 stores the time", "skills.learner_id references learners" | removed | Restatements; last seen is tested through the plug in learner_auth. |
| learner_auth `:require_scope` continue + redirect | removed | Every page test with no learner asserts the redirect to `/`. |
| learner_auth plug "assigns the scope", "assigns nil for a missing learner" | merged | One plug test, both cases. |
| resume "an invalid token..." + "without a token..." | merged | Same calm failure. |
| telemetry "metrics/0 counts..." | removed | Restated the metric definitions. Event, retry and no-key-in-metadata tests stay. |
| distance_badge (3 generated) | merged into one | Each badge's effect text equals `Tiers.factor/1`, not a hard-coded copy of the table. Word copy dropped. |
| design_system font + licence | merged; primary colour literal dropped | One served-font test; the colour value was static. |
| core_components "field_error" | removed | Covered by the input test and the page field-error tests (path budget, gap custom kind). |
| schedule_chart "one bar per step, with the today marker and the finish flag" | trimmed, renamed | Now each bar's label names its skill and number; bare marker existence dropped. |
| github "failure row 14: progress is reported once per scanned repo" | renamed | Not a failure behaviour (every repo succeeds). Now "progress is reported once per scanned repo, so the bar can count them". |
| progress_live "failure row: a save that cannot happen..." | renamed | No design 5.7 row; the unnumbered prefix was misleading. |
| coach_live `stub_hang` and the row 4 busy-API hang | fixed | Carried item 4. LiveViewTest starts each LiveView with `await_asyncs_on_graceful_shutdown`, and its shutdown helper waits up to 5 s (`@async_shutdown_timeout`) for a running `start_async`. A stub that never answers held each of four tests for the full 5 s. The hang now monitors the test process and exits when it goes, so teardown is immediate. What the tests assert is unchanged. The file went from about 22 s to under 1 s; the whole suite runs in about 8 s. |

- Swept with no change: charts, route_rows, core_components error_summary/toast/app_bar, calendar_controller, start_controller, api_controller, keyless_dev_tools, evidence, signals, clock, commit gate, mix smoke task, coach demo (row-mapped faults and the dev page not routed). These guard user outcomes, a11y, domain rules or security.
- Failure rows: rows 1-14 each have at least one `failure row N` test (`grep -rn "failure row" test/`). Repeats within a row name different parts of that row (row 4 rate limit vs spend limit, row 8 refusal alone vs after a tool, row 12 Stop vs cut-off turn, row 13 unreachable/unknown/rate limited, row 14 crash vs timeout).
- `coach_live_test.exs` failed once (24/25) in the first timing run of this pass, before the hang fix, with the trace cut off so the test is unknown. After the fix it passed 12 of 12 single-file runs and three full runs.
- README's failure table lists test names that no longer exist (passes 1 and 4: `failure rows 8, 10, 11, 12...`, the `coach_history_test.exs` file, `failure row 14: progress is reported once per scanned repo`). README is outside this task's scope.
- Counts: before 778 (744 tests, 16 doctests, 18 properties). After 727 (693 tests, 16 doctests, 18 properties). `mix test --exit-status 1` passed twice, `mix precommit` passed, `mix format --check-formatted` clean. No file under lib/, assets/, priv/ or config/ changed.

### Summary

- Total before the audit: 797 (763 tests, 16 doctests, 18 properties). After: 727 (693 tests, 16 doctests, 18 properties).
- Not done, by design or not drivable:
  - Tool error rollback: the code commits each tool call on its own (design 5.7), so the behaviour asked for does not exist. The loop row 5 server-error test pins the real behaviour.
  - `cv_failure/2` changeset clause and the `discard_unstarted/1` other arm: reachable only by a database error, so not drivable without mocking the Repo.
  - `Paths.step_number/2` returning nil for a step missing from the schedule: only reachable in a component render; the session-line branch it feeds is tested in progress_live.
  - Endpoint-level 500: no route raises on purpose, so the 500 page stays a template render test. The 404 is endpoint level.
