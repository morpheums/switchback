---
status: DONE
---
# TASK-135: Buttons redo: anthracite default, one 40 px height, finish in red on the skill line, icons on finish and connect

## Metadata
- **ID**: TASK-135
- **Group**: 21
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-134
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback_web/components/*.ex", "lib/switchback_web/live/*.ex", "assets/css/app.css", "test/switchback_web/live/*_test.exs", "test/switchback_web/components/*_test.exs", "test/switchback_web/*_test.exs", "test/e2e/*_test.exs", "test/support/*.ex", "DESIGN.md", "docs/agent-decisions.md", ".impeccable/mocks/headers/*"]
- **Wave**: 88, after TASK-134
- **Traces to**:
  - The owner, 2026-12-08, rejecting TASK-134's pale `control` buttons on sight: "This is awful."
  - The owner picked variant B ("I like option B, but why 3 different sizing? also I think the finish button should be in a different place, and the open in VS code and Connect your Coding Agent in the same place since they are related").
  - The owner chose placement 2 over the agents' pick of placement 1, saying: "I prefer option 2, but dont like the style, put in red too, and add icon, also to the connect to agent button add an icon".
- **Retry count**: 0/3
- **Created at**: 2026-12-08T15:40:00Z
- **Claimed at**: 2026-12-08T15:11:13Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 955844ddf656e0f58d062050832dfd856e83a662
- **Decision**: none (no work-log change)
- **UI task**: yes (owner-approved look)
- **Source**: manual (signed joint recommendation, rounds 2 and 3, with the owner's placement and colour choice)

## Description
Read the signed plan first: /private/tmp/claude-501/s/316670520783/scratchpad/headers/button-redo-B.md. It holds round 2 (variant B), round 3 (one height, order rule) and the build details. Renders sit beside it:
- buttons-ABC.png: variant B is the middle panel.
- b2-placements.png: the right panel is placement 2, the owner's choice. Also b2-body.png.
- The render script is b2-render.cjs.

Build round 2 and round 3 as signed, **with these owner overrides:**
1. **Placement 2, not 1.** "I've finished <skill>" (`#done-early`) goes on the skill line in the card body (`session_card`), right-aligned on the same row as the skill name, as in b2-body.png. It does NOT go into the continue field. The continue field keeps Done for today alone, with its Ctrl Enter hint.
2. **Red, with an icon.** `#done-early` takes the go look: the red fill and white label of Done for today, at 40 px. It gets `hero-flag` before the label, the same icon size as Done for today's `hero-check-circle`.
   - This is the owner's explicit exception to the One Red Rule. Record it in DESIGN.md as: two red buttons on Progress, Done for today (the session) and I've finished <skill> (the whole skill); every other screen keeps one.
   - The Ctrl Enter hint stays with Done for today only.
3. **Connect gets an icon.** `#vscode-connect` is the 40 px outline, with `hero-link` before "Connect your coding agent". It sits first in the card head, then `#open-in-vscode` (anthracite). `#vscode-help` is text only: "Opens Claude Code with today's prompt typed in. Press Enter to start."
4. **The confirm question still opens in the continue field,** as it does today, with `cancel-early` before `confirm-done` per the order rule. When `#done-early` is clicked, focus must land in that question (check what happens today and keep or add it), so the click and its answer connect for keyboard and screen-reader users.

**Everything else is as signed:**
- `button_class/1`:
  - default is the `ink-2` fill with a white label at weight 600, hovering to `primary` and expanding to `shell`; disabled stays `sunken`.
  - The new `outline` is a page fill with a 1.5 px `ink` edge and an ink label at 40 px, hovering to `primary-tint`.
  - `small` is the outline at 26 px, used only inside a line of text or a table row.
  - `danger` is a page fill with a danger edge and danger text.
  - `quiet` maps to outline.
- `link_button/1` defaults to outline.
- One 40 px height for buttons in a row. Solid stays 44 px on Start only.
- The order rule puts the lesser button on the left and the leader on the right, with source order matching what you see. `need-more` and `undo-session` come before `done-with-step`, and `cancel-early` comes before `confirm-done`.
- The outline rule: a lesser answer beside a filled leader takes outline. That covers `need-more`, `add-cancel` (profile_components.ex) and the skill editor's Cancel.
- Remove the `control` and `control-hover` tokens from app.css, and leave no user of them.
- DESIGN.md gets:
  - the Action Rule, the Buttons section and the frontmatter;
  - "go first in source order" changed to "go last in its row";
  - the One Red Rule exception above;
  - contrast rows: white on ink-2 10.1, ink-2 on ground 9.0, ink edge 17.6 on page and 15.8 on ground.
- **Tests:**
  - core_components_test: the default draws `bg-ink-2`, and outline and small draw the ink edge, replacing the `border-line-control` check. It must fail at base.
  - progress_live_test:
    - `#session-card #done-early` keeps its place in the card. It is still not in `#continue-field`.
    - `#vscode-connect` is no longer inside `#vscode-help`; assert it in the card head instead.
    - Add only checks that guard real behaviour: the focus after the click, and the order.
  - Update any test that asserts go-first order.
  - Meaningful tests only.
- **Copies:** put button-redo-B.md, buttons-ABC.png and b2-placements.png into .impeccable/mocks/headers/.
- **Render check before you report.** Use the test endpoint on :4002, or the scratchpad Playwright recipe. Render Progress (idle, and after clicking finish), Profile with the add panel open, and Start at 1440. Also render Path and Gap so no button there regressed. Report the PNG paths.
- **Log the icon choices** (`hero-flag`, `hero-link`) in docs/agent-decisions.md, with how to reverse them.

**Rules:**
- **mix.** Every run uses `env -u ANTHROPIC_API_KEY`, and only one `mix test` runs at a time.
- **Servers.** Never stop or start the :4000 dev server.
- **Before any UI edit,** read /Users/user/.claude-hack/skills/impeccable/reference/craft-floor.md.
- **Comments.** One line, and only where the why is not obvious.
- **Budget.** About 40 minutes. Build only the signed plan and the owner's overrides.

## Acceptance Criteria
- [ ] Every enabled default button is anthracite with a white label. None uses the pale `control` fill, and the `control` tokens are gone.
- [ ] Buttons in one row share a 40 px height. Small appears only inside text or table lines.
- [ ] `#done-early` is red with `hero-flag`, right-aligned on the skill line in `#session-card`, and not in `#continue-field`.
- [ ] `#vscode-connect` is a 40 px outline with `hero-link`, first in the card head beside `#open-in-vscode`. `#vscode-help` is text only.
- [ ] Clicking `#done-early` opens the confirm question in the continue field and moves focus into it.
- [ ] In each row the lesser button is on the left and the leader on the right, and source order matches the visual order.
- [ ] DESIGN.md records the new button system and the owner's two-red exception on Progress.
- [ ] `mix precommit` and the touched e2e tests pass. The new or tightened tests fail at the base.

## Implementation Notes
- Central: `button_class/1` in core_components.ex.
  - default: `ink-2` fill and edge, white label at 600, hover `primary`, expanded `shell`, disabled `sunken`.
  - outline (new): page fill, 1.5 px `ink` edge, ink label, 40 px, hover and expanded `primary-tint`.
  - small: the outline at 26 px. quiet maps to outline. danger: the outline with a danger edge and text.
  - `link_button/1` defaults to outline. The `control` and `control-hover` tokens are gone from app.css; a repo-wide grep finds no `bg-control`, `control-hover` or `{colors.control}`.
- Progress:
  - `#done-early` is a `go` with `hero-flag`, `ml-auto` on the skill line in `session_card`.
  - The card head is `#vscode-connect` (outline, `hero-link`), then `#open-in-vscode` (default). `#vscode-help` is text only.
  - The order is `cancel-early` before `confirm-done`, and `need-more` and `undo-session` before `done-with-step`.
  - `ask_early` pushes `sb:focus` to `#confirm-early` (`tabindex="-1"`). `cancel_early` pushes it back to `#done-early`.
  - The logged line's Undo and the completed line's Undo stay small.
- Outline rule: `add-cancel`, the skill editor's Cancel, `need-more`, Check my levels, Goal's Keep my goal (now first), Gap's custom Cancel (now first), and Path's rule-check row (all four become outline, so the row has one height).
- Copy command goes from solid to default, so its row with Close has one 40 px height. Start over's red-edged confirm grows from 36 px to 40 px to match its Cancel.
- Small, because these sit inside a line: the banner's Dismiss, and What the levels mean.
- DESIGN.md gets the frontmatter, the Action Rule, the Buttons section, the two-red exception on Progress, "go last in its row", the contrast rows and the session card text. docs/agent-decisions.md logs every call.
- Mocks: button-redo-B.md, buttons-ABC.png and b2-placements.png are in the main tree's .impeccable/mocks/headers/, which git ignores.
- Verification:
  - `mix precommit` passes 1132 tests (75 excluded).
  - All 51 e2e tests pass, open_in_vscode_test and agent_token_test included.
  - A hand check at 955844d: the 5 new or tightened tests fail, and the other 47 in those files pass.
  - Renders at 1440 are in the scratchpad's t135/png. The button heights measured on screen are all 40 px in rows (Start's solid is 44), and focus after the finish click is on `confirm-early`.

## Commits
eefae4d87b72cc11aeba3fcdfbe39e5680ae6c6a
9901b927cd43c04c5561c72171b5d918d6f6e7c6

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/core_components_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 955844ddf656e0f58d062050832dfd856e83a662
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `955844ddf656e0f58d062050832dfd856e83a662`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 33s
  - captured-by: scripts/red-run.sh at 2026-12-08T15:50:05Z
- red-run: test/switchback_web/design_system_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 955844ddf656e0f58d062050832dfd856e83a662
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `955844ddf656e0f58d062050832dfd856e83a662`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 33s
  - captured-by: scripts/red-run.sh at 2026-12-08T15:50:05Z
- red-run: test/switchback_web/live/progress_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 955844ddf656e0f58d062050832dfd856e83a662
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `955844ddf656e0f58d062050832dfd856e83a662`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 33s
  - captured-by: scripts/red-run.sh at 2026-12-08T15:50:05Z
<!-- red-run.sh:end -->
