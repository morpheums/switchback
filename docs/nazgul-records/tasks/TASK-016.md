---
status: DONE
---
# TASK-016: Switchback.Tiers: stack distance from STACK_TIERS.md

## Metadata
- **ID**: TASK-016
- **Group**: 4
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-004
- **Delegates to**: none
- **Files modified**: ["lib/switchback/tiers.ex", "test/switchback/tiers_test.exs"]
- **Wave**: 4
- **Traces to**: R3; design 5.3, 5.4, 6.1, 10 (ext 1)
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 57b19ba91d60f10a5050fdb0a1c313a8edef6889
- **UI task**: no

## Commits
25dfdb994c3c1cbbcf254d4a9ec14259ed20c3e2
58389bd9985cb5e4ecc27dbe419f8813eb1071ac

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/tiers_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 57b19ba91d60f10a5050fdb0a1c313a8edef6889
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/tiers_test.exs` in a detached worktree at `57b19ba91d60f10a5050fdb0a1c313a8edef6889`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 18s
  - captured-by: scripts/red-run.sh at 2026-12-05T17:52:03Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Pure module. Parse `STACK_TIERS.md` at compile time (`@external_resource`) into a map; `distance(home, target)` returns `:same | :close | :medium | :far | :unknown`; `factor/1` returns the time multiplier used by Estimate for far stacks (choose simple numbers, e.g. 1.0, 1.1, 1.25, 1.5). Doctests and typespecs.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] TypeScript (Node.js) to Elixir is `:far`; Elixir to Clojure is `:close` (doctests)
- [ ] Unknown stacks give `:unknown` and factor 1.0, never a crash
- [ ] Pure: no Repo, no HTTP; tests are async

## Pattern Reference
- STACK_TIERS.md
- design 7 'Pure core with structs, @enforce_keys, typespecs, docs and doctests'

## File Scope

**Creates**:
- lib/switchback/tiers.ex
- test/switchback/tiers_test.exs

**Modifies**:
- none

## Traceability
- **PRD Acceptance Criteria**: R3; design 5.3, 5.4, 6.1, 10 (ext 1)
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
