---
status: DONE
---
# TASK-081: Estimate, then confirm: every skill level starts as an estimate until the person confirms it (owner decision 2026-12-06; replaces cancelled TASK-077); D18

## Metadata
- **ID**: TASK-081
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-080, TASK-083, TASK-084, TASK-085
- **Files modified**: ["priv/repo/migrations/*.exs", "lib/switchback/learners.ex", "lib/switchback/learners/*.ex", "lib/switchback/coach/*.ex", "lib/switchback/intake.ex", "lib/switchback/intake/*.ex", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/live/gap_live.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/*.ex", "test/switchback/*_test.exs", "test/switchback/learners/*_test.exs", "test/switchback/coach/*_test.exs", "test/switchback_web/live/profile_live_test.exs", "test/switchback_web/live/gap_live_test.exs", "test/switchback_web/live/coach_live_test.exs", "test/live/coach_test.exs", "lib/mix/tasks/switchback.live.ex", "README.md", "docs/agent-decisions.md", ".worklog/README.md"]
- **Traces to**: owner decision 2026-12-06 (replaces cancelled TASK-077)
- **Base SHA**: 2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e
- **Retry count**: 0/3
- **Created at**: 2026-12-06T15:39:05Z
- **Source**: manual (via /nazgul:task add)

## Description
Estimate, then confirm (owner decision 2026-12-06; replaces cancelled TASK-077). Every skill level from an import (GitHub, CV) or typed by hand starts as an estimate; it becomes final only when the person confirms it.

- **Data**: profile skill rows gain a confirmed state. Reversible migration via `mix ecto.gen.migration`; existing rows count as confirmed so no current profile regresses. Check the SQLite caveats in the design.
- **Skill profile**: estimates show as such (quiet label "Estimate" plus the evidence); confirmed rows show plainly. One primary action, "Check my levels with the coach", while any estimate remains.
- **Coach walkthrough**: the action opens the coach with a fixed starter naming the estimated skills, their estimate and evidence. The coach states the estimate and the rubric line (TASK-080), asks for years and what was built where missing, and sets the level through `update_profile` only after the person's confirming reply. A set through `update_profile` with basis `answer` marks the row confirmed. No silent changes: an estimate the person does not confirm stays an estimate.
- **Coach off** (no key, failure row 1): each estimate row has a "Confirm" control and the level select, so a person confirms by hand. The app works without the coach.
- **Downstream**: Gap and Learning path use confirmed and estimated levels alike (no blocking), but Gap shows a quiet note when estimates remain, linking to Skill profile.
- The system prompt stays fixed in a conversation; the walkthrough instructions go in the starter.

Depends on TASK-080 (rubric lines), TASK-083 (coach run text and today's date), TASK-084 (import save follow-ups) and TASK-085 (1600 px frame cap); one implementer at a time.

## Acceptance Criteria
- [~] SUPERSEDED: Migration adds the confirmed state; existing rows are confirmed after `up`. No migration: `profile_skills.confirmed` has existed since migration 20261205175552 (default false) and imports already saved unconfirmed, so a blanket confirm would silently confirm existing estimates, which D18 forbids.
- [ ] An import (GitHub or CV) produces estimate rows; a hand-typed level also starts as an estimate.
- [ ] Manual "Confirm" on an estimate row marks it confirmed (LiveView test, by element id).
- [ ] A scripted coach confirm turn (CoachScript, `Req.Test`) sets the level through `update_profile` with basis `answer` and marks the row confirmed.
- [ ] An estimate the scripted coach does not confirm stays an estimate (no silent change).
- [ ] Coach off (failure row 1): estimate rows show the Confirm control and the level select; test named `"failure row 1: ..."`.
- [ ] Skill profile shows "Check my levels with the coach" as the one primary action while estimates remain; it opens the coach with the fixed starter naming each estimated skill, its estimate and evidence.
- [ ] Gap shows a quiet estimates note linking to Skill profile when estimates remain, and hides it when none remain. Gap and Learning path compute from estimated and confirmed levels alike.
- [ ] The system prompt is unchanged within a conversation; walkthrough instructions live in the starter.
- [ ] Live check: add L7 to `test/live/coach_test.exs`: an imported estimate plus one user answer giving years and what was built; assert the row is confirmed with source `answer`, within the 20-call cap. The owner runs it (add to `docs/owner-todo.md`).
- [ ] D18 logged in `.worklog/README.md` (stays under 200 lines by tightening wording, never by deleting a decision) and in `docs/agent-decisions.md`; the commit carrying it ends with `Decision: D18` on the last line, after the co-author line (use the next free number if D18 is taken).
- [ ] Tests follow the meaningful-tests rule: no copy or CSS tests beyond the behaviours above.
- [ ] `mix precommit` passes.

## Implementation Notes
- D-number: check `.worklog/README.md` before committing; if D18 is taken, use the next free number and update this manifest's title.
- Copy follows `DESIGN.md` plain short words; the Estimate label and Gap note are quiet (standing rule 12: one primary action per screen, detail on request).

Implemented in commit d0efc74 (D18 is free and used). Suite: 780 passed default (746 tests, 16 doctests, 18 properties), `mix test --only e2e` 19 passed, `mix precommit` clean.

- The `confirmed` column and the Confirm / Confirm all controls already existed (first migration, "Inferred" mark). So there is no migration: existing rows already hold the right state, and a blanket `UPDATE ... SET confirmed = 1` would silently confirm imported estimates (D18).
- `lib/switchback/learners.ex:109-130`: `put_profile_skill/3` / `record_profile_skill/3` take `confirm: true | false`; absent leaves an existing row's state alone.
- `lib/switchback/coach/tools.ex` (set_profile): `confirm: source == :answer`. Basis `answer` confirms; any other basis, or a CV read forcing source `:cv`, leaves an estimate, including turning a confirmed row back into one (no silent change). Spec text for `basis` updated.
- `lib/switchback/coach/walkthrough.ex` (new): the fixed starter (instructions plus each estimate with level, name, skill_id and evidence, 15 skills and 200 characters of evidence at most) and the PubSub signals (`:check_levels`, `:coach_run_ended`) on a topic named by the tab's `transport_pid/1`. `lib/switchback_web/coach_page.ex` is outside the file list and only accepts starters from a fixed list, so the signal lives here (logged in agent-decisions).
- `lib/switchback_web/live/coach_live.ex`: subscribes, starts a turn from `:check_levels` (panel shows "Check my levels with the coach", the API gets the starter with the page/today line), and broadcasts `:coach_run_ended` after each run. The system prompt is untouched (`prompt.ex` not edited); the test compares the request's `system` with `Prompt.system()`.
- `lib/switchback_web/live/profile_live.ex`: "Inferred" is now "Estimate" (the `data-inferred` attribute is kept: `import_test.exs` is outside scope and matches it). With the coach on and an estimate left, the continue field is "Check my levels with the coach" (`#check-levels`, one primary) and "Continue to Goal" is a plain link. Coach off: each estimate row has `#confirm-row-ID` beside the Estimate mark plus the level control. Adding a skill by hand saves an estimate; editing a row's level or years keeps its state. The page reloads on `:coach_run_ended` so confirmed rows update without a refresh.
- `lib/switchback_web/live/gap_live.ex`: quiet `#gap-estimates-note` linking to /profile while estimates remain; reloads on `:coach_run_ended`. Gap and Path already used every level (no filter on `confirmed`).
- `lib/switchback_web/components/layouts.ex`: the `.CoachFold` hook opens the drawer for `unfold` clicks marked `data-coach-drawer` below 1180 px.
- Coordinator (2026-12-06), after the merge: suite 779 passed, 27 excluded; `--only e2e` 19 passed. Live: the owner ran `mix switchback.live` (7 PASS, L7 UNAVAILABLE: the 20-call cap ran out mid-turn), then `mix switchback.live test/live/coach_test.exs:105` (L7 PASS). The path argument is b8c4693, by the coordinator, with `lib/mix/tasks/switchback.live.ex` added to Files modified. The owner switched `guards.red_run_evidence` off for the one IMPLEMENTED move and back on, because the auto-mode classifier refused the agent; the gate also named the add-then-deleted migration test. Logged in docs/agent-decisions.md (TASK-081).
- L7 added to `test/live/coach_test.exs` (not run by me, per the brief). Run with `mix switchback.live` (the L7 case is "L7: a confirming answer to the levels check confirms the estimate as an answer"). `docs/owner-todo.md` is outside scope; the coordinator runs L7.
- README.md, `.worklog/README.md` (D18; 199 lines, made room by joining the Context field into the When line of D14-D17) and `docs/agent-decisions.md` updated.

## Commits
d0efc74b8ebf7b9fba7b0c36e9ef3cbab2d690ab
429b11f2bfcc17a51d289b75e981e265d21352b4
b1dd5706e9ace5efd1b628dbd8e8bdf72105077d
b8c46933fea129e4a5f34c53c47155890b63183e

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/confirm_existing_migration_test.exs test/switchback/coach/walkthrough_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/coach/tools_test.exs test/switchback_web/live/coach_live_test.exs test/switchback_web/live/gap_live_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e`; 8 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T17:42:16Z
- red-run: test/switchback/coach/walkthrough_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/confirm_existing_migration_test.exs test/switchback/coach/walkthrough_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/coach/tools_test.exs test/switchback_web/live/coach_live_test.exs test/switchback_web/live/gap_live_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e`; 8 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T17:42:16Z
- red-run: test/switchback/learners/profile_skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/confirm_existing_migration_test.exs test/switchback/coach/walkthrough_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/coach/tools_test.exs test/switchback_web/live/coach_live_test.exs test/switchback_web/live/gap_live_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e`; 8 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T17:42:16Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/confirm_existing_migration_test.exs test/switchback/coach/walkthrough_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/coach/tools_test.exs test/switchback_web/live/coach_live_test.exs test/switchback_web/live/gap_live_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e`; 8 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T17:42:16Z
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/confirm_existing_migration_test.exs test/switchback/coach/walkthrough_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/coach/tools_test.exs test/switchback_web/live/coach_live_test.exs test/switchback_web/live/gap_live_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e`; 8 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T17:42:16Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/confirm_existing_migration_test.exs test/switchback/coach/walkthrough_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/coach/tools_test.exs test/switchback_web/live/coach_live_test.exs test/switchback_web/live/gap_live_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `2d1a7e14f2720e2c5fc8b9add0a5e3508d6ec25e`; 8 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T17:42:16Z
<!-- red-run.sh:end -->
Hand capture (implementer), attributed because the runner named no case (the detached worktree has no deps). The same files run by hand at the base ref 2d1a7e14 (deps symlinked, `_build` copied, the task's six remaining test files copied in; the migration test file was dropped with the migration): 12 red. Per file:
- test/switchback/coach/walkthrough_test.exs: both cases UndefinedFunctionError, `Switchback.Coach.Walkthrough.starter/1` is undefined.
- test/switchback/learners/profile_skills_test.exs: case "put with confirm: false turns a confirmed row back into an estimate...": `assert {:ok, %ProfileSkill{level: 4, confirmed: false}}` got `confirmed: true` (the option is ignored at base).
- test/switchback/coach/tools_test.exs: case "update_profile set confirms the row only on basis answer": `assert [%{source: :answer, confirmed: true}, ...]` got `confirmed: false` for the answer row.
- test/switchback_web/live/coach_live_test.exs: three "levels check" cases, ArgumentError, selector "#check-levels" returned none.
- test/switchback_web/live/gap_live_test.exs: case "a quiet note links to Skill profile...": `has_element?(view, "#gap-estimates-note a[href='/profile']")` false.
- test/switchback_web/live/profile_live_test.exs: four "estimate, then confirm" cases red: added-by-hand row has no `[data-inferred]` (it was saved confirmed), no `#check-levels-field #check-levels`, no `#confirm-row-ID`, and the hand-edit case got `confirmed: true` for the estimate row.
- "a CV read stays an estimate even when the model says answer" passes at base by design: it guards behaviour that must not change, and claims no red evidence.
- "an inferred change to a confirmed level makes it an estimate again" passed at base in the capture above because it began from an unconfirmed row. The second commit rewrites it to start from a confirmed row (`put_profile_skill(..., confirm: true)`), after which the coach's basis-coach set leaves `confirmed: true` at base, so it is red there. Re-run by hand at base 2d1a7e14 with the new tools_test.exs: 33 of 35 passed, case "an inferred change to a confirmed level makes it an estimate again" FAILED at `assert [%{level: 4, source: :coach, confirmed: false}] = Learners.list_profile(scope)` (the row stayed confirmed).
