---
status: DONE
---
# TASK-024: Session log and step completion in Paths

## Metadata
- **ID**: TASK-024
- **Group**: 5
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-021
- **Delegates to**: none
- **Files modified**: ["lib/switchback/paths/session_log.ex", "priv/repo/migrations/*_create_session_logs.exs", "test/switchback/paths/progress_test.exs", "lib/switchback/paths.ex", "lib/switchback/planning.ex"]
- **Wave**: 14
- **Traces to**: R4, AC1; design 5.5, 6.1
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: f3fcaa57cbfb66100c821e72b8fcd44a25e9c4e5
- **UI task**: no

## Commits
8bdf08332ec287f98dfa0e8419904898d7b226b8
146dc6cd39f58274824c1a2149fe2f0fdf43fe84
ada90dfddf9e26258c0dc4072424d5e332418e4b
8a75ac66bcfa63387baaf193c11d67fa075d5105
98bc4d7c672673b248373bae27c267783fe40d6e

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/paths/progress_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: f3fcaa57cbfb66100c821e72b8fcd44a25e9c4e5
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/paths/progress_test.exs` in a detached worktree at `f3fcaa57cbfb66100c821e72b8fcd44a25e9c4e5`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 49s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:58:10Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
`SessionLog`: learner_id, skill_id, on (date), minutes. Progress is keyed by skill, not by step row (design 6.1). `Paths.record_session(scope, today)` logs one session against the current step; `Paths.session_state(scope, today)` says whether the planned time for the step is used ("done, or need more?"); `Paths.complete_step(scope, skill_id)` raises that skill's level in the profile to the target (through `Learners`). `Paths.current/1` feeds minutes logged per skill into `Planning.plan/5`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Recording a session moves the remaining hours and, when planned time is used, session_state asks done-or-more
- [ ] Completing a step raises the profile level and the step shows as done (level_at_add kept)
- [ ] Progress survives a replan: reordering keeps logged minutes on the same skill (test)

## Pattern Reference
- lib/switchback/paths.ex (TASK-021)
- lib/switchback/learners/profile_skill.ex (TASK-011)

## File Scope

**Creates**:
- lib/switchback/paths/session_log.ex
- priv/repo/migrations/*_create_session_logs.exs
- test/switchback/paths/progress_test.exs

**Modifies**:
- lib/switchback/paths.ex
- lib/switchback/planning.ex

## Traceability
- **PRD Acceptance Criteria**: R4, AC1; design 5.5, 6.1
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
