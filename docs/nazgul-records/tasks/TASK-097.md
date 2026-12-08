---
status: DONE
---
# TASK-097: POST /mcp, the hand-written agent endpoint: shared bearer plug, Origin check, both handshakes, four tools over Coach.Tools.dispatch/4, cross-learner isolation (D20)

## Metadata
- **ID**: TASK-097
- **Group**: 13
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-096
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/plugs/bearer_auth.ex", "lib/switchback_web/plugs/origin_check.ex", "lib/switchback_web/controllers/api_controller.ex", "lib/switchback_web/controllers/mcp_controller.ex", "lib/switchback_web/mcp/*.ex", "lib/switchback_web/router.ex", "lib/switchback_web/endpoint.ex", "lib/switchback_web/controllers/error_json.ex", "lib/switchback/coach/tools.ex", "lib/switchback/coach/tool_specs.ex", "test/switchback_web/controllers/mcp_controller_test.exs", "test/switchback_web/plugs/*_test.exs", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 56
- **Traces to**: addition sections 7.1, 7.2, 7.3 (tools table, tool failures, schema transform); goal 3; verification item 5; anti-goal "source code leaving the learner's machine"
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: b6268a6b0958b7488a3a4ee5f881dcc2f2c0aad6
- **Decision**: D20. THIS task owns the D20 work-log entry and the `Decision: D20` trailer. It is Group 13's first endpoint task.
- **UI task**: no

## Commits
8ef6448f332a78e59a54218cbc4bf4c8aebf2ffe
f5a607a
864eac7

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/controllers/mcp_controller_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b6268a6b0958b7488a3a4ee5f881dcc2f2c0aad6
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/controllers/mcp_controller_test.exs` in a detached worktree at `b6268a6b0958b7488a3a4ee5f881dcc2f2c0aad6`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 24s
  - captured-by: scripts/red-run.sh at 2026-12-07T06:53:01Z
<!-- red-run.sh:end -->
<!-- Filled by scripts/red-run.sh before IN_PROGRESS -> IMPLEMENTED: one entry per changed test file, each failing at base (the route does not exist there). -->

## Merge Evidence
- Coordinator commit f5a607a: the editor's `record_skip_check` now requires `answer_quote`.
  - The implementer had stored "Reported by the coding agent" as the learner's answer, which the Gap detail renders as You said “...”, words the learner never said.
  - The served schema now lists it as required. A check without it is `isError` and stores nothing.
  - New case "an editor skip check without the learner's words..." failed before the fix (isError false).
  - red-run.sh re-run on mcp_controller_test.exs: RED confirmed at b6268a6. Logged in docs/agent-decisions.md.
- `Decision: D20` is the last line of 8ef6448. .worklog/README.md is at 196 lines.
- Merged `--no-ff` at cc8c47d. `mix test`: 905 passed, 33 excluded.
- Group 13 rework 864eac7, merged `--no-ff` at b2f01a1. `mix precommit` passed 925 in the worktree. No test file changed. The work log is at 196 lines.

## Description
Piece C of the addition, the endpoint (sections 7.1 to 7.3). Read section 7 in full.

**Before writing any shape, read the specification.** Use a web-fetch agent; the coordinator can fetch them for you if your tools cannot.
- `https://modelcontextprotocol.io/specification/2026-07-28`: the changelog, transports (Streamable HTTP), tools and prompts pages.
- The 2025-11-25 lifecycle page.
- Tidewave's `deps/tidewave/lib/tidewave/mcp/handler.ex`, a worked example of the earlier handshake.

Write down in `docs/agent-decisions.md` the revision strings, method names, error codes and header rules you took from the pages, with their URLs. Do not write any of them from memory.

1. **Shared bearer plug.** Move the bearer check out of `ApiController.authorize/2` (api_controller.ex ~38-51) into `SwitchbackWeb.Plugs.BearerAuth` (`lib/switchback_web/plugs/bearer_auth.ex`). Both controllers use it. The token is the resume token (`Learners.verify_resume_token/2`). It is read from the header only and never logged or echoed. A missing or bad token gets 401. `api_controller_test.exs` passes unchanged.
2. **Origin check.** `SwitchbackWeb.Plugs.OriginCheck` (`lib/switchback_web/plugs/origin_check.ex`):
   - no `Origin` header passes, because a terminal client sends none;
   - an `Origin` that differs from `SwitchbackWeb.Endpoint.url()` gets 403;
   - no new configuration key.
3. **Route and controller.** In the router, `POST /mcp` goes through a `:mcp` pipeline (Origin, then bearer). Check that the pipeline's `accepts` lets the client's `Accept` header through. `GET` and `DELETE` on `/mcp` answer 405.
   - `SwitchbackWeb.McpController` (`lib/switchback_web/controllers/mcp_controller.ex`) has one function head per method. Small helpers may sit in `lib/switchback_web/mcp/*.ex`.
   - Stateless: plain JSON replies, no session id.
   - Both handshakes: the current revision (2026-07-28: `server/discover`, no `initialize`) and the earlier one (`initialize`, `notifications/initialized`, `ping`).
   - Methods: `tools/list`, `tools/call`, `prompts/list` (an empty list until TASK-098), `prompts/get`.
   - A notification gets 202 with no body. An unknown method and malformed JSON get the JSON-RPC errors the specification names.
   - The server `instructions` arrive in TASK-098. Leave a short placeholder string under 4,096 characters.
4. **Tools** through the same `Coach.Tools.dispatch/4`, so validation and learner scoping are shared: `read_overview`, `search_skills`, `record_progress` and `record_skip_check`. TASK-098 adds the fifth, `todays_session`.
   - The schemas come from `Coach.ToolSpecs` through one small transform (for example `ToolSpecs.protocol(names)`): the protocol's field names (`inputSchema`), no `strict`, and each nullable field served as an optional field of its base type. `dispatch/4` already reads a missing field as nil.
   - A tool failure is a normal result with `isError: true` and the message the coach would get. An unknown tool is a protocol error.
   - `record_progress` from the endpoint logs `source: :editor` with its evidence.
   - `record_skip_check` from the endpoint: the dispatch option forces `source: :editor`. The reply and quote rules do not apply, because the server never sees the conversation. The skill must still be an open step with a skip credit. The engine maps the verdict exactly as for a coach check. A changed plan is stored as a version with `author: :editor`. The Gap row already reads "reported by your coding agent" (TASK-095).
5. **Isolation.** The learner comes only from the bearer token, never from params. A controller test proves one learner's token cannot read or write another learner: give a second learner's skill id, and the result is an error that changes nothing.
6. **Work log D20.** Add "D20. The agent endpoint: hand-written, over the coach's tools" to `.worklog/README.md`, before `## Anything else`. It is hand-written and about 150 lines, matching D9; no library was confirmed to follow the July 2026 revision; Tidewave hand-writes its own. Say how to reverse it. Shorten older entries in this same commit to stay under 200 lines: never delete, never renumber. The commit message ends with `Decision: D20` as the very last line, after `Co-Authored-By:`.

Follow the Standing rules in nazgul/plan.md. No API key is involved: the learner's own agent is the model.

## Acceptance Criteria
- [ ] `mcp_controller_test.exs` walks both handshakes and lists and calls each of the four tools. It shows: a notification gets 202 with no body; an unknown method and malformed JSON get the specified JSON-RPC errors; an unknown tool is a protocol error; a tool failure is a result with `isError: true`; GET and DELETE get 405; no token, or a bad one, gets 401; a foreign `Origin` gets 403 and none passes.
- [ ] A test proves one learner's token cannot touch another learner's data. An editor `record_skip_check` stores `source: :editor` and an `:editor` plan version and moves the step's hours. `api_controller_test.exs` passes unchanged. D20 is in the work log, the log is under 200 lines, and the commit's last line is `Decision: D20`.
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored; the resume token is never logged. Any HTTP in tests goes through `Req.Test` stubs or `Phoenix.ConnTest`.

## Pattern Reference
- lib/switchback_web/controllers/api_controller.ex:9, 38-51 (the bearer check to extract)
- lib/switchback_web/router.ex:16-25 (the `:api` pipeline and scope)
- lib/switchback_web/plugs/keyless_dev_tools.ex (an existing plug module)
- deps/tidewave/lib/tidewave/mcp/handler.ex (a worked example of the earlier handshake; read it, do not copy its dependencies)
- test/switchback_web/controllers/api_controller_test.exs (token setup and 401 tests)

## File Scope

**Creates**:
- lib/switchback_web/plugs/bearer_auth.ex
- lib/switchback_web/plugs/origin_check.ex
- lib/switchback_web/controllers/mcp_controller.ex
- lib/switchback_web/mcp/*.ex (only if a helper earns its keep)
- test/switchback_web/controllers/mcp_controller_test.exs
- test/switchback_web/plugs/origin_check_test.exs (only if the Origin rule is not covered in the controller test)

**Modifies**:
- lib/switchback_web/controllers/api_controller.ex
- lib/switchback_web/router.ex
- lib/switchback/coach/tools.ex
- lib/switchback/coach/tool_specs.ex
- .worklog/README.md
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition 7.1-7.3; goal 3; verification item 5; anti-goal "source code leaving the learner's machine" (notes capped, no file reads)
- **TRD Component**: web layer, Coach tools (nazgul/docs/trd.md)
- **ADR Reference**: ADR-001; work-log D9, D10, D20

## Implementation Log

### Attempt 1
- Built the shared `BearerAuth` and `OriginCheck` plugs, `Mcp.BodyParser` (before `Plug.Parsers`, answers -32700), `Mcp.Protocol` (revision and header rules), `McpController` (`message/2`, a head per method), the `:mcp` pipeline, `ToolSpecs.protocol/1`, and editor source in `Tools` (`record_progress`, `record_skip_check`, `:editor` plan versions).
- Tests: 29 in mcp_controller_test.exs at 8ef6448 (30 after the rework at f5a607a; 35 once TASK-098 added its five; counted from the commits in TASK-105) plus api_controller_test.exs unchanged; `mix precommit` 904 passed; e2e 25 passed (no E12 flake).
- Red-run: file-level RED at base (exit 1, no case named by the runner); per-case hand capture in a scratch worktree at base: 28 of 29 cases fail, `no response mints a session id` passes at base (nothing to mint there).
- Judgment calls are in docs/agent-decisions.md under TASK-097. D20 is in the work log (196 lines).

### Attempt 2 (Group 13 rework, coordinator)
- The rework touches docs and one comment only:
  - Work log D8 to D11: the " - " joins are now the template's " · " separator.
  - D20: names `todays_session` and the required quote.
  - tools.ex: the `editor_check` comment.
  - docs/agent-decisions.md: "GROUP-13 review: the rework calls".
- The code findings from the review are on TASK-105, item 7.

## Review Results

### Attempt 1
