---
status: DONE
---
# TASK-123: Skills owns the visibility rule; two N+1 loops removed; public single-row fetches (panel J-7: D-2, D-3, D-24)

## Metadata
- **ID**: TASK-123
- **Group**: 19
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-122
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback/learners.ex", "lib/switchback/skills.ex", "lib/switchback/paths.ex", "lib/switchback/paths/*.ex", "lib/switchback_web/live/*.ex", "lib/switchback_web/components/*.ex", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "test/switchback_web/*/*_test.exs", "docs/agent-decisions.md"]
- **Wave**: 77, after TASK-122
- **Traces to**: `docs/quality/joint-signoff.md` J-7; `docs/quality/review-domain.md` D-2, D-3, D-24
- **Retry count**: 0/3
- **Created at**: 2026-12-07T18:47:25Z
- **Claimed at**: 2026-12-08T02:54:15Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: fae9988c0529a9a832bbec78712c19231c5b4c8c
- **Decision**: none (no work-log change)
- **UI task**: no
- **Source**: manual (the code-quality panel's joint sign-off, docs/quality/joint-signoff.md; the owner said "Go" on 2026-12-07)

## Description
- `Skills.visible?/2` and `Skills.visible_ids/2` replace the four copies of the skill-visibility rule (`learners.ex:219-225, 341-344, 476-481, 536-543, 615-627`; `skills.ex:19-23, 151-154`).
- Remove the two N+1 loops with one query each.
- Make `fetch_profile_skill/2` public and add `fetch_goal_skill/2`. Web callers switch to them.

## Acceptance Criteria
- [ ] The visibility rule exists once.
- [ ] The two loops each run one query. A test that counts queries, or asserts on the result for several skills, guards this.
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
- **Visibility rule (D-3).** The rule (a catalogue skill with no `learner_id`, or the scope's own custom skill) was confirmed in code. It now lives once, in `Skills.visible_skills/1`. `Skills.visible?/2` and `Skills.visible_ids/2` (a `MapSet`, non-integers dropped) are built on it.
  - Removed from learners.ex: `skill_visible?/2`, `visible_skill_ids/2` and `visible_count/2`, plus the `Skills.Skill` alias.
  - skills.ex: `add_prerequisites` uses `visible_ids/2` and no longer loads every visible id.
  - lib/switchback/paths/*.ex holds no copy. `Paths.Sessions` already called `Skills.fetch_skill/2`.
- **N+1 loops (D-2).** Both loops now run one query each.
  - `template_goal` makes one `Skills.by_names/1` call instead of `get_by_name/1` per template skill.
  - `resolve_rows` makes one `Skills.visible_ids/2` call instead of one `Repo.exists?` per row.
  - Learners now passes the scope through `set_goal`, `replace_goal`, `resolve_rows` and `valid_order?`.
- **Single-row fetches (D-24).** Both return `{:ok, row} | {:error, :not_found}` with `:skill` preloaded.
  - `Learners.fetch_profile_skill/2` is now public. `remove`, `confirm` and `revert` still use it.
  - `Learners.fetch_goal_skill/2` is new. It joins the goal on `learner_id` and leaves out soft-removed rows.
  - Web callers switched:
    - profile_live: `remove`, `held_row/2` and `held?/2`;
    - goal_live: `apply_level` and `remove`;
    - gap_live: `remove`;
    - progress_live: `complete_step`'s undo snapshot.
- **Tests.** There are 5 new tests in 3 files, and no file was added to scope.
  - test/switchback/learners/goal_test.exs:
    - "set_goal reads the skills table a fixed number of times a manual goal checks all its skills' visibility in one query";
    - "... a template goal finds its skills by name in one query and checks them in one";
    - "fetch_goal_skill/2 finds the scope's own live row with its skill, and nothing else".
  - test/switchback/learners/profile_skills_test.exs: "fetch_profile_skill/2 returns the scope's own row with its skill, not another's".
  - test/switchback/skills_test.exs: "learner-scoped skills visible_ids/2 keeps shared skills and the learner's own custom ones, never another's".
- **Red run by hand at the base.** The base fae9988 was exported with `git archive` to the scratchpad, with deps symlinked and the three test files copied in. The run gave 56/61 passed, and exactly the 5 new tests failed:
  - manual goal: `assert reads == 1` failed with left 5;
  - template goal: `assert reads == 2` failed with left 9;
  - fetch_goal_skill: `UndefinedFunctionError` for `Learners.fetch_goal_skill/2`;
  - fetch_profile_skill: `UndefinedFunctionError` (undefined or private) for `Learners.fetch_profile_skill/2`;
  - visible_ids: `UndefinedFunctionError` for `Skills.visible_ids/2`.
- **Checks.** `mix precommit` in the task worktree printed `Result: 1117 passed (17 doctests, 20 properties, 1080 tests), 66 excluded`. That is 1112 plus 5. Credo found no issues.
- **Decisions.** Ten entries are logged under "TASK-123" in docs/agent-decisions.md.

## Commits
c312068c9e10b7aebbd467d8d2ee440b5ba61aba
fd26e0e2f34dd09e4f9115f2d1c814bf380dc2e3

Coordinator merge and evidence (2026-12-08):
- **Verified.** The visibility rule lives once, in `Skills.visible_skills/1`. Progress's undo snapshot maps `{:error, :not_found}` to nil, as before.
- **Red run.** red-run.sh confirmed all three changed test files RED at fae9988.
- **Merge.** fd26e0e. The suite passes 1117 on the merged branch.

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. A file that only tightens existing checks uses the full base pass as its evidence, with the one-move gate switch, logged. Never pad a test to satisfy the check.
- **Scope.** Do only what the panel agreed. The over-engineering traps in `docs/quality/joint-signoff.md` stay out: no `Coach.Client` behaviour, no Mox, no Boundary, no blanket `@spec` on `defp`.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/learners/goal_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fae9988c0529a9a832bbec78712c19231c5b4c8c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `fae9988c0529a9a832bbec78712c19231c5b4c8c`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 39s
  - captured-by: scripts/red-run.sh at 2026-12-08T03:05:17Z
- red-run: test/switchback/learners/profile_skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fae9988c0529a9a832bbec78712c19231c5b4c8c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `fae9988c0529a9a832bbec78712c19231c5b4c8c`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 39s
  - captured-by: scripts/red-run.sh at 2026-12-08T03:05:17Z
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fae9988c0529a9a832bbec78712c19231c5b4c8c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `fae9988c0529a9a832bbec78712c19231c5b4c8c`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 39s
  - captured-by: scripts/red-run.sh at 2026-12-08T03:05:17Z
<!-- red-run.sh:end -->
