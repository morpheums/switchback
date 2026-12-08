---
status: DONE
---
# TASK-027: Progress check page: today's session, done, next, path-changed banner

## Metadata
- **ID**: TASK-027
- **Group**: 5
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-026
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/live/progress_live.ex", "test/switchback_web/live/progress_live_test.exs", "lib/switchback_web/router.ex", "lib/switchback_web/live/gap_live.ex", "lib/switchback_web/live/path_live.ex", "lib/switchback/paths.ex", "test/switchback/paths/progress_test.exs", "lib/switchback_web/components/plan_components.ex"]
- **Wave**: 16
- **Traces to**: R4, AC1; design 2 (Progress check), 5.5, 5.8 #6 #7
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: c80f0bda0c943ed2eb2016edd1cdeb3cf54a46c8
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
- 4e760d498f9026e1c99e235b9d403d79028a6341 failing ProgressLive tests
- 57f345633ecc9a5edc4156cd5db5e4534b58aa7e failing Paths undo_session/session_days tests
- fd2981a8c8d0e0cba786977e72e64ad6052ba469 Paths.undo_session and Paths.session_days
- f005cefd95bcc451078fbcdbe5f57d8693de68a8 path-changed banner moved to PlanComponents
- 27082094994535668c86d51d73d35a4386d47b6a Paths.progress and StudyDays; vacuous refute fixed
- fe0280f77d484782bce737dddb2dfeb4eddfceb1 ProgressLive and the /progress route
- e68c0b017de41bdf612860dcb5caa6e976c1c2a7 Gap subscribes to plan changes

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/progress_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: c80f0bda0c943ed2eb2016edd1cdeb3cf54a46c8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/progress_live_test.exs` in a detached worktree at `c80f0bda0c943ed2eb2016edd1cdeb3cf54a46c8`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 7s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:32:40Z
- red-run: test/switchback/paths/progress_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: c80f0bda0c943ed2eb2016edd1cdeb3cf54a46c8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/paths/progress_test.exs` in a detached worktree at `c80f0bda0c943ed2eb2016edd1cdeb3cf54a46c8`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 8s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:32:31Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
`ProgressLive` at `/progress`, heading "Progress check": today's session (step, 20 minutes, session n of m), "Done for today", the "done, or need more?" prompt when the planned time is used, "Done early" always available, what is next, a completed step raising the profile, and the path-changed banner showing kept, added, removed and moved from the diff. Pages that show the plan (Gap, Path, Progress) update live through `Paths.subscribe/1`; add the subscription to Gap and Path here too if it is a one-line change, and list them in the Implementation Log.

**Look (owner-approved 2026-12-05).** Build to the book look in DESIGN.md:
- the shell, running head and one continue field, following `gap_live.ex` and `path_live.ex`;
- Clean and readable (Standing rule 12): "Done against planned" is a real table with right-aligned tabular figures;
- every Progress check state in `docs/design/states.html`, worded exactly as there: before a path, today's session, session logged, "Done, or need more?", done early (confirm and saved), session not saved, coming back after missed days, and finished;
- the error hierarchy in DESIGN 3.29.

`Paths.record_session/2`, `session_state/2` and `complete_step/2` already exist; use them.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Page follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) and the accepted UX-n items for Progress check and Path changed
- [ ] LiveView test (no AI): Done for today logs a session; completing a step shows the next step and the diff banner
- [ ] A change made in one LiveView reaches another open page through PubSub (test with two views)

## Pattern Reference
- lib/switchback_web/live/path_live.ex (TASK-023)
- AGENTS.md 'LiveView tests'

## File Scope

**Creates**:
- lib/switchback_web/live/progress_live.ex
- test/switchback_web/live/progress_live_test.exs

**Modifies**:
- lib/switchback_web/router.ex

## Traceability
- **PRD Acceptance Criteria**: R4, AC1; design 2 (Progress check), 5.5, 5.8 #6 #7
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Implementation Notes: Pages updated live via Paths.subscribe: Progress (new), Gap (added, handle_info reloads), Path (already). Banner moved to SwitchbackWeb.PlanComponents (path_banner/1, banner/4, change_text/2, date/1, count/2) and used by Path and Progress. Added Paths.undo_session/2 and session_days/1 (undo does not broadcast, as record_session does not; versions ignore logged progress). Judgment calls: "Need more time" only hides the prompt (no date movement, no domain support); missed = study days strictly between last logged day and today; Behind = study days from first session to yesterday with no session; week strip = the 7 days ending today (not Mon to Sun) so it always holds today and the recent days; "Last week x of y" counts logged days over study days from the first session in that window; finished line uses the version with the most hours for steps/hours and first/last session days for dates; no-path meta "Steps and hours come from your gap analysis."; the Today meta line sits in the continue field's action row with a negative margin because continue_field has no meta id and core_components is out of scope; table lists only steps still to learn, with no skill icons. Not built: the "Focus:" line, skill icons in the table, and "Need more time" moving later dates.

### Attempt 2 (GROUP-5 round 1)
Moved session, rows, strip, week sum, behind and next-session logic into Paths.progress/3 and the pure Paths.StudyDays (shared with missed_days/4). ProgressLive only assigns and formats. Refute #done-today and #done-early. Chart rendering stays in charts.ex. Also touched: lib/switchback/paths.ex, lib/switchback/paths/study_days.ex, test/switchback/paths/progress_test.exs.

## Review Results

### Attempt 1
