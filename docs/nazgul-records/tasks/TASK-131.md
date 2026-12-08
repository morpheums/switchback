---
status: DONE
---
# TASK-131: Today's session opens in VS Code, from Progress and from the Claude Code prompt

## Metadata
- **ID**: TASK-131
- **Group**: 19
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-130
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback/coach/session_brief.ex", "test/switchback/coach/session_brief_test.exs", "lib/switchback_web/components/session_components.ex", "lib/switchback_web/live/progress_live.ex", "lib/switchback_web/components/agent_connect.ex", "lib/switchback_web/controllers/mcp_controller.ex", "test/switchback_web/live/progress_live_test.exs", "test/switchback_web/live/agent_connect_test.exs", "README.md", "DESIGN.md", "docs/video-outline.md", "docs/agent-decisions.md", "docs/owner-todo.md", "test/e2e/open_in_vscode_test.exs"]
- **Wave**: 84, after TASK-130. The owner asked for it while testing, so it runs before TASK-125.
- **Traces to**:
  - The owner, 2026-12-08, during a live coached session: "Cant i have an option to open todays session in VSCode for example?"
  - Addition §5, the editor path (docs/superpowers/specs/2026-12-06-evidence-and-editor-design.md).
  - TASK-129, where the Connect dialog's server owns the command template.
- **Retry count**: 0/3
- **Created at**: 2026-12-08T06:10:00Z
- **Claimed at**: 2026-12-08T11:44:35Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 6c5b7bc47b466e1b95c88f1c00047aca312cef17
- **Decision**: none (no work-log change)
- **UI task**: yes
- **Source**: manual (the owner's request, 2026-12-08)

## Description
Today the learner starts the session by hand: they open their editor, open Claude Code, and type `/mcp__switchback__today`. The owner asked for a way to open today's session straight into VS Code.

**The verified mechanism.** On 2026-12-08 a docs check read https://code.claude.com/docs/en/vs-code, "Launch a VS Code tab from other tools". It found three things:
- The Claude Code extension registers the URI handler `vscode://anthropic.claude-code/open`.
- `prompt` is text to pre-fill, URL-encoded. It is pre-filled and not submitted.
- `session` resumes a session ID. Do not use it here.

The docs do not say whether a slash command in `prompt` works. The coordinator opened `vscode://anthropic.claude-code/open?prompt=%2Fmcp__switchback__today` on the owner's machine, and the owner's report is recorded under Implementation Notes. Re-read that docs page at claim and log the date.

What to build:
- **The action.** Progress's Today session field (`session_field`) gets one secondary action, "Open in VS Code", next to its existing actions. It is a plain link to `vscode://anthropic.claude-code/open?prompt=` followed by the URL-encoded `/mcp__switchback__today`.
  - Show it only when there is a session to do today: not on a day off, and not once the session is logged.
  - It never carries the token or any learner data, only the prompt.
- **The owner's choice, 2026-12-08.** The owner opened the link: Claude Code's VS Code panel opened with the prompt typed in. The owner chose both paths, with the link saying plainly that Enter starts it. Claude Code never sends a prompt a link carries. That is a deliberate safety rule, so do not try to get around it.
- **Helper line.** "Claude Code opens with today's prompt typed in. Press Enter to start." A second short line says it needs the Claude Code extension and Switchback connected. "Connect your coding agent" opens the existing dialog; reuse its trigger and do not copy it. Say that the prompt is filled in and the learner presses Enter.
- **Single source.**
  - Derive the prompt name from the MCP server's name (`server_info`, `mcp_controller.ex:164`) and the prompt's name.
  - Build the link in one function. The Connect dialog's prompt line, which TASK-129 sets to `/mcp__switchback__today`, reads the same source.
- **Link scheme.** Check from current Phoenix and Phoenix.HTML docs how `<.link href>` or `<a href>` treats a non-http scheme. Do not assume `"vscode://..."` passes as a plain string.
- **From Claude Code too.** The owner, 2026-12-08: "if am running the skill from claude directly, it should open the vs code, not only from the portal".
  - Add one rule to `SessionBrief`'s `@rules`, which the `today` prompt and `todays_session` both send. It goes after the scratch-folder rule: open the exercise folder in the learner's editor for them (VS Code: `code -n <folder>`), then give them its path and the test command.
  - Renumber the rules. Keep "never source code": the rule names a shell command, not code.
  - Log that this changes the addition's rule list at the owner's request.
- **Out of scope; log it as a possible follow-up only.**
  - Cursor and other forks: the docs give them no URI handler.
  - The CLI deep link `claude-cli://open?q=...` (https://code.claude.com/docs/en/deep-links): it opens a terminal and needs a first interactive registration.

## Acceptance Criteria
- [ ] A LiveView test on Progress shows `#open-in-vscode` with the exact encoded href on a study day. The test fails at the base.
- [ ] `session_brief_test`'s ordered-rules test includes the editor rule in its place. It fails at the base.
- [ ] On a day off, and once the session is logged, the link is absent. Test it only if that adds a real guard, not padding.
- [ ] The Connect dialog's prompt line and the link come from one source, and a test pins the prompt text once.
- [ ] The link holds no token. The `agent_connect` HTML test from TASK-129 still passes.
- [ ] README's editor path, DESIGN.md, if it lists the field's actions, and docs/video-outline.md, where it shows typing the prompt, mention the link.
- [ ] docs/owner-todo.md gains one line: try "Open in VS Code" and confirm Claude Code opens with the prompt filled in.
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
Implementer, 2026-12-08 (claimed 11:44Z, worktree .worktrees/TASK-131, branch feat/FEAT-001/TASK-131, base 6c5b7bc).

- **Docs re-read 2026-12-08.** vs-code page, "Launch a VS Code tab from other tools": the handler `vscode://anthropic.claude-code/open`; `prompt` is URL-encoded and pre-filled, never submitted; the URL opens in the focused VS Code window. mcp page, "Use MCP prompts as commands": `/mcp__servername__promptname` runs a prompt, and the server name is the configured name (the one `claude mcp add` gives it).
- **Phoenix link scheme (checked in deps, LiveView 1.2.15).** `<.link href>` calls `Phoenix.LiveView.Utils.valid_destination!/2`, which raises "unsupported scheme" for anything outside its allow-list (http, https, mailto, tel and others; no vscode) unless the href is given as `{scheme, rest}`. The link is `<.button href={{:vscode, "//anthropic.claude-code/open?" <> query}}>`. `JS.dispatch("click")` sends a real MouseEvent (js.ex docs).
- **Single source.** `McpController.today_command/0` is `"/mcp__#{@server_name}__#{@today_prompt.name}"`. `@server_name` also feeds `server_info` and, through `McpController.server_name/0`, the Connect command's `claude mcp add` name. The dialog's `#agent-connect-prompt` and the Progress link read `today_command/0`. The brief does not name the prompt (logged). To switch to `/switchback:today`, change `today_command/0` and the one href literal in progress_live_test.
- **The link.** In `session_field/1`'s plain branch (not a day off, not logged, not Try again, not the early question): `#open-in-vscode`, a default `.button` with the external-link icon, on its own row under the Ctrl Enter hint (8 px more above it on wide screens). Under it, `#vscode-help`, in muted small text: "Claude Code opens with today's prompt typed in. Press Enter to start." / "Needs the Claude Code extension and Switchback connected." plus `#vscode-connect`, a `link_button` that dispatches click to `#agent-connect-open` (the account menu's trigger and `.Account` hook; the dialog is not copied). `link_button`'s `click` attr is now `:any`. Checked in Playwright captures at 1366, 820 and 390 px; the scratch capture tests were removed before the commit.
- **Brief rule.** Rule 3 is now "Open that folder in their editor for them (VS Code: `code -n <folder>`), then give them its path and the test command." Rules renumbered 1 to 7.
- **Files modified gains test/e2e/open_in_vscode_test.exs** (logged): the one check of the JS path from the help line to the dialog.
- **Tests, by base result at 6c5b7bc** (lib/ checked out at base in the worktree, then restored from HEAD):
  - test/switchback_web/live/progress_live_test.exs: has a new test that fails at the base ("Open in VS Code types in the prompt the Connect dialog names, and carries nothing else": exact href, then the dialog's prompt line shows the href's decoded prompt). It also gains a `refute #open-in-vscode` in each of two existing tests, the day off and Done for today/Undo; these pass at the base. The file is RED (1 failure).
  - test/switchback/coach/session_brief_test.exs: the ordered-rules test is tightened ("carries the seven agent rules, in order", with the editor rule third). It fails at the base, so the file is RED.
  - test/e2e/open_in_vscode_test.exs: new, tagged `:e2e`, and fails at the base ("Could not find element .phx-connected #open-in-vscode"). It needs a hand capture, because red-run excludes `:e2e`.
  - test/switchback_web/live/agent_connect_test.exs: unchanged. All five tests pass, including TASK-129's no-token test.
- **Checks.** `env -u ANTHROPIC_API_KEY mix precommit`: "Result: 1129 passed (17 doctests, 20 properties, 1092 tests), 70 excluded". The e2e file passes at HEAD (1 passed). No push. No server was started or stopped. The e2e run served the test endpoint on :4002 only.
- **Reviewer diff:** nazgul/reviews/TASK-131/diff.patch (feature branch..HEAD).

## Commits
385856c5aa986e6c0dbb9f255b3129532a252a88
37c93fcfd13e528aaf3f22808052598369ae7657

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. Never pad a test to satisfy the check.
- **Scope.** Only this link, its single source and its docs.
- **MCP config.**
  - The VS Code extension shares its MCP configuration with the CLI.
  - `claude mcp add` defaults to the local scope, which ties the server to the folder it ran in, so the link works in that folder's VS Code window.
  - State this in the helper or the README. Do not change the Connect command's scope without logging why.

Coordinator merge and evidence (2026-12-08):
- **Verified.**
  - `McpController.today_command/0` is the one source. The dialog's prompt line and the link read it, and `server_name/0` also feeds the Connect command.
  - The href is a `{:vscode, rest}` tuple, because `<.link>` rejects the scheme as a plain string. It carries the prompt only.
  - Brief rule 3 opens the folder with `code -n`.
  - The brief does not read the prompt name. That keeps Coach free of the web layer, and it is logged.
- **Red run.** red-run.sh confirmed RED at 6c5b7bc for progress_live_test and session_brief_test. test/e2e/open_in_vscode_test.exs is new and tagged `:e2e`, so red-run's base run excludes it. The implementer captured its failure by hand: it could not find `#open-in-vscode`, which does not exist at the base. That is the hand-captured e2e evidence, with the one-move gate switch, logged.
- **Merge.** 8863cd8. The suite passes 1129 on the merged branch, and the two dialog e2e files pass 5 of 5.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/progress_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6c5b7bc47b466e1b95c88f1c00047aca312cef17
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6c5b7bc47b466e1b95c88f1c00047aca312cef17`; 2 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 39s
  - captured-by: scripts/red-run.sh at 2026-12-08T12:00:21Z
- red-run: test/switchback/coach/session_brief_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6c5b7bc47b466e1b95c88f1c00047aca312cef17
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `6c5b7bc47b466e1b95c88f1c00047aca312cef17`; 2 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 39s
  - captured-by: scripts/red-run.sh at 2026-12-08T12:00:21Z
<!-- red-run.sh:end -->
