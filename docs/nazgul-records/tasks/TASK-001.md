---
status: DONE
---
# TASK-001: Add req, credo and stream_data; credo in precommit; fix AGENTS.md errors

## Metadata
- **ID**: TASK-001
- **Group**: 1
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: none
- **Delegates to**: none
- **Files modified**: [".credo.exs", "mix.exs", "mix.lock", "AGENTS.md"]
- **Wave**: 1
- **Traces to**: AC5 (gates green); TRD Stack; design 7 Gates, 8, 12
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 8101bb929d98eeb3cf9be5a02112af57c9d0c1a8
- **UI task**: no

## Commits
92627fb5ecf237c323fa692cee07bd0227070eee

## Red-Run Evidence

## Merge Evidence

Merged to the feature branch in 43386a3 (plain merge commit); group fixes in be5ded2.

## Description
Add `{:req, "~> 0.7.5"}`, `{:credo, "~> 1.7.19", only: [:dev, :test], runtime: false}` and `{:stream_data, "~> 1.4", only: [:dev, :test]}` to `mix.exs` (versions from design 12; check hexdocs or Tidewave `get_docs` for the option names). Add a `.credo.exs` (generated with `mix credo gen.config`, then trimmed) and extend the `precommit` alias with `"credo --strict"`. Trim the generator's multi-line comment blocks in `mix.exs` to the one-line rule while there.
Fix AGENTS.md as design 8 says: a two-line project section on top (Switchback, design doc path), stream prepend is `at: 0` (not `at: -1`), the validator is `validate_number/3`, and `:req` is now really included. Do not touch the rest of AGENTS.md.
Do not remove daisyUI here: TASK-007 does that after the design pass.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] `mix deps.get` and `mix compile --warnings-as-errors` succeed with req 0.7.5, credo 1.7.19 and stream_data 1.4.x in mix.lock
- [ ] `mix credo --strict` passes on the current tree and `mix precommit` runs it
- [ ] AGENTS.md has the project section on top and the two known errors fixed (`at: 0`, `validate_number/3`)

## Pattern Reference
- mix.exs:41-97 (deps list and aliases)
- nazgul/context/project-profile.md 'Key Dependencies'

## File Scope

**Creates**:
- .credo.exs

**Modifies**:
- mix.exs
- mix.lock
- AGENTS.md

## Traceability
- **PRD Acceptance Criteria**: AC5 (gates green); TRD Stack; design 7 Gates, 8, 12
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Added req 0.7.5, credo 1.7.19, stream_data 1.4.0; .credo.exs trimmed (AliasUsage and ParenthesesOnZeroArityDefs off); precommit runs credo --strict; AGENTS.md fixed. Gates green: deps.get, compile --warnings-as-errors, credo --strict, format --check, test (8 pass), precommit. No test files touched, so no red run.

## Review Results

### Attempt 1
