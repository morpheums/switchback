---
status: DONE
---
# TASK-018: Planning.Estimate: hours from base hours, level curve and distance

## Metadata
- **ID**: TASK-018
- **Group**: 4
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-016, TASK-017
- **Delegates to**: none
- **Files modified**: ["lib/switchback/planning/estimate.ex", "test/switchback/planning/estimate_test.exs"]
- **Wave**: 8
- **Traces to**: R3; design 5.4, 13
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 22841cf9ba22996d38ece7c10a8e8b0328b2bcec
- **UI task**: no

## Commits
439abdc84a32116a5dd690e6daad0afac1d6f353
f5ac072bb7866c44ee6264fb752d387d7f31e76b

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/estimate_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 22841cf9ba22996d38ece7c10a8e8b0328b2bcec
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/estimate_test.exs` in a detached worktree at `22841cf9ba22996d38ece7c10a8e8b0328b2bcec`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 16s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:10:55Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Pure. Hours for a gap item = base hours x level curve (from held level to target level; choose a simple curve, design 13) x distance factor (`Tiers.factor/1`), minus minutes already logged for that skill (progress is keyed by skill, design 6.1). Return a breakdown so the UI can show why ("28 h: base 20, far stack x1.4"). Skip credit is added in TASK-047 as one extra step: structure the function for that.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Doctests show the curve and the distance factor; held at target gives 0 hours
- [ ] Logged minutes reduce the remaining hours and never go below 0
- [ ] Each estimate carries a human-readable reason

## Pattern Reference
- lib/switchback/planning/gap.ex (TASK-017)

## File Scope

**Creates**:
- lib/switchback/planning/estimate.ex
- test/switchback/planning/estimate_test.exs

**Modifies**:
- none

## Traceability
- **PRD Acceptance Criteria**: R3; design 5.4, 13
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
