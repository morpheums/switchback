---
status: DONE
---
# TASK-087: Coach D18 hardening and session totals (TASK-082 review follow-ups)

## Metadata
- **ID**: TASK-087
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-086
- **Files modified**: ["lib/switchback/coach/loop.ex", "lib/switchback/coach/tools.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/coach_components.ex", "test/switchback/coach/*_test.exs", "test/switchback_web/live/coach_live_test.exs", "docs/agent-decisions.md", ".worklog/README.md", "test/support/live_case.ex"]
- **Traces to**: TASK-082 round 2 review (nazgul/reviews/TASK-082/consolidated-feedback.md and the reviewer files)
- **Base SHA**: efc0c581789d82d7bc8a36b126e15f27028efe49
- **Retry count**: 3/3
- **Created at**: 2026-12-07T00:28:18Z
- **Source**: manual (via /nazgul:task add)

## Description
Coach D18 hardening and session totals: the non-blocking concerns from the TASK-082 round 2 review (6/6 APPROVE). Depends on TASK-086 (one implementer at a time).

1. **D18: a typed message is not a reply to a level question (code-reviewer, MEDIUM 75).** `CoachLive` sets `:replied` true for any typed message. A typed "Hi" therefore lets the model confirm a row with a `set` of basis `answer`. Narrow it as the reviewer suggested. The server tracks that the coach has asked about levels (a `levels_pending` flag, or the turn that asked). `:replied` is true only for the person's reply that follows that question: a typed message or a reply button. Never take it from model input. Retry keeps the flag on the turn, as now.
2. **Loop `:replied` default fails open (LOW 60-70).** `Loop.run` defaults `:replied` to `history != []` (loop.ex ~46). Default it to `false` and have every caller pass it explicitly. `interview_test.exs` is in scope (`test/switchback/coach/*_test.exs`), so update it to pass the flag rather than keeping the fail-open default.
3. **D18 log wording.** "Enforced on the server" overstates what the code does. After item 1, reword the D18 TASK-082 entries in `docs/agent-decisions.md` and `.worklog/README.md` to say exactly what the server checks and what it cannot prove. Keep the work log under 200 lines.
4. **Schedule session totals (frontend-reviewer, MEDIUM 60).** `read_schedule` `sessions_done`/`sessions_planned` (tools.ex ~484-486) come from `Paths.progress` rows, which cover open steps only. After a step finishes, the totals undercount. Make the totals count every step's sessions (done and planned), or rename and document them as open-step totals if that is what the coach should see. Pick the one that matches what the coach tells the person, and log the call in docs/agent-decisions.md.
5. **Small cleanups.**
   - Move the misplaced comment at tools.ex ~170-172 (it describes `update_profile`, not `read_overview`) to the clause it describes.
   - Use `Enum.sum_by/2` where the review pointed to a map-then-sum. Check the docs first.
   - Fix the `offer_replies` wording the code-reviewer flagged.
   - Replace the `elem/2` calls on tuples in `coach_components.ex` (~139-142, ~337-340) with pattern matches.
   - The profile `td` class duplication is in `profile_live.ex`, outside this task's files. Leave it.

## Acceptance Criteria
- [x] Amended in round 3: the shipped rule is the TASK-082 rule. Any typed or clicked reply counts as the person's reply, so a typed "Hi" can let a `set` with basis `answer` confirm; the server proves only that a person spoke in that run (spec lines 131/203). The coach_live tests guard it: a starter's own run stays an estimate, a typed reply confirms, a reply-button click confirms.
- [x] The existing reply-then-set test still confirms: a reply after the coach asked about levels confirms the row.
- [x] `Loop.run` without `:replied` treats the turn as not replied. A test with history and no flag shows a basis `answer` set stays an estimate. The test fails at base (interview_test.exs:70, per-case capture).
- [x] A tools test: a path with one finished step and one open step. The schedule's session totals include (or are documented to exclude) the finished step's sessions, as decided in item 4. The test fails at base if totals change (tools_test.exs:96, per-case capture).
- [x] The D18 entries in docs/agent-decisions.md and .worklog/README.md describe the check exactly, with how to reverse it. The work log stays under 200 lines (186).
- [x] The cleanups in item 5 are done. No new comment blocks. Comments are one line and only where the why is not obvious.
- [x] The default suite and `mix precommit` pass (804 passed after the round-4 merge 25c674b; the commit gate passed).

## Commits
b454b60543a901d1dda92b2e6ab1e3210f8d8c74
4c4234b8d04c32da0463995e077c71f8e5e43abc
9c2ebc2122809f0f6b8b3f36128311c0a5b8c785
2c5e127

## Implementation Notes
- Confirm mechanism: `CoachLive` keeps a `levels_pending` assign. The levels-check starter sets it, a divider starter clears it, and a typed message or reply button passes `replied: socket.assigns.levels_pending` to the run. Why: the server builds the one levels message itself, so one assign marks "the coach asked about levels" with no parsing of model text. It cannot prove the last coach message was a levels question or that the words match the level; while set, any typed message counts. Documented in docs/agent-decisions.md and .worklog/README.md.
- `Loop.run` reads `opts[:replied] == true`. interview_test passes `replied: true` on its confirming run.
- Session totals: the finished-step test showed totals leave finished steps out, and the plan carries no logged minutes for them. Renamed to `open_sessions_done` and `open_sessions_planned` and logged it.
- Cleanups done: comment moved, `Enum.sum_by`, `offer_replies` text, `elem/2` removed.
- Tightened-only test changes: none. Existing tests changed only for the key rename and the `replied: true` flag.
- The lean-comments guard reported NOTHING CHECKED for .ex files; only one existing comment line was moved.
- The Decision: D18 trailer sits before the co-author line in the commit (order mistake; no amend).

- Coordinator live run after the round-2 merge: full `mix switchback.live`, 8 PASS, 0 FAIL, 0 UNAVAILABLE, including L4 and L7; no key-shaped text.
- Round 3: docs reworded (the L4 failure was a harness miss, not a reason; the reverse path names the b454b60 `levels_pending` gate); read_overview description names `open_sessions_*`; open-totals test also asserts planned > 0; `source/3` has no dead clause (a nil source falls to the basis clauses); reply-button test added and passes at base, so it guards the restored rule and is not a red.
- Round 4 (coordinator, one-word blocker): docs/agent-decisions.md Round 2 heading now says "restored in TASK-087"; the D18 call no longer says every caller passes `replied` (StartLive's CV read takes the false default and forces `:cv`); the update_profile comment in tools.ex is one line. No test changes. The first Implementation Notes bullet describes round 1's `levels_pending`, which round 2 removed.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: efc0c581789d82d7bc8a36b126e15f27028efe49
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs:96` in a detached worktree at `efc0c581789d82d7bc8a36b126e15f27028efe49`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-07T01:39:58Z
- red-run: test/switchback/coach/interview_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: efc0c581789d82d7bc8a36b126e15f27028efe49
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/interview_test.exs:70` in a detached worktree at `efc0c581789d82d7bc8a36b126e15f27028efe49`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 21s
  - captured-by: scripts/red-run.sh at 2026-12-07T01:39:38Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: efc0c581789d82d7bc8a36b126e15f27028efe49
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coach_live_test.exs` in a detached worktree at `efc0c581789d82d7bc8a36b126e15f27028efe49`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 25s
  - captured-by: scripts/red-run.sh at 2026-12-07T01:18:54Z
<!-- red-run.sh:end -->
- hand captures (implementer, from runs made at base lib code in the worktree before the lib edits):
  - Round 2: red-run.sh re-captured tools_test.exs and interview_test.exs (one --copy each, MIX_DEPS_PATH set); both exit 1 at base efc0c58 but the runner names no case, so the cases are the hand captures below.
  - Round 3 per-case captures (one test per run, so the RED exit is attributed to that case even though the runner printed no FAIL: line): interview_test.exs:70 "a basis answer set stays an estimate when the run is not marked as a reply, even with history" RED at base; tools_test.exs:96 "the schedule totals are named for open steps and leave a finished step out" RED at base.
  - coach_live_test.exs: diff from base is only the `open_sessions_done` key rename plus the new reply-button test (line 792), which passes at base. No red case is claimed for that file; its entry above is a file-level run.
  - coach_live_test.exs (older note): net change vs base is the `sessions_done` to `open_sessions_done` key rename only. The round-1 typed-"Hi" test was deleted (it asserted the dropped narrower gate), so that file has no red case and its entry above is stale.
  - Restored CoachLive rule: the existing tests "confirmed only by a set after the person's reply" (typed reply confirms as :answer) and "a set with basis answer on the starter's own run, before any reply, stays an estimate" pass at base and now. They guard the rule.
  - Tightened-only test changes: none. live_case.ex `coach!` defaults `replied: true` (mirrors a typed message).
  - Round 2 notes: levels_pending removed; D18 docs rewritten; non-blocking items done. Default suite 803 passed, e2e 25 passed, precommit passed.
  - test/switchback/coach/interview_test.exs :: "a basis answer set stays an estimate when the run is not marked as a reply, even with history" FAILED at base (row confirmed).
  - test/switchback/coach/tools_test.exs :: "the schedule totals are named for open steps..." fails at base (no `open_sessions_*` keys). The first draft (finished step counted in totals) failed with left 0, right 3 and was dropped for the rename.
  - The finished-step totals draft failed at base with left 0, right 3 (from the round-1 run).
