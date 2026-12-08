---
status: DONE
---
# TASK-053: Extension 2: path history with a diff per version

## Metadata
- **ID**: TASK-053
- **Group**: 9
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-052
- **Delegates to**: none
- **Files modified**: ["test/switchback_web/live/path_history_test.exs", "lib/switchback/paths.ex", "lib/switchback_web/live/path_live.ex"]
- **Wave**: 39
- **Traces to**: design 10 ext 2, 5.8 #9
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 534470dda19d54e9091e5bcd171f891bd5fa4dea
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
9803628b9094bd6eb42e85bf056bd174b918695a
fa6db5f586b39b4ea83724159919bcb1e4493a97

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/path_history_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 534470dda19d54e9091e5bcd171f891bd5fa4dea
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/path_history_test.exs` in a detached worktree at `534470dda19d54e9091e5bcd171f891bd5fa4dea`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-06T00:58:19Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
`Paths.list_versions(scope)` and a history control on Learning path (the reference page has a version popover) listing versions with their cause and diff to the previous one.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] History follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006)
- [ ] Test: two changes produce three versions and each shows its diff
- [ ] Versions belong to the scope's learner only

## Pattern Reference
- docs/design/learning-path.html:406-425 (history popover)
- lib/switchback/paths.ex (TASK-026)

## File Scope

**Creates**:
- test/switchback_web/live/path_history_test.exs

**Modifies**:
- lib/switchback/paths.ex
- lib/switchback_web/live/path_live.ex

## Traceability
- **PRD Acceptance Criteria**: design 10 ext 2, 5.8 #9
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Implementation Notes: `Paths.list_versions/2` (default limit 20, one extra row read for the oldest diff), `Paths.restore_version/2` (order only, no waivers; `:no_change`, `:not_found`), bounded `recent_versions/2`, shared `sync/2`. PathLive history rows say "By you." and carry Restore buttons. The earlier Python-written edits were reviewed; changes: removed the unused `Diff` alias and split `restore_version` into `apply_restore/4` to pass credo. 6 tests in path_history_test.exs; full suite 680 passed.
Files outside the manifest's list: docs/design/improvements.md, docs/agent-decisions.md, docs/owner-todo.md.

### Attempt 2 (round 2 rework)
Implementation Notes: `apply_restore/4` now keeps the live waivers (`restored_waivers/2`: `Planner.live_waivers` filtered to `Planner.broken_edges` of the restored order) and passes them to `set_order/3`. `set_order` and `sync` run in one `Repo.transaction`; `store_version/3` skips its broadcast inside a transaction and `apply_restore/4` broadcasts after commit. `:no_change` gets an info flash; `restore_version` without "number" gets the error flash; `list_versions` and `store_if_changed` pair with `Enum.chunk_every(2, 1, [nil])`, `recent_pair` removed; "By you." moved off the first-version note. New test: a waiver survives a restore. Suite 708 passed. Red-run captured by red-run.sh.
Files outside the manifest's list: docs/agent-decisions.md (TASK-053 entries corrected).

## Review Results

### Attempt 1
