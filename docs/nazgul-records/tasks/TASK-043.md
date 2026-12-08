---
status: DONE
---
# TASK-043: Intake signals and evidence (pure) with the GitHub signal table

## Metadata
- **ID**: TASK-043
- **Group**: 8
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-004
- **Delegates to**: none
- **Files modified**: ["priv/data/github_signals.json", "lib/switchback/intake/signals.ex", "lib/switchback/intake/evidence.ex", "test/switchback/intake/signals_test.exs", "test/switchback/intake/evidence_test.exs"]
- **Wave**: 4
- **Traces to**: R1; design 5.2, 13
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T17:59:43Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 791c22de9aa9ae7cc3d62894115eea4b85c512ff
- **UI task**: no

## Commits
c45aed3df03426ea57510889b3135259fd178f6d

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/intake/signals_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 791c22de9aa9ae7cc3d62894115eea4b85c512ff
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/intake/signals_test.exs` in a detached worktree at `791c22de9aa9ae7cc3d62894115eea4b85c512ff`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 17s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:02:54Z
- red-run: test/switchback/intake/evidence_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 791c22de9aa9ae7cc3d62894115eea4b85c512ff
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/intake/evidence_test.exs` in a detached worktree at `791c22de9aa9ae7cc3d62894115eea4b85c512ff`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 2s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:02:56Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Authored signal table (design 5.2, 13): file extensions, dependency names (package.json, mix.exs, requirements.txt, pyproject.toml, go.mod, pom.xml, composer.json), file names (Dockerfile, compose, .github/workflows, Terraform, Kubernetes manifests, test folders) and topics -> skill names; every name resolves (test).
`Intake.Signals`: repo metadata, file trees and manifest contents -> skill signals. `Intake.Evidence`: signals -> level, years, last-used date, confidence and an evidence sentence ("14 repos, since 2019, last push 3 days ago"); old evidence lowers the level; derive the home stack and match it to the tiers table. Pure; synthetic fixtures only, no real person's data.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Every signal-table name resolves to a skill (test)
- [ ] Evidence tests: recency lowers level for stale skills; the evidence sentence names counts and dates
- [ ] Home stack derivation picks the dominant language and maps it to a tiers-table stack

## Pattern Reference
- lib/switchback/planning/gap.ex (pure module style)
- lib/switchback/tiers.ex (TASK-016)

## File Scope

**Creates**:
- priv/data/github_signals.json
- lib/switchback/intake/signals.ex
- lib/switchback/intake/evidence.ex
- test/switchback/intake/signals_test.exs
- test/switchback/intake/evidence_test.exs

**Modifies**:
- none

## Traceability
- **PRD Acceptance Criteria**: R1; design 5.2, 13
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Signal table, Intake.Signals (for_repo, collect) and Intake.Evidence (build, home_stack). Tests first (c6e9ad5), then implementation. Gates green: compile, credo strict, format, 102 tests.

## Review Results

### Attempt 1
