---
status: DONE
---
# TASK-058: Section 7 review: pure core and contexts, then fix

## Metadata
- **ID**: TASK-058
- **Group**: 10
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-057
- **Delegates to**: none
- **Files modified**: ["lib/switchback/*.ex", "lib/switchback/*/*.ex", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "test/switchback_web/*_test.exs", "test/switchback_web/*/*_test.exs", "priv/repo/migrations/*.exs", "priv/repo/migrations/20261206015601_unique_session_log_per_day.exs", "lib/switchback_web/live/progress_live.ex", "lib/switchback_web/live/path_live.ex", "lib/switchback_web/components/schedule_chart.ex", "lib/switchback_web/components/layouts.ex", "lib/switchback_web/learner_auth.ex", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 44
- **Traces to**: AC5; design 7 (idiomatic checklist, tests), 15
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: fab10b26588d9b12a24a612d141b59058d9af639
- **UI task**: no

## Commits
1fe9c9214b0e78e9fa05628c80145e4584a72d73
025452e5353a0f1c1a81260b559310d8161365e9
49820c4ce1d85b7e4210ec4b40c7db49430418f0

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/calendar_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fab10b26588d9b12a24a612d141b59058d9af639
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/calendar_test.exs test/switchback/learners/goal_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/learners_test.exs test/switchback/paths/progress_test.exs test/switchback/paths/versions_test.exs test/switchback/planning/schedule_view_test.exs test/switchback/skills_test.exs test/switchback/tiers_test.exs test/switchback_web/components/schedule_chart_test.exs` in a detached worktree at `fab10b26588d9b12a24a612d141b59058d9af639`; 10 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:02:56Z
- red-run: test/switchback/learners/goal_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fab10b26588d9b12a24a612d141b59058d9af639
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/calendar_test.exs test/switchback/learners/goal_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/learners_test.exs test/switchback/paths/progress_test.exs test/switchback/paths/versions_test.exs test/switchback/planning/schedule_view_test.exs test/switchback/skills_test.exs test/switchback/tiers_test.exs test/switchback_web/components/schedule_chart_test.exs` in a detached worktree at `fab10b26588d9b12a24a612d141b59058d9af639`; 10 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:02:56Z
- red-run: test/switchback/learners/profile_skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fab10b26588d9b12a24a612d141b59058d9af639
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/calendar_test.exs test/switchback/learners/goal_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/learners_test.exs test/switchback/paths/progress_test.exs test/switchback/paths/versions_test.exs test/switchback/planning/schedule_view_test.exs test/switchback/skills_test.exs test/switchback/tiers_test.exs test/switchback_web/components/schedule_chart_test.exs` in a detached worktree at `fab10b26588d9b12a24a612d141b59058d9af639`; 10 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:02:56Z
- red-run: test/switchback/learners_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fab10b26588d9b12a24a612d141b59058d9af639
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/calendar_test.exs test/switchback/learners/goal_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/learners_test.exs test/switchback/paths/progress_test.exs test/switchback/paths/versions_test.exs test/switchback/planning/schedule_view_test.exs test/switchback/skills_test.exs test/switchback/tiers_test.exs test/switchback_web/components/schedule_chart_test.exs` in a detached worktree at `fab10b26588d9b12a24a612d141b59058d9af639`; 10 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:02:56Z
- red-run: test/switchback/paths/progress_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fab10b26588d9b12a24a612d141b59058d9af639
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/calendar_test.exs test/switchback/learners/goal_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/learners_test.exs test/switchback/paths/progress_test.exs test/switchback/paths/versions_test.exs test/switchback/planning/schedule_view_test.exs test/switchback/skills_test.exs test/switchback/tiers_test.exs test/switchback_web/components/schedule_chart_test.exs` in a detached worktree at `fab10b26588d9b12a24a612d141b59058d9af639`; 10 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:02:56Z
- red-run: test/switchback/paths/versions_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fab10b26588d9b12a24a612d141b59058d9af639
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/calendar_test.exs test/switchback/learners/goal_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/learners_test.exs test/switchback/paths/progress_test.exs test/switchback/paths/versions_test.exs test/switchback/planning/schedule_view_test.exs test/switchback/skills_test.exs test/switchback/tiers_test.exs test/switchback_web/components/schedule_chart_test.exs` in a detached worktree at `fab10b26588d9b12a24a612d141b59058d9af639`; 10 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:02:56Z
- red-run: test/switchback/planning/schedule_view_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fab10b26588d9b12a24a612d141b59058d9af639
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/calendar_test.exs test/switchback/learners/goal_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/learners_test.exs test/switchback/paths/progress_test.exs test/switchback/paths/versions_test.exs test/switchback/planning/schedule_view_test.exs test/switchback/skills_test.exs test/switchback/tiers_test.exs test/switchback_web/components/schedule_chart_test.exs` in a detached worktree at `fab10b26588d9b12a24a612d141b59058d9af639`; 10 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:02:56Z
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fab10b26588d9b12a24a612d141b59058d9af639
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/calendar_test.exs test/switchback/learners/goal_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/learners_test.exs test/switchback/paths/progress_test.exs test/switchback/paths/versions_test.exs test/switchback/planning/schedule_view_test.exs test/switchback/skills_test.exs test/switchback/tiers_test.exs test/switchback_web/components/schedule_chart_test.exs` in a detached worktree at `fab10b26588d9b12a24a612d141b59058d9af639`; 10 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:02:56Z
- red-run: test/switchback/tiers_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fab10b26588d9b12a24a612d141b59058d9af639
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/calendar_test.exs test/switchback/learners/goal_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/learners_test.exs test/switchback/paths/progress_test.exs test/switchback/paths/versions_test.exs test/switchback/planning/schedule_view_test.exs test/switchback/skills_test.exs test/switchback/tiers_test.exs test/switchback_web/components/schedule_chart_test.exs` in a detached worktree at `fab10b26588d9b12a24a612d141b59058d9af639`; 10 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:02:56Z
- red-run: test/switchback_web/components/schedule_chart_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fab10b26588d9b12a24a612d141b59058d9af639
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/calendar_test.exs test/switchback/learners/goal_test.exs test/switchback/learners/profile_skills_test.exs test/switchback/learners_test.exs test/switchback/paths/progress_test.exs test/switchback/paths/versions_test.exs test/switchback/planning/schedule_view_test.exs test/switchback/skills_test.exs test/switchback/tiers_test.exs test/switchback_web/components/schedule_chart_test.exs` in a detached worktree at `fab10b26588d9b12a24a612d141b59058d9af639`; 10 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:02:56Z
- red-run: test/switchback_web/learner_auth_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fab10b26588d9b12a24a612d141b59058d9af639
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/learner_auth_test.exs` in a detached worktree at `fab10b26588d9b12a24a612d141b59058d9af639`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 17s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:09:13Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Judge-style review of `lib/switchback/` (contexts, Planning, Intake, Tiers, GitHub) against design 7's idiomatic checklist and test list: contexts as the only public API, pure core with structs, @enforce_keys, typespecs, docs and doctests, pattern matching and `with`, changesets, bang functions only where failure is a bug, no `String.to_atom` on input, no dead or commented-out code, both StreamData properties present. Write the findings in the Implementation Log, then fix them; other files under lib/switchback/ may be touched and are listed there.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

Carried in from the Group 4 round-1 review (coordinator, 2026-12-05). Fix each item or justify leaving it:
- **Unscoped public API:** `Skills.get_skill!/1` (skills.ex:13) is public and unscoped, and `Learners.get_learner/1` takes a bare id. Check each caller against rule 4.
- **Untested validation:** `Learners.set_order`'s validation has no direct test.
- **Paths:** `Paths.store_version` should use `mode: :immediate`. Limit the `versions/1` query, and batch the Repo calls in the goal writes.
- **Estimate:** add `@enforce_keys` to `Estimate`, and tidy its duplicated helpers.

Carried in from the Group 5 round-1 review (coordinator, 2026-12-05):
- **Real bug:** make `Paths.record_session/2` idempotent per skill per day, because a double click inserts two rows. TASK-059 adds `phx-disable-with` on the button.
- **Previous visit:** `previous_visit` keeps only the date, so the since-last-visit diff compares against midnight. Keep the time too, and bring back one nil-contract test for `since_last_visit`.
- **Changesets:** `SessionLog` and `PlanVersion` have none.
- **Loading:** `recent_versions/1` loads the full history, and the plan is rebuilt about three times per page load.

Carried in from the Group 5 round-2 review (coordinator, 2026-12-05):
- **Real bug:** `StudyDays.next_session/2` loops forever on an empty weekdays list (architect, code and frontend all flagged it). Refuse an empty weekdays list where it is set, guard the function, and add one test.
- **Shared guard:** `StudyDays.strip/3` and `week_sum/3` repeat the on-or-after-first-session guard. Extract it.
- **Logic left in ProgressLive:** it still derives remaining sessions (`confirm_text`, about line 370) and `max(target, held)` (about line 62). Move both into `Paths` or `Skills`.

Carried in from the Group 6 round-1 review (coordinator, 2026-12-05):
- Layout duplicates the planner's helper-pick rule. Check what is left after TASK-047, which made Layout read the stored credit.
- `list_profile` preloads `:skill`, but Layout never reads it.

Carried in from the Group 6 round-2 review (coordinator, 2026-12-05):
- **ScheduleView:**
  - `ScheduleView.build/2` returns a bare map. Make it a struct with `@enforce_keys`, and drop the unused `@type span`.
  - The aria sentence and summary copy are built in `schedule_view.ex` (about lines 117-161). Move them into the component, or record the split as deliberate in docs/agent-decisions.md.
- **schedule_chart.ex:** the `freed/5` parameter at about line 324 shadows its function name.

Carried in from the Group 9 round 1 and round 2 reviews (coordinator, 2026-12-06):
- The `held_level < target_level` rule still lives in `Paths.current_step/1` (`paths.ex:599`) and `Planning.Layout` (`layout.ex:63`). Use `Paths.path_steps/1` or a shared predicate.
- The "Learn " prefix is stripped in both `layouts.ex:476` and `tiers.ex:79`. Expose one function.
- `store_version` skips its broadcast inside any transaction (`paths.ex:205`). Pass an explicit option instead.
- `store_or_retry` retries inside a tainted outer transaction (`paths.ex:577-578`).
- `store_if_changed`'s pair pipeline reads worse than a `case` (`paths.ex:562`, `596-597`).
- `Calendar.take/3` could loop forever on invalid UTF-8.
- `Paths.versions/1` is unbounded.
- `year_mark/2` returns an integer in one clause and a string in another.

Carried in from TASK-057 part 1 (coordinator, 2026-12-06): `SwitchbackWeb.Layouts.stage_facts/1` loads the whole profile (`Learners.list_profile/1`) and a version list to answer two yes-or-no questions, on every page load. Add context-level `exists?` queries, for example `Learners.has_profile?/1` and `Paths.has_path?/1`, and use them there.

Carried in from the impeccable critique (TASK-057, 2026-12-06): `Tiers.distance_to_stack/2` returns nil for a bare language name such as "TypeScript". The Tiers row is "TypeScript (Node.js)". Imports map the name through `Intake.Evidence`, but any other writer of `home_stack` loses the distance meter and the plan's distance factor. Normalise bare names in Tiers (or reject them where `home_stack` is set), with a doctest.

## Acceptance Criteria
- [ ] Findings list in the Implementation Log, each fixed or justified
- [ ] `mix credo --strict` and `mix compile --warnings-as-errors` clean
- [ ] Both StreamData properties and the seed checks pass

## Pattern Reference
- design 7 'Idiomatic checklist'
- nazgul/context/style-conventions.md

## File Scope

**Creates**:
- none

**Modifies**:
- lib/switchback/planning.ex
- lib/switchback/paths.ex
- lib/switchback/learners.ex
- lib/switchback/skills.ex

## Traceability
- **PRD Acceptance Criteria**: AC5; design 7 (idiomatic checklist, tests), 15
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

Pass 1 (carried items). Files added to scope: priv/repo/migrations/20261206015601_unique_session_log_per_day.exs (new). Blocked: lib/switchback_web/learner_auth.ex (existing, outside scope).

| Item | Result |
|---|---|
| StudyDays.next_session endless loop | Fixed: `[_ \| _]` guard; test; Paths.preview ignores an empty weekdays list. set_time_budget empty-list test not added: the budget changeset test already covers it |
| record_session idempotent | Fixed: migration (dedupe + unique index), changeset, on_conflict nothing; test |
| Calendar.take/3 loop | Fixed: String.replace_invalid before folding; catch-all only for ""; test |
| store_or_retry inside a transaction | Fixed: retry removed; compare-and-insert in one immediate transaction; explicit broadcast option; test of the option |
| previous_visit keeps time + nil contract | nil-contract test added. Time: BLOCKED by scope guard (learner_auth.ex); one-line fix and test in the report |
| get_skill! | Removed; test uses get_by_name |
| get_learner callers | refresh_learner/1 added; paths, path_live, coach tools use it; get_learner kept for auth |
| SessionLog / PlanVersion changesets | Fixed, with tests |
| Estimate @enforce_keys + helpers | Fixed: all keys enforced, one build/1 for both paths; test constructors updated |
| ScheduleView struct, unused span type | Fixed |
| aria and summary copy | Justified: deliberate split, in docs/agent-decisions.md |
| freed/5 shadow | Fixed: freed_marker/5 |
| year_mark returns one type | Fixed: string |
| ProgressLive remaining / max(target, held) | Moved to Paths.progress (remaining, level_after) |
| StudyDays shared guard | Fixed: since_first?/2 |
| Layout helper-pick rule | Already done (TASK-047: Layout reads the stored credit) |
| list_profile preload | Justified: api_json and coach read_overview read row.skill |
| held_level < target_level in two places | Fixed: Step.open?/1 in Layout, path_steps, current_step |
| "Learn " prefix | Fixed: Tiers.target_name/1 used by Tiers and layouts.ex |
| Bare names in Tiers | Fixed: compile-time aliases from the table, doctest and test |
| has_profile? / has_path? | Added, used by stage_facts; tests |
| versions/1 bounded | versions/2 with :limit (default 100); path_change_since reads two rows |
| recent_versions limited | Already limited; versions now shares it |
| fewer plan rebuilds | progress reuses its plan for session state; sync skips the baseline build when nothing is logged |
| store_version immediate + broadcast option | Fixed |
| store_if_changed as case | Fixed |
| goal writes batched | Fixed: one held-levels query and one insert_all. resolve_rows still checks visibility per row (justified: small, validated) |
| set_order validation test | Added |

Pass 2. Files added to scope: none beyond learner_auth.ex (coordinator).

previous_visit: `remember_previous_visit` stores `DateTime.to_iso8601/1`; `with_previous_visit` parses a DateTime first and falls back to a bare date (midnight UTC) for old cookies. `since_last_visit` then reads the stored time (`path_change_since` compares `inserted_at <= seen`). Tests: time of day kept through the cookie; old bare-date cookie.

Pass 2 findings (design 7 sweep of lib/switchback/):

| file:line | Rule | Result |
|---|---|---|
| learners.ex (all public fns, 20) | typespecs on public functions | Fixed: @spec added, with `learner_result`/`profile_result` types |
| skills.ex:13,17,119,122 | typespecs | Fixed: @spec added |
| goal.ex, goal_skill.ex, profile_skill.ex, skill.ex | schemas expose `t()` | Fixed: `@type t` added |
| learners/scope.ex:6 | `@enforce_keys` for required fields | Fixed: `@enforce_keys [:learner]`, type no longer nil; `for_learner/1` spec |
| intake/signals.ex:103 | `with` over nested case | Fixed: `parse_date/1` uses `with`; covered by existing signals tests |
| intake/cv.ex:24 | `@doc` on public function | Fixed |
| planning/diff.ex:12 | `@enforce_keys` | Justified: every field has a default; a Diff is built empty and filled |
| seed.ex (kit_skills!, goal_templates!, overlay!, run!) | bang only where failure is a bug | Justified: seed data read at compile/seed time; failure is a bug |
| paths/plan_version.ex:59, coach/tools.ex:483 | no `String.to_atom` on input | Justified: `String.to_existing_atom` on stored snapshot keys and a fixed option list, not free input |
| learners.ex `set_order_preferences`, paths.ex `session_state`, `store_version`, signals.ex `table_skills` | no unused public functions | Justified: called only by tests as narrow contracts or a seed-integrity check (docs/agent-decisions.md) |
| seed.ex `unresolved_template_skills` | same | Justified: seed integrity test |
| whole tree | commented-out code | None (only an error_json.ex template comment, generator) |
| whole tree | contexts scoped by `%Scope{}` | Clean: only `get_learner/1` (auth) and `Skills.get_by_name/1`, `search/2`, templates (shared kit data) take no scope; justified, shared read-only data |
| test/ | both StreamData properties | Present: planner_property_test (3 properties), planning_property_test, layout_test (18 properties in all) |

Migration 20261206015601: `up` deletes duplicates keeping the lowest id, then adds the unique index; `down` drops the index (deleted duplicates are not restored, acceptable). Rolled back and re-migrated on the test DB cleanly. SQLite caveats (design 12): it uses only DELETE and CREATE UNIQUE INDEX (no ALTER TABLE), the three columns are NOT NULL (SQLite unique indexes treat NULLs as distinct), `on` is quoted, and no JSON or case-sensitive comparisons are involved. Clean.

mix precommit twice: 732 passed (15 doctests, 18 properties, 699 tests), credo no issues, warnings-as-errors clean.

## Review Results

### Attempt 1
