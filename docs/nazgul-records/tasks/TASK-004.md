---
status: DONE
---
# TASK-004: Skills context: lookup, search, graph struct and goal templates

## Metadata
- **ID**: TASK-004
- **Group**: 1
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-003
- **Delegates to**: none
- **Files modified**: ["lib/switchback/skills.ex", "lib/switchback/skills/graph.ex", "priv/data/goal_templates.json", "test/switchback/skills_test.exs", "lib/switchback/skills/seed.ex"]
- **Wave**: 3
- **Traces to**: R1, R2; TRD Architecture; design 5.3, 6.1
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: c8c28af6012e30aef7c82adb00e21af2bd29fb14
- **UI task**: no

## Commits
4828ad3fb86be0c6dc2710dff0ef223bf2906a90

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: c8c28af6012e30aef7c82adb00e21af2bd29fb14
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills_test.exs` in a detached worktree at `c8c28af6012e30aef7c82adb00e21af2bd29fb14`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 2s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:28:17Z
<!-- red-run.sh:end -->

## Merge Evidence

Merged to the feature branch in 6a70b57 (plain merge commit); group fixes in be5ded2.

## Description
`Switchback.Skills` is the public API (design 6.1, 7): `get_skill!/1`, `get_by_name/1`, `search/2` (case-insensitive: SQLite equality is case-sensitive, so compare lowercased), `list_templates/0`, `get_template/1`, and `graph/1` which returns a plain `%Switchback.Skills.Graph{}` (skills by id, hard and recommended prerequisites, transfers, taxonomy) for the pure planning core. `graph/1` takes a scope-or-nil argument so TASK-022 can add one learner's custom skills; until `%Scope{}` exists (TASK-009) accept `nil` and document the contract.
Goal templates (design 5.3, 13): about 8 role templates and one stack template per tier-table stack, in `priv/data/goal_templates.json` (skill name + target level), seeded by `Seed` and checked to resolve.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] `graph/1` returns a struct with @enforce_keys and a typespec; a test checks it carries prerequisites and transfers from the seed
- [ ] `search/2` finds skills regardless of case and limits results
- [ ] Every template skill name resolves (test), and each tier-table stack has a template

## Pattern Reference
- lib/switchback/skills/seed.ex (TASK-003)
- AGENTS.md 'Ecto Guidelines'
- design 6.1 module table

## File Scope

**Creates**:
- lib/switchback/skills.ex
- lib/switchback/skills/graph.ex
- priv/data/goal_templates.json
- test/switchback/skills_test.exs

**Modifies**:
- lib/switchback/skills/seed.ex

## Traceability
- **PRD Acceptance Criteria**: R1, R2; TRD Architecture; design 5.3, 6.1
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Commit 4828ad3. Skills context, Graph struct, goal_templates.json (8 roles, 16 stacks), Seed.goal_templates!/0 and unresolved_template_skills/0, kit skills.json embedded at compile time. Gates pass (compile, credo, format, test). IMPLEMENTED transition refused (red-run evidence not verified for a worktree-only test file); left IN_PROGRESS for the coordinator.

## Review Results

### Attempt 1
