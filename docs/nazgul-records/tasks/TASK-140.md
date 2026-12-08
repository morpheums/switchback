---
status: IN_PROGRESS
---
# TASK-140: Parity build: bare page heads, no text links, Goal as its own tab, small card-head buttons that keep their colours

## Metadata
- **ID**: TASK-140
- **Group**: 24
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-139
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback_web/components/core_components.ex", "lib/switchback_web/components/layouts.ex", "lib/switchback_web/components/session_components.ex", "lib/switchback_web/components/profile_components.ex", "lib/switchback_web/components/path_components.ex", "lib/switchback_web/components/gap_components.ex", "lib/switchback_web/components/goal_components.ex", "lib/switchback_web/components/goal_chooser.ex", "lib/switchback_web/components/agent_connect.ex", "lib/switchback_web/components/route_rows.ex", "lib/switchback_web/components/schedule_chart.ex", "lib/switchback_web/live/progress_live.ex", "lib/switchback_web/live/gap_live.ex", "lib/switchback_web/live/goal_live.ex", "lib/switchback_web/live/path_live.ex", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/live/start_live.ex", "lib/switchback_web/stages.ex", "lib/switchback_web/page_context.ex", "lib/switchback_web/progress_view.ex", "assets/css/app.css", "DESIGN.md", "docs/agent-decisions.md", "test/switchback_web/live/*_test.exs", "test/switchback_web/*_test.exs", "test/switchback_web/components/*_test.exs", "test/e2e/*_test.exs", "tmp/parity/render_test.exs", "tmp/parity/patch/common.js", "README.md", "tmp/docs/shots_test.exs", "test/switchback/live_harness_test.exs", "tmp/icon/a.svg", "tmp/icon/b.svg", "tmp/icon/c.svg", "tmp/icon/render.cjs", "priv/static/images/favicon.svg", "priv/static/favicon.ico", "tmp/icon/ico.cjs", "lib/switchback_web/components/layouts/root.html.heex", "lib/switchback_web/controllers/error_html.ex", "LICENSE", "lib/switchback/coach/session_brief.ex", "lib/switchback/coach/prompt.ex", "lib/switchback/coach/tool_specs.ex", "lib/switchback/coach/tools.ex", "lib/switchback/paths.ex", "lib/switchback/paths/sessions.ex", "test/switchback/coach/tools_test.exs", "test/switchback/coach/session_brief_test.exs", "test/switchback/coach/prompt_test.exs", "test/switchback_web/controllers/mcp_controller_test.exs", "test/live/coach_test.exs", ".worklog/README.md", "docs/superpowers/specs/2026-12-05-switchback-design.md", "tmp/submission/form.md", "tmp/video/narration.json", "tmp/video/vo.cjs", "tmp/video/mix.py", "docs/how-it-works.md", "lib/switchback/tiers.ex", "lib/switchback/intake/evidence.ex", "lib/switchback/learners.ex", "lib/switchback/learners/home_stack.ex", "test/switchback/learners/home_stack_test.exs", "test/switchback/learners_test.exs", "test/switchback/paths_test.exs", "tmp/video/explore.cjs", "tmp/video/record.cjs", "tmp/video/drive3.js", "tmp/video/jobad.txt", "tmp/video/build3.py", "tmp/video/mkedl3.py", "tmp/video/render3.cjs", "tmp/video/captions3.json", "tmp/video/edl3.json", "tmp/video/peek/sheet.py", "tmp/video/cmd/01.txt", "tmp/video/cmd/02.txt", "tmp/video/cmd/03.txt", "tmp/video/cmd/04.txt", "tmp/video/cmd/05.txt", "tmp/video/cmd/06.txt", "tmp/video/cmd/07.txt", "tmp/video/cmd/08.txt", "tmp/video/cmd/09.txt", "tmp/video/cmd/10.txt", "tmp/video/cmd/11.txt", "tmp/video/cmd/12.txt", "tmp/video/cmd/13.txt", "tmp/video/cmd/14.txt", "tmp/video/cmd/15.txt", "tmp/video/cmd/16.txt", "tmp/video/cmd/17.txt", "tmp/video/cmd/18.txt", "tmp/video/cmd/19.txt", "tmp/video/cmd/20.txt", "tmp/video/cmd/21.txt", "tmp/video/cmd/22.txt", "tmp/video/cmd/23.txt", "tmp/video/cmd/24.txt", "tmp/video/cmd/25.txt", "tmp/video/cmd/26.txt", "tmp/video/cmd/27.txt", "tmp/video/cmd/28.txt", "tmp/video/cmd/29.txt", "tmp/video/cmd/30.txt", "tmp/video/cmd/31.txt", "tmp/video/cmd/32.txt", "tmp/video/cmd/33.txt", "tmp/video/cmd/34.txt", "tmp/video/cmd/35.txt", "tmp/video/cmd/36.txt", "tmp/video/cmd/37.txt", "tmp/video/cmd/38.txt", "tmp/video/cmd/39.txt", "tmp/video/cmd/40.txt", "tmp/video/cmd/41.txt", "tmp/video/cmd/42.txt", "tmp/video/cmd/43.txt", "tmp/video/cmd/44.txt", "tmp/video/cmd/45.txt", "tmp/video/cmd/46.txt", "tmp/video/cmd/47.txt", "tmp/video/cmd/48.txt", "tmp/video/cmd/49.txt", "tmp/video/cmd/50.txt", "tmp/video/cmd/51.txt", "tmp/video/cmd/52.txt", "tmp/video/cmd/53.txt", "tmp/video/cmd/54.txt", "tmp/video/cmd/55.txt", "tmp/video/cmd/56.txt", "tmp/video/cmd/57.txt", "tmp/video/cmd/58.txt", "tmp/video/cmd/59.txt", "tmp/video/cmd/60.txt", "scripts/scrub_session_logs.exs", "docs/owner-todo.md", ".session-logs/scrub-terms.txt", "docs/nazgul/*.md", "docs/nazgul/**/*.md", "docs/nazgul-records/*.md", "docs/nazgul-records/**/*.md"]
- **Wave**: 93, after TASK-139
- **Traces to**:
  - The owner on 2026-12-08: "i want full parity!, dont fix it only in one place and leave the other suntoched!"
  - "how do i see back the goal?"
  - "Lets make top 2 buttons smaller/thinner".
  - The signed plan, .impeccable/mocks/headers/parity-plan.md (pick P).
  - The owner's go, with two changes: "Yes, shrink them AND KEEP THE COLORS, also i still dont see on the deisgn how to change from the gap analisys to the goal". Goal therefore becomes its own tab, which is the owner's first ask from earlier that day: Goal and Gap analysis as two separate stages in the top nav.
- **Retry count**: 0/3
- **Created at**: 2026-12-08T19:00:00Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: bf30916
- **Decision**: none (no work-log change)
- **UI task**: yes (signed plan plus the owner's two changes)
- **Source**: manual

## Description
Build the signed plan P (.impeccable/mocks/headers/parity-plan.md, sections 1 to 4), with the owner's two changes below. Where they disagree, the changes win.

**Owner change 1: shrinking never changes a colour.** Every button keeps its current fill when it gets smaller.
- Add a small filled (anthracite) variant beside the small outline one. It is a variant, not a new size: the sizes stay 40 / 26 / 44.
- Session card head: Connect your coding agent stays outline, and Open in VS Code stays anthracite. Both become small.
- Skill profile's "Your skills" head: Add a skill, Read GitHub and Confirm all N estimates all stay anthracite, and all become small. Do NOT apply the plan's section 2 rows 8 and 9 (filled to outline).
- Path's Schedule head: the budget toggle and History keep their current fills, and become small.
- Every other card-head tool keeps its fill and becomes small.

**Owner change 2: Goal is its own tab.**
- The stage tabs become Skill profile · Goal · Gap analysis · Learning path · Progress check, numbered 1 to 5.
- On /goal the Goal tab is current, with the normal red current line, and no other tab is.
- The plan's goal chip in the bar is still built: it shows the goal name and opens /goal. On /goal it is NOT the current marker; drop the plan's chip-as-current styling.
- Stages: Goal is done (ticked) once a goal is set. Before a path exists, the ribbon goes on the next stage to open:
  - Goal when there is no goal;
  - else Gap analysis, or Learning path when on Gap.
  - Once a path exists it stays on Progress check.
- Check the bar at 1280 and at 390: the goal chip truncates first, and nothing clips the fifth tab.
- Update the labels that said four tabs or "Goal & gap": profile_components.ex's "Skip to Goal" and "Continue to Goal", and start_live.ex. grep for them.

Everything else is as the plan says:
- **Bare heads on all five stage pages.** The h1 plus the continue field. No lede, no meta line, no Ctrl Enter hint. Keep `aria-keyshortcuts`.
- **Moved facts:**
  - the home stack goes to the "Your skills" head;
  - the finish line goes to the "Your route" head;
  - Gap's estimates note becomes the hero's last row, with a small "Confirm on Skill profile";
  - Progress gets its own "This week" card below Today's session.
- **The ids that move with their facts:** `#path-lede`, `#finish-date`, `#gap-estimates-note`, `#goal-title`, `#week-strip`, `#milestone`, `#change-goal`, `#set-goal`, `#see-path` and `#calendar-export`.
- **Start** keeps its one sentence (owner: yes).
- **No underlined text links.** Section 2 rows 3 to 7 become buttons. Only the skip links and the error-summary anchors stay links.
- **Card heads:** one line each, with small tools. Help lines under them become `sr-only` and stay as `aria-describedby`.
- **DESIGN.md:**
  - add the Bare Head Rule;
  - revise the Action Rule;
  - add the Card-Head Rule, adding "shrinking never changes a colour";
  - set the tab list to five;
  - update the bar and session card entries.

## Acceptance Criteria
- [ ] No stage page has anything under its h1. Each continue field has one status line and one row of buttons.
- [ ] No underlined text link remains in lib/switchback_web, except the skip links and the error-summary anchors.
- [ ] Goal is a tab between Skill profile and Gap analysis, and is current on /goal. The bar's goal chip opens /goal from every page.
- [ ] Card-head buttons are 26 px on all cards and keep their previous fill. Today's session's head is one line, about 54 px.
- [ ] The moved facts render in their new cards with their ids kept.
- [ ] `mix precommit` passes. The e2e files that visit these pages pass. New or changed tests fail at base bf30916.

## Implementation Notes
- Built in .worktrees/TASK-140 on feat/FEAT-001/TASK-140, base bf30916.
- **Shell.** Goal is tab 2 of 5 (`#stage-goal`, /goal), current on /goal. `Stages.marks/2` takes a `goal?` fact: Goal is ticked once set; the ribbon is on Goal without a goal, else Gap (Path while on Gap), else Progress once a path exists. `PageContext` reads the goal. The bar's goal chip is one link (`#change-goal`, `#set-goal`) to /goal; on /goal it shows the goal without the link or chevron and is never current.
- **Bare heads.** The five stage pages hold only the h1 and the continue field. `continue_field/1` lost its `meta` attr; Done for today lost its Ctrl Enter hint and kept `aria-keyshortcuts`. "Done, or need more?" became "Done with <skill>, or need more?".
- **Moved facts.** Home stack to Your skills' head (`#home-stack`). Goal row "<goal> from X" beside Change goal (`#goal-title`, `#goal-home`). Gap's estimates note to the hero's foot (`#gap-estimates-note`, small `#confirm-estimates`). Path's finish line to Your route's head (`#path-lede`, `#finish-date`). Progress's week to a This week card below Today's session (`#week-card`, `#week-strip`, `#milestone`, `#last-week`, `#week-finish`). The finished meta to Done against planned's head (`#finished-line`).
- **Links to buttons.** See the whole path, Confirm on Skill profile, Open Skill profile, Add your skills (small); Add to calendar (.ics) (outline 40 px). Only the skip links, the error-summary anchors and the shell chrome are links.
- **Card heads.** New `small-filled` variant (the default at 26 px). Every card-head tool is 26 px and keeps its fill: Add a skill, Read GitHub, Confirm all, Check what I can skip, the budget toggle, History, Open in VS Code are small-filled; Connect your coding agent is small. `#vscode-help` and `#check-skips-reason` are sr-only and still described-by.
- **Also.** Start's How it goes has five stations, so it names each step as its tab does. At 390 the tab row is 68 px so the Today tag clears the disc; below 560 px card-head tools left-align.
- **Tests.** precommit: 1147 passed, 77 excluded. E2E (layout, title_line, keyboard, two_tabs, goal_picker, open_in_vscode, motion_and_theme): 36 passed.
- **Hand capture, e2e.** test/e2e/layout_test.exs:62 "at 390 all five stage tabs show a visible name, not a bare disc, and none is clipped" FAILS at base bf30916 (base lib and assets checked out, then restored): `assert named == List.duplicate(true, 5)`, left `[true, true, true, true]`. 0/1 passed.
- **Renders** (real pages, no DOM patch): tmp/t140/{profile,goal,gap,path,progress}-1440.png, {progress,gap}-1280.png, {progress,gap}-390.png in the main tree.

## Commits
430f9328f40ab72fc32a21ad2075d28e171911b4
b52617c455bc6800579951e69e0266f6258773d2
efe089c2ce8d046d8a9f4edd51f52f2bfe84d098
c9b970740097bafd70210bb6f2a3163589cdb128
73a57d01011b7a240781e16d690f196a787505d7

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/stages_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: bf30916
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/stages_test.exs` in a detached worktree at `bf30916`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-08T19:06:17Z
- red-run: test/switchback_web/page_context_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: bf30916
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/page_context_test.exs` in a detached worktree at `bf30916`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 4s
  - captured-by: scripts/red-run.sh at 2026-12-08T19:06:22Z
- red-run: test/switchback_web/design_system_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: bf30916
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/design_system_test.exs` in a detached worktree at `bf30916`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-08T19:06:28Z
- red-run: test/switchback_web/components/core_components_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: bf30916
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/core_components_test.exs` in a detached worktree at `bf30916`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-08T19:06:34Z
- red-run: test/switchback_web/components/layouts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: bf30916
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/layouts_test.exs` in a detached worktree at `bf30916`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-08T19:06:41Z
<!-- red-run.sh:end -->
