---
status: DONE
---
# TASK-047: Skip credit with its reason

## Metadata
- **ID**: TASK-047
- **Group**: 8
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-046
- **Delegates to**: none
- **Files modified**: ["lib/switchback/planning/skip_credit.ex", "test/switchback/planning/skip_credit_test.exs", "lib/switchback/planning/estimate.ex", "lib/switchback/planning/gap.ex", "lib/switchback_web/live/gap_live.ex"]
- **Wave**: 33
- **Traces to**: R2, R3; design 5.3 'Skip credit', organizer idea 1
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: a7c3f514477d8e47ef3452019dec4f68e2a10976
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
3b6f3871c8ab5529d1895cc5054db2db8d2b9272

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/skip_credit_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: a7c3f514477d8e47ef3452019dec4f68e2a10976
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/skip_credit_test.exs` in a detached worktree at `a7c3f514477d8e47ef3452019dec4f68e2a10976`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 29s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:40:32Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Pure `SkipCredit`: knowing a related skill reduces effort, strongest source first: authored transfer pairs, then the taxonomy (parent, child, sibling), then the stack tiers for language to language (design 5.3). Return a percentage and a reason ("Skip about 40% of MySQL: you know PostgreSQL at level 4"). Estimate applies it as one extra step; Gap items carry it; Gap analysis and the have/need chart show it with the reason. A goal skill fully covered shows as "skipped: you know it".

Carried in from the Group 4 review (coordinator, 2026-12-05): `Planning.with_credit/3` reads only the authored transfer pairs today, not the taxonomy or the stack tiers. This task closes that gap. TASK-030's `Layout` also re-picks the helping skill with the planner's own rule (percent times level, capped at 3; lowest id wins a tie), because the stored credit carries no source skill id. Make the credit carry its source, and have `Layout` read it instead of re-deriving it.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Unit tests for each source and their precedence
- [ ] Estimate hours fall by the credit; the reason text names the known skill and its level
- [ ] Gap analysis shows the credit per the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006)

## Pattern Reference
- lib/switchback/planning/estimate.ex (TASK-018)
- priv/data/skill_overlay.json transfers (TASK-003)

## File Scope

**Creates**:
- lib/switchback/planning/skip_credit.ex
- test/switchback/planning/skip_credit_test.exs

**Modifies**:
- lib/switchback/planning/estimate.ex
- lib/switchback/planning/gap.ex
- lib/switchback_web/live/gap_live.ex

## Traceability
- **PRD Acceptance Criteria**: R2, R3; design 5.3 'Skip credit', organizer idea 1
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Commit 3b6f387. New `Planning.SkipCredit.best/3` (transfer, then taxonomy parent/child/sibling at 25/20/15%, then language tiers close/medium/far at 15/10/5%; best percent x capped level, lowest id on a tie). `Gap.analyze` attaches the credit to items still to learn; `Planning.with_credit` removed. Credit carries `skill_id`, `source` (string) and `reason`; `Layout.helper` reads them instead of re-deriving the pick.
Files outside the list: `lib/switchback/planning.ex` (drop with_credit), `lib/switchback/planning/layout.ex` (read the credit), `lib/switchback_web/components/route_rows.ex` (skipped line reads "Skipped, you know it:"). `gap_live.ex` unchanged: the route rows already show Saves and Helped by.
Tests: 633 pass (new file has 12 tests plus a doctest). `mix precommit` clean. Red-run: red at Base SHA because the module did not exist.
Browser check of the skipped line wording not run (no browser).

## Review Results

### Attempt 1
