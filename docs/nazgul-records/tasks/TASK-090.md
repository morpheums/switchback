---
status: DONE
---
# TASK-090: Split GoalLive: markup to SwitchbackWeb.GoalComponents; no behaviour change

## Metadata
- **ID**: TASK-090
- **Group**: 11
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-089
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/live/goal_live.ex", "lib/switchback_web/components/goal_components.ex", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 49
- **Traces to**: addition section 5, goal 4, verification item 6; first design section 7
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 58c06d0a688790e6d3fa00da654360dfa6149e28
- **Decision**: none
- **UI task**: yes (markup moves only; the look must not change)

## Commits
1c1b9f60f9a7e7bda25c790130ef0e635688334e

## Red-Run Evidence
<!-- A pure refactor: this task changes no test file, so the per-file red-run check has nothing to check. The evidence is the unchanged suite passing at base and after: `mix test` and `mix test --only e2e`. Do not touch any file under test/. -->

## Merge Evidence

## Description
Piece A of the addition (section 5), last of three. `lib/switchback_web/live/goal_live.ex` is 836 lines. It must end under about 500.

1. Move the private function components (`change_goal`, `template_group`, `template_list`, `goal_row` and the large blocks inside `render/1`) into a new `SwitchbackWeb.GoalComponents` (`lib/switchback_web/components/goal_components.ex`), each with `attr` and `slot` declarations. No LiveComponents.
2. Keep the `th` and `td` helpers separate unless two are byte-for-byte identical.
3. No behaviour change. Element ids, events, classes and copy stay the same. `goal_live_test.exs` and the e2e suite (`goal_picker_test.exs` among them) pass without any edit to a test file.
4. Cut any multi-line comment block in an edited file down to one line. Log judgment calls in `docs/agent-decisions.md`.

When this task merges, piece A is done. The group review (Group 11) covers TASK-088 to TASK-090 together.

Follow the Standing rules in nazgul/plan.md.

## Acceptance Criteria
- [ ] `wc -l lib/switchback_web/live/goal_live.ex` is under about 500, and so are profile_live.ex and path_live.ex. `SwitchbackWeb.GoalComponents` exists with attr and slot declarations. No LiveComponent is added.
- [ ] `git diff <base> -- test/` is empty. `mix test` and `mix test --only e2e` pass.
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored. Any HTTP in tests goes through `Req.Test` stubs (none is added here).

## Pattern Reference
- lib/switchback_web/components/profile_components.ex and path_components.ex (TASK-088, TASK-089)
- lib/switchback_web/live/goal_live.ex:503-760 (the private components to move)

## File Scope

**Creates**:
- lib/switchback_web/components/goal_components.ex

**Modifies**:
- lib/switchback_web/live/goal_live.ex
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition goal 4; addition section 11 item 6
- **TRD Component**: web layer (nazgul/docs/trd.md, Frontend)
- **ADR Reference**: ADR-001; AGENTS.md (no LiveComponents)

## Implementation Log

### Attempt 1
GoalLive 836 to 363 lines; new SwitchbackWeb.GoalComponents (536 lines): goal_chapter, change_goal, skills_card, private template_group/template_list/goal_row. mix test 804 passed; e2e 25 passed; mix precommit clean; test/ diff empty. Decision logged in docs/agent-decisions.md.

## Review Results

### Attempt 1
