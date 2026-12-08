---
status: DONE
---
# TASK-133: Page headers: one title line, four rubric tabs, a lighter Progress head, Open in VS Code with its icon

## Metadata
- **ID**: TASK-133
- **Group**: 21
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-132
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback_web/components/core_components.ex", "lib/switchback_web/components/layouts.ex", "lib/switchback_web/components/session_components.ex", "lib/switchback_web/components/profile_components.ex", "lib/switchback_web/components/goal_components.ex", "lib/switchback_web/components/gap_components.ex", "lib/switchback_web/live/*.ex", "assets/css/app.css", "priv/static/images/vscode.svg", "test/switchback_web/live/*_test.exs", "test/switchback_web/components/*_test.exs", "test/switchback_web/*_test.exs", "test/e2e/*_test.exs", "test/support/*.ex", "DESIGN.md", "README.md", "docs/video-outline.md", "docs/agent-decisions.md", ".impeccable/surfaces/lib-switchback-web.md", ".impeccable/mocks/headers/*", ".impeccable/design.json"]
- **Wave**: 86, after the GROUP-20 review
- **Traces to**:
  - the owner, 2026-12-08: "theres too many thing on the right, it is pushing the title down … those tabs in top of the goal & gap i dont like them … i dont want anything that pushes titles down, we need consistency";
  - the joint recommendation signed by impeccable and the designer, which the owner approved with "Go for it" (scratchpad headers/joint-recommendation.md, copied in by this task);
  - the owner's "Also use the VS code icon".
- **Retry count**: 0/3
- **Created at**: 2026-12-08T14:05:00Z
- **Claimed at**: 2026-12-08T14:06:56Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 2704101e215afd2619c7107e25d98939e574782b
- **Decision**: none (no work-log change)
- **UI task**: yes (owner-approved layout change)
- **Source**: manual (the owner's approval of the signed joint recommendation, 2026-12-08)

## Description
Build the owner-approved joint recommendation exactly. Its text is in /private/tmp/claude-501/s/316670520783/scratchpad/headers/joint-recommendation.md; read it first. Measured today at 1440 px, the h1 top is 80 px on Skill profile and Learning path, 122 on Goal and Gap analysis, and 167 on Progress check.

- **Title line.**
  - `#chapter` (core_components.ex, `items-end`) aligns to the top.
  - Delete `goal_gap_switch/1` (`#goal-gap-switch`, `#switch-goal`, `#switch-gap`) and its calls.
- **Tabs.**
  - Four stages: Skill profile · Gap analysis · Learning path · Progress check. Short labels below 1024 px: Profile · Gap · Path · Progress.
  - On /goal the Skill profile tab is current, and the Gap analysis tab always opens /gap.
  - The continue marker and done states follow: the goal step counts under Skill profile, the gap step under Gap analysis. Keep whatever the current marker rules already give.
  - `nav#stages` must not shrink. The running head's goal name truncates first, and the bar's "Change goal" link stays.
  - Rename the labels:
    - profile_components.ex: "Skip to Goal & gap" becomes "Skip to Goal", and "Continue to Goal & gap" becomes "Continue to Goal".
    - start_live.ex: the "Goal & gap" step becomes "Gap analysis".
    - Grep for any other "Goal & gap" or "Goal &amp; gap".
- **Progress check**, as in headers/p2r.png.
  - **The continue field** holds only "Today: <skill>, session N of M", Done for today, and the Ctrl Enter hint (`#done-hint`, `#done-key`). `#session-meta` goes.
  - **The session card head** (`#session-card`'s first row, to the right of the h2) gets "I've finished <skill>" (`#done-early`, quiet text button) and Open in VS Code (`#open-in-vscode`, default button). The card head has a 40 px minimum height.
  - **The icon.** Open in VS Code shows Microsoft's unmodified icon, copied byte for byte from /private/tmp/claude-501/s/316670520783/scratchpad/dl-vscode/x/visual-studio-code-icons/vscode.svg to priv/static/images/vscode.svg. Render it as `<img src={~p"/images/vscode.svg"} alt="" class="size-5">` at the label's left, never inlined. Drop the external-link icon. The label stays exactly "Open in VS Code".
  - **One help line** (`#vscode-help`) sits under the card head, tied to the button with `aria-describedby`. It keeps the Connect link `#vscode-connect`, which TASK-132's e2e test uses. The wording is a judgment call; log it. Something like: "Claude Code opens with today's prompt typed in; press Enter to start. Not connected yet? Connect your coding agent".
  - **When it shows.** The two actions and the help line show only while a session is still to do today, exactly as the continue-field versions do now.
- **DESIGN.md.**
  - Add the Title Line Rule, in the signed wording, under Layout.
  - Update every line the change makes untrue: the shell's four tabs; the chapter head "bottom-aligned"; the switch component entry; the Progress session-card and continue-field entry; the screens table's "Continue to Goal & gap"; and any "Goal & gap".
  - Note the VS Code icon as a brand asset: unmodified, never tinted.
- **README.md.** Next to the Simple Icons credit, add one line: "The Visual Studio Code icon is a trademark of Microsoft Corporation, used unmodified to name the editor the button opens."
- **docs/video-outline.md.** Rename any "Goal & gap" to the new tab names.
- **.impeccable.**
  - Copy headers/joint-recommendation.md, options.html and the PNGs that options.html references from /private/tmp/claude-501/s/316670520783/scratchpad/headers/ into .impeccable/mocks/headers/. Copy no .cjs files and no state-demo.json, which holds a session cookie.
  - Add one line to the surface brief (.impeccable/surfaces/lib-switchback-web.md): "Header plan approved 2026-12-08: .impeccable/mocks/headers/joint-recommendation.md (p2r.png for Progress)".

## Acceptance Criteria
- [x] **A new e2e test, test/e2e/title_line_test.exs.** At 1440×900 it reads `main h1`'s top on /profile, /goal, /gap, /path and /progress (a learner with a path and a session to do today), and asserts they are equal.
  - At 1280 it asserts `nav#stages` does not clip (scrollWidth equals clientWidth).
  - It fails at the base, captured by hand because it is `:e2e`.
- [x] **LiveView tests.** No `#goal-gap-switch` on /goal or /gap. The four tab labels are present. On /goal, `#stage-profile` is current (aria-current).
  - On /progress, `#continue-field` holds `#done-today` and not `#done-early` or `#open-in-vscode`. `#session-card` holds both, and `#open-in-vscode` holds the `vscode.svg` img with empty alt and no external-link icon.
  - Repoint or tighten the existing tests; add no padding.
- [x] **Existing e2e files.** test/e2e/open_in_vscode_test.exs and the others pass. Run the whole e2e suite once at the end.
- [x] **impeccable detect.** `/Users/user/.claude-hack/skills/impeccable/scripts/impeccable detect --json --changed` has no unexplained findings.
- [x] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious. Cut generator comment blocks in any generator file you edit.
  - Each judgment call is logged in `docs/agent-decisions.md`, with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes

Built in .worktrees/TASK-133 on feat/FEAT-001/TASK-133 from 2704101.

- **Title line.** `chapter/1` is `items-start`; `goal_gap_switch/1` and its two calls are gone.
- **Tabs.** The labels are Skill profile, Gap analysis, Learning path and Progress check, with short labels Profile, Gap, Path and Progress. `stage_path/1` always sends Gap analysis to /gap. Goal passes `active={:profile}`. `nav#stages` is `shrink-0`. `Stages.marks/2` is unchanged, so the marker rules are as before. The labels are renamed in profile_components.ex (Skip to Goal, Continue to Goal), start_live.ex (Gap analysis) and .impeccable/design.json, which was added to Files modified and logged.
- **Progress.**
  - `#session-meta` is gone. `session_field/1` drops `minutes` and `early?`, and holds the title, Done for today, `#done-hint` and `#done-key`. On a day off its "Up next" text becomes the field's meta.
  - `session_card/1` takes `todo` (the skill name or nil). Its head holds `#done-early` and `#open-in-vscode` in a `min-h-10` wrapper, and `#vscode-help` sits under the head with `#vscode-connect`.
  - `todo_skill/4` in progress_live.ex gives the field's old rule: a session not yet logged, not a day off, not the "need more" prompt, no early-finish question, no save error.
  - The icon is priv/static/images/vscode.svg, byte for byte, shown as `<img src={~p"/images/vscode.svg"} alt="" class="size-5">`. There is no external-link icon.
- **Docs.** DESIGN.md has the Title Line Rule under Layout, the four tabs and short labels, the top-aligned chapter head, Progress's field and card head, and the VS Code icon as a brand asset. The switch's token, shape and component entries are gone, and the screens table is updated. README credits Microsoft's mark. docs/video-outline.md had no "Goal & gap", so it is unchanged. The surface brief points at the plan.
- **Mocks.** joint-recommendation.md, options.html and the 14 PNGs it references are copied to .impeccable/mocks/headers/ in the main tree. That folder is gitignored like every mock. No .cjs file and no state-demo.json were copied.
- **Base results** (lib/ and assets/ checked out at 2704101 in the worktree, run, then restored):
  - layouts_test.exs, 2 failures. Tab text `"Goal & gapGoal & gap, done"` did not match `"Gap analysis"`. `#stage-gap` href with no goal was `["/goal"]`, not `["/gap"]`.
  - start_live_test.exs, 2 failures: `has_element?(view, "#stages", name)` and `#flow li:nth-child(n) h3` for "Gap analysis".
  - goal_live_test.exs, 1 failure: `#stage-profile[aria-current=page]` is absent.
  - gap_live_test.exs, 1 failure: `#stage-gap[aria-current=page]` with "Gap analysis" is absent.
  - progress_live_test.exs, 2 failures. The new icon test fails on `#open-in-vscode img[src="/images/vscode.svg"][alt=""]`. The field/card test fails on `refute has_element?(view, "#continue-field #done-early")`.
  - Those six files together gave 188/196.
  - profile_live_test.exs, 37/39 (after commit bff1ed1). `#to-goal` did not match `~r/^\s*Continue to Goal\s*$/` or `~r/^\s*Skip to Goal\s*$/`.
  - test/e2e/title_line_test.exs, `:e2e`, captured by hand: 0/2. At 1440 the h1 tops were `[{"/profile", 80}, {"/goal", 122}, {"/gap", 122}, {"/path", 80}, {"/progress", 166.65625}]`. At 1280 the mailbox value was `{:clipped, 62}`, where 0 was expected.
  - test/support/e2e_case.ex: support only (optional goal title), no test of its own.
- **Results on HEAD.**
  - `mix precommit`: 1129 passed (17 doctests, 20 properties, 1092 tests), 74 excluded; credo found no issues.
  - Whole e2e suite: 50 passed, including title_line_test 2/2 and open_in_vscode_test.
- **Detector.**
  - `impeccable detect --json --changed` gives `[]`, but it scans only uncommitted files, and all work was committed.
  - Run on the 10 UI files changed since 2704101, it gives one advisory: layouts.ex:88 `text-[18px]` on the wordmark. That class was there at the base (line 89) and this task did not touch it.
- **Rendered check.**
  - Screenshots at 1440, 1280 and 390 were taken through the e2e endpoint on :4002.
  - At 1440, Progress matches p2r.png: "Today: SQL, session 1 of 9", Done for today and Ctrl Enter on the right. "I've finished SQL" and the VS Code button are in Today's session's head, with the help line under them, right-aligned.
  - At 1280 on Goal, the tabs show whole and the goal name truncates.
  - At 390, the tabs read Profile, Gap, Path and Progress. The card's actions wrap under "Today's session", and the help line runs to three right-aligned lines.
- **Commit note.** 81a42be's message has no blank line after its subject, so git shows the whole paragraph as the subject. It was not amended, under the no-amend rule.
- Judgment calls are logged in docs/agent-decisions.md under "TASK-133".

## Commits
b46ff29744e76404f4ed2a80b8ea6cdf9e5cb891
bff1ed1ce58c2f84ced326aabd17ac18c9279044
81a42be558079ac6531866ea42c6e00543e2fbd7

Coordinator notes:
- **Base SHA.** At claim, set this to the feature branch's HEAD the worktree was created from.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable or .env.
- **Test runs.** Only one `mix test` runs at a time in a tree. The owner's dev server runs on :4000 from the main tree; do not stop or start it. e2e uses :4002.
- **Before any UI edit,** read /Users/user/.claude-hack/skills/impeccable/reference/craft-floor.md.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. For the `:e2e` files, capture it by hand: check lib/ and assets/ out at the base in the worktree, run the file, quote the failure, then restore.
- **Budget.** About an hour; the owner said "We cant spend 2-3 hours on this!". Build only the signed plan. The "later, if time" items stay out.

Coordinator merge and evidence (2026-12-08):
- **Verified against the signed plan,** from the implementer's 1440, 1280 and 390 screenshots.
  - The h1 sits at the same top on Goal, Gap and Progress, with nothing above it.
  - There are four rubric tabs, and Skill profile is current on /goal.
  - Progress matches p2r.png: Open in VS Code shows Microsoft's icon in the card head, with one help line.
  - At 1280 the bar shows "Progress check" and its Today tag whole, and the goal name truncates.
  - priv/static/images/vscode.svg is byte-identical to Microsoft's pack (`cmp`).
- **Red run.** red-run.sh confirmed RED at 2704101 for the six changed LiveView and component files: layouts, start, goal, gap, progress and profile.
  - test/e2e/title_line_test.exs is new and tagged `:e2e`. Its base run was captured by hand: 0/2, h1 tops 80, 122, 122, 80 and 166.66, and the bar clipped by 62 px at 1280.
  - test/support/e2e_case.ex only gains an optional goal title.
  - The hand-captured e2e evidence needs the one-move gate switch, which is logged.
- **Merge.** cb5631d. The suite passes 1129 on the merged branch. title_line_test and open_in_vscode_test pass (3 of 3), and the implementer's whole e2e run passed 50.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/layouts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2704101e215afd2619c7107e25d98939e574782b
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `2704101e215afd2619c7107e25d98939e574782b`; 6 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 34s
  - captured-by: scripts/red-run.sh at 2026-12-08T14:21:04Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2704101e215afd2619c7107e25d98939e574782b
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `2704101e215afd2619c7107e25d98939e574782b`; 6 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 34s
  - captured-by: scripts/red-run.sh at 2026-12-08T14:21:04Z
- red-run: test/switchback_web/live/goal_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2704101e215afd2619c7107e25d98939e574782b
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `2704101e215afd2619c7107e25d98939e574782b`; 6 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 34s
  - captured-by: scripts/red-run.sh at 2026-12-08T14:21:04Z
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2704101e215afd2619c7107e25d98939e574782b
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `2704101e215afd2619c7107e25d98939e574782b`; 6 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 34s
  - captured-by: scripts/red-run.sh at 2026-12-08T14:21:04Z
- red-run: test/switchback_web/live/progress_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2704101e215afd2619c7107e25d98939e574782b
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `2704101e215afd2619c7107e25d98939e574782b`; 6 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 34s
  - captured-by: scripts/red-run.sh at 2026-12-08T14:21:04Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2704101e215afd2619c7107e25d98939e574782b
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `2704101e215afd2619c7107e25d98939e574782b`; 6 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 34s
  - captured-by: scripts/red-run.sh at 2026-12-08T14:21:04Z
<!-- red-run.sh:end -->
