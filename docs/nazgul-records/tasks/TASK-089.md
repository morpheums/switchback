---
status: DONE
---
# TASK-089: Split PathLive: markup to SwitchbackWeb.PathComponents, budget form to a helper; no behaviour change

## Metadata
- **ID**: TASK-089
- **Group**: 11
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-088
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/live/path_live.ex", "lib/switchback_web/components/path_components.ex", "lib/switchback_web/path_budget.ex", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 48
- **Traces to**: addition section 5, goal 4, verification item 6; first design section 7
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 51a31508ab28cb54ba266dff6f850c51993838fe
- **Decision**: none
- **UI task**: yes (markup moves only; the look must not change)

## Commits
23945bf3263eddf56885b01c98e84ac0a3614d33

## Red-Run Evidence
<!-- A pure refactor: this task changes no test file, so the per-file red-run check has nothing to check. The evidence is the unchanged suite passing at base and after: `mix test` and `mix test --only e2e`. Do not touch any file under test/. -->

## Merge Evidence
- Merged `--no-ff` into the feature branch at 58c06d0. `mix test`: 804 passed, 33 excluded. Every `handle_event` and `handle_info` clause from base is still in PathLive. The `:plan_changed` log line at e2e teardown is sandbox shutdown noise, not a lost handler.

## Description
Piece A of the addition (section 5), second of three. `lib/switchback_web/live/path_live.ex` is 1,144 lines. It must end under about 500.

1. Move the private function components (`budget_drawer`, `step_group`, `dates`, `detail`, `rule_check` and the large blocks inside `render/1`) into a new `SwitchbackWeb.PathComponents` (`lib/switchback_web/components/path_components.ex`), each with `attr` and `slot` declarations. The step detail's skip line ("% of the step skipped", path_live.ex ~1021) moves with it. TASK-095 adds the check label there, so keep that markup in one component.
2. The budget form is not about the page. Its parsing and preview (`toggle_budget`, `budget_change`, `toggle_day`) may move to a plain helper module, `SwitchbackWeb.PathBudget` in `lib/switchback_web/path_budget.ex`. The `handle_event` clauses stay in the LiveView and delegate. No LiveComponents.
3. Keep the `th` and `td` helpers separate unless two are byte-for-byte identical.
4. No behaviour change. Element ids, events, classes and copy stay the same. The existing LiveView tests (`path_live_test.exs`, `path_history_test.exs`, `connected_views_test.exs`, `missed_day_test.exs`) and the e2e suite pass without any edit to a test file.
5. Cut any multi-line comment block in an edited file down to one line. Log judgment calls in `docs/agent-decisions.md`.

Follow the Standing rules in nazgul/plan.md.

## Acceptance Criteria
- [ ] `wc -l lib/switchback_web/live/path_live.ex` is under about 500. `SwitchbackWeb.PathComponents` exists with attr and slot declarations. No LiveComponent is added.
- [ ] `git diff <base> -- test/` is empty. `mix test` and `mix test --only e2e` pass.
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored. Any HTTP in tests goes through `Req.Test` stubs (none is added here).

## Pattern Reference
- lib/switchback_web/components/profile_components.ex (written by TASK-088; follow its shape)
- lib/switchback_web/components/plan_components.ex:1-40 (an existing Learning path component module)
- lib/switchback_web/live/path_live.ex:183-230 (the budget events to delegate)

## File Scope

**Creates**:
- lib/switchback_web/components/path_components.ex
- lib/switchback_web/path_budget.ex (only if the budget handling moves)

**Modifies**:
- lib/switchback_web/live/path_live.ex
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition goal 4; addition section 11 item 6
- **TRD Component**: web layer (nazgul/docs/trd.md, Frontend)
- **ADR Reference**: ADR-001; AGENTS.md (no LiveComponents)

## Implementation Log

### Attempt 1
PathLive 1,144 to 435 lines. New: PathComponents (path_chapter, path_views with the ConnectedViews hook, schedule_card, steps_section, budget_drawer, step_group, dates, detail, rule_check) and PathBudget (change/1, toggle_day/2, seed_form/2). mix test 804 passed; e2e 25 passed; precommit clean; test/ diff empty.

## Review Results

### Attempt 1
