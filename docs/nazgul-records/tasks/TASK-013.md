---
status: DONE
---
# TASK-013: Start page at / replacing the generator page

## Metadata
- **ID**: TASK-013
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-010
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/live/start_live.ex", "test/switchback_web/live/start_live_test.exs", "lib/switchback_web/router.ex", "lib/switchback_web/controllers/page_controller.ex", "lib/switchback_web/controllers/page_html.ex", "lib/switchback_web/controllers/page_html/home.html.heex", "test/switchback_web/controllers/page_controller_test.exs"]
- **Wave**: 6
- **Traces to**: R1, R6; design 5.1 step 1, 5.8 #1
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 44d1e621c0671ec6d443bb7248ab2f159af97607
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
6ff5df9f603556ca2c6bd7a61b57c4eb0b2a6468
c77b9a00761ff6212bba5b7013be35b9de8177ff

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 44d1e621c0671ec6d443bb7248ab2f159af97607
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/start_live_test.exs` in a detached worktree at `44d1e621c0671ec6d443bb7248ab2f159af97607`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 1s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:28:01Z
<!-- red-run.sh:end -->

## Merge Evidence
- merge TASK-013: daa8d89; GROUP-3 review fixes merge: da42938 (round 2 approved)

## Description
Delete the PageController, PageHTML, home template and its test, and mount `StartLive` at `/` inside the live_session. "Where are you starting from?" with three doors (design 5.8 #1): GitHub username (form present; wired in TASK-045, until then it offers manual entry), paste a CV to the coach (focuses the coach panel), pick skills by hand (navigates to Skill profile). Creates the learner on first real action and stores its id in the session (design 5.9). Template starts with `<Layouts.app flash={@flash} socket={@socket} ...>`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Start page follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006), including the accepted UX-n items for Start
- [ ] LiveView test: the three doors exist by id; picking skills by hand creates a learner and navigates to Skill profile
- [ ] Generator page files are gone and `mix precommit` passes

## Pattern Reference
- lib/switchback_web/live/coach_live.ex (LiveView shape)
- AGENTS.md 'LiveView tests'
- DESIGN.md (TASK-006)

## File Scope

**Creates**:
- lib/switchback_web/live/start_live.ex
- test/switchback_web/live/start_live_test.exs

**Modifies**:
- lib/switchback_web/router.ex
- lib/switchback_web/controllers/page_controller.ex
- lib/switchback_web/controllers/page_html.ex
- lib/switchback_web/controllers/page_html/home.html.heex
- test/switchback_web/controllers/page_controller_test.exs

## Traceability
- **PRD Acceptance Criteria**: R1, R6; design 5.1 step 1, 5.8 #1
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
