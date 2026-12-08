---
status: DONE
---
# TASK-138: Session rules: the exercise's tests use today's skill's own tooling, not the home stack

## Metadata
- **ID**: TASK-138
- **Group**: 23
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-137
- **Delegates to**: coordinator
- **Files modified**: ["lib/switchback/coach/session_brief.ex", "test/switchback/coach/session_brief_test.exs", "docs/agent-decisions.md"]
- **Wave**: 91, after TASK-137
- **Traces to**: The owner, 2026-12-08, about the PostgreSQL session Claude Code set up: "it created tests in C#? that's weird". Asked whether the tests should use the skill's own tooling, the owner answered "yes".
- **Retry count**: 0/3
- **Created at**: 2026-12-08T20:10:00Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 54761f5
- **Decision**: none (no work-log change)
- **UI task**: no
- **Source**: manual

## Description
Rule 2 of the coding agent's session rules currently says only "Set one small exercise with tests in a scratch folder, not in their project".

Claude Code read the learner's home stack, C# (.NET), and wrote a PostgreSQL session's tests as a `dotnet test` project.

Add to rule 2: write the tests with today's skill's own test tooling (for example ExUnit for Elixir, a psql script for SQL); fall back to the learner's home stack only when the skill has none.

The test "carries the seven agent rules, in order" gains this fragment in rule 2's place, so it fails at the base.

## Acceptance Criteria
- [x] The brief's rule 2 tells the agent to use today's skill's own test tooling, with the home stack only as a fallback.
- [x] The rules-order test checks the new fragment and fails at the base.
- [x] `mix precommit` passes.

## Implementation Notes
- Rule 2 now also says: "Write the tests with today's skill's own test tooling (for example ExUnit for Elixir, a psql script for SQL); use the learner's home stack only when the skill has none."
- The rules-order test checks both new fragments in rule 2's place.
- red-run.sh confirmed RED at 54761f5.
- Merged at the merge commit after 54761f5. The suite passes 1139.

## Commits
- 87c89c8 Have the session's exercise tests use today's skill's own tooling, the home stack only as a fallback (TASK-138)

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/session_brief_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 54761f5
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/session_brief_test.exs` in a detached worktree at `54761f5`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 152s
  - captured-by: scripts/red-run.sh at 2026-12-08T17:51:24Z
<!-- red-run.sh:end -->
