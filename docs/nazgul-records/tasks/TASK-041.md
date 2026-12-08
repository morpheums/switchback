---
status: DONE
---
# TASK-041: Commit gate: leak scan, Decision trailer and work-log length

## Metadata
- **ID**: TASK-041
- **Group**: 7
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-001
- **Delegates to**: none
- **Files modified**: ["lib/mix/tasks/switchback.commit_gate.ex", ".githooks/pre-commit", ".githooks/commit-msg", "test/mix/tasks/switchback_commit_gate_test.exs", "mix.exs"]
- **Wave**: 28
- **Traces to**: AC7; design 7 Gates (commit gate)
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T14:45:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 0288b3511edf593e341098de2e5d7cabdb2524e8
- **UI task**: no

## Commits
80a7040d9767f4120c3de939260352c291483f64
74a5d36529d99a18075f0887e007d6122b4327a5

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/mix/tasks/switchback_commit_gate_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 0288b3511edf593e341098de2e5d7cabdb2524e8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/mix/tasks/switchback_commit_gate_test.exs` in a detached worktree at `0288b3511edf593e341098de2e5d7cabdb2524e8`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 18s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:50:27Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
A small tracked commit gate (design 7). Logic in a Mix task, `mix switchback.commit_gate pre-commit` and `mix switchback.commit_gate commit-msg <file>`: scan staged added lines for key patterns, home-folder paths and email addresses (allow GitHub noreply addresses); check that any `Decision: Dn` trailer names an entry in `.worklog/README.md`; check the work log stays under 200 lines. Exclude the gate's own pattern source from the scan.
Tracked shims in `.githooks/` call the Mix task. Install by copying the shims into the repository's common `.git/hooks/` through a `hooks.install` alias (added to `setup`); do NOT change `core.hooksPath`, because Nazgul owns it and chains to `.git/hooks`. Test fixtures use obviously fake values only; before committing, check no test string is itself a real path, email or key.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Tests: a staged line with a fake key pattern, a home path or a personal email is refused; a noreply address passes
- [ ] Tests: a `Decision: D99` trailer with no work-log entry is refused; a work log of 200+ lines is refused
- [ ] `git config core.hooksPath` is unchanged after `mix hooks.install`

## Pattern Reference
- scripts/scrub_session_logs.exs (pattern lists, Elixir scripting style)
- nazgul/.githooks/commit-msg (Nazgul chains to .git/hooks)

## File Scope

**Creates**:
- lib/mix/tasks/switchback.commit_gate.ex
- .githooks/pre-commit
- .githooks/commit-msg
- test/mix/tasks/switchback_commit_gate_test.exs

**Modifies**:
- mix.exs

## Traceability
- **PRD Acceptance Criteria**: AC7; design 7 Gates (commit gate)
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
