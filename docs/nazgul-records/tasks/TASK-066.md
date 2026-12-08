---
status: DONE
---
# TASK-066: Insisted moves override the recommended order (design 5.6): waivers on the learner, Planner drops exactly the waived recommended edges

## Metadata
- **ID**: TASK-066
- **Group**: 4
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-023
- **Delegates to**: none
- **Files modified**: ["priv/repo/migrations/<new>_add_order_waivers_to_learners.exs", "lib/switchback/learners/learner.ex", "lib/switchback/planning/planner.ex", "lib/switchback/planning.ex", "lib/switchback/paths.ex", "lib/switchback/learners.ex", "lib/switchback/coach/tools.ex", "lib/switchback_web/live/path_live.ex", "test/switchback/planning/planner_test.exs", "test/switchback/paths_test.exs", "test/switchback_web/live/path_live_test.exs"]
- **Wave**: 13 (sequential, after TASK-023)
- **Traces to**: R3, R5; design 5.5 (reorder), 5.6 'Arguing about order' ("pushes back once ... then complies if the user insists")
- **Base SHA**: b363263f04f4a1f48c227521976383753bad8b18
- **Claimed at**: 2026-12-05T22:50:00Z
- **Retry count**: 0/3
- **Created at**: 2026-12-05T21:30:00Z
- **Source**: manual (via /nazgul:task add)

## Description
Insisted moves override the recommended order (design 5.6: "pushes back once ... then complies if the user insists").

Today `Paths.reorder(scope, skill_id, position, true)` saves the order preference, but `Planner.plan` always puts a step after its recommended prerequisite, so "Move anyway" changes nothing.

1. Record each insisted waiver on the learner: the moved skill and the recommended predecessor it now goes before. Reversible migration. Set only by `Paths.reorder` (and the coach's insist path), never cast from params: the field stays out of `Learner.changeset/2`'s `cast` list (note `order_preferences` is cast there today).
2. `Planner.plan` drops exactly those waived recommended edges. Hard prerequisites stay binding. The existing rule "recommended order comes before preferences" still holds for ordinary, non-insisted preferences. Thread the waivers through the `Planning.plan` facade and `Paths.current` with the other learner inputs; the planning modules stay pure.
3. Drop a waiver when its edge no longer applies (the skill or predecessor left the gap, or the recommended edge is gone from the graph), so stale waivers never accumulate or resurface.
4. The coach's insist path (TASK-049) must call the same `Paths.reorder` function; no second write path.

## Acceptance Criteria
- [ ] Reversible migration adds the waivers column to learners; `mix ecto.rollback` and re-migrate work
- [ ] Waivers are not in any `cast` list; only `Paths.reorder` with `insist?` writes them (test: casting waivers from params has no effect)
- [ ] Test: an insisted recommended-order move changes the plan order (the moved skill lands before its recommended predecessor)
- [ ] Test: a hard-prerequisite move is still refused even with `insist?`, and the plan is unchanged
- [ ] Test: ordinary (non-insisted) preferences still lose to recommended order
- [ ] Test: a waiver is dropped once its edge no longer applies
- [ ] PathLive: after "Move anyway" the page shows the moved order; the "Saved your order, but the recommended order keeps X at step N" message is gone (LiveView test by element id)
- [ ] The planner property tests still pass (hard prerequisites always precede their dependants)
- [ ] TASK-049's insist path is noted to use `Paths.reorder` (update TASK-049's manifest description if needed)
- [ ] Red-run evidence for every changed test file; the whole suite passes; `mix precommit` passes

## Implementation Notes
- Waivers are `learners.order_waivers`, a JSON list of `[dependent_id, prerequisite_id]` pairs (the recommended edge that was dropped). Reversible migration, checked with rollback and re-migrate. Not in any `cast` list; only `Learners.set_order/3` writes it, and only `Paths.reorder` and the PathLive undo call that.
- `Planner.plan/4` takes the waivers and removes exactly those recommended edges; hard edges are untouched. `Planner.live_waivers/3` and `Planner.broken_edges/2` are pure helpers. `Planning.plan` reads `prefs.order_waivers`.
- `Paths.reorder` records a waiver for each recommended edge the insisted move breaks, keeps earlier waivers that are still broken by the new order, and drops the rest. `Paths.current_with_version` also prunes waivers whose skill or edge left the path, so they never resurface.
- The coach's `reorder` tool now calls `Paths.reorder` (it had its own write path, which would have ignored waivers). This touches `lib/switchback/coach/tools.ex`, added to the file list; TASK-049's behaviour is unchanged.
- PathLive: the "Saved your order, but the recommended order keeps X" message is removed (the plan now honours the order). Undo restores the previous preferences and waivers together.
- Not run: a browser check of the Move anyway flow. Added to the owner todo list.

## Commits
56d983c1d983c64d1e1bcb9d1eb4b1dcc0089430

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/planner_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b363263f04f4a1f48c227521976383753bad8b18
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/planner_test.exs` in a detached worktree at `b363263f04f4a1f48c227521976383753bad8b18`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T22:54:18Z
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b363263f04f4a1f48c227521976383753bad8b18
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/path_live_test.exs` in a detached worktree at `b363263f04f4a1f48c227521976383753bad8b18`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T22:54:22Z
<!-- red-run.sh:end -->
