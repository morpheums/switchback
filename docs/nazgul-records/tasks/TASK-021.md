---
status: DONE
---
# TASK-021: Planning.plan/5 facade, Plan struct, Clock and Paths.current (D8)

## Metadata
- **ID**: TASK-021
- **Group**: 4
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-020
- **Delegates to**: none
- **Files modified**: ["lib/switchback/planning.ex", "lib/switchback/planning/plan.ex", "lib/switchback/clock.ex", "lib/switchback/paths.ex", "test/switchback/planning/planning_property_test.exs", ".worklog/README.md"]
- **Wave**: 11
- **Traces to**: R3, AC1; design 6.1 ('plan is derived data'), 7 Tests, 13
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 2a35c2cde88ad5d9aae11dedb5c2b04ae6973306
- **Decision**: D8 (work-log entry and `Decision: D8` trailer in this task's commit)
- **UI task**: no

## Commits
daae96963d083b3cc51cdf051c193d63ab68d969

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/planning_property_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2a35c2cde88ad5d9aae11dedb5c2b04ae6973306
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/planning_property_test.exs` in a detached worktree at `2a35c2cde88ad5d9aae11dedb5c2b04ae6973306`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 17s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:21:45Z
- red-run: test/switchback/clock_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2a35c2cde88ad5d9aae11dedb5c2b04ae6973306
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/clock_test.exs` in a detached worktree at `2a35c2cde88ad5d9aae11dedb5c2b04ae6973306`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 2s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:21:47Z
- red-run: test/switchback/paths_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2a35c2cde88ad5d9aae11dedb5c2b04ae6973306
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/paths_test.exs` in a detached worktree at `2a35c2cde88ad5d9aae11dedb5c2b04ae6973306`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 4s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:28:21Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
`Switchback.Planning.plan(profile, goal, graph, prefs, today)` composes Gap -> Estimate -> Planner -> Schedule into a `%Plan{}` embedded schema (gap items, steps, finish date, totals), the same struct later stored as a snapshot (design 6.1). `prefs` includes minutes per day, weekdays, order preferences, home stack and minutes logged per skill (empty for now).
`Switchback.Clock.today/0`: UTC date plus a dev-only offset in days read from application env (default 0; TASK-048 adds the control).
`Switchback.Paths.current(scope)`: loads the learner's data through the contexts and returns the plan (versions come in TASK-026). Add a test for it in the property test file or a small DataCase test.
StreamData property: planning twice gives the same plan (design 7). Log D8 (the path as a pure function of the profile) and end the commit with `Decision: D8`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Property test: `plan/5` called twice on the same input gives equal plans
- [ ] `Paths.current/1` returns a plan for a learner with a goal and `{:error, :no_goal}` without one
- [ ] D8 is in the work log and the commit ends with `Decision: D8`

## Pattern Reference
- lib/switchback/planning/schedule.ex (TASK-020)
- lib/switchback/learners.ex (TASK-012)
- design 6.1 bullets under the module table

## File Scope

**Creates**:
- lib/switchback/planning.ex
- lib/switchback/planning/plan.ex
- lib/switchback/clock.ex
- lib/switchback/paths.ex
- test/switchback/planning/planning_property_test.exs

**Modifies**:
- .worklog/README.md

## Traceability
- **PRD Acceptance Criteria**: R3, AC1; design 6.1 ('plan is derived data'), 7 Tests, 13
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design); work-log D8

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
