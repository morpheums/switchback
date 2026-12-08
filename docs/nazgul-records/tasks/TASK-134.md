---
status: DONE
---
# TASK-134: Start's busy state, and buttons that stand out: the control fill, and every action a button

## Metadata
- **ID**: TASK-134
- **Group**: 21
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-133
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback_web/live/start_live.ex", "lib/switchback_web/live/progress_live.ex", "lib/switchback_web/components/core_components.ex", "lib/switchback_web/components/session_components.ex", "lib/switchback_web/components/route_rows.ex", "lib/switchback_web/components/goal_chooser.ex", "lib/switchback_web/components/skill_editor.ex", "lib/switchback_web/components/agent_connect.ex", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/coach_page.ex", "assets/css/app.css", "test/switchback_web/live/start_live_test.exs", "test/switchback_web/live/*_test.exs", "test/switchback_web/components/*_test.exs", "test/switchback_web/*_test.exs", "test/e2e/*_test.exs", "DESIGN.md", "docs/agent-decisions.md", ".impeccable/mocks/headers/*"]
- **Wave**: 87, after TASK-133
- **Traces to**:
  - The owner, 2026-12-08, on Start during a CV read: "I dont like the reading button color when processing, it goes gray, it should go disabled but another color, also other buttons should also go disabled (gray), but also for some reason the pdf button is not vertically aligned with the other 2 … also why 2 spinners?"
  - The joint recommendation signed by impeccable and the designer, which the owner approved ("Yes"). It is in scratchpad headers/start-busy-recommendation.md, and this task copies it in.
- **Retry count**: 0/3
- **Created at**: 2026-12-08T14:20:00Z
- **Claimed at**: 2026-12-08T14:31:04Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 813b7d9eb5443abc5fa87c92621af5a5ea40778c
- **Decision**: none (no work-log change)
- **UI task**: yes (owner-approved state change)
- **Source**: manual (the owner's approval of the signed joint recommendation, 2026-12-08)

## Description
**Folded in (owner, 2026-12-08: "yes 1, fold it in"): the signed button plan.** Build it in the same run, before or after the busy state. The text is in /private/tmp/claude-501/s/316670520783/scratchpad/headers/button-recommendation.md; read it first. Its renders sit next to it: btn-A-zoom.png, c-head.png, c-confirm.png, c-dialog.png and btn-profile-A.png.
- **The default and small buttons** use the new `control` fill and the `control-hover` hover, with a `line-control` edge at 3:1 or better everywhere.
- **Underlined text only navigates. Every action is a button.**
  - `button_class("quiet")` returns small.
  - `link_button/1` renders `<.button>`, small by default.
  - The hand-rolled underlined buttons become `<.button variant="small">`: `toggle-unused` in route_rows.ex, and `more-templates-toggle` and `change-stack` in goal_chooser.ex.
  - The skill editor's hand-rolled Cancel takes the control fill and edge.
  - `done-early` and `need-more` take the default size.
  - The agent_connect.ex footer gets `items-center`.
- **Links stay links:** See the whole path, Change goal, Gap's confirm-estimates link, the .ics export and the error-summary anchors.
- **The coach's starter-question buttons** get the same 3:1 `line-control` edge. The owner said to include them; today their edge is about 1.2:1. Find them in coach_components.ex, coach_live.ex or coach_page.ex.
- **One test:** the default class draws `border-line-control`, and nothing in `button_class` and no `<button` in lib carries `underline`. It must fail at the base.
- **DESIGN.md:** add the Action Rule line, the two tokens, `button-default` and `button-small` on `control`, quiet documented as the same as small, the Buttons section, and the edge row in the Contrast table.
- **Copies:** put button-recommendation.md and the five renders into .impeccable/mocks/headers/.
- **Budget:** about 1 hour for both parts together.

**Start's busy state.** Build the signed recommendation exactly. It is in /private/tmp/claude-501/s/316670520783/scratchpad/headers/start-busy-recommendation.md; read it first. The impeccable side's measuring script and screenshot are busy-align.cjs and busy-before.png in the same folder.

- **(a) The busy button.**
  - Add `.btn-go--solid[aria-busy="true"]` after the disabled rule: fill `ink-2`, white label and spinner, no shadow, no lift, `cursor: progress`.
  - The busy button takes `aria-disabled="true"`, never native `disabled`. `#start-cv-read` drops `disabled={@reading?}`.
  - Copy command's busy state follows the same rule. Check that it still reads well in the account dialog.
- **(b) The other cards while one is busy.** Use one flag: `@github_run != nil or @reading?`.
  - The other cards' buttons take native `disabled`, in the existing grey.
  - "Choose skills" renders as a disabled `<button>` with no href while busy.
  - During a GitHub read the CV drop zone is off (no `phx-drop-target`, `aria-disabled`), and the hidden file input is `disabled`.
  - Server guards: ignore `github_submit` during a CV read, and `cv_read` during a GitHub run.
- **(c) One spinner: the button's.**
  - The progress lines are static: a check when done, `hero-ellipsis-horizontal-micro` in `muted` while in progress, and a still `hero-arrow-path-micro` on retry.
  - The pending CV line reads "Reading <file>…".
- **(d) Alignment.** Add `.way__act { align-content: flex-start; }`. The three button tops must be equal both idle and busy.
- **DESIGN.md.** Update the button busy-state entry and Start's card entry to match.
- **.impeccable.** Copy start-busy-recommendation.md and busy-before.png into .impeccable/mocks/headers/.

## Acceptance Criteria
- [ ] **LiveView tests** (start_live_test.exs). Each fails at the base.
  - During a CV read, `#start-cv-read` has aria-busy and aria-disabled and no `disabled`, while `#start-github-submit` and the manual button are disabled.
  - During a GitHub read, the CV controls and the manual button are disabled.
  - The guards ignore a second read.
  - No progress line carries a spinning icon (`animate-spin`).
- [ ] **The alignment.** An e2e test, or an existing one tightened, puts the three button tops equal at 1440 while a progress line shows. Use the impeccable side's injection method if a real read is impractical. If it is `:e2e`, capture its base failure by hand.
- [ ] **Checks.**
  - `mix precommit` passes.
  - The touched e2e files pass.
  - `impeccable detect --json --changed` is clean or explained.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged with how to reverse it.
  - Commits follow the repo's style. No pushes.

## Implementation Notes
- **Central button change.** `button_class/1`: the default (and so small and danger) draws `border-line-control bg-control`, with hover `bg-control-hover border-muted`, expanded `bg-control-hover border-ink-2`, and disabled `bg-sunken border-line-strong text-muted` with no shadow. `quiet` returns `small`. `link_button/1` renders `<.button>` (small by default, takes `variant`). The new `control` and `control-hover` tokens are in app.css.
- **Call sites named by the plan:** `toggle-unused` (route_rows.ex), `more-templates-toggle` and `change-stack` (goal_chooser.ex) become `<.button variant="small">`. The skill editor's Cancel takes the control fill and edge. `done-early` and `need-more` take `variant="default"`. The agent_connect footer gets `items-center`. `reply_button/1` (the coach's starters and replies) takes `border-line-control`.
- **Start busy.** The busy solid button is `ink-2` with white text, no shadow and no lift, with `aria-disabled` and never native `disabled`. The other cards' buttons take native `disabled` while `@busy?` (`github_run != nil or read != nil`). Choose skills becomes a disabled `<button>` with no href. During a GitHub read the CV zone has no drop target, `aria-disabled` and `drop--off`, and the file input is disabled. Guards: `github_submit` is ignored during a CV read, and `cv_read` during a GitHub run. The progress lines are static icons, and the pending line reads "Reading <file>…". `.way__act` gets `align-content: flex-start`.
- **Scope addition:** lib/switchback_web/live/progress_live.ex, for need-more. Logged in docs/agent-decisions.md.
- **Base results at 813b7d9 (lib/ and assets/ checked out in the worktree):**
  - core_components_test, "the default draws the 3:1 control edge…": fails, because the default class has `border-line-strong bg-page`.
  - start_live_test, "while the read runs its button stays busy…": fails on `#start-cv-read[aria-busy=true][aria-disabled=true]:not([disabled])`.
  - start_live_test, the retry test: fails on `refute #start-cv-progress [class*=animate-spin]`.
  - start_live_test, "while it reads, the CV controls and Choose skills are off…": fails on `#start-github-submit[aria-busy=true][aria-disabled=true]:not([disabled])`.
  - start_live_test, "a CV chosen before a GitHub read cannot be read while it runs": fails on `#start-cv-read[disabled]`.
  - The summary was 28/33. red-run.sh confirmed RED for both files (below). It ran with MIX_DEPS_PATH pointing at the main tree's deps, because the detached tree has none.
  - test/e2e/layout_test.exs, "at 1440 Start's three buttons share one top…" (`:e2e`, run by hand): fails with `busy == [418, 432, 432]`, where `[418, 418, 418]` was expected. This file needs the one-move gate switch for hand-captured e2e evidence.
- **Checks.**
  - `mix precommit` passes: 1132 tests, credo clean, format clean.
  - The whole e2e suite passes: 51.
  - The impeccable detector reports three `design-system-radius` findings in app.css (`.flow` line, `.level-track`, `.level-pill`). All three are at base too, at lines 353, 376 and 388, so none is new. The .ex files have none.
  - Comments: three one-line why-comments.
- **Rendered check.** 1440 and 390 via the test endpoint, saved under the scratchpad's t134/png folder. Tops at 1440: idle, GitHub busy and CV busy all read 418, 418, 418.

## Commits
cd7ff3e356356a09ec7eb689796365cf8f176b79

Coordinator notes:
- **Base SHA.** At claim, set it to the feature branch's HEAD after TASK-133's merge.
- **mix.** Every run uses `env -u ANTHROPIC_API_KEY`, and only one `mix test` runs at a time.
- **Servers.** Never stop or start the :4000 dev server.
- **Before any UI edit,** read /Users/user/.claude-hack/skills/impeccable/reference/craft-floor.md.
- **Budget.** About 30 minutes. Build only the signed plan.

Coordinator merge and evidence (2026-12-08):
- **Verified.**
  - Start's busy state matches start-busy-recommendation.md:
    - the busy solid button is `ink-2` with `aria-disabled`;
    - the sibling cards are disabled under one flag;
    - the server guards work;
    - the progress lines are static;
    - `.way__act` has `align-content: flex-start`.
  - The button plan is central: `button_class/1`, `quiet`→small, and `link_button/1` renders `<.button>`. Only the named call sites changed.
- **Red run.** red-run.sh confirmed RED at 813b7d9 for core_components_test and start_live_test.
  - test/e2e/layout_test.exs is `:e2e`, so its base run was captured by hand. Busy button tops were [418, 432, 432]. It uses the one-move gate switch, logged.
- **Merge.** dc82e44. The suite passes 1132, and layout_test plus title_line_test pass (21) on the merged branch.
- **The owner rejected the button look the moment they saw it live:** "This is awful". It showed the pale `control` fill, and "Connect your coding agent" as a small button inside the help sentence.
  - The look is being redone through the same direct debate, with rendered variants, as a follow-up task.
  - The Start busy-state part stands.
  - The test for `border-line-control` will move with whatever the owner picks.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/core_components_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 813b7d9eb5443abc5fa87c92621af5a5ea40778c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `813b7d9eb5443abc5fa87c92621af5a5ea40778c`; 2 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 80s
  - captured-by: scripts/red-run.sh at 2026-12-08T14:45:37Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 813b7d9eb5443abc5fa87c92621af5a5ea40778c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web` in a detached worktree at `813b7d9eb5443abc5fa87c92621af5a5ea40778c`; 2 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 80s
  - captured-by: scripts/red-run.sh at 2026-12-08T14:45:37Z
<!-- red-run.sh:end -->
