---
status: DONE
---
# TASK-033: Connected views: one shared active step across card, bar and node

## Metadata
- **ID**: TASK-033
- **Group**: 6
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-032
- **Delegates to**: none
- **Files modified**: ["test/switchback_web/live/connected_views_test.exs", "lib/switchback_web/live/path_live.ex", "assets/css/app.css", "docs/owner-todo.md"]
- **Wave**: 21
- **Traces to**: R7, AC4; design 5.10 ('Connected views')
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: ce0bbfee7e322b1ae3250b87c3a0afcadca7c399
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
52ae334a33649d17df7fffd866a5d5ba897d4edd

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/connected_views_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: ce0bbfee7e322b1ae3250b87c3a0afcadca7c399
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/connected_views_test.exs` in a detached worktree at `ce0bbfee7e322b1ae3250b87c3a0afcadca7c399`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 25s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:42:51Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Pointing at or focusing a step lights up every view of it: the step card, the schedule bar and, on Gap analysis, the route row. The rest dims, and the known skill that shortens the step lights with it (design 5.10, with route rows replacing the graph node per UX-55 and DESIGN.md 3.13). Use shared `data-step` attributes and a colocated hook (name starting with a dot) or `Phoenix.LiveView.JS`; respect reduced motion. Then compare the Learning path page against the revised reference and add a line to docs/owner-todo.md asking the owner to look at the built page.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Behaviour matches the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006), keyboard focus included
- [ ] Test: each step's card and bar (Path) and route row (Gap) share the same data-step value (LiveView test by ids)
- [ ] owner-todo has the look-check line for Learning path

## Pattern Reference
- docs/design/learning-path.html:852-870 (activate/clear)
- AGENTS.md 'Inline colocated js hooks'

## File Scope

**Creates**:
- test/switchback_web/live/connected_views_test.exs

**Modifies**:
- lib/switchback_web/live/path_live.ex
- assets/css/app.css
- docs/owner-todo.md

## Traceability
- **PRD Acceptance Criteria**: R7, AC4; design 5.10 ('Connected views')
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- Built: `data-step` on step card, bar, schedule label and Gap row; a `.ConnectedViews` colocated hook on `#path-views` (hover and focus paint `data-lit` on/need/off; Esc clears the pin; arrows, Home and End rove the bars); the pin is the server's `pinned` assign, read from `?step=` and opening its card; "Pinned: X, Clear" line; dimming by colour and the 620 ms / 110 ms draw-in in `assets/css/app.css`, with reduced motion handled by the existing global rule. On Gap the server renders `data-lit` for the pin, and hover without a pin dims by CSS `:has()`.
- UX items: UX-9 (as changed by UX-56), UX-26, UX-56.
- Outside the file list (smallest changes, needed for the shared attributes): `lib/switchback_web/components/schedule_chart.ex` (`data-step`, `data-status`, `data-part`, `phx-click="pin"`, `aria-pressed`, server-rendered single tab stop, `--i` stagger index, `pinned` attr) and `lib/switchback_web/components/route_rows.ex` (`data-step`, `data-lit`, `data-part` markers). Also `docs/agent-decisions.md`.
- Not done: no browser was available, so nothing was checked by eye (owner-todo line added). The step list keeps its per-row chevron tab stops; its roving Up/Down keys were not built. Charts on Progress (`planned-bar-`, `done-bar-`) are not connected: the manifest names only card, bar and route row.
- A first commit wrongly included a 79 MB tailwind binary downloaded by a local CSS check. It was unpushed, so it was reset and recommitted without it (52ae334).

## Review Results

### Attempt 1
