---
status: DONE
---
# TASK-037: Coach.Loop and Switchback.Coach: the tool loop and its stop rules

## Metadata
- **ID**: TASK-037
- **Group**: 7
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-036
- **Delegates to**: none
- **Files modified**: ["lib/switchback/coach/loop.ex", "lib/switchback/coach.ex", "lib/switchback/coach/prompt.ex", "test/switchback/coach/loop_test.exs", "test/support/fixtures/anthropic.ex"]
- **Wave**: 24
- **Traces to**: R5, AC2; design 5.6, 5.7 rows 7, 8, 10, 12, 6.2, 6.3
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 2/3
- **Base SHA**: 632c47f79455562a4a1ae0fe50a10141412c1636
- **UI task**: no

## Commits
380b2315b54a18bf6ba9b9db318a4460cea1b838
3c40b1bb5833c49c5c39983918fb0085add5ad1b
25833c5c4a4e02053d241c92f75eacb6576692a8
a599433d281b3268f99d117ab3b16dec979fd777
4c3c344e42d31a3cc329b651f83dd8568c0539bf

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/loop_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 632c47f79455562a4a1ae0fe50a10141412c1636
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/loop_test.exs` in a detached worktree at `632c47f79455562a4a1ae0fe50a10141412c1636`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 43s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:45:12Z
- red-run: test/switchback_web/live/coach_history_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 632c47f79455562a4a1ae0fe50a10141412c1636
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coach_history_test.exs` in a detached worktree at `632c47f79455562a4a1ae0fe50a10141412c1636`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 31s
  - captured-by: scripts/red-run.sh at 2026-12-06T00:03:21Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
`Loop.run(scope, history, message, opts)`: append the assistant `content` exactly as received (thinking blocks included); run tools only on a `tool_use` turn; return all `tool_result` blocks of a turn in one user message; never run a tool from a `refusal` or `max_tokens` turn; stop at a loop cap and an overall deadline; send progress messages (tool line with tick, retrying) to the caller tagged with the run reference. New messages join the history only when the run completes, so a cut-off run leaves no call without its result (design 6.3).
`Switchback.Coach`: `status/0` (off when no key, derived from config), the run entry used by CoachLive, and the system prompt in `Coach.Prompt` (interview and arguing guidance grow in TASK-046 and TASK-049).
Tests named `"failure row N: ..."` for: 7 (malformed reply runs no tool), 8 (refusal and truncated run no tool, plain notice), 10 (loop cap and deadline stop and report), 12 (a run cut off after a tool call keeps no half history).

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Failure-row tests 7, 8, 10 and 12 pass with Req.Test stubs
- [ ] A two-turn tool exchange sends all tool results in one user message and appends content unchanged (test inspects the stubbed request body)
- [ ] No `Process.sleep` in tests; injected sleep and clock

## Pattern Reference
- lib/switchback/coach/anthropic.ex (TASK-035)
- lib/switchback/coach/tools.ex (TASK-036)
- design 6.2 process bullets

## File Scope

**Creates**:
- lib/switchback/coach/loop.ex
- lib/switchback/coach.ex
- lib/switchback/coach/prompt.ex
- test/switchback/coach/loop_test.exs

**Modifies**:
- none

## Traceability
- **PRD Acceptance Criteria**: R5, AC2; design 5.6, 5.7 rows 7, 8, 10, 12, 6.2, 6.3
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1

## Review round 2 (GROUP-7)
Fix: loop_test.exs row-12 test cannot fail (Loop.run is pure in history). Test the seam: tool_use turn, 529 cut-off, follow-up request via Coach.run or CoachLive; assert request messages hold only the completed prior history. See reviews/GROUP-7/consolidated-feedback-round2.md.
