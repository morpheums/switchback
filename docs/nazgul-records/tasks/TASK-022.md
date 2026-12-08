---
status: DONE
---
# TASK-022: Custom skills and the Gap analysis page

## Metadata
- **ID**: TASK-022
- **Group**: 4
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-015, TASK-021
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/live/gap_live.ex", "test/switchback_web/live/gap_live_test.exs", "lib/switchback/skills.ex", "lib/switchback_web/router.ex", "test/switchback/skills_test.exs"]
- **Wave**: 12
- **Traces to**: R2, AC1; design 2 (Gap analysis), 5.3, 5.8 #4
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 89403f20a517e9dbcd5f9a6ad5b76a644a1c7568
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
- 8a5572b69ad5b4c68f4359fe73ff2f54e3f34733 Add failing tests for custom skills and the Gap analysis page
- 64118b6828f41ea11678d85419b601808c9fb668 Fix the custom skill undo test to read the id before the undo
- 36c78caa6747610297ad4402a021a37dbd1ca990 Let custom skills carry hard prerequisites and list a learner's own
- ea3ae5ba4337821e2a4334e9c93d237642c26056 Add the Gap analysis page at /gap
- e89f8fd815aabeeb7ce532d86f7c7d7afab80277 Reuse an undone custom skill by name and give custom skills the concept glyph (coordinator fix)
- e81b96689a0e72249f92d4aa6423693fefd598f5 Test that a failed undo is reported (retry 1)
- e2f76cd8607699639240b137227d254c760bd799 Report a failed undo and link Learning path with ~p (retry 1)

## Case-level check for the Group 4 round-2 QA finding (coordinator, 2026-12-05)
The red-run block below is file-level, because the runner names no case. For the round-2 fix the coordinator ran the single test at the test-first commit e81b966, which comes before the fix e2f76cd, in a detached worktree:
`mix test --exit-status 1 test/switchback_web/live/gap_live_test.exs:202`
Result: `1) test a failed Undo tells the person and changes nothing (SwitchbackWeb.GapLiveTest)`, `Assertion with =~ failed`, `code: assert render(view) =~ "Could not undo that. Nothing changed."`, at `gap_live_test.exs:217`. Result 0/1 passed. At the merge (after e2f76cd) the same test passes, as part of a full suite of 603 that all pass.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 89403f20a517e9dbcd5f9a6ad5b76a644a1c7568
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills_test.exs` in a detached worktree at `89403f20a517e9dbcd5f9a6ad5b76a644a1c7568`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 26s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:23:47Z
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 89403f20a517e9dbcd5f9a6ad5b76a644a1c7568
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/gap_live_test.exs` in a detached worktree at `89403f20a517e9dbcd5f9a6ad5b76a644a1c7568`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:23:51Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
`Skills.create_custom_skill(scope, attrs)` (name, category, base hours, prerequisites; owned by that learner only, design 5.3) and `Skills.graph(scope)` now includes that learner's custom skills.
`GapLive` at `/gap`, heading "Gap analysis": each goal skill missing, partial or held, prerequisites added automatically labelled as such, add and remove a goal skill, add a custom skill through a form. TASK-030 adds route rows, which replaced the old skill-graph map; leave its slot as the page's hero.

**Look (owner-approved 2026-12-05):** build to the book look in DESIGN.md:
- the shell from TASK-062, with the running head and one continue field ("Next: your learning path");
- Clean and readable, Standing rule 12;
- every Gap state in `docs/design/states.html`: no goal, nothing to learn, a skill removed with an Undo toast, a custom skill added, and the custom-skill form with its "N things to fix" summary;
- error hierarchy DESIGN 3.29.

Custom skills derive their fallback glyph from `kind`; do not add an `icon` field, which is TASK-064's.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Page follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) and the accepted UX-n items for Gap analysis
- [ ] LiveView test (no AI): add and remove a goal skill and add a custom skill; the gap list updates
- [ ] A custom skill of learner A never appears in learner B's graph (context test)

## Pattern Reference
- lib/switchback_web/live/goal_live.ex (TASK-015)
- lib/switchback/skills.ex (TASK-004)

## File Scope

**Creates**:
- lib/switchback_web/live/gap_live.ex
- test/switchback_web/live/gap_live_test.exs

**Modifies**:
- lib/switchback/skills.ex
- lib/switchback_web/router.ex
- test/switchback/skills_test.exs

## Traceability
- **PRD Acceptance Criteria**: R2, AC1; design 2 (Gap analysis), 5.3, 5.8 #4
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Implementation Notes
- `Skills.create_custom_skill/2` takes an optional `:prerequisites` list of visible skill ids, stored as hard prerequisites in one transaction; an id the learner cannot see returns `{:error, :unknown_prerequisite}` and nothing is stored. `Skills.list_custom_skills/1` is new.
- `GapLive` at `/gap` reads the gap and hours from `Paths.current/1`. The table sits in `#route-rows-slot` for TASK-030 to replace; held skills fold into one "Already at target, skipped" line. Remove and add-custom each show an Undo toast in a status region; a failed custom form shows the "N things to fix" summary that takes focus.
- Custom skills show a glyph chosen from `kind` and a "Custom" chip; no `icon` field.
- The continue field links to `/path` through `unverified_path`. When nothing is left to learn it reads "First: raise a target" and links to Goal (the board is silent on this).
- Table columns are Skill, Status, Have to need, Why it is here, Time, Remove. Not all columns of the board's route rows are built; that table is TASK-030.
- Gates: compile, credo --strict, format check, mix test (431 passed) and mix precommit pass.

## Review Results

### Attempt 1
