---
status: DONE
---
# TASK-092: Skip check pure core: verdict mapping in Planning.SkipCredit, checks applied once in Planning.plan/5, two properties, Diff credit changes, restore test

## Metadata
- **ID**: TASK-092
- **Group**: 12
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-091
- **Delegates to**: none
- **Files modified**: ["lib/switchback/planning/skip_credit.ex", "lib/switchback/planning.ex", "lib/switchback/planning/gap_item.ex", "lib/switchback/planning/diff.ex", "lib/switchback/paths.ex", "lib/switchback/paths/plan_version.ex", "test/switchback/planning/skip_credit_test.exs", "test/switchback/planning/planning_property_test.exs", "test/switchback/planning/diff_test.exs", "test/switchback/paths/versions_test.exs", "test/switchback/paths_test.exs", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 51
- **Traces to**: addition section 6.3, goal 1, anti-goal "the model choosing a number"; first design section 7 (pure core, StreamData properties)
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 463fb062f693b0457132c80f1f0a9a8f0f450846
- **Decision**: none (D19 is logged by TASK-091)
- **UI task**: no

## Commits
8dd2ec9bd0177377f9aa1ae3fdc4014273499648
8660cd7949ce8f67ebfec75f1d23bee2cc4cd52a
c78a9c9
4e0e51d

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/planning/skip_credit_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 463fb062f693b0457132c80f1f0a9a8f0f450846
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/skip_credit_test.exs` in a detached worktree at `463fb062f693b0457132c80f1f0a9a8f0f450846`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 69s
  - captured-by: scripts/red-run.sh at 2026-12-07T03:34:34Z
- red-run: test/switchback/planning/diff_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 463fb062f693b0457132c80f1f0a9a8f0f450846
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/diff_test.exs` in a detached worktree at `463fb062f693b0457132c80f1f0a9a8f0f450846`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 272s
  - captured-by: scripts/red-run.sh at 2026-12-07T05:37:01Z
- red-run: test/switchback/paths_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 463fb062f693b0457132c80f1f0a9a8f0f450846
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/paths_test.exs` in a detached worktree at `463fb062f693b0457132c80f1f0a9a8f0f450846`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 43s
  - captured-by: scripts/red-run.sh at 2026-12-07T03:36:52Z
- red-run: test/switchback/paths/versions_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 463fb062f693b0457132c80f1f0a9a8f0f450846
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/paths/versions_test.exs` in a detached worktree at `463fb062f693b0457132c80f1f0a9a8f0f450846`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 346s
  - captured-by: scripts/red-run.sh at 2026-12-07T05:47:08Z
- red-run: test/switchback/planning/planning_property_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 463fb062f693b0457132c80f1f0a9a8f0f450846
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/planning/planning_property_test.exs` in a detached worktree at `463fb062f693b0457132c80f1f0a9a8f0f450846`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 244s
  - captured-by: scripts/red-run.sh at 2026-12-07T05:41:08Z
<!-- red-run.sh:end -->
Per-case hand capture (files copied into a detached scratch worktree at the Base SHA, since the runner named no case; the scratch worktree is removed):
- skip_credit_test.exs: the check/3 cases "shown adds 15 points", "not shown halves", "reason names the target", "never creates a credit", "partly keeps the percent" fail with UndefinedFunctionError (SkipCredit.check/3). "a generic credit says so" and "in the plan, a check reaches the gap item" fail on a match (no basis key, check ignored).
- planning_property_test.exs: both new properties fail on the match that the gap item's credit is "checked" (base ignores prefs.skip_checks). The first commit's version only compared hours and passed at base, so the second commit adds that assertion. Attempt 2 re-ran red-run.sh on the final file (see Merge Evidence); the generated entry above is that run.
- diff_test.exs: both credit-change cases fail with KeyError :credit_changes.
- paths_test.exs: the recorded-check case fails with KeyError :basis.
- versions_test.exs: the implementer's first version passed at base (a tighten-only check: restore uses existing atoms, and the new keys are plain map keys). Coordinator commit c78a9c9 then added "a version stored before checks existed compares equal...", which fails at base, so the file as merged is red at base. Attempt 2 re-ran red-run.sh on the final file; the generated entry above is that run.
- diff_test.exs (attempt 2, commit 4e0e51d): "clearing a check reports the way back..." now also asserts the cleared wording. Before the fix it failed with left "Ecto: skip 45% to 30% after a check", right "... after clearing its check". red-run.sh re-run on the final file: RED confirmed at 463fb06.
<!-- Filled by scripts/red-run.sh before IN_PROGRESS -> IMPLEMENTED: one entry per changed test file, each failing at base. -->

## Merge Evidence
- Coordinator commit c78a9c9: `PlanVersion.comparable/1` fills the generic defaults (basis "generic", verdict nil, check_source nil, generic_percent = percent) into credits stored before checks existed. Without it, the next load of every existing plan stored a new, empty version. A new case in versions_test.exs ("a version stored before checks existed compares equal...") was red at base. The coordinator re-ran red-run.sh for versions_test.exs and planning_property_test.exs on the final tree, and both were RED confirmed at 463fb06.
- Attempt 2, after the Group 12 review: commit 4e0e51d. `credit_changes/2` carries `to_basis`, and `describe_credit/1` reads "after clearing its check" unless the credit moved to a checked one. red-run.sh was re-run on the final diff_test.exs, planning_property_test.exs and versions_test.exs, and all three were RED confirmed at 463fb06. Merged `--no-ff` at a29f025; `mix test` passed 869, with 33 excluded. The page-level banner assertion after Clear check goes to the TASK-095 rework (path_live_test.exs is in TASK-095's scope, not this task's).

## Description
Piece B of the addition, the pure core (section 6.3). Read section 6.3 in full. Everything here is pure: no Repo, no HTTP, no clock. The only exception is the loading step in `Switchback.Paths`.

1. **Verdict mapping.** Add one new public function to `Switchback.Planning.SkipCredit`, for example `check(credit, %{verdict:, source:})`. It adjusts an existing credit and never creates one: a nil credit stays nil.
   - `:shown`: plus 15 points, capped at 90.
   - `:partly`: unchanged.
   - `:not_shown`: halved, never below 1. Pick the rounding and write it in the doc.

   The credit map keeps its source skill and gains `basis` ("generic" or "checked"), `verdict`, `check_source` (or a similar name: who reported it) and `generic_percent` (the percent before the check). An unchecked credit has `basis: "generic"`. The checked `reason` reads, for example, "Skip about 45% of Ecto: shown in a check (30% from PostgreSQL at level 3)". Add doctests. Keep the three numbers as module attributes, so a reviewer reads them in one place.
2. **Applied once.** `Planning.plan/5` reads `prefs[:skip_checks]` (`%{skill_id => %{verdict:, source:}}`). It applies them to the gap items' `skip_credit` right after `Gap.analyze/3` and before the estimates. The Gap rows, the plan, stored versions and the JSON API then all see the same credit. Update the `plan/5` doc. `Switchback.Paths.inputs/1` (paths.ex ~61-83) loads them with `Learners.list_skip_checks/1` into `prefs.skip_checks`. The level scale in `Estimate` is unchanged. A 1 percent credit rounds to no hours and still reads as checked.
3. **Versions.** `PlanVersion.restore/1` turns stored keys into existing atoms. Values stay as JSON gave them. Make sure the new keys exist as atoms, and that `verdict` is either kept as a string in the credit map or restored safely, never through `String.to_atom`. A versions test stores and restores a version whose gap item holds a checked credit, and reads `basis`, `verdict` and `generic_percent` back.
4. **Diff.** `Planning.Diff` gains `credit_changes`: a list of `%{skill_id, skill_name, from_percent, to_percent, reason}` between two versions, taken from the stored gap items. `Diff.empty?/1` counts it. The banner line text ("Ecto: skip 30% to 45% after a check") is printed by TASK-095. Here, expose the data and a small `describe` helper if that is simpler. The total hours and the finish-date shift are already in the diff.
5. **Two new StreamData properties** in `planning_property_test.exs`: a `:shown` check never raises a step's hours, and a `:not_shown` check never lowers them. Generate plans the way the existing properties do.

Follow the Standing rules in nazgul/plan.md. Pure tests `async: true`, DB tests `async: false`.

## Acceptance Criteria
- [ ] SkipCredit tests and doctests cover the three verdicts, the 90 cap, the floor of 1 and "a check never creates a credit". The two new properties pass. A Paths test shows that a recorded `:shown` check lowers the step's hours in `Paths.current/1` and that clearing the check restores the generic credit.
- [ ] A Diff test shows one credit change (skill, old and new percent, reason) between two plans that differ only by a check. A versions test restores a version holding a checked credit with its atom keys intact.
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored. Any HTTP in tests goes through `Req.Test` stubs.

## Pattern Reference
- lib/switchback/planning/skip_credit.ex:35-61, 104-120 (`best/3` and the credit map with its reason)
- lib/switchback/planning.ex:28-30 (where `Gap.analyze/3` is called; apply the checks right after it)
- lib/switchback/paths.ex:61-83 (`inputs/1`, where the other preferences are built)
- lib/switchback/planning/diff.ex:66-108 (`between/2`, `describe/2`)
- lib/switchback/paths/plan_version.ex:46-58 (`restore/1`)
- test/switchback/planning/planning_property_test.exs (generators for the existing properties)

## File Scope

**Creates**:
- none

**Modifies**:
- lib/switchback/planning/skip_credit.ex
- lib/switchback/planning.ex
- lib/switchback/planning/gap_item.ex (the credit's type only, if needed)
- lib/switchback/planning/diff.ex
- lib/switchback/paths.ex
- lib/switchback/paths/plan_version.ex
- test/switchback/planning/skip_credit_test.exs
- test/switchback/planning/planning_property_test.exs
- test/switchback/planning/diff_test.exs
- test/switchback/paths/versions_test.exs
- test/switchback/paths_test.exs
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition 6.3; goal 1; verification item 2 (hours move the right way, the banner line's data)
- **TRD Component**: Planning core (nazgul/docs/trd.md, Architecture)
- **ADR Reference**: ADR-001; work-log D8 (path as a pure function), D19

## Implementation Log

### Attempt 1
Built SkipCredit.check/3, the credit fields (basis, verdict, check_source, generic_percent), checks applied in Planning.plan/5 after Gap.analyze/3, Paths.inputs/1 loading, the PlanVersion.restore key list, Diff.credit_changes and describe_credit/1, and two properties. 827 tests pass and mix precommit passes. Judgment calls are in docs/agent-decisions.md.

## Review Results

### Attempt 1
