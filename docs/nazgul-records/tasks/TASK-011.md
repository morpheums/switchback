---
status: DONE
---
# TASK-011: Profile skills: schema and Learners functions

## Metadata
- **ID**: TASK-011
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-009
- **Delegates to**: none
- **Files modified**: ["lib/switchback/learners/profile_skill.ex", "priv/repo/migrations/*_create_profile_skills.exs", "test/switchback/learners/profile_skills_test.exs", "lib/switchback/learners.ex"]
- **Wave**: 5
- **Traces to**: R1, AC1; design 5.2, 6.1
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T14:55:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 825f078835d253c0dbb2c49fb3eefdbaf2830a2c
- **UI task**: no

## Commits
bc5c3959de16f9dc688a3629820da02c040bca1f
32c9e3d58d6702f42835230c2d7e8d0a3fb5092e
1775f7b6efedbded74986c896253f232f78b7d55

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/learners/profile_skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 825f078835d253c0dbb2c49fb3eefdbaf2830a2c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/profile_skills_test.exs` in a detached worktree at `825f078835d253c0dbb2c49fb3eefdbaf2830a2c`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 1s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:27:55Z
<!-- red-run.sh:end -->

## Merge Evidence
- merge TASK-011: 3f87f99; GROUP-3 review fixes merge: da42938 (round 2 approved)

## Description
`ProfileSkill`: learner_id (set programmatically, never cast), skill_id, level (1..5, novice to expert, design 13), years, last_used_on, source (Ecto.Enum: manual, github, cv, answer, coach), confidence (0..100), evidence (text), confirmed (boolean). One row per learner and skill (unique index).
`Learners.list_profile/1`, `put_profile_skill/2` (insert or update), `remove_profile_skill/2`, `confirm_profile_skill/2`, `confirm_all/1`. All take the scope first and can only touch that learner's rows. Every proposed skill must exist in the graph (or be the learner's own custom skill) before it is saved (design 5.2).

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Changesets validate level, years and source; learner_id is never cast
- [ ] Scope isolation test: learner A cannot read or change learner B's profile rows
- [ ] Confirm one and confirm all clear the inferred mark

## Pattern Reference
- lib/switchback/learners.ex (TASK-009)
- test/support/data_case.ex
- AGENTS.md 'Ecto Guidelines'

## File Scope

**Creates**:
- lib/switchback/learners/profile_skill.ex
- priv/repo/migrations/*_create_profile_skills.exs
- test/switchback/learners/profile_skills_test.exs

**Modifies**:
- lib/switchback/learners.ex

## Traceability
- **PRD Acceptance Criteria**: R1, AC1; design 5.2, 6.1
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
