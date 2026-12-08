---
status: DONE
---
# TASK-008: Rewrite core components and the app layout shell in the new look

## Metadata
- **ID**: TASK-008
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-007
- **Delegates to**: none
- **Files modified**: ["test/switchback_web/components/layouts_test.exs", "lib/switchback_web/components/core_components.ex", "lib/switchback_web/components/layouts.ex", "lib/switchback_web/components/layouts/root.html.heex"]
- **Wave**: 4
- **Traces to**: AC4; R7; design 5.1, 5.10, 6.4
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T17:58:22Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 825f078835d253c0dbb2c49fb3eefdbaf2830a2c
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
39941d6ce00c442e3a0f9c3df9f8dba9b84b3545
c304f4beef43fc054cfce5eb200f982a1b6be99d
41f67e13f7d1a2b1d9dc9690d06bbb8475f9900d

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/layouts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 825f078835d253c0dbb2c49fb3eefdbaf2830a2c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/layouts_test.exs` in a detached worktree at `825f078835d253c0dbb2c49fb3eefdbaf2830a2c`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 1s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:28:14Z
- red-run: test/switchback_web/controllers/page_controller_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 825f078835d253c0dbb2c49fb3eefdbaf2830a2c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/controllers/page_controller_test.exs` in a detached worktree at `825f078835d253c0dbb2c49fb3eefdbaf2830a2c`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 1s
  - captured-by: scripts/red-run.sh at 2026-12-05T17:58:56Z
<!-- red-run.sh:end -->

## Merge Evidence
- merge TASK-008: c99d522; GROUP-3 review fixes merge: da42938 (round 2 approved)

## Description
Rewrite the classes in `core_components.ex` and `layouts.ex` without daisyUI (design 6.4) to the component specs in DESIGN.md. `Layouts.app` becomes the shell of the revised look: top bar with the product mark and the four rubric tabs (Skill profile, Gap analysis, Learning path, Progress check) as `<.link navigate>`, the reading column, and the coach column on the right that keeps rendering `CoachLive` sticky when `@socket` is given (layouts.ex:73). Add an `active` attr for the current tab. Trim generator comment blocks in the files you edit. Remove `theme_toggle` if the look is light-only, but keep the theme script in root.html.heex.
Create `test/switchback_web/components/layouts_test.exs` (rendered with `rendered_to_string`) for the tabs and the active state.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Core components and layout follow the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006); no daisyUI class names remain in lib/
- [ ] Top bar shows the four rubric tab names with an active state; a component test asserts them by id
- [ ] `mix precommit` passes (the generator page test may be adjusted until TASK-013 removes it)

## Pattern Reference
- lib/switchback_web/components/layouts.ex:28-76 (attr/slot, sticky live_render)
- docs/design/learning-path.html:57-82, 380-396 (top bar)
- lib/switchback_web/components/core_components.ex

## File Scope

**Creates**:
- test/switchback_web/components/layouts_test.exs

**Modifies**:
- lib/switchback_web/components/core_components.ex
- lib/switchback_web/components/layouts.ex
- lib/switchback_web/components/layouts/root.html.heex

## Traceability
- **PRD Acceptance Criteria**: AC4; R7; design 5.1, 5.10, 6.4
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Rewrote core_components, layouts (tabs, skip links, coach column, flash group), root title suffix and the home page. Tab paths are plain strings /profile, /gap, /path, /progress (routes arrive in later tasks). Built UX-1, 2, 34, 35, 36, 37. UX-3 (Change goal link) belongs to the goal band, built in TASK-015.

## Review Results

### Attempt 1
