---
status: DONE
---
# TASK-078: TASK-073 review follow-ups (live suite hardening)

## Metadata
- **ID**: TASK-078
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-081
- **Files modified**: ["lib/mix/tasks/switchback.live.ex", "test/support/live_case.ex", "test/support/live_gate.ex", "test/support/live_formatter.ex", "test/support/live_unavailable.ex", "test/live/coach_test.exs", "test/live/intake_test.exs", "test/mix/tasks/switchback_live_test.exs", "test/switchback/live_harness_test.exs", "config/runtime.exs", "README.md", "docs/agent-decisions.md"]
- **Traces to**: TASK-073 review findings; CLAUDE.md "Never read, print, store or set an API key"
- **Base SHA**: 883dcf5cd0dfe7d3f79f2e73011b6b618a0bdffb
- **Claimed at**: 2026-12-06T19:50:00Z
- **Retry count**: 0/3
- **Created at**: 2026-12-06T15:03:52Z
- **Source**: manual (via /nazgul:task add)

## Description
TASK-073 review follow-ups (live suite hardening). Depends on TASK-077 (one implementer at a time).

1. `lib/mix/tasks/switchback.live.ex`: run the key-shape scan of `_build/live` even when the test run fails (try/after around the test run), and also scan the captured console output if the task can capture it.
2. The scan also checks for the literal value of `ANTHROPIC_API_KEY` (and `GITHUB_TOKEN` when set), compared in memory, never printed (report only "found key text in <file>").
3. `config/runtime.exs`: its comment says tests never pick up a real key, now stale for the live run; reword in one line. LiveCase restores the app env to what it was before the run (nil in normal tests).
4. LiveCase registers `on_exit` before `put_env`.
5. The task runs `ecto.create --quiet` and `ecto.migrate --quiet` before the test run (the alias is bypassed).
6. Unknown CLI switches fail with a plain message.
7. The call-cap refusal reports as UNAVAILABLE with reason `call_cap`, not as a connection error.
8. `test/live/coach_test.exs`: L3 asserts the three skills are all on the path (no vacuous pass); L4 asserts source `answer` only if the coach is told it is an answer, else `document`; the L6 CV test asserts each row has CV evidence.
9. A unit test that the task exits non-zero on a FAIL and on an UNAVAILABLE result (synthetic, no key).
10. README "Live tests": names `_build/live/summary.txt`, says the exit is non-zero on FAIL/UNAVAILABLE, and warns not to run it alongside another `mix test` (shared SQLite).
11. (Coordinator, from TASK-081.) The plain `mix switchback.live` must fit all eight cases: give each case its own call budget under a run-wide ceiling, or another simple scheme, so no case is starved by the ones before it. Keep the path-with-line selection (`selection/1`, b8c4693) and give it a keyless unit test (the refusal of a path without a line, and the args it builds). Make the L7 assertion nil-safe (`test/live/coach_test.exs` ~139: `(row && row.confirmed) and ...` raises BadBooleanError on a nil row).

## Acceptance Criteria
- [ ] The `_build/live` key scan runs after a failing test run as well as a passing one (try/after), and covers captured console output where the task captures it.
- [ ] The scan matches the literal `ANTHROPIC_API_KEY` value (and `GITHUB_TOKEN` when set) in memory; a hit reports only "found key text in <file>", never the value.
- [ ] `config/runtime.exs` comment reworded in one line; LiveCase restores the prior app env value (nil in normal tests) and registers `on_exit` before `put_env`.
- [ ] `mix switchback.live` runs `ecto.create --quiet` and `ecto.migrate --quiet` before the tests.
- [ ] An unknown CLI switch exits with a plain message.
- [ ] Hitting the call cap reports UNAVAILABLE with reason `call_cap`.
- [ ] L3 asserts all three skills are on the path; L4's expected source follows what the coach is told (`answer` vs `document`); L6 asserts CV evidence on each row.
- [ ] A keyless unit test shows the task exits non-zero on a synthetic FAIL and on a synthetic UNAVAILABLE.
- [ ] README "Live tests" names `_build/live/summary.txt`, the non-zero exit on FAIL/UNAVAILABLE, and the shared-SQLite warning.
- [ ] The plain `mix switchback.live` fits all eight cases with none UNAVAILABLE for the cap (owner runs it with `!`); `selection/1` has a keyless unit test; the L7 assertion cannot raise on a nil row.
- [ ] Judgment calls logged in `docs/agent-decisions.md`; `mix precommit` passes. No key is read, printed or stored by the agent; tests use fake values.

## Implementation Notes
Coordinator (2026-12-06), from TASK-081: `mix switchback.live` already takes test paths with a line number (b8c4693, `selection/1`), so one case can have the whole call cap. Eight live cases no longer fit one 20-call run: the full run left L7 UNAVAILABLE. Decide here whether the full run should split its cap or its cases, so the plain run passes on its own. The auto-mode classifier refuses the agent `mix switchback.live`, so the owner runs it with `!`, and the evidence-gate switch too.
Coordinator (2026-12-06), after the merge: suite 785 passed, 27 excluded. On the owner's "Do all yourself", the coordinator ran `mix switchback.live`: 8 PASS, 0 FAIL, 0 UNAVAILABLE, 0 SKIPPED, no key-shaped text. It then switched `guards.red_run_evidence` off for the one IMPLEMENTED move (the gate named `test/live/intake_test.exs`) and back on. Logged in docs/agent-decisions.md (TASK-078), f25bc80.
Implemented in the TASK-078 worktree (commits below). References:
- Items 1, 2, 5, 6, 9, 11: `lib/mix/tasks/switchback.live.ex`: `ecto.create/migrate --quiet` at :56, try/after scan at :59, `parse!/1` (unknown switches, `selection/1` kept) at :89, `check_summary!/1` (non-zero exit on FAIL/UNAVAILABLE) at :105, `key_shaped_files/2` with in-memory secrets.
- Items 3, 4, 7, 11: `test/support/live_case.ex` (`on_exit` before `put_env` at :72, `@call_cap` UNAVAILABLE at :100/:107/:128), `test/support/live_gate.ex` (per-case budget under ceiling: `begin_case/0`, `remaining/0`, `refused?/0`), `config/runtime.exs` comment.
- Item 8, 11: `test/live/coach_test.exs` (L3 path has all three skills, L4 states it is an answer and asserts `:answer`, L7 nil-safe `match?`), `test/live/intake_test.exs` (CV evidence non-blank).
- Cap scheme: 8 calls per case, 64 per run (see docs/agent-decisions.md TASK-078). Console output is not captured by the task; not scanned.
- Verification: `mix precommit` passed, 785 tests (16 doctests, 18 properties, 751 tests), 27 excluded.

## Commits
38f6d24d3ff20ec88324403763205c2414fa3932
45ebc29e5db8f28173dddc99e96e75a12276c15c

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/live/coach_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 883dcf5cd0dfe7d3f79f2e73011b6b618a0bdffb
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/mix/tasks/switchback_live_test.exs` in a detached worktree at `883dcf5cd0dfe7d3f79f2e73011b6b618a0bdffb`; 6 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-06T23:53:55Z
- red-run: test/mix/tasks/switchback_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 883dcf5cd0dfe7d3f79f2e73011b6b618a0bdffb
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/mix/tasks/switchback_live_test.exs` in a detached worktree at `883dcf5cd0dfe7d3f79f2e73011b6b618a0bdffb`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 33s
  - captured-by: scripts/red-run.sh at 2026-12-06T23:55:32Z
- red-run: test/support/live_case.ex :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 883dcf5cd0dfe7d3f79f2e73011b6b618a0bdffb
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/mix/tasks/switchback_live_test.exs` in a detached worktree at `883dcf5cd0dfe7d3f79f2e73011b6b618a0bdffb`; 6 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-06T23:53:55Z
- red-run: test/switchback/live_harness_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 883dcf5cd0dfe7d3f79f2e73011b6b618a0bdffb
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/live_harness_test.exs` in a detached worktree at `883dcf5cd0dfe7d3f79f2e73011b6b618a0bdffb`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 23s
  - captured-by: scripts/red-run.sh at 2026-12-06T23:54:54Z
<!-- red-run.sh:end -->
Coordinator note (review concern 2): the block's entries for `test/live/coach_test.exs` and `test/support/live_case.ex` are misattributed. They came from a first capture that ran `test/mix/tasks/switchback_live_test.exs`. They are not evidence for those files: the live file is exempt (the owner's live-files rule, 8 PASS live), and `live_case.ex` is support code.

Hand capture (implementer, attributed; the runner named no case lines, only compile and exit status): with only the changed test file copied onto base 883dcf5, the new cases fail because the code they call does not exist there.
- `test/mix/tasks/switchback_live_test.exs`: "an unknown switch stops with a plain message" and "test paths need a line number" fail with `Mix.Tasks.Switchback.Live.parse!/1 is undefined`; "the run exits non-zero on a FAIL and on an UNAVAILABLE" with `check_summary!/1 is undefined`; "the artifact scan finds the literal text of a secret" with `key_shaped_files/2 is undefined`.
- `test/switchback/live_harness_test.exs`: "a case's budget is refused on its own" with `LiveGate.start!/2` and `begin_case/0` undefined; "a request the cap refused is UNAVAILABLE with reason call_cap" with `LiveGate.refused?/0` undefined (the call_cap reason is new).
- `test/live/*` files: exempt, the owner's live run is the evidence. `test/support/live_case.ex` and `live_gate.ex` are harness code, not tests.
- Tightened tests (docs/agent-decisions.md, TASK-078 entry): only the two live files.
