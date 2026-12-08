---
status: DONE
---
# TASK-026: Plan versions: store on change, broadcast on PubSub

## Metadata
- **ID**: TASK-026
- **Group**: 5
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-024, TASK-025
- **Delegates to**: none
- **Files modified**: ["lib/switchback/paths/plan_version.ex", "priv/repo/migrations/*_create_plan_versions.exs", "test/switchback/paths/versions_test.exs", "lib/switchback/paths.ex"]
- **Wave**: 15
- **Traces to**: R4; design 5.5, 6.1, 6.2
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T19:03:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: fa26b4a879facd2822e0e4a73912664427a587b3
- **UI task**: no

## Commits
f9857e23a505433f61e5398e879020fe33838adf
100d19642a2b4f472521e14f54b0c1c2bd9b2c69
de6a170a3e4c8ebdd3470d55af1f927008240dc2
ff16a46a27fa0bd276e7a3ad1143e5ac1ca37c5b

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/paths/versions_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fa26b4a879facd2822e0e4a73912664427a587b3
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/paths/versions_test.exs` in a detached worktree at `fa26b4a879facd2822e0e4a73912664427a587b3`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 29s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:28:11Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
`PlanVersion`: learner_id, number, snapshot (embedded `%Plan{}`, stored as JSON text on SQLite), cause, inserted_at. `Paths.current/1` compares the computed plan with the latest version and stores a new version only if it differs (any change to profile, goal, order or budget therefore yields a version, design 5.5). Returns the plan, the version and the diff to the previous version. Broadcast `{:plan_changed, version}` on a per-learner topic (design 6.2); `Paths.subscribe(scope)`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Calling `current/1` twice without changes stores one version; a change stores a second with a non-empty diff
- [ ] A broadcast reaches a subscriber after a change (test with `Phoenix.PubSub.subscribe`)
- [ ] Snapshots round-trip through the database unchanged

## Pattern Reference
- lib/switchback/paths.ex
- lib/switchback/planning/diff.ex (TASK-025)
- lib/switchback/application.ex:16 (PubSub)

## File Scope

**Creates**:
- lib/switchback/paths/plan_version.ex
- priv/repo/migrations/*_create_plan_versions.exs
- test/switchback/paths/versions_test.exs

**Modifies**:
- lib/switchback/paths.ex

## Traceability
- **PRD Acceptance Criteria**: R4; design 5.5, 6.1, 6.2
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Kept `current/1` returning `{:ok, plan}` and storing nothing (no caller breaks); added `current_with_version/1`, `store_version/3`, `versions/1`, `subscribe/1`. Snapshot is `embeds_one :snapshot, Plan`; `finish_date` is excluded from the change comparison.

## Review Results

### Attempt 1
