---
status: DONE
---
# TASK-095: Gap analysis shows where each skip comes from: "generic estimate" labels, "Check what I can skip", the check detail with "Clear check" and Undo, banner lines per credit change

## Metadata
- **ID**: TASK-095
- **Group**: 12
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-094
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/live/gap_live.ex", "lib/switchback_web/components/gap_components.ex", "lib/switchback_web/components/route_rows.ex", "lib/switchback/planning/layout.ex", "lib/switchback_web/components/plan_components.ex", "lib/switchback_web/components/path_components.ex", "lib/switchback_web/undo.ex", "test/switchback_web/live/gap_live_test.exs", "test/switchback_web/live/path_live_test.exs", "test/switchback/planning/layout_test.exs", "lib/switchback/paths.ex", "test/switchback/paths_test.exs", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 54
- **Traces to**: addition sections 5 (new markup in a component module), 6.1, 6.3 (banner line); verification items 2 and 3; first design D12 (one primary action)
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: df7197f3636df3655a440ae9822a43e75e081fe7
- **Decision**: none (D19 is logged by TASK-091)
- **UI task**: yes (DESIGN.md "Clean and readable"; route rows benchmark; icon plus text, never colour alone)

## Commits
f617e1330ffbc72960b4b1f326e0e27b11ebb9b8
476dbca1b71e276ef37e6e23e994ad1a63476ccc
620ac1930531674b3ebc459223e52aa48750f668
a4d04b1

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: df7197f3636df3655a440ae9822a43e75e081fe7
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/gap_live_test.exs` in a detached worktree at `df7197f3636df3655a440ae9822a43e75e081fe7`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 188s
  - captured-by: scripts/red-run.sh at 2026-12-07T06:34:29Z
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: df7197f3636df3655a440ae9822a43e75e081fe7
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/path_live_test.exs` in a detached worktree at `df7197f3636df3655a440ae9822a43e75e081fe7`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 193s
  - captured-by: scripts/red-run.sh at 2026-12-07T06:19:00Z
- red-run: test/switchback/planning/layout_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: df7197f3636df3655a440ae9822a43e75e081fe7
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/layout_test.exs` in a detached worktree at `df7197f3636df3655a440ae9822a43e75e081fe7`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 82s
  - captured-by: scripts/red-run.sh at 2026-12-07T04:40:41Z
- red-run: test/switchback/paths_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: df7197f3636df3655a440ae9822a43e75e081fe7
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/paths_test.exs` in a detached worktree at `df7197f3636df3655a440ae9822a43e75e081fe7`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 170s
  - captured-by: scripts/red-run.sh at 2026-12-07T06:12:23Z
<!-- red-run.sh:end -->
- per-case hand capture (the runner named no case): the 7 new cases run at df7197f in a scratch worktree (removed) with the three test files copied in; each fails, the other 64 pass.
  - layout_test "a helper carries where its credit comes from": no `basis` key on the helper.
  - gap_live_test "with the coach off every credit reads generic estimate...": no "generic estimate" text, no `#check-skips`.
  - gap_live_test "with the coach on, the action sends the request": `#check-skips` not found.
  - gap_live_test "a checked row says so and its detail shows the check": no `[data-basis=checked]` label.
  - gap_live_test "an editor check reads as reported by the coding agent": no label text.
  - gap_live_test "Clear check returns the row...": `#clear-check-ID` not found.
  - path_live_test "the skip line says where the credit comes from": no "generic estimate" in the step detail.
<!-- Filled by scripts/red-run.sh before IN_PROGRESS -> IMPLEMENTED: one entry per changed test file, each failing at base. -->

## Merge Evidence
- Merged `--no-ff` at 8ecb3dc. `mix test` passed 861, with 33 excluded.
- Coordinator note for the Group 12 review: `Diff.describe_credit/1` (TASK-092) reads "after a check" for a cleared check too. "45% to 30%" after Clear check is then mis-described.
- Attempt 2 (Group 12 rework): commits 476dbca and 620ac19, merged `--no-ff` at 1fa5b1d. `mix test` passed 875, with 33 excluded.
- Coordinator fix a4d04b1: "with the coach on, the action sends the request" (attempt 1's test) failed 3 of 3 times when gap_live_test.exs ran on its own. The full suite hid it. Its stub answered `%{"content" => "ok"}`, which is no model reply, so the coach run took the fault path and overran `render_async`'s 100ms default. It now stubs `Fixture.text/1` (that alone fixes it) and waits 2s, as coach_live_test does. red-run.sh was re-run on the final file: RED confirmed at df7197f. Merged `--no-ff` at b6268a6. `mix test` passed 875, and the file on its own passed 24 of 24.

## Description
Piece B of the addition, the page work (section 6.1). It follows TASK-088 to TASK-090, which moved the Learning path markup. New markup goes into a component module: `lib/switchback_web/live/gap_live.ex` (735 lines) must not grow.

1. **Every skip credit says where it comes from.**
   - `Planning.Layout`'s helper map (layout.ex ~158-165) carries the credit's `basis`, `verdict` and check source.
   - The route row's "Helped by" cell (route_rows.ex ~290-330) adds the label "generic estimate" for a generic credit and "checked" with a check icon for a coach check.
   - A check reported by the editor reads "reported by your coding agent". The data for it lands in TASK-097; build the label now from the source.
   - Use an icon and text, never colour alone. Keep the fixed grid and equal row heights.
   - The Learning path step detail's skip line (now in `PathComponents`, from TASK-089) shows the same label.
2. **"Check what I can skip".** A secondary action on Gap analysis. The screen keeps its single primary action (D12). It calls `SkipCheck.request(transport_pid(socket))` (TASK-094).
   - With the coach off (`Coach.status() != :ready`) it is disabled with the usual reason, as the Skill profile's "Check these levels" control is.
   - With the coach off, every row reads "generic estimate" and nothing else changes.
   - Where it sits on the page is the builder's call, within 6.1.
3. **The check detail.** Pinning a checked row (the existing `pin` event) shows the question, the quoted answer, the reason, the date and a "Clear check" button. "Clear check" calls `Learners.clear_skip_check/2` and stores a new plan version (author `:you`). The row returns to the generic estimate. A toast offers Undo, as for other removals: add a `{:restore_skip_check, %SkipCheck{}}` action to `SwitchbackWeb.Undo` that calls `Learners.restore_skip_check/2`.
4. **Banner lines.** The path-changed banner (`PlanComponents.banner/4`, plan_components.ex ~24-35) prints one line per credit change from the Diff (TASK-092), for example "Ecto: skip 30% to 45% after a check". It sits beside the existing hours and finish-date text.
5. The page reloads after a coach run (`:coach_run_ended`, gap_live.ex ~263), so a recorded check shows at once.

Put the new markup (the label, the action, the detail) in a new `SwitchbackWeb.GapComponents` (`lib/switchback_web/components/gap_components.ex`) or in `route_rows.ex`, with attr declarations. Follow the Standing rules in nazgul/plan.md, rules 10 and 12 for the look.

## Acceptance Criteria
- [ ] A Gap LiveView test with the coach off: every credit row reads "generic estimate" and the check action is disabled with its reason. With the coach on, clicking it sends the skip-check request: the test subscribes to the SkipCheck topic and asserts the message. A row with a recorded check shows "checked" and its detail, by element id.
- [ ] A Gap LiveView test: "Clear check" returns the row to the generic estimate and its hours, and Undo puts the check back. A Learning path or banner test shows a credit-change line after a check. `wc -l lib/switchback_web/live/gap_live.ex` is not above its count at the task's base.
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored. Any HTTP in tests goes through `Req.Test` stubs.

## Pattern Reference
- lib/switchback_web/live/gap_live.ex:112-124 (pin), 170-191 (remove with Undo), 262-264 (reload messages)
- lib/switchback_web/undo.ex (toast actions)
- lib/switchback_web/components/route_rows.ex:290-330 (the Helped-by cell), lib/switchback/planning/layout.ex:125-165 (row and helper)
- lib/switchback_web/components/profile_components.ex (TASK-088: the "Check these levels" control, enabled and disabled)
- lib/switchback_web/components/plan_components.ex:20-40 (banner)

## File Scope

**Creates**:
- lib/switchback_web/components/gap_components.ex

**Modifies**:
- lib/switchback_web/live/gap_live.ex
- lib/switchback_web/components/route_rows.ex
- lib/switchback/planning/layout.ex
- lib/switchback_web/components/plan_components.ex
- lib/switchback_web/components/path_components.ex
- lib/switchback_web/undo.ex
- test/switchback_web/live/gap_live_test.exs
- test/switchback_web/live/path_live_test.exs
- test/switchback/planning/layout_test.exs
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition 6.1; goal 1; verification items 2 and 3; never-cut list ("generic estimate" labels)
- **TRD Component**: Gap analysis page, Learning path page (nazgul/docs/trd.md, Frontend)
- **ADR Reference**: ADR-001; work-log D12, D19

## Implementation Log

### Attempt 1
Built `SwitchbackWeb.GapComponents` (`credit_source/1`, `check_skips/1`, `check_detail/1`, plus the add-a-skill panel moved from gap_live.ex, 735 to 571 lines). Layout helper carries basis, verdict, check_source. Route rows: fourth Helped-by grid column with the label, a detail row under a pinned checked row, `checks` attr. GapLive: `check_skips` and `clear_check` events, `checks` and `coach?` assigns. Undo: `{:restore_skip_check, row}`, which also stores a `:you` version. Path step detail shows the label. Banner unchanged: `Diff.describe/2` already prints one clause per credit change. Tests: 7 new cases in three files; mix test 861 passed, e2e 25 passed, precommit 0. Decision in docs/agent-decisions.md.

### Attempt 2
Group 12 rework. route_rows.ex: helper-bar `w-full` in its 72px track; the check detail row renders for any pinned row with a stored check. paths.ex: `clear_skip_check/2` and `restore_skip_check/2`, each one `Repo.transact` (immediate) over the Learners write and the `:you` version sync, broadcast after commit only when a version was stored. gap_live.ex (570 lines) and undo.ex call them; the toast name falls back to "that skill"; `import GapComponents, only:`. Tests: paths_test (3 cases), gap_live_test (bar fits track, orphaned check clearable), path_live_test (banner after Clear check reads "after clearing its check", never "after a check"). The coach-off test stays on one credit row (one credit-carrying skill in the fixture). Hand capture at a29f025: the 3 paths cases fail with UndefinedFunctionError; the bar case fails on `.w-full`; the orphaned-check case fails at `#check-detail`; the banner case fails on `Paths.clear_skip_check/2` undefined. `mix test` 875 passed, e2e 25 passed, precommit 0.

## Review Results

### Attempt 1
