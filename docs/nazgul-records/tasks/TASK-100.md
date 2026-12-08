---
status: DONE
---
# TASK-100: Proof of use: token usage telemetry and LiveDashboard metrics, prompt caching, optional COACH_SPEED

## Metadata
- **ID**: TASK-100
- **Group**: 14
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-099
- **Delegates to**: none
- **Files modified**: ["lib/switchback/coach/anthropic.ex", "lib/switchback_web/telemetry.ex", "config/runtime.exs", ".env.example", "test/switchback/coach/anthropic_test.exs", "test/switchback_web/telemetry_test.exs", "test/support/fixtures/anthropic.ex", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 59
- **Traces to**: addition section 8 (Usage, Prompt caching, Optional speed); goal 5; first design 6.3 (telemetry around external calls)
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 01bcf6534e3f2553c37e95a662be5c115ed6badf
- **Decision**: none
- **UI task**: no

## Commits
5835de45ac8c96f08ec8f9311bbb599edb4a8f93

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/anthropic_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 01bcf6534e3f2553c37e95a662be5c115ed6badf
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/anthropic_test.exs test/switchback_web/telemetry_test.exs` in a detached worktree at `01bcf6534e3f2553c37e95a662be5c115ed6badf`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 24s
  - captured-by: scripts/red-run.sh at 2026-12-07T07:47:36Z
- red-run: test/switchback_web/telemetry_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 01bcf6534e3f2553c37e95a662be5c115ed6badf
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/anthropic_test.exs test/switchback_web/telemetry_test.exs` in a detached worktree at `01bcf6534e3f2553c37e95a662be5c115ed6badf`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 24s
  - captured-by: scripts/red-run.sh at 2026-12-07T07:47:36Z
<!-- red-run.sh:end -->
<!-- Filled by scripts/red-run.sh before IN_PROGRESS -> IMPLEMENTED: one entry per changed test file, each failing at base. -->

## Merge Evidence
- Merged `--no-ff` at 88f3f85. `mix test` passed 925, with 33 excluded. `mix precommit` passed in the worktree.
- The shapes were checked against the platform docs and are recorded in nazgul/context/anthropic-caching-fast-mode.md. COACH_SPEED shipped: it is unset by default, and only the exact value "fast" turns it on.

## Description
Piece D of the addition, the first two bullets of section 8, and the optional third.

**Confirm the request shapes first.** Before writing the caching field, confirm the shape of the top-level `cache_control` (type `ephemeral`) and of the `usage` object in the `claude-api` skill. Also check the claude-platform docs (`search_docs`, then `get_doc`). Implementer agents may lack the Skill tool. In that case the coordinator loads `claude-api` and puts the confirmed shapes in the dispatch brief, or you read the platform docs and hand back if they disagree. Record the shapes and their source in `docs/agent-decisions.md`. Never write them from memory.

1. **Usage.** `Coach.Anthropic` reads `usage` from each successful reply and emits it as telemetry, for example `[:switchback, :coach, :usage]`. The measurements are input, output, cache-read and cache-write tokens, and the metadata is the model. `SwitchbackWeb.Telemetry` adds the metrics, so they show in LiveDashboard beside the coach metrics (telemetry.ex ~74-85). A reply without `usage` emits nothing and is not an error.
2. **Prompt caching.** The request body gains the top-level `cache_control` of type `ephemeral`. The fixed prompt and tools are about 2,000 tokens, and the default model's minimum is 512. The body is otherwise unchanged. Design 6.3's rules still hold: append-only history, no edits to system or tools inside a conversation.
3. **Optional, last in the cut order: `COACH_SPEED`.** When `COACH_SPEED=fast`, the body sends `"speed": "fast"` (confirm the field in the skill or docs as above). It is unset by default. Read it in `config/runtime.exs` beside `COACH_MODEL`, and document it in `.env.example` as costing more, with its own rate limit. Skip this item if time is short; the README task notes whatever ships.

Follow the Standing rules in nazgul/plan.md. Never read, print or set `ANTHROPIC_API_KEY`. Tests use the fake key values already in the fixtures.

## Acceptance Criteria
- [x] An Anthropic test (Req.Test stub) asserts the request body carries the top-level `cache_control` of type ephemeral. A stubbed reply with `usage` emits one usage event with the four token counts (attach a telemetry handler in the test). A reply without `usage` still succeeds.
- [x] A telemetry test shows the new metrics are in `SwitchbackWeb.Telemetry.metrics/0`. If COACH_SPEED ships, a test shows `speed` is sent only when it is configured.
- [x] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored (the existing key-absent log test still passes). Every model call in tests goes through `Req.Test` stubs.

## Pattern Reference
- lib/switchback/coach/anthropic.ex:50-57 (`prepare/1`, where the body is built), 91-130 (`traced/4`, `request/4`, the existing telemetry)
- lib/switchback_web/telemetry.ex:74-85 (coach metrics)
- test/switchback/coach/anthropic_test.exs (stubs, the key-absent log capture)
- config/runtime.exs:14-15 (coach config)

## File Scope

**Creates**:
- none

**Modifies**:
- lib/switchback/coach/anthropic.ex
- lib/switchback_web/telemetry.ex
- config/runtime.exs (only for COACH_SPEED)
- .env.example (only for COACH_SPEED)
- test/switchback/coach/anthropic_test.exs
- test/switchback_web/telemetry_test.exs
- test/support/fixtures/anthropic.ex (a `usage` object on the success fixture, if missing)
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition 8; goal 5
- **TRD Component**: Coach.Anthropic, Telemetry (nazgul/docs/trd.md, LLM client)
- **ADR Reference**: ADR-001; work-log D9

## Implementation Log

### Attempt 1
- Commit 5835de45 on feat/FEAT-001/TASK-100: `prepare/1` adds top-level `cache_control` and (only for exactly "fast") `speed`; `emit_usage/2` fires one `[:switchback, :coach, :usage]` event per successful reply with a usage map (model from the reply, else the request; bad counts are 0); four `sum/2` metrics tagged by model; COACH_SPEED in runtime.exs and .env.example; usage map on `Fixture.message/0`; decisions in docs/agent-decisions.md.
- `mix precommit` clean; `mix test`: 925 passed (17 doctests, 20 properties, 888 tests), 33 excluded.
- Per-case red evidence (red-run.sh named no case; hand capture in a scratch detached worktree at the base, now removed). Failing at base: "the four usage token sums are in the dashboard metrics" (metrics absent); "speed is sent only when COACH_SPEED is exactly fast" (no speed key); "a reply with usage emits one usage event..." and "a missing or non-integer count is zero..." (no event); "the request asks for automatic caching at the top level" (no cache_control). Passing at base by design (guards): "a reply without usage still succeeds and emits no usage event", "a failed attempt emits no usage event".

## Review Results

### Attempt 1
