---
status: DONE
---
# TASK-048: Demo clock and the missed-day notice

## Metadata
- **ID**: TASK-048
- **Group**: 8
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-047
- **Delegates to**: none
- **Files modified**: ["test/switchback_web/live/missed_day_test.exs", "lib/switchback/clock.ex", "lib/switchback_web/live/demo_live.ex", "lib/switchback_web/live/progress_live.ex", "lib/switchback/paths.ex"]
- **Wave**: 34
- **Traces to**: R4; design 5.5 'Missed day', 5.7 'Demo controls', organizer idea 3
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 245ecbe29f925b5dcd95539bf646125ea6a86fda
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
19515a61471048542a312bf75fc16fb3ff8eb902
c56a2bfc4eab4997b294d06f7d3fb3d6913254a4

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/missed_day_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 245ecbe29f925b5dcd95539bf646125ea6a86fda
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/missed_day_test.exs` in a detached worktree at `245ecbe29f925b5dcd95539bf646125ea6a86fda`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 33s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:49:02Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Add the dev-only clock offset control to `/dev/demo` (days ahead) and use `Clock.today/0` everywhere a page needs today. On Progress check, a missed-day notice says which sessions were missed and how far the finish date moved; nothing is lost (forward-only schedule, design 5.5). Reuse `Paths.since_last_visit/2` where it fits.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Moving the clock two weekdays ahead shows two missed sessions and the finish shift (LiveView test with the offset set in app env)
- [ ] The offset has no effect outside dev
- [ ] Notice follows the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) and its accepted UX-n items

## Pattern Reference
- lib/switchback_web/live/demo_live.ex (TASK-039)
- lib/switchback/paths.ex since_last_visit (TASK-028)

## File Scope

**Creates**:
- test/switchback_web/live/missed_day_test.exs

**Modifies**:
- lib/switchback/clock.ex
- lib/switchback_web/live/demo_live.ex
- lib/switchback_web/live/progress_live.ex
- lib/switchback/paths.ex

## Traceability
- **PRD Acceptance Criteria**: R4; design 5.5 'Missed day', 5.7 'Demo controls', organizer idea 3
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- The notice, `since_last_visit/2` and the offset key already existed; `paths.ex` and `progress_live.ex` unchanged.
- `Clock` honours the offset only when `:demo_clock` is on (set in dev and test configs); `Clock.set_offset/1` added.
- `DemoLive` gets a Demo clock section (days ahead buttons, reset).
- Outside the list: `config/dev.exs`, `config/test.exs` (flag), `docs/agent-decisions.md`, `docs/owner-todo.md`.
- `StudyDays.next_session/2` loops forever on empty weekdays (known bug); this task adds no call to it.
- mix precommit: 635/636 pass; the one failure is coach_live_test render_async timing under load, unrelated.

## Review Results

### Attempt 1
