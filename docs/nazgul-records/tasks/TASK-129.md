---
status: DONE
---
# TASK-129: Connect your coding agent copies the whole ready-to-run command, not just the token

## Metadata
- **ID**: TASK-129
- **Group**: 19
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-128
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback_web/components/agent_connect.ex", "lib/switchback_web/agent_token.ex", "lib/switchback_web/components/layouts.ex", "test/switchback_web/live/agent_connect_test.exs", "test/e2e/agent_token_test.exs", "README.md", "DESIGN.md", "docs/video-outline.md", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 82, after TASK-128; the owner's request while testing, so it runs before TASK-125
- **Traces to**: the owner, 2026-12-08 ("why not copy the whole command so we don't need to replace the token?"); addition §5 "Connect your coding agent" (docs/superpowers/specs/2026-12-06-evidence-and-editor-design.md:208); TASK-099's decisions (docs/agent-decisions.md:1288-1300, 1330-1334, 1431-1433)
- **Retry count**: 0/3
- **Created at**: 2026-12-08T05:05:00Z
- **Claimed at**: 2026-12-08T05:20:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 64a836786e4e5973dcd5fe76b8cf0062dd68ff84
- **Decision**: none (no work-log change)
- **UI task**: yes
- **Source**: manual (the owner's request, 2026-12-08)

## Description
Today the dialog shows two lines, `export SWITCHBACK_TOKEN="<paste the token>"` and `claude mcp add ... --header "Authorization: Bearer $SWITCHBACK_TOKEN"`. Copy token copies only the token, so the learner pastes it into line 1 by hand. The single line also overflows its box with a scrollbar.

The owner asked for the whole command to be copied, so nothing needs replacing. Keep what the addition's rule protects: the token never shows on screen and is never in the server HTML. It is fetched only on the click.

- **The command.** Copy one ready-to-run line:
  - `claude mcp add --transport http switchback <url>/mcp --header "Authorization: Bearer <token>"`
  - The env-var step existed only so the token was never typed. With the token filled in by the copy, it adds nothing.
  - Keep the syntax verbatim from https://code.claude.com/docs/en/mcp (TASK-099 read it on 2026-12-07; re-read it now and log the date).
- **On screen.** The same command with the token masked, for example `Bearer ••••••••` or `Bearer <your token>`. It wraps inside its box instead of scrolling sideways.
- **Steps.** "1. Copy the command. 2. Run it in a terminal, from the folder you will practise in." The Claude Code prompt line stays.
- **Button.** "Copy command" is the one primary action, with the same busy state, 10 s limit, focus return and status messages, reworded for the command.
- **Fallback.** When the clipboard refuses, the read-only field holds the full command, filled in by the hook as today with the token.
- **Single source.** Build the command on the server: `AgentConnect` owns the template, and the `agent_token` event replies with the command, or the token plus the template. The JS must not keep a second copy of the command text.

## Acceptance Criteria
- [ ] Copy command puts the full, runnable command with the real token on the clipboard. The e2e test reads the clipboard, or the fallback field, and checks the command and the token.
- [ ] The token never appears in the server-rendered HTML, and the visible command is masked. A LiveView test guards that the dialog's HTML holds no token.
- [ ] The command wraps with no sideways scroll at 390 px and at 1440 px.
- [ ] README, DESIGN.md and the video outline describe the new flow wherever they described the old one.
- [ ] docs/agent-decisions.md logs the owner's change against the addition's two-line form, why it keeps the token-only-on-click rule, and how to reverse it.
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
- **Command.** `AgentConnect.command/1` builds `claude mcp add --transport http switchback <url>/mcp --header "Authorization: Bearer <token>"` from one private template; the URL is `url(~p"/mcp")`, so the dialog's `mcp_url` attr is gone. Syntax re-read at https://code.claude.com/docs/en/mcp on 2026-12-08, unchanged.
- **Reply.** `AgentToken` answers `agent_token` with `%{command: ...}` (no bare token). The `.Account` hook writes `reply.command` to the clipboard (ClipboardItem, writeText fallback) or into the read-only field; it holds no command text of its own.
- **Dialog.** Steps "1. Copy the command. 2. Run it in a terminal, from the folder you will practise in."; the box renders the template with an `aria-hidden` `••••••••` mask plus sr-only "your token"; `whitespace-pre-wrap wrap-break-word`, no `overflow-x-auto`. Button "Copy command"; busy state, 10 s limit and focus return unchanged; status strings reworded; field label "The command, with your token". Ids and the event name are unchanged (logged).
- **Prompt line (coordinator addition).** The dialog now says to type `/mcp__switchback__today`, the form the owner's live run verified on 2026-12-08; video outline updated; logged as superseding TASK-099's note. No test pinned the old text.
- **Scope.** docs/owner-todo.md added to Files modified: its TASK-105 dialog check and TASK-099 resume-token note named "Copy token". Line 77 left for the coordinator, as asked.
- **Tests.** agent_connect_test.exs: 4 of 5 fail at 64a8367 (masked one-line command, reply carries the whole command with this learner's token, dialog holds no token before or after the reply, focused primary action labelled "Copy command"); the hand-copy field test is unchanged. test/e2e/agent_token_test.exs (`:e2e`, captured by hand at 64a8367): 4 of 4 fail (clipboard never reports "Command copied"; refused-clipboard field holds a bare token, not the command; command box overflows 612 px at 390 and 386 px at 1440).
- **Results at 5429ce7.** `mix precommit` exit 0, 1125 passed, credo no issues. `mix test --only e2e test/e2e/agent_token_test.exs`: 4 passed. Full `mix test --only e2e` at 06bb1ac: 45 passed.

## Commits
06bb1acc0e281e642a2f517a126494de347eabc9
7e45ff03d68820a521f9ef0f674d45c67d5eb8b4
5429ce75c237f1b87fe6ac01b502bfd9826dbf23

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. Never pad a test to satisfy the check.
- **Scope.** Only this dialog's copy flow and its docs.

Coordinator merge and evidence (2026-12-08):
- **Verified.**
  - The template lives only in `AgentConnect.template/0`. The reply carries `command`, and the hook keeps no copy of the command text.
  - The dialog renders the masked command.
  - The no-token test checks the dialog before and after the reply.
  - The prompt line now gives the verified `/mcp__switchback__today`, which the coordinator added mid-task.
- **Red run.** red-run.sh confirmed RED at 64a8367 for agent_connect_test.exs. test/e2e/agent_token_test.exs is tagged `:e2e`, so red-run's base run excludes it. The implementer captured its base failure by hand: 4 of 4 fail at 64a8367, with the box overflowing 612 px at 390 and 386 px at 1440. That is the hand-captured e2e evidence, with the one-move gate switch, logged.
- **Merge.** a64faf5. The suite passes 1125 on the merged branch.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/agent_connect_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 64a836786e4e5973dcd5fe76b8cf0062dd68ff84
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/agent_connect_test.exs` in a detached worktree at `64a836786e4e5973dcd5fe76b8cf0062dd68ff84`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 26s
  - captured-by: scripts/red-run.sh at 2026-12-08T04:42:43Z
<!-- red-run.sh:end -->
