---
status: DONE
---
# TASK-096: Session logs record who logged them and a short note: source and evidence columns, record_progress evidence, Progress check shows both

## Metadata
- **ID**: TASK-096
- **Group**: 13
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-095
- **Delegates to**: none
- **Files modified**: ["priv/repo/migrations/*_add_source_and_evidence_to_session_logs.exs", "lib/switchback/paths/session_log.ex", "lib/switchback/paths.ex", "lib/switchback/coach/tools.ex", "lib/switchback/coach/tool_specs.ex", "lib/switchback_web/live/progress_live.ex", "lib/switchback_web/components/session_components.ex", "test/switchback/paths/progress_test.exs", "test/switchback/coach/tools_test.exs", "test/switchback_web/live/progress_live_test.exs", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 55
- **Traces to**: addition section 7.3 (`record_progress` evidence; `session_logs` source and evidence; Progress check shows who logged)
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 8ecb3dccfbd061f0a9e84d5dd5c2650bd9d406d2
- **Decision**: none (D20 is logged by TASK-097, the first endpoint task)
- **UI task**: yes (a small line on Progress check)

## Commits
dabab7f4a435edc854492ee6e6cbfe6329823f7a

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/paths/progress_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8ecb3dccfbd061f0a9e84d5dd5c2650bd9d406d2
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/paths/progress_test.exs` in a detached worktree at `8ecb3dccfbd061f0a9e84d5dd5c2650bd9d406d2`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 149s
  - captured-by: scripts/red-run.sh at 2026-12-07T05:13:39Z
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8ecb3dccfbd061f0a9e84d5dd5c2650bd9d406d2
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs` in a detached worktree at `8ecb3dccfbd061f0a9e84d5dd5c2650bd9d406d2`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 207s
  - captured-by: scripts/red-run.sh at 2026-12-07T05:17:08Z
- red-run: test/switchback_web/live/progress_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8ecb3dccfbd061f0a9e84d5dd5c2650bd9d406d2
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/progress_live_test.exs` in a detached worktree at `8ecb3dccfbd061f0a9e84d5dd5c2650bd9d406d2`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 60s
  - captured-by: scripts/red-run.sh at 2026-12-07T05:18:10Z
<!-- red-run.sh:end -->
- per-case hand capture (the runner named no case): these 8 new cases failed at base 8ecb3dccfbd061f0a9e84d5dd5c2650bd9d406d2 in a detached scratch worktree (`mix test` on the three files, since removed). The other cases in these files passed unchanged.
  - test/switchback/paths/progress_test.exs: "a page-logged session reads as yours", "the coach's note and source are stored, and a repeat the same day replaces them", "a note over 300 characters is refused and nothing is logged"
  - test/switchback/coach/tools_test.exs: "record_progress stores the coach as source with the note, and refuses a long note", "record_progress without a note, or with a null one, stores none", "the record_progress spec lists evidence as a required nullable string"
  - test/switchback_web/live/progress_live_test.exs: "a coach-logged session names the coach and shows its note", "an agent-logged session says by your coding agent, and a page-logged one by you"
<!-- Filled by scripts/red-run.sh before IN_PROGRESS -> IMPLEMENTED: one entry per changed test file, each failing at base. -->

## Merge Evidence

## Description
Piece C of the addition, the data the endpoint needs (section 7.3, last two bullets but one). Read section 7 in full first. This task adds no endpoint. It prepares `session_logs` so that TASK-097's `record_progress` can say "by your coding agent".

1. **Migration** (`mix ecto.gen.migration add_source_and_evidence_to_session_logs`). It adds `source` (`you | coach | editor`, not null, default `"you"`) and `evidence` (text, nullable, max 300 characters in the changeset).
2. **SessionLog.** Add the `source` field as an `Ecto.Enum` set by the server, never cast. `evidence` is cast and length-checked.
3. **Paths.**
   - `record_session/2` and `record_minutes/4` take `source` (default `:you`) and an optional `evidence`.
   - The upsert sets both on conflict, so the latest writer of that day's row is named.
   - The pages keep calling with the default.
4. **Coach tool.** `record_progress` gains an optional `evidence` note (max 300 characters). In the strict spec it is nullable and listed in `required`, as design 6.3 asks. The coach's calls log `source: :coach`.
5. **Progress check** shows who logged each session ("by you", "by the coach", "by your coding agent") and the note when there is one. The text is interpolated, never raw. Put any new markup in `session_components.ex`. `progress_live.ex` should not grow much.

Follow the Standing rules in nazgul/plan.md.

## Acceptance Criteria
- [ ] Paths tests: a session logged through the coach tool stores `source: :coach` and its evidence. A repeat on the same day updates both and does not double-count minutes. Evidence over 300 characters is rejected.
- [ ] A Progress check LiveView test shows the source line and the note for a coach-logged session, by element id. A page-logged session reads as yours. The existing tests pass unchanged.
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored. Every model call in tests goes through `Req.Test` stubs.

## Pattern Reference
- lib/switchback/paths/session_log.ex (fields set by the caller, never cast)
- lib/switchback/paths.ex:370-406 (`record_session`, `record_minutes` and their upserts)
- lib/switchback/coach/tools.ex:257-263 (`record_progress`) and lib/switchback/coach/tool_specs.ex (TASK-093)
- priv/repo/migrations/20261205224823_add_order_waivers_to_learners.exs (an add-column migration)

## File Scope

**Creates**:
- priv/repo/migrations/<timestamp>_add_source_and_evidence_to_session_logs.exs

**Modifies**:
- lib/switchback/paths/session_log.ex
- lib/switchback/paths.ex
- lib/switchback/coach/tools.ex
- lib/switchback/coach/tool_specs.ex
- lib/switchback_web/live/progress_live.ex
- lib/switchback_web/components/session_components.ex
- test/switchback/paths/progress_test.exs
- test/switchback/coach/tools_test.exs
- test/switchback_web/live/progress_live_test.exs
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition 7.3; goal 3 (data half)
- **TRD Component**: Paths context, Progress check page (nazgul/docs/trd.md, Data, Frontend)
- **ADR Reference**: ADR-001

## Implementation Log

### Attempt 1

Built the migration, SessionLog source and evidence, the source and evidence options on record_minutes/5 and record_session/3, the coach tool's evidence field (nullable, required, max 300), and a session_state that carries the day's log. Progress check shows "by you", "by the coach" or "by your coding agent" plus the note (#session-source, #session-evidence in session_components.ex). mix test 869 passed, e2e 25 passed, precommit clean, migration rolled back and forward. Judgment calls are in docs/agent-decisions.md.

## Review Results

### Attempt 1
