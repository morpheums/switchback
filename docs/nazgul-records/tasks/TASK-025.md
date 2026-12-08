---
status: DONE
---
# TASK-025: Planning.Diff: kept, added, removed, moved, and why

## Metadata
- **ID**: TASK-025
- **Group**: 5
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-021
- **Delegates to**: none
- **Files modified**: ["lib/switchback/planning/diff.ex", "test/switchback/planning/diff_test.exs"]
- **Wave**: 12
- **Traces to**: R4; design 5.5 (path changes), 5.8 #7
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 1cb568243479e16b2f42e2b2056a7a68412a012f
- **UI task**: no

## Commits
3698b7fac9fdc158e0ed3ca4cdae1c49766465f9
9dab8b04cd871e661e55697d44eac07ed6677fe1

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/diff_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 1cb568243479e16b2f42e2b2056a7a68412a012f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/diff_test.exs` in a detached worktree at `1cb568243479e16b2f42e2b2056a7a68412a012f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:25:57Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Pure. `Diff.between(old_plan, new_plan)` returns kept, added, removed and moved steps (with from and to positions), the finish-date shift in days, and a short why per entry when it can be derived (prerequisite added, skill completed, order preference). Empty diff when the plans are equal. Doctests.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Doctests for added, removed, moved and an unchanged plan
- [ ] Finish-date shift is reported in days, signed
- [ ] Pure and async

## Pattern Reference
- lib/switchback/planning/plan.ex (TASK-021)

## File Scope

**Creates**:
- lib/switchback/planning/diff.ex
- test/switchback/planning/diff_test.exs

**Modifies**:
- none

## Traceability
- **PRD Acceptance Criteria**: R4; design 5.5 (path changes), 5.8 #7
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
