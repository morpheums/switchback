---
status: DONE
---
# TASK-019: Planning.Planner: order, reasons, move classification, prerequisite property

## Metadata
- **ID**: TASK-019
- **Group**: 4
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-018
- **Delegates to**: none
- **Files modified**: ["lib/switchback/planning/planner.ex", "lib/switchback/planning/step.ex", "test/switchback/planning/planner_test.exs", "test/switchback/planning/planner_property_test.exs"]
- **Wave**: 9
- **Traces to**: R3, R5; design 5.4, 5.6 (arguing), 7 Tests
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: ddfa1d7aa9b22a60bf39f16a2c3944e8cc272694
- **UI task**: no

## Commits
ef3a7fe47d12c78b7b8e6fd2b0ec4d652eeca4a4
8c22017eb97f93be8273a5e4fc300ebe13cc5d58
2d76163229c130d08888f371be95a09ff99c60e2

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/planner_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: ddfa1d7aa9b22a60bf39f16a2c3944e8cc272694
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/planner_test.exs` in a detached worktree at `ddfa1d7aa9b22a60bf39f16a2c3944e8cc272694`; 2 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:15:02Z
- red-run: test/switchback/planning/planner_property_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: ddfa1d7aa9b22a60bf39f16a2c3944e8cc272694
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/planner_property_test.exs` in a detached worktree at `ddfa1d7aa9b22a60bf39f16a2c3944e8cc272694`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 16s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:16:15Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Pure. Order is topological over hard prerequisites, then recommended order, then the learner's order preferences, with a deterministic tie-break (design 5.4). Each `%Step{}` (embedded schema) carries the reason for its position. `classify_move(steps, skill_id, new_position, graph)` returns `:ok`, `{:hard, chain}` (against a hard prerequisite, with the chain) or `{:recommended, reason}` (design 5.6), used by manual reorder and the coach alike.
StreamData property: for random acyclic graphs and preferences, the order always respects hard prerequisites (design 7).

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Property test: order respects hard prerequisites for generated graphs and preferences
- [ ] classify_move returns the hard chain or the recommended reason (unit tests)
- [ ] Every step has a non-empty reason; ties break the same way every time

## Pattern Reference
- lib/switchback/planning/estimate.ex (TASK-018)
- StreamData docs via hexdocs (ExUnitProperties.check all)

## File Scope

**Creates**:
- lib/switchback/planning/planner.ex
- lib/switchback/planning/step.ex
- test/switchback/planning/planner_test.exs
- test/switchback/planning/planner_property_test.exs

**Modifies**:
- none

## Traceability
- **PRD Acceptance Criteria**: R3, R5; design 5.4, 5.6 (arguing), 7 Tests
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Planner.plan/3, classify_move/5 (:allowed, {:refused, chain, routes}, {:pushback, reason, alternative}, {:error, :not_in_path}), move/3, Step schema. Three properties. Gates green.

## Review Results

### Attempt 1
