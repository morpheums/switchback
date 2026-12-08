---
status: DONE
---
# TASK-099: "Connect your coding agent" in the account menu: the `claude mcp add` command and a copy-token button that reveals the token only on click

## Metadata
- **ID**: TASK-099
- **Group**: 13
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-098
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/components/layouts.ex", "lib/switchback_web/components/agent_connect.ex", "lib/switchback_web/agent_token.ex", "lib/switchback_web/router.ex", "test/switchback_web/live/agent_connect_test.exs", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 58
- **Traces to**: addition sections 7.3 (last bullet), 10 (second owner item); goal 3
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 286ef528216410e6f4b4d757eef748e45ea7efa6
- **Decision**: none (D20 is logged by TASK-097)
- **UI task**: yes (account menu item and a small dialog in the book look; DESIGN.md)

## Commits
22f8c07
cf6f5a0

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/agent_connect_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 286ef528216410e6f4b4d757eef748e45ea7efa6
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/agent_connect_test.exs` in a detached worktree at `286ef528216410e6f4b4d757eef748e45ea7efa6`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 42s
  - captured-by: scripts/red-run.sh at 2026-12-07T07:37:56Z
<!-- red-run.sh:end -->
- Per-case hand capture: the runner named no case. The file was run at 286ef52 in a detached scratch worktree, `.worktrees/scratch-099`, since removed. 0 of 3 passed:
  - "the account menu offers to connect a coding agent with the endpoint's command": FunctionClauseError in ProfileLive.handle_event/3 (no such menu item or command element).
  - "Copy token asks the server, which replies with this learner's token": ProfileLive.handle_event/3 has no clause for "agent_token".
  - "the dialog holds no token before the click": ArgumentError, no `#agent-connect-dialog` element.
<!-- Filled by scripts/red-run.sh before IN_PROGRESS -> IMPLEMENTED: one entry per changed test file, each failing at base. -->

## Merge Evidence
- Merged `--no-ff` at 01bcf65. `mix test` passed 918, with 33 excluded. In the worktree, `mix precommit` passed and `mix test --only e2e` passed 25 of 25.
- layouts.ex went from 589 to 627 lines: the menu item, the dialog call, and about 28 lines of copy code in the existing `.Account` hook. The dialog markup is in agent_connect.ex (55 lines).
- Group 13 rework cf6f5a0, merged `--no-ff` at e20b4c9. `mix precommit` passed 925 in the worktree. No test file changed.

## Description
Piece C of the addition, the way in for the learner (section 7.3, last bullet), and the owner's check (section 10).

1. **Menu item.** The account menu (layouts.ex ~319-370, beside "Copy resume link" and "Start over") gains "Connect your coding agent". It opens a small dialog that shows:
   - the `claude mcp add --transport http` command for this server's `/mcp` URL (`SwitchbackWeb.Endpoint.url/0`), with the bearer token read from an environment variable, for example `SWITCHBACK_TOKEN`. Check the exact `claude mcp add` flags and header syntax against Claude Code's current documentation (code.claude.com) through a web-fetch agent, not from memory;
   - one sentence on what it does: your coding agent can read today's session and log your work, and no source code is sent;
   - a "Copy token" button.

   Put the markup in a new component module, `SwitchbackWeb.AgentConnect` (`lib/switchback_web/components/agent_connect.ex`), with attr declarations. `layouts.ex` is already 589 lines.
2. **Token only on click.** The rendered HTML of the new dialog holds no token. The click asks the server, which replies with the token. Use a colocated hook's `pushEvent` with a `{:reply, %{token: ...}, socket}` answer, through an `on_mount` module that attaches a `handle_event` hook: `SwitchbackWeb.AgentToken` (`lib/switchback_web/agent_token.ex`), added to the `:learner` live_session's `on_mount` list in the router. The hook copies the token to the clipboard. The token is never logged.

   Note for the owner (put it in `docs/owner-todo.md` under "Decisions for you"): the existing "Copy resume link" control already renders the same token inside its `data-url` attribute. The new dialog adds no exposure, but the menu as a whole does not keep the token off the page.
3. **Owner item.** Add to `docs/owner-todo.md`, under "On the keyed server" or a new "Editor path" heading: "Connect Claude Code to `/mcp` from a scratch folder and run `/switchback:today`. Report which handshake it used and any tool it refused." (addition section 10).

Follow the Standing rules in nazgul/plan.md, rules 10 and 12.

## Acceptance Criteria
- [ ] A LiveView test: the account menu has the "Connect your coding agent" item. The dialog's command names `/mcp` and an environment variable. The page's HTML before the click holds no token in the new dialog.
- [ ] A LiveView test: the copy-token event replies with a token that `Learners.verify_resume_token/2` accepts for the current learner. The owner-todo items are added.
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored; the token is not logged. Any HTTP in tests goes through `Req.Test` stubs.

## Pattern Reference
- lib/switchback_web/components/layouts.ex:315-460 (the account menu, the resume link and its colocated hook)
- lib/switchback_web/coach_page.ex:1-15 (an `on_mount` module using `attach_hook/4`)
- lib/switchback_web/router.ex:36-45 (the `:learner` live_session's on_mount list)

## File Scope

**Creates**:
- lib/switchback_web/components/agent_connect.ex
- lib/switchback_web/agent_token.ex
- test/switchback_web/live/agent_connect_test.exs

**Modifies**:
- lib/switchback_web/components/layouts.ex
- lib/switchback_web/router.ex
- docs/agent-decisions.md
- docs/owner-todo.md

## Traceability
- **PRD Acceptance Criteria**: addition 7.3, 10; goal 3
- **TRD Component**: web layer (nazgul/docs/trd.md, Frontend)
- **ADR Reference**: ADR-001; work-log D6 (cookie plus resume link), D20

## Implementation Log

### Attempt 1
Two implementer dispatches could not run Bash, because the safety check returned no verdict, a tool outage. The first wrote `agent_token.ex` and the router line. The coordinator reviewed those (the `{:halt, reply, socket}` hook reply is documented at phoenix_live_view.ex:1699), then finished the task itself:
- `SwitchbackWeb.AgentConnect.dialog/1`, with ids `#agent-connect-dialog`, `#agent-connect-command`, `#agent-connect-prompt`, `#agent-token-status`, `#agent-connect-close` and `#agent-token-copy`.
- The `#agent-connect-open` menu item, and the copy code in the `.Account` hook (a ClipboardItem holding the pending reply, falling back to writeText).
- `test/switchback_web/live/agent_connect_test.exs` (3 cases).
- The owner-todo items: the resume-token note, and the Editor path check.
- The docs/agent-decisions.md entry. The command comes from https://code.claude.com/docs/en/mcp; see nazgul/context/claude-code-mcp-add.md.

### Attempt 2 (Group 13 rework, coordinator)
- Copy token now has `variant="solid"` and `autofocus`: one primary action, which also gets the first focus.
- The `/dev/demo` crash finding was not reproducible as described. The dialog renders only with a learner scope (layouts.ex:211), and DemoLive has none. This is logged in docs/agent-decisions.md.
- The other UI findings (a manual fallback, a busy state, a timeout) are on TASK-105, item 7.

## Review Results

### Attempt 1
