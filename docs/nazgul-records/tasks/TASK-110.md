---
status: DONE
---
# TASK-110: Transit line tokens and shell (critique F1, F2, F25, F26, F32, F35, part of F18)

## Metadata
- **ID**: TASK-110
- **Group**: 18
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-109
- **Delegates to**: frontend-dev
- **Files modified**: ["assets/css/app.css", "assets/js/app.js", "priv/static/fonts/source-sans-3-latin.woff2", "priv/static/fonts/source-sans-3-latin-ext.woff2", "priv/static/fonts/OFL.txt", "priv/static/fonts/GeistVF.woff2", "lib/switchback_web/components/layouts.ex", "lib/switchback_web/components/layouts/root.html.heex", "lib/switchback_web/components/core_components.ex", "lib/switchback_web/components/session_components.ex", "lib/switchback_web/components/profile_components.ex", "lib/switchback_web/live/start_live.ex", "lib/switchback_web/live/goal_live.ex", ".claude/agents/generated/frontend-dev.md", ".claude/agents/generated/frontend-reviewer.md", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md", "test/switchback_web/design_system_test.exs", "test/switchback_web/components/*_test.exs", "test/switchback_web/live/*_test.exs", "test/e2e/*_test.exs"]
- **Wave**: 69
- **Traces to**: direction contract `.impeccable/surfaces/lib-switchback-web.md` (owner chose Transit line, 2026-12-07); comp `.impeccable/mocks/decision/transit-line.png`, `transit-line-390.png` and `transit-line.html` (critique reference, code-led build); critique `.impeccable/critique/2026-12-07T12-54-43Z__lib-switchback-web.md` F1 (P1), F2 (P1), F25, F26, F35, F32 (moved here from the suggested TASK-114: the running head is in `layouts.ex`, and the contract's first viewport puts the goal in the top bar), and part of F18 (motion tokens and the reduced-motion base); work log D12
- **Retry count**: 0/3
- **Created at**: 2026-12-07T13:30:23Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 5e1169f2858ea6d3974b615855bdb21cdc6e92a8
- **Decision**: D12, revised in place (no new D number). This task rewrites D12's Choice, because its commit is the first to carry the decision out (CLAUDE.md). TASK-115 completes the entry after the finish review. The commit that carries this out ends with `Decision: D12`.
- **UI task**: yes (the shell, tokens, type and shared components of every screen)
- **Source**: manual (via /nazgul:task add)

## Description
The world of the Transit line, everywhere at once: tokens, type, surfaces, the top bar and the shared primitives. Every screen keeps working and keeps its ids. Each screen's own layout follows in TASK-111 to TASK-114.

- **Palette and surfaces** in `assets/css/app.css`:
  - an anthracite shell bar, a true-grey ground, and white cards with soft offset elevation;
  - one line colour per skill family (language, framework, tool, practice, platform);
  - signal red only for "you are here" and the stage's one primary action;
  - amber for estimate and part-way;
  - neutrals with no plum hue.
- **Type.** Source Sans 3 is self-hosted under `priv/static/fonts`, with tabular figures. Geist goes.
- **Top bar and stage tabs** in `layouts.ex`:
  - wordmark, four tabs and the goal at the right;
  - a red disc and underline on the current tab;
  - short labels below 760 px;
  - the tabs are inert on Start;
  - a "Goal & gap" tab that is current on Goal;
  - the running head becomes "Your goal: …" in the bar.
- **Browser surfaces** are themed: selection, caret, focus rings, scrollbars, underline offsets and the page-loading bar.
- **The redesign decision** goes in `docs/agent-decisions.md`.

## Group 18 rules (every task in the group)
- **Sources of truth**, in order:
  1. the direction contract, `.impeccable/surfaces/lib-switchback-web.md`;
  2. the comp, `.impeccable/mocks/decision/transit-line.png`, `transit-line-390.png` and `transit-line.html`;
  3. the 38 findings in `.impeccable/critique/2026-12-07T12-54-43Z__lib-switchback-web.md`.

  The comp and critique files are local and gitignored. Read them in the main tree. The build is code-led: match the comp's composition and world, not its pixels. Product facts win, for example the real skill icons (`<.skill_icon>`) over the comp's monogram chips, and the real copy.
- **DESIGN.md** still describes the old book look until TASK-115 refreshes it. Where it disagrees with the contract (palette, type, shell, continue field, meters, motion), the contract wins.
  - Its non-visual rules still hold: "Clean and readable" 1 and 5 to 8, the error hierarchy (3.29), every coach failure state (section 5), empty, loading and error states (section 6), and the skip links.
  - Do not edit DESIGN.md in TASK-110 to TASK-114.
- **Craft floor.** `/Users/user/.claude-hack/skills/impeccable/reference/craft-floor.md` applies to every UI edit. Bans:
  - no bar down one side of a rounded box;
  - no eyebrow or kicker labels;
  - no gradient text;
  - no zero-blur offset shadows.

  Every shadow has an offset and a soft blur.
- **Never copy the direction contract** into source: no comments, `data-*` attributes or hidden text that quote it.
- **AGENTS.md LiveView rules** apply, and the ids tests rely on stay.
- **Standing rule 12** holds with two owner-approved changes. The one primary action is the signal-red button. Path's route line (TASK-113) is the one allowed line between items.
- **Tests.** Meaningful only (standing rule 13). UI behaviour is tested with `Phoenix.LiveViewTest` by element ids. Browser-only behaviour is tested in `test/e2e` and run with `mix test --only e2e <file>`.
- **Pushes are held** until the owner has tested locally.

## Facts (as of 79ca567, after TASK-107's merge; TASK-108 and TASK-109 will move some lines)
- **Tokens** (`assets/css/app.css` lines 18 to 105). The critique counted 13 of 20 fills at hue 340.
  - `ink`, `ink-2`, `muted`, `line*`, `primary*`, `level-1..5`, `ribbon`, `shell*`, `on-shell*`, `sunken`, `tip-*` and every shadow carry hue 340. The ground is warm (hue 75), and the coach is slate (hue 245).
  - Ground .948, sunken .965, coach .935, primary-tint .935 and page 1.0 sit within a lightness step of 0.065 (F2).
- **`primary` is used for data** as well as action: `bg-primary` fills schedule bars, Path step badges, route-row badges, Progress badges and the coach chip. If it turned red, all of those would. `target` (green, hue 165) marks done and at-target, which would collide with a green framework line. `transfer` (blue, hue 258) marks hours saved, which would collide with a blue language line.
- **Motion.** The only authored motion is the schedule draw-in (app.css about line 197), plus `toast-in` and `way-in`. The global reduced-motion rule sits at about line 158. `--ease-out` is `cubic-bezier(0.25, 1, 0.5, 1)`.
- **Font.**
  - `@font-face` Geist (`/fonts/GeistVF.woff2`), with `priv/static/fonts/OFL.txt` as Geist's licence.
  - `test/switchback_web/design_system_test.exs` line 4 asserts that both are served.
  - The design spec line 237 says Geist, but the look is reopened (CLAUDE.md). The owner chose Source Sans 3 with the Transit line.
- **Font fetch.** `/Users/user/.claude-hack/skills/impeccable/scripts/impeccable font-fetch "Source Sans 3" --weights 400,600,700 --out priv/static/fonts` writes exactly two files, `source-sans-3-latin.woff2` and `source-sans-3-latin-ext.woff2`. Each is the variable font, the same file for every weight. It prints `@font-face` rules with unicode ranges.
  - Probe at planning: 28.8 KB and 60 KB.
  - Offline fallback: the comp's HTML embeds the latin variable woff2 as a data URI.
- **Shell** (`layouts.ex`, `app/1`, about lines 101 to 236).
  - `@stages` are "Skill profile", "Gap analysis", "Learning path" and "Progress check".
  - The current tab gets a white disc and a white underline.
  - Below 760 px, labels other than the current one are `sr-only` (F25).
  - The ribbon (`<.ribbon>`, a plum bookmark) marks the continue-here tab.
- **Goal page.** GoalLive passes `active={nil}` and `on_goal` (`goal_live.ex` about line 300), so no tab is current (F35). The Skill profile tab gets a "trail", and the running head says "You are on Goal" with "Back to Skill profile".
- **Running head** (`layouts.ex` `running_head/1`, about lines 542 to 600). It sits inside `<main>` and reads "<name>, from <home stack>, to <goal>". It carries the distance badge and a "Change goal" link (`#change-goal`), or "No goal yet" with "Set a goal" (`#set-goal`). The critique flags "You, to Frontend engineer" (F32).
- **Start** (`start_live.ex` about line 447) renders `Layouts.app` with `head={false}` and `coach={false}`. Its tabs are live links that redirect back to Start (F26).
- **Primitives in `core_components.ex`:**
  - `button_class("go")` is a white button meant for the plum field (about line 108);
  - `continue_field/1` is the plum box with the ribbon (about line 189);
  - `chapter/1`, `card/1`, `card_head/1` and `toast/1` (about line 586);
  - `.btn-go--solid` in app.css is Start's three equal plum buttons.
- **Contents of the plum field** use `text-on-primary-muted`, `text-white` or `decoration-white`:
  - `session_components.ex` lines 26, 63, 83, 94, 100, 104 and 115;
  - `profile_components.ex` line 77.
- **Browser surfaces.**
  - `::selection` uses the plum `primary-soft`.
  - The caret uses `primary`.
  - Scrollbars use `line-strong`.
  - The page-loading bar is the generator's `topbar.config({barColors: {0: "#29d"}, ...})` in `assets/js/app.js` line 36.
- **Agent definitions.** `.claude/agents/generated/frontend-dev.md` (line 54) and `frontend-reviewer.md` (lines 67, 83 and 99) name `docs/design/learning-path.html`, the OKLCH plum palette and Geist as the approved look. The Group 18 board would grade the redesign against the wrong target.
- **Work log.** `.worklog/README.md` is at 196 lines, and the commit gate fails at 200. D12 ("Look redesigned after owner review") holds the book.

## Decided at planning
The implementer records each call in `docs/agent-decisions.md`, with its reason and how to reverse it.

1. **Token strategy.**
   - Keep the role names whose meaning survives and re-value them: `ground`, `page`, `shell`, `shell-hover`, `on-shell`, `on-shell-muted`, `coach`, `coach-line`, `ink`, `ink-2`, `muted`, `line`, `line-strong`, `line-graph`, `partial*`, `transfer*`, `target*`, `danger`, `tip-*`.
   - Add `signal`, `signal-press`, the five `family-language`, `family-framework`, `family-tool`, `family-practice` and `family-platform`, and `--shadow-card` and `--shadow-lift` as soft offset elevations.
   - Re-value `primary*`, `on-primary-muted`, `level-1..5` and `ribbon` to neutral "strong" values (anthracite and greys), so that no screen turns plum or red before its own task. The screen tasks move data marks to family colours, and TASK-113 deletes the level ramp.
   - Starting values from the comp's `:root`:
     - shell #1c1f23, shell-2 #2a2e34, shell-muted #b9bec6;
     - ground #f1f2f4, card #ffffff, coach #e6e8eb;
     - ink #16191d, ink-2 #3c424a, muted #545b64;
     - hair #e7e9ec, rule #d3d7dc, rule-strong #b4bac2;
     - signal #d41920, signal-press #b3141a;
     - amber #c27c0e, amber-ink #8a5300, amber-wash #fff5e3;
     - language #1e5ab8, framework #0e7c5a, tool #7a3daa;
     - shadow-card `0 1px 2px rgba(16,18,22,.06), 0 6px 18px -6px rgba(16,18,22,.12)`.

     They may be written as OKLCH.
   - The implementer picks practice, platform, transfer and target. Each hue appears once: no family hue is reused by transfer, by target/done, by amber or by signal red. Done and at-target are shown by fill and a check, never by a family hue. `danger` stays for errors with their icon.
2. **The one primary action.**
   - `variant="go"` becomes a solid signal-red button with white text, and `signal-press` on hover or press.
   - The secondary action is the default white button with a hairline border.
   - `.btn-go--solid` (Start's three equal ways in) becomes the anthracite solid, never red: none of the three outranks another (DESIGN rule 4).
3. **Continue field and chapter.**
   - `continue_field/1` loses its plum box and ribbon. It becomes the chapter head's action group at the right, keeping its `id` and a `section` with an accessible name: secondary actions on the left, the red primary last (comp).
   - Its title and meta show as one quiet line under the buttons, or become the accessible name only (the implementer's call, logged).
   - `chapter/1` puts the heading and lede on the left and the actions on the right, on the grey ground, with no card.
   - Everything that sat in the plum field (the session field in `session_components.ex`, and the "Continue to Goal" link in `profile_components.ex` line 77) is made legible on the ground. Only the colour classes change.
4. **Cards and wells.**
   - `card/1` is white, radius 10 to 12, with a hairline and `--shadow-card`.
   - Wells (`sunken`) are separated by a border, not by a tint (F2).
   - The coach column is its own neutral grey, separated by a hairline.
5. **Top bar** (comp first viewport).
   - Anthracite bar, wordmark mark in white, four tabs: "Skill profile", "Goal & gap", "Learning path", "Progress check".
   - The current tab has a signal-red numbered disc and a red underline.
   - A done tab has a check disc.
   - The continue-here marker (today's ribbon) is restyled in the shell's own neutrals, never red, because red means "you are here".
   - Below 760 px:
     - the tabs show their short labels under the discs: "Profile", "Goal & gap", "Path", "Progress" (F25, `transit-line-390.png`);
     - the goal line moves to a sub-bar under the tabs;
     - the coach toggle reads "Coach".
6. **Goal & gap tab** (F35).
   - The `:gap` stage is labelled "Goal & gap". It navigates to `/gap` when the learner has a goal, else to `/goal`. `Layouts.app` already receives `goal`.
   - GoalLive passes `active={:gap}`. The `on_goal` attr, the Skill profile trail and the "You are on Goal" head are removed.
   - Page headings keep their names (Goal, Gap analysis), so standing rule 10 is unaffected.
7. **"Your goal:" in the bar** (F32). The running head moves out of `<main>` into the bar's right:
   - "Your goal: <target name> · Change goal" (`#change-goal`);
   - with no goal, "No goal yet · Set a goal" (`#set-goal`);
   - on Goal itself, "Your goal: <name>" without the link.

   The display name and home stack leave the bar (the account menu already has the name). The distance badge stays only on Goal's `#distance-slot`.
8. **Start** (F26). The tabs render as plain text: muted, not links, no tab stops, with a visually hidden "available after you add your skills". Nothing in the shell bounces back to Start.
9. **Font.**
   - Self-host Source Sans 3 as the variable font, latin and latin-ext, via `font-fetch`. Write one `@font-face` per subset with `font-weight: 200 900`, the printed unicode ranges and `font-display: swap`.
   - `root.html.heex` preloads the latin file.
   - `priv/static/fonts/OFL.txt` is replaced with Source Sans 3's licence (google/fonts `ofl/sourcesans3/OFL.txt`). `GeistVF.woff2` is deleted.
   - `font-variant-numeric: tabular-nums lining-nums` is set on the body, tables and inputs.
   - Weight tokens keep working on the variable font. Re-map them only if a weight reads wrong.
10. **Browser surfaces.**
    - `::selection` uses a palette tint with ink text.
    - The caret is the language blue or ink.
    - The focus ring is 2 px with a 2 px offset: ink on light surfaces, white on the shell, never signal red.
    - Scrollbars are thin, in palette greys.
    - Underlines have a consistent offset.
    - `color-scheme: light`.
    - The topbar colour line in `assets/js/app.js` becomes a palette colour. That is the only JS change, a single config value: no new JS (standing rule 1).
11. **Motion base** (part of F18).
    - `--ease-out` becomes the exponential `cubic-bezier(0.16, 1, 0.3, 1)`.
    - Add `--dur-fast: 150ms` and `--dur: 200ms`.
    - Keep the global reduced-motion rule.
    - No new moments here; they come in TASK-114.
12. **Agent definitions.** Rewrite only the approved-look lines in `.claude/agents/generated/frontend-dev.md` and `frontend-reviewer.md`. They name the direction contract, the critique and `DESIGN.md` (refreshed in TASK-115) as the look, and drop the plum and Geist specifics. Log the change. TASK-115 updates the other agents' stale lines.
13. **The redesign decision** goes in `docs/agent-decisions.md` as a dated section. It covers:
    - the owner rejected the built book look on 2026-12-07, and the critique scored 22/40 with 38 findings;
    - three directions were shown side by side: Computation pad, Transit line and the category standard;
    - the owner chose Transit line and asked for all 38 findings fixed;
    - the plan is Group 18 (TASK-110 to 115), with DESIGN.md written at finish from the built world;
    - the two moved items (F32 here; D12's Choice here rather than only in TASK-115);
    - how to reverse it: revert the group's merges.
14. **Work log.** D12's Choice is rewritten in place: the Transit line (anthracite bar, grey ground, white cards, family line colours, signal red for "you are here" and the one primary action, levels as five-stop lines, Source Sans 3). No line is added; the log stays at 196.
15. **Owner list.** One line in `docs/owner-todo.md`: hard-reload `mix dev` and look at the shell and tabs at 1440 and at 390.

## Acceptance Criteria
- [ ] **No plum and no warm neutrals.**
  - No value in `assets/css/app.css` has hue 340.
  - Ground, ink, muted and lines are achromatic or near it (chroma at most about 0.006).
  - No `oklch(… 340)` remains in `lib/` or `assets/`.
- [ ] **Five distinct surfaces:** shell, ground, card with elevation, coach, and wells by border. The implementation notes list their computed values.
- [ ] **Signal red has two homes.** It is used only by the `go` button and by the current tab's disc and underline; TASK-113 adds Path's you-are-here. `grep -rn "signal" lib assets/css` shows only these.
- [ ] **Contrast.**
  - Body, muted and placeholder text are at least 4.5:1 on their surfaces.
  - White text on signal red and on every family fill is at least 4.5:1.
  - Each family line is at least 3:1 on white.
  - The numbers are in the implementation notes.
- [ ] **Type.**
  - Source Sans 3 is served from `/fonts/source-sans-3-latin.woff2` and `/fonts/source-sans-3-latin-ext.woff2`, with `OFL.txt` beside them.
  - No Geist reference remains in `lib/`, `assets/` or `priv/static/`.
  - Tables and figures use tabular lining numerals.
- [ ] **Tabs.**
  - On `/goal` and `/gap`, `#stage-gap` has `aria-current="page"` and is labelled "Goal & gap".
  - On Start, `#stages` holds the four stage names and no links.
  - Below 760 px, every tab shows a visible label.
- [ ] **Bar.** The top bar shows "Your goal: …" with `#change-goal`, or "No goal yet" with `#set-goal`. `#running-head` and `#no-goal` keep their ids in the bar.
- [ ] **Primary action.** Every stage screen still shows exactly one red primary button. Start's three buttons share one anthracite style.
- [ ] **Browser surfaces.** Selection, caret, focus ring, scrollbars and the loading bar come from the palette.
- [ ] **Screens still work.** Every screen renders, and every id the suites use is unchanged.
  - `mix precommit` passes.
  - `mix test --only e2e test/e2e/layout_test.exs test/e2e/motion_and_theme_test.exs` passes. E8 compares the body to `--color-ground`.
- [ ] **Tests.** Under standing rule 13, in TDD order:
  - `design_system_test.exs`:
    - the font test is rewritten for the Source Sans 3 files and licence (rule change);
    - one guard: no hue-340 value in `app.css`, and the `signal` utilities appear only in `core_components.ex` and `layouts.ex` (TASK-113 widens it to the Path marker). This guards the owner's two explicit complaints, plum everywhere and red only for meaning.
  - `layouts_test.exs`:
    - the tab test is rewritten for the new labels, with "Goal & gap" current on Goal;
    - a test that Start's tabs are not links;
    - the running-head test is rewritten for "Your goal:".
  - Tests that encode the old head or trail (`goal_live_test.exs`, `start_live_test.exs`) are updated as rule changes.
- [ ] **Decision records.** `docs/agent-decisions.md` holds the redesign decision and the calls above. D12's Choice is rewritten in place, and `.worklog/README.md` stays at 196 lines. The commit that carries this out ends with `Decision: D12` on the last line, after the co-author line.
- [ ] **Owner list.** `docs/owner-todo.md` has its line.
- [ ] **Commits.** Comments are one line, and only where the why is not obvious. Commits are in the repo's style, with pushes held.

## Implementation Notes
- **Surfaces** (OKLCH, chroma ≤ 0.006 for every neutral): shell 0.238 (#1d1f22); ground 0.961 (#f1f2f4); card 1.0 (white), with a `line-strong` hairline and `--shadow-card` (0 1px 2px, plus 0 6px 18px -6px); coach 0.930 (#e6e8ea), with a `coach-line` hairline; wells use `sunken` 0.975 (#f6f7f8) and get their border in the screen tasks.
- **Contrast:**
  - ink, ink-2 and muted on white: 17.6, 10.1 and 6.9; muted is 6.2 on the ground and 5.6 on the coach;
  - on-shell-muted on the shell: 8.9;
  - white on signal 5.3 and on signal-press 6.9;
  - white on language 6.5, framework 5.2, tool 6.8, practice (olive) 5.9 and platform (graphite) 8.5;
  - transfer (teal) on white 5.7; amber-ink on its wash 5.9;
  - every family line is at least 5:1 on white.
- **Signal** appears only in `core_components.ex` (the go button) and `layouts.ex` (the current tab's disc and underline), plus its definition in `app.css`.
- **Out of scope, still hue 340:** `schedule_chart.ex`, `charts.ex` and `coach_components.ex` (hard-coded hatches and dot), left for TASK-113 and TASK-114.

## Implementation Log
- Wrote the tests first and saw them fail at base. The tokens, font, shell, primitives and agent lines followed. All calls are logged in `docs/agent-decisions.md` under "The Transit line redesign" and "TASK-110".
- `mix precommit`: 972 passed (17 doctests, 20 properties, 935 tests), 53 excluded; credo clean.
- `mix test --only e2e`: 29 passed.
- `impeccable detect`: 0 findings on the changed files.
- Screenshots were checked at 1440 and 390 on a throwaway learner in the worktree's own dev database (port 4010).

## Commits
5ec9e35bcd3fb2a58541f7f258a86341d6e93b63

## Merge Evidence
- Merged `--no-ff` at 59dab0f. The merged tree is identical to 5ec9e35, so the worktree results stand:
  - `mix precommit`: 972 passed (17 doctests, 20 properties, 935 tests), 53 excluded, credo clean;
  - `mix test --only e2e`: 29 passed;
  - `impeccable detect --json` on the changed files: 0 findings.
- The coordinator checked:
  - all 24 files are inside the manifest's scope;
  - the author email;
  - the blank line after the subject;
  - `Decision: D12` is the last line.
- **Left out of scope, now on later tasks' manifests:**
  - TASK-113: the plum hatches in `schedule_chart.ex` and `charts.ex`;
  - TASK-114: the plum halo and the grey "ready" dot in `coach_components.ex`;
  - TASK-115: Start's "How it goes" copy and the final hue sweep.

Coordinator notes:
- **Base SHA.** At claim, set it to the feature-branch commit after GROUP-17's review closes (TASK-109 DONE). That is also the Group 18 review base.
- **New files.** The two font files are listed by exact path. If anything else is needed, the coordinator adds its exact path to `Files modified` with the Edit tool before the first write, and logs it in `docs/agent-decisions.md`.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. E2E files need a hand capture at the base, run with `mix test --only e2e`. Never pad a test to satisfy the check.
- **Comp files** live only in the main tree (gitignored). A worktree implementer reads them by their main-tree path.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/layouts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 5e1169f2858ea6d3974b615855bdb21cdc6e92a8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/design_system_test.exs test/switchback_web/components/layouts_test.exs test/switchback_web/live/goal_live_test.exs test/switchback_web/live/start_live_test.exs` in a detached worktree at `5e1169f2858ea6d3974b615855bdb21cdc6e92a8`; 6 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 7s
  - captured-by: scripts/red-run.sh at 2026-12-07T14:36:11Z
- red-run: test/switchback_web/design_system_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 5e1169f2858ea6d3974b615855bdb21cdc6e92a8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/design_system_test.exs test/switchback_web/components/layouts_test.exs test/switchback_web/live/goal_live_test.exs test/switchback_web/live/start_live_test.exs` in a detached worktree at `5e1169f2858ea6d3974b615855bdb21cdc6e92a8`; 6 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 7s
  - captured-by: scripts/red-run.sh at 2026-12-07T14:36:11Z
- red-run: test/switchback_web/live/goal_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 5e1169f2858ea6d3974b615855bdb21cdc6e92a8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/design_system_test.exs test/switchback_web/components/layouts_test.exs test/switchback_web/live/goal_live_test.exs test/switchback_web/live/start_live_test.exs` in a detached worktree at `5e1169f2858ea6d3974b615855bdb21cdc6e92a8`; 6 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 7s
  - captured-by: scripts/red-run.sh at 2026-12-07T14:36:11Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 5e1169f2858ea6d3974b615855bdb21cdc6e92a8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/design_system_test.exs test/switchback_web/components/layouts_test.exs test/switchback_web/live/goal_live_test.exs test/switchback_web/live/start_live_test.exs` in a detached worktree at `5e1169f2858ea6d3974b615855bdb21cdc6e92a8`; 6 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 7s
  - captured-by: scripts/red-run.sh at 2026-12-07T14:36:11Z
<!-- red-run.sh:end -->
- The entries above came from red-run.sh, run with `--project-root=<task worktree> --state-root=<main>` and the deps variables.
- **Coordinator's per-case hand capture** was made in a scratch detached worktree at 5e1169f, with the tip's six test files copied in, deps and `_build/playwright` linked, and `MIX_DEPS_PATH` and `MIX_BUILD_ROOT` set; it has been removed.
  - **Four files, `mix test --exit-status 1`:** 9 failures, each for the intended reason.
    - layouts_test, 5 failures:
      - "it names the goal without a link back to Goal";
      - "the stage tabs are links in rubric order with their names…";
      - "Goal & gap is the current tab on its stage, and leads to the gap only once there is a goal";
      - "the running head sits in the top bar as Your goal…";
      - "without a goal the bar says so and offers Set a goal".
    - design_system_test, 2 failures:
      - "Source Sans 3 is served in both subsets, with its licence beside it";
      - "no plum hue is left in the theme, and signal red is used only by the primary button and the current tab".
    - start_live_test, 1 failure: "Start names the four stages as plain text…".
    - goal_live_test, 1 failure: "Goal & gap is the current tab, and the bar names the goal with no link back to Goal".
  - **test/switchback_web/live/profile_live_test.exs:** removals only. Two `#continue-field [data-ribbon]` assertions are gone, because the ribbon moved to the tab, and one test was renamed. The file passes at base (36 passed); with no new check, it can't fail there. This is covered under the owner's evidence rule for test files that add no new check: the full pass at base is the evidence.
  - **test/e2e/layout_test.exs, `mix test --only e2e` (10 of 12 passed):** 2 failures, each for the intended reason.
    - "at 1920 the frame is a centred 1600 px box; the coach and the shell line up with it": the head is not inside the bar (left 192, right 919.39).
    - "at 390 every stage tab shows a visible name, not a bare disc": `[true, false, false, false]`.
  - red-run.sh can't run e2e files, so the IMPLEMENTED move uses the owner's standing one-move gate switch for layout_test.exs and profile_live_test.exs.
