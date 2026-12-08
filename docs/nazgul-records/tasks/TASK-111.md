---
status: DONE
---
# TASK-111: Skill profile: one row editor with Apply (critique F3, F5, F6, F7, F8, F10, F21, F24 profile, F27, F31, F33, F38)

## Metadata
- **ID**: TASK-111
- **Group**: 18
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-110
- **Delegates to**: frontend-dev
- **Files modified**: ["lib/switchback_web/live/profile_live.ex", "lib/switchback_web/components/profile_components.ex", "lib/switchback_web/components/skill_editor.ex", "lib/switchback_web/components/level_line.ex", "lib/switchback_web/profile_editor.ex", "lib/switchback_web/undo.ex", "lib/switchback/learners.ex", "lib/switchback/skills/rubric.ex", "priv/data/level_rubric.json", "assets/css/app.css", "README.md", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md", "test/switchback_web/live/*_test.exs", "test/switchback_web/components/*_test.exs", "test/switchback/learners/*_test.exs", "test/switchback/learners_test.exs", "test/switchback/skills/*_test.exs", "test/e2e/*_test.exs", "lib/switchback_web/components/core_components.ex", "lib/switchback_web/components/gap_components.ex", "lib/switchback_web/components/path_components.ex", "lib/switchback_web/components/skill_search.ex", "lib/switchback_web/components/goal_chooser.ex", "lib/switchback_web/components/coach_components.ex", "test/switchback_web/design_system_test.exs", "DESIGN.md", ".impeccable/design.json", "lib/switchback_web/components/agent_connect.ex", "lib/switchback_web/components/layouts.ex"]
- **Wave**: 70
- **Traces to**:
  - the direction contract `.impeccable/surfaces/lib-switchback-web.md` (STORY: "changes a level in one clear editor and applies it"; signature: levels as five-stop lines in the family colour);
  - the comps `.impeccable/mocks/decision/transit-line.png` and `transit-line-390.png`, which are this screen;
  - the critique `.impeccable/critique/2026-12-07T12-54-43Z__lib-switchback-web.md`: F3, F6, F7 and F8 (P1), F5, F10, F21, F24 (the Profile part) and F31 (P2), F27, F33 and F38 (P3);
  - the owner's asks: Apply and Cancel instead of saving on every change, and a plainly editable level;
  - work log D17 and D18.
- **Retry count**: 2/3
- **Created at**: 2026-12-07T13:30:23Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 522eac705221dceb8c7a87c050adc157276e6df5
- **Decision**: D18, revised in place (no new D number), because estimate rows show Confirm whether the coach is on or off. The commit that carries this out ends with `Decision: D18`.
- **UI task**: yes (Skill profile; Group 18 rules in TASK-110's manifest apply)
- **Source**: manual (via /nazgul:task add)

## Description
Skill profile becomes the comp. Every row is a five-stop level line in its family's colour, and one row at a time opens into a single white editor. The editor holds:
- a labelled level control (five real radios, 1 Novice to 5 Expert) with the chosen level's rubric line;
- the years and the last-used month;
- an inline suggestion when the years and the level disagree;
- Unsaved changes, Cancel and Apply.

Nothing is saved until Apply. Apply shows a Saved toast with Undo. The rest of the screen changes too:
- adding a skill asks for its level first;
- an empty profile's first step is to add a skill;
- Continue is the red primary, and the coach check is a secondary button;
- every estimate row shows Confirm;
- the table body is one tab stop, with arrows between rows and Enter to open;
- below 760 px the rows stack;
- the full rubric is untinted.

Follow the Group 18 rules in TASK-110's manifest (sources of truth, the craft floor and its bans, DESIGN.md superseded for the look, tests).

## Facts (as of 79ca567; TASK-109 and TASK-110 land first and move lines)
- **Autosave** (F7). Each row is a form with `phx-change="update_row"` (`profile_components.ex` about line 565). The level radios sit in the row, and the years input sits in the detail row with `form=` and `phx-debounce="400"` (about line 690).
  - `ProfileLive.handle_event("update_row", ...)` (about lines 155 to 179) writes on every change through `write_row/3`. After TASK-109, that write passes `confirm: true`.
  - Arrow keys on the radios save each step (the critique's persona Sam).
- **Open row** (F3). The row gets `[&>*]:bg-sunken`, and the detail row is a separate `<tr>` with an inset `mx-2 rounded-md bg-sunken` well. Same tint, different widths.
  - `test/e2e/layout_test.exs` lines 134 to 150 measure that the detail row spans the table.
- **Meter** (F6, F33). The meter is `core_components.ex` `meter_cell/3`: five 14 px cells in the plum level ramp.
  - An estimate is hatched (`repeating-linear-gradient`).
  - The label "4 · Strong" links to the folded rubric at the table's foot (`level_rubric/1`, `bg-sunken`, about line 456).
- **Years** (F27). Years show through `format_years/1`, so "6". The input shows the float "6.0".
- **Last used** (`last_used_on`) is cast by `ProfileSkill.changeset/2`, but no control edits it.
- **Add** (F10). `add_result` and `add` call `add_skill/2`, which saves at level 1 (`profile_live.ex` about line 286).
- **Empty profile** (F21). With 0 skills and no estimates, `profile_chapter/1` shows "Next: set your goal" and "Your profile is enough to start" (`profile_components.ex` about lines 82 to 90).
- **Primary action** (F31). With estimates and the coach on, `#check-levels` is the `go` primary and `#to-goal` is a small link. The per-row Confirm (`#confirm-row-<id>`) renders only when `!@coach?` (about line 623).
- **Tab stops** (F38). Each row has 3 to 4: the radio group, the level link, Confirm and the toggle.
  - Gap and Path already walk rows with arrow keys in colocated hooks (`.RouteRows` in `route_rows.ex`, `.ConnectedViews` in `path_components.ex`).
  - The e2e test E3 (`test/e2e/keyboard_test.exs`) covers those two.
- **Mobile** (F24). The table has a min width and scrolls sideways at 390.
- **Undo.**
  - `SwitchbackWeb.Undo` holds `{:restore_profile, row}` for Remove, through `Learners.restore_profile_skill/2`, which inserts.
  - No function puts an updated row back to its earlier values, source and confirmed state included.
  - `ProfileSkill.changeset/2` casts only level, years and last used. `program_changeset/2` also casts source, confidence and evidence.
- **Rubric.** `Switchback.Skills.Rubric` reads `priv/data/level_rubric.json`. Its years are text only ("about 4 to 7 years"). TASK-108 adds the reply labels.
- **Families.** The kinds are language, framework, tool, practice and platform. Rows are grouped under `family-<kind>` head rows.
- **Tests on the old rule** (`test/switchback_web/live/profile_live_test.exs`):
  - "changing the level and years saves them" (about line 220);
  - "with the coach on, Check my levels is the one primary until no estimate remains" (about line 392);
  - the `render_hook(view, "update_row", ...)` error tests (about lines 561 to 590);
  - "the level control is a labelled group of radios" (about line 257).
- **Line budget.** `profile_live.ex` is 484 lines before TASK-109 and must stay under about 500.

## Decided at planning
The implementer records each call in `docs/agent-decisions.md`, with its reason and how to reverse it.

1. **One editor, one container** (F3).
   - At most one row is open. The open row and its editor render as one white container with `--shadow-lift`, the full width of the table (comp). There is no separate tinted well.
   - The editor is a function component in the new `lib/switchback_web/components/skill_editor.ex`.
2. **A draft, never autosave** (F7).
   - The LiveView holds the open row's draft (level, years, last used) through the new `lib/switchback_web/profile_editor.ex`, a plain module for draft state, param parsing and the suggestion.
   - `phx-change` updates only the draft, the suggestion and the "Unsaved changes" mark.
   - Apply writes once through `Learners.put_profile_skill(scope, attrs, confirm: true)`, closes the editor and returns focus to the row.
   - Cancel, or Escape inside the editor, drops the draft and closes.
   - Nothing reaches the database before Apply.
   - A failed Apply keeps the draft and shows the error beside the field (DESIGN 3.29, with TASK-109's years message).
3. **No silent loss.** While the draft has changes, opening another row or closing this one changes nothing. It shows the line "Apply or cancel your changes to <skill> first" and moves focus to Apply. No modal.
4. **Saved toast with Undo** (F7).
   - After Apply, the toast reads, for example, "Saved: TypeScript · 4 Strong, 6 years".
   - Undo puts the row back exactly as it was before Apply: level, years, last used, source, confidence, evidence and confirmed.
   - It uses a new scope-first `Learners.revert_profile_skill(scope, %ProfileSkill{} = before)`, which updates the learner's own row by skill id and never touches another learner's row. `Undo` gets a `{:revert_profile, row}` action.
5. **The level control** (F6, F5).
   - A `radiogroup` of five real radio inputs labelled "1 Novice" to "5 Expert", drawn as five stops on the family line above five labelled options (comp).
   - Arrow keys move the draft only.
   - Hover or focus on an option previews its rubric line. The chosen level's rubric line (`Rubric`) sits beside the control.
   - The full rubric ("What the levels mean") stays available from the table foot, untinted: white with hairlines.
6. **Years and last used** (F27).
   - Years: a number input, 0 to 80, step 0.5, written one way everywhere: whole numbers without ".0", halves as "1.5", in the cell and in the input.
   - Last used: a month input (`type="month"`), stored as the first of that month.
   - While the draft differs, "was <saved value>" shows beside the Years label (comp).
7. **Years and level suggestion** (F8).
   - `level_rubric.json` gains a numeric `min_years` per level: 0, 1, 2, 4, 7. `Rubric.level_for_years/1` maps years to a level from that one source.
   - When the draft's years map to a level two or more away from the chosen one, the editor shows "<years> years usually reads as <n> · <Name>." with a "Use <n> · <Name>" button. The button sets the draft level; it does not save.
   - One level apart shows nothing, because the rubric's note says depth and recency count too. Empty years show nothing.
   - A level never changes silently.
   - A saved row whose years and level are two or more apart shows a small amber mark in its Years cell, whose accessible text names the suggestion.
8. **Row meters** (F33).
   - Rows use a new shared `<.level_line>` in `lib/switchback_web/components/level_line.ex`. It draws five stops on a line in the skill family's colour, filled to the level, with "4 · Strong" beside it.
   - An estimate's line is dashed with hollow stops, plus the word "Estimate" in amber.
   - Family head rows carry a filled family badge (comp).
   - TASK-112 and TASK-113 reuse the component. Leave `meter_cell/3` in `core_components.ex` for them to retire.
9. **Add with a level** (F10).
   - Picking a search result opens a small add line with the same level control.
   - Add stays disabled until a level is chosen, and shows a visible reason ("Pick a level first").
   - The skill is saved at that level, confirmed. Years are optional.
10. **Empty profile** (F21). With 0 skills, the chapter's field reads "First: add a skill", and the add-skill search is open and focused. "Enough to start" goes.
11. **One primary** (F31).
    - "Continue to Goal & gap" (`#to-goal`) is the one red primary.
    - With estimates and the coach on, "Check my levels with the coach" (`#check-levels`) is a white secondary button beside it.
    - Every estimate row shows its own Confirm, coach on or off.
    - D18's last sentence and README line 92 change in place to say so.
    - The `marks.ribbon == :progress` branch, where `today_link` replaces the field, stays as it is. TASK-113 removes it (F36).
12. **Keyboard** (F38).
    - The rows are one tab stop with a roving `tabindex`. Up and Down move between rows (Home and End go to the ends), and Enter or Space opens the editor with focus on the checked level radio.
    - Inside the editor, normal tab order applies. Escape cancels and returns focus to the row.
    - Build it as a colocated hook, following the `.RouteRows` pattern.
13. **Below 760 px** (F24). Rows stack as in `transit-line-390.png`: icon, name and the level line, then source, years and last used on one quiet line. The editor stacks its parts. There is no sideways scroll at 390.

## Group 17 follow-ups (from nazgul/reviews/GROUP-17/consolidated-feedback.md; do these in this task)
- [ ] A by-hand save gives no status announcement today. The Saved toast must be announced politely: a `role="status"` live region that exists before its text changes. The Undo action must stay reachable by keyboard.

## Acceptance Criteria
- [ ] **The editor.** The open row and its editor are one container. The level control is five labelled radios with the chosen level's rubric line. Years and Last used sit beside them, with Unsaved changes, Cancel and Apply.
- [ ] **Nothing saved before Apply.** Change events leave the database unchanged.
  - Apply saves level, years and last used, confirmed, and shows the Saved toast.
  - Undo restores the earlier row, including an estimate's source and unconfirmed state.
  - Cancel and Escape discard.
- [ ] **No silent loss.** With unsaved changes, opening another row keeps the draft and says "Apply or cancel …".
- [ ] **The suggestion.**
  - Years 0 with level 4 shows "0 years usually reads as 1 · Novice." and "Use 1 · Novice", which sets the draft level without saving.
  - Years 3 with level 4 shows nothing.
- [ ] **Add.** Add is disabled until a level is chosen. The new row is saved at that level, confirmed.
- [ ] **Empty profile.** With 0 skills, the first step is "First: add a skill", with the search open and focused.
- [ ] **One primary.** `#to-goal` is the red primary on Skill profile. Every estimate row has Confirm with the coach on and with it off.
- [ ] **Meters.** Rows show the five-stop family line. Estimates show dashed and hollow, with the word. No hatching remains on Skill profile.
- [ ] **Keyboard.** One tab stop for the rows. Arrows move, Enter opens, Escape cancels and returns focus.
- [ ] **Mobile.** At 390 x 844, Skill profile does not scroll sideways.
- [ ] **Tests.** Under standing rule 13, one per behaviour, selected by ids, in TDD order:
  - `profile_live_test.exs`:
    - draft then Apply, and Undo;
    - Cancel;
    - the draft guard;
    - the suggestion (both cases in one test);
    - Add needs a level;
    - the empty first step;
    - Confirm on every estimate row with the coach on.

    The old autosave, "Check my levels is the one primary" and `update_row` error tests are rewritten for the new rule, not kept beside it.
  - A Learners test: `revert_profile_skill/2` restores every field and refuses another learner's row (scoping).
  - A Rubric test: `level_for_years/1` at its bounds (0, 0.9, 1, 3.9, 4, 7, 80).
  - E2E:
    - `keyboard_test.exs` gains a Skill profile row walk (E3's pattern);
    - `layout_test.exs` gains a 390 x 844 no-sideways-scroll check for Skill profile, and its three "detail row spans the table" tests are replaced, because the editor is no longer a separate row.
- [ ] **Docs.** D18 and README line 92 now say every estimate row has Confirm. D18 stays one line. `.worklog/README.md` stays at 196. The commit that carries this out ends with `Decision: D18` on the last line, after the co-author line.
- [ ] **Owner list.** One line in `docs/owner-todo.md`: try the editor, Apply, Undo and the suggestion on Skill profile at 1440 and at 390.
- [ ] **Checks.**
  - `mix precommit` passes.
  - `mix test --only e2e test/e2e/keyboard_test.exs test/e2e/layout_test.exs` passes.
  - `profile_live.ex` stays under about 500 lines.
  - Comments are one line, and only where the why is not obvious.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
- **Structure.** Families stay one streamed `tbody` each. The open row and its editor are two `tr`s drawn as one box: 1.5 px anthracite outline, white, rounded, `--shadow-lift` (unlayered CSS on `#skills-table`). Only the open row renders the editor; a closed row's hidden detail row keeps only its evidence line.
- **New modules:** `ProfileEditor` (draft struct, param parsing, suggestion, years format, toast text, add-line form), `SkillEditor` (`skill_editor/1`, `level_choice/1`), `LevelLine` (`level_line/1`, `family_fill/1`). `meter_cell/3` is untouched for TASK-112/113.
- **Domain:** `min_years` 0, 1, 2, 4, 7 in `level_rubric.json`; `Rubric.level_for_years/1`; scope-first `Learners.revert_profile_skill/2` (refuses a row whose `learner_id` is not the scope's, finds the scope's own row by skill id); `Undo` gains `{:revert_profile, row}`.
- **Status announcement (Group 17 follow-up):** a persistent visually hidden `#profile-status` (`role="status"`) holds the Saved text; Undo stays a real button in the toast.
- **Line budget:** `profile_live.ex` is 500 lines (the row-entry builder moved to `ProfileComponents.row_entry/2`).
- **Owner feedback (coordinator notes):** family-colour lines at the comp's saturation, dashed hollow estimates with the word, filled family badges, the editor's line in the family colour; evidence shows at the top of the open box above the level control; Remove stays in the editor (quiet, with its Undo); every estimate row keeps Confirm.
- **Left as is, logged in `docs/agent-decisions.md`:** the shared toast stays white at the bottom left (its markup is in `core_components.ex`, out of scope; TASK-114); the card head with its tools stays above the table; the progress-state continue field stays for TASK-113 (F36).

## Implementation Log
- Wrote the Rubric and `revert_profile_skill/2` tests first and saw both fail (undefined functions), then implemented. Rewrote the profile LiveView tests for the draft rule, then built the editor, the level line, the add line, the chapter and the keyboard hook.
- `mix precommit`: 972 passed (17 doctests, 20 properties, 935 tests), 55 excluded; credo clean; compile with warnings as errors clean.
- `mix test --only e2e`: 31 passed (the whole e2e suite, including `keyboard_test.exs` and `layout_test.exs`: 16 passed).
- `impeccable detect --json` on `skill_editor.ex`, `level_line.ex`, `profile_components.ex`, `profile_live.ex` and `app.css`: `[]` (0 findings).
- Screenshots at 1440x900 and 390x844 on a throwaway learner in the worktree's own dev database (server on :4010, PID 30742, stopped by that PID). Neither width scrolls sideways (scrollWidth equals clientWidth at both).

Coordinator notes:
- **Base SHA.** At claim, set it to TASK-110's merge commit on the feature branch.
- **New files.** The three new modules are listed by exact path. Anything else is added to `Files modified` by the coordinator with the Edit tool before the first write, and logged.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. E2E files need a hand capture at the base, run with `mix test --only e2e`. Never pad a test to satisfy the check.

## Commits
b3dc03ba55968ba0cb900fdfd2ab0c7f955cf61f
647246539da53f8f415c03225bd150e762eb2f03
b353116c27c54668fb16e5ef2bf7ca24040afa7c
fe1915c4dcd5d1aabf6464478f52a26531247b45
36046b49c8982a719a18f84193cc4de06089d4b0
fbd340e9891da64188b7b2b33c257d797564e095

## GROUP-18 cycle-2 rework (2026-12-08)
- **Required fix.** Three fields still drew the 1.4:1 hairline: Start's GitHub field (`.way .in` in app.css), `#resume-url-field` (layouts.ex) and `#agent-token-field` (agent_connect.ex). All three now draw `line-control`, read-only ones included; the reason is logged in agent-decisions.
- **The guard.** design_system_test now reads every `<input>`, `<select>`, `<textarea>` and `<.input>` tag, skipping non-text types. It follows each tag's class helpers and app.css class rules, and requires at least 20 fields.
  - On the code before the fix it named exactly those three fields. red-run.sh confirmed it RED at the task base.
- **Results.** Precommit passes at 1112. The commit is 36046b4, merged at fbd340e. The retry count is 2/3; the review-gate could not write it.

## GROUP-18 rework (2026-12-08)
- **Required fix 7.** Text field edges measured about 1.4:1, failing WCAG 1.4.11.
- **The fix.** A new `line-control` token, oklch(0.60 0.006 256), measures 3.95:1 on white and 3.21:1 on the coach grey. All ten field classes draw it, including those in goal_chooser, coach_components, gap, path, skill_search and core, which were added to this task's scope for the fix. DESIGN.md and the sidecar record it.
- **The guard.** design_system_test checks the contrast and that every field uses the token. It failed at the base (RED by red-run.sh).
- **Results.** Precommit passes at 1109. The rework commit is b353116, merged at fe1915c.

## Merge Evidence
- Merged `--no-ff` at c9ec907. The merged tree is identical to 6472465, so the worktree results stand:
  - `mix precommit`: 972 passed (17 doctests, 20 properties, 935 tests), 55 excluded, credo clean.
  - `mix test --only e2e`: 31 passed.
  - The detector found nothing on the changed UI files.
- The coordinator checked:
  - every file is in scope;
  - the author email and the blank line after each subject;
  - `Decision: D18` is the last line of 6472465;
  - there is no migration;
  - the work log is 196 lines.
- **Left for later tasks:** the comp's dark toast (`core_components.ex`, out of scope).

## Coordinator's hand capture at base
- Made in a scratch detached worktree at 522eac7, with the tip's six test files copied in, deps and `_build/playwright` linked, and `MIX_DEPS_PATH` and `MIX_BUILD_ROOT` set. It has been removed. The red-run.sh entries below come from a run with `--project-root=<task worktree>`.
- **Unit files, `mix test --exit-status 1`:** 18 failures (44 of 62 passed), and every file has at least one.
  - rubric_test: "level_for_years reads the level from the rubric's year bounds, at each edge".
  - profile_skills_test: "revert puts back every field of an earlier row, and only on the scope's own row".
  - import_test: "failure row 13: a rate-limited import shows the reset time and manual entry still works".
  - profile_live_test, 15 failures:
    - the empty profile's first step;
    - the Years and Last used columns;
    - Continue as primary with each estimate's Confirm (coach on);
    - the years suggestion;
    - Cancel;
    - the apply-or-cancel guard;
    - the thin-import notice;
    - an unconfirmed row's Confirm;
    - a picked skill waits for its level;
    - a refused Apply;
    - search picks the first match;
    - draft, Apply and Undo;
    - the five labelled radios;
    - non-numeric ids;
    - focus after Confirm and Remove.
- **e2e, `mix test --only e2e` on keyboard_test and layout_test:** 8 failures (8 of 16 passed).
  - E3: "on Skill profile the rows are one tab stop…" (`#skill-rows [data-row-button][tabindex='0']` not found).
  - "at 390 Skill profile does not scroll sideways, with a row's editor open".
  - The three "the open row and its editor are one bordered box…" checks.
  - The three focus-ring checks (`#confirm-row-1` not found).
  - red-run.sh can't run e2e files, so the IMPLEMENTED move uses the owner's standing one-move gate switch for these two files.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/learners/profile_skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 522eac705221dceb8c7a87c050adc157276e6df5
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/profile_skills_test.exs test/switchback/skills/rubric_test.exs test/switchback_web/live/import_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `522eac705221dceb8c7a87c050adc157276e6df5`; 6 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-07T15:01:40Z
- red-run: test/switchback/skills/rubric_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 522eac705221dceb8c7a87c050adc157276e6df5
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/profile_skills_test.exs test/switchback/skills/rubric_test.exs test/switchback_web/live/import_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `522eac705221dceb8c7a87c050adc157276e6df5`; 6 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-07T15:01:40Z
- red-run: test/switchback_web/live/import_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 522eac705221dceb8c7a87c050adc157276e6df5
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/profile_skills_test.exs test/switchback/skills/rubric_test.exs test/switchback_web/live/import_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `522eac705221dceb8c7a87c050adc157276e6df5`; 6 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-07T15:01:40Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 522eac705221dceb8c7a87c050adc157276e6df5
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/profile_skills_test.exs test/switchback/skills/rubric_test.exs test/switchback_web/live/import_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `522eac705221dceb8c7a87c050adc157276e6df5`; 6 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-07T15:01:40Z
- red-run: test/switchback_web/design_system_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 522eac705221dceb8c7a87c050adc157276e6df5
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `522eac705221dceb8c7a87c050adc157276e6df5`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 126s
  - captured-by: scripts/red-run.sh at 2026-12-08T02:10:13Z
<!-- red-run.sh:end -->
