---
status: DONE
---
# TASK-050: Design system everywhere: accepted improvements sweep across all screens

## Metadata
- **ID**: TASK-050
- **Group**: 8
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-049
- **Delegates to**: frontend-dev
- **Files modified**: ["test/switchback_web/live/screens_smoke_test.exs", "lib/switchback_web/live/start_live.ex", "lib/switchback_web/live/goal_live.ex", "lib/switchback_web/live/progress_live.ex", "assets/css/app.css", "docs/owner-todo.md", "docs/design/improvements.md"]
- **Wave**: 36
- **Traces to**: AC4; design 5.8, 5.10, 9 (P1 'design system applied everywhere')
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-06T00:00:46Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 9038484b720a9259ddf3f46541f4e44ad851c6a4
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
5c5cb5c9e8144db2c4550046e1b7b9052430d8eb
d5762a7947516175ec74dd6fe64c06ccbcf3378d (round 2: UX-15 status row, docs only)

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/screens_smoke_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 9038484b720a9259ddf3f46541f4e44ad851c6a4
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/screens_smoke_test.exs` in a detached worktree at `9038484b720a9259ddf3f46541f4e44ad851c6a4`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-06T00:04:18Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Go screen by screen through design 5.8 and docs/design/improvements.md: every accepted UX-n item is built or explicitly deferred with a reason in improvements.md. One hero graphic per stage, the rubric names as page headings, the "When the AI fails" state readable with the workspace still usable by hand, keyboard and reduced-motion checks (PRODUCT.md WCAG 2.2 AA). Touch other LiveViews only for UX-n items and list any extra file in the Implementation Log. Add docs/owner-todo.md lines asking the owner to look at each built screen.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Every UX-n item in docs/design/improvements.md is marked built (with task) or deferred (with reason)
- [ ] Smoke test mounts every page for a seeded learner and finds its heading and hero by id
- [ ] owner-todo lists each screen for the owner's look

## Pattern Reference
- DESIGN.md and docs/design/improvements.md (TASK-006)
- lib/switchback_web/live/path_live.ex (reference page port)

## File Scope

**Creates**:
- test/switchback_web/live/screens_smoke_test.exs

**Modifies**:
- lib/switchback_web/live/start_live.ex
- lib/switchback_web/live/goal_live.ex
- lib/switchback_web/live/progress_live.ex
- assets/css/app.css
- docs/owner-todo.md

## Traceability
- **PRD Acceptance Criteria**: AC4; design 5.8, 5.10, 9 (P1 'design system applied everywhere')
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- Heroes and page headings were already built on all six pages. The only code change: `id="start-ways"` on Start's three ways in.
- `test/switchback_web/live/screens_smoke_test.exs`: six tests, one per page, ids only, `render_async(view, 2_000)`. Start uses a fresh learner because a learner with a path is redirected to Progress check.
- UX-n status table added at the end of `docs/design/improvements.md` (extra file outside the list). Deferred: UX-25 hint and the Progress pin to TASK-059; distance meter to TASK-052; Restore to TASK-053; export to TASK-054.
- Keyboard and reduced motion: global rules already in `assets/css/app.css`; no change.
- Extra files outside the manifest list: `docs/design/improvements.md`, `docs/agent-decisions.md`.
- `mix precommit`: 663 passed (14 doctests, 18 properties, 631 tests).

## Review Results

### Attempt 1
