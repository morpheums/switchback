---
status: DONE
---
# TASK-122: Split the Paths context into a façade, Paths.Versions and Paths.Sessions (panel J-6: D-4)

## Metadata
- **ID**: TASK-122
- **Group**: 19
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-121
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback/paths.ex", "lib/switchback/paths/versions.ex", "lib/switchback/paths/sessions.ex", "lib/switchback/paths/*.ex", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "docs/agent-decisions.md"]
- **Wave**: 76, after TASK-121
- **Traces to**: `docs/quality/joint-signoff.md` J-6; `docs/quality/review-domain.md` D-4
- **Retry count**: 0/3
- **Created at**: 2026-12-07T18:47:25Z
- **Claimed at**: 2026-12-08T02:35:14Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: f40648c923bc959e1caeae370a9317a05c15d609
- **Decision**: none (no work-log change)
- **UI task**: no
- **Source**: manual (the code-quality panel's joint sign-off, docs/quality/joint-signoff.md; the owner said "Go" on 2026-12-07)

## Description
`paths.ex` is 826 lines and does five jobs. Split it into:
- `Paths` as the façade, the only public API, using `defdelegate`, so no caller changes;
- `Paths.Versions`, for plan versions and their writes;
- `Paths.Sessions`, for study sessions and logging.

Move any functions the restyle added (for example `load/1` and `stage_facts/1`) to the right home. The SRP gain comes from cohesive modules, not from moving lines around.

## Acceptance Criteria
- [ ] No module under `lib/switchback/paths*` is over about 400 lines, and every caller compiles unchanged.
- [ ] The 52 test calls through the public API pass unchanged.
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
- **Shape.** Paths (425 lines) keeps the path itself and the whole public API; Paths.Versions (241) and Paths.Sessions (331) hold the moved bodies. 21 functions are `defdelegate`s whose `@doc` and `@spec` stay in Paths; the targets carry neither.
- **Paths.** Keeps current, route, path_steps, reorder, refusal_text, route_label, take_route, preview, preview_target, preview_completion, target_impact, alternative_budget and complete_step.
- **Versions.** current_with_version (sync), clear_skip_check, restore_skip_check (with_version stays private), store_version, versions, stage_facts, has_path?, list_versions, history, restore_version, subscribe (with broadcast and the topic).
- **Sessions.** record_session, record_minutes, undo_session, session_days, load, progress, today/2, today/3, since_last_visit, session_state.
- **Shared helpers, `@doc false` in their owner.** Paths.inputs/1, build/2, prune_waivers/3, completion_level/1; Sessions.logged_minutes/1; Versions.path_change_since/2. None is duplicated.
- **Cycles.** `mix xref graph --format cycles --label compile-connected`: "No cycles found", before and after. The plain check adds one runtime-only cycle of length 3 (paths, sessions, versions); logged.
- **Tests.** No test file changed; every caller compiles unchanged. `mix precommit`: 1112 passed (17 doctests, 20 properties, 1075 tests), 66 excluded, the same count as base.
- **Scope.** No file added; lib/switchback_web was not touched.
- **paths.ex at 425 lines** is a little over "about 400": about 157 lines are the façade's docs, specs and delegations. Logged, with a reverse (a `Paths.Reorder` module).
- **Commit message.** The first commit's subject runs into its body (no blank line after the subject); it was not amended, per the no-amend rule.
- **Decisions.** Ten bullets under "TASK-122" in docs/agent-decisions.md.

## Commits
301e51c5d7441b5321dab04229f9304ec240ebf4
5eed0cbc8d7faef765316f7a99b19be7f5e61a29

Coordinator merge and evidence (2026-12-08):
- **Verified.** The commit touches only paths.ex, paths/versions.ex, paths/sessions.ex and agent-decisions. paths.ex has 21 defdelegates; the shared helpers are `@doc false` in their owning modules; the compile-connected xref finds no cycles.
- **Red run.** None was possible: no test file changed, because the façade keeps every call. The evidence is the full pass: 1112, the same as the base, in the worktree and on the merged branch (5eed0cb). The one-move gate switch is logged in docs/agent-decisions.md.
- **Note.** The commit subject runs on with no blank line after it. It is cosmetic, and was not amended (no-amend rule).

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. A file that only tightens existing checks uses the full base pass as its evidence, with the one-move gate switch, logged. Never pad a test to satisfy the check.
- **Scope.** Do only what the panel agreed. The over-engineering traps in `docs/quality/joint-signoff.md` stay out: no `Coach.Client` behaviour, no Mox, no Boundary, no blanket `@spec` on `defp`.
