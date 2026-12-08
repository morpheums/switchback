---
status: DONE
---
# TASK-124: Hygiene sweep: dead generator code, retry counts from Retry, loose ends (panel J-8)

## Metadata
- **ID**: TASK-124
- **Group**: 19
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: low
- **Depends on**: TASK-123
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback_web/components/core_components.ex", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/live/*.ex", "lib/switchback/application.ex", "lib/switchback.ex", "lib/switchback/planning/schedule.ex", "lib/switchback/planning/*.ex", "lib/switchback/learners.ex", "lib/switchback/paths.ex", "lib/switchback/paths/*.ex", "lib/switchback/skills/seed.ex", "lib/switchback/coach/demo.ex", "mix.exs", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "test/switchback_web/*/*_test.exs", "docs/agent-decisions.md", "test/switchback_web/design_system_test.exs", "lib/switchback/planning/schedule/slot.ex", "dev_support/switchback/coach/demo.ex", "dev_support/switchback_web/live/demo_live.ex", ".formatter.exs", ".credo.exs", "assets/css/app.css", "config/runtime.exs", "lib/switchback/coach/tool_specs.ex", "lib/switchback/clock.ex", "lib/switchback_web/controllers/calendar_controller.ex", "docs/video-outline.md"]
- **Wave**: 78, after TASK-123 (only if time remains)
- **Traces to**: `docs/quality/joint-signoff.md` J-8 (W-2, W-3, W-11, D-12, D-14, D-15, D-18, D-21, D-22, T-16)
- **Retry count**: 0/3
- **Created at**: 2026-12-07T18:47:25Z
- **Claimed at**: 2026-12-08T03:06:25Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: fd26e0e2f34dd09e4f9115f2d1c814bf380dc2e3
- **Decision**: none (no work-log change)
- **UI task**: no
- **Source**: manual (the code-quality panel's joint sign-off, docs/quality/joint-signoff.md; the owner said "Go" on 2026-12-07)

## Description
The J-8 list in the joint sign-off, in order:
- Delete the dead generator components (`core_components.ex:648-828`, W-2).
- Derive the retry counts shown in the UI from `Coach.Retry` (W-3).
- Drop the redundant `layout: false`, and declare CoachLive's `on_mount` (W-11).
- Cut the generator comment blocks and the generic moduledoc (D-21).
- Un-nest `Schedule.Slot` (D-14).
- Delete the test-only `set_order_preferences` and `store_version`, repointing `versions_test` first (D-12, T-16).
- Decode the templates at compile time (D-18).
- Move the `Mix.env()` switch to `elixirc_paths` (D-15).
- Fix the readability nits (D-22).

GROUP-18 non-blocking follow-ups (cycle 3, nazgul/reviews/GROUP-18/consolidated-feedback.md), added by the coordinator. Do each one, or log it as skipped with the reason:
- **design_system_test field-edge guard.**
  - Check the class attribute's value, not the whole tag.
  - Put the tag-regex comment above the right helper.
  - The guard globs `.ex` only; no `.heex` file holds a field today, so add `.heex` only if it costs nothing.
  - A `<.input>` with no class is passed on purpose: it takes `field_class/0`, which is checked as a raw tag. Keep that, and make its one-line comment say so.
- **progress_live `ask_early`.** The `{:error, _}` branch also catches `:no_goal`, where the stale-step copy is slightly off. Match `:not_a_step` for the stale copy and let `:no_goal` reload quietly, if that stays simple.
- **paths.ex `prune_waivers`.** It rescues `Exqlite.Error` and only logs it. Confirm it is a deliberate best-effort prune, and if so give it a one-line why; otherwise surface the error.

## Acceptance Criteria
- [ ] Each item is done or logged as skipped, with the reason.
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
Implementer, 2026-12-08. Every item is done, apart from two D-22 sub-items that are logged as skipped. The worktree is .worktrees/TASK-124 on feat/FEAT-001/TASK-124, and the task stays IN_PROGRESS.

**Items:**
- W-2 (438794b): deleted `header/1`, `table/1`, `list/1` and `show/2`, after a grep of lib/ and test/ (`.heex` included) found no callers. `hide/2` stays.
- W-11 (438794b): dropped all eight `layout: false` returns. CoachLive declares `on_mount {LearnerAuth, :mount_scope}`; `LearnerAuth.on_mount/4` ignores params, so `:not_mounted_at_router` is fine, and the 66 coach tests pass. The other W-11 nits stay with J-11.
- D-21 (438794b): cut application.ex's comment blocks to two one-line whys, and gave lib/switchback.ex a one-line moduledoc that names the contexts.
- W-3 (ce5435e): `detail_for/1` and the unreachable fallback derive "N tries" from `Retry.max_retries/1 + 1`.
- D-14 (24f835e): `Schedule.Slot` moved to lib/switchback/planning/schedule/slot.ex.
- D-12 and T-16 (ab5d9b4): repointed the tests first, then deleted `store_version/4` (Versions and the façade) and `set_order_preferences/2`. `preview` is now a `defp`.
- D-18 (f66ff4b): the templates are decoded at compile time into `@templates`, with `@external_resource`. The ToolSpecs kind enum comes from `Skill.kinds/0`.
- D-15 (15a75bd): moved the demo modules to dev_support/switchback (dev and test) and dev_support/switchback_web (dev only), with `@faults` in the guard. The formatter, Credo, Tailwind's `@source`, the reload patterns and the design globs gain the directory. Prod compiles 119 files and has no Demo beams. Test has Coach.Demo and no DemoLive.
- D-22 (bfc8842):
  - Done: `kind_family/1`, the three wrapped doc paragraphs, `today(scope, date)`, and `Clock.now/0`, which the calendar controller now uses.
  - Skipped: `Coach.Config`, which would touch the keyed live path and is outside J-8's files; and the optional `Intake.import` rename.
- GROUP-18 (f34fdc6):
  - `ask_early` matches `:not_a_step` for the stale copy, and `:no_goal` reloads quietly. No new test, because `:no_goal` is reachable only after a start-over elsewhere.
  - `prune_waivers` gets its one-line best-effort why (TASK-119 decision).
  - The field-edge guard reads the class value only, with a balanced-brace regex. It globs `.heex`, the luminance comment moved, and the classless `.input` line has its why.
- Generator comments (60daf17): runtime.exs was touched by D-15, so its blocks are cut to the rule.
- Decisions (3cb8080, 5b93c65): logged in docs/agent-decisions.md under TASK-124.

**Test files:**
- None adds a new failing test, so none is (a).
- versions_test.exs:
  - (b): the two D-7 round-trip guards now go through `current_with_version`, with a real transfer credit and a real checked credit.
  - (c): removed "store_version broadcasts by default and stays quiet with broadcast: false" and "store_version takes the author and defaults to you".
- goal_test.exs:
  - (c): removed "stores skill ids in order and rejects unknown or repeated ones".
  - (b): the set_order test gains the unknown-order-id assertion.
- path_live_test.exs (b): three setups use `set_order/3`.
- progress_test.exs (b): one setup uses `set_order/3`.
- design_system_test.exs (b): the field-edge guard is tightened, and the globs gain dev_support and `.heex`.
- Base evidence: these five files, as changed, pass at fd26e0e (133 passed, hand run in a `git archive` of the base with deps symlinked). That makes them repoints and tightenings, with no new behaviour.

**Scope added before first write:**
- lib/switchback/planning/schedule/slot.ex
- dev_support/switchback/coach/demo.ex
- dev_support/switchback_web/live/demo_live.ex
- .formatter.exs
- .credo.exs
- assets/css/app.css
- config/runtime.exs
- lib/switchback/coach/tool_specs.ex
- lib/switchback/clock.ex
- lib/switchback_web/controllers/calendar_controller.ex
- docs/video-outline.md

**Checks:**
- `env -u ANTHROPIC_API_KEY mix precommit` exits 0: "1114 passed (17 doctests, 20 properties, 1077 tests), 66 excluded", and Credo "found no issues". 1114 is 1117 minus the three (c) tests.
- `MIX_ENV=prod env -u ANTHROPIC_API_KEY mix compile --warnings-as-errors --force` exits 0: "Compiling 119 files (.ex) / Generated switchback app".
- The diff is at nazgul/reviews/TASK-124/diff.patch.
- red-run.sh was not run, because the coordinator runs it.

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. A file that only tightens existing checks uses the full base pass as its evidence, with the one-move gate switch, logged. Never pad a test to satisfy the check.
- **Scope.** Do only what the panel agreed. The over-engineering traps in `docs/quality/joint-signoff.md` stay out: no `Coach.Client` behaviour, no Mox, no Boundary, no blanket `@spec` on `defp`.

## Commits
438794bca4569c71d320ce142fb9870158fb3fad
ce5435ec4083693a08c4e5d3a53b36705936bfba
24f835e0adde63a1e29579f47fe4a7e6a457cc20
ab5d9b4a472ed6cdc6afcec4e26a314957c840b4
f66ff4b28eae5f2c0e51c8f7a0cb5318176f3f67
15a75bd060714ef9196f243cd9fb0da9345a7f04
bfc8842784905ff1f2405947ca76414073915ff4
f34fdc60255c90c3dedc593dabcd65a88dceab79
60daf17683d00b4064600c9009d5f0f00125a870
3cb8080ce840ca0a5924243923a52cf1166f6a1b
5b93c65f3e9a18a3ee61104127299f0fe965c01a
5061e83

Coordinator merge and evidence (2026-12-08):
- **Verified.** CoachLive's module `on_mount` reads the scope for the sticky child, and the coach tests pass. `ask_early`'s two clauses cover the `:no_goal | :not_a_step` spec of `preview_completion/2`. `/dev/demo` serves 200 from `dev_support` after a dev restart.
- **Red run.** None was possible. No changed test file adds a failing case: they are repoints to the real functions and a tightened guard, and the implementer's hand run passed all five at fd26e0e (133). The evidence is that base pass plus the full suite. The one-move gate switch is logged in docs/agent-decisions.md.
- **Merge.** 5061e83. The suite passes 1114 on the merged branch (1117 minus three tests of deleted test-only functions).
