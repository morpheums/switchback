---
status: DONE
---
# TASK-086: Plum wash insets and level meters coloured by level (owner decision 2026-12-06)

## Metadata
- **ID**: TASK-086
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-082
- **Files modified**: ["assets/css/app.css", "lib/switchback_web/components/core_components.ex", "lib/switchback_web/components/route_rows.ex", "lib/switchback_web/live/goal_live.ex", "lib/switchback_web/live/profile_live.ex", "DESIGN.md", "docs/agent-decisions.md", "test/switchback_web/components/*_test.exs", "test/e2e/layout_test.exs"]
- **Traces to**: owner decision 2026-12-06
- **Base SHA**: 51d4cdcdca1424074f3aee6e090d863763d5119f
- **Retry count**: 2/3
- **Completion commit**: efc0c581789d82d7bc8a36b126e15f27028efe49
- **Created at**: 2026-12-07T00:13:23Z
- **Source**: manual (via /nazgul:task add)

## Description
Owner decision 2026-12-06, after looking at the running app. They said the inset grey is the same as the background and the page is very black and grey. They picked two options from a side-by-side comparison: "Plum wash" and "Coloured by level". Depends on TASK-082 (one implementer at a time).

1. **Plum wash insets.**
   - `--color-sunken` becomes `oklch(0.965 0.02 340)` (was `oklch(0.918 0.007 75)`, 3% off `--color-ground`).
   - Every `bg-sunken` use (29: wells, the stack picker, the skill detail row, the rubric, hovers) follows from the token, with no per-site edits.
   - `--color-primary-tint` deepens to `oklch(0.935 0.04 340)`, so the active step on Path and Gap (primary-tint) stays a step stronger than its prerequisites (sunken). It has 3 uses, in route_rows.ex and core_components.ex.
2. **Level meters coloured by level.** Skill level is ordinal, so it gets one sequential plum scale, light to dark. Tokens:
   - `--color-level-1: oklch(0.64 0.115 340)`
   - `--color-level-2: oklch(0.565 0.128 340)`
   - `--color-level-3: oklch(0.49 0.137 340)`
   - `--color-level-4: oklch(0.425 0.143 340)`
   - `--color-level-5: oklch(0.36 0.147 340)`

   Every step has at least 3:1 contrast on white and chroma of at least 0.1, checked with the dataviz validator. A meter's held cells take the colour of the meter's own level, so a 4 · Strong meter is all level-4 plum. The segment count and the "4 · Strong" word still carry the level, so colour is never the only cue.
   - `core_components.ex` `level_meter/1` and `meter_cell`: the filled fill and the Estimate hatch, both its ring and stripes, use the level colour instead of `ink-2`. The callers in `profile_live.ex` and `goal_live.ex` pass the level.
   - `route_rows.ex` `meter_cell/2`: held cells use the colour of the held level. Target outlines (`primary`, `partial-edge`) and empty rings are unchanged.
   - The stack-distance badge (`distance_badge.ex`) is not a skill level and stays as it is.
   - Classes must be static for Tailwind. A small CSS custom property per level is fine, for example `.meter-l3 { --meter: var(--color-level-3) }` in app.css with `bg-(--meter)`. So are literal per-level clauses. Never use `@apply`.
3. **DESIGN.md.** Update the section 1 tokens (`sunken`, `primary-tint`, `level-1..5`) and section 3.17 (Level meter): held cells take the level colour and the hatch follows it. Update the 3.13 Have → need line ("held cells filled ink-2"), the Profile 3.16 line about the Inferred tag (it is now "Estimate"), and the contrast line for muted on sunken: recompute it, since the new sunken is lighter.
4. **Two Skill profile bugs the owner reported, with a screenshot.**
   - (a) An open skill row, its grey fill and its cells end about two-thirds of the way across, at x≈990 of 1268. The family header line and the open detail well span the full width. Find the cause in a real browser, not by reading code. Suspects: the `colgroup` with a hidden `col` (`group-data-no-years/skills:hidden`), `table-fixed`, `min-w-190`. Fix it so every row spans the table.
   - (b) The expand toggle (`toggle-<id>`) shows the heavy 2px ink focus ring after a mouse click. The rule is `:focus-visible`, so suspect the `focus_listener` restoring focus programmatically after the patch. The ring must show for keyboard focus only.
5. **Look.** Shots of Profile (with an estimate and an open detail row), Gap, Path and Goal at 1440. Check that the plum wash reads as a surface against the ground, and that meters read lighter for low levels and deeper for high ones. Fix what you see.

## Acceptance Criteria
- [ ] `--color-sunken`, `--color-primary-tint` and `--color-level-1..5` hold the values above in `assets/css/app.css`, and DESIGN.md section 1 matches.
- [ ] Level meters on Profile, Goal, Gap and Path fill held cells with the colour for that meter's level. The Estimate hatch uses the same colour. Target outlines and empty cells are unchanged, and no `bg-ink-2` meter fill remains.
- [ ] A component test renders a level-2 and a level-5 meter and asserts their held cells carry different level classes (for example `meter-l2` vs `meter-l5`). This is behaviour: the colour follows the level. No CSS value assertions.
- [ ] DESIGN.md 3.17, 3.13 and 3.16 and the contrast line are updated. The decision is recorded in docs/agent-decisions.md: why, and how to reverse (restore the three tokens and `bg-ink-2`).
- [ ] An e2e test in `test/e2e/layout_test.exs` sets a 1440 viewport and a profile with a skill that has no years, then opens the row. It checks that the open row's last cell ends at the table's right edge (within 1 px), and that after a mouse click the toggle does not match `:focus-visible`. Both fail at base.
- [ ] Shots at 1440 of Profile, Gap, Path and Goal are looked at and what they show is fixed. The default suite, `--only e2e` and `mix precommit` pass.

## Implementation Notes
- Bug (a) cause, measured in Chromium at 1440 with a skill that has no years: the detail cell has `colspan="6"` but with Years and Last used `display: none` (`<col hidden>` plus hidden cells) only 4 grid columns exist, so the table builds 2 extra anonymous columns that absorb the free width. Measured: table 53 to 1027, open-row cells ended at 682 (tracks 234 + 175 + 172 + 48); the third `col` (auto) got 172 instead of 517. Fix in `profile_live.ex` (colgroup ~872, heads ~881, cells ~1102): hidden columns keep their track at `w-0` and their cells use `invisible border-0 px-0` instead of `hidden`, so the grid always has 6 columns. After the fix the cells end at 1027 (the table's right edge). A `visibility: collapse` try shrank the table to 798 and was dropped.
- Bug (b) cause: the `.FocusListener` hook (`core_components.ex` ~149) calls `el.focus()` after a server `sb:focus` (after Confirm and Remove the button is gone, so focus is restored to the toggle). Chromium treats that script focus as focus-visible once any key was pressed earlier, even though the user then clicked; reproduced (press Shift, click Confirm: toggle matches `:focus-visible`). Plain toggle click did not reproduce in headless Chromium. Fix: the hook tracks the last input (capture `pointerdown` vs `keydown`) and focuses with `{focusVisible: false}` after a pointer; a `data-pointer-focus` attribute plus a CSS rule (`app.css` base layer) covers browsers without that option.
- Meters: `level_class/1` (static `meter-l1..5`) and `meter_cell/3` in `core_components.ex` (~244); `.meter-lN` sets `--meter` in `app.css`; route rows use `level_class(held)`; callers in `profile_live.ex` ~1066 and `goal_live.ex` ~799 pass the level. Tokens `sunken`, `primary-tint`, `level-1..5` in `app.css`. The Gap "dim" rule for unlit rows still turns held cells line-graph grey (DESIGN 3.14); unchanged on purpose.
- DESIGN.md: section 1 tokens, 3.13, 3.16 ("Estimate"), 3.17, and the contrast line (muted on sunken now 6.7, on primary-tint 6.1, computed). Decision logged in `docs/agent-decisions.md`.
- Shots at 1440 (looked at): `/private/tmp/claude-501/s/727180449294/scratchpad/task-086/profile.png`, `gap.png`, `path.png`, `goal.png`. The plum wash reads as a soft surface (the open detail well and hovers); low levels are lighter, level 5 deeper. Path has no meters. Nothing needed fixing.
- Tests: default suite 801 passed; `--only e2e` 21 passed (2 new); `mix precommit` clean.
- Round 2 (commit 773d0f2): open row now `bg-sunken` (DESIGN 3.16 updated). Stray line cause, measured in Chromium at 1440 by pixel scan of a screenshot: all cells had a transparent bottom border and identical rects (row 405.875 to 453.875), but the Level td lacked `truncate` (overflow hidden), so at the fractional row edge its background painted one device pixel further than its overflow-clipped siblings; the page-colour pixel row showed under every cell except Level. Level now uses `td_wrapping()` (the shared base with `overflow-hidden`, minus `truncate`/`whitespace-nowrap`, plus `py-1.5`), and the seam is uniform across the row.
- Level-1 is now `oklch(0.60 0.12 340)`: 4.2:1 on white, 3.8:1 on sunken, 3.4:1 on primary-tint (computed from OKLab to linear sRGB); DESIGN 1 and 3.17 state the figures.
- Span tests now measure the detail row's colspan cell, for both hidden and Years-only hidden. Focus: `onKey` clears `data-pointer-focus` (test checks the mark is gone after a key), keyboard positive control (Enter on Confirm leaves the toggle focus-visible). `level_class/1` returns nil for other values and `level_meter` treats nil as 0. Hidden-column classes are `hide_years/0` and `hide_last_used/0`.
- Tests: default suite 802 passed; `--only e2e` 24 passed; `mix precommit` clean. Tightened/extended only: held_classes helper lost its tuple (core_components_test.exs).
- Hand capture round 2 (corrected in round 3): the claim that the nil-level test was RED at base was wrong, since it could not fail; the test is deleted. The round-2 span tests measured only the detail cell and passed at base, so they were rewritten.
- Round 3 (commit 3a965f6): deleted the unused `level_meter/1`; its tests now call `meter_cell/3`. `toggle_ring` waits with `assert_has("#toggle-ID:focus")` instead of a JS poll. Span tests measure the open row's last cell and the detail cell; added the Last-used-hidden case. `onKey` clears every marked element. Five layout runs: 9 passed each. Defaults 801 passed, e2e 25 passed, precommit clean.
- Per-case results at base 51d4cdc, hand runs of this round: layout_test.exs, 5 of 9 failed: span "no years or last-used" (682.375 not within 1px of 1027), span "only Years hidden" (820.53), span "only Last used hidden" (804.53), mouse-click ring (ring true), pointer-mark clears on key. The two key-press and other cases pass at base (positive controls). core_components_test.exs: both meter_cell/3 cases fail with UndefinedFunctionError.
- Judgment call: `mix format` rewrote the profile_live level_meter call over several lines; no other files touched outside the list.

## Commits
24e2dd6d6bfc7d3daa6eb53ec96ec28e730c7602
773d0f2a50921a6134c3dafea50d0e89bed62b09
3a965f6df685f8423ccb8c6e03c6d017d5bc8f00

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/core_components_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 51d4cdcdca1424074f3aee6e090d863763d5119f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/core_components_test.exs` in a detached worktree at `51d4cdcdca1424074f3aee6e090d863763d5119f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 23s
  - captured-by: scripts/red-run.sh at 2026-12-07T01:05:41Z
- red-run: test/switchback_web/components/route_rows_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 51d4cdcdca1424074f3aee6e090d863763d5119f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/route_rows_test.exs` in a detached worktree at `51d4cdcdca1424074f3aee6e090d863763d5119f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 35s
  - captured-by: scripts/red-run.sh at 2026-12-07T00:37:00Z
- red-run: test/e2e/layout_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 51d4cdcdca1424074f3aee6e090d863763d5119f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 --only e2e test/e2e/layout_test.exs` in a detached worktree at `51d4cdcdca1424074f3aee6e090d863763d5119f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 23s
  - captured-by: scripts/red-run.sh at 2026-12-07T01:05:17Z
<!-- red-run.sh:end -->
Hand capture (implementer), attributed because the runner named no case. Run by hand at base 51d4cdc with the new tests copied in:
- core_components_test.exs, case "held cells carry the colour class of the meter's own level": FAILED at `assert held_classes(two, 2) == {2, ["meter-l2"]}`, left `{2, []}`. Case "the estimate hatch follows the same level colour": FAILED the same way.
- route_rows_test.exs, case "a route row's held cells take the colour of the held level": FAILED at `count(... meter-l2) == 2`, left 0.
- layout_test.exs, case "an open skill row spans the table when no skill has years": FAILED, "682.375 is not within 1px of 1027". Case "focus moved by the page after a mouse click shows no keyboard ring": FAILED at `assert_receive {:focus, %{"focused" => true, "ring" => false}}`, value `ring => true`.
