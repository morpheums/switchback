---
status: DONE
---
# TASK-044: Switchback.GitHub: HTTP boundary, bounded reads, cache table (D11)

## Metadata
- **ID**: TASK-044
- **Group**: 8
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-034, TASK-043
- **Delegates to**: none
- **Files modified**: ["lib/switchback/github.ex", "lib/switchback/github/cache_entry.ex", "priv/repo/migrations/*_create_github_cache.exs", "test/switchback/github_test.exs", "test/support/fixtures/github.ex", "config/runtime.exs", "config/test.exs", ".worklog/README.md"]
- **Wave**: 30
- **Traces to**: R1, AC2; design 5.2, 5.7 rows 13-14, 6.2, 12 (GitHub)
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T14:30:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 5453ff91d0eca6b218765e7087ff1caaa99aed1a
- **Decision**: D11 (work-log entry and `Decision: D11` trailer in this task's commit)
- **UI task**: no

## Commits
d20c41760cc46698cf6539ceeeaced02ea0d298c
d51c5d3b3a21f808bef1cb51a24ff989373fc419

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/github_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 5453ff91d0eca6b218765e7087ff1caaa99aed1a
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/github_test.exs` in a detached worktree at `5453ff91d0eca6b218765e7087ff1caaa99aed1a`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:34:22Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Req client for the endpoints in design 12: user, repos (`per_page=100&sort=pushed`), trees for about 10 most recently pushed non-fork repos, and manifests from the raw host. Send a user-agent; optional `GITHUB_TOKEN` from runtime.exs. Per-repo reads with `Task.Supervisor.async_stream_nolink(Switchback.TaskSupervisor, ..., max_concurrency:, timeout:, on_timeout: :kill_task)` so a crashing read cannot take the import down (design 6.2); a failed or timed-out repo is skipped and reported. Progress callback per repo. Results cached per username for an hour in a `github_cache` table. `:telemetry.span/3` per call. Synthetic fixtures only.
Tests named `"failure row 13: ..."` (unreachable, unknown user, rate limited with the reset time) and `"failure row 14: ..."` (one repo crashes or times out; the rest import). Log D11 (deterministic GitHub intake with cache) and end with `Decision: D11`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Failure rows 13 and 14 pass with Req.Test stubs
- [ ] A second import of the same username within an hour makes no HTTP call (cache test)
- [ ] D11 is in the work log and the commit ends with `Decision: D11`

## Pattern Reference
- lib/switchback/coach/anthropic.ex (Req client, Req.Test, telemetry)
- design 12 GitHub bullets

## File Scope

**Creates**:
- lib/switchback/github.ex
- lib/switchback/github/cache_entry.ex
- priv/repo/migrations/*_create_github_cache.exs
- test/switchback/github_test.exs
- test/support/fixtures/github.ex

**Modifies**:
- config/runtime.exs
- .worklog/README.md

## Traceability
- **PRD Acceptance Criteria**: R1, AC2; design 5.2, 5.7 rows 13-14, 6.2, 12 (GitHub)
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design); work-log D11

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
