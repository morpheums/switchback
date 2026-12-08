---
status: DONE
---
# TASK-029: Planning.Layout: deterministic positions for the graph map

## Metadata
- **ID**: TASK-029
- **Group**: 6
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-021
- **Delegates to**: none
- **Files modified**: ["lib/switchback/planning/layout.ex", "lib/switchback/planning/layout/node.ex", "lib/switchback/planning/layout/box.ex", "lib/switchback/planning/layout/edge.ex", "test/switchback/planning/layout_test.exs"]
- **Wave**: 12
- **Traces to**: R7; design 5.1 (graphics), 5.10 (graph grammar), 6.1
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 1cb568243479e16b2f42e2b2056a7a68412a012f
- **UI task**: no

## Commits
00938a787816d1c337bb353f9c34cba7bd8847f9
94d56a17a98ea5149f4667923cffc394b437fb46

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/layout_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 1cb568243479e16b2f42e2b2056a7a68412a012f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/layout_test.exs` in a detached worktree at `1cb568243479e16b2f42e2b2056a7a68412a012f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:26:40Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Pure. From the plan and graph, compute positions for an SVG map per the graph grammar (design 5.10, as revised in DESIGN.md): known skills in family boxes on the left (grouped by taxonomy parent), the goal's stops in one straight column in route order on the right, the route line through them, straight transfer links carrying their percentage, hard prerequisites as arrows with tight curves (the Elixir to OTP arrow must not bow out, design 5.10). Output structs with nodes, boxes, edges and a viewBox. Deterministic.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Same input gives the same layout (test); no overlapping node rectangles for a 12-skill fixture
- [ ] Goal stops share one x and are ordered by route position
- [ ] Pure, doctested, @enforce_keys on output structs

## Pattern Reference
- docs/design/learning-path.html:733-870 (reference graph drawing)
- lib/switchback/planning/plan.ex (TASK-021)

## File Scope

**Creates**:
- lib/switchback/planning/layout.ex
- test/switchback/planning/layout_test.exs

**Modifies**:
- none

## Traceability
- **PRD Acceptance Criteria**: R7; design 5.1 (graphics), 5.10 (graph grammar), 6.1
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
