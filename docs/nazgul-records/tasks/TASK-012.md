---
status: DONE
---
# TASK-012: Goal, goal skills and time budget: schema and Learners functions

## Metadata
- **ID**: TASK-012
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-011
- **Delegates to**: none
- **Files modified**: ["lib/switchback/learners/goal.ex", "lib/switchback/learners/goal_skill.ex", "priv/repo/migrations/*_create_goals.exs", "test/switchback/learners/goal_test.exs", "lib/switchback/learners.ex", "lib/switchback/learners/learner.ex"]
- **Wave**: 6
- **Traces to**: R1, R2; design 5.1 step 3, 5.3, 6.1
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T18:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 791c22de9aa9ae7cc3d62894115eea4b85c512ff
- **UI task**: no

## Commits
84d85f936a952f9c9b185204a6b046b54917dbc0
d5da2b5089257e2317d61303ec8cf3134d5656f4
1775f7b6efedbded74986c896253f232f78b7d55

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/learners/goal_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 791c22de9aa9ae7cc3d62894115eea4b85c512ff
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/goal_test.exs` in a detached worktree at `791c22de9aa9ae7cc3d62894115eea4b85c512ff`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 4s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:27:59Z
<!-- red-run.sh:end -->

## Merge Evidence
- merge TASK-012: 952bf65; GROUP-3 review fixes merge: da42938 (round 2 approved)

## Description
`Goal` (one per learner): kind (role, project, stack), title, template key, target stack (for distance). `GoalSkill`: skill_id, target_level, level_at_add (design 6.1: goal skills keep the level held when they were added, so completed steps stay visible as done), auto_added, removed (soft remove, so a removed prerequisite is not re-added).
`Learners.set_goal/2` (from a template, a stack, or manual), `add_goal_skill/2`, `remove_goal_skill/2`, `set_time_budget/2` (minutes per day, weekdays), `set_order_preferences/2`. Scope first; the same changesets serve the UI and the coach tools later.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Setting a goal from a template creates its goal skills with target levels and level_at_add
- [ ] Time budget validates minutes (e.g. 10..240) and weekdays (1..7, at least one)
- [ ] Scope isolation test for goals, as in TASK-011

## Pattern Reference
- lib/switchback/learners/profile_skill.ex (TASK-011)
- priv/data/goal_templates.json (TASK-004)

## File Scope

**Creates**:
- lib/switchback/learners/goal.ex
- lib/switchback/learners/goal_skill.ex
- priv/repo/migrations/*_create_goals.exs
- test/switchback/learners/goal_test.exs

**Modifies**:
- lib/switchback/learners.ex

## Traceability
- **PRD Acceptance Criteria**: R1, R2; design 5.1 step 3, 5.3, 6.1
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Tests first (f07148c), then Goal, GoalSkill, migration, Learners functions (84d85f9). Added Learner.budget_changeset (10..240 minutes, 1..7 weekdays, at least one, sorted unique), so learner.ex joins the file scope. set_goal replaces the old goal in a transaction after validating everything; template skills missing from the graph are skipped.

## Review Results

### Attempt 1
