---
status: DONE
---
# TASK-017: Planning.Gap: held against target, auto prerequisites

## Metadata
- **ID**: TASK-017
- **Group**: 4
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-012
- **Delegates to**: none
- **Files modified**: ["lib/switchback/planning/gap.ex", "lib/switchback/planning/gap_item.ex", "test/switchback/planning/gap_test.exs"]
- **Wave**: 7
- **Traces to**: R2, AC1; design 5.3, 6.1
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T14:05:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 44d1e621c0671ec6d443bb7248ab2f159af97607
- **UI task**: no

## Commits
c1f2b5c2bb3ac2a6eaada95a4142440603dcdddb
144f7a10c33119296af29e0667b8ef5662ab7b0b
aadb5a83b437fd37b9c288e3528815bdfbe424e0

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/gap_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 44d1e621c0671ec6d443bb7248ab2f159af97607
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/gap_test.exs` in a detached worktree at `44d1e621c0671ec6d443bb7248ab2f159af97607`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 4s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:06:52Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Pure. Input: loaded profile skills, goal skills, `%Skills.Graph{}`. Output: list of `%GapItem{}` (embedded schema, reused in stored snapshots, design 6.1): skill, held level, target level, status (:missing | :partial | :held), auto_added (missing hard prerequisites added automatically and labelled), reason. Leave a `skip_credit` field at nil (TASK-047 fills it). Doctests and unit tests; async.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Missing, partial and held are classified correctly (unit tests)
- [ ] Missing hard prerequisites of goal skills are added transitively and labelled auto_added; removed ones are not re-added
- [ ] No database calls; @enforce_keys, typespecs and doctests present

## Pattern Reference
- lib/switchback/skills/graph.ex (TASK-004)
- lib/switchback/tiers.ex (TASK-016, pure module style)

## File Scope

**Creates**:
- lib/switchback/planning/gap.ex
- lib/switchback/planning/gap_item.ex
- test/switchback/planning/gap_test.exs

**Modifies**:
- none

## Traceability
- **PRD Acceptance Criteria**: R2, AC1; design 5.3, 6.1
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
