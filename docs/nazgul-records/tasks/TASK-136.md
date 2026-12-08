---
status: DONE
---
# TASK-136: Coach panel fixes the demo recording caught: refused move shown as done, literal <br>, no scroll to new content

## Metadata
- **ID**: TASK-136
- **Group**: 22
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-135
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback/coach/loop.ex", "lib/switchback/coach/*.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/coach_page.ex", "assets/js/*.js", "test/switchback/coach/*_test.exs", "test/switchback_web/live/*_test.exs", "test/switchback_web/components/*_test.exs", "test/switchback_web/components/coach_components_test.exs", "test/e2e/*_test.exs", "docs/agent-decisions.md", "lib/switchback_web/components/layouts.ex", "lib/switchback/paths/*.ex", "lib/switchback/paths.ex", "lib/switchback_web/components/path_components.ex", "test/switchback/paths/*_test.exs", "test/switchback/*_test.exs", "lib/switchback/planning/layout.ex"]
- **Wave**: 89, after TASK-135
- **Traces to**: the demo-video take on 2026-12-08 (keyed dev server). The owner saw the draft and asked for a re-record. These bugs were on screen and must not be in the new take.
- **Retry count**: 0/3
- **Created at**: 2026-12-08T17:30:00Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**: 2026-12-08 (GROUP-22 approved 7 of 7; merged 4dedc13)
- **Blocked at**:
- **Base SHA**: 31b9a2c
- **Decision**: none (no work-log change)
- **UI task**: yes (bug fixes, no new look)
- **Source**: manual (bugs caught by the demo recording)

## Description
Three bugs in the AI coach panel. Fix them with the smallest honest change, using the panel's existing patterns.

1. **A refused reorder shows as done.**
   - When `reorder` is refused by a hard prerequisite, the tool returns `{:ok, %{status: "refused", routes: ...}}`. lib/switchback/coach/loop.ex then reports the tick as `:ok`.
   - So the action list shows a check mark and "Moved a step in your path", although nothing moved.
   - Fix: a refused reorder reports a not-done tick, and the line uses the existing not-done style (`hero-minus-circle`, muted).
   - Its words must say what happened, such as "Did not move the step: it has to come later". Pick plain words that match the panel's other lines.
   - Any other tool that returns `status: "refused"` under `:ok` must be handled the same way. Grep tools.ex.
2. **A literal `<br>` shows in coach text.**
   - The model sometimes writes `<br>` or `<br/>` in its reply. The message renderer (coach_components.ex, `message/1` near line 459 and its splitter near line 482) shows it as text.
   - Fix: treat `<br>`, `<br/>` and `<br />` (any case) as a line break. Keep escaping everything else: never render model text as raw HTML.
3. **The panel does not scroll to new content.**
   - When a new turn, a tool line or reply text arrives, the coach panel's scrolling area must bring the newest content into view.
   - Use a colocated hook or the panel's existing hook, and scroll smoothly (`behavior: "smooth"`, honouring `prefers-reduced-motion`).
   - Do not yank the view while the learner has scrolled up to read. Stick to the bottom only when they were already near it, within about 80 px.
   - The `#coach-turns` stream lives in coach_live.ex, around line 426.

4. **The resume-link toast is unreadable.** Added 2026-12-08, from the video rehearsal.
   - `#toast` in layouts.ex (around line 382) has `bg-page`, but it sits inside the dark header, so it inherits white text. The computed colour is `oklch(1 0 0)` on white.
   - Fix: give the toast its own text colour (`text-ink`).
   - Test: a component or LiveView test that the toast carries its own ink colour. Keep it meaningful: it guards the inherited-white bug.
5. **The path-change banner and path history disagree on the step number.** Added 2026-12-08, from the video rehearsal.
   - On one learner the banner said "OTP moved to step 9", while history v6 said "OTP moved to step 10".
   - Find which one is wrong, for example 0- versus 1-based, or counted before versus after other moves in the same change. Fix it at the source, with a test that fails at base.
   - If the cause isn't clear within about 15 minutes, stop, report what you found, and leave it.

## Rules
- **Tests.** Write a meaningful test for each fix, and make it fail at base 31b9a2c.
  - Bug 1: a loop or LiveView test where a refused reorder gives a not-done line.
  - Bug 2: a component test where `<br>` becomes a break and `<script>` stays escaped.
  - Bug 3: an e2e test only if it's cheap. Otherwise check it by hand in a browser render on :4002 and record that.
  - Run red-run.sh for non-e2e files. Every mix run uses `env -u ANTHROPIC_API_KEY`, one `mix test` at a time.
- **Servers.** Never start or stop the :4000 dev server.
- **Comments.** One line, only where the why is not obvious.
- **UI edits.** Read /Users/user/.claude-hack/skills/impeccable/reference/craft-floor.md before any UI edit.
- **Commits.** Author email 18014670+morpheums@users.noreply.github.com, ending with "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>". Never push.
- **Budget.** About 40 minutes.

## Acceptance Criteria
- [ ] A refused reorder shows a not-done line with honest words, never a check mark with "Moved a step".
- [ ] `<br>` variants in coach text render as line breaks; all other markup stays escaped.
- [ ] New coach content scrolls into view smoothly when the learner is at the bottom, and doesn't scroll when they have scrolled up.
- [ ] `mix precommit` passes. New tests fail at the base.

## Implementation Notes

Built in .worktrees/TASK-136 on feat/FEAT-001/TASK-136 from 31b9a2c.

- **Refused move.** `Loop` now reports a tick per result: `:refused` for `status: "refused"`, `:pushback` for `status: "pushback"`, `:ok` otherwise. The tool result sent to the model is unchanged, and so are the offered routes. Only reorder returns either status (grep of tools.ex). `CoachLive.line_state/1` maps the tick to the line state. `did_list/1` mutes every line that is not done and draws `hero-minus-circle`. The words are "Did not move the step: that would break a hard prerequisite" and "Did not move the step yet: that would break the recommended order". `data-line` is `refused` or `pushback`.
- **`<br>`.** `line_breaks/1` runs on each part after the bold split. It turns `<br>`, `<br/>` and `<br />` (any case), plus one newline right after, into `"\n"`, which the message's `whitespace-pre-line` shows as a break. Everything stays escaped text, and no `<br>` element is rendered.
- **Scroll.** A colocated hook, `.CoachLog`, sits on `#coach-log`. A MutationObserver (childList, subtree, characterData) scrolls to the bottom with `behavior: "smooth"`, or `"auto"` under `prefers-reduced-motion: reduce`, while the log is pinned. A scroll that ends within 80 px of the bottom pins it. A scroll upward that ends further away unpins it. A node added straight to `#coach-turns` is a new turn, which only the learner starts, so it pins again.
- **Toast (item 4).** `#toast` in layouts.ex adds `text-ink`, so it no longer inherits the header's `text-on-shell` white on its `bg-page`.
- **Step numbers (item 5).** History was wrong, and the banner was right. History called `Diff.describe(diff, %{})`, so a moved step fell back to its raw plan position, which also counts finished steps. The path, its banner and Progress number only open steps. `Layout.numbers/1` now holds that rule: open steps sorted by position, numbered from 1. `Layout.build/3` and `Versions.history_note/2` both use it, and history numbers each version from its own snapshot. lib/switchback/planning/layout.ex was added to Files modified.
- **Base results** (hand run at 31b9a2c in the worktree, before any lib change):
  - coach_components_test.exs and coach_live_test.exs: 64/66. The `<br>` test got `"One<br>two<BR/>three<br />\nfour<br>five <script>…"`. The refused-move test found no `#coach-did li[data-line=refused]:has(.hero-minus-circle)` line.
  - test/e2e/coach_test.exs, the new scroll journey, `:e2e`, captured by hand: 0/1. After the 60-line reply, `#coach-log` was 981 px from its bottom, where < 2 was expected. The final version, whose settle step waits for 10 still frames, was captured again with the base lib checked out: 0/1, with the same 981 px gap at line 127.
  - layouts_test.exs: 12/13. `["bg-page", "text-ink"] -- classes.("#toast")` left `["text-ink"]`.
  - path_history_test.exs: 8/9. With Elixir finished, `#banner-line` said "Kafka moved to step 1", but `#version-3` said "Kafka moved to step 2, Docker moved to step 3".
- **Results on HEAD.**
  - `mix precommit` at a237882: 1136 passed (17 doctests, 20 properties, 1099 tests), 76 excluded. Credo found no issues. Compiled with `--warnings-as-errors`.
  - Whole e2e suite at 1707496: 52 passed.
  - test/e2e/coach_test.exs: 4/4 in 5 of 6 whole-file runs. The other run failed once at E5's `#coach-switch[aria-checked=true]` (line 65), which then passed 8 of 8 alone, so it is counted as a flake.
- Judgment calls are logged in docs/agent-decisions.md under "TASK-136".

## Commits
dbca7bba33a1690be955de844f8caab0f11030d2
170749671ca3a0840a4601791c2457c5efdbaa92
7f294323fa09aa7731a50da9433d5454b8039d06
a2378827e8f29251b6fa9e61b9ed581e842159f7
df347d7128575491c3a90444fed8dac2ac3c9cf0

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/coach_components_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 31b9a2c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `31b9a2c`; 2 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 45s
  - captured-by: scripts/red-run.sh at 2026-12-08T16:40:41Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 31b9a2c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `31b9a2c`; 2 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 45s
  - captured-by: scripts/red-run.sh at 2026-12-08T16:40:41Z
- red-run: test/switchback_web/components/layouts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 31b9a2c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `31b9a2c`; 2 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 14s
  - captured-by: scripts/red-run.sh at 2026-12-08T16:47:31Z
- red-run: test/switchback_web/live/path_history_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 31b9a2c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `31b9a2c`; 2 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 14s
  - captured-by: scripts/red-run.sh at 2026-12-08T16:47:31Z
<!-- red-run.sh:end -->
