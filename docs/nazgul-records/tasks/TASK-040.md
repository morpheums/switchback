---
status: DONE
---
# TASK-040: Owner smoke command for the first live API call

## Metadata
- **ID**: TASK-040
- **Group**: 7
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-037
- **Delegates to**: none
- **Files modified**: ["lib/mix/tasks/switchback.smoke.ex", "test/mix/tasks/switchback_smoke_test.exs", "docs/owner-todo.md"]
- **Wave**: 27
- **Traces to**: R5, AC7; design 6.3 'First live call', 15
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 0288b3511edf593e341098de2e5d7cabdb2524e8
- **UI task**: no

## Commits
65679b408bc466d686bdebfad19f0cf77a9b84a4
ebdb0f59483e63ed87b8bbd881fb982a0d590bca

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/mix/tasks/switchback_smoke_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 0288b3511edf593e341098de2e5d7cabdb2524e8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/mix/tasks/switchback_smoke_test.exs` in a detached worktree at `0288b3511edf593e341098de2e5d7cabdb2524e8`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:50:00Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
`mix switchback.smoke`: one tool round trip against the real API using the key from the environment of the owner's own terminal. It writes key-free request and response bodies (success, tool use, and a 401 made with a deliberately invalid key; a 429 only if one occurs) to `test/support/fixtures/anthropic/live/` and prints the latency. It never prints, logs or writes the key. The agent never runs it with a key: test it with Req.Test stubs only.
Add to docs/owner-todo.md: run `mix switchback.smoke` on the keyed server, check the fixtures for anything private before committing, and choose the coach model and effort for the recording from the latency (design 16.3).

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Stubbed test: the task writes fixture files that do not contain the key value
- [ ] The task refuses to run with no key and says how to set one, without echoing any value
- [ ] owner-todo has the smoke-run and model-choice lines

## Pattern Reference
- lib/switchback/coach/anthropic.ex (TASK-035)
- Mix.Task docs via hexdocs

## File Scope

**Creates**:
- lib/mix/tasks/switchback.smoke.ex
- test/mix/tasks/switchback_smoke_test.exs

**Modifies**:
- docs/owner-todo.md

## Traceability
- **PRD Acceptance Criteria**: R5, AC7; design 6.3 'First live call', 15
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
