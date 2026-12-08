---
status: DONE
---
# TASK-115: Finish review and DESIGN.md (coordinator-run; closes the direction contract's FINISH line and checks all 38 findings)

## Metadata
- **ID**: TASK-115
- **Group**: 18
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-114
- **Delegates to**: none
- **Files modified**: ["assets/css/app.css", "lib/switchback_web/components/layouts.ex", "lib/switchback_web/components/layouts/root.html.heex", "lib/switchback_web/components/core_components.ex", "lib/switchback_web/components/level_line.ex", "lib/switchback_web/components/skill_editor.ex", "lib/switchback_web/components/profile_components.ex", "lib/switchback_web/components/goal_components.ex", "lib/switchback_web/components/gap_components.ex", "lib/switchback_web/components/route_rows.ex", "lib/switchback_web/components/path_components.ex", "lib/switchback_web/components/schedule_chart.ex", "lib/switchback_web/components/charts.ex", "lib/switchback_web/components/session_components.ex", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/components/plan_components.ex", "lib/switchback_web/live/start_live.ex", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/live/goal_live.ex", "lib/switchback_web/live/gap_live.ex", "lib/switchback_web/live/path_live.ex", "lib/switchback_web/live/progress_live.ex", "lib/switchback_web/live/coach_live.ex", "DESIGN.md", ".impeccable/design.json", "docs/design/README.md", "docs/design/transit-line.png", "docs/design/transit-line-390.png", ".claude/agents/generated/designer.md", ".claude/agents/generated/a11y-reviewer.md", ".claude/agents/generated/dependency-reviewer.md", ".claude/agents/generated/performance-reviewer.md", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md", "test/switchback_web/live/*_test.exs", "test/switchback_web/components/*_test.exs", "test/e2e/*_test.exs", "lib/switchback_web/components/goal_chooser.ex", "lib/switchback_web/components/skill_search.ex", "lib/switchback_web/format.ex", "lib/switchback_web/progress_view.ex", "lib/switchback/planning/layout.ex", "lib/switchback/paths.ex", "lib/switchback/skills.ex", "lib/switchback_web/profile_editor.ex", ".impeccable/surfaces/lib-switchback-web.md", "lib/switchback_web/components/distance_badge.ex", "lib/switchback/planning/gap.ex", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "test/switchback_web/*_test.exs"]
- **Wave**: 74
- **Traces to**: the direction contract `.impeccable/surfaces/lib-switchback-web.md`, its FINISH line ("unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"); impeccable `reference/new-work.md` (finish review, correction round, documenter); the critique's 38 findings; work log D12
- **Retry count**: 1/3
- **Created at**: 2026-12-07T13:30:23Z
- **Claimed at**: 2026-12-07T23:53:33Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: b042b0a603ab2e1aceba1787a258013b7df319f1
- **Decision**: D12, completed in place (no new D number). The commit that carries this out ends with `Decision: D12`.
- **UI task**: yes (fix batch across the stage screens; Group 18 rules in TASK-110's manifest apply)
- **Source**: manual (via /nazgul:task add)

## Description
EXECUTOR NOTE: coordinator-run. This task spawns the shipped `impeccable-finish-reviewer` and `impeccable-documenter` agents, which needs the Agent tool. Implementer agents do not have it. An implementer dispatched to this task hands it back to the coordinator. The coordinator may dispatch the fix batch itself to an implementer, with this task's file list.

Close the build the way the direction contract demands:
1. Capture the first viewport of every stage screen at 1440 x 900 and at 390 x 844 into `.impeccable/review/`.
2. Run impeccable's finish review against the contract and the comp.
3. Fix what it finds in one batch, then recapture and take the verdict.
4. Rewrite DESIGN.md from the built world with the impeccable documenter (refresh).
5. Update the `docs/design` references, and complete D12 in the work log.
6. Check that all 38 critique findings are closed.

## Facts
- **The build is code-led** (contract: the comp is the "code-led critique reference"). Image generation existed for the direction round. No `comp-diff` and no build-phase gates apply.
  - The review compares the captures with the comp as the critique reference, and audits the contract's FIRST VIEWPORT and its signature (the five-stop level lines; Path's route line with stations and interchanges) in behaviour.
- **CLI.** The impeccable command is `/Users/user/.claude-hack/skills/impeccable/scripts/impeccable`. `first-viewport <url> --thesis <selector> --action <selector> [--viewport WxH ...] [--capture <dir>]` writes the captures and checks the fold, gaps and a dead action. It has no option to carry a session cookie.
- **Signing in.** Every stage screen needs a signed-in learner. `/resume?token=…` signs in and redirects to `/`. The repo's Playwright is in `_build/playwright`, as used by `test/support/e2e_case.ex`.
- **Gitignored outputs.** `.impeccable/review/`, `.impeccable/mocks/` and `.impeccable/critique/` are gitignored. `.impeccable/design.json` is not, so it is tracked once written.
- **The documenter's reference** is `/Users/user/.claude-hack/skills/impeccable/reference/document.md`. The owner chose **refresh** for the existing DESIGN.md (832 lines, the book look).
- **The current DESIGN.md:**
  - "Clean and readable" rule 2 names Geist;
  - rule 3 forbids lines between items;
  - rule 4 names the plum continue field;
  - sections 5 (coach failure states), 6 (empty, loading, errors) and 3.29 (error hierarchy) are non-visual and still true.
- **Shipping rasters.** `priv/static/favicon.ico` is the generator's. Everything else shipped is SVG or woff2.
- **Work log.** `.worklog/README.md` has 196 lines, and the gate fails at 200. TASK-110 rewrote D12's Choice.
- **Stale agent definitions.** These still name the book look, plum OKLCH values or Geist:
  - `.claude/agents/generated/designer.md` (lines 4, 47, 56, 57, 75, 77);
  - `a11y-reviewer.md` (lines 61, 64);
  - `dependency-reviewer.md` (line 79);
  - `performance-reviewer.md` (line 64).
- **CLAUDE.md** still says the revised `docs/design/learning-path.html` is the look. It is the owner's file, so the agent does not edit it.

## Steps (decided at planning)
1. **Preconditions.**
   - TASK-110 to TASK-114 are merged and the full suite passes.
   - `mix dev` serves the tip on localhost:4000. Restart it so the seeds add TASK-113's overlay edges.
2. **A throwaway learner with realistic data**, to show every state:
   - 8 to 10 skills across languages, frameworks and tools, built through the UI;
   - two or three estimate rows written through `Learners` from a scratchpad `mix run` script, never committed, because rows typed by hand are confirmed;
   - the goal "Frontend engineer · React";
   - a path.

   Capture Progress on day one, and once more after one logged session. Use no real personal data. Delete the learner afterwards, as the critique did.
3. **Captures.** Take the first viewport of Start, Skill profile, Goal, Gap analysis, Learning path and Progress check, at 1440 x 900 and 390 x 844, into `.impeccable/review/<screen>/`.
   - Use `first-viewport` where it can reach the page.
   - For signed-in pages, use a scratchpad Playwright script, run with the repo's Playwright, that opens the resume link once and captures each screen. The script also runs the fold checks: the stage heading and the red primary inside the first viewport, and nothing clipped. Never commit the script or the token.
   - Add one pass at 1440 driving the states:
     - Skill profile's editor open, with Unsaved changes and the suggestion;
     - the Saved toast with Undo;
     - Path with a step open;
     - the coach On and Off (TASK-117's switch replaced the fold);
     - AI off.
4. **Finish review.**
   - Spawn `impeccable-finish-reviewer` fresh, with no forked history. Give it:
     - the owner's request (Apply and Cancel, an editable level, Expert reachable from the coach, the coach asks for the stack, all 38 findings fixed);
     - the direction contract;
     - the comp paths (`.impeccable/mocks/decision/transit-line.png`, `transit-line-390.png` and `transit-line.html`), named as the code-led critique reference;
     - the capture paths;
     - the critique file;
     - the craft-floor path;
     - `PRODUCT.md`;
     - the artifact path `lib/switchback_web`;
     - one line: "code-led build; image generation existed; no comp-diff".
   - Check that the return carries its five contract sections. On an empty return, respawn once.
5. **One correction round** (unattended).
   - On **fix**, apply the material fixes in one batch, in this task's files. Recapture the same viewports to the same paths, and send them back to the same reviewer for the verdict pass.
   - On **rebuild**, rebuild the named regions, then take a fresh full review.
   - On **recapture**, recapture and review again.
   - On **ship**, go on.
   - The review after the one correction round is final. Write what it leaves open in `docs/owner-todo.md`, and do not start a second round.
   - `mix precommit` and the touched e2e files pass after the batch.
6. **Documenter.**
   - Spawn `impeccable-documenter` in the same message as the verdict request, with:
     - the project root;
     - the artifact path;
     - the direction contract;
     - `PRODUCT.md`;
     - the `document.md` path;
     - the write boundary: `DESIGN.md` and `.impeccable/design.json`;
     - the choice: **refresh**.
   - If the verdict pass leads to more edits, spawn it again after they land.
   - Verify the result:
     - DESIGN.md carries tokens and `.impeccable/design.json` exists;
     - the "Clean and readable" rules now say Source Sans 3 (rule 2), the one owner-approved line, Path's route line (rule 3), and the signal-red primary with Start's three equal anthracite buttons (rule 4);
     - sections 5, 6 and 3.29 stay true;
     - neither file holds a home-folder path, an email or a token.
7. **`docs/design` references.**
   - `docs/design/README.md` gets a new top section, "Transit line (2026-12-07)": the owner's choice, the contract path, DESIGN.md as the source, and the book-look pages (`learning-path.html`, `screens.html`, `states.html` and their PNGs) marked as superseded history. `gap-route-rows.png` stays the layout benchmark of standing rule 12.
   - Copy the approved comp to `docs/design/transit-line.png` and `docs/design/transit-line-390.png`, with a provenance line for each: a hand-built HTML mockup captured in headless Chromium at 1440 x 900 and 390 x 844 on 2026-12-07, a critique reference and not a spec.
   - List every shipping raster with its provenance. Today that is only `priv/static/favicon.ico`, the Phoenix generator's.
8. **Agent definitions.** Rewrite the stale look lines in `designer.md`, `a11y-reviewer.md`, `dependency-reviewer.md` and `performance-reviewer.md` to point at the refreshed DESIGN.md: Source Sans 3 and its licence, the Transit line palette by role. Change nothing else in them.
9. **The 38 findings.** In the implementation notes, list F1 to F38, each with the task that closed it and its evidence: a test name, a capture path or the reviewer's line. The findings are F9, F11 to F14 and F23 (Group 17) and the rest (Group 18). Anything not closed goes to `docs/owner-todo.md` with the reason.
10. **Work log.** Complete D12 in place, with no new line:
    - Context: the owner rejected the built book look on 2026-12-07, and the critique scored 22/40 with 38 findings;
    - Options: three directions;
    - Why: colour only where it carries meaning, real elevation, one editor with Apply;
    - Agent's role: the critique, three directions side by side, the build across TASK-110 to TASK-115, and the finish review's verdict;
    - Commits: add TASK-110's first commit.

    `.worklog/README.md` stays under 200 lines. The commit ends with `Decision: D12` on the last line, after the co-author line.
11. **Owner list.** `docs/owner-todo.md` gets these lines:
    - look at each stage at 1440 and at 390 (the captures are in `.impeccable/review/`);
    - CLAUDE.md still names `docs/design/learning-path.html` as the look; the owner may point it at DESIGN.md;
    - the verdict's open items, if any.

## TASK-110 leftovers (do these in this task)
- [ ] Start's "How it goes" copy still says "Goal and Gap analysis". The stage tabs now read "Skill profile", "Goal & gap", "Learning path" and "Progress check", so make Start's steps use the same names (`start_live.ex`).
- [ ] Final sweep: `grep -rn "_340\|oklch([^)]* 340" lib assets` returns nothing.

## Comp audit items for the fix batch (2026-12-07)
Comp references are lines in `.impeccable/mocks/decision/transit-line.html`.
- [ ] **The suggestion's trigger** (comp 631 against TASK-111:111):
  - The comp shows "Use 1 · Novice" when years are 0 and the level is above 1. The build shows a suggestion only when years and level are two or more levels apart, so 0 years at level 2 shows nothing.
  - Make 0 years with any level above 1 show the suggestion, and keep the two-levels-apart rule for every other case.
  - Test the 0-years-at-level-2 case.
- [ ] **Last used** (comp 487 against TASK-111:106): `type="month"` has no picker in desktop Safari and falls back to a plain box expecting `2026-04`.
  - Replace it with a control that works in every browser, such as a month select and a year select, or a text field that accepts "Apr 2026".
  - It is still stored as the first of the month.
- [ ] **Editor actions below 760 px** (comp 373-377): Cancel and Apply share the full width at 44 px, and "Unsaved changes" sits on its own line (`skill_editor.ex` about 135 and 262).
- [ ] **Rubric line announcement** (comp 478 uses `aria-live="polite"`; TASK-111 uses `aria-describedby`): check with the a11y reviewer which announces a level change better, and settle on one.
- [ ] Remove TASK-111's `!h-10 !px-4 !text-base` overrides in `profile_components.ex` once TASK-112 has made the shared button 40 px.
- [ ] **Departures from the comp that were chosen on purpose.** Record them in DESIGN.md so they read as intended:
  - the "Skill profile" heading (the comp says "Your skills");
  - real skill icons in place of monograms;
  - Confirm on every estimate row;
  - `font-display: swap`;
  - the "AI coach" label above the coach's bubble;
  - the narrow-screen coach is a drawer (owner, 2026-12-07).

## Known differences from the approved mockups (coordinator, 2026-12-08; check each in the finish review)
The coordinator compared each restyle with the approved shots in `.impeccable/mocks/screens/shots/`. The items below are left for this task's correction round. Fix each one, or log why it stays.
- **Goal** (TASK-112):
  - The distance badge is the existing bars-and-text badge ("Far · x1.25 hours"), not the mockup's outlined pill with signal bars.
  - The goal skills table keeps separate "You have" and "Target" columns. The mockup merges them as "Have → need", with the line solid up to the level held.
  - The lede lacks the "you have N at the level, X is part-way, N are new" counts.
  - The mockup's "(was 4)" beside a drafted level is missing.
  - At 390 px the table scrolls sideways instead of stacking rows.
  - `goal_chooser.ex` is 732 lines.
- **Gap** (TASK-113 chunk A):
  - The route table has six columns plus a remove ×. The mockup has four: Time with "saved N h" under it, and a chevron that opens the row. Its "after X" line already says what Needs first says.
  - The have-level and helper "Estimate" chips are missing, because the layout row lacks the profile's estimate flag.
  - The card key lists all five families plus "dashed". The mockup lists the families in use, plus part-way, shortened by what you know, and saved by what you know.
  - At 390 px, the stacked rows print empty "Needs first —" and "Saves —" lines.
  - Rows stack at a 900 px container width, not 760 px. That is deliberate: seven columns need about 900 px with the coach open.
- **Path** (TASK-113 chunks B to C2):
  - No "Estimate" tag on the have level, and no "session 3 of 9" on today's step.
  - The column header reads "Level", not "Have → need". The level cell is 96 px, not 72.
  - The Time row shows the estimate's reason line, not the mockup's worked sum.
  - A "Pinned: X · Clear" line shows inside the route card when a step is open. The mockup has none.
  - The Today tag on the Progress tab is untuned beside the label at 390.
- **Progress** (TASK-114 chunk A):
  - "What it covers" reads only "From level H to T.", because the data has no per-skill prose. The mockup names what the level covers.
  - No Estimate tag on the Time row.
  - On day one, the lede wraps at about 440 px at 1440, while the mockup's runs one line.
  - The early-completion question does not name the new finish date.
  - Progress rows carry no interchange ring and no "Shortened by what you know" key.
  - At 390, the facts labels sit beside their values rather than above them.

## Acceptance Criteria
- [ ] **Captures.** First-viewport captures exist for Start, Skill profile, Goal, Gap analysis, Learning path and Progress check at 1440 x 900 and 390 x 844 under `.impeccable/review/`, plus the states pass. These stay local.
- [ ] **Review.** A fresh finish review ran, its disposition was acted on in at most one correction round, and its verdict is recorded in the implementation notes.
- [ ] **DESIGN.md.**
  - DESIGN.md is rewritten from the built world (refresh), and `.impeccable/design.json` exists.
  - Both are token-bearing, and both are free of home-folder paths, emails and tokens.
  - DESIGN.md's rules match what shipped.
- [ ] **References.** `docs/design/README.md` names the Transit line as the look, carries the comp copies with their provenance, and lists every shipping raster with its provenance.
- [ ] **Agent definitions.** The stale look lines in the four files are updated.
- [ ] **All 38 findings.** Each is listed with the task that closed it and its evidence. Open ones, if any, are in `docs/owner-todo.md`.
- [ ] **Work log.** D12 is complete, and `.worklog/README.md` is under 200 lines. The commit ends with `Decision: D12`.
- [ ] **Checks.**
  - `mix precommit` passes, and every e2e file the fix batch touches passes with `mix test --only e2e <file>`.
  - Comments are one line, and only where the why is not obvious.
  - Commits are in the repo's style, with pushes held.
  - The surface brief's FINISH line is discharged: the review, the verdict, DESIGN.md, and raster provenance.

## Implementation Notes
Fix chunk 1 (Skill profile, skill editor, Start), commit 6c80e4c:
- `ProfileEditor.suggest/2` also suggests Novice at 0 years above level 1.
- Last used is a month and a year select (`last-used-<id>`, `last-used-year-<id>`); both blank clears, one chosen fills the other; stored as the first of the month. No future-date rule was added.
- A polite `sr-only` live region `rubric-live-<id>` holds the chosen level's line; `aria-describedby` stays on the level group.
- At 760 px and below Cancel and Apply are `flex-1 h-11`, Remove is full width `h-11`.
- TASK-111's `!h-10 !px-4 !text-base` overrides are gone; Start says "Goal & gap".
- Six red tests failed at base b042b0a and pass now. precommit: 1073 passed. The e2e files touching the editor or profile: 27 passed.

Fix chunk 2 (Goal), commit 2836888:
- New `distance_pill/1` in core_components.ex replaces the badge in Goal's lede and the shell bar; the multiplier is `sr-only` text. `distance_badge.ex` is untouched (not in the file list) and still serves the chooser tiles.
- One "Have → need" column with `level_meter` and "N · Name (was M)" for a drafted target; sub lines "new to you", "you have N, at target", "you have N, part-way".
- Lede counts from the saved targets, with `data-at`, `data-part`, `data-new`; rows stack below 760 px.
- `goal_chooser.ex` untouched (732 lines). Not done: the card key still lists all five families, not the mock's families in use plus "Dashed".
- Base b042b0a: three goal_live_test cases and the new layout_test Goal case fail; the layout case fails on the missing meter selector. precommit 1075 passed; e2e 40 passed.

Fix chunk 3 (Gap, Goal leftovers), commits 2103016, 56715c1, 54e8f76, e582f5c, 012c55a:
- `Layout.build/3` flags `estimate?` (with a source) on rows, helpers and skipped skills; `Layout.estimates/1` lists the levels the plan uses. Gap's lede note counts those, names three at most, and says "GitHub" only when all came from GitHub.
- Route table: Step, Have to need (Estimate chip), Helped by what you know (helper chip), Time with "saved N h", and a chevron that opens a detail row (Needs first, check detail when pinned, Remove). Heading "Steps to learn N"; key by families in use, Part-way, Shortened, Saved. Rows stack below 900 px with no empty labels.
- Goal: key by families in use plus Dashed; the lede names the home stack (`#goal-home`); `DistanceBadge.badge/1` is the one pill (light, dark, tile), `distance_pill/1` removed.
- Not done: no per-skill "check this skill" button (no such event); no "far stack" sub line. Goal and Gap do not share lede counting.
- Rule changes in tests: the old `saves-`, `needs-first` column and "N of your levels" note assertions, the "Your route" heading, and the E8 e2e clicks (now open the row before Remove).
- Base b042b0a: 20 cases fail across layout_test (3), family_key_test (1), distance_badge_test (2), route_rows_test (5), gap_live_test (4), goal_live_test (5, two new plus three from chunk 2); the motion_and_theme e2e fails 2. precommit 1090 passed; e2e 40 passed.

Fix chunk 4 (Path, Progress, ledes):
- Path: Estimate chip on the level column, "today, session N of M" on today's step (`#today-tag[data-session][data-of]`), "Have → need" header with a 72 px meter, the Time row as the worked sum (`data-zero`, `data-saved`, `data-net`) with the chip, no "Pinned" line (the chevron and Escape unpin). Gap's total reads "In all, N steps".
- Progress: "What it covers" uses the level rubric (no per-skill prose exists), Estimate chip on the Time row, interchange rings and key entry on the done-against-planned rows, the early question names the new finish through `Paths.preview_completion/2`, facts stack below 560 px. The Today tab tag sits in the tab's top-right corner at 390.
- All stage ledes are `max-w-[66ch]`. DESIGN.md still says 54ch.
- Rule changes in tests: the Path sub-line test skips today's step; the `#today-tag` text check reads lower-case "today"; the two `#pin-line` assertions in connected_views_test became `#step-detail-*` checks.
- Base b042b0a hand-run: 21 of 133 cases fail across path_live_test (7), progress_live_test (4), charts_test (1), paths_test (2), connected_views_test (1) and route_rows_test (6, five from chunk 3 and one new). precommit 1103 passed; e2e 40 passed.

Finish review and correction batch (2026-12-08):
- **Review 1** (impeccable-finish-reviewer): disposition fix. Its seven material fixes are the batch items below, plus the persistence line; it also left a ceiling note on Start.
- **Fix 7.** The coordinator added the "Build reference" line to the surface brief, commit 18e2af2.
- **The batch**, commits 8215cd9, bbc3b1f, 55aeed5, b3e8a1b, 352d4b9, 1347369, c225b49:
  - Path keeps its family colours with a step open; the dimming lowers contrast only on text.
  - `goal_gap_switch/1` (`#goal-gap-switch`) is above Goal's and Gap's headings.
  - Gap's tools are right-aligned in the legend row.
  - The open editor's frame is one outline drawn from the detail cell; its offset is tied to the row's h-12.
  - The ledes have no stray spaces; a number and its unit are joined by a no-break space through `tween/1` and ` `.
  - Zero-hour bar segments are not drawn.
  - Start's "How it goes" is a line of four neutral stations.
  - The continue field's line is balanced.
- **Rule changes in tests:** the unit assertions in path_live_test, progress_live_test, route_rows_test and gap_live_test now expect the no-break space.
- **Base b042b0a hand-run:**
  - Unit tests: 41 of 210 cases fail across gap_live_test, goal_live_test, path_live_test, start_live_test, route_rows_test and progress_live_test. The new ones are the switch on Goal and on Gap, the hours bar, the Gap and Path lede punctuation, and Start's stations; the rest come from the earlier chunks and the unit rule.
  - test/e2e/layout_test: 5 of 17 fail. They are the three editor-frame cases, the kept family colours, and chunk 2's Goal case at 390.
- **Results:** precommit 1108 passed; e2e 41 passed; the layout e2e passes 17 of 17 after c225b49.
- **Verdict** (fresh impeccable-finish-reviewer): disposition **ship**. All seven fixes and the Start item are resolved, with no material regressions. It noted the editor frame's fixed 48 px offset, which c225b49 tied to h-12, and called Gap's "Next:" wrap not material; it is balanced anyway.
- **Not reviewed:** the coach's On state, because no key was set (owner-todo).

The critique's 38 findings (2026-12-07). The closing task and the evidence for each; the captures are under `.impeccable/review/`, from 2026-12-08:

| ID | Closed by | Evidence |
|---|---|---|
| F1 | TASK-110 | design_system_test "no plum hue is left in the theme, and signal red is used only by the primary button, the current tab and the you-are-here marks" |
| F2 | TASK-110 | White cards on the grey ground with shadows; the verdict samples the ground at (241,242,244) on every screen |
| F3 | TASK-111, TASK-115 | e2e layout_test "the open row and its editor are one bordered box the width of the table…" (three cases) |
| F4 | TASK-113, TASK-115 | `states/path-step-open.png`; verdict fix 1 |
| F5 | TASK-111 | profile_live_test "the level is five labelled radios with the chosen level's rubric line"; `states/profile-editor-unsaved.png` |
| F6 | TASK-111 | the same test; the 1 Novice to 5 Expert pills in `states/profile-editor-unsaved.png` |
| F7 | TASK-111 | profile_live_test "changes stay a draft until Apply, which saves them confirmed; Undo puts the estimate back" and "Cancel drops the draft and closes the editor"; `states/profile-saved-toast.png` |
| F8 | TASK-111, TASK-115 | profile_live_test "years far from the level suggest a level, which only moves the draft" and "0 years at level 2 suggests Novice…" |
| F9 | TASK-109 | profile_live_test "a picked skill waits for its level: Add is disabled until one is chosen, then saves it confirmed" |
| F10 | TASK-111 | the same test |
| F11 | TASK-107 | goal_live_test "a role offers only its own stacks, the recommended one first and the rest behind Other stacks" |
| F12 | TASK-107 | tools_test "set_goal with a role and no stack asks for one and keeps the old goal" |
| F13 | TASK-108 | coach_live_test "a years question shows one reply per rubric line with its level, and sends the reply alone" |
| F14 | TASK-109, TASK-113, TASK-115 | route_rows_test "a row has the mock's four columns and a chevron that opens its detail"; `gap/1440x900.png` |
| F15 | TASK-113 | transfer teal in the ledes and the columns: `gap/1440x900.png`, `path/1440x900.png` |
| F16 | TASK-113 | charts_test "a step's badge says done, part-way or to learn, and marks today's step" |
| F17 | TASK-114 | coach_live_test "a fresh load opens with the page's starters and its own empty line" |
| F18 | TASK-110, TASK-114 | e2e motion_and_theme_test E8 cases: count to the server's value, row fade-in, chapter fade, and their reduced-motion twins |
| F19 | TASK-114 | progress_live_test "day one shows today's session in place of the chart, and the chart follows a logged session" |
| F20 | TASK-112 | goal_live_test "with no goal there is no Change goal toggle, the chooser is open and Choose a goal leads to it" |
| F21 | TASK-111 | profile_live_test "an empty profile's first step is adding a skill, with the search open and focused" |
| F22 | TASK-112 | the F20 test, and "with a goal Change goal starts collapsed and the gap is the next step" |
| F23 | TASK-109 | profile_live_test "a refused Apply keeps the draft and says why beside the field" |
| F24 | TASK-111, TASK-113, TASK-115 | e2e layout_test 390 cases (Goal rows stack); `fold-report.json` shows no sideways scroll on any screen at 390 |
| F25 | TASK-110 | the 390 captures: short labels under the discs |
| F26 | TASK-110 | start_live_test "Start names the four stages as plain text, so no tab leads back to Start" |
| F27 | TASK-111 | `ProfileEditor.format_years/1` feeds the input and the table ("6", not "6.0") |
| F28 | TASK-113 | format_test "a date shows its year only when it is not this year's"; path_live_test, same name |
| F29 | TASK-113 | schedule_chart.ex today's disc is `leading-none` and tabular |
| F30 | TASK-113 | recommended edges put HTML and CSS before React; `path/1440x900.png` shows them at steps 3 and 4 |
| F31 | TASK-111 | profile_live_test "with the coach on, Continue stays the primary beside the coach check, and each estimate row has Confirm" |
| F32 | TASK-110 | layouts_test "sits in the top bar as Your goal with its distance badge and Change goal, and no name or home stack" |
| F33 | TASK-111 | estimate stops are outline-only in `profile/1440x900.png` |
| F34 | TASK-112 | "e.g." placeholders in goal_chooser.ex and skill_search.ex |
| F35 | TASK-110 | layouts_test "Goal & gap is the current tab on its stage, and leads to the gap only once there is a goal" |
| F36 | TASK-113 | profile_live_test "a stage with a path keeps its own next step, and the Progress tab carries Today" |
| F37 | TASK-112 | goal_live_test "step 1 names the home stack and groups the language stacks by distance" and "picking a stack collapses step 1 and offers the recommended role" |
| F38 | TASK-111 | e2e keyboard_test "E3: on Skill profile the rows are one tab stop; arrows walk them, Enter opens the editor, Escape cancels" |

All 38 are closed, so none goes to owner-todo.

Coordinator notes:
- **Base SHA.** At claim, set it to TASK-114's merge commit on the feature branch.
- **Fix batch scope.** The batch may touch only the files listed. If a finding needs another file, add its exact path to `Files modified` with the Edit tool before the first write, and log it.
- **Red runs.** Any test file the fix batch changes for real needs a genuine failing run at the base. Never pad a test to satisfy the check.
- **Group review.** This is Group 18's last task. When it is IMPLEMENTED, one six-reviewer board takes the group diff. Its base is the feature-branch commit before TASK-110's merge. The board's brief says:
  - the look for this group is the Transit line contract and the refreshed DESIGN.md, not `docs/design/learning-path.html`;
  - Path's route line is the owner-approved exception to standing rule 12.

Merge and close (2026-12-08):
- **Last fixes after the verdict.** `station/1` has a `:neutral` kind for Start (2927fa5). DESIGN.md is rewritten by impeccable-documenter, with measured contrast added by the coordinator, and D12 is completed in the same commit (2572cac).
- **Red runs.** red-run.sh confirmed RED over the 13 changed unit test files at b042b0a.
- **Merge.** Merge 3a9aa4d: suite 1108 (`--warnings-as-errors`), e2e 41.
- **Carried to the Group 18 review:** `line-graph` on white measures 2.7:1, under 3:1 for graphics. It draws the unreached level stops, and the level is always written beside them.

## Commits
5ec1baaaf7145ef456f6a1c4cf7fed9e1efcb98e
681c6b141080d2d9b97f90295759a43eb6e41870
6c80e4ce99a8e06b51f49eb817cd3a18ea63ef96
2836888f771b875f80b591ecb645dec575acc170
30f123f19e4f3cacbdad2bba7c3be7e9f0833813
2103016c1719dcd6e17c74e6f18fac141539c8a4
56715c1682d2271e7482e4e5caf8964c47333914
54e8f7682373fce273dbe3e28f581f8d6760324b
e582f5cf3f9917479b927e0845869f01aeaf911f
012c55a533fc2585973c58e83dac29cdc9d6bb6c
2eb72837d968d86e288e1f82342f78a94bbb626d
0ffff6f6b5677340c8afcaa7d3f36c015afbc8e0
f4b2d04eb3d1fbb476ae98a40c6b63af3557921b
de23a7ebef655ed57d700f0452f7e9fefa364948
2c4a98ce89a3dd5009a3afcd86317a3c5a140d57
394a71683097d658b87e8f1365f170a39155cd2a
18e2af2e1334bc76b4e060591b57d610f5e7a16b
8215cd9ca76e517e063390fd6eeeac410e443ceb
bbc3b1f19b17f406712712fc098049452fecca14
55aeed50cb43ce4fa22b43d1bdfcf558faf4ee5b
b3e8a1b1a41fb608b4262f722848beb1629a3860
352d4b9a24cb73619bc45338e395e3e7e81f74ea
13473698d210cca90a1b490cc8228361ac151e6e
c225b4994f6a50cb3d30c917e4ab06940e6b94e1
0489b5527688fc0e4c74b5a0f4a2971d745321ad
2927fa5ccd7e4bf0cd714510a68fc618c7add1d2
2572caca6ae757923ed88b0f6dca7986a1354a08
3a9aa4df4c0f597d9f8feba516c7dc1e9ca2ac3b
c9ea768e29fd02970b6b3e8cea4b25c7d0687ae5
e4ed91a516c226a00a863403ebeae9e62282866b

GROUP-18 rework (2026-12-08):
- **Fix 3.** `ask_early` swallowed a `preview_completion` error. It now shows `@stale` in `#progress-action-error` and reloads; the reason for not using the session error is logged in agent-decisions.
  - The progress_live_test "asking to finish a step that has left the path…" changes the goal in the background. It failed at the base (RED by red-run.sh).
- **Fix 4.** Progress rows no longer fade by opacity. `#progress-table tr[data-lit="off"]` joins the shared connected-views rule, and the name and done bar carry `data-part="name"` and `data-part="fill"`.
  - The layout e2e test "pinning a Progress row dims the others by colour, never opacity" was hand-captured red on the base code (opacity 0.55, name and fill not dimmed) and passes with the fix.
- **Results.** Precommit passes at 1112. After merging all four GROUP-18 reworks (TASK-111, 112, 114, 115), the full e2e suite passes at 42. The rework commit is c9ea768, merged at e4ed91a.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/paths_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
- red-run: test/switchback/planning/layout_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
- red-run: test/switchback_web/components/charts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
- red-run: test/switchback_web/components/distance_badge_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
- red-run: test/switchback_web/components/family_key_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
- red-run: test/switchback_web/components/route_rows_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
- red-run: test/switchback_web/live/connected_views_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
- red-run: test/switchback_web/live/goal_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
- red-run: test/switchback_web/live/progress_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:56:07Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b042b0a603ab2e1aceba1787a258013b7df319f1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `b042b0a603ab2e1aceba1787a258013b7df319f1`; 13 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:21:38Z
<!-- red-run.sh:end -->
