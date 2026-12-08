---
status: DONE
---
# TASK-088: Split ProfileLive: markup to SwitchbackWeb.ProfileComponents, GitHub import handling to a helper; no behaviour change

## Metadata
- **ID**: TASK-088
- **Group**: 11
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-087
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/live/profile_live.ex", "lib/switchback_web/components/profile_components.ex", "lib/switchback_web/profile_import.ex", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 47
- **Traces to**: addition (docs/superpowers/specs/2026-12-06-evidence-and-editor-design.md) section 5, goal 4, verification item 6; first design section 7 (idiomatic checklist)
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 25c674bfa055964be8efb2c810925bfa5a5686a0
- **Decision**: none
- **UI task**: yes (markup moves only; the look must not change)

## Commits
45b81f53ecf153ecfa2e65ccf8e4a383df27907d

## Red-Run Evidence
<!-- A pure refactor: this task changes no test file, so the per-file red-run check has nothing to check. The evidence is the unchanged suite passing at base and after: `mix test` and `mix test --only e2e`. Do not touch any file under test/. -->

## Merge Evidence
- Merged `--no-ff` into the feature branch at 51a3150. `mix test`: 804 passed, 33 excluded.
- E12 (test/e2e/coach_test.exs:47) is a pre-existing, order-dependent flake. At base the implementer saw 1 failure in 8 full e2e runs. On the merged tree the coordinator saw 1 failure in 18 runs of the coach e2e file, and 10 of 10 passes of E12 alone. It is not attributed to this refactor. TASK-105 is to look at it.

## Description
Piece A of the addition (section 5), first of three. `lib/switchback_web/live/profile_live.ex` is 1,243 lines. It must end under about 500.

1. Move the private function components and the large blocks inside `render/1` into a new `SwitchbackWeb.ProfileComponents` (`lib/switchback_web/components/profile_components.ex`). Every public component there declares its `attr` and `slot`s. Follow the existing split modules (`route_rows.ex`, `plan_components.ex`, `session_components.ex`).
2. Event handling that is not about the page may move to a plain helper module. The GitHub import (the `import_change` and `import_submit` events and the `{:import_repo, ...}` / `{:import_total, ...}` messages) is the named candidate: `SwitchbackWeb.ProfileImport` in `lib/switchback_web/profile_import.ex`. The `handle_event` and `handle_info` clauses stay in the LiveView and delegate to the helper. No LiveComponents (AGENTS.md).
3. The `th` and `td` helpers look alike across files but differ in row height and truncation. Keep them separate unless two are byte-for-byte identical. Merging them would change the look.
4. No behaviour change. Every element id, event name, `phx-*` attribute, class list and piece of copy stays the same. The existing LiveView tests and the e2e suite pass without any edit to a test file.
5. When you edit a file that holds a multi-line comment block, cut the block down to one line (CLAUDE.md). Log any judgment call in `docs/agent-decisions.md` (the call, why, how to reverse it).

Follow the Standing rules in nazgul/plan.md: Elixir only, library calls from current docs (Tidewave `get_docs` or hexdocs), one-line comments, owner-todo instead of waiting.

## Acceptance Criteria
- [ ] `wc -l lib/switchback_web/live/profile_live.ex` is under about 500. `SwitchbackWeb.ProfileComponents` exists, and each public component in it declares its attrs and slots. No LiveComponent is added.
- [ ] `git diff <base> -- test/` is empty. `mix test` and `mix test --only e2e` pass. Every element id the tests use is still rendered.
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored. Any HTTP in tests goes through `Req.Test` stubs (none is added here).

## Pattern Reference
- lib/switchback_web/components/route_rows.ex:1-30 (a component module with `attr` declarations and a moduledoc naming the events the host handles)
- lib/switchback_web/components/coach_components.ex:112-119 (attr declarations with `values:` and `doc:`)
- lib/switchback_web/undo.ex:1-30 (a plain helper module a LiveView delegates to)
- lib/switchback_web/live/profile_live.ex:83-100, 237-252 (the import events and messages to delegate)

## File Scope

**Creates**:
- lib/switchback_web/components/profile_components.ex
- lib/switchback_web/profile_import.ex (only if the import handling moves; skip it if it does not earn its keep)

**Modifies**:
- lib/switchback_web/live/profile_live.ex
- docs/agent-decisions.md (judgment calls)
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition goal 4 ("No LiveView over about 500 lines among the three largest"); addition section 11 item 6
- **TRD Component**: web layer (nazgul/docs/trd.md, Frontend)
- **ADR Reference**: ADR-001 (derive from the approved design); AGENTS.md (no LiveComponents)

## Implementation Log

### Attempt 1
ProfileLive 1,243 -> 484 lines. New ProfileComponents (markup, attrs declared) and ProfileImport (import socket updates). mix test 804 passed; precommit passes; e2e 25 passed on most runs, E12 (coach_test.exs:47) flakes about 1 in 8 at base and about 1 in 2 on this branch, passing alone. test/ untouched.

## Review Results

### Attempt 1
