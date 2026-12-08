---
status: DONE
---
# TASK-057: impeccable critique and polish on the rendered pages (coordinator-run)

## Metadata
- **ID**: TASK-057
- **Group**: 9
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-056
- **Delegates to**: none
- **Files modified**: ["assets/css/app.css", "lib/switchback_web/components/core_components.ex", "lib/switchback_web/components/layouts.ex", "docs/owner-todo.md", "docs/agent-decisions.md", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/live/goal_live.ex", "lib/switchback_web/live/gap_live.ex", "lib/switchback_web/live/path_live.ex", "lib/switchback_web/live/progress_live.ex", "lib/switchback_web/live/start_live.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/components/route_rows.ex", "lib/switchback_web/components/charts.ex", "lib/switchback_web/components/schedule_chart.ex", "lib/switchback_web/components/plan_components.ex", "lib/switchback_web/learner_auth.ex", "lib/switchback/planning/schedule_view.ex", "test/switchback/planning/schedule_view_test.exs", "test/switchback_web/**/*_test.exs"]
- **Wave**: 43
- **Traces to**: AC4; design 6.4 (impeccable workflow), 9 P2
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 525650465868320fa6fa8c3087a3f6dd29d46652
- **Executor**: coordinator (main session, needs the impeccable skill; implementers must not claim it)
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
8c726ca
4d94bc72d0989f8f9b6a988afac607b5745077df
6500198583551b54480245963986f65f058ed81c
6abdb5d4356765e4fc352eeb8de18c9fce7f7890

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/layouts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 525650465868320fa6fa8c3087a3f6dd29d46652
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/layouts_test.exs` in a detached worktree at `525650465868320fa6fa8c3087a3f6dd29d46652`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 4s
  - captured-by: scripts/red-run.sh at 2026-12-06T01:18:50Z
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 525650465868320fa6fa8c3087a3f6dd29d46652
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/path_live_test.exs` in a detached worktree at `525650465868320fa6fa8c3087a3f6dd29d46652`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-06T01:18:56Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 525650465868320fa6fa8c3087a3f6dd29d46652
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/profile_live_test.exs` in a detached worktree at `525650465868320fa6fa8c3087a3f6dd29d46652`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-06T01:28:53Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 525650465868320fa6fa8c3087a3f6dd29d46652
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coach_live_test.exs` in a detached worktree at `525650465868320fa6fa8c3087a3f6dd29d46652`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 44s
  - captured-by: scripts/red-run.sh at 2026-12-06T01:28:40Z
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 525650465868320fa6fa8c3087a3f6dd29d46652
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/gap_live_test.exs` in a detached worktree at `525650465868320fa6fa8c3087a3f6dd29d46652`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-06T01:28:46Z
- red-run: test/switchback/planning/schedule_view_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 525650465868320fa6fa8c3087a3f6dd29d46652
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/schedule_view_test.exs` in a detached worktree at `525650465868320fa6fa8c3087a3f6dd29d46652`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 26s
  - captured-by: scripts/red-run.sh at 2026-12-06T01:30:26Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
EXECUTOR NOTE: coordinator-run (the impeccable skill needs the Skill tool). An implementer dispatched to it must hand it back to the coordinator. Run impeccable `critique` and `polish` on the rendered pages of the keyless dev server, then its detector once against the running app (its per-edit hook does not watch .heex, design 6.4). Fix what it finds within the revised look; other template files may be touched for its findings and are listed in the Implementation Log. Record anything needing the owner in docs/owner-todo.md.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

Carried in from TASK-052 (coordinator, 2026-12-05): `distance_meter` in `lib/switchback_web/components/core_components.ex` is now dead code. `DistanceBadge.badge/1` replaced it on the Goal page and in the running head. Delete it, along with any CSS that only it uses.

## Acceptance Criteria
- [ ] Critique findings are listed in the Implementation Log with what was fixed
- [ ] The detector run reports no open issues, or each remaining one has a reason
- [ ] `mix precommit` passes after the polish

## Pattern Reference
- DESIGN.md
- docs/design/improvements.md

## File Scope

**Creates**:
- none

**Modifies**:
- assets/css/app.css
- lib/switchback_web/components/core_components.ex
- lib/switchback_web/components/layouts.ex
- docs/owner-todo.md

## Traceability
- **PRD Acceptance Criteria**: AC4; design 6.4 (impeccable workflow), 9 P2
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

Part 1 (implementer, commit 4d94bc7 on top of merge b0eb04d; diff in reviews/TASK-057/diff-part1.patch):
- F1 fixed: `Layouts.stage_facts/1` (profile rows, goal plus stored version) and pure `Layouts.stage_marks/2`; every stage page assigns `marks` in its `load`, so events refresh it. Unit tests in layouts_test.exs; LiveView tests in profile_live_test.exs and path_live_test.exs.
- F4 fixed: off days are plain muted numbers, hatch only on missed, `#week-key` legend added; label now "Last 7 days" (the strip is the last seven days, not the calendar week).
- F12 fixed in code (`current_number/1`); the output is unchanged because the session step is always the first row left to learn.
- F9 fixed: `#today-tag` after the current step's name.
- F27 fixed: "Needed first" under the name on the prerequisite row (beside it, it cut the name off).
- F7 fixed: `up_hint`/`down_hint` per row, shown in the Move buttons (title and visible text) for an adjacent prerequisite; the move stays allowed.
- F29 partly: badge and arrows in the gap and path rows were already aria-hidden; the Path level cell arrow now has a sr " to ".
- F28 fixed: `relative` on five overflow wrappers (profile, goal, path steps, charts, schedule_chart).
- F10 fixed: under 760 px only the current tab shows its label; the others stay number-only with sr labels.
- Files touched beyond the listed ones: none. Test count 713 (681 tests); one coach_live_test case failed once in a full run and passed on rerun (unrelated timing).

Part 2 (implementer, commit 6500198; diff in reviews/TASK-057/diff-part2.patch):
- Week key: the fake "12" item removed; Session done and Missed stay. Fixed.
- F8 fixed: `#coach-empty` not rendered when off; notice second sentence page-neutral; "Everything else works" said once (placeholder is "The AI coach is off."). DESIGN.md 777 still has the old wording (noted in agent-decisions).
- F15 fixed: `#github-import-toggle` "Read GitHub" in the card head when skills exist; well is a sunken tint, open while empty, importing, reporting or erring. Ids kept.
- F16 fixed: one sentence in Start and Profile, "an import uses about 12 of GitHub's 60 requests an hour" (2 API calls plus up to 10 tree calls; manifests come from raw.githubusercontent.com).
- F17 fixed: running head strips "Learn " ("to Elixir").
- F20 fixed: `GapLive.standing/1` drops zero clauses; unit test for the combinations.
- F21 fixed: solid plum badges in the Path steps list, Needs-first chips and Progress table (amber for partial in the Path list); skill icons added to the Path steps list.
- F22 fixed: weekly gridlines kept (DESIGN.md) at 55% strength.
- F23 partly: short year at a narrow January tick; year on Path steps list date ranges that cross a year. NOT fixed: bar labels, bar sentences and aria in `lib/switchback/planning/schedule_view.ex`, outside the file list (scope guard blocked the edit). Two-line fix: `short/1` gains the year when start and end years differ.
- F24 fixed: Needs first 19%, Step 18%.
- F26 fixed: Years and Last used columns collapse to width 0 when every row is empty (table data attributes); test added.
- F30 fixed: disabled CV zone reads "Reading a CV needs the AI coach". F31 fixed: "Sessions".
- Tests: 716 (684 tests, 14 doctests, 18 properties); `mix precommit` clean. Red-run captured for coach_live_test, gap_live_test and profile_live_test.

Part 3 (coordinator, commit 6abdb5d; diff in reviews/TASK-057/diff-part3.patch):
- Coordinator widened Files modified to `schedule_view.ex` and its test. F23 is now fixed: a bar whose dates cross a year names both years in its label, sentence and aria. The test was written first, and red-run confirmed RED at the Base SHA.
- Critique: dual-agent (design review and detector). 31 findings, 24/40. The snapshot is `.impeccable/critique/2026-12-06T01-04-11Z__lib-switchback-web-live.md` in the worktree; it is not committed. F1, F4, F7, F8, F9, F10, F12, F15, F16, F17, F20 to F24 and F26 to F31 are fixed here (F29 partly: the badges and arrows were already aria-hidden). F2, F5, F6, F11, F13, F18 and F19, plus the continue-field follow-up to F1, went to TASK-059. F14 (a seed artifact) and the stage_facts query cost went to TASK-058. F3, the sample learner, went to docs/owner-todo.md. F25 was already on TASK-059.
- Detector, rerun once against the running app after the fixes (source scan of lib/switchback_web: 0 findings). Each signed-in page was scanned by tab id:
  - overused-font (Geist) and cream-palette (the warm endpaper) fire on every page. They stay: DESIGN.md pins the font and the endpaper.
  - repeating-stripes-gradient fires on /progress. It stays: the hatch now marks only missed days and their legend swatch, which is the approved "Missed" mark.
  - nested-cards on #github-import is gone (F15).
- `mix precommit`: 717 passed (14 doctests, 18 properties, 685 tests), credo clean.

## Review Results

### Attempt 1
