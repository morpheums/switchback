---
status: DONE
---
# TASK-121: One source of coach tool names; keyword options instead of boolean flags (panel J-5: D-5 light, D-11, D-16)

## Metadata
- **ID**: TASK-121
- **Group**: 19
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-115
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback/coach/tools.ex", "lib/switchback/coach/tool_specs.ex", "lib/switchback/paths.ex", "lib/switchback/paths/*.ex", "lib/switchback/learners.ex", "lib/switchback/planning/planner.ex", "lib/switchback_web/live/*.ex", "lib/switchback_web/components/*.ex", "lib/switchback_web/controllers/*.ex", "lib/switchback_web/mcp/*.ex", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "test/switchback_web/*/*_test.exs", "docs/agent-decisions.md"]
- **Wave**: 75, after TASK-115 (Group 19, if time allows)
- **Traces to**: `docs/quality/joint-signoff.md` J-5; `docs/quality/review-domain.md` D-5, D-11, D-16
- **Retry count**: 0/3
- **Created at**: 2026-12-07T18:47:25Z
- **Claimed at**: 2026-12-08T02:17:38Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 61826cfd3f50d2cba428805d2eeab638862df45f
- **Decision**: none (no work-log change)
- **UI task**: no
- **Source**: manual (the code-quality panel's joint sign-off, docs/quality/joint-signoff.md; the owner said "Go" on 2026-12-07)

## Description
- Tool names live in one place: a `changes_plan:` key in `ToolSpecs` replaces the three copies and the catch-all `run/4` list (`coach/tools.ex:16-21`). This is OCP.
- Boolean parameters become keyword options (`paths.ex:84, 149, 372`, `learners.ex:118, 357, 473`, `planner.ex:250`), addressing the "Boolean obsession" anti-pattern.
- Attrs use atom keys only.
- Add `fetch_goal/1`.

No behaviour changes.

## Acceptance Criteria
- [ ] Adding a tool means editing one spec entry.
- [ ] No public context function takes a bare boolean positional argument.
- [ ] The suite passes with no behaviour changes. A refactor-only change uses the full base pass as its evidence.
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
Implemented on branch feat/FEAT-001/TASK-121 (worktree .worktrees/TASK-121), one commit, refactor only.

- **One source of tool names (D-5 light).**
  - `ToolSpecs` entries carry `changes_plan: true` for the 7 plan-changing tools: update_profile, set_goal, adjust_goal, add_custom_skill, reorder, set_time_budget and record_skip_check. This is the same set as the old `@plan_inputs`.
  - `specs/0` strips the flag before the Messages API sees it.
  - New public `ToolSpecs.names/0` and `ToolSpecs.changes_plan?/1`.
  - `Tools` reads `@names` and `@plan_changing` from them at compile time. The hand-written `@names` and `@plan_inputs` and the test-only `Tools.names/0` are gone.
  - Adding a tool now means one spec entry plus its `run` clause.
- **Keyword options (D-11).**
  - `Paths.reorder(scope, id, pos, insist: true)`, with its opts passed to `Planner.classify_move/5` and `apply_move`.
  - Private `sync(scope, cause, opts)` takes `broadcast:` (default true) and `author:`.
  - `apply_restore`'s boolean clause is now an inline `if ids == current_ids, do: {:error, :no_change}`.
  - `resolve_rows/2` lost its flag: `replace_goal` checks the goal with `Ecto.Changeset.apply_action/2` first, so goal errors still win.
  - `Planner.recommended/3` lost its `true` clause (`nil when insist? -> :allowed`).
  - `PathLive.request_move` passes `insist: true`.
  - `Learners.set_coach_on/2` keeps its boolean, the stored value, not a mode flag (logged).
- **Atom keys only (D-16).** `upsert_profile_skill` and `add_goal_skill` read `attrs[:skill_id]`. Every caller already built atom maps.
- **`fetch_goal/1` (D-16).** `Learners.fetch_goal(scope) :: {:ok, Goal.t()} | {:error, :no_goal}`. It replaces `get_goal(scope) || {:error, :no_goal}` in `add_goal_skill` and `remove_goal_skill`, and the nil `case` in `Paths.inputs/1`.
- **Tests (adapted, none invented).**
  - `path_live_test` and `path_history_test` call `reorder(..., insist: true)` for the new signature.
  - `mcp_controller_test` uses `ToolSpecs.names()`.
  - `tools_test`'s strict-specs test: its two-list name comparison became a tautology, so it checks each sent spec's keys instead. That is a tightening, and it passes at base.
- **Scope.** No files were added to scope. Out-of-scope traps were left alone: no Coach.Client behaviour, no Mox, no Boundary, no blanket @spec on defp.
- **Evidence.** `mix precommit` passes: 1112 tests (17 doctests, 20 properties, 1075 tests), 66 excluded, the same count as base. Credo is clean. `mix xref graph --format cycles --label compile-connected` finds no cycles. There is one new compile-connected edge, tools.ex to tool_specs.ex (logged).
- **Status.** Left IN_PROGRESS. The coordinator owns the red run or gate (full base pass) and IMPLEMENTED.

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. A file that only tightens existing checks uses the full base pass as its evidence, with the one-move gate switch, logged. Never pad a test to satisfy the check.
- **Scope.** Do only what the panel agreed. The over-engineering traps in `docs/quality/joint-signoff.md` stay out: no `Coach.Client` behaviour, no Mox, no Boundary, no blanket `@spec` on `defp`.

## Commits
3441921efa096be9e0cd3adcbadb021c190c3e31
6bed5541107f98e42bded89600aef93a3da14145

Coordinator merge and evidence (2026-12-08):
- **Verified.** `replace_goal`'s `apply_action` keeps the old order: an invalid goal returns the `:insert` changeset before any rows resolve. Every lib caller of the atom-key-only functions already passes atom keys; the string-key maps in tests are tool inputs or LiveView events.
- **Red run.** red-run.sh confirmed RED at 61826cf for path_live_test, path_history_test and mcp_controller_test: the copied tests call the new API.
  - tools_test.exs only tightens the strict-specs check to "exactly the API keys", so it passes at the base by construction. The evidence for it is the full pass: 1112 in the worktree and 1112 on the merged branch.
  - **Waiting for the owner.** The one-move gate switch for that file was blocked by the auto-mode classifier on 2026-12-08. The task stays IN_PROGRESS; see docs/owner-todo.md.
- **Merge.** 6bed554.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/controllers/mcp_controller_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 61826cfd3f50d2cba428805d2eeab638862df45f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `61826cfd3f50d2cba428805d2eeab638862df45f`; 4 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 51s
  - captured-by: scripts/red-run.sh at 2026-12-08T02:29:36Z
- red-run: test/switchback_web/live/path_history_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 61826cfd3f50d2cba428805d2eeab638862df45f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `61826cfd3f50d2cba428805d2eeab638862df45f`; 4 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 51s
  - captured-by: scripts/red-run.sh at 2026-12-08T02:29:36Z
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 61826cfd3f50d2cba428805d2eeab638862df45f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `61826cfd3f50d2cba428805d2eeab638862df45f`; 4 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 51s
  - captured-by: scripts/red-run.sh at 2026-12-08T02:29:36Z
<!-- red-run.sh:end -->
