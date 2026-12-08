---
status: DONE
---
# TASK-113: Gap and Path as a line (critique F4, F14 styling, F15, F16, F24 gap/path, F28, F29, F30, F36)

## Metadata
- **ID**: TASK-113
- **Group**: 18
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-112
- **Delegates to**: frontend-dev
- **Files modified**: ["lib/switchback_web/components/route_rows.ex", "lib/switchback_web/components/gap_components.ex", "lib/switchback_web/live/gap_live.ex", "lib/switchback_web/components/path_components.ex", "lib/switchback_web/live/path_live.ex", "lib/switchback_web/components/schedule_chart.ex", "lib/switchback_web/components/charts.ex", "lib/switchback_web/components/session_components.ex", "lib/switchback_web/components/profile_components.ex", "lib/switchback_web/components/goal_components.ex", "lib/switchback_web/components/layouts.ex", "lib/switchback_web/components/level_line.ex", "lib/switchback_web/components/core_components.ex", "assets/css/app.css", "priv/data/skill_overlay.json", "docs/agent-decisions.md", "docs/owner-todo.md", "test/switchback_web/design_system_test.exs", "test/switchback_web/live/*_test.exs", "test/switchback_web/components/*_test.exs", "test/switchback/planning/*_test.exs", "test/switchback/skills/*_test.exs", "test/switchback/skills_test.exs", "test/e2e/*_test.exs", "lib/switchback/planning/gap.ex", "lib/switchback/planning/layout.ex", "lib/switchback/paths.ex", "lib/switchback/learners.ex", "lib/switchback_web/controllers/api_json.ex", "lib/switchback_web/path_budget.ex", "lib/switchback_web/format.ex", "lib/switchback_web/stages.ex", "lib/switchback_web/page_context.ex", "lib/switchback_web/components/skill_search.ex", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "test/switchback_web/*_test.exs", "test/switchback_web/*/*_test.exs", "priv/static/images/skill-icons.svg", "test/switchback_web/format_test.exs", "test/switchback_web/stages_test.exs", "test/switchback_web/page_context_test.exs", "test/switchback_web/components/path_components_test.exs", "test/switchback_web/components/gap_components_test.exs", "lib/switchback/planning/schedule_view.ex", "lib/switchback_web/components/goal_chooser.ex", "lib/switchback_web/live/goal_live.ex", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/live/progress_live.ex", "lib/switchback_web/params.ex", "test/switchback_web/params_test.exs"]
- **Wave**: 72
- **Traces to**:
  - the direction contract `.impeccable/surfaces/lib-switchback-web.md`:
    - THESIS: each skill a station, everything you know an interchange that saves time, the finish date an arrival;
    - signature: "on Path the route as a line with stations and interchanges";
  - the critique `.impeccable/critique/2026-12-07T12-54-43Z__lib-switchback-web.md`:
    - F14, the styling part (TASK-109 made the structural fix);
    - F4, F15, F16, F24 (the Gap and Path part) and F30 (P2);
    - F28, F29 and F36 (P3);
  - work log D5 (authored overlay) and D8 (the path is a pure function).
- **Retry count**: 0/3
- **Created at**: 2026-12-07T13:30:23Z
- **Claimed at**: 2026-12-08T01:10:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 6641b54d4defb740751ed26de15f00d6738f92fe
- **Decision**: none (no work-log change; the overlay edges are authored figures under D5 and are logged in `docs/agent-decisions.md`)
- **UI task**: yes (Gap analysis, Learning path, the Progress chart's badges, the stage fields; Group 18 rules in TASK-110's manifest apply)
- **Source**: manual (via /nazgul:task add)

## Description
Gap analysis and Learning path in the Transit line.
- **Gap's route rows** are restyled. The "Helped by" cell is readable, and every hours-saved figure uses the transfer colour, in the ledes as in the columns.
- **Path's route is drawn as a line**, the signature: each step a station, a step shortened by a known skill an interchange, today's step the red "you are here", and the finish date the terminus.
- **Step badges are status-aware** on Path and on Progress's chart.
- **The open step** is one white container.
- **Dates** show the year only when it differs from this year.
- **The schedule's "today" disc** is centred.
- **HTML and CSS** come earlier in a frontend path, or the step explains why not.
- **Each stage keeps its own next step,** and Today moves to the ribbon on the Progress tab.
- **Gap and Path rows stack** below 760 px.
- **The old meter helpers** are retired.

Follow the Group 18 rules in TASK-110's manifest.

## Facts (as of 79ca567; TASK-109 to TASK-112 land first and move lines)
- **Route rows** (`route_rows.ex`).
  - `#gap-table` is `table-fixed min-w-225` (line 42), so it scrolls sideways at 390 (F24).
  - Saving columns use `text-transfer` (lines 99, 115, 320 and 335).
  - Badges use `bg-primary` (line 376), and rows draw meters with their own `meter_cell/2` (line 398).
  - The "Helped by what you know" cell is TASK-109's three-part cell.
- **Saving in the ledes** (F15). Gap's lede (`gap_live.ex` about line 513) and Path's lede (`path_components.ex` about line 55) show the saving in `text-target-ink` (green). The columns show it in `text-transfer` (blue).
- **Steps table** (`path_components.ex`). `#steps-table` is `table-fixed min-w-170` (line 311).
  - Each step is a `tbody` from `step_group/1` (about line 529) with a `bg-primary` badge (line 553).
  - The open step adds `tr#step-detail-<id>` with `bg-page shadow-card` (about line 606). app.css paints the lit `tbody`'s head row `primary-tint` (about line 185), so the open step is two colours (F4).
  - The Today tag is `#today-tag` (about line 570).
- **Dates** (F28). `dates/1` (about line 621) adds the year to both dates only when a step spans two years (`years?`). `short/2` is "%-d %b %Y" or "%-d %b", so years show unevenly.
- **Today's disc** (F29). `schedule_chart.ex` line 174, `#bar-today-session`, is a `size-4` disc whose "1" sits low.
- **Progress badges** (F16). `charts.ex` line 88 is always `bg-primary`, whatever the step's status.
- **Connected views** (app.css about lines 165 to 191). Dimming uses `primary-soft`, `primary-tint` and `line-graph`, and the lit badge is `bg-primary`. `test/switchback_web/live/connected_views_test.exs` covers the shared active step.
- **Foundations late** (F30). In the critique's "Frontend engineer" plan, HTML and CSS were scheduled about a year in.
  - `Planning.Planner` orders by hard prerequisites, then recommended ones, then the learner's preferences, with ties broken by the lowest skill id.
  - `priv/data/skill_overlay.json` has `CSS requires HTML` (hard) and `Tailwind` and `Bootstrap require CSS` (hard). No framework has any edge to HTML or CSS.
  - Prerequisite strengths are `hard` or `recommended`. Recommended edges can be waived by an insisted move (TASK-066).
- **Today replaces the next step** (F36). While `marks.ribbon == :progress`, each stage's field shows `today_link` (`session_components.ex` line 145) instead of its own next step:
  - Skill profile: `profile_components.ex` about line 52;
  - Goal: `goal_components.ex` about line 50;
  - Gap: `gap_live.ex` about line 411;
  - Path: `path_components.ex` lines 78 to 90.

  `profile_live_test.exs` "points at today's session, never at setting a goal" (about line 485) encodes that rule.
- **Meter helpers.** After TASK-112, `core_components.ex` `level_class/1`, the `.meter-l1` to `.meter-l5` classes and `--color-level-1..5` in app.css, and route_rows' `meter_cell/2` remain. `<.level_line>` exists from TASK-111.
- **Line budget.** `gap_live.ex` is 576 lines and must not grow (addition section 5). `path_live.ex` is 437, under about 500.

## Decided at planning
The implementer records each call in `docs/agent-decisions.md`, with its reason and how to reverse it.

1. **The route line.** This is the signature, and the owner-approved exception to standing rule 12's "no line between items".
   - `#steps-table` gets a fixed station column at its left. Each row draws its own segment of a vertical line in the step skill's family colour, meeting its neighbours at the row edges, so the steps read as one line. Rows keep equal heights.
   - Each step is a station:
     - to learn: a hollow stop;
     - done: a filled stop with a check;
     - part-way: half-filled in amber.
   - A step that a known skill shortens is an interchange: a white stop with a heavier ring. Its known skill is named in the row's "Helped by" text, and the interchange carries that skill's name as accessible text.
   - Today's step carries the signal-red "you are here" disc, the only red on Path besides the primary button.
   - The line ends at a terminus row: "Arrive <finish date>".
   - No branches, and nothing drawn outside the table's grid.
   - The shape and the visually hidden text carry each state, so it reads in greyscale (DESIGN rule 7).
2. **Status-aware badges** (F16), with one vocabulary on Path's step badges and in Progress's chart (`charts.ex`):
   - done: a neutral fill with a check;
   - part-way: amber;
   - to learn: the family colour;
   - today's step: a red ring.
3. **The open step** (F4). The head row and its detail are one white container with the comp's 1.5 px anthracite outline and `--shadow-lift` (transit-line.html:181), drawn the same way as TASK-111's open Skill profile row (reuse its approach). No lit or pinned tint paints the two rows differently.
4. **Saving colour** (F15). Every hours-saved figure (the Gap lede, the Path lede, the route-row columns and the schedule's saved labels) uses `text-transfer`, whose hue TASK-110 made distinct from every family.
5. **Route rows.**
   - Badges and meters use `<.level_line>`, with the target drawn as an outlined stop.
   - The "Helped by" name keeps its minimum width (TASK-109).
   - Hover and focus rows take only a background change, as in the comp (transit-line.html:163). There is no shadow on hover: `--shadow-lift` belongs to the open box. Never a one-sided bar. (Changed after the comp audit, 2026-12-07.)
   - Connected views recolour: the lit step keeps its family colour, the others fall to neutral greys. Dimming is still by colour, never opacity.
6. **Dates** (F28). One helper shows a date's year only when it differs from today's year (`Clock.today/0`). It is used for step dates, the finish date and the terminus.
7. **Today's disc** (F29). The schedule chart's today disc centres its digit (`leading-none`, tabular) and uses the signal red as "you are here".
8. **Foundations** (F30). Add authored recommended edges to `skill_overlay.json` so HTML and CSS come before the frameworks that render to the page: React.js, Vue.js, Angular and Svelte require HTML and CSS, as recommended edges.
   - The implementer checks the plan for every role and framework template that holds HTML or CSS. Wherever a foundation still lands after a step that builds on it, the step's reason line says why.
   - The edges are recommended, not hard, so an insisted move can still override them.
   - Log the edges as D5 authored figures.
9. **Each stage keeps its next step** (F36).
   - The fields keep their stage's own next step, whatever the ribbon:
     - Skill profile: "Continue to Goal & gap";
     - Goal: "See the gap";
     - Gap: "Open Learning path";
     - Learning path: "Go to today's session", which navigates to Progress check.
   - Today lives on Progress check's own head, and in the bar as a visible "Today" marker on the Progress tab, the continue-here ribbon (`layouts.ex`).
   - `today_link/1` is deleted if nothing uses it.
10. **Below 760 px** (F24).
    - Route rows and step rows stack. The first line holds the name and the level line (or the station). The second, wrapped line holds needs, helped by, saves and hours, with their labels.
    - Neither page scrolls sideways at 390.
11. **Retire the old meter.** Delete `meter_cell/3` (if any is left), `level_class/1`, `.meter-l1..5`, `--color-level-*` and route_rows' `meter_cell/2`. Every meter is `<.level_line>`.
12. **The `signal` guard.** Widen `design_system_test.exs`'s `signal` guard to allow Path's you-are-here mark.

## Owner decisions after the mockup critique (2026-12-07; they override "Decided at planning" where the two differ)
The owner had all P1 and P2 findings of `.impeccable/critique/2026-12-07T16-13-27Z__impeccable-mocks-screens.md` fixed in the mockups first. Build Gap and Path to the revised `gap.html` and `path.html` once the owner approves them, including their coach, failure and AI-off states.
- **Gap's hero is a drawn summary:** base hours, minus what you know (teal, by source), equals your hours, then the finish date. When the coach's skip check records an answer, the summary and the finish move visibly and show was/now. The route rows stay below.
- **Gap holds at 1180 to 1440 px with the coach column open.** Rows stack when the work area is too narrow.
- **Sessions are 20 minutes (spec §5).** One drawing language: dashed means "still to learn", and interchange rings appear on every page where a step is shortened.

## TASK-110 leftovers (do these in this task)
- [ ] Hard-coded plum hatches, hue 340, are left in `schedule_chart.ex` (about :52 and :130) and `charts.ex` (about :11, `@hatch`). Re-value them to the Transit line tokens: the amber estimate or part-way hatch, or a neutral, whichever the contract gives that mark. After this task, `grep -rn "oklch([^)]* 340" lib` and `grep -rn "_340" lib` return nothing in these files.

## Group 17 follow-ups (from nazgul/reviews/GROUP-17/consolidated-feedback.md; do these in this task)
- [ ] Gap's "Helped by" cell (`gap_components.ex` about :8-30): the shortened helper name and the checked or coding-agent icon are explained only by a `title` tooltip, which keyboard and touch users can't reach. Make the explanation reachable without hover. For example, the full name in hidden text plus a focusable disclosure, or the basis as a visible word in the restyled cell.
- [ ] Pin what matters in `gap_live_test.exs`: a test that the checked credit carries its basis (`data-basis`) and the explanation a screen reader gets. Today nothing pins the `title` or the `data-basis` hooks. Test by element id or data attribute, never by class.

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

## Code-quality panel folds for Gap and Path (J-10, J-11, J-12, J-13; the owner said "Go", 2026-12-07)
Source: `docs/quality/joint-signoff.md`. These land in this task because it rewrites the same files.
- [ ] **J-10: view models out of LiveViews and components** (W-6, W-7, D-6):
  - `Planning.Gap.counts/1`, shared with `ApiJSON` (`api_json.ex:17-26`; `gap_live.ex:297-346`);
  - `Planning.Layout.path_rows/2`, taken from `path_live.ex:341-372`;
  - `Paths.stage_facts/1` with `SwitchbackWeb.Stages.marks`;
  - `PageContext.assign`;
  - `today` passed in as an attr, never read from the clock in a component (`layouts.ex:27-34`, `session_components.ex:9-14`).
- [ ] **J-11 (Gap and Path parts):**
  - `:key` on the route rows and step groups only;
  - typed attrs and named streams;
  - the pin-and-patch helper (`path_live.ex:76-86`);
  - one `SwitchbackWeb.Format` module for dates and plurals.
- [ ] **J-12:** Gap uses the `SkillSearch` component from TASK-112 (`gap_components.ex:130-170`).
- [ ] **J-13:** `Learners.change_time_budget/2` returns the plain changeset, and `path_budget.ex:5, 55` builds its form from it with `to_form(changeset, action: :validate)`.

Rules for every fold:
- Read the cited finding in `docs/quality/review-web.md`, `review-domain.md` or `review-tests.md` before you start.
- Tests the restyle touches assert on data fragments or `data-` attributes, not prose (T-12).
- The design-system allowlists are updated, never deleted.
- No constants are assigned in render.

## Acceptance Criteria
- [ ] **Route line.**
  - Path draws the route as one line in a fixed station column: stations, interchanges for steps shortened by known skills, the red "you are here" on today's step, and a terminus with the finish date.
  - Rows keep equal heights. No line leaves the table's grid.
- [ ] **Badges.** Path's step badges and Progress's chart badges show done, part-way, to learn and today by shape and fill as well as colour.
- [ ] **Open step.** It is one white container, with no pink or tinted detail row.
- [ ] **Saving colour.** Every hours-saved figure on Gap and Path uses `text-transfer`.
- [ ] **Dates.** A step or finish date shows its year only when it differs from today's year.
- [ ] **Today's disc.** Its digit is centred.
- [ ] **Foundations.** In the "Frontend engineer · React" plan, HTML and CSS come before React.js. Any foundation that still lands after a dependent step explains why.
- [ ] **Next steps.** With a path, Skill profile, Goal, Gap and Learning path each keep their own next step, and the Progress tab shows a visible "Today" marker.
- [ ] **Mobile.** At 390 x 844, neither Gap analysis nor Learning path scrolls sideways.
- [ ] **Old meter gone.** No `meter_cell`, `level_class`, `meter-l` or `--color-level-` remains in `lib/` or `assets/`.
- [ ] **Unchanged behaviour.** Arrow walks (E3), pinning, Undo and the connected views behave as before, with ids unchanged.
- [ ] **Tests.** Under standing rule 13, in TDD order:
  - a domain rule: the "Frontend engineer · React" template's plan puts HTML and CSS before React.js (planning or skills test, against the seeded overlay);
  - `path_live_test.exs`: a date in this year shows no year, and one in another year shows it (demo clock);
  - one test that a stage with a path keeps its next step, and the Progress tab carries the Today marker. It replaces `profile_live_test.exs` "points at today's session…", which is a rule change;
  - e2e:
    - `layout_test.exs` gains 390 x 844 no-sideways-scroll checks for Gap and Path;
    - E3 in `keyboard_test.exs` still passes.

  No test checks colours, the line's drawing or badge classes. The finish review judges those.
- [ ] **Owner list.** `docs/owner-todo.md` gets two lines: restart `mix dev` so the seeds add the overlay edges, then look at a frontend path; and look at Path's line at 1440 and at 390.
- [ ] **Checks.**
  - `mix precommit` passes.
  - `mix test --only e2e test/e2e/layout_test.exs test/e2e/keyboard_test.exs` passes.
  - `gap_live.ex` does not grow, and `path_live.ex` stays under about 500 lines.
  - Comments are one line, and only where the why is not obvious.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
**Chunk A (Gap).**
- Done: drawn summary (`GapComponents.summary/1`, was/now by `data-` values); route rows on `<.level_meter>` and `<.station>` (target an outlined stop, interchange ring when a known skill helps); Helped-by basis in visible words, no tooltip; hover is background only; dimming recolours to greys; the lede's hours saved use `text-transfer`; rows stack by a 900 px container query, no sideways scroll at 390; `SkillSearch` replaces Gap's copy (J-12); `Gap.counts/1` shared with `ApiJSON` (J-10); `:key` on route rows and typed attrs (J-11); `SwitchbackWeb.Format`; HTML and CSS marks in the sprite and the overlay's icons map. `gap_live.ex` is 491 lines (576 at claim).
- Tests: `gap_test` and `layout_test` (new: counts, known_split); `format_test` (new); `gap_live_test` (new: basis words and no title, summary figures, was/now after a check, search through SkillSearch; rule change: `standing` moved to GapComponents); `route_rows_test` (rule change: the meter-class test became level-line data attributes; new: interchange); e2e `layout_test.exs` (new: 390 Gap no sideways scroll, rows stack).
- E2E hand capture at 6641b54: `layout_test.exs:168` fails with `{:overflow, [0, 588, "table-row"]}`, expected `[0, 0, "flex"]`.
- Remaining differences from the mockup: no "Estimate" tag on the have-level (the layout row lacks the profile's estimate flag); no chevron-open detail pane (pinning still opens the check detail row); Needs first and Saves stay as columns; the key lists all five families plus dashed; the was ghost marker overlaps the "to learn" label, as in the mock, untuned; AI-off, drawer and the 390 cleared states not screenshotted.
- Left for B and C: Path drawing, status-aware badges, open-step box, schedule disc, hue-340 hatches, Path behaviour and folds, retiring `level_class`, `.meter-l*` and `--color-level-*`, Path's adoption of `Format`.

**Chunk B (Path drawing).** Commits 529f67d and e5ce98a.
- Done:
  - **Route line:** `#steps-table` has a 56 px station column; each row draws its own segment in the step's family colour (`before:` on the cell, first row from mid, terminus row to mid). Station states: to learn hollow, part-way half amber, interchange a second ring with the known skill in the screen-reader text, today's step the red disc (`data-here`). The terminus is `tfoot #steps-terminus`, "Arrive <finish>" with the weeks.
  - **Badges:** one `LevelLine.station` for Path, the schedule's row labels and Progress's chart, with `data-status` done, partial or learn (done: neutral fill and a check).
  - **Open step:** one white container, drawn by a `::after` frame on `tbody[data-open]` with the 1.5 px outline and `--shadow-lift`; the lit tint rules now skip an open tbody.
  - **Saving colour and dates:** the Path lede uses `text-transfer`; step dates, the lede finish, the terminus and the schedule's finish flag use `SwitchbackWeb.Format`, with `today` passed in from `PathLive`. `dates/1` and `short/2` are replaced.
  - **Schedule:** today's disc centred, signal red.
  - **Hatches:** the hue-340 hatches are neutral hue 256; both greps are clean.
  - **Below 760 px:** rows stack by a container query on the table wrapper; level and dates are labelled.
  - **Old meter:** `level_class/1`, `.meter-l1..5` and `--color-level-*` are gone.
  - **Allowlist:** the `signal` guard now lists `level_line.ex` and `schedule_chart.ex` too.
  - **Size:** `path_live.ex` is 444 lines.
- Tests: `path_live_test` (rule change: the dates test is now "year only when not this year's"; new: terminus, station status and you-are-here); `charts_test` (new: badge status and today); `design_system_test` (allowlist widened); e2e `layout_test` (new: 390 Path no sideways scroll, rows stack).
- E2E hand capture at 6641b54 (first run failed only on a missing selector, so the selector was fixed and re-run): `layout_test.exs:189` fails with `{:overflow, [0, 326, "table-row"]}`, expected `[0, 0, "grid"]`. Gap's case at the same base still fails as recorded in chunk A. Results in the task worktree: layout and keyboard e2e 18 passed; all of test/e2e 34 passed; precommit 1037 passed.
- Remaining differences from the mockup: the steps are not inside a "Your route" card with a key (the page keeps its "Steps" heading); no "Estimate" tag and no session count or "session 3 of 9" in the sub line (the layout rows lack both); the open detail keeps the current facts (Needs first, Helped by, the reason lines), not the mock's four-row facts; the mock's level cell is 72 px, ours 96 px; at 390 the level line sits on line two, as in the mock, not line one as the task text says; a pinned or hovered step greys the other stations and segments (the connected-views rule), so the family colours show only with nothing lit.
- Left for chunk C: overlay foundation edges, each stage keeping its next step and the Today marker on the Progress tab, J-10 (`Layout.path_rows/2`, `Paths.stage_facts/1`, `PageContext`, today as an attr in layouts.ex and session_components.ex), J-11's pin-and-patch helper, J-13 `path_budget`. `schedule_view.ex` still builds the bars' date labels with the old year rule; it is outside the file list.

**Chunk C1 (behaviour and the Path alignment).** Commits 74ac855, ebe7925, 92db8bc, 3921252 and 4f6514c.
- Done:
  - **Foundations (F30):** eight recommended edges (React.js, Vue.js, Angular, Svelte each require HTML and CSS) in `skill_overlay.json`. In all four Frontend engineer plans HTML and CSS now land before the framework; only that role holds HTML or CSS, and nothing that builds on them comes earlier, so no extra reason line was needed. Logged as D5 authored figures.
  - **Next steps (F36):** Skill profile, Goal and Gap keep their own next step whatever the ribbon; Learning path's field is "Go to today's session" to Progress check (`session_link/1`, which replaces `today_link/1`; Path's own Done for today, Undo and its handlers are gone). The Progress tab carries a "Today" marker (`#today-marker`) in place of the bookmark.
  - **Path composition:** steps in a "Your route <count>" card, first, with a key (`LevelLine.family_key` gained `kinds`, `here`, `interchange`; only the families present show); the Schedule card follows. Sub line carries the session count. The open step's facts are labelled rows: Needs first, Helped by, Time, Why here.
  - **Dates in `ScheduleView`:** the bars' labels and sentences show the year only when it differs from today's, by a private helper (the domain cannot call the web layer); the one-line text alternative keeps full dates.
  - **Owner list:** two lines added.
- Tests (base = 6641b54, hand-run in a scratch worktree with the new test files copied in):
  - `skills_test` (new: the React plan puts HTML and CSS first): fails at base.
  - `schedule_view_test` (rule change: label year rule): fails at base.
  - `family_key_test` (new: kinds, here, interchange): fails at base.
  - `layouts_test` (new: the Today marker; the bookmark test moved to the Path tab): the new case fails at base.
  - `profile_live_test` (rule change: "points at today's session" became "keeps its own next step, and the Progress tab carries Today", plus Gap and Path; the stage-marks test now looks for the marker): both fail at base.
  - `goal_live_test` (rule change: the field still points at the gap once a path exists): fails at base.
  - `path_live_test`: new route card tests (order and key, interchange entry, session count, labelled facts) and the rule change for the continue field (to Progress check; Done for today and Study anyway are no longer on Path) all fail at base. Chunk B's terminus, station and dates cases also fail there, as the base predates them.
- Results in the task worktree: `mix precommit` passes, 1044 tests; `mix test --only e2e` 34 passed. `path_live.ex` 422 lines, `gap_live.ex` 484.
- Remaining differences from the mockup:
  - no "Estimate" tag on the have level;
  - no "session 3 of 9" on today's step: the rows carry no sessions-done count;
  - the column header says "Level", not "Have → need"; the level cell is 96 px, not 72;
  - a pinned or hovered step greys the other stations and segments (the connected-views rule);
  - the Time row shows the estimate's own reason line, not the mock's worked sum;
  - the Today marker is a plain tag on the tab, not tuned beside the label at 390;
  - the "Pinned" line shows inside the card when a step is open.
- Out of scope, needed: `lib/switchback_web/live/goal_live.ex` and `lib/switchback_web/live/profile_live.ex`. They still pass `marks` and `today_info` and call `today_for/2`, and `goal_live.ex`'s `next_step/1` still focuses `#to-progress` (gone) when the ribbon is on Progress. The two components keep those attrs, optional and unread, to compile. Add both files to the scope for C2 to drop the assigns, the clause and `today_for/2`.
- Left for C2: J-10 (`Layout.path_rows/2`, `Paths.stage_facts/1`, `PageContext`, today as an attr in layouts.ex and session_components.ex), J-11's pin-and-patch helper, J-13 `path_budget`, and the `goal_live`/`profile_live` cleanup above.

**Chunk C2 (code-quality folds and the Goal cleanup).** Commits bda0a7a, ddca4f1, 3afeb2f, 0f3c0ce, 6f69297 and a17c9d9.
- Done, fold by fold:
  - **Goal cleanup:** GoalLive focuses `#to-gap` after a template is used (the `next_step/1` clause is gone); the `marks` and `today_info` assigns, the two unread attrs on the goal and profile chapters, the `today_for` imports and `today_for/2` are removed.
  - **J-10 shell context:** `Paths.stage_facts/1`, `SwitchbackWeb.Stages.marks/2` (both moved out of `Layouts`) and `SwitchbackWeb.PageContext.assign/2` (marks and today), used by Profile, Goal, Gap, Path and Progress. Path, Progress and Gap read `today` from the socket; Progress no longer reads the clock in render. No component reads the clock.
  - **J-10 `Layout.path_rows/2`** (with `Layout.open_slots/1`, which `Paths.path_steps/1` calls) replaces `rows/2` and `build_rows/2` in `path_live.ex`.
  - **J-11:** `Params.pin_target/3` replaces the pin-and-patch copies in Gap, Path and Progress; `:key={row.id}` on Path's step groups; Path's component attrs typed (`Plan`, `PlanVersion`, `Scope`, `Phoenix.HTML.Form`, integers). Path uses no streams.
  - **J-13:** `Learners.change_time_budget/2` is new; `PathBudget` builds its form with `to_form(changeset, as: :budget, action: :validate)` and its own range and last-day checks are gone.
- Tests, with their base results (base 6641b54, hand-run in a scratch worktree; the base predates C1, so C1's cases in the same files fail there too):
  - `goal_live_test` (new behaviour: focus goes to `#to-gap` once a path exists): fails at base (that case, plus C1's continue-field case).
  - `stages_test` (new file, moved from `layouts_test`; rule unchanged): fails at base, module missing (2 cases).
  - `page_context_test` (new): fails at base, module missing.
  - `paths/versions_test` (new: `stage_facts`): fails at base, function missing.
  - `planning/layout_test` (new: `path_rows`): fails at base, function missing (also `known_split`, from chunk A's file at C1's base).
  - `params_test` (new file: `pin_target`): fails at base, both cases.
  - `learners_test` (new: `change_time_budget`): fails at base, function missing.
  - `layouts_test` (the marks cases moved out; no new behaviour): not run at base.
- Results: `mix precommit` passes, 1051 tests; `mix test --only e2e` 34 passed. Line counts: `path_live.ex` 384 (was 422), `gap_live.ex` 481 (was 484).
- Not done: named streams (Path has none); `goal` on Path's components stays `:any` because it is nil with no goal.

**Chunk D (evidence and merge, coordinator).**
- **Scope records.** The coordinator added `schedule_view.ex` and `goal_chooser.ex` after B (d7aa008); `goal_live.ex`, `profile_live.ex` and `progress_live.ex` after C1 (cdcc907); and `params.ex` and `params_test.exs` after C2, which wrote them without the guard stopping it (5522281). Each is logged in docs/agent-decisions.md.
- **red-run.sh** over all 19 changed unit and LiveView test files (`--project-root` the task worktree, `--state-root` the main tree, MIX_DEPS_PATH and MIX_BUILD_ROOT set): RED confirmed, exit 1 at 6641b54 in 36 s; 19 entries in the block below. It names no cases, so every file was also hand-run at the base:
  - The six files no chunk had captured case by case, run together in a scratch detached worktree: 12 cases failed, 48 of 60 passed.
    - `format_test`: 3 cases (module missing).
    - `charts_test`: "a step's badge says done, part-way or to learn, and marks today's step".
    - `route_rows_test`: the level-line case and the interchange case.
    - `planning/gap_test`: `counts/1`.
    - `design_system_test`: "no plum hue is left… signal red is used only by…".
    - `gap_live_test`: 4 cases (the lede's zero clauses, the drawn summary, was/now after a check, the basis in words).
  - The other 13 files were hand-run by chunks C1 and C2, with the results above.
  - Every changed file has at least one case that fails at the base. `layouts_test`'s new Today-marker case is C1's.
- **E2E.** `test/e2e/layout_test.exs` has hand captures at 6641b54. Chunk A's Gap case fails with `{:overflow, [0, 588, "table-row"]}` at :168, and chunk B's Path case with `{:overflow, [0, 326, "table-row"]}` at :189. red-run.sh cannot run e2e files.
- **Merge.** `--no-ff` at 38eef38. In the main tree after the merge:
  - `mix test --warnings-as-errors`: 1051 passed (17 doctests, 20 properties, 1014 tests), 58 excluded, 0 failures.
  - `mix test --only e2e`: 34 passed, 0 failures.
- **Line counts.** `path_live.ex` 384 (437 at claim), `gap_live.ex` 481 (576 at claim).
- **Carried to TASK-115.** The remaining mockup differences listed in chunks A to C2.
- **Carried to the Group 18 review.** Progress takes `today` from the socket assign, so a page left open past midnight keeps the old date until it reloads.

Coordinator notes:
- **Base SHA.** At claim, set it to TASK-112's merge commit on the feature branch.
- **Plan versions.** The overlay edges change stored plans the next time a learner's plan is computed. That is expected, because the path is a pure function of the data (D8). No migration is needed.
- **New files.** If one is needed, add its exact path to `Files modified` before the first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. E2E files need a hand capture. Never pad a test to satisfy the check.

## Commits
f0eb4ff8f4c5981db7a8568af41bb28adb28cdd7
88ee05d6af90f94afc20e266dc0086871c6eb038
9554fb6c60ba22476ca1fd10bd3d8eb9c1ec8b6a
451a36a8bd7b110007b65284f07b0faed230d848
529f67d501de4717f801f2df44a4f254a53c8c4c
e5ce98ab435a652d9ff9542050313648128a19fd
d7aa0087b7f9efecc4726a0489061d38aa180c3c
74ac85520d203d38c5eb794ce7c1dd2b12e109ed
ebe7925e8e79d5c459dd07554cd8310da18f64b5
92db8bcf1584c161044370445089b676d779b108
39212522762bdd6c9506f7fc3d07d29ff1d7932b
4f6514c529de49c3a685660e71d3cd9617abbb18
cdcc907ccd1ebba676fd37131c76be2da8687bc3
bda0a7a7a3ed8231e87febf6ffe1a0d0fd554d4c
ddca4f14fdd7874e2f180677d819e90c651bf356
3afeb2f17746672b6ca0ef002fb004479319a7d9
0f3c0cef06f0657bef35af9ce5a631b294f80090
6f6929788a011eb19872b8ab44c1ec7b4ee893f6
a17c9d9e4ce54dc00b111b5d109ac36622ab14a0
377f1a47ac4b1a7781af3327d3ea309ee3eac8a8
55222813529ac1305d1053621b43dc3d1d3164df
38eef38755802b269adbb5b6f96ddc432e4bdabc

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/learners_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback/paths/versions_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback/planning/gap_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback/planning/layout_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback/planning/schedule_view_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback_web/components/charts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback_web/components/family_key_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback_web/components/layouts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback_web/components/route_rows_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback_web/design_system_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback_web/format_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback_web/live/goal_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:05Z
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:06Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:06Z
- red-run: test/switchback_web/page_context_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:06Z
- red-run: test/switchback_web/params_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:06Z
- red-run: test/switchback_web/stages_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6641b54d4defb740751ed26de15f00d6738f92fe
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6641b54d4defb740751ed26de15f00d6738f92fe`; 19 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-07T22:59:06Z
<!-- red-run.sh:end -->
