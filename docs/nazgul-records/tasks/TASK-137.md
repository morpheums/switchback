---
status: DONE
---
# TASK-137: The finish-confirm question inline in Today's session, as facts (placement A); history step numbers no longer repeat

## Metadata
- **ID**: TASK-137
- **Group**: 23
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-136
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback_web/progress_view.ex", "lib/switchback_web/components/session_components.ex", "lib/switchback_web/live/progress_live.ex", "lib/switchback/paths/*.ex", "lib/switchback/planning/layout.ex", "lib/switchback/planning/diff.ex", "test/switchback/planning/diff_test.exs", "assets/css/app.css", "test/switchback_web/live/progress_live_test.exs", "test/switchback_web/live/*_test.exs", "test/switchback_web/*_test.exs", "test/switchback/paths/*_test.exs", "test/e2e/*_test.exs", "DESIGN.md", "docs/agent-decisions.md", ".impeccable/mocks/headers/*"]
- **Wave**: 90, after TASK-136
- **Traces to**:
  - The owner, 2026-12-08, on the demo video's confirm question (a paragraph in the continue field): "all this text on the top is not right … we need a clean look, find another way to present this".
  - Impeccable and the designer signed option A. The owner chose it: "Go with that one".
  - The video agent's take 2 report: history notes repeat a step number ("REST API moved to step 4, Elixir moved to step 4").
- **Retry count**: 1/3 (GROUP-23 a11y: after "Mark <skill> done", focus falls to the body and the completion isn't announced)
- **Created at**: 2026-12-08T19:30:00Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 15e84606621eec380af6a9228e9563a408345fc5
- **Decision**: none (no work-log change)
- **UI task**: yes (the owner-approved signed plan)
- **Source**: manual

## Description
**1. The signed plan, placement A. Build it exactly.**
- The plan is /private/tmp/claude-501/s/316670520783/scratchpad/headers/confirm-A.md; read it first.
- Its render is confirm-ABC.png (panel A), with the full frame in q-A.png, both in the same folder.

In short:
- **The question.** It opens inline in Today's session, under the skill line, in place of `#done-early`, which hides while the question is open.
  - It uses the open-row frame: a 1.5 px `shell` outline, radius 10, `shadow-lift`.
  - Its title is "Mark <skill> done?".
  - Three facts follow as label-and-value columns, stacking below a 760 px container:
    - **Sessions:** "N left drop out. <Next> starts today."
    - **Finish:** the old date, muted, then an arrow and the new date, semibold.
    - **Profile:** "<skill> at level N".
  - Then the action row: "You can undo it." on the left, [Cancel] as an outline button, and [Mark <skill> done] as the red go at the right edge. All buttons are 40 px.
- **The continue field.** While the question is open it shows only its status line. Done for today and its Ctrl Enter hint hide.
- **Accessibility.**
  - On open, focus goes to the title (`tabindex="-1"`, through the existing `sb:focus` push; retarget it from `#confirm-early`).
  - Escape (`phx-keydown="cancel_early" phx-key="Escape"` on the frame) and Cancel return focus to `#done-early`.
  - The frame is `role="group"` with `aria-labelledby` on the title. Reading order: title, facts, undo line, Cancel, confirm.
- **The code.**
  - `ProgressView.confirm_text/4` becomes a map of facts. Keep the existing cases: finished, or the finish "stays".
  - The `@confirm` branch moves from `session_field` into `session_card`.
  - `todo_skill` drops its confirm condition.
  - The card head's Connect and Open in VS Code stay visible.
  - Keep `#confirm-early` as the frame's id, so the existing data-from and data-to checks keep their meaning.
- **Unchanged.** "I've finished <skill>" stays red, the owner's TASK-135 exception.
- **DESIGN.md.** Update the session card description.
- **Copies.** Put confirm-A.md and confirm-ABC.png into .impeccable/mocks/headers/.

**2. History step numbers repeat. Time-box this to about 15 minutes.**
- In take 2 of the video, history v5 read "REST API moved to step 4, Elixir moved to step 4" and v6 read "REST API moved to step 3, Elixir moved to step 3".
- The likely cause: a step that needs no learning, such as REST API skipped in full, takes the number of the next step to learn under TASK-136's shared numbering.
- Find it, and decide honestly how such a step should read. It probably shouldn't be listed as "moved to step N" at all when it has no number on the path. Fix it at the source, with a test that fails at the base.
- If the cause isn't clear within about 15 minutes, report and leave it.

## Rules
- **Tests.** Only meaningful ones. New or tightened tests must fail at the base, 15e8460. Run red-run.sh on the non-e2e files. If you change an `:e2e` file, capture its base failure by hand.
  - Update the existing progress_live_test checks of the paragraph text into checks of the facts.
  - Add these checks: the frame renders in `#session-card`, not in `#continue-field`; Done for today is hidden while the question is open; focus goes to the title; Escape cancels.
- **mix.** Every run uses `env -u ANTHROPIC_API_KEY`, and only one `mix test` runs at a time.
- **Servers.** Never start or stop :4000. Run render checks on :4002.
- **Comments.** One line each, and only where the why is not obvious.
- **UI edits.** Read /Users/user/.claude-hack/skills/impeccable/reference/craft-floor.md before any UI edit.
- **Commits.** Author email 18014670+morpheums@users.noreply.github.com. End each message with "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>". Commit as you go. Never push.
- **Budget.** About 45 minutes.

## Acceptance Criteria
- [x] The confirm question renders inline in `#session-card` as a title, three facts, the undo line, then Cancel and the red confirm. No paragraph appears in the continue field.
- [x] While it is open, Done for today and its hint are hidden, and `#done-early` is hidden.
- [x] Focus goes to the title on open. Escape and Cancel return focus to `#done-early`.
- [x] History notes never give two different steps the same number.
- [x] `mix precommit` passes, and the new tests fail at the base.

## Implementation Notes
- **Worktree.** .worktrees/TASK-137, branch feat/FEAT-001/TASK-137, base 15e8460.
- **Item 1, placement A.**
  - `ProgressView.confirm_text/4` is now `confirm_facts/4`. It returns name, sessions left, the next step, finish (`{:moves, from, to}`, `{:stays, on}` or `:finished`), level and the raw `{from, to}` dates.
  - `session_card` takes `confirm` and renders `finish_question`: `#confirm-early`, `role="group"`, labelled by `#confirm-early-title`, in the open-row frame (`border-[1.5px] border-shell rounded-[10px] shadow-lift`), with `data-from` and `data-to` kept.
  - `session_field` takes `confirm?` and shows only its status line while the question is open.
  - `todo_skill` no longer holds the card's actions for the question. `#done-early` hides while the question is open, and Connect and Open in VS Code stay.
  - Focus goes to `#confirm-early-title` through `sb:focus`.
- **Escape deviates from the plan's markup, on purpose.** LiveView sends `phx-keydown` only from the focused element itself, and a browser run showed the frame-level binding never fired. `phx-keydown="cancel_early" phx-key="Escape"` now sits on the title, Cancel and the confirm. A new e2e case in test/e2e/keyboard_test.exs guards it.
- **Item 2.** `Diff.describe/2` fell back to the raw plan position (`|| &1.to`) for a moved step missing from the path's numbers, which happens when the step is already at target. That position is another open step's number. Such steps are now left out of the moved list. If they are the only moves, the line reads "only steps you already know moved.". The fix is at the source, so history and the Path and Progress banners all get it. lib/switchback/planning/diff.ex and test/switchback/planning/diff_test.exs were added to Files modified.
- **DESIGN.md.** The session card and Progress button lines now describe the inline question.
- **Mocks.** confirm-A.md, confirm-ABC.png and q-A.png were copied to the main tree's .impeccable/mocks/headers/, which git ignores.
- **Renders.** At :4002, through the e2e endpoint, from a throwaway test that was deleted. They are in the main tree's tmp/t137/, which git ignores: t137-open-1440.png, t137-closed-1440.png, plus 1280 and 390 (open, closed, open-full).
  - Measured: both buttons 40 px.
  - Focus is on the title when the question opens, and on done-early after Escape or Cancel.
  - The only red while it is open is `#confirm-done`.
  - The continue field reads only "Today: PostgreSQL, session 1 of 12".
  - The skill line does not move when the question opens.
- **Checks.**
  - `mix precommit`: 1139 passed, credo clean.
  - e2e files that visit Progress (layout, keyboard, title_line, open_in_vscode): 26 passed.
- **Hand base capture**, with lib checked out at 15e8460:
  - progress_live_test fails its 3 new or tightened cases (38/41).
  - diff_test fails its new case.
  - keyboard_test, `:e2e`, is 3/4: the new case fails at `assert_has("#confirm-early-title:focus")`. That file needs the one-move gate switch at IMPLEMENTED.
- **Judgment calls.** In docs/agent-decisions.md under TASK-137.
- **Retry 1, the GROUP-23 a11y fix.**
  - `#step-completed` now sits inside an always-rendered `#step-completed-status` (`role="status"`, `sr-only` while empty), so the completed line is announced.
  - A successful `complete_step` pushes `sb:focus` to `#undo-complete`, which always shows after a completion.
  - New test: "after Mark done, the completed line is announced and focus lands on its Undo". red-run is RED at 15e8460. By hand, at 957a213 (TASK-137 before the fix) it is 0/1, failing on the status region.

## Commits
8f7cad70d421056aef03ee2636c00d40ee8c2084
9e80cf12501d78803b510dfb76c85fdca77e1bac
50151b5e107783faec71da2fb2c44157e640a741
927f9eb273dd7f5bd32c52f797072046109b4aca
4d6727ecb1c7091168d467f5c2c877947ed425a5
b096c91920d5ee79a7f4b90207eee5f332b65845
3bdc7bd

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/diff_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 15e84606621eec380af6a9228e9563a408345fc5
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/diff_test.exs` in a detached worktree at `15e84606621eec380af6a9228e9563a408345fc5`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 26s
  - captured-by: scripts/red-run.sh at 2026-12-08T17:39:15Z
- red-run: test/switchback_web/live/progress_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 15e84606621eec380af6a9228e9563a408345fc5
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/progress_live_test.exs` in a detached worktree at `15e84606621eec380af6a9228e9563a408345fc5`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 63s
  - captured-by: scripts/red-run.sh at 2026-12-08T17:57:49Z
<!-- red-run.sh:end -->
