---
status: DONE
---
# TASK-126: Owner's look picks (2026-12-08): Today's session ends its line at the next stop; the distance badge takes traffic-light colours

## Metadata
- **ID**: TASK-126
- **Group**: 19
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: none
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback_web/components/session_components.ex", "lib/switchback_web/components/level_line.ex", "lib/switchback_web/progress_view.ex", "lib/switchback_web/components/distance_badge.ex", "assets/css/app.css", "DESIGN.md", "test/switchback_web/progress_view_test.exs", "test/switchback_web/live/progress_live_test.exs", "test/switchback_web/components/distance_badge_test.exs", "test/switchback_web/design_system_test.exs", "docs/agent-decisions.md", "lib/switchback_web/live/progress_live.ex", ".impeccable/design.json", "docs/owner-todo.md"]
- **Wave**: 79, after TASK-124; high priority, so it runs before TASK-125
- **Traces to**: the owner's look picks, 2026-12-08; `DESIGN.md` "Distance badge" and "Progress: week strip, session card, done against planned"
- **Retry count**: 0/3
- **Created at**: 2026-12-08T03:30:25Z
- **Claimed at**: 2026-12-08T03:40:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 3a4633a3baf39d2c9bd34e3fe0a607438b0595e9
- **Decision**: none (no work-log change)
- **UI task**: yes
- **Source**: manual (via /nazgul:task add; the owner's look picks, 2026-12-08)

## Description
The owner picked two look changes on 2026-12-08.

1. **Today's session ends its line at the next stop.**
   - Today, on Progress, the session card's family-colour line runs from today's station to the card's bottom edge and stops in mid-air (`session_components.ex` `session_card/1`, the `top-8 bottom-0` span).
   - End it at a stop instead: the station of the next step on the route, with that step's name, drawn as on Path's route line (`LevelLine.station/1`).
   - When today's step is the last, the line ends at the terminus bar, as on Path.
2. **The distance badge takes traffic-light colours.**
   - Today the pill is ink on page (white on the shell), and only the word and the lit bars differ.
   - Make Close green, Medium amber and Far red, in all three variants: light, dark (the shell's running head) and tile (the goal chooser).
   - Add three tokens (`distance-close`, `distance-medium`, `distance-far`, plus shell versions if the dark variant needs them). Do not borrow `partial` (part-way), `danger` (errors) or a family colour, so each colour keeps one meaning.
   - Far's red is not `signal`. `design_system_test.exs` keeps signal red for the primary button, the current tab and the you-are-here marks.
   - Colour is never the only signal: the word and the bars stay (WCAG 1.4.1).

## Acceptance Criteria
- [ ] On Progress, the line under today's station ends at the next step's station, which shows that step's name. When today's step is the last, it ends at the terminus. It never runs off the card's edge.
- [ ] The distance badge is green for Close, amber for Medium and red for Far in the light, dark and tile variants, and the word and the bars still carry the distance.
- [ ] Contrast is measured on page and on the shell: the word meets 4.5:1, and the edge and the lit bars meet 3:1. Signal red keeps its three homes.
- [ ] DESIGN.md's session card and Distance badge entries describe both changes, with the new tokens and their measured contrast.
- [ ] Progress (a middle step and the last step) and Goal (each distance) are captured at 1440 and 390 and checked against the picks. Anything that needs the owner's eye goes into `docs/owner-todo.md`.
- [ ] **Tests (rule 13).** Which step is the next stop is a rule the card depends on, so one test for "the next step, or the terminus on the last step" is in bounds. The badge's colour is CSS, so it gets no colour test.
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
- **Next stop.** `ProgressView.next_line/3` is now public: it returns `{:stop, next}` (number, name, skill, family, "from <date> · N sessions"), `{:finish, "finish <date>" | nil}` on the last step, or nil when no step is left. `session_card/1` takes it as `next`. The line in today's family colour runs to a small plain station of the next step, and past a `line` hairline one row `#next-step` holds "Next stop", the icon and name, the family word and meta, and `#see-path`. On the last step the line ends at Path's terminus bar, and `#session-finish` reads "Then you're done: finish <date>", with `#see-path` too. Without `next`, no line is drawn. The old `<p id="next-step">` below the chart is gone from progress_live.ex.
- **Distance badge.** Six tokens are in `@theme`: `distance-{close,medium,far}` on white (5.67, 5.45, 6.04:1) and `-on-dark` on the shell (9.36, 10.36, 6.46:1). The edge, the word and the lit bars take them. Backgrounds and unlit bars are unchanged, and the word, the bars and the sr-only hours stay.
- **Docs.** DESIGN.md has the frontmatter tokens, a tertiary "Distance" role, six contrast rows, and updated Distance badge, session card and Screens entries. design.json colorMeta has six entries. agent-decisions.md has a TASK-126 section, and owner-todo.md has a screen-check note under Decisions for you, which points at the open TASK-059 numbering question.
- **Tests.**
  - (a) New, failing at 3a4633a: progress_view_test "the session card's line ends at the next step, or at the finish on the last step" (UndefinedFunctionError), and design_system_test "each distance colour carries the badge's word at 4.5:1..." (no token in app.css).
  - (b) Repointed: progress_live_test "names the next step after the current one" becomes "today's line ends at the next stop, and at the finish once the last step is today's". It now looks inside `#session-card` and adds the last-step case. It fails at the base, because `#next-step` sat outside the card.
  - (c) Removed: none. distance_badge_test is unchanged (rule 13: no colour test).
- **Screens.** A throwaway e2e file in the session scratchpad (not committed) captured Progress (a middle step and the last step) and Goal (Close, Medium, Far, and the chooser tiles) at 1440 and 390. All match the picks.
- **Precommit.** `mix precommit` exits 0: 1116 passed (17 doctests, 20 properties, 1079 tests), 66 excluded.
- **Commit style.** The three commit messages lack the blank line between subject and body, so `git log --oneline` shows the body in the subject. No amend is allowed, so they stay as they are.

## Commits
42fdef070ccf1c4852171db0bf607852f99113ba
4a16f7a919337837e3fecc0854dbfdcfd1feffaa
79f1a012a6660315bd11de6a32e15a71d00ef8e0

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. A file that only tightens existing checks uses the full base pass as its evidence, with the one-move gate switch, logged. Never pad a test to satisfy the check.
- **Scope.** Only the two picks. No other restyle.

Coordinator merge and evidence (2026-12-08):
- **Verified.** I looked at the screenshots myself (middle step and last step at 1440, the goal tiles at 1440): the line ends at the next stop or at the terminus with the finish date, the tiles show green, amber and red, and the shell's FAR is red.
- **Red run.** red-run.sh confirmed all three changed test files RED at 3a4633a.
- **Merge.** bfb7192. The suite passes 1116 on the merged branch.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/design_system_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 3a4633a3baf39d2c9bd34e3fe0a607438b0595e9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `3a4633a3baf39d2c9bd34e3fe0a607438b0595e9`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 40s
  - captured-by: scripts/red-run.sh at 2026-12-08T03:56:44Z
- red-run: test/switchback_web/live/progress_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 3a4633a3baf39d2c9bd34e3fe0a607438b0595e9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `3a4633a3baf39d2c9bd34e3fe0a607438b0595e9`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 40s
  - captured-by: scripts/red-run.sh at 2026-12-08T03:56:44Z
- red-run: test/switchback_web/progress_view_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 3a4633a3baf39d2c9bd34e3fe0a607438b0595e9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `3a4633a3baf39d2c9bd34e3fe0a607438b0595e9`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 40s
  - captured-by: scripts/red-run.sh at 2026-12-08T03:56:44Z
<!-- red-run.sh:end -->
