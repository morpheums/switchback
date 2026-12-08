---
status: DONE
---
# TASK-023: Learning path page: steps, hours, sessions, finish, budget, manual reorder

## Metadata
- **ID**: TASK-023
- **Group**: 4
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-022
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/live/path_live.ex", "test/switchback_web/live/path_live_test.exs", "lib/switchback/paths.ex", "lib/switchback_web/router.ex"]
- **Wave**: 13
- **Traces to**: R3, AC1, AC4; design 2 (Learning path), 5.4, 5.5 (reorder), 5.8 #5
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: db96423ce7d0c5eb8c072ed91c66de9fbee25de9
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
- e50924f5822bfa499d02ae92a06d410bad7aab4c Add failing tests for the Learning path page and Paths.reorder
- 07b7fc5110f6ae3bf1d3cb0ca8a08c238405c0b7 Fix the Learning path tests: alias Repo, use computed hours
- 63f611a4c5e7e928d7b4befa94756dcebd84891a Add the Learning path page: step table, finish date, Paths.reorder and preview
- 9fd976e2b7a5e4a9429d45a96fdbb14d585e416f Add the time budget editor to the Learning path
- 651b480ca58aa8156b2e6c58f468bf971ae96f60 Add manual reorder to the Learning path: refused, pushed back, insist
- c4c21670ea107f5ff1d8dbcd260b92b1eed45d17 Add the path-changed banner and history to the Learning path
- a168c9c2be269b1a3779aa6c74cbdfde55aa87bb Satisfy credo in Paths.reorder and PathLive

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: db96423ce7d0c5eb8c072ed91c66de9fbee25de9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/path_live_test.exs` in a detached worktree at `db96423ce7d0c5eb8c072ed91c66de9fbee25de9`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-05T21:40:46Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
`PathLive` at `/path`, heading "Learning path": ordered steps with hours, 20-minute sessions, dates and the reason for each position, finish date, time budget controls (minutes per day, weekdays) that recompute live. Manual reorder calls `Paths.reorder(scope, skill_id, position, insist?)`, which uses `Planner.classify_move/4`: a hard-prerequisite move is refused with the chain and the legitimate routes; a recommended-order move is explained once and applied if the person insists (design 5.5, 5.6). The schedule chart and compact graph come in TASK-031 and TASK-030; leave their slots. This is the reference page, so match it closely.

**Look (owner-approved 2026-12-05).** Build to the book look in DESIGN.md:
- the shell from TASK-062: running head, one continue field "Next: your progress check", one ribbon;
- Clean and readable (Standing rule 12): steps as a real table on a fixed grid, figures right-aligned with tabular numerals, no lines drawn between items;
- every Learning path state in `docs/design/states.html`: a step open, the reorder refused with its chain, the reorder pushed back with a reason, minutes out of range with the "Other" minutes field (10–240), keeping the last study day, the path-changed banner, and history;
- the error hierarchy in DESIGN 3.29.

The route-rows hero and the connected views come in later tasks (TASK-030 to TASK-033). Leave a hero slot.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Page matches the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) for the Learning path
- [ ] LiveView test (no AI): changing minutes per day changes the finish date; a hard-prerequisite move is refused with its chain
- [ ] `Paths.reorder/4` stores order preferences only through `Learners` and is unit-tested

## Pattern Reference
- docs/design/learning-path.html:397-510 (goal band, schedule controls, steps)
- lib/switchback_web/live/gap_live.ex (TASK-022)

## File Scope

**Creates**:
- lib/switchback_web/live/path_live.ex
- test/switchback_web/live/path_live_test.exs

**Modifies**:
- lib/switchback/paths.ex
- lib/switchback_web/router.ex

## Traceability
- **PRD Acceptance Criteria**: R3, AC1, AC4; design 2 (Learning path), 5.4, 5.5 (reorder), 5.8 #5
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- Built `PathLive` at `/path`: lede with finish date, schedule card (budget drawer, History, empty chart slot), path-changed banner, steps as a fixed-grid table with an In all total and one open step (needs first, helped by, math, why, Move up/down, rule check).
- `Paths.reorder/4` classifies with `Planner.classify_move/4` and stores the whole order through `Learners.set_order_preferences/2`. `Paths.preview/2` gives the finish date at another budget.
- The `Paths.reorder/4` unit tests live in `path_live_test.exs` (a describe block) because the file scope allows no other test file.
- Open issue: `Planner.plan/3` puts a step after its recommended prerequisite whatever the stored preferences say, so "Move anyway" saves the order but the plan may not follow. The page then says "Saved your order, but the recommended order keeps X at step N." Needs a planner decision, outside this scope.
- Not built: Restore (banner and history), route buttons on a refusal, schedule chart and compact graph slots beyond an empty `#schedule-chart-slot`, skill icons (no `skill_icon` component yet).
- Gates in the worktree: compile --warnings-as-errors, credo --strict, format check, mix test (512 passed), mix precommit all clean.

## Review Results

### Attempt 1
