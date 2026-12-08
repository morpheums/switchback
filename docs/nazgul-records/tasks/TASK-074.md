---
status: DONE
---
# TASK-074: TASK-072 review follow-ups (non-blocking findings, fix them)

## Metadata
- **ID**: TASK-074
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-072
- **Files modified**: ["lib/switchback_web/live/path_live.ex", "test/switchback_web/live/path_live_test.exs", "lib/switchback/coach/tools.ex", "test/switchback/coach/tools_test.exs", "test/e2e/motion_and_theme_test.exs", "test/e2e/failure_rows_test.exs", "test/e2e/two_tabs_test.exs", "test/support/e2e_case.ex", "test/support/coach_script.ex", "mix.exs", "docs/agent-decisions.md"]
- **Traces to**: TASK-072 review (nazgul/reviews/TASK-072), non-blocking findings
- **Retry count**: 0/3
- **Created at**: 2026-12-06T13:34:59Z
- **Source**: manual (via /nazgul:task add)
- **Base SHA**: 7ca0fe6a17ca363abb2758601b98d8513637345a

## Description
TASK-072 review follow-ups (non-blocking findings, fix them): (1) lib/switchback_web/live/path_live.ex plan-change handler reseeds the budget form on every plan change, wiping an unsaved 'Other' minutes entry or minutes_error in this tab: only reseed when the stored budget differs from the form's, test-first in path_live_test; (2) lib/switchback/coach/tools.ex: dispatch/4 doc says 'single transaction' but the plan-version write runs after the tool commit: fix the doc, and make the post-commit Paths.current_with_version/1 failure not crash the coach turn (the tool already committed; log and return the tool result), test that a tool which changes nothing writes no new plan version; drop `reorder` from the broadcast list if Paths.reorder already broadcasts (or one-line why); (3) test/e2e/motion_and_theme_test.exs E8 compares a raw oklch token to computed backgroundColor: compare computed values of two elements or a known rgb instead; (4) test/e2e/failure_rows_test.exs row 12: the minutes_per_day == 20 assertion cannot fail because the held stub never returns a tool call: make the held reply contain a set_time_budget tool call so Stop really discards it; add `after` to the bare receive; (5) test/e2e/two_tabs_test.exs calls PlaywrightEx directly (transitive dep): use phoenix_test_playwright's public API for the second tab if it has one, else one-line why; (6) mix.exs e2e_setup: a missing npm raises a raw :enoent: Mix.raise a plain message naming Node/npm. Depends on TASK-072. Files: lib/switchback_web/live/path_live.ex, test/switchback_web/live/path_live_test.exs, lib/switchback/coach/tools.ex, test/switchback/coach/tools_test.exs, test/e2e/motion_and_theme_test.exs, test/e2e/failure_rows_test.exs, test/e2e/two_tabs_test.exs, test/support/e2e_case.ex, test/support/coach_script.ex, mix.exs, docs/agent-decisions.md

## Acceptance Criteria
- [x] (1) A path_live_test, written first and seen red, shows an unsaved 'Other' minutes entry and its minutes_error survive a plan change in the same tab; the plan-change handler reseeds the budget form only when the stored budget differs from the form's.
- [x] (2) `dispatch/4`'s doc no longer claims a single transaction; a failure of the post-commit `Paths.current_with_version/1` is logged and the tool result is returned, not raised; a tools_test proves a tool that changes nothing writes no new plan version; `reorder` is dropped from the broadcast list if `Paths.reorder` already broadcasts, else a one-line why.
- [x] (3) E8 compares computed values (two elements, or a known rgb), not a raw oklch token against computed `backgroundColor`.
- [x] (4) Failure row 12's held reply carries a `set_time_budget` tool call, so the `minutes_per_day == 20` assertion can fail if Stop does not discard it; the bare `receive` has an `after` timeout.
- [x] (5) two_tabs_test opens the second tab through phoenix_test_playwright's public API if one exists; otherwise a one-line comment says why it calls PlaywrightEx.
- [x] (6) `mix e2e_setup` without npm on PATH fails with a plain `Mix.raise` message naming Node/npm, not a raw `:enoent`.
- [x] (7) QA round 2 on TASK-072: docs/agent-decisions.md entries (about lines 926 and 930) say the bugs were "Found by journey E7/E4", but those journeys were never run at base; reword to "Journey E7/E4 asserts this; the unit case fails at base 7775e17".
- [x] `mix precommit` passes; `mix test --only e2e` passes; judgment calls recorded in docs/agent-decisions.md.

## Implementation Notes
Coordinator, red runs for the three e2e files (failure_rows, motion_and_theme, two_tabs): the gate requires one entry per changed test file, so the coordinator captured them with red-run.sh and `--only e2e` at base 7ca0fe6. All three exit 1 with no case named, and that red is environmental: config/test.exs points the Playwright driver at the tree's own `_build/playwright`, which the throwaway base tree does not have, so nothing ran. These entries prove nothing about old behaviour and must not be read as a red. The honest evidence: these are test-tightening changes over behaviour that already worked. Row 12's new assertion was shown able to fail by a temporary mutation (Stop without `cancel_async` → minutes 30, not 20; not committed). E8's pixel comparison and two_tabs' second session pass at base by design (robustness, not a bug fix). The behavioural reds of this task are the hand captures of path_live_test and tools_test below.
- (1) `path_live.ex`: the page keeps `budget_seed` (the minutes the form was built from); `:plan_changed` reseeds the form and clears `minutes_error` only when the refreshed learner's minutes differ. Test "an unsaved Other entry and its error survive a plan change in the same tab" types Other 300, moves Docker up in the same tab (its load stores and broadcasts a version back to this tab), then asserts the 300 entry, aria-invalid and the error. Written first; red before the fix on `#budget-other[value='300'][aria-invalid=true]`.
- (2) `tools.ex`: doc says the tool runs in one transaction and the version write after it is separate; `store_plan_version/2` rescues, logs `coach <tool>: plan version not stored: ...` and the tool result is returned. `reorder` stays in `@plan_inputs` with a one-line why: `Paths.reorder/4` ends in `Paths.current/1`, which stores and broadcasts nothing. New tests: "a tool that changes nothing writes no new plan version" (same budget again: same version, one history row, no `:plan_changed`; passes at base, a guard, not a red) and "a failed plan-version write after the commit still returns the tool's result" (a SQLite trigger refuses `plan_versions` inserts inside the sandbox; red at base with the raised `Exqlite.Error`). The rescue path's log text is generic; no key or learner data.
- (3) E8 paints the body's computed background and the `--color-ground` token on a 1-pixel canvas and compares rgb pixels, plus every channel > 200 (the page is light).
- (4) Row 12's held stub now replies, once released, with a `set_time_budget` 30 tool call, and a later request in the same process gets "Done." so a run that outlived Stop would finish. The test sends `:release` to the run after Stop; the receive has `after 10_000`. Checked by temporarily replacing `cancel_async` in the Stop handler (not committed, file restored, `git status` clean): row 12 failed with `assert Learners.get_learner(scope.learner.id).minutes_per_day == 20`, left 30, right 20.
- (5) phoenix_test_playwright 0.19.0 has no public "new page in this context"; `PhoenixTest.Playwright.build/1` is `@doc false`. `PhoenixTest.Playwright.Case.do_setup/1` is documented and public ("the setup functions in this module are public for your convenience"); the test takes a second session from it and signs it in through the resume link. No direct PlaywrightEx call remains.
- (6) `e2e_setup` looks up npm with `System.find_executable/1` and `Mix.raise`s "e2e.setup needs Node.js and npm on PATH. Install Node.js, then run it again." Checked with a PATH holding only elixir/erl/mix: the fix prints that message; base printed a raw stack. Side effect worth knowing: a first attempt whose PATH still held npm ran the real setup, downloading Playwright and Chromium into this worktree's `_build/playwright` (inside the project, gitignored).
- (7) Both entries now read "Journey E7/E4 asserts this; the unit case fails at base 7775e17". Four TASK-074 entries added to `docs/agent-decisions.md`.
- Red-run: `red-run.sh` captured path_live_test and tools_test (exit 1 at base, "without naming a case"). Hand capture, detached worktree at 7ca0fe6 with the task's test file copied in, `MIX_BUILD_PATH` inside it, removed after: path_live_test 39/40, failing "test time budget an unsaved Other entry and its error survive a plan change in the same tab", `code: assert has_element?(view, "#budget-other[value='300'][aria-invalid=true]")`; tools_test 31/32, failing "test a failed plan-version write after the commit still returns the tool's result", `** (Exqlite.Error) disk full` from `Tools.dispatch` (insert_or_raise via current_with_version). The three e2e files: the implementer's red-run without `--only e2e` ran 0 tests; the coordinator's later capture with `--only e2e` is environmental (see the coordinator paragraph above). They are robustness changes that pass at base: E8 (comparison form), two_tabs (public API), row 12 (held reply; its guard shown by the temporary Stop break above). No N/A token claimed.
- Runs in the worktree: `mix precommit` 741 passed (16 doctests, 18 properties, 707 tests), 15 excluded, credo clean; `mix test --only e2e` 15 passed twice (16.0 s and 15.5 s).

## Commits
4112faf7db58092aef002733ab0d9d56ab756749
fe878c1da1235c751a8d57d8c1c6601b4073835a
e50c33ae6a85061a46ba0c65316f2690ac854e09


## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 7ca0fe6a17ca363abb2758601b98d8513637345a
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/path_live_test.exs` in a detached worktree at `7ca0fe6a17ca363abb2758601b98d8513637345a`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 30s
  - captured-by: scripts/red-run.sh at 2026-12-06T13:44:10Z
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 7ca0fe6a17ca363abb2758601b98d8513637345a
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs` in a detached worktree at `7ca0fe6a17ca363abb2758601b98d8513637345a`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-06T13:44:17Z
- red-run: test/e2e/failure_rows_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 7ca0fe6a17ca363abb2758601b98d8513637345a
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 --only e2e test/e2e/failure_rows_test.exs` in a detached worktree at `7ca0fe6a17ca363abb2758601b98d8513637345a`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 91s
  - captured-by: scripts/red-run.sh at 2026-12-06T13:49:05Z
- red-run: test/e2e/motion_and_theme_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 7ca0fe6a17ca363abb2758601b98d8513637345a
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 --only e2e test/e2e/motion_and_theme_test.exs` in a detached worktree at `7ca0fe6a17ca363abb2758601b98d8513637345a`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 30s
  - captured-by: scripts/red-run.sh at 2026-12-06T13:49:37Z
- red-run: test/e2e/two_tabs_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 7ca0fe6a17ca363abb2758601b98d8513637345a
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 --only e2e test/e2e/two_tabs_test.exs` in a detached worktree at `7ca0fe6a17ca363abb2758601b98d8513637345a`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 21s
  - captured-by: scripts/red-run.sh at 2026-12-06T13:49:59Z
<!-- red-run.sh:end -->
