---
status: DONE
---
# TASK-035: Coach.Anthropic: Req client, own retry, telemetry, key safety (D9)

## Metadata
- **ID**: TASK-035
- **Group**: 7
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-034
- **Delegates to**: none
- **Files modified**: ["lib/switchback/coach/anthropic.ex", "test/switchback/coach/anthropic_test.exs", "test/support/fixtures/anthropic.ex", "config/runtime.exs", "config/test.exs", ".worklog/README.md"]
- **Wave**: 22
- **Traces to**: R5, AC2, AC3, AC7; design 5.6, 5.7 rows 1-7, 6.3
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 5453ff91d0eca6b218765e7087ff1caaa99aed1a
- **Decision**: D9 (work-log entry and `Decision: D9` trailer in this task's commit)
- **UI task**: no

## Commits
f0a16d8a0953cc4ab973b5bf5717d44bf2906f1b
957c37b83ff46e08385a3f4f1c2e0f66967a5ca0

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/anthropic_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 5453ff91d0eca6b218765e7087ff1caaa99aed1a
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/anthropic_test.exs` in a detached worktree at `5453ff91d0eca6b218765e7087ff1caaa99aed1a`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 77s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:31:54Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Before writing: read design 6.3 in full and, if the claude-api skill references are reachable, its `curl/examples.md`, `shared/tool-use-concepts.md`, `shared/error-codes.md` and the refusal section of `shared/model-migration.md`. Use Req docs from Tidewave `get_docs` or hexdocs, never memory.
`POST /v1/messages` with the headers, body rules, refusal fallback, `retry: false` and explicit `receive_timeout` exactly as design 6.3 says. A small recursive function asks `Retry.decide/2`, sleeps through an injected function, and notifies the caller ("Retrying (2 of 3)"). Map every outcome to `%Coach.Error{}`, branching on status and error type, never on text. Wrap each call in `:telemetry.span/3`. Read `ANTHROPIC_API_KEY` and `COACH_MODEL` (default `claude-opus-5-5`) in `config/runtime.exs` and pass the key at call time; trim runtime.exs comment blocks. Tests use `plug: {Req.Test, Switchback.Coach.Anthropic}` and hand-written, key-free fixtures marked as such. NEVER read, print or set a real key; tests use an obviously fake value such as "test-key-not-real".
One test per failure row 1-7, named `"failure row N: ..."`: no key (no request attempted), 401/403, 400/404/413, 429, 5xx, timeout and connection error, malformed or non-JSON 200. Plus a log-capture test asserting the key value is absent from logs and error tuples. Log D9 (own Req client with our own retry and failure strategy) and end with `Decision: D9`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Seven `failure row N` tests pass with Req.Test stubs and an instant sleep; no network
- [ ] Log-capture test proves the key value never appears in logs or returned errors
- [ ] D9 is in the work log and the commit ends with `Decision: D9`

## Pattern Reference
- design 6.3 (verified 5 Dec)
- lib/switchback_web/plugs/keyless_dev_tools.ex:28-30 (reading the key from app env)
- test/switchback_web/plugs/keyless_dev_tools_test.exs:7-10 (restoring app env in tests)

## File Scope

**Creates**:
- lib/switchback/coach/anthropic.ex
- test/switchback/coach/anthropic_test.exs
- test/support/fixtures/anthropic.ex

**Modifies**:
- config/runtime.exs
- config/test.exs
- .worklog/README.md

## Traceability
- **PRD Acceptance Criteria**: R5, AC2, AC3, AC7; design 5.6, 5.7 rows 1-7, 6.3
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design); work-log D9

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
