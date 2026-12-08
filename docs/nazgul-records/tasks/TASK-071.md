---
status: DONE
---
# TASK-071: Role + stack goals (owner decision 2026-12-06): a role template combined with a stack template, e.g. "Backend engineer · Elixir"

## Metadata
- **ID**: TASK-071
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: none
- **Files modified**: ["lib/switchback/skills.ex", "lib/switchback/learners.ex", "lib/switchback/coach/tools.ex", "lib/switchback_web/live/goal_live.ex", "lib/switchback_web/components/*.ex", "test/switchback/*_test.exs", "test/switchback/coach/*_test.exs", "test/switchback_web/live/goal_live_test.exs", "README.md", "docs/agent-decisions.md", ".worklog/README.md"]
- **Traces to**: owner decision 2026-12-06; design 4 (role templates), deviation logged
- **Retry count**: 0/3
- **Created at**: 2026-12-06T12:43:36Z
- **Source**: manual (via /nazgul:task add)
- **Base SHA**: 41f2d5bd18211ad276a5074257ec7511b2ae7b2f

## Description
Role + stack goals (owner decision 2026-12-06): on Goal, a role template is combined with a stack template, e.g. 'Backend engineer · Elixir' = the role's shared skills plus the chosen stack template's skills, de-duplicated, highest target level wins. Reuse priv/data/goal_templates.json roles and stacks; no new skill data. The template chooser offers the stack after a role (or 'any stack' keeps today's generic role). Coach set_goal tool accepts the same role+stack choice. Goal title names both. Distance badge and gap work unchanged. Tests: the combined skill set (domain rule), the chooser flow on Goal (user outcome), the coach tool path. Log the design deviation (design 4 says role templates) in docs/agent-decisions.md and the work log if it is a decision. Files: lib/switchback/skills.ex, lib/switchback/learners.ex, lib/switchback/coach/tools.ex, lib/switchback_web/live/goal_live.ex, lib/switchback_web/components/*.ex, test/switchback/*_test.exs, test/switchback/coach/*_test.exs, test/switchback_web/live/goal_live_test.exs, README.md, docs/agent-decisions.md, .worklog/README.md

## Acceptance Criteria
- [ ] A role + stack goal's skills are the role's skills plus the stack template's skills, de-duplicated; where both name a skill, the higher target level wins.
- [ ] Only `priv/data/goal_templates.json` (`roles`, `stacks`) is used; no new skill data.
- [ ] On Goal, choosing a role then offers a stack; "any stack" keeps today's generic role goal unchanged.
- [ ] The goal title names both, e.g. "Backend engineer · Elixir".
- [ ] The coach `set_goal` tool accepts the same role + stack choice, scoped by `%Scope{}` (learner never from model input).
- [ ] Distance badge and gap analysis behave as before on the combined skill set.
- [ ] Tests, meaningful only (Standing rule 13): the combined skill set (domain rule), the chooser flow on Goal (user outcome, selected by element id), the coach tool path. Red-run evidence captured.
- [ ] The deviation from design 4 (role templates only) is logged in `docs/agent-decisions.md` (call, why, how to reverse); if it is a decision, a work-log entry `D13` in `.worklog/README.md` and `Decision: D13` on the commit's last line.
- [ ] README updated where it describes goal templates. `mix precommit` passes.

## Implementation Notes
- **What changed:**
  - `Skills.combine_templates/2` (pure): union of role and stack skills, once each, higher level wins; title `"<role> · <stack without Learn >"`, kind `:role`, slug `role+stack`, `target_stack` = the stack template's name. `Skills.get_template/2` returns it only for a real role slug plus a real stack slug, else nil.
  - `Learners.set_goal/2` takes `%{template: role, stack: stack}`; template goals share one `template_goal/2`. The goal stores `role+stack` as `template_key` and the stack name as `target_stack`, so the distance badge and planner treat it as a stack goal (badge shows on Goal).
  - Coach `set_goal`: new nullable `stack` property; the `template` description now lists the role and stack slugs (the coach had no other way to learn them). An unknown stack returns "unknown stack template; stacks are: ..." and changes nothing. Learner only from the scope, as before.
  - Goal: picking a role opens `#stack-step` (`#stack-choice-any` plus `#stack-choice-<slug>` per stack, labelled without "Learn "). No goal yet: the pick sets it. Behind a saved goal: the pick waits in the existing Replace goal / Keep my goal confirm. Plain stack templates stay pickable on their own. A `role+stack` goal marks its role button as chosen. Lead copy says "Pick a role and its stack, or a new stack, ...".
  - D13 in `.worklog/README.md` (191 lines); entry in `docs/agent-decisions.md`. README does not describe goal templates, so it is unchanged.
- **Tests (meaningful only):** skills_test, the combine rule with both directions of the max-level rule plus `get_template/2` refusing an unknown stack or a stack as the role (domain rule); tools_test, set_goal with role + stack, and an unknown stack refused with the old goal kept (coach path, failure); goal_live_test, a role with Any stack keeps the generic role goal, a role with a stack saves one goal with both skill sets and the stack's distance badge, and behind a saved goal a role + stack waits for Replace goal. The other Goal tests now go through the stack step via a `pick_role/3` helper.
- **Red-run:** all three changed test files RED at base 41f2d5b (block below, captured by red-run.sh).
- **Counts:** full suite 735 passed (16 doctests, 18 properties, 701 tests); `mix precommit` clean (credo no issues).

Planner note: the 16 stack templates are named "Learn Elixir", "Learn C# (.NET)" and so on; the combined title drops the "Learn " prefix ("Backend engineer · Elixir"). The next free work-log number is D13 (D12 is the look redesign).

## Commits
376e03d104105d5e5ee0fc0bf35a9572d1aee15c

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 41f2d5bd18211ad276a5074257ec7511b2ae7b2f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills_test.exs` in a detached worktree at `41f2d5bd18211ad276a5074257ec7511b2ae7b2f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 21s
  - captured-by: scripts/red-run.sh at 2026-12-06T12:51:01Z
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 41f2d5bd18211ad276a5074257ec7511b2ae7b2f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs` in a detached worktree at `41f2d5bd18211ad276a5074257ec7511b2ae7b2f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-06T12:51:08Z
- red-run: test/switchback_web/live/goal_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 41f2d5bd18211ad276a5074257ec7511b2ae7b2f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/goal_live_test.exs` in a detached worktree at `41f2d5bd18211ad276a5074257ec7511b2ae7b2f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 8s
  - captured-by: scripts/red-run.sh at 2026-12-06T12:51:16Z
<!-- red-run.sh:end -->

