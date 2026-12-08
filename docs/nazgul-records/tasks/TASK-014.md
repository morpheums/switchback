---
status: DONE
---
# TASK-014: Skill profile page: manual entry, levels, evidence, confirm

## Metadata
- **ID**: TASK-014
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-011, TASK-013
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/live/profile_live.ex", "test/switchback_web/live/profile_live_test.exs", "lib/switchback_web/router.ex"]
- **Wave**: 7
- **Traces to**: R1, AC1; design 2 (Skill profile), 5.1 step 2, 5.2, 5.8 #2
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 22841cf9ba22996d38ece7c10a8e8b0328b2bcec
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
5419d226f356ae035a3563027de6a33b1a77a507
cc43549e6fd1c16fc14f7c58027cbd7b41c31b1f

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 22841cf9ba22996d38ece7c10a8e8b0328b2bcec
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/profile_live_test.exs` in a detached worktree at `22841cf9ba22996d38ece7c10a8e8b0328b2bcec`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 2s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:28:04Z
<!-- red-run.sh:end -->

## Merge Evidence
- merge TASK-014: 03840e1; GROUP-3 review fixes merge: da42938 (round 2 approved)

## Description
`ProfileLive` at `/profile`, heading "Skill profile" (the rubric's name, design 11). Add a skill by search, set level and years, remove, confirm one or all, source tags (GitHub, CV, your answer, manual), evidence line per skill, home stack. Streams for the skill list; forms through `to_form/2` with ids. All work goes through `Learners` (no business logic in the LiveView).

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Page follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) and the accepted UX-n items for Skill profile
- [ ] LiveView test (no AI): add, change level, remove and confirm-all work by element ids
- [ ] No business logic in the LiveView; every change calls a `Learners` function with the scope

## Pattern Reference
- lib/switchback_web/live/start_live.ex (TASK-013)
- AGENTS.md 'LiveView streams' and 'Form handling'

## File Scope

**Creates**:
- lib/switchback_web/live/profile_live.ex
- test/switchback_web/live/profile_live_test.exs

**Modifies**:
- lib/switchback_web/router.ex

## Traceability
- **PRD Acceptance Criteria**: R1, AC1; design 2 (Skill profile), 5.1 step 2, 5.2, 5.8 #2
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 2 (group 3 review fixes)
The ProfileLive fixes landed in 52cfb1317866b14186d580229229c2e7de88b80e, which also fixes GoalLive. That commit is listed under TASK-015, because it changes goal_live_test.exs; this task's own test commit is cc43549.

### Attempt 1

## Review Results

### Attempt 1
