---
status: DONE
---
# TASK-132: GROUP-19 review follow-ups: dialog focus return, focus kept while busy, "saves 0 h", Clock.today

## Metadata
- **ID**: TASK-132
- **Group**: 20
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-125
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback_web/components/layouts.ex", "lib/switchback_web/components/path_components.ex", "lib/switchback_web/profile_editor.ex", "lib/switchback_web/components/skill_editor.ex", "test/e2e/agent_token_test.exs", "test/e2e/open_in_vscode_test.exs", "test/e2e/resume_link_test.exs", "test/switchback_web/live/path_live_test.exs", "test/switchback_web/components/*_test.exs", "docs/agent-decisions.md", "assets/css/app.css"]
- **Wave**: 85, after the GROUP-19 review
- **Traces to**: the GROUP-19 review's non-blocking findings (nazgul/reviews/GROUP-19/, a11y-reviewer and architect-reviewer); TASK-128's coordinator follow-up (path_components.ex:601); TASK-131's logged follow-up (focus after the dialog)
- **Retry count**: 1/3
- **Created at**: 2026-12-08T13:00:00Z
- **Claimed at**: 2026-12-08T12:40:07Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 7d2476b3cd670bbe4a62a548b754ab2b39c18fa3
- **Decision**: none (no work-log change)
- **UI task**: yes (behaviour and one label; no new look)
- **Source**: manual (coordinator, from the GROUP-19 review, 2026-12-08)

## Description
The GROUP-19 review approved with no blocking findings. These are the items worth fixing, grouped as one task. The rest are logged for the final report.

- **Focus return after the Connect dialog** (a11y MEDIUM). `layouts.ex` about line 499 always focuses `#account` when the dialog closes.
  - Since TASK-131, Progress's help link (`#vscode-connect`) opens the dialog, by dispatching a click to `#agent-connect-open`. Closing it should return focus to whatever opened it.
  - Save `document.activeElement` when the dialog opens.
  - On close, focus it if it is still in the document, visible, and not inside the closed account menu. Otherwise fall back to `#account`, as opening from the menu does today.
- **Focus kept while busy** (a11y LOW). `copyReply` sets `button.disabled` while the button has focus, so the browser can drop focus to `body`.
  - Keep the button focusable during the fetch: `aria-disabled="true"` plus a guard that ignores clicks while busy. Keep `aria-busy`.
  - Copy command's focus behaviour and the resume link's explicit focus on `#account` after a copy stay as they are.
- **"saves 0 h"**. Path's row meta (`path_components.ex` about line 601) reads "· X saves **0 h**" when a missing step's only credit rounds to no hours. TASK-128 kept the checked helper on purpose, per addition 6.3: "a credit of 1 percent rounds to no hours, and the row still says it was checked".
  - Say that the credit is under an hour, in the words `Estimate` uses for such a credit (TASK-128). Do not show "0 h".
- **Clock.today** (architect LOW). `skill_editor.ex:291` and `profile_editor.ex:178` call `Date.utc_today()` for the current year. Use `Switchback.Clock.today/0`, as TASK-124 did everywhere else.

## Acceptance Criteria
- [ ] An e2e test opens the dialog from Progress's `#vscode-connect`, closes it, and finds focus back on `#vscode-connect`. Opening from the menu still returns focus to `#account`. It fails at the base, captured by hand because it is `:e2e`.
- [ ] An e2e test, or an existing one tightened, shows focus stays on Copy command while the reply is pending. Do this only if it can be made reliable; otherwise log why not.
- [ ] A LiveView or component test: a row whose helper saves 0 hours names the credit and shows no "0 h". It fails at the base.
- [ ] No `Date.utc_today()` call is left in `lib/` outside `Switchback.Clock`.
- [ ] **Checks.**
  - `mix precommit` passes.
  - The touched e2e files pass.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
Implementer, 2026-12-08 (claimed 12:40Z, worktree .worktrees/TASK-132, branch feat/FEAT-001/TASK-132, base 7d2476b).

- **Dialog focus return (layouts.ex, `.Account`).** `#agent-connect-open`'s click saves `document.activeElement` before the menu hides. Progress's `#vscode-connect` dispatches that click, so the saved element is the link. On `close`, focus goes to it if it is connected, not `body`, not inside `#account-menu` and has a client rect; otherwise to `#account`. The saved element is cleared on every close. Known limit, logged: Safari does not focus a button on a mouse click, so a mouse open from Progress in Safari falls back to `#account`; the fix (`JS.focus()` before the dispatch) is in session_components.ex, outside the file list.
- **Focus while busy.** `copyReply` sets `aria-disabled` and `aria-busy` instead of `disabled`. A shared `onIdleClick(button, run)` registers both buttons' handlers and ignores a click while the button has `aria-busy`. What each button does after a copy is unchanged.
- **Files modified gains assets/css/app.css** (logged): `.btn-go--solid[aria-disabled="true"]` joins the `:disabled` rule, so Copy command keeps its busy look.
- **"saves 0 h".** `row.saves` comes from `Layout.row/4` (carry + already, an integer that the Time row, the API and the sums also read), so the wording sits in path_components.ex: `saved_text(0)` is "less than an hour", Estimate's words for that credit (estimate.ex reason/2). Noted for the final report, not fixed: on a part-way step the meta credits the helper with the held level's hours too.
- **Clock.today.** skill_editor.ex `year_range/2` and profile_editor.ex `pick_last_used/2` call `Clock.today()` (aliased). `grep -rn "Date.utc_today" lib/` gives only lib/switchback/clock.ex:6. No test is added for this item (logged).
- **Tests, by base result at 7d2476b** (lib/ and assets/ checked out at the base in the worktree, then restored):
  - test/switchback_web/live/path_live_test.exs: new test "a known skill whose credit rounds to no hours saves less than an hour, never 0 h". It fails at the base: `left: "Tool · today, session 1 of 3, continue here · Docker saves 0 h"`, Result 56/57 passed.
  - test/e2e/open_in_vscode_test.exs: its one test is tightened. It closes the dialog opened from `#vscode-connect` and reads focus there, then opens from the menu and reads focus on `#account`. Command: `env -u ANTHROPIC_API_KEY mix test --only e2e test/e2e/open_in_vscode_test.exs test/e2e/agent_token_test.exs`. At the base: `assert_receive {:from_progress, "vscode-connect"}` gets `{:from_progress, "account"}`, Result 4/6 passed (4 runs out of 4).
  - test/e2e/agent_token_test.exs: new test "while the clipboard is pending, Copy command keeps focus and ignores another press". It fails at the base in the same run: `{:pending, %{"busy" => true, "focused" => false}}`. With the guard removed, it fails on `{:writes, 2}`.
  - test/e2e/resume_link_test.exs: unchanged. It passes with the change.
  - Why the e2e tests read focus from an event or after a frame: at the base, `assert_has("#x:focus")` passed. It caught two brief states: Chromium's own refocus of the opener before `close`, and the disabled button that keeps focus for a frame (logged).
- **Checks.** `env -u ANTHROPIC_API_KEY mix precommit`: "Result: 1130 passed (17 doctests, 20 properties, 1093 tests), 72 excluded", credo found no issues. `env -u ANTHROPIC_API_KEY mix test --only e2e test/e2e/open_in_vscode_test.exs test/e2e/agent_token_test.exs test/e2e/resume_link_test.exs`: "Result: 8 passed". With `--repeat-until-failure 8`, the two dialog files passed 9 of 9 runs. No push. No server was started or stopped. The e2e runs served the test endpoint on :4002 only.
- **red-run.sh, tried for path_live_test** (`--copy` and `--filter` set to that file, `--project-root` the worktree, `--state-root` the main tree): exit 6, INDETERMINATE. Its detached tree at 7d2476b has no deps ("Can't continue due to errors on dependencies"), so it wrote no evidence block. The hand capture above stands until the coordinator's run.
- **Reviewer diff:** nazgul/reviews/TASK-132/diff.patch (feature branch..HEAD, 295 lines).

## Commits
20ab2939c5da3b3bf6c3fe6d01337941098488bb
af01a74a4534af1c0de1247e4c8d79bd38c7a963
33fcf9f94a88aae3ffe2d2a1f85be07f1f7b0a43

Coordinator notes:
- **Base SHA.** At claim, set it to the feature branch's HEAD the worktree was created from.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in a tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. Never pad a test to satisfy the check.
- **Scope.** Only these four items. The other review notes are logged in the final report:
  - `finished_summary/3` loads every snapshot;
  - `restore_version`'s no-change check runs outside the transaction;
  - the token signing has no rate limit;
  - `today_command/0` lives on `McpController`;
  - the connector line, the week-strip ring, and `root.html.heex`'s generator script.

Coordinator merge and evidence (2026-12-08):
- **Verified.**
  - The dialog returns focus to its saved opener, and falls back to `#account`.
  - The copy buttons stay focusable with `aria-disabled` and `aria-busy`, behind one busy guard.
  - `saved_text(0)` reads "less than an hour".
  - No `Date.utc_today()` is left outside `Clock`.
- **Red run.** red-run.sh confirmed RED at 7d2476b for path_live_test, after a rerun with the main tree's deps. The two `:e2e` files were captured by hand: open_in_vscode_test gave 4/6 at the base, and agent_token_test's new test received `focused: false`. That is the hand-captured e2e evidence, with the one-move gate switch, logged.
- **Merge.** 9d59783. The suite passes 1130 on the merged branch, and the three dialog e2e files pass 8 of 8.

Coordinator evidence fix after the GROUP-20 review (cycle 1, CHANGES_REQUESTED on evidence only, 2026-12-08):
- **path_live_test.exs.** Recaptured with red-run.sh at 7d2476b, using the main tree's deps. RED confirmed: exit 1 in 65 s, at 13:35:26Z.
  - The entry still reads "(no FAIL: line reported for this file)". red-run.sh names a case only from a `FAIL:` line, and ExUnit never prints one. The same holds for every earlier task's entry; see TASK-125 and TASK-130.
  - The failing case is "a known skill whose credit rounds to no hours saves less than an hour, never 0 h". At the base it failed on `left: "Tool · today, session 1 of 3, continue here · Docker saves 0 h"`, with 56 of 57 passed (the implementer's base run, above).
  - The file holds no other new or changed test.
- **The two `:e2e` files.** Their base runs were captured by hand, because red-run.sh's base run excludes `:e2e`. They are listed under "Hand-captured evidence" below, outside the generated block. `resume_link_test.exs` is unchanged by the diff.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 7d2476b3cd670bbe4a62a548b754ab2b39c18fa3
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/path_live_test.exs` in a detached worktree at `7d2476b3cd670bbe4a62a548b754ab2b39c18fa3`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 65s
  - captured-by: scripts/red-run.sh at 2026-12-08T13:35:26Z
<!-- red-run.sh:end -->

### Hand-captured evidence (`:e2e`, not produced by red-run.sh)
- test/e2e/open_in_vscode_test.exs :: case "Connect your coding agent, under Open in VS Code, opens the Connect dialog and gets focus back when it closes"
  - pre-change-ref: 7d2476b3cd670bbe4a62a548b754ab2b39c18fa3. lib/ and assets/ were checked out at the base in the TASK-132 worktree, then restored.
  - result: FAILED. `assert_receive {:from_progress, "vscode-connect"}` received `{:from_progress, "account"}`. The command ran 4 of 4 times, 4/6 passed each time.
  - capture: `env -u ANTHROPIC_API_KEY mix test --only e2e test/e2e/open_in_vscode_test.exs test/e2e/agent_token_test.exs`
  - captured-by: hand (implementer; see docs/agent-decisions.md, TASK-132)
- test/e2e/agent_token_test.exs :: case "while the clipboard is pending, Copy command keeps focus and ignores another press"
  - pre-change-ref: 7d2476b3cd670bbe4a62a548b754ab2b39c18fa3, in the same run.
  - result: FAILED on `{:pending, %{"busy" => true, "focused" => false}}`. With the guard removed, it fails on `{:writes, 2}`.
  - capture: the same command as above.
  - captured-by: hand (implementer; see docs/agent-decisions.md, TASK-132)
