---
status: DONE
---
# TASK-114: Progress, coach and motion (critique F17, F18, F19)

## Metadata
- **ID**: TASK-114
- **Group**: 18
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-113
- **Delegates to**: frontend-dev
- **Files modified**: ["lib/switchback/coach/tools.ex", "test/switchback/coach/*_test.exs", "lib/switchback_web/live/progress_live.ex", "lib/switchback_web/components/charts.ex", "lib/switchback_web/components/session_components.ex", "lib/switchback/paths.ex", "lib/switchback/paths/study_days.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/coach_page.ex", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/components/core_components.ex", "lib/switchback_web/components/skill_editor.ex", "lib/switchback_web/components/profile_components.ex", "lib/switchback_web/components/goal_components.ex", "lib/switchback_web/components/route_rows.ex", "lib/switchback_web/components/path_components.ex", "lib/switchback_web/components/layouts.ex", "lib/switchback_web/live/gap_live.ex", "assets/css/app.css", "README.md", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md", "test/switchback_web/live/*_test.exs", "test/switchback_web/components/*_test.exs", "test/switchback/paths/*_test.exs", "test/switchback/paths_test.exs", "test/e2e/*_test.exs", "lib/switchback_web/progress_view.ex", "lib/switchback_web/format.ex", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "test/switchback_web/*_test.exs", "test/switchback_web/*/*_test.exs", "test/switchback/paths/study_days_test.exs", "test/switchback_web/progress_view_test.exs", "test/switchback_web/coach_page_test.exs", "lib/switchback_web/components/level_line.ex", "lib/switchback_web/components/goal_chooser.ex", "lib/switchback_web/page_context.ex", "lib/switchback/planning/layout.ex", "lib/switchback_web/live/path_live.ex", "lib/switchback_web/live/goal_live.ex", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/components/gap_components.ex"]
- **Wave**: 73
- **Traces to**:
  - the direction contract `.impeccable/surfaces/lib-switchback-web.md` (STORY: "knows today's stop");
  - the critique `.impeccable/critique/2026-12-07T12-54-43Z__lib-switchback-web.md` F17, F18 and F19 (P2). F18's motion tokens and the reduced-motion base came in TASK-110. F32, which the suggested split put here, was done in TASK-110 with the bar.
  - the craft floor's motion rule;
  - work log D15 (the coach knows the page) and D7 (sessions).
- **Retry count**: 1/3
- **Created at**: 2026-12-07T13:30:23Z
- **Claimed at**: 2026-12-07T23:03:21Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 8be1a6c6335861b71aea6ccfdd11fa8315feee89
- **Decision**: D15, revised in place (no new D number), because the panel opens with the page's starters. The commit that carries this out ends with `Decision: D15`.
- **UI task**: yes (Progress check, the coach column, motion on every stage; Group 18 rules in TASK-110's manifest apply)
- **Source**: manual (via /nazgul:task add)

## Description
- **Progress on day one.** Progress check shows today's first session instead of an empty chart. The week strip starts at the path's start, with days off marked.
- **The coach** opens with the page's own starters and a page-specific empty line, instead of a CV pitch on every page.
- **Motion** that confirms what happened:
  - 150 to 200 ms enter and exit on rows;
  - a save tick on Apply;
  - number tweens on changed totals;
  - a crossfade between chapters;
  - a hover lift on clickable rows.

  All of it is off under `prefers-reduced-motion`.

Follow the Group 18 rules in TASK-110's manifest.

## Facts (as of 79ca567; TASK-108 to TASK-113 land first and move lines)
- **Progress card** (F19). `progress_live.ex` (461 lines) renders `#progress-card` with the done-against-planned chart (`charts.ex` `progress_chart/1`) whenever `@plan && @rows != []`. On day one every row shows 0 done, so the hero is an empty chart.
  - The chapter field already holds today's session (`session_field/1`, `session_components.ex`) with "Done with <step>" as the primary.
- **Week strip.** `StudyDays.strip/3` (`lib/switchback/paths/study_days.ex` lines 33 to 53, pure) returns the last seven days ending today, each `:done`, `:today`, `:missed` or `:off`.
  - Days before the first logged session are `:off`, the same as a day off, so day one reads as six blank days.
  - `Paths.progress/3` (`paths.ex` about line 505) calls it, and the plan in hand knows the first scheduled session.
  - `week_sum/3` counts from the first logged day.
- **Coach panel** (F17).
  - `CoachLive.mount/3` sets `divider: nil` (`coach_live.ex` about line 41), so starters show only after the page changes (`handle_info({:coach_page, page}, ...)`, about line 126).
  - `#coach-empty` (about line 355) says "Paste a CV or a job ad here and I will turn it into skills you can check." on every page.
  - `SwitchbackWeb.CoachPage` holds each page's `name` and `starters` (`@pages`, lines 13 to 50). `CoachComponents.page_divider/1` renders them.
  - D15 (work log line 155) and README line 57 describe starters on a page change only.
- **Motion** (F18).
  - Authored today: the schedule draw-in on Path, the one authored moment (app.css about line 197), plus `toast-in` and `way-in`.
  - TASK-110 set `--ease-out` to `cubic-bezier(0.16, 1, 0.3, 1)` and added `--dur-fast` (150 ms) and `--dur` (200 ms). The global reduced-motion rule turns animations off and cuts transitions to 0.01 ms.
  - Streams: profile rows per family, goal skills (`#goal-skills`), import repos and the coach log.
  - Totals: Gap's `#route-saves` and lede saving, Path's `#steps-total`, its lede hours and `#finish-date`.
  - `test/e2e/motion_and_theme_test.exs` E8 checks the schedule draw-in and its absence under reduced motion.
- **Line budgets.** `progress_live.ex` and `coach_live.ex` stay under about 500 lines, and `gap_live.ex` must not grow.

## Decided at planning
The implementer records each call in `docs/agent-decisions.md`, with its reason and how to reverse it.

1. **Day one on Progress** (F19). Until the first session is logged, `#progress-card` shows today's first session in place of the chart:
   - the step, with its family line and station from TASK-113's vocabulary;
   - the minutes;
   - the step's reason, the "what this covers" line.

   The chapter's "Done with <step>" stays the one primary. On a day off, it shows the next session's date. The chart appears from the first logged session.
2. **Week strip** (F19).
   - While the path is under a week old, the strip shows seven days from the path's first scheduled session:
     - days already past, as now;
     - today;
     - upcoming study days, outlined as planned;
     - days off, such as weekends, plainly marked off: dimmed letter, a hatch or dash, and the visually hidden "day off".
   - After the first week, it shows the last seven days, as now.
   - A day before the path's start is never shown and never counts as missed.
   - This is a pure rule in `StudyDays`, which gets a `start` argument. `Paths.progress/3` passes the first scheduled session's date. `week_sum` follows the same days.
3. **Coach on open** (F17).
   - With the AI on and an empty log, the panel opens with the current page's starters, using the same buttons and the same `starter` event as the divider. Its empty line comes from a new per-page `empty` text in `CoachPage`:
     - Skill profile keeps the CV and job-ad line;
     - the other pages get one line each about what the coach can do there. The wording is the implementer's, short and in the product's language.
   - Page changes behave as now (the divider and its starters).
   - With the AI off, the existing notice shows and no starters do.
   - D15's Choice and README line 57 say starters show on open and on each page change.
4. **Motion grammar** (F18, craft floor).
   - The schedule draw-in stays Path's one authored moment. Everything else is a small state-confirming transition: 150 to 200 ms, the one exponential ease-out, starting from an already-visible state. Nothing animates on first paint except the draw-in. Sections do not all share one identical entrance.
   - **Rows enter and exit.** Streamed rows added or removed after mount (Skill profile rows, goal skills) fade and slide 4 px, through `phx-mounted` and `phx-remove` with `JS.transition`. Read the LiveView docs on Tidewave or hexdocs first. Rows present at first render do not animate.
   - **Save tick.** On Apply (TASK-111), the Saved toast's check draws in (stroke) and the applied row shows a brief wash in its family colour.
   - **Number tweens.** A colocated hook (`.Tween`) on the changed totals animates from the old value to the new one over about 180 ms, when the server's value changes. It never runs on first render. The element's DOM text always ends on the server's value. Live regions announce only the final value.
   - **Chapter crossfade.** On live navigation between stages, the chapter head and hero fade in from about 0.6 opacity over 180 ms, in CSS on the new page's mount, never from blank.
   - **Hover.** Clickable rows (route rows, step rows, Skill profile rows, Progress rows) take only a background change on hover and focus, as in the comp (transit-line.html:163). `--shadow-lift` belongs to the open box (comp :181), so a hovered row must never look like the open editor. Template tiles, which are cards rather than rows, may take a 1 px lift. Never a one-sided bar. (Changed 2026-12-07 after the comp audit; the plan had a lift with `--shadow-lift` on rows, which contradicts the comp.)
   - **Reduced motion.** Under `prefers-reduced-motion: reduce` none of these run, and values change at once.
   - CSS and colocated hooks only. No new code in `assets/js/app.js`.

## Owner decisions after the mockup critique (2026-12-07)
The owner had all P1 and P2 findings of `.impeccable/critique/2026-12-07T16-13-27Z__impeccable-mocks-screens.md` fixed in the mockups first. Build Progress to the revised `progress.html` once the owner approves it.
- **The "Done for today" after-state.**
- **No "Behind" column.** Missed days only move the finish.
- **"Done early" is confirmed with its effect, and has Undo.**

## TASK-110 leftovers
Both coach leftovers moved to TASK-116 on 2026-12-07: the plum halo on the busy dot and the grey "ready" dot. Do not redo them here.

## Group 17 follow-ups (from nazgul/reviews/GROUP-17/consolidated-feedback.md; do these in this task)
The `coach_components.ex` item on "I don't know" making six buttons on a years question moved to TASK-116 on 2026-12-07. Do not redo it here.

- [ ] `lib/switchback/coach/tools.ex` (about :396-412): a non-role template given a `stack` goes through unchecked. Return an error saying stacks only combine with role templates (and naming the valid stacks for the role, if one was meant), and add a `tools_test.exs` case. tools.ex must stay at 595 lines or fewer (568 now).
- [ ] `tools.ex` (about :358): the comment narrates history ("once stopped at 4+"). Cut it to the why, or drop it.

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

## Code-quality panel folds for Progress (J-10, J-11; the owner said "Go", 2026-12-07)
Source: `docs/quality/joint-signoff.md`. These land in this task because it rewrites the same files.
- [ ] **J-10 (Progress part):** a `Paths.load/1` snapshot with a pure `ProgressView` module, taking the view model out of `progress_live.ex:133-176`.
- [ ] **J-11 (Progress part):**
  - no `lede(assigns)`, and no wholesale `assigns` passed to helpers (`progress_live.ex:231-314`, W-16);
  - dates and plurals through `SwitchbackWeb.Format` (from TASK-113).

Rules for every fold:
- Read the cited finding in `docs/quality/review-web.md`, `review-domain.md` or `review-tests.md` before you start.
- Tests the restyle touches assert on data fragments or `data-` attributes, not prose (T-12).
- The design-system allowlists are updated, never deleted.
- No constants are assigned in render.

## Acceptance Criteria
- [ ] **Day one.** With a path and no logged session, Progress check shows today's first session, not the done-against-planned chart. After one session is logged, the chart shows.
- [ ] **Week strip.**
  - Within the first week, the strip starts at the path's first session, shows upcoming study days as planned, and marks days off.
  - No day before the start is shown or counted as missed.
  - After a week, it shows the last seven days.
- [ ] **Coach.**
  - On a fresh load of Gap analysis with the AI on, the panel shows Gap's starters and Gap's empty line, and no CV line.
  - On Skill profile, the CV line stays.
  - With the AI off, no starters show.
  - Page changes still add the divider.
- [ ] **Motion.**
  - Rows enter and exit.
  - Apply ticks.
  - Changed totals tween and end on the server's value.
  - Chapters crossfade.
  - Clickable rows lift.
  - All of it is off under reduced motion, and nothing but the schedule draw-in moves on first paint.
- [ ] **Tests.** Under standing rule 13, in TDD order:
  - a `StudyDays` test (pure, `async: true`): the strip starts at the path's start in the first week, with upcoming and off days, and nothing missed before the start;
  - `progress_live_test.exs`: day one shows the first session in place of the chart, and the chart appears after a logged session;
  - `coach_live_test.exs`: the panel opens with the page's starters and empty line (Gap), and shows none with the AI off;
  - e2e `motion_and_theme_test.exs`: under reduced motion, a changed total shows its final value at once and an added row has no running animation; with motion allowed, the tween ends on the server's value.

  Tests on the old rules (the strip, coach-empty) are updated as rule changes.
- [ ] **Docs.** D15's Choice is updated in place, and `.worklog/README.md` stays at 196 lines. README line 57 matches. The commit that carries this out ends with `Decision: D15` on the last line, after the co-author line.
- [ ] **Owner list.** One line in `docs/owner-todo.md`: try a new learner's first day on Progress, the coach on each page, and the motion with and without reduced motion.
- [ ] **Checks.**
  - `mix precommit` passes.
  - `mix test --only e2e test/e2e/motion_and_theme_test.exs test/e2e/undo_toast_test.exs` passes.
  - `progress_live.ex` and `coach_live.ex` stay under about 500 lines, and `gap_live.ex` does not grow.
  - Comments are one line, and only where the why is not obvious.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
**Chunk A (Progress check, Progress folds, tools.ex follow-ups).** Commits 9d7e7c8, 11b7dd9, 69d001e, 56c51d7, 7d576a1 on feat/FEAT-001/TASK-114.
- Day one: `#session-card` (step, station, level line, family, "session N of M", dates, What it covers, Why first, Time) shows whenever a session is due; the chart card shows from the first logged session. The "After <step>" line and "See the whole path" stay. On a day off the card's meta names the next session.
- Week strip: `StudyDays.strip/4` takes `start`; first week runs from the start with planned and day-off days, then the last seven days; nothing before the start. `Paths.progress/3` passes the earlier of the first scheduled and first logged day; `week_sum/2` follows the strip. The key lists only the states shown.
- Composition: head row with lede, today line, "I've finished <step>" link, Done for today and the Ctrl Enter hint; since banner; the table without Behind (Step, Sessions, Done, Planned) and with each step's family; done-for-today after-state with a note line; Done early shows its effect and has Undo (`undo_complete`); step-end state unchanged in shape. Ctrl+Enter is a colocated `.DoneKey` hook.
- J-10: `Paths.load/2` snapshot and pure `SwitchbackWeb.ProgressView`; `progress_live.ex` is 355 lines. J-11: no `lede(assigns)`, explicit args in the template, `Format` for dates and plurals, no constants assigned in render.
- tools.ex: a stack on a non-role template is refused, naming each role's stacks; the history comment is cut; 578 lines.
- Checks: `mix precommit` 1064 passed; `mix test --only e2e` 34 passed.
- Tests, with base 8be1a6c results (hand-run in a scratch detached worktree):
  - `test/switchback/paths/study_days_test.exs`, new behaviour: 6 of 6 fail (`strip/4` undefined).
  - `test/switchback/paths/progress_test.exs`, new behaviour plus a rule change: the `week_sum/2` case and both `Paths.load/2` cases fail.
  - `test/switchback/coach/tools_test.exs`, new behaviour: the non-role stack case fails.
  - `test/switchback_web/live/progress_live_test.exs`, new behaviour plus rule changes (link text, `#session-card`, no Behind): day one card and chart, day-one strip, Ctrl+Enter, the table, the Undo-after-early cases and the done-early link text fail.
  - `test/switchback_web/components/charts_test.exs`, rule change (Behind and missed bar removed): all four fail at base on the dropped `behind` attribute.
  - `test/switchback_web/progress_view_test.exs`, new module: fails at base.
- Remaining differences from the mockup:
  - "What it covers" is "From level H to T." (no per-skill prose in the data).
  - No Estimate tag.
  - The early-completion question does not name the new finish date; the after-state does.
  - The "interchange" ring and the "Shortened by what you know" key are not on Progress rows (rows carry no helper).
  - The strip's letters follow the real weekday, not a Monday start.
  - The step-end state was not shot separately.
  - Dev shots are in the scratchpad `shots/progress-*.png`.
- Left for B and C: the coach on open and D15, README and work log (B); motion, including the Progress rows' hover and the row/total tweens (C). Row hover on the Progress table is already a background change. No Playwright e2e for Ctrl+Enter was added: it was checked by hand with Playwright and by `render_hook`; D (evidence) can add one with a hand-captured red run.

**Chunk B (coach on open).** Commits 96653c4 (code, tests, owner-todo, decisions) and b55ee81 (D15 in `.worklog/README.md` and README.md, `Decision: D15`; worklog stays at 196 lines). `CoachPage` has a per-page `empty` text and `empty/1` (unknown page falls back to the profile's CV line). `#coach-empty` carries `data-page` and shows that line plus the starters (new `CoachComponents.starter_list/1`, shared with the divider) while the log is empty, no divider shows and the AI is on; AI off shows neither. The `starter` event accepts the divider's page, or the open page before any turn. Tests in `coach_live_test.exs` (rule changes, behaviour class): fresh Gap load shows Gap's starters and line and not the CV line; Skill profile keeps the CV line and starters; an opening starter is sent and removed; AI off shows no starters (guard, passes at base). Hand-run at base 8be1a6c: 3 of the 4 new tests fail (fresh load, opening starter, profile CV line), 56/59 pass. No coach_page_test added. `coach_live.ex` is 481 lines. precommit 1068 passed; e2e 34 passed.

Coordinator notes:
- **Base SHA.** At claim, set it to TASK-113's merge commit on the feature branch.
- **New files.** If one is needed, add its exact path to `Files modified` before the first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. E2E files need a hand capture. Never pad a test to satisfy the check.

**Chunk C (motion).** Commits 8ef537b (code, decisions) and the test-tightening commit after it, on feat/FEAT-001/TASK-114.
- Rows enter and exit: `row_enter/0` (a `sb:row-in` event from `phx-mounted`), a `.RowMotion` hook that ignores the first render's rows and runs a 4 px fade as a Web Animation, and `row_exit/0` on `phx-remove`. On Skill profile rows and the family heads, and on the goal skills.
- Save tick: the toast's check is an inline stroke path drawn in. The toast hook washes the applied row's cells in the family colour (`wash`, `wash_kind`; profile_live passes them for a `:revert_profile` toast).
- Tweens: a `tween/1` component with a `.Tween` hook on `#route-saves-hours`, `#steps-total-hours`, `#path-saved-hours` and `#finish-date-text` (a crossfade). It never runs on first render or under reduced motion, ends on the server's text, and sets `aria-busy` on a live-region ancestor.
- Chapter crossfade: `.Chapter` hook on `#chapter`; a flag on `<html>` tells the first load from live navigation.
- Hover: Path step rows gained a background-only hover and focus; profile rows also on focus-within. The other rows already complied.
- Reduced motion: every hook checks `matchMedia`; the tick and the draw-in fall under the global rule.
- Tests (class, base 8be1a6c result): `test/e2e/motion_and_theme_test.exs`, new behaviour, five new cases, all five fail at base (hand-captured in a scratch detached worktree); the two E8 draw-in cases still pass. e2e 39 passed; precommit 1068 passed.
- Line counts: gap_live.ex 481, path_live.ex 384, progress_live.ex 355, coach_live.ex 481.
- Not done: Gap's lede saving is not tweened (`gap_components.ex` is outside the scope). The chapter fade has no first-load fade, and none from a page with no chapter. Not eyeballed with screenshots.
- Follow-up (5b1a5ff and the log commit after it): the tween hook sets `data-tweening` while a count runs (never under reduced motion) and the two tween tests wait on it, with no `Process.sleep`; the reduced-motion case also asserts the attribute never appeared. The goal-row fade test failed once in the first run, so it now waits in the page (rAF poll, 3 s deadline) for the row's animation. Gap's lede saving is tweened (`#gap-saved-hours`), with a LiveView assertion on its value. Motion file: 5 runs in a row, 7 passed each. Full e2e: 3 runs, 39 passed each; precommit 1068 passed. No sandbox error in the three e2e runs.
- Shots at 1440x900 after live navigation (scratchpad `shots/motion-*.png`): Skill profile, Goal, Gap, Path and Progress all settled, nothing half-faded, no row hidden or offset, totals correct (Gap lede 60 h, Path 8 steps, Progress 3 of 9). The Saved toast shows its drawn check at 250 ms and 750 ms, with the saved row washed at 250 ms.

**Chunk D (evidence and merge, coordinator).**
- **Scope records.** The task's scope was widened three times:
  - at claim (18b06df);
  - before chunk C, with `path_live`, `goal_live` and `profile_live` (76fbb50). The coordinator also committed a format fix, 91ca1c0, for chunk B's `coach_page.ex`.
  - after chunk C, with `gap_components` (dd70bcb).
- **red-run.sh** over the 8 changed unit and LiveView test files at 8be1a6c: RED confirmed, exit 1 in 22 s; the 8 entries are in the block below.
- **Failing cases at the base.** red-run.sh names none, so each file was also run by hand:
  - Chunk A's six files and chunk B's `coach_live_test`, with the results recorded above.
  - `gap_live_test`, run by the coordinator: "a step shows the known skill that shortens it, and the totals are the plan's" fails; 28 of 29 pass.
- **E2E.** Chunk C hand-captured `test/e2e/motion_and_theme_test.exs` at 8be1a6c. Its five new cases fail there, and the two old E8 draw-in cases pass. red-run.sh cannot run e2e files.
- **Merge.** `--no-ff` at 09828ea. In the main tree after the merge:
  - `mix test --warnings-as-errors`: 1068 passed (17 doctests, 20 properties, 1031 tests), 63 excluded, 0 failures;
  - `mix test --only e2e`: 39 passed, 0 failures.
- **Line counts.** `progress_live.ex` 355 (456 at claim), `coach_live.ex` 481, `gap_live.ex` 481 (unchanged), `tools.ex` 578.
- **Carried to TASK-115:** the Progress mockup differences, now on its known-differences list.
- **Carried to the Group 18 review:** the goal-row e2e ends right after Undo while GoalLive is still reloading. That logs harmless "owner exited" sandbox errors; no run failed.

## Commits
18b06df02bd04d474d75d16c01cb72be449e0f27
9d7e7c8f6d566a8c8fc94b905c72f52f097a2152
11b7dd99d235cbdc0ace4a0a63e0b110ebfb9ab7
69d001e65a02dcac4bfc42b9968b627fef9ab634
56c51d75fc0b8c12fc460dc55e96816b50000864
7d576a18c559bc4e5c80a2a826dde7b8b645b8ea
96653c44451654db9f98ed832581b2cfd52858c7
b55ee81080799a876be96c3485e846a9cebdbccd
91ca1c05c1311fbdb0f3818a1c20f5c83e2643b7
76fbb50c14a14832af9d24c26bf676a955427ddc
8ef537b88dc31fe910a8f0e0bf1a84769f916933
e94138105f2cc7b1518fd9a7a875c2598c49a7e2
dd70bcbf39a7f5d39383eab51527984b6c9cb64f
5b1a5ff41124b9ef2d07210f8f3a1aa79875cd56
fe6c382bb69d0edc5191611cb04ef99e23e2cf18
09828ea0190d88f5429972ea8ac2945e3cdf4333
4cc789586c8eabc97204d6032a69adf6763e5d8d
1888cc04a3f6f16b017e49d88ee2e5dcc949837a

GROUP-18 rework (2026-12-08):
- **Fix 1.** coach_live `starter` evaluated `(page && can_send?) and …`, which raised BadBooleanError when page was nil, as on a second click after the turn. It now reads `page != nil and …`. The coach_live_test "a starter clicked again after its turn…" failed at the base (RED by red-run.sh).
- **Fix 5.** In motion_and_theme_test, the chapter test's `>= 0` could never fail. The `animate` watcher is now a Playwright init script (`BrowserContext.add_init_script`), so it records from the first load, and `"chapter"` must be absent after the first load.
- **Fix 6.** The row test now refutes any `goal-skill-*` entry after the first render, and requires that only the put-back row fades in.
- **E2E hand captures.**
  - With the chapter's `!arrived` guard removed, the chapter test fails.
  - A mutant that fades every first-render row (`root.querySelectorAll("[phx-mounted]").forEach(onEnter)`) fails the row test with "Expected false or nil, got true".
  - Both mutants were reverted, and the file passes 7 of 7.
- **Finding.** Removing only the `ready` flag does not make first-render rows fade: the hook attaches its listener after their `phx-mounted` has fired. The flag is kept as a guard.
- **Results.** Precommit passes at 1111. The rework commit is 4cc7895, merged at 1888cc0.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8be1a6c6335861b71aea6ccfdd11fa8315feee89
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8be1a6c6335861b71aea6ccfdd11fa8315feee89`; 8 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 22s
  - captured-by: scripts/red-run.sh at 2026-12-07T23:50:52Z
- red-run: test/switchback/paths/progress_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8be1a6c6335861b71aea6ccfdd11fa8315feee89
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8be1a6c6335861b71aea6ccfdd11fa8315feee89`; 8 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 22s
  - captured-by: scripts/red-run.sh at 2026-12-07T23:50:52Z
- red-run: test/switchback/paths/study_days_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8be1a6c6335861b71aea6ccfdd11fa8315feee89
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8be1a6c6335861b71aea6ccfdd11fa8315feee89`; 8 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 22s
  - captured-by: scripts/red-run.sh at 2026-12-07T23:50:52Z
- red-run: test/switchback_web/components/charts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8be1a6c6335861b71aea6ccfdd11fa8315feee89
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8be1a6c6335861b71aea6ccfdd11fa8315feee89`; 8 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 22s
  - captured-by: scripts/red-run.sh at 2026-12-07T23:50:52Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8be1a6c6335861b71aea6ccfdd11fa8315feee89
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8be1a6c6335861b71aea6ccfdd11fa8315feee89`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 37s
  - captured-by: scripts/red-run.sh at 2026-12-08T01:48:23Z
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8be1a6c6335861b71aea6ccfdd11fa8315feee89
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8be1a6c6335861b71aea6ccfdd11fa8315feee89`; 8 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 22s
  - captured-by: scripts/red-run.sh at 2026-12-07T23:50:52Z
- red-run: test/switchback_web/live/progress_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8be1a6c6335861b71aea6ccfdd11fa8315feee89
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8be1a6c6335861b71aea6ccfdd11fa8315feee89`; 8 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 22s
  - captured-by: scripts/red-run.sh at 2026-12-07T23:50:52Z
- red-run: test/switchback_web/progress_view_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8be1a6c6335861b71aea6ccfdd11fa8315feee89
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `8be1a6c6335861b71aea6ccfdd11fa8315feee89`; 8 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 22s
  - captured-by: scripts/red-run.sh at 2026-12-07T23:50:52Z
<!-- red-run.sh:end -->
