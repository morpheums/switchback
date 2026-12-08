---
status: DONE
---
# TASK-120: Complete the gate and tidy the test seams (panel J-3 and J-4: T-1, T-2, T-3, T-6, T-9, T-10, T-11)

## Metadata
- **ID**: TASK-120
- **Group**: 18
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-119
- **Delegates to**: implementer
- **Files modified**: ["mix.exs", ".github/workflows/ci.yml", ".credo.exs", "test/test_helper.exs", "test/support/*.ex", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "test/switchback_web/*_test.exs", "test/switchback_web/*/*_test.exs", "test/switchback/intake_test.exs", "docs/agent-decisions.md"]
- **Wave**: 70, after TASK-119; TASK-112 depends on this task
- **Traces to**: `docs/quality/joint-signoff.md` J-3 and J-4; `docs/quality/review-tests.md` T-1, T-2, T-3, T-6, T-9, T-10, T-11
- **Retry count**: 0/3
- **Created at**: 2026-12-07T18:47:25Z
- **Claimed at**: 2026-12-07T20:35:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: d2abe28a705d93e1b3e85aedb7f331432cee5fa6
- **Decision**: none (no work-log change)
- **UI task**: no
- **Source**: manual (the code-quality panel's joint sign-off, docs/quality/joint-signoff.md; the owner said "Go" on 2026-12-07)

## Description
**J-3: complete the gate.**
- The precommit test step runs with `--warnings-as-errors`, so warnings in test files fail it.
- CI runs the same, plus `mix deps.unlock --check-unused`.
- Credo's `UnsafeToAtom` check is enabled.

**J-4: test seam hygiene.**
- T-1: `ExUnit.start(assert_receive_timeout: 1_000)` in `test_helper.exs`, and the local `@await` constants go. About 20 `assert_receive` calls on messages from other processes relied on the 100 ms default.
- T-2: add `setup {Req.Test, :verify_on_exit!}` to every module that uses `Req.Test.expect`. There are about 20 expects that nothing verifies.
- T-6: a guard in DataCase and ConnCase refuses `async: true` on SQLite. Fix their moduledocs, which still advertise async for PostgreSQL, to one line.
- T-9: remove the `apply/3` call and the test that exists only to dodge the type checker.
- T-10: turn in-test loops into named tests.
- T-11: move the Intake tests to the domain test folder.

## Acceptance Criteria
- [ ] A warning in a test file fails `mix precommit`.
- [ ] Every `Req.Test.expect` is verified on exit.
- [ ] Setting `async: true` on a database case raises a clear error.
- [ ] The suite and the e2e count are unchanged except for the deliberate moves and renames. These changes only tighten checks, so the evidence is the full base pass plus the one-move gate switch, logged.
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
**Changes.**
- J-3: `precommit` runs `test --warnings-as-errors` (flag checked in `mix help test`). CI runs `mix deps.unlock --check-unused` (checked in `mix help deps.unlock`) and `mix test --warnings-as-errors`. `UnsafeToAtom` moved to Credo's enabled list; no hits. The flag found two real warnings (unused aliases after the Intake move), fixed.
- T-1: `assert_receive_timeout: 1_000` in `test_helper.exs`. The `@await` constants, the literal `2_000` waits (gap_live, start_live, profile_live) and the explicit `assert_receive` timeouts are gone.
- T-2: `setup {Req.Test, :verify_on_exit!}` in coach_live_test, start_live_test and loop_test. Every expect fires; no test needed fixing.
- T-6: `setup_sandbox/1` raises `ArgumentError` on `async: true`; `shared: true` always. The DataCase and ConnCase moduledocs and generator comments are cut to one line. New `test/switchback/data_case_test.exs` guards it.
- T-9: `apply/3` removed from `planning_property_test.exs`; the type-dodging `new/2 rejects an unknown kind` test deleted from `retry_test.exs`. `failure_rows_test.exs:74` is under `test/e2e/`, out of scope, left.
- T-10: module-level `for` makes named tests in `anthropic_test.exs` (rows 2, 3, 5, 6) and `loop_test.exs` (row 7 malformed bodies).
- T-11: the Intake context tests moved to `test/switchback/intake_test.exs`; `fail_profile_writes/0` moved to `SwitchbackWeb.ImportHelpers`.

**Counts.** Base d2abe28 full `mix test`: 984 passed (17 doctests, 20 properties, 947 tests), 55 excluded. After: 994 passed (17 doctests, 20 properties, 957 tests), 55 excluded (e2e and live, unchanged; `--only e2e --dry-run` could not start the Playwright driver in the scratch tree). Difference +10 tests: row 2 +1, row 3 +2, row 5 +3, row 6 +1, row 7 malformed +3, data_case_test +1, retry_test -1. The Intake move changes no count.

**Test files.**
- test/switchback/data_case_test.exs: new behaviour, captured failing at base (1 case: "a database test that asks for async is refused", "Expected exception ArgumentError but nothing was raised"); red-run.sh block above.
- Tightening only, full base pass: test/test_helper.exs, test/support/data_case.ex, conn_case.ex, import_helpers.ex, test/switchback/coach/anthropic_test.exs, loop_test.exs, retry_test.exs, planning/planning_property_test.exs, intake_test.exs (moved tests), test/switchback_web/live/coach_live_test.exs, start_live_test.exs, import_test.exs, gap_live_test.exs, profile_live_test.exs.

**J-3 proof.** An unused variable added to data_case_test.exs: `mix precommit` ran the suite (995 passed) and then ended "ERROR! Test suite aborted after successful execution due to warnings while using the --warnings-as-errors option". Reverted, not committed.

**Commands.** `mix precommit` in the task worktree: credo no issues, 994 passed. Scratch base run (`MIX_BUILD_ROOT=.../redrun-120 mix test` at d2abe28): 984 passed. red-run.sh with `--copy=test/switchback/data_case_test.exs`: RED confirmed (exit 1); a manual base run showed the real failure. No out-of-scope files needed.

**Coordinator fix.** b3bee28: the Intake move had left `insert_skills`'s `@doc` on the new `fail_profile_writes`; each now has its own doc. Format clean; intake and import tests 11 passed with `--warnings-as-errors`.

**Merge (coordinator).** Merged `--no-ff` at 2f66a47. Main-tree `mix test --warnings-as-errors` after the merge: 994 passed (17 doctests, 20 properties, 957 tests), 55 excluded, 0 failures.

**Gate switch (tightening only).** `git diff d2abe28 2f66a47 -- lib/ priv/ config/ assets/` is empty: the task changed no product code. So the post-merge pass is every changed test file passing in full against the base product code, and the base suite itself passed 984 of 984. `data_case_test.exs` is the one new-behaviour file and has its red-run above. The one-move switch is logged in docs/agent-decisions.md.

## Commits
7e135701f18fff35e39b7ac04979cd1f78578c07
4c1aaa83051ca19938d63655f771a2214e6580ef
b3bee28865d62c32cd5ab0daafa796b69ea6483d
2f66a470b6863f121ee9f4d8521ccc97edd98d68

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. A file that only tightens existing checks uses the full base pass as its evidence, with the one-move gate switch, logged. Never pad a test to satisfy the check.
- **Scope.** Do only what the panel agreed. The over-engineering traps in `docs/quality/joint-signoff.md` stay out: no `Coach.Client` behaviour, no Mox, no Boundary, no blanket `@spec` on `defp`.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/data_case_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: d2abe28a705d93e1b3e85aedb7f331432cee5fa6
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/data_case_test.exs` in a detached worktree at `d2abe28a705d93e1b3e85aedb7f331432cee5fa6`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-07T20:23:26Z
<!-- red-run.sh:end -->
