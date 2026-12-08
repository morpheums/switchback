---
status: DONE
---
# TASK-030: Graph map component on Gap analysis (hero) and Learning path (compact)

## Metadata
- **ID**: TASK-030
- **Group**: 6
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-028, TASK-029
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/components/route_rows.ex", "test/switchback_web/components/route_rows_test.exs", "lib/switchback_web/live/gap_live.ex", "lib/switchback_web/live/path_live.ex", "lib/switchback/planning/layout.ex", "test/switchback/planning/layout_test.exs"]
- **Wave**: 18
- **Traces to**: R7, AC4; design 5.1, 5.8, 5.10
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T23:03:07Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: a504437e4b5c57fbe358b448996f2dddcba9fbfe
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
fc691516f91c8c5ca7128fe496297235f73f9f5a

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/layout_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: a504437e4b5c57fbe358b448996f2dddcba9fbfe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/layout_test.exs` in a detached worktree at `a504437e4b5c57fbe358b448996f2dddcba9fbfe`; 4 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 4s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:03:26Z
- red-run: test/switchback_web/components/route_rows_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: a504437e4b5c57fbe358b448996f2dddcba9fbfe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/route_rows_test.exs` in a detached worktree at `a504437e4b5c57fbe358b448996f2dddcba9fbfe`; 4 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:03:30Z
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: a504437e4b5c57fbe358b448996f2dddcba9fbfe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/gap_live_test.exs` in a detached worktree at `a504437e4b5c57fbe358b448996f2dddcba9fbfe`; 4 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:03:34Z
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: a504437e4b5c57fbe358b448996f2dddcba9fbfe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/path_live_test.exs` in a detached worktree at `a504437e4b5c57fbe358b448996f2dddcba9fbfe`; 4 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:03:41Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
**Superseded by the owner's choice on 2026-12-05 (UX-55, DESIGN.md 3.13): route rows, not a node map.** A function component `<.route_rows>` renders the Gap analysis hero as a real `<table>`: one row per step in route order, with these columns:
- Step (badge and level change);
- Needs first (step badges, no arrows);
- Helped by what you know (known skill, level, family label, transfer bar and %);
- Saves;
- Time.

Below the steps come a footer for skills already at target (skipped), an "In all" total that agrees with the plan's totals, and a count of the known skills that shorten no step, with a "Show them" toggle. No lines are drawn. States differ by shape and fill as well as colour.

Interaction, following DESIGN.md 3.13: point, focus or click to pin, Esc to clear; one tab stop with a roving tabindex and arrow keys; each row header is a button with `aria-pressed`.

`Planning.Layout` stays pure. It returns the rows (needs-first ids, best transfer per step, saves, time) instead of node positions. Remove the unused position code.

Learning path has no graph tab. Each open step instead shows "Needs first" and "Helped by" lines, from the same rows data.

Attacker-influenced strings (skill names, custom skills) go through HEEx interpolation only, never `raw/1`.

Name the files `route_rows.ex` and `route_rows_test.exs` rather than graph_map.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Map follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) and its accepted UX-n items
- [ ] Component test: rows for missing and partial steps, the needs-first badges, a transfer helper with its %, and the at-target footer render with ids; Saves and Time totals equal the plan's
- [ ] Gap and Path LiveView tests still pass and find the route rows (Gap) and the per-step helper lines (Path) by id

## Pattern Reference
- lib/switchback/planning/layout.ex (TASK-029)
- lib/switchback_web/components/core_components.ex (attr/slot)

## File Scope

**Creates**:
- lib/switchback_web/components/graph_map.ex
- test/switchback_web/components/graph_map_test.exs

**Modifies**:
- lib/switchback_web/live/gap_live.ex
- lib/switchback_web/live/path_live.ex

## Traceability
- **PRD Acceptance Criteria**: R7, AC4; design 5.1, 5.8, 5.10
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- `Planning.Layout` now returns rows, skipped, unused, saves and hours; the node, box and edge modules are gone.
- `SwitchbackWeb.RouteRows.route_rows/1` renders the table to DESIGN 3.13 (UX-55, UX-56): fixed columns, 52 px rows, row buttons with `aria-pressed` and a roving tabindex, a colocated hook for arrow keys and Esc, pin in the URL as `?step=`.
- GapLive uses it (the old gap table and its stream are removed). PathLive's open step reads Needs first and Helped by from the same rows, with ids `needs-first-N` and `helped-by-N`.
- Saves is one figure on both pages (see docs/agent-decisions.md). Not done: dimming the other rows on a pin. A browser check is in docs/owner-todo.md.
- Also changed: test/switchback_web/live/path_live_test.exs (a new helper-line test), outside the manifest's file list.
- mix precommit: 572 tests, 0 failures.

## Review Results

### Attempt 1
