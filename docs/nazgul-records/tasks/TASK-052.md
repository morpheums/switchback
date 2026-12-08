---
status: DONE
---
# TASK-052: Extension 1: stack distance badge and its effect

## Metadata
- **ID**: TASK-052
- **Group**: 9
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-051
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/components/distance_badge.ex", "test/switchback_web/components/distance_badge_test.exs", "lib/switchback_web/live/goal_live.ex", "lib/switchback_web/components/layouts.ex"]
- **Wave**: 38
- **Traces to**: design 10 ext 1, 5.1 step 3
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 5d0e72860cdcca466b2e1324e03b73e5bc77a2c2
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
03257aacd27364c27a77098dc2093fbe00728c84
2bdebb9c86d35bd48170f1b7f8f0a6bf0bba9980
ae56013dc544f061c065318fa904c46f38628f02

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/distance_badge_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 5d0e72860cdcca466b2e1324e03b73e5bc77a2c2
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/distance_badge_test.exs` in a detached worktree at `5d0e72860cdcca466b2e1324e03b73e5bc77a2c2`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 25s
  - captured-by: scripts/red-run.sh at 2026-12-06T01:37:32Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Badge (close, medium, far) from `Switchback.Tiers` on the Goal page and the goal band, with its effect on hours stated ("far: x1.4 hours"). Labelled as an extension where the video needs it.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Badge follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006)
- [ ] Component test for each distance
- [ ] Goal page shows the badge for the demo persona (TypeScript to Elixir: far)

## Pattern Reference
- lib/switchback/tiers.ex (TASK-016)

## File Scope

**Creates**:
- lib/switchback_web/components/distance_badge.ex
- test/switchback_web/components/distance_badge_test.exs

**Modifies**:
- lib/switchback_web/live/goal_live.ex
- lib/switchback_web/components/layouts.ex

## Traceability
- **PRD Acceptance Criteria**: design 10 ext 1, 5.1 step 3
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
New `SwitchbackWeb.DistanceBadge.badge/1` (data-distance, data-effect "x<Tiers.factor> hours"); goal_live and layouts use it. Outside list: docs/design/improvements.md, docs/agent-decisions.md, docs/owner-todo.md. The old `distance_meter` in core_components.ex is now dead code (out of scope, guard blocked related files). A goal_live_test assertion of the effect was blocked by the scope guard; the existing test already covers the far badge on the Goal page. Full suite: 668 passed.

### Attempt 2 (round-1 fixes)
Merged the feature branch (9e57f6b); no `distance_meter` remains (deleted by TASK-057, 8c726ca). Deleted both padded tests (the `Tiers.factor/1` comparison, already covered by the per-distance literal strings, and the `effect` test) and removed the caller-less `effect` attribute. Updated the decisions entry, added owner-todo "Distance badge decisions (TASK-052)". precommit: 715 passed. Patch: nazgul/reviews/TASK-052/diff-round2.patch.

## Review Results

### Attempt 1
