---
status: DONE
---
# TASK-130: Full-stack engineer · Elixir (Phoenix LiveView) as a goal template

## Metadata
- **ID**: TASK-130
- **Group**: 19
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-129
- **Delegates to**: implementer
- **Files modified**: ["priv/data/goal_templates.json", "lib/switchback/skills.ex", "lib/switchback/skills/*.ex", "lib/switchback/skills/seed.ex", "lib/switchback/learners.ex", "lib/switchback/learners/*.ex", "lib/switchback/goals.ex", "lib/switchback/goals/*.ex", "lib/switchback/coach/*.ex", "lib/switchback_web/components/goal_chooser.ex", "lib/switchback_web/live/goal_live.ex", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "test/switchback_web/live/goal_live_test.exs", "STACK_TIERS.md", "README.md", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 83, after TASK-129; the owner's request while testing, so it runs before TASK-125
- **Traces to**: the owner, 2026-12-08: the coach refused "change my whole goal to Elixir Fullstack" because Full-stack engineer lists only React, Vue, Angular and Svelte ("So the same stack we are using here is not even listed?"). Work-log D13 (role goals pick a stack); TASK-107's authored stack lists.
- **Retry count**: 0/3
- **Created at**: 2026-12-08T05:45:00Z
- **Claimed at**: 2026-12-08T11:34:04Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: fc46210b124f50e0a0482c621b863b57ebba9bad
- **Decision**: none (no work-log change)
- **UI task**: no
- **Source**: manual (the owner's request, 2026-12-08)

## Description
`priv/data/goal_templates.json` defines Full-stack engineer as base skills JavaScript 4, TypeScript 4, Node.js 4, PostgreSQL 3, REST API 3 and Git 4, plus one frontend stack (React, Vue, Angular or Svelte). The base hard-codes a Node.js backend, so the Elixir stack cannot simply join the list: the goal would ask for Node.js and Elixir both. Switchback itself is a Phoenix LiveView full-stack app, so the owner expects "Full-stack engineer · Elixir".

- **The goal.** Add "Full-stack engineer · Elixir", reachable from Goal's role and stack chooser and from the coach's goal tool, wherever the role × stack templates are offered.
  - Its skills are the Elixir stack (Elixir, OTP, Phoenix, LiveView, Ecto), plus the full-stack web layer that exists in the catalogue (for example HTML, CSS, JavaScript at a lower level, PostgreSQL, REST API, Git).
  - No Node.js and no TypeScript.
  - Only use skills that are already in the catalogue. Choose the levels in the spirit of the existing templates, and log them.
- **The mechanism.** The smallest data change that lets a role's base skills differ by stack, for example a per-stack override on the role.
  - The four existing Full-stack combinations stay exactly as they are.
  - Log the shape, and how to add Rails, Django or Laravel the same way later. Do not add those now.
- **The coach.** If its tools or prompt list the role and stack combinations, it must now see Full-stack · Elixir. No hand-written special case.
- **Owner review.** Add a line to `docs/owner-todo.md`'s existing "Stacks per role" item: the Full-stack · Elixir skills and levels to review.

## Acceptance Criteria
- [ ] Choosing Full-stack engineer offers Elixir. The goal it sets holds Phoenix and LiveView, with no Node.js or TypeScript. A test guards this at the context level, and it fails at the base.
- [ ] The four existing Full-stack combinations set the same skills as before. Repoint or keep the existing tests; no padding.
- [ ] The coach's goal tool can set Full-stack · Elixir. A test exists if the tool reads the same template list.
- [ ] The seeds still load in dev, and `mix ecto.reset` is not needed: templates are read at compile time.
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
- **Mechanism.** A role in `priv/data/goal_templates.json` may carry `skills_by_stack`: a stack slug (from its own `stacks`) to the whole base list that replaces its `skills` in that stack. `Seed.goal_templates!/0` adds `:skills_by_stack` to every template (empty map otherwise); `Seed.unresolved_template_skills/0` checks those names too. `Skills.role_in_stack/2` swaps the entry in; `get_template/2` (page and coach `set_goal`), `goal_parts/1` (Goal page grouping) and `GoalLive`'s `choose_stack` (stack-first role card, held count, rank) use it. `combine_templates/2` is unchanged.
- **Data.** Full-stack engineer's `stacks` gains `stack-elixir` last (React stays recommended). Its Elixir base: HTML 3, CSS 3, JavaScript 2, PostgreSQL 3, REST API 3, Git 4; the stack adds Elixir 4, OTP 3, Phoenix 3, LiveView 3, Ecto 3 (11 skills, no Node.js or TypeScript, all in the catalogue).
- **Unchanged combinations.** `get_template/2` and `goal_parts/1` for Full-stack · React, Vue, Angular and Svelte were printed at fc46210 and after: identical.
- **Coach.** No coach code change: `tool_specs.ex` and `tools.ex` read `Skills.role_stacks/1` and `Skills.get_template/2`.
- **Tests.** New, failing at fc46210: skills_test "Full-stack engineer · Elixir sets the Elixir stack and a web layer, with no Node.js or TypeScript"; tools_test "set_goal sets Full-stack engineer · Elixir"; goal_live_test "Elixir offers Full-stack engineer with its Elixir base, and Set my goal sets it" (also fails with only the GoalLive mapping reverted). Tightened, failing at fc46210 on the missing field: skills_test "every template skill name resolves..." (also checks `skills_by_stack` names and levels) and "every role's stacks resolve..." (each `skills_by_stack` key is on the role's `stacks`). Unchanged: learners/goal_test.exs and the rest.
- **Files.** All within Files modified; README.md, STACK_TIERS.md and the coach files are untouched.
- **Checks.** `mix precommit`: "Result: 1128 passed (17 doctests, 20 properties, 1091 tests), 69 excluded". Commit gate ok on both commits. Diff at `nazgul/reviews/TASK-130/diff.patch`.

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **Scope.** Some Files modified entries are guesses. Narrow the work to the files that build the templates, and add any exact path you need before its first write, logged.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. Never pad a test to satisfy the check.
- **Scope limit.** Only Full-stack · Elixir and the mechanism it needs.

## Commits
c964cc9ce6dfd72df6dddf5f44db36042c8f7300
e9483b5849ef4340cb5db3d58e98ac8fb5404ed0

Coordinator merge and evidence (2026-12-08):
- **Verified.** `skills_by_stack` is a whole replacement of the role's base, applied by `Skills.role_in_stack/2` in three places: `get_template/2` (which the page and the coach's set_goal share), `goal_parts/1` and GoalLive's stack-first list. `combine_templates/2` is unchanged, so the four Node-based Full-stack goals keep their skills. The coach has no special case.
- **Red run.** red-run.sh confirmed RED at fc46210 for skills_test, tools_test and goal_live_test, the three changed test files.
- **Merge.** 6c5b7bc. The suite passes 1128 on the merged branch.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fc46210b124f50e0a0482c621b863b57ebba9bad
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `fc46210b124f50e0a0482c621b863b57ebba9bad`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-08T11:42:49Z
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fc46210b124f50e0a0482c621b863b57ebba9bad
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `fc46210b124f50e0a0482c621b863b57ebba9bad`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-08T11:42:49Z
- red-run: test/switchback_web/live/goal_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: fc46210b124f50e0a0482c621b863b57ebba9bad
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `fc46210b124f50e0a0482c621b863b57ebba9bad`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 36s
  - captured-by: scripts/red-run.sh at 2026-12-08T11:42:49Z
<!-- red-run.sh:end -->
