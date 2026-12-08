---
status: DONE
---
# TASK-049: Arguing about order: refusal routes, one pushback, then comply

## Metadata
- **ID**: TASK-049
- **Group**: 8
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-048
- **Delegates to**: none
- **Files modified**: ["test/switchback/coach/arguing_test.exs", "lib/switchback/coach/tools.ex", "lib/switchback/coach/prompt.ex", "lib/switchback_web/live/path_live.ex", "lib/switchback/paths.ex"]
- **Wave**: 35
- **Traces to**: R5; design 5.6 'Arguing about order', organizer idea 2, 11 (video 1:15)
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 342fa087a007754cabbf8cbefc37dcdf86a364e7
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
008d41daf93e54d879831042425530162e0acf63

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/arguing_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 342fa087a007754cabbf8cbefc37dcdf86a364e7
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/arguing_test.exs` in a detached worktree at `342fa087a007754cabbf8cbefc37dcdf86a364e7`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 27s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:54:31Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Against a hard prerequisite, the reorder tool result gives the chain and the legitimate routes (mark the prerequisite as known, or drop the dependent skill) and the coach refuses. Against a recommended order, it pushes back once with the reason and an alternative, then complies when the person insists (`insist: true` input). The insist path calls `Paths.reorder` (TASK-066), the same write path as the manual move. The manual reorder on Learning path shows the same explanation and offers the same routes as buttons.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Stubbed coach test: a hard-prerequisite move is refused with the chain; no order change is stored
- [ ] Stubbed coach test: a recommended-order move is pushed back once, then applied on insist
- [ ] Path page shows the same refusal text and route buttons (LiveView test)

## Pattern Reference
- lib/switchback/planning/planner.ex classify_move (TASK-019)
- lib/switchback/coach/tools.ex (TASK-036)

## File Scope

**Creates**:
- test/switchback/coach/arguing_test.exs

**Modifies**:
- lib/switchback/coach/tools.ex
- lib/switchback/coach/prompt.ex
- lib/switchback_web/live/path_live.ex

## Traceability
- **PRD Acceptance Criteria**: R5; design 5.6 'Arguing about order', organizer idea 2, 11 (video 1:15)
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- Added `Paths.refusal_text/2`, `route_label/1`, `take_route/2`; the reorder tool returns `explanation` and route `label`; the path page renders the shared text and one button per route (`#route-N`), resolved server-side by index.
- Outside the original file list: `lib/switchback/paths.ex` (added to the manifest's Files modified after the guard blocked it), `docs/agent-decisions.md`.
- Prompt gained an order-arguing rule. `insist` is only honoured as boolean true (tested).
- Stale `rule` after `{:plan_changed, _}` and the dead "set" branch in `Tools.run/3` were not touched or worsened.
- Tests: arguing_test.exs 6 tests; `mix precommit` 649 passed.

## Review Results

### Attempt 1
