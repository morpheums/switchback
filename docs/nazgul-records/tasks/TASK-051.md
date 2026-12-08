---
status: DONE
---
# TASK-051: README: stack, run steps, variables, LLM role, failure table, code map

## Metadata
- **ID**: TASK-051
- **Group**: 9
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-050
- **Delegates to**: none
- **Files modified**: ["README.md"]
- **Wave**: 37
- **Traces to**: AC8, AC9, AC2; design 2, 8, 15
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: bf5aa1c53b14940dfd1d49cde40381e72ef1d59f
- **UI task**: no

## Commits
ef3e54b72ed2094be6a607392cba392dde3f621a

## Red-Run Evidence
- red-run: N/A — docs-only

## Merge Evidence

## Description
Rewrite README.md per design 8: the stack, run steps (`mix setup`, `mix phx.server`), variables (`ANTHROPIC_API_KEY`, optional `COACH_MODEL` and `GITHUB_TOKEN`), what the LLM is for, what happens without a key, where to look in the code (module map), the failure table with the name of each `failure row N` test, and an Extensions section filled in by TASK-060. No personal details. Red-run evidence: `- red-run: N/A — docs-only`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] README names the three variables, the LLM's role and the no-key behaviour
- [ ] Every failure-table row lists the test that covers it, and each listed name exists in test/
- [ ] Run steps work from a fresh checkout as written

## Pattern Reference
- README.md (current short version)
- design 8 'Kit files copied in' bullet

## File Scope

**Creates**:
- none

**Modifies**:
- README.md

## Traceability
- **PRD Acceptance Criteria**: AC8, AC9, AC2; design 2, 8, 15
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
