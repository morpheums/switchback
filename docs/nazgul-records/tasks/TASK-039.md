---
status: DONE
---
# TASK-039: Demo controls (dev only): fault switch and scripted stand-in

## Metadata
- **ID**: TASK-039
- **Group**: 7
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-038
- **Delegates to**: none
- **Files modified**: ["lib/switchback/coach/demo.ex", "lib/switchback_web/live/demo_live.ex", "test/switchback/coach/demo_test.exs", "lib/switchback_web/router.ex", "config/dev.exs"]
- **Wave**: 26
- **Traces to**: R5; design 5.7 'Demo controls', 8 (scripted stand-in), 11 (video 1:55)
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 94ba5f447292225e918c74511bf5cf61dfe4b995
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
e78f7ab9dc0a49c9357dc37d5c3db900c4e52214

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/demo_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 94ba5f447292225e918c74511bf5cf61dfe4b995
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/demo_test.exs` in a detached worktree at `94ba5f447292225e918c74511bf5cf61dfe4b995`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 23s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:04:52Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Dev only, behind `dev_routes`: a page at `/dev/demo` with a fault switch (timeout, 500, 429, garbage, bad key) injected at the HTTP layer (a Req step or plug configured only in dev) so the real error handling runs (design 5.7), and a scripted stand-in for the LLM, clearly labelled on screen as scripted, so the panel can be seen populated without a key (design 8). Never active in test or prod config. The clock offset control is added in TASK-048. Trim the comment blocks of config/dev.exs you touch.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] With each fault set, the Anthropic client returns the designed error kind (tests drive the switch directly)
- [ ] The demo route and the switch are not reachable outside dev
- [ ] The scripted stand-in is labelled as scripted wherever its replies show

## Pattern Reference
- lib/switchback_web/router.ex:29-42 (dev_routes block)
- lib/switchback/coach/anthropic.ex (TASK-035)

## File Scope

**Creates**:
- lib/switchback/coach/demo.ex
- lib/switchback_web/live/demo_live.ex
- test/switchback/coach/demo_test.exs

**Modifies**:
- lib/switchback_web/router.ex
- config/dev.exs

## Traceability
- **PRD Acceptance Criteria**: R5; design 5.7 'Demo controls', 8 (scripted stand-in), 11 (video 1:55)
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- `Coach.Demo` (Req plugin, `:persistent_term` state) injects timeout, 500, 429 (retry-after 1), garbage and 401 before any network call, and serves the labelled scripted reply. `config/dev.exs` is the only place that attaches it; `/dev/demo` (`DemoLive`) is routed only under `dev_routes` and compiles only in dev.
- Tests: 9 in `demo_test.exs` (one per fault, pass-through, scripted label with no API reach, fault beats scripted, not routed or configured in test/prod). `mix precommit`: 585 passed.
- Limit: the coach panel needs a key before it will run, so the scripted reply is shown on `/dev/demo`, not in the panel (see agent-decisions, owner-todo).
- Browser check not run; added to `docs/owner-todo.md`.

## Review Results

### Attempt 1
