---
status: DONE
---
# TASK-112: Goal screen in the new world (critique F20, F22, F34, F37)

## Metadata
- **ID**: TASK-112
- **Group**: 18
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-120
- **Delegates to**: frontend-dev
- **Files modified**: ["lib/switchback/skills.ex", "lib/switchback_web/components/goal_components.ex", "lib/switchback_web/live/goal_live.ex", "lib/switchback/skills/template_rank.ex", "lib/switchback_web/components/level_line.ex", "lib/switchback_web/components/core_components.ex", "assets/css/app.css", "docs/agent-decisions.md", "docs/owner-todo.md", "test/switchback_web/live/*_test.exs", "test/switchback_web/components/*_test.exs", "test/switchback/skills/*_test.exs", "test/switchback/skills_test.exs", "test/e2e/*_test.exs", "lib/switchback/learners.ex", "lib/switchback_web/components/skill_search.ex", "test/switchback_web/*_test.exs", "test/switchback/*_test.exs", "test/switchback/skills/template_rank_test.exs", "test/switchback_web/components/skill_search_test.exs", "test/switchback_web/components/family_key_test.exs", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/components/layouts.ex", "lib/switchback/paths.ex", "lib/switchback_web/components/goal_chooser.ex"]
- **Wave**: 71
- **Traces to**: direction contract `.impeccable/surfaces/lib-switchback-web.md`; comp `.impeccable/mocks/decision/transit-line.png` (the shell, card and button language; the comp draws Skill profile only); critique `.impeccable/critique/2026-12-07T12-54-43Z__lib-switchback-web.md` F20, F22 (P2), F34, F37 (P3); TASK-107's per-role stack step (D13)
- **Retry count**: 1/3
- **Created at**: 2026-12-07T13:30:23Z
- **Claimed at**: 2026-12-07T22:25:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06
- **Decision**: none (no work-log change)
- **UI task**: yes (Goal; Group 18 rules in TASK-110's manifest apply)
- **Source**: manual (via /nazgul:task add)

## Description
The Goal screen in the Transit line world.
- The no-goal field gets its action.
- The "Change goal" control is state-aware.
- Placeholders are prefixed "e.g.".
- More templates are grouped, and the suggested roles are ranked from the learner's profile.
- The goal skills table uses the shared level line.
- TASK-107's per-role stack step is restyled, with its behaviour unchanged.

Follow the Group 18 rules in TASK-110's manifest.

## Facts (as of 79ca567, after TASK-107; TASK-108 to TASK-111, TASK-116 and TASK-117 land first)
- **No-goal field** (F20). `goal_chapter/1` (`goal_components.ex` about lines 29 to 75) shows `continue_field` "First: choose a goal" with no button when there is no goal.
- **Change goal** (F22). `change_goal/1` (about line 203) always renders `#change-goal-toggle` labelled "Change goal", even with no goal. In that case the panel starts open and the toggle's `aria-expanded` is true. The lead reads "Choose a goal." or "Change goal." by state.
- **Placeholders** (F34):
  - `#manual-title` "Backend developer, Elixir";
  - `#manual-stack` "Elixir";
  - `#add-goal-skill-q` "Search skills, for example Docker".

  The critique: "Placeholders look filled".
- **Templates** (F37). `priv/data/goal_templates.json` holds 8 roles (each with an ordered `stacks` list since TASK-107) and 20 stack templates: 16 languages, plus `stack-react`, `stack-vue`, `stack-angular` and `stack-svelte`.
  - `change_goal/1` splits the first `@suggested_count` (5) roles as Suggested, in file order.
  - `#more-templates` shows the other 3 roles and all 20 stacks at once (`template_group/1` "Roles" and "New stacks").
  - Nothing reads the profile.
- **Stack step** (TASK-107). Ids: `#stack-step`, `#stack-choice-<slug>`, `#other-stacks-toggle`, `#other-stacks` and `#stack-choice-any`. `test/e2e/goal_picker_test.exs` (E11) walks it.
- **Goal skills table.** It draws target levels with `core_components.ex` `meter_cell/3` (about line 500). After TASK-111 nothing else uses `meter_cell/3`.
- **Line budget.** `goal_live.ex` is 367 lines and must stay under about 500.

## Decided at planning
The implementer records each call in `docs/agent-decisions.md`, with its reason and how to reverse it.

1. **No-goal field** (F20). With no goal, the field has one action, "Choose a goal". It is the screen's red primary in that state. It moves focus to the first Suggested template button, and the chooser is already open. Once a goal exists, "See the gap" is the primary, as now.
2. **State-aware control** (F22).
   - With no goal, the chooser is open and shows no toggle.
   - With a goal, the toggle reads "Change goal", starts collapsed (`aria-expanded="false"`) and opens the chooser.
3. **Placeholders** (F34).
   - Every Goal placeholder starts "e.g.": "e.g. Backend developer, Elixir", "e.g. Elixir", "e.g. Docker".
   - The prefix, not a paler colour, tells them apart from typed text. Placeholder contrast stays at least 4.5:1 (craft floor).
4. **Ranked from the profile** (F37).
   - A new pure module, `Switchback.Skills.TemplateRank` (`lib/switchback/skills/template_rank.ex`), makes no Repo or HTTP calls. `rank(roles, held)` orders role templates by how many of their skills the learner holds at level 2 or more, with ties in file order. An empty profile keeps file order.
   - GoalLive passes `Learners.list_profile(scope)`, already in scope.
   - Suggested shows the top four ranked roles. A role sharing at least one held skill says how many, for example "3 of your skills".
5. **Grouped templates** (F37). More templates shows the remaining roles, then two stack groups: "Languages" (the 16 language stacks) and "Frameworks" (the four framework stacks).
   - A stack is a framework when its first skill's kind is framework. That comes from the data, not a hand list.
   - Each group is a heading over one grid of equal tiles. There are no nested cards.
6. **Goal skills table.** Target levels use `<.level_line>` in each skill's family colour. `meter_cell/3` is deleted from `core_components.ex` once nothing uses it.
7. **Stack step.** It is restyled in the new world with its TASK-107 behaviour unchanged:
   - the recommended stack is the default choice;
   - the others sit behind "Other stacks";
   - "Any stack" is a quiet option that states its consequence.

   Its ids are unchanged.

## Group 17 follow-ups (from nazgul/reviews/GROUP-17/consolidated-feedback.md; do these in this task)
- [x] `goal_live.ex` (about :58) and `goal_components.ex` (about :292-301): `[recommended | _] = ...` raises MatchError when a role has an empty `stacks` list. Use a `case`, and treat an empty list as a data error with a clear message instead of a crash. Add a test only if it guards a real path (for example a test template with no stacks).
- [x] `lib/switchback/skills.ex` (about :164-176): `role_stacks/1` wraps a single `Enum.find` in a list comprehension. Rewrite it plainly, with no change in behaviour.
- [x] `test/switchback/skills_test.exs` (about :175): the shared-skill count is derived from the files it checks. Pin the literal count (111 after Svelte) and keep the derivation out of the assertion.
- [x] The stack step's "Other stacks" toggle must still work by keyboard after the restyle, at 1280 and 1440 with the coach open (the a11y follow-up). The e2e journey E11 covers the toggle; keep it passing.

## Owner decisions after the mockup critique (2026-12-07; they override "Decided at planning" where the two differ)
The owner had all P1 and P2 findings of `.impeccable/critique/2026-12-07T16-13-27Z__impeccable-mocks-screens.md` fixed in the mockups before this task starts. Build to the revised `goal.html` once the owner approves it.
- **Goal leads with the switch. This replaces decision 4's "Suggested = top four roles by overlap".**
  - The chooser starts from the learner's derived home stack.
  - New-stack goals come first, each with its distance badge (`distance_badge.ex`, `Switchback.Tiers`, already built). Matching roles come below.
  - `TemplateRank` may still order the roles within their group.
  - "Other ways to set a goal" is grouped by distance, or searchable, and every tile carries its match count.
- **The distance badge** sits beside the saved goal and in the shell.
- **Target edits** get the same Apply/Cancel bar as Profile (critique F24), not save-on-click.

## Family colour key (owner, 2026-12-07: "how will users know what each color means?")
- [x] Build one shared family-key component in `core_components.ex` or `level_line.ex`. It shows each family's swatch, drawn as the line or stop it labels, with the family's name: Language, Framework, Tool, Practice and Platform. Goal uses it here; Gap, Path and Progress reuse it in TASK-113 and TASK-114. Place and style it as the approved screen mockups show (.impeccable/mocks/screens/, being revised now).
- [x] Colour is never the only signal for a family: every coloured row also names its family in words, as the mockups show.

## Comp audit items (2026-12-07; full table in the session's comp-coverage.md; do these in this task, `core_components.ex` is in scope)
These are shared components that every later screen uses, so they land here, before Goal, Gap, Path and Progress are restyled. Comp references are lines in `.impeccable/mocks/decision/transit-line.html`.
- [x] **Saved toast** (comp 261-275, 600-603):
  - Anthracite, with white text, a round white check disc, and an outlined white Undo with an undo-arrow icon.
  - Bottom right of the work column, clear of the coach (comp 262).
  - Fades out with a 10 px slide (comp 266, 275), and does no motion under reduced motion.
  - Below 760 px: full width with 12 px insets, and `main` gets 96 px of bottom room (comp 339, 379-380).
  - It keeps one polite announcement. TASK-111's hidden `#profile-status` already announces it, so the toast itself must not double-announce: drop its own `role="status"`, or drop `#profile-status`, whichever leaves exactly one live region. Test it by id.
- [x] **Secondary button height** (comp 107): the shared default button is 40 px (`h-10`, `px-4`, base text), not `h-8`. TASK-111 patched three call sites with `!h-10 !px-4 !text-base` (`profile_components.ex` about 67, 86 and 400). Those overrides become redundant; TASK-115 removes them, since `profile_components.ex` is out of this task's scope.
- [x] **Button press** (comp 114): every button moves down 1 px while pressed. Today only the red `go` button does. Reduced motion is respected.
- [x] **Page-head actions below 760 px** (comp 340-345): the actions stack full width at 44 px, with the red primary first. `continue_field/1` keeps source order on desktop. On narrow screens, put the primary first visually without breaking the focus order, or reorder the source so the primary comes first on every screen. Log the call.

## Owner approval of the revised mockups (2026-12-07)
The owner approved the revised mockups and every recommendation that came with them: "I like this a lot, approved and go with the recommended". Build to these files; they are the reference over any older comp:
- `.impeccable/mocks/decision/transit-line.html` (shell, cards, buttons, toast, Profile);
- `.impeccable/mocks/screens/{goal,gap,path,progress}.html`.

Each file has a state switcher, and adding `:drawer` to any state hash shows the coach drawer. The generator is in `.impeccable/mocks/src/`; the first round is in `round1/`, for history only. Screenshots of every state at 1440 and 390 px are in `.impeccable/mocks/screens/shots/` (for example `goal-choose-1440.png`); regenerate them with `node shoot.js ../screens/shots` from `src/`, with `PLAYWRIGHT_BROWSERS_PATH=<repo>/_build/playwright/browsers`.

The approved recommendations:
- the estimate is labelled generic;
- the Simple Icons HTML and CSS marks are added to `priv/static/images/skill-icons.svg`;
- the rejected-key icon is drawn in ink, not red;
- no new Elixir roles;
- the honest 57-week timeline;
- Ctrl+Enter for "Done for today".

## Code-quality panel folds for Goal (J-11, J-12, J-13; the owner said "Go", 2026-12-07)
Source: `docs/quality/joint-signoff.md`. These land in this task because it rewrites the same files.
- [x] **J-12: a `SkillSearch` function component**, `lib/switchback_web/components/skill_search.ex`, with its event helpers, replacing Goal's copy (`goal_components.ex:109-157`). Gap adopts it in TASK-113; Profile follows later.
- [x] **J-13: forms from context changesets.**
  - `Learners.change_goal/2` and `Skills.change_custom_skill/2` return the plain changeset from the existing schema changesets.
  - GoalLive calls `to_form(changeset, action: :validate)`.
  - The validation copied into the UI (`goal_live.ex:95-101`) is deleted.
- [x] **J-11 (Goal part):** typed attrs on the goal components (`goal_components.ex:75-82`).

Rules for every fold:
- Read the cited finding in `docs/quality/review-web.md`, `review-domain.md` or `review-tests.md` before you start.
- Tests the restyle touches assert on data fragments or `data-` attributes, not prose (T-12).
- The design-system allowlists are updated, never deleted.
- No constants are assigned in render.

## Acceptance Criteria
- [x] **No goal.** The field holds "Choose a goal", the one red primary, which focuses the first Suggested template. There is no "Change goal" toggle, and the chooser is open.
- [x] **With a goal.** "Change goal" starts collapsed and opens the chooser. "See the gap" is the one red primary.
- [x] **Placeholders.** Every Goal placeholder starts "e.g.", and placeholder contrast is at least 4.5:1.
- [x] **Ranking.** Suggested lists the four roles that best fit the profile. For a learner holding JavaScript, HTML and CSS at level 3, `frontend-engineer` comes before `backend-engineer`.
- [x] **Groups.** More templates shows Roles, Languages and Frameworks, with the four framework stacks under Frameworks.
- [x] **Level line.** The goal skills table uses `<.level_line>`, and `meter_cell/3` is gone.
- [x] **Stack step.** It behaves as TASK-107 specified, and E11 passes.
- [x] **Tests.** Under standing rule 13, in TDD order:
  - `TemplateRank`: overlap order, ties in file order, and an empty profile in file order (a domain rule, `async: true`);
  - `goal_live_test.exs`:
    - with no goal, no toggle and the "Choose a goal" action;
    - Suggested follows the profile.

    Tests that assert the old toggle, the old group names or the old order are updated as rule changes. No test checks placeholder copy.
- [x] **Checks.**
  - `mix precommit` passes.
  - `mix test --only e2e test/e2e/goal_picker_test.exs test/e2e/undo_toast_test.exs` passes.
  - `goal_live.ex` stays under about 500 lines.
  - Comments are one line, and only where the why is not obvious.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
**Chunk 1.** Done: J-12 `SkillSearch` (`skill_search.ex`: panel, `init/1`, `search/3`, `clear/1`; GoalLive uses it, Gap untouched); `LevelLine.family_key/1` (+ `family_name/1`, `family_text/1`, `stops/0`) shown in the Goal skills card head; the goal skills table targets now use `<.level_line>` with radio labels over the stops, and `meter_cell/3` is deleted; comp audit: anthracite saved toast (one `role=status`, fade-out `phx-remove`, in flow per the approved mockup), 40 px secondary button, 1 px press on all button variants under `motion-safe`, `continue_field` stacks at 44 px below 760 px; J-11 typed attrs on goal components; `choose-goal` button added to the no-goal field. Tests: `family_key_test.exs` and `skill_search_test.exs` are new-behaviour tests; `core_components_test.exs` adds one toast test and drops the `meter_cell/3` tests (rule change); `learners_test.exs` is formatting only. Remaining for chunk 2: Goal screen layout, state-aware Change goal toggle (no toggle with no goal), "e.g." placeholders, TemplateRank wiring and Suggested/groups (Roles, Languages, Frameworks), distance badge and switch-first chooser, Apply/Cancel target edits, stack step restyle, empty-stacks `case`, goal_live tests, red-run evidence. Note: `#profile-status` in profile_live.ex double-announces with the toast until TASK-115.

**Chunk 2.** Done: switch-first chooser (Languages with distance badge and match count, nearest first; Roles ordered by `TemplateRank` with match counts; Frameworks behind "Other ways to set a goal", derived by `Skills.stack_groups/1`); no toggle and an open chooser with no goal, "Change goal" collapsed with a goal; "e.g." placeholders; stack step restyled (ids and behaviour unchanged) with a `case` on an empty stacks list; J-13 (`to_form(changeset, action: :validate)` from `Learners.change_goal/2`, the copied validation deleted; `Learners.change_goal_skill/1` added to validate draft levels); draft target edits with Apply and Cancel (toast with Undo); `#profile-status` dropped (it held exactly the toast text, so the toast announces everything it did). Not done: the distance badge in the shell (`layouts.ex` is out of scope); the mockup's path-impact preview on a target draft; `Skills.change_custom_skill/2` is not called from GoalLive, which has no custom-skill form. Per-file base result (8e63947, hand run): `learners_test.exs` fails 2 (change_goal/2 valid case, title past 160 case); `template_rank_test.exs` 0/4 pass; `skills_test.exs` fails 2 (change_custom_skill/2, stack_groups/1); `core_components_test.exs` fails 1 (toast live region); `family_key_test.exs` 0/2; `skill_search_test.exs` 0/4; `goal_live_test.exs` fails 8 (bad level error, Cancel drops draft, new stacks first, roles follow profile, held goal skill refused, target draft until Apply, no toggle with no goal, groups); `profile_live_test.exs` passes in full at base, so it only moves two assertions from `#profile-status` to `#profile-toast[role=status]`, a rule change with no new behaviour. Results: `mix precommit` 1011 passed (17 doctests, 20 properties, 974 tests), 55 excluded, credo clean; e2e goal_picker + undo_toast 2 passed; failure_rows, layout, keyboard, coach, motion_and_theme 24 passed. red-run.sh: RED confirmed, 7 entries written. `goal_live.ex` is 397 lines (`goal_components.ex` 604).

**Chunk 3.** What changed: Goal now matches the approved two-step chooser. Step 1 "Where are you switching to?" names the home stack (Change link to Profile) and lays the language stacks in Close, Medium and Far columns, each tile with its name, `DistanceBadge`, skills and "N of M yours already" (most held first; the home stack itself is left out; stacks with no distance from the home sit under Other stacks). Picking one (`choose_stack`, ids `stack-tile-<slug>`) collapses step 1 to a done row (`#stack-done`: badge, Change stack, distance line, skills with icons) and step 2 shows the best-fit role as a card (`#role-card`: skills with icons, held summary, the one red "Set my goal: Role · Stack" `#set-stack-role`), other roles for the stack as buttons, and "Stack on its own" (`#stack-own`). With no home stack, step 1 lists every language stack unsorted with a plain note. "Other ways to set a goal" holds roles (ranked by `TemplateRank`, with match counts), frameworks, other stacks, a search (`#ways-search`) and the manual form; a role picked there keeps TASK-107's stack step with its ids. "Choose a goal" focuses `#stack-tiles`. The shell shows the goal's distance badge (`DistanceBadge` in a white pill). The goal skills are grouped "From the X stack" and "From the Y role" (`Skills.goal_parts/1`), each row naming its family and "new to you" or "you have N, at target"; a drafted target expands a full-width row with the path impact, Unsaved changes, Cancel and Apply (`Paths.preview_target/3` and `Paths.target_impact/3`, pure; Apply uses the `form` attribute, which `button/1` now passes through). Rule changes to tests: `design_system_test.exs` names goal_components.ex as a home of signal red (the numbered step markers, as the approved mockup draws them); E11 and failure-row 1 open Other ways first; the stack-tile tests use the new ids; layouts_test drops "no distance in the head". Remaining differences from the mockup: the role card and "on its own" give no hours or sessions (a goal that is not saved has no plan to build, and `Paths` previews a target change only); the goal skills table keeps its separate "You have" column and its line shows the target only (the mockup merges them as "Have → need", with the line solid to the level held); the lede lacks the "you have 5 at the level, Docker is part-way, 5 are new" counts and its inline badge (the badge sits under it); the shell badge reads "Far · x1.25 hours" because `DistanceBadge` is reused, and the shell has no "Change goal" link on Goal itself; at 390 px the table scrolls sideways instead of stacking rows; the mockup's "(was 4)" beside a drafted level is not shown (the impact line says "target 4 → 3"); the tile badge is the existing text badge, not the mockup's outlined pill. Per-file base results (8e63947, hand run in a detached scratch worktree, since removed): `paths_test.exs` 9/13 pass (the 4 preview_target and target_impact cases fail: function undefined); `skills_test.exs` 16/19 (goal_parts/1, plus chunk 2's stack_groups/1 and change_custom_skill/2); `design_system_test.exs` 3/4 (the red-allowlist case); `layouts_test.exs` 12/13 (the head shows a distance badge); `goal_live_test.exs` 23/40 (step 1 groups, Other ways holds roles and frameworks, search, picking a stack, role card, drafted-target preview, grouped rows, no-home fallback, no-role stack, Keep my goal, stack goal distance, plus chunk 2's cases); `e2e/goal_picker_test.exs` 1/2 (E11b, the new stack-first keyboard journey, fails); `e2e/failure_rows_test.exs` 3/3 pass at base (a rule change only: the manual form now sits behind Other ways, and chunk 2 already had that toggle). red-run.sh from the main tree with 13 `--copy` files: RED confirmed (filter test, exit 1 in 37 s), 10 entries written. Commands: `mix precommit` 1024 passed (17 doctests, 20 properties, 987 tests), 56 excluded, credo clean; `mix test --only e2e` on goal_picker, undo_toast, layout 16 passed; those three with failure_rows, keyboard, coach, motion_and_theme, coming_back and two_tabs 29 passed. Looked at with Playwright on :4010 at 1440 and 390: no goal, stack picked, other ways, saved, draft. Line counts: `goal_live.ex` 509, `goal_components.ex` 1079. **`goal_components.ex` is well past 700 and needs the chooser split into its own module. A new file's path has to be added to the manifest first, so the coordinator is asked to add `lib/switchback_web/components/goal_chooser.ex`** (proposed: `SwitchbackWeb.GoalChooser` holding `change_goal/1`, the step, tile, chip and role-card components and their helpers; the move is mechanical).

**Chunk 4.** Mechanical split, no behaviour change: the goal chooser (`change_goal/1`, step, tile, chip and role helpers) moved to `SwitchbackWeb.GoalChooser` (`goal_chooser.ex`, 732 lines); `goal_components.ex` is 370 lines; `GoalLive.placement/2` moved to `GoalComponents`, `goal_live.ex` is 494. `design_system_test.exs` lists `goal_chooser.ex` as a red-marker home. Precommit 1024 passed; five e2e files 22 passed.

**Merge (coordinator).** Merged `--no-ff` at c69df5a. Main-tree `mix test --warnings-as-errors` after the merge: 1024 passed (17 doctests, 20 properties, 987 tests), 56 excluded, 0 failures. The coordinator compared chunk 3's shots (no goal, stack picked, saved with a draft) with the approved goal-*.png: the composition matches. The remaining differences are listed in the Chunk 3 note. `goal_chooser.ex` (732 lines) is carried to the Group 18 review.

## Commits
c69df5a6165848611416b151efeb7ed6e13caa8d
66399d3ae5b0ce2fcbdeaa533eaa69d77e7ec6d4
eba15c9aae32e7938e6cb022406bfb7a8a480884
a1293976fc31b8b4e810a3557b9e7e91e8e12e15
87777e8bc80a282209eee70ae39e2aba10a8dc4b
4881b21a60f32b9930fe017ddb46668c1fc3e7c9
4cf1b967de83cdbe14a9f7a2fa8543c68d8cc0a6
d1ca63bc6b6a6df893d8d9f02d2fa94e5ea7b8a9
9d147508dbcfdb47c28d64348b020527570df0c2
15c22ef23916b6a4e9eb15871324f3cd017403bb
1067cf61d0f68dc89deb1585e380be9905c7acbb
7e1c1b1e4931fc39080d6442ff3c6bd9800d9a20
59b304429f6e309fe52d92a5de3ac5c3482101c8
44b2aa69c4f2f99dffd90ad2b36541ca974cdd5b
b770c3897f3ee3f297b5a845b75a963978ae80c5
199fe1687414883832ef87bb1437ff9d994b8a90

GROUP-18 rework (2026-12-08):
- **Required fix 2.** `change_stack` and `set_stack_role` had no fallback clause, so a late or doubled click raised `FunctionClauseError`.
- **The fix.** One guarded no-op clause now covers those two events and the existing `pick_stack` and `confirm_template` fallbacks. goal_live.ex stays at 499 lines.
- **The test.** goal_live_test "a late Change stack or stack role, with no stack chosen, changes nothing" failed at the base (RED by red-run.sh).
- **Results.** Precommit passes at 1110. The rework commit is b770c38, merged at 199fe16.

Coordinator notes:
- **Base SHA.** At claim, set it to TASK-120's merge commit on the feature branch. TASK-118 to TASK-120, the panel's pre-restyle items, run between TASK-117 and this task. TASK-116 and TASK-117 were added on 2026-12-07, and they run between TASK-111 and this task.
- **New files.** `template_rank.ex` is listed by exact path; add any other new file's exact path before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. E2E files need a hand capture. Never pad a test to satisfy the check.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/learners_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 37s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:03:10Z
- red-run: test/switchback/skills/template_rank_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 37s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:03:10Z
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 37s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:03:10Z
- red-run: test/switchback_web/components/core_components_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 37s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:03:10Z
- red-run: test/switchback_web/components/family_key_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 37s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:03:10Z
- red-run: test/switchback_web/components/skill_search_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 37s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:03:10Z
- red-run: test/switchback_web/live/goal_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 46s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:41:51Z
- red-run: test/switchback/paths_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 37s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:03:10Z
- red-run: test/switchback_web/components/layouts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 37s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:03:10Z
- red-run: test/switchback_web/design_system_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8e63947d2c6ae1ef1e80f83a0ea2ae5a36cbdc06`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 37s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:03:10Z
<!-- red-run.sh:end -->
