---
status: DONE
---
# TASK-032: Have-against-need chart (Gap) and done-against-planned chart (Progress)

## Metadata
- **ID**: TASK-032
- **Group**: 6
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-031
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/components/charts.ex", "test/switchback_web/components/charts_test.exs", "lib/switchback_web/live/gap_live.ex", "lib/switchback_web/live/progress_live.ex"]
- **Wave**: 20
- **Traces to**: R2, R4, R7; design 5.1, 5.8
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: d1f71bb47c4e8b576cc2e3bd9424e03c11f3b374
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
934b7db5bbeeb0e41ad7fb2fed88134fadde08fc
f6694d3b9fbd85c5da5d561f179eda1c2adf36a9
b3195802dc255191a5644546fd1ff042833234f9

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/charts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: d1f71bb47c4e8b576cc2e3bd9424e03c11f3b374
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 charts_test.exs` in a detached worktree at `d1f71bb47c4e8b576cc2e3bd9424e03c11f3b374`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:54:54Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Two small SVG charts as function components: have against need per goal skill (held level vs target; skip credit shows once TASK-047 lands) on Gap analysis, and done against planned sessions on Progress check (the Progress hero is today's session plus this chart, design 5.10). Text alternatives for both.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Both charts follow the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) and their accepted UX-n items
- [ ] Component tests render each chart with a fixture and find bars by id
- [ ] Charts carry an accessible text summary

## Pattern Reference
- lib/switchback_web/components/schedule_chart.ex (TASK-031)

## File Scope

**Creates**:
- lib/switchback_web/components/charts.ex
- test/switchback_web/components/charts_test.exs

**Modifies**:
- lib/switchback_web/live/gap_live.ex
- lib/switchback_web/live/progress_live.ex

## Traceability
- **PRD Acceptance Criteria**: R2, R4, R7; design 5.1, 5.8
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- `SwitchbackWeb.Charts` holds `progress_chart/1`, `progress_key/1` (moved out of ProgressLive, now with skill icons and bar ids `planned-bar-`, `done-bar-`, `missed-bar-<skill id>`) and `have_need_chart/1` (`have-bar-<skill id>`, text alternative per row and in the caption).
- `have_need_chart/1` is not mounted on Gap analysis: DESIGN 3.19 and UX-56 merged it into the route rows. Logged in docs/agent-decisions.md. `gap_live.ex` is unchanged.
- Tests: 6 in `charts_test.exs`; full suite 609 passed. Browser check of the Progress chart with icons is not done (no browser); add to docs/owner-todo.md by the coordinator if wanted.

### Attempt 2
- Deleted `have_need_chart/1`, `cell/2`, `cell_class/1` and their test block (dead in production; Gap uses RouteRows). Logged in docs/agent-decisions.md. 641 tests pass, precommit clean.

## Review Results

### Attempt 1
