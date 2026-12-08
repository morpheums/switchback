---
status: DONE
---
# TASK-015: Goal page: template, stack or manual goal with target levels

## Metadata
- **ID**: TASK-015
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-012, TASK-014
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/live/goal_live.ex", "test/switchback_web/live/goal_live_test.exs", "lib/switchback_web/router.ex"]
- **Wave**: 8
- **Traces to**: R1, R2, AC1; design 5.1 step 3, 5.8 #3
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 79b5be01384d8a8ff7bb79b4fd99290775ec9618
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
8380cbe545535950f41de24f6b4613a95735b887
6b61331871db2eca89a8104f77ca62fc325351b4
2c5435b93c8bb0f5c3361a1f59ea604e1fcba5ac
52cfb1317866b14186d580229229c2e7de88b80e

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/goal_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 79b5be01384d8a8ff7bb79b4fd99290775ec9618
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/goal_live_test.exs` in a detached worktree at `79b5be01384d8a8ff7bb79b4fd99290775ec9618`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 2s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:28:07Z
<!-- red-run.sh:end -->

## Merge Evidence
- merge TASK-015: 51bab62; GROUP-3 review fixes merge: da42938 (round 2 approved)

## Description
`GoalLive` at `/goal`: choose a role template, a stack template or manual skills; adjust target levels; shows the goal skills and whether each is in the graph or a custom skill. Pasting a job ad goes to the coach (TASK-046 wires it). The distance badge is extension 1 (TASK-052), so leave a slot for it.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Page follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) and the accepted UX-n items for Goal
- [ ] LiveView test (no AI): picking a template sets the goal skills; changing a target level persists
- [ ] Navigation Profile -> Goal -> Gap keeps the sticky coach mounted (`find_live_child/2`)

## Pattern Reference
- lib/switchback_web/live/profile_live.ex (TASK-014)
- design 12 sticky LiveView bullet

## File Scope

**Creates**:
- lib/switchback_web/live/goal_live.ex
- test/switchback_web/live/goal_live_test.exs

**Modifies**:
- lib/switchback_web/router.ex

## Traceability
- **PRD Acceptance Criteria**: R1, R2, AC1; design 5.1 step 3, 5.8 #3
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
