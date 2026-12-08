---
status: DONE
---
# TASK-020: Planning.Schedule: 20-minute sessions, forward-only dates (D7)

## Metadata
- **ID**: TASK-020
- **Group**: 4
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-019
- **Delegates to**: none
- **Files modified**: ["lib/switchback/planning/schedule.ex", "test/switchback/planning/schedule_test.exs", ".worklog/README.md"]
- **Wave**: 10
- **Traces to**: R3, R4; design 5.4, 5.5, 13
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T14:15:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: b3da3a9e47731c26793cc22293d6a375220a7a99
- **Decision**: D7 (work-log entry and `Decision: D7` trailer in this task's commit)
- **UI task**: no

## Commits
04ebdba977a0ea6f674b8fbce0fc7614372ff3ae
c0cc107d8c4eccdcbe75b3cda4bd4a880bbdfe35

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/schedule_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b3da3a9e47731c26793cc22293d6a375220a7a99
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/schedule_test.exs` in a detached worktree at `b3da3a9e47731c26793cc22293d6a375220a7a99`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 18s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:18:59Z
- red-run: test/switchback/planning/schedule_property_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b3da3a9e47731c26793cc22293d6a375220a7a99
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/schedule_property_test.exs` in a detached worktree at `b3da3a9e47731c26793cc22293d6a375220a7a99`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:19:02Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Pure. Given steps with remaining hours, minutes per day (default 20), weekdays (default Mon to Fri) and today, assign each step its session count, start and end dates, and the finish date. The schedule only looks forward from today (design 5.5): missed days never pile up, they shift dates. Dates are `Date` in UTC; today is passed in (the clock comes in TASK-021). Doctests.
Log D7 (20-minute sessions on chosen weekdays, forward-only schedule) in the work log; end the commit with `Decision: D7`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Doctests: 60 minutes of work at 20 min/day Mon-Fri starting on a Friday ends on the next Tuesday
- [ ] Changing minutes per day rescales sessions and the finish date; non-chosen weekdays are skipped
- [ ] D7 is in the work log and the commit ends with `Decision: D7`

## Pattern Reference
- lib/switchback/planning/planner.ex (TASK-019)
- docs/design/learning-path.html:589-601 (reference schedule arithmetic)

## File Scope

**Creates**:
- lib/switchback/planning/schedule.ex
- test/switchback/planning/schedule_test.exs

**Modifies**:
- .worklog/README.md

## Traceability
- **PRD Acceptance Criteria**: R3, R4; design 5.4, 5.5, 13
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design); work-log D7

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
