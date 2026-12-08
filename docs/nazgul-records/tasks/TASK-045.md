---
status: DONE
---
# TASK-045: Live GitHub import on Start and Skill profile

## Metadata
- **ID**: TASK-045
- **Group**: 8
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-044
- **Delegates to**: none
- **Files modified**: ["lib/switchback/intake.ex", "test/switchback_web/live/import_test.exs", "lib/switchback_web/live/start_live.ex", "lib/switchback_web/live/profile_live.ex", "lib/switchback/learners.ex", "test/switchback/learners_test.exs", "lib/switchback_web/controllers/start_controller.ex", "docs/owner-todo.md", "docs/agent-decisions.md"]
- **Wave**: 31
- **Traces to**: R1, AC1; design 5.1 step 2, 5.2, 5.8 #2
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T23:05:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 94ba5f447292225e918c74511bf5cf61dfe4b995
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
8fe5ad1eb2363ed0202b443f9bbf82fa89fdfab1
f9a5421a30345af2c4d3e4cbd9b611bd46baa3e7
fac56c4f4ee54d236d99a7b2e10cfb67b2425bf0
b919368c9ae9925efce5f98778d87ce5b655fbef

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/import_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 94ba5f447292225e918c74511bf5cf61dfe4b995
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/import_test.exs` in a detached worktree at `94ba5f447292225e918c74511bf5cf61dfe4b995`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 54s
  - captured-by: scripts/red-run.sh at 2026-12-06T00:38:05Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 94ba5f447292225e918c74511bf5cf61dfe4b995
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/start_live_test.exs` in a detached worktree at `94ba5f447292225e918c74511bf5cf61dfe4b995`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:21:55Z
- red-run: test/switchback/learners_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 94ba5f447292225e918c74511bf5cf61dfe4b995
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners_test.exs` in a detached worktree at `94ba5f447292225e918c74511bf5cf61dfe4b995`; 3 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 24s
  - captured-by: scripts/red-run.sh at 2026-12-06T00:20:22Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
`Switchback.Intake.import(scope, username, notify)` runs GitHub -> Signals -> Evidence and saves inferred skills as unconfirmed with source github and their evidence through `Learners`. The username door on Start and a form on Skill profile run it with `start_async` under the Task.Supervisor; repos appear as they are scanned (stream) and the skill list fills in; each inferred skill shows its evidence and can be adjusted or removed in one click; confirm one by one or all. Row 13 errors show a clear message with the reset time and manual entry stays available. Limits stated in the UI (public repos only, 60 requests an hour without a token, cached for an hour).

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Import UI follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) and the accepted UX-n items for Skill profile
- [ ] LiveView test with stubs and `render_async`: repos stream in, skills appear unconfirmed with evidence, confirm-all works
- [ ] A rate-limited import shows the reset time and the manual form still works

## Pattern Reference
- lib/switchback_web/live/profile_live.ex (TASK-014)
- lib/switchback_web/live/coach_live.ex start_async usage (TASK-038)

## File Scope

**Creates**:
- lib/switchback/intake.ex
- test/switchback_web/live/import_test.exs

**Modifies**:
- lib/switchback_web/live/start_live.ex
- lib/switchback_web/live/profile_live.ex

## Traceability
- **PRD Acceptance Criteria**: R1, AC1; design 5.1 step 2, 5.2, 5.8 #2
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- `lib/switchback/intake.ex`: `import/3` runs GitHub, Signals and Evidence, saves unconfirmed `:github` rows with evidence through `Learners.record_profile_skill`, skips skills the learner typed or confirmed, sets `home_stack` only while empty; `failure_message/2` and `username_error?/1` carry the row 13 text.
- Start: the GitHub card runs the import under `start_async`, shows a progress line, and hands over with the existing signed token (no controller change). Skill profile: import form, UX-15 import line, repo chips stream, limits line; adjust, remove, confirm and confirm-all reuse the existing rows.
- Outside the manifest list: `test/switchback_web/live/start_live_test.exs` (removed the placeholder test "falls back to manual entry until the import exists", now false), `docs/agent-decisions.md`, `docs/owner-todo.md`.
- Tests: 6 in `import_test.exs`; full suite 581 passed; `mix precommit` clean.
- UX items: UX-15 (import line), UX-34/UX-61 (field error and action failure). Browser check is in `docs/owner-todo.md`.

## Review Results

### Attempt 1
