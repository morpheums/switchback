---
status: DONE
---
# TASK-002: Skill, prerequisite and transfer schemas with their migration

## Metadata
- **ID**: TASK-002
- **Group**: 1
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: none
- **Delegates to**: none
- **Files modified**: ["lib/switchback/skills/skill.ex", "lib/switchback/skills/prerequisite.ex", "lib/switchback/skills/transfer.ex", "priv/repo/migrations/*_create_skills.exs", "test/switchback/skills/schemas_test.exs"]
- **Wave**: 1
- **Traces to**: R2, R7; TRD Data; design 5.3, 6.1, 13
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T18:40:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: f27cded5d5f65661ec78b054182ce62e65fe1ec0
- **UI task**: no

## Commits
322c29f5a4ec68558701161305f94590b0ce7177
3ad55b1fa0a101aa8b9670b3f6505ea934fe8ce7
4ac470e542fa174d642883fc46493411706b4b7c
c1eaf929b8ce72aff76e0976e0a22d55351f08b2
20ec312ebb455c3cc9f998ad2a7f4e4d342709e9
a9fd90eba5d2eb2efc81a517ec6e961d99904364

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/skills/schemas_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: f27cded5d5f65661ec78b054182ce62e65fe1ec0
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills/schemas_test.exs` in a detached worktree at `f27cded5d5f65661ec78b054182ce62e65fe1ec0`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 17s
  - captured-by: scripts/red-run.sh at 2026-12-05T17:56:59Z
- red-run: test/switchback/skills/seed_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: f27cded5d5f65661ec78b054182ce62e65fe1ec0
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills/seed_test.exs` in a detached worktree at `f27cded5d5f65661ec78b054182ce62e65fe1ec0`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 1s
  - captured-by: scripts/red-run.sh at 2026-12-05T17:57:01Z
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: f27cded5d5f65661ec78b054182ce62e65fe1ec0
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills_test.exs` in a detached worktree at `f27cded5d5f65661ec78b054182ce62e65fe1ec0`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 2s
  - captured-by: scripts/red-run.sh at 2026-12-05T17:57:04Z
- red-run: test/switchback/learners_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: f27cded5d5f65661ec78b054182ce62e65fe1ec0
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners_test.exs` in a detached worktree at `f27cded5d5f65661ec78b054182ce62e65fe1ec0`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 16s
  - captured-by: scripts/red-run.sh at 2026-12-05T17:58:17Z
<!-- red-run.sh:end -->

## Merge Evidence

Merged to the feature branch in 9904fe4 (plain merge commit); group fixes in be5ded2.

## Description
Create the Ecto schemas behind `Switchback.Skills` (design 6.1) and one migration (`mix ecto.gen.migration create_skills`).
- `Skill`: name, slug (unique), kit_id (the id in skills.json, nullable), parent_id (taxonomy), kind (Ecto.Enum, e.g. language/framework/tool/practice/platform), base_hours, added_by_us (boolean: skills the kit lacks, design 5.3), category, learner_id (nullable: custom skills belong to one learner, design 5.3; the learners table comes in TASK-009, so add the column plain here).
- `Prerequisite`: skill_id, requires_id, strength (Ecto.Enum :hard | :recommended).
- `Transfer`: from_id, to_id, percent (1..90), note.
Changesets validate everything (design 7). Use `validate_number/3`. SQLite caveats (design 12): equality is case-sensitive so store slug lowercase; `foreign_key_constraint/3` may not fire, so test what the DB actually does. No decision trailer: SQLite is part of D1.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Migration runs up and down cleanly (`mix ecto.migrate`, `mix ecto.rollback`)
- [ ] Changeset tests cover valid and invalid input for all three schemas (DataCase, async: false)
- [ ] Skill slug uniqueness is enforced by a unique index and surfaced as a changeset error

## Pattern Reference
- test/support/data_case.ex:17-57 (DataCase, errors_on/1)
- AGENTS.md 'Ecto Guidelines'
- design 12 SQLite bullet

## File Scope

**Creates**:
- lib/switchback/skills/skill.ex
- lib/switchback/skills/prerequisite.ex
- lib/switchback/skills/transfer.ex
- priv/repo/migrations/*_create_skills.exs
- test/switchback/skills/schemas_test.exs

**Modifies**:
- none

## Traceability
- **PRD Acceptance Criteria**: R2, R7; TRD Data; design 5.3, 6.1, 13
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
GROUP-1 review: CHANGES_REQUESTED (security-reviewer, MEDIUM, confidence 82, cross-check CONFIRMED). Skill.changeset/2 casts learner_id, kit_id, added_by_us (and parent_id): remove them from cast and set via a seed-only path. Also fix validate_not_self on nil ids. Full list: nazgul/reviews/GROUP-1/consolidated-feedback.md
