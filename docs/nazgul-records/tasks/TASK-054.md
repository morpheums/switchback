---
status: DONE
---
# TASK-054: Extension 3: calendar export of the sessions (.ics)

## Metadata
- **ID**: TASK-054
- **Group**: 9
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-053
- **Delegates to**: none
- **Files modified**: ["lib/switchback/calendar.ex", "lib/switchback_web/controllers/calendar_controller.ex", "test/switchback/calendar_test.exs", "test/switchback_web/controllers/calendar_controller_test.exs", "lib/switchback_web/router.ex", "lib/switchback_web/live/path_live.ex", "docs/design/improvements.md", "docs/owner-todo.md", "docs/agent-decisions.md"]
- **Wave**: 40
- **Traces to**: design 10 ext 3
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 25c9781929b71f005644ccc4ffb21584e4375fcb
- **UI task**: no

## Commits
3ce23938346dc507803eebb297697c39d934479b

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/calendar_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 25c9781929b71f005644ccc4ffb21584e4375fcb
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/calendar_test.exs` in a detached worktree at `25c9781929b71f005644ccc4ffb21584e4375fcb`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-06T00:33:49Z
- red-run: test/switchback_web/controllers/calendar_controller_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 25c9781929b71f005644ccc4ffb21584e4375fcb
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/controllers/calendar_controller_test.exs` in a detached worktree at `25c9781929b71f005644ccc4ffb21584e4375fcb`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-06T00:33:56Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Pure `Switchback.Calendar.to_ics(plan)` producing RFC 5545 text (one event per session, CRLF line endings, escaped text, stable UIDs). `GET /path.ics` for the session's learner downloads it; a link on Learning path.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Unit test: a two-session plan gives a VCALENDAR with two VEVENTs and CRLF endings
- [ ] Controller test: content type text/calendar and the learner's own sessions only
- [ ] No learner data beyond skill names and dates in the file

## Pattern Reference
- lib/switchback/planning/schedule.ex (dates)
- lib/switchback_web/controllers/resume_controller.ex (TASK-010)

## File Scope

**Creates**:
- lib/switchback/calendar.ex
- lib/switchback_web/controllers/calendar_controller.ex
- test/switchback/calendar_test.exs
- test/switchback_web/controllers/calendar_controller_test.exs

**Modifies**:
- lib/switchback_web/router.ex

## Traceability
- **PRD Acceptance Criteria**: design 10 ext 3
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Implementation Notes: `Switchback.Calendar.to_ics/3` (pure; takes plan, minutes, DTSTAMP time) writes one all-day VEVENT per scheduled session from `plan.schedule`, CRLF, TEXT escaping, 75-octet folding on character boundaries, UIDs `skill-<id>-<n>@switchback`. `GET /path.ics` (`CalendarController`) redirects to `/` with no learner and `/goal` with no goal. Link `#calendar-export` in the budget drawer of `path_live.ex`. Also touched: docs/design/improvements.md, docs/owner-todo.md, docs/agent-decisions.md. Decisions in agent-decisions.md. Commit 3ce2393; precommit 690 passed.

## Review Results

### Attempt 1
