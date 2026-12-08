---
status: DONE
---
# TASK-098: The session brief: the `today` prompt, the `todays_session` tool and the server instructions, built in code with no model call

## Metadata
- **ID**: TASK-098
- **Group**: 13
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-097
- **Delegates to**: none
- **Files modified**: ["lib/switchback/coach/session_brief.ex", "lib/switchback_web/controllers/mcp_controller.ex", "lib/switchback_web/mcp/*.ex", "lib/switchback/coach/tools.ex", "lib/switchback/coach/tool_specs.ex", "test/switchback/coach/session_brief_test.exs", "test/switchback_web/controllers/mcp_controller_test.exs", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 57
- **Traces to**: addition section 7.3 (`todays_session`, the `today` prompt, `instructions`); verification item 5 ("each tool and the prompt"); anti-goal "source code leaving the learner's machine"
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: cc8c47d5f5a1b27ac8ee1ce4c2f30e1d25424f2c
- **Decision**: none (D20 is logged by TASK-097)
- **UI task**: no

## Commits
46cd02faae71ec31c82560339e169304659e432d

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/session_brief_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: cc8c47d5f5a1b27ac8ee1ce4c2f30e1d25424f2c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/session_brief_test.exs` in a detached worktree at `cc8c47d5f5a1b27ac8ee1ce4c2f30e1d25424f2c`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 99s
  - captured-by: scripts/red-run.sh at 2026-12-07T07:09:14Z
- red-run: test/switchback_web/controllers/mcp_controller_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: cc8c47d5f5a1b27ac8ee1ce4c2f30e1d25424f2c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/controllers/mcp_controller_test.exs` in a detached worktree at `cc8c47d5f5a1b27ac8ee1ce4c2f30e1d25424f2c`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 30s
  - captured-by: scripts/red-run.sh at 2026-12-07T07:09:46Z
<!-- red-run.sh:end -->
<!-- Filled by scripts/red-run.sh before IN_PROGRESS -> IMPLEMENTED: one entry per changed test file, each failing at base. -->

## Merge Evidence
- Merged `--no-ff` at 286ef52; `mix test` 915 passed, 33 excluded.
- E2E at 46cd02f in the task worktree, coordinator runs: 24/25, 25, 25. E12 is the only failure. It checks page navigation and coach starters, which this task does not touch (diff: session_brief, tools and tool_specs dispatch, mcp_controller and their tests). It is the known flake, filed on TASK-105.

## Description
Piece C of the addition, the session brief (section 7.3). Section 12's cut order puts the `today` prompt third: if time is short, keep `todays_session` and drop the prompt. Build both if you can.

1. **`Switchback.Coach.SessionBrief`** (`lib/switchback/coach/session_brief.ex`). It builds the brief from the learner's data through the contexts (`Paths.today/2`, the plan, the profile, the credits), with no model call. The brief says:
   - who the learner is (home stack, strongest skills and levels);
   - today's skill, session n of m, minutes and target level;
   - what they may skip and why (the credit reasons, checked or generic);
   - the rules for the agent:
     - coach, do not solve;
     - set one small exercise with tests in a scratch folder;
     - give hints before answers;
     - run the tests;
     - then call `record_progress` with a one-line note;
     - send short notes only, never source code.

   With no goal or no open step, it says so plainly.
2. **`todays_session` tool**, for clients without prompts. It is served on the endpoint and dispatched through `Coach.Tools.dispatch/4`. It is endpoint-only: it is not added to the coach's tool list, so the coach's tool list stays as TASK-093 left it. It has an empty-object input schema.
3. **`today` prompt.** `prompts/list` returns it, and `prompts/get` returns the brief as the prompt's message, in the shape the specification names (re-read the prompts page).
4. **Server instructions.** A few sentences: what Switchback is and when to call each tool. Under 4,096 characters, with a test that checks the length.
5. The controller test calls `todays_session` and `prompts/get` for `today`, and checks that neither leaks another learner's data.

Follow the Standing rules in nazgul/plan.md.

## Acceptance Criteria
- [ ] SessionBrief tests: the brief names today's skill, the session count and the skip reasons. It carries the agent rules. It has a plain message for a learner with no goal. It makes no HTTP call; the Anthropic stub is never hit.
- [ ] Controller tests: `tools/list` has five tools, including `todays_session`. `tools/call todays_session` and `prompts/get today` return the brief for the token's learner only. The instructions are under 4,096 characters. The coach's own tool list does not include `todays_session`.
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored. Any HTTP in tests goes through `Req.Test` stubs or `Phoenix.ConnTest`.

## Pattern Reference
- lib/switchback/coach/walkthrough.ex:20-50 (a fixed text built from the learner's data)
- lib/switchback/paths.ex:483-525 (`today/2,3`, the session state)
- lib/switchback_web/controllers/mcp_controller.ex (TASK-097)

## File Scope

**Creates**:
- lib/switchback/coach/session_brief.ex
- test/switchback/coach/session_brief_test.exs

**Modifies**:
- lib/switchback_web/controllers/mcp_controller.ex
- lib/switchback_web/mcp/*.ex (if TASK-097 created helpers)
- lib/switchback/coach/tools.ex
- lib/switchback/coach/tool_specs.ex
- test/switchback_web/controllers/mcp_controller_test.exs
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition 7.3; goal 3; verification item 5
- **TRD Component**: Coach, web layer (nazgul/docs/trd.md)
- **ADR Reference**: ADR-001; work-log D20

## Implementation Log

### Attempt 1
Built `Coach.SessionBrief`, the endpoint-only `todays_session` tool (`ToolSpecs.endpoint_specs/0`, `Tools.dispatch` with `source: :editor`), the `today` prompt, and real instructions (about 800 characters). Tests: 40 in the two files pass; full suite 915 passed; e2e 24/25 with only E12 failing (known flake); precommit passes. Per-case red at base for the controller file: the five-tools list, both prompts cases, `todays_session` isolation, and the instructions test. Decisions in docs/agent-decisions.md.

## Review Results

### Attempt 1
