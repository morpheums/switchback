---
status: DONE
---
# TASK-056: Extension 5: coach metrics in LiveDashboard

## Metadata
- **ID**: TASK-056
- **Group**: 9
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-055
- **Delegates to**: none
- **Files modified**: ["test/switchback_web/telemetry_test.exs", "lib/switchback_web/telemetry.ex", "lib/switchback/coach/anthropic.ex"]
- **Wave**: 42
- **Traces to**: design 10 ext 5, 7 ('Telemetry around external calls')
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 83241e92790a995a0c790b87c782d0ad243f2e9c
- **UI task**: no

## Commits
95f568a9ea5b455931dac0fa8ef90960c63788ca

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/telemetry_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 83241e92790a995a0c790b87c782d0ad243f2e9c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/telemetry_test.exs` in a detached worktree at `83241e92790a995a0c790b87c782d0ad243f2e9c`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T00:46:51Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Counters and summaries for coach calls, retries and failures (by error kind) fed by the telemetry events from `Coach.Anthropic` (emit a retry event if missing), shown on the dev LiveDashboard metrics page. Trim telemetry.ex comment blocks you touch.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Telemetry metrics list includes coach call, retry and failure metrics (test inspects `metrics/0`)
- [ ] A stubbed failing call emits the failure event with its kind (attach a handler in the test)
- [ ] No key or request data in event metadata

## Pattern Reference
- lib/switchback_web/telemetry.ex:1-93
- lib/switchback/coach/anthropic.ex telemetry span (TASK-035)

## File Scope

**Creates**:
- test/switchback_web/telemetry_test.exs

**Modifies**:
- lib/switchback_web/telemetry.ex
- lib/switchback/coach/anthropic.ex

## Traceability
- **PRD Acceptance Criteria**: design 10 ext 5, 7 ('Telemetry around external calls')
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- Added `[:switchback,:coach,:retry]` and `[:switchback,:coach,:failure]` events in anthropic.ex; metrics in telemetry.ex (comments trimmed); 4 tests in telemetry_test.exs.
- Files outside the list: docs/agent-decisions.md, docs/owner-todo.md (log entries). retry.ex and loop.ex untouched.
- mix precommit: 707 tests pass.

## Review Results

### Attempt 1
