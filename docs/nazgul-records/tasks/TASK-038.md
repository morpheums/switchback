---
status: DONE
---
# TASK-038: CoachLive panel: runs, Stop, retries, every failure state

## Metadata
- **ID**: TASK-038
- **Group**: 7
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-037
- **Delegates to**: none
- **Files modified**: ["test/switchback_web/live/coach_live_test.exs", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/layouts.ex", "docs/agent-decisions.md"]
- **Wave**: 25
- **Traces to**: R5, AC2, AC3; design 5.6, 5.7 rows 1, 2, 11, 12, 5.8 #8, 6.2, 6.4
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 89403f20a517e9dbcd5f9a6ad5b76a644a1c7568
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
- 4a54a4133f925bf5e61ac1e10f5c7b320de8e151 Add failing tests for the coach panel runs, Stop, retries and failure rows
- 8f318dcb1dddcb0e0375dfa1a6b134f0cf94381d Fix the stub owner and format the coach panel tests
- 706a63e3fa2886e3d05520fa21155bc0dde7d224 Build the coach panel: runs under start_async, Stop, stale-ref guard and every failure row
- 00531db42b62cbde43f599385bcc25094a1d38aa Fix the coach panel after the Group 7 review (spend limit row, current-turn replies, test hygiene)

(The merge of the feature branch, 526eec105add8d31aac55bf197fc67909416b1c2, is not a task commit.)

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 89403f20a517e9dbcd5f9a6ad5b76a644a1c7568
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coach_live_test.exs` in a detached worktree at `89403f20a517e9dbcd5f9a6ad5b76a644a1c7568`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 17s
  - captured-by: scripts/red-run.sh at 2026-12-05T20:57:04Z
<!-- red-run.sh:end -->

## Merge Evidence

## Implementation Notes
- New `SwitchbackWeb.CoachComponents` (notice for all 13 rows, action list, turns, compose, status, rail); `CoachLive` rewritten around `start_async(:run, ..., supervisor: Switchback.TaskSupervisor)` with a run ref guarding `{:coach_progress, ref, _}`; Stop sets the stopped state at once and calls `cancel_async`; a stopped or failed turn never enters the history.
- `Layouts.app` (outside the manifest's file scope, a 10-line change) passes `session: %{"learner_id" => id}` to the sticky coach; the child reads it with `LearnerAuth.on_mount(:mount_scope, ...)`. The session does not reach it otherwise.
- Tests: tests for rows 1, 2, 11 and 12 as the manifest names them (11 = crash, 12 = Stop), plus rows 3, 4, 5, 7, 8, 9, replies, tool lines, stale ref, and component-only rendering of all 13 rows (rows GitHub and CV).
- Tests set `:coach_run_opts` (no-op sleep) and a fake key in app env, restored on exit; `Req.Test.allow` gives the coach pid the stub.
- Not built: the plum "something new" rail dot; rows GitHub and CV flows are other tasks. Judgment calls are in `docs/agent-decisions.md`.
- Red run: only `coach_live_test.exs` changed; it failed at the base (no `CoachComponents`, old panel). The test file was lightly edited after the red run (two selectors); no behaviour changed.
- diff.patch: `git diff 193e9ff HEAD` (193e9ff is the feature-branch tip merged in, so the merge is excluded).
- Gates: compile --warnings-as-errors, credo --strict, format --check-formatted, mix test (450 passed, 4 skipped) and mix precommit all pass.

## Description
Build the sticky coach panel: messages, tool actions as lines with a tick, reply buttons under a question, the message box disabled while a run is going, a Stop button (`cancel_async/3`), the retry notice "Retrying (2 of 3)", and every failure state of design 5.7 (no key: "AI coach is off: ANTHROPIC_API_KEY is not set. Everything else works."; key rejected with "Try again"; crash: "Coach stopped unexpectedly. Your data is safe."). Runs go through `start_async` under `Switchback.TaskSupervisor` (check the option name in current docs). Ignore progress and deadline messages whose run reference is stale; start a new run only after the previous one finished or was cancelled. Load the scope from the session (the sticky view mounts outside the page's on_mount). Every AI-assisted result is labelled with its source; after a failure the panel says what was done before it and what was not.
**Look (owner-approved 2026-12-05):** fill the coach column that TASK-062 built: the head, the fold-to-rail and the drawer under 1180 px are already there. Draw every panel and wording to DESIGN 3.23 and section 5 and the AI coach section of `docs/design/states.html`, including:
- all 13 failure rows, each with its icon, action, status word and compose state;
- the working state with tool lines;
- a question with reply buttons;
- the folded rail with a danger dot and a text label after a failure.

No coach on Start (`coach={false}`).
Tests via `find_live_child/2`: `failure row 1` panel message, `failure row 2` key rejected, `failure row 11` task crash, `failure row 12` Stop cancels and nothing half-finished is kept.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Panel follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) including the failure-state specs and accepted UX-n items for the coach
- [ ] Failure-row tests 1, 2, 11 and 12 pass at the LiveView level
- [ ] Stale-reference messages are ignored (test sends one and asserts no change)

## Pattern Reference
- lib/switchback_web/live/coach_live.ex (current sticky shell)
- docs/design/learning-path.html:311-342, 530-560 (coach)
- work log D2 (spike result)

## File Scope

**Creates**:
- test/switchback_web/live/coach_live_test.exs
- lib/switchback_web/components/coach_components.ex

**Modifies**:
- lib/switchback_web/live/coach_live.ex

## Traceability
- **PRD Acceptance Criteria**: R5, AC2, AC3; design 5.6, 5.7 rows 1, 2, 11, 12, 5.8 #8, 6.2, 6.4
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1

## Coordinator follow-up for the Group 7 review
- Flaky test: `coach_live_test.exs` "failure row 9: the step cap lists what was done". It runs all 8 coach turns, which can outlast `render_async`'s 100 ms default when the machine is loaded. It failed twice on 2026-12-05 with parallel implementers running and passes when rerun. Fix: pass a timeout, e.g. `render_async(coach, 2_000)`, with a one-line comment saying why.
