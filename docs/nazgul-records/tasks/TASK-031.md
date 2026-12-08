---
status: DONE
---
# TASK-031: Schedule chart on Learning path

## Metadata
- **ID**: TASK-031
- **Group**: 6
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-030
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/components/schedule_chart.ex", "test/switchback_web/components/schedule_chart_test.exs", "lib/switchback_web/live/path_live.ex", "lib/switchback/planning/schedule_view.ex", "test/switchback/planning/schedule_view_test.exs"]
- **Wave**: 19
- **Traces to**: R3, R7, AC4; design 5.1, 5.10 (schedule grammar)
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T23:15:02Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 83502515dfa4f6951d90e3d2540ebb2db6105af7
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
da97ef6a816d209b95353e631f1d3ebc9db44889
3cc9c1f69618de805cbe011a15e5c821beff475e

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/schedule_chart_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 83502515dfa4f6951d90e3d2540ebb2db6105af7
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/schedule_chart_test.exs` in a detached worktree at `83502515dfa4f6951d90e3d2540ebb2db6105af7`; 3 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 11s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:56:38Z
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 83502515dfa4f6951d90e3d2540ebb2db6105af7
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/path_live_test.exs` in a detached worktree at `83502515dfa4f6951d90e3d2540ebb2db6105af7`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 4s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:15:32Z
- red-run: test/switchback/planning/schedule_view_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 83502515dfa4f6951d90e3d2540ebb2db6105af7
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/schedule_view_test.exs` in a detached worktree at `83502515dfa4f6951d90e3d2540ebb2db6105af7`; 3 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:56:25Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Schedule chart: weeks as columns grouped by month, one row per step, today marker with today's session marked in the first bar, a finish flag, and a ghost marker for the faster budget. The minutes-a-day control rescales it live (server re-render). Hero of the Learning path page.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Chart follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) and its accepted UX-n items
- [ ] Component test: one row per step, today marker and finish flag present by id
- [ ] Changing minutes per day in PathLive changes the bars (LiveView test)

## Pattern Reference
- docs/design/learning-path.html:139-210, 436-470, 603-690 (schedule)
- lib/switchback_web/components/graph_map.ex (TASK-030)

## File Scope

**Creates**:
- lib/switchback_web/components/schedule_chart.ex
- test/switchback_web/components/schedule_chart_test.exs

**Modifies**:
- lib/switchback_web/live/path_live.ex

## Traceability
- **PRD Acceptance Criteria**: R3, R7, AC4; design 5.1, 5.10 (schedule grammar)
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- `SwitchbackWeb.ScheduleChart.schedule_chart/1`: server-rendered HTML, positions in percent. Sticky label column (badge, `<.skill_icon>`, name; icon hidden under 760 px), month axis, week lines, one 40 px track per step, today and finish flags, ghost flag, "weeks you get back" hatch and caption (both only while the budget drawer is open, from the page's `alternative`). Bar ids `bar-<skill id>`, track ids `track-<skill id>`, `data-sessions` per bar, `#bar-today-session` disc, `#schedule-finish`, `#schedule-ghost`, `#schedule-freed`. UX-6, UX-7, UX-8, UX-32, UX-43 built (saving and outside labels show on hover and focus).
- Text alternative: `#schedule-plot` is a `role="group"` labelled with the weeks, start and finish; each bar's `aria-label` is the full sentence.
- PathLive: rows gain `skill` and `status`; the chart fills `#schedule-chart-slot`.
- Tests: 5 in `schedule_chart_test.exs`, 1 added to `path_live_test.exs` (a file outside the manifest list; the LiveView criterion needs the page fixtures). `mix precommit`: 599 passed.
- Not built: roving arrow keys, pin, draw-in animation (needs `app.css`). Logged in `docs/agent-decisions.md`; browser check in `docs/owner-todo.md`.

## Review Results

### Attempt 1
