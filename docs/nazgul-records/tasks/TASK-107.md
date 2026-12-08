---
status: DONE
---
# TASK-107: Goal stacks per role and the coach asks for the stack (critique F11, F12)

## Metadata
- **ID**: TASK-107
- **Group**: 17
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: none
- **Delegates to**: none
- **Files modified**: ["priv/data/goal_templates.json", "priv/data/skill_overlay.json", "lib/switchback/skills/seed.ex", "lib/switchback/skills.ex", "lib/switchback_web/components/goal_components.ex", "lib/switchback_web/live/goal_live.ex", "lib/switchback/coach/prompt.ex", "lib/switchback/coach/tool_specs.ex", "lib/switchback/coach/tools.ex", "DESIGN.md", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md", "test/switchback/skills_test.exs", "test/switchback/skills/*_test.exs", "test/switchback/learners/goal_test.exs", "test/switchback/coach/*_test.exs", "test/switchback_web/live/goal_live_test.exs", "test/e2e/goal_picker_test.exs"]
- **Wave**: 66
- **Traces to**: owner critique 2026-12-07 (`.impeccable/critique/2026-12-07T12-54-43Z__lib-switchback-web.md`) F11 and F12, both P1; work log D13 ("Role goals pick a stack"); D5 (authored overlay figures)
- **Retry count**: 0/3
- **Created at**: 2026-12-07T13:06:29Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 1895e4407456e6295dc4b0f81ead16bd5ec392d8
- **Decision**: D13, revised in place (no new D number). The commit that carries it out ends with `Decision: D13`.
- **UI task**: yes (the Goal page's stack step; DESIGN.md "Clean and readable"; standing rules 10 and 12)
- **Source**: manual (via /nazgul:task add)

## Description
Goal stacks per role, and the coach asks for the stack (critique F11, F12).

- Add frontend framework stack templates (React, Vue, Angular, Svelte) to `priv/data/goal_templates.json`.
- Take React.js out of the frontend-engineer role and out of the fullstack-engineer role.
- The Goal page's stack step shows only the stacks that fit the chosen role:
  - the recommended stack first;
  - the role's other stacks behind "Other stacks";
  - "Any stack" as a quiet option that states its consequence.
- The coach prompt (`lib/switchback/coach/prompt.ex`) and the `set_goal` tool spec (`lib/switchback/coach/tool_specs.ex`) make the coach ask which stack before it calls `set_goal` for a role:
  - it asks with `offer_replies`, listing the role's stacks plus "No preference";
  - it never chooses "any stack" unasked.
- Every skill the new stacks need must exist in the catalogue.
- Tests use `Req.Test` stubs. No live runs.

Facts at base 1895e44:
- **Templates.** `priv/data/goal_templates.json` has 8 roles and 16 stack templates, all of them languages. There is no framework stack. `frontend-engineer` holds React.js at level 4 and `fullstack-engineer` holds it at level 3. Roles carry no list of the stacks that fit them.
- **Goal page.** The stack step is in `lib/switchback_web/components/goal_components.ex`, lines 278 to 311. It offers "Any stack" first, then all 16 stacks.
  - `pick_template` in `goal_live.ex` focuses `#stack-choice-any` (line 60).
  - `pick_stack` combines any role with any stack through `Skills.get_template/2` (`skills.ex`, lines 164 to 173).
- **Coach.** The prompt says nothing about stacks, so the model can set a role goal without asking.
  - In `set_goal`, `stack` is described as "null for any stack" (`tool_specs.ex`, lines 48 to 53).
  - `Tools.goal_attrs/1` (`tools.ex`, lines 393 to 407) saves the plain role when `stack` is null.
- **Reply limit.** `@max_replies` is 4 (`tools.ex`, line 26), and DESIGN.md line 628 says "Up to four default buttons". The four framework stacks plus "No preference" make five.
- **Catalogue.** The kit `skills.json` plus `priv/data/skill_overlay.json` hold React.js, Vue.js, Angular, Next.js and Vite. They hold no Svelte.
  - In the kit, React.js and Vue.js have JavaScript as parent.
  - In the overlay, React.js and Vue.js require JavaScript (hard), and Angular recommends TypeScript.
  - The overlay has transfers between React.js, Vue.js and Angular.
- **Tier test.** `test/switchback/skills_test.exs`, lines 46 to 62, asserts that the stack templates' first skills equal the 16 tier-table stacks exactly.
  - Framework stacks are not in `STACK_TIERS.md`, a kit file that stays as it is.
  - Their distance is therefore unknown: no distance badge, and a factor of 1.0.
- **Tests on the old rule:**
  - `goal_live_test.exs` line 135 picks frontend-engineer with stack-elixir, which will no longer fit.
  - `test/e2e/goal_picker_test.exs` (E11) picks backend-engineer, expects focus on `#stack-choice-any`, then presses `#stack-choice-stack-elixir`.
  - `tools_test.exs` lines 253 to 256 set the first template, a role, with no stack.
- **Seeds.** `mix dev` (`phx.server ... priv/repo/seeds.exs`) and `mix ecto.setup` run the seeds. `Seed.run!` is idempotent, so restarting the dev server adds Svelte to the owner's database.
- **Line budgets.** `tools.ex` is 554 lines and must stay at 595 or fewer (addition section 5). `goal_live.ex` is 362 lines and must stay under about 500.

Decided at planning. The implementer records each call in `docs/agent-decisions.md`, with its reason and how to reverse it:
1. **One source for fit.** Each role in `goal_templates.json` gets an ordered `stacks` list of stack slugs, and the first is the recommended one. `Seed` reads the list and `Skills` exposes it, for example `role_stacks/1` returning the stack templates in order. The page, the tool spec and the tool's errors all read it.
2. **Only listed stacks combine.** `Skills.get_template(role, stack)` returns nil for a stack that is not on the role's list. The page and the coach then refuse the same way.
3. **Four framework stacks.** Each is led by its framework:
   - `stack-react` "Learn React": React.js 4, Next.js 3;
   - `stack-vue` "Learn Vue": Vue.js 4, Vite 3;
   - `stack-angular` "Learn Angular": Angular 4, TypeScript 4;
   - `stack-svelte` "Learn Svelte": Svelte 4, Vite 3.

   Svelte joins the overlay's `added` list: kind framework, parent JavaScript, base hours in line with Vue.js. It gets a hard prerequisite on JavaScript and transfers from React.js and Vue.js. The levels and hours are authored figures, as in D5. Change them only with a logged reason.
4. **React.js leaves both frontend-engineer and fullstack-engineer.** Full-stack picks its UI framework the same way, and Node.js stays in that role as the server side. Both roles list stack-react, stack-vue, stack-angular and stack-svelte, with React first.
5. **The other roles' lists.** Proposed, recommended first. Change them only with a logged reason.
   - backend-engineer: stack-typescript, stack-python, stack-java, stack-go, stack-csharp, stack-elixir, stack-ruby, stack-php, stack-kotlin, stack-javascript, stack-scala, stack-rust, stack-clojure
   - devops-engineer: stack-go, stack-python
   - data-engineer: stack-python, stack-scala, stack-java
   - ml-engineer: stack-python
   - qa-automation-engineer: stack-typescript, stack-python, stack-java, stack-javascript
   - mobile-developer: stack-dart, stack-kotlin, stack-swift

   C / C++ fits no role, so it stays a new-stack goal only. No other role's skill list changes.
6. **The coach names the stack.** For a role template, `set_goal`'s `stack` is either a slug from the role's list or `any`. The model sends `any` only after the learner chose "No preference".
   - A null or empty stack for a role returns an error and saves nothing. The error names the role's stacks and tells the model to ask with `offer_replies`.
   - Stack templates, project templates and manual goals keep `stack` null, as now.
   - The page's own "Any stack" button stays an explicit click.
7. **Five replies.** `@max_replies` goes from 4 to 5, and DESIGN.md's "Up to four default buttons" becomes "Up to five". The coach can then offer four stacks plus "No preference".
   - For a role with more than four stacks, the coach offers the first four, recommended first, plus "No preference".
   - The learner can type any other stack.

## Acceptance Criteria
- [ ] **Templates.** `goal_templates.json` holds the four framework stacks.
  - React.js is in neither the frontend-engineer nor the fullstack-engineer role.
  - Every role has a non-empty, ordered `stacks` list of existing stack slugs, recommended first.
- [ ] **Catalogue.** `Seed.unresolved_template_skills()` is `[]`, and Svelte is included in what resolves.
  - The tier test (`skills_test.exs`, lines 46 to 62) now checks what its name says: every tier-table stack has a template. Framework stacks may exist beyond those.
  - `STACK_TIERS.md` is unchanged.
- [ ] **Goal page stack step.** After a role is picked:
  - the recommended stack is the first, default-styled choice;
  - the role's other stacks sit behind an "Other stacks" toggle with `aria-expanded` and `aria-controls`, hidden by default;
  - "Any stack" is a quiet option whose text states its consequence: the role's skills only, with no language or framework added;
  - stacks that are not on the role's list are not offered;
  - focus moves to the recommended stack's button.

  It follows DESIGN.md "Clean and readable" (standing rule 12), and any UX-n items it builds are cited.
- [ ] **Unfit stack on the page.** A `pick_stack` event naming a stack that is not on the role's list gets the existing "That stack could not be used." error, and nothing is saved.
- [ ] **Coach prompt and spec.** The `set_goal` spec and the tool's errors name each role's stacks. They are built from the data, never typed by hand. The prompt tells the coach:
  - before `set_goal` with a role, ask which stack, with `offer_replies` listing the role's stacks (recommended first, at most four) plus "No preference";
  - send `stack` `any` only after the learner chose "No preference";
  - never pick a stack the learner did not choose.
- [ ] **`Tools.dispatch` behaviour.**
  - A role with a null stack returns an error and leaves the old goal unchanged.
  - A role with a stack that is not on its list returns an error naming the role's stacks.
  - A role with a listed stack saves the combined goal, as before.
  - A role with `any` saves the plain role.
  - `offer_replies` accepts five replies and refuses six.
- [ ] **Tests.** Under standing rule 13: one test per behaviour, and no test of copy or CSS classes. HTTP only through `Req.Test` stubs. No `test/live` change and no live run. Cover:
  - a data rule: every role's stacks resolve to stack templates, and "Frontend engineer · React" holds React.js once, at level 4;
  - the stack step: it offers only the role's stacks, the recommended one first and the rest behind "Other stacks" (a LiveView test, selected by ids);
  - an unfit stack is refused, by `Skills.get_template/2` and by the page event;
  - the `Tools` rules in the bullet above.

  Update the tests that encode the old rule: `goal_live_test.exs` line 135, `tools_test.exs` lines 253 to 256, and E11's focus target and stack path in `test/e2e/goal_picker_test.exs`. These count as rule changes, not padding.
- [ ] **Work log.** D13's Choice is updated in place, with no new line beyond the field. It now says:
  - each role has its own stacks, with a recommended one;
  - frontend and full-stack get framework stacks;
  - the coach asks for the stack before `set_goal`, and sends `any` only on "No preference".

  `.worklog/README.md` stays under 200 lines (196 now). The commit that carries this out ends with `Decision: D13` on the last line, after the co-author line.
- [ ] **Owner list.** `docs/owner-todo.md` gets one line: review the authored stack lists, each role's recommended stack and the Svelte figures (as in D5), and restart `mix dev` so the seeds add Svelte.
- [ ] **Checks.**
  - `mix precommit` passes.
  - `mix test --only e2e test/e2e/goal_picker_test.exs` passes.
  - `tools.ex` is 595 lines or fewer, and `goal_live.ex` stays under about 500.
  - Comments are one line, and only where the why is not obvious.
- [ ] **Commits.** In the repo's style, with pushes held until the owner has tested locally.

## Implementation Notes
_To be filled by implementer._

## Commits
67a74410a02119827f3058fff4c4d41f076c567c

## Merge Evidence
- Merged `--no-ff` at 84dce59. The merged tree differs from the task's tree (67a7441) only by `.impeccable/surfaces/lib-switchback-web.md` (41eaf51, the surface brief). So the worktree's results stand: `mix precommit` gave 964 passed (17 doctests, 20 properties, 927 tests) with 50 excluded, and `mix test --only e2e` passed all 26 journeys.
- The coordinator checked that every changed file is in the manifest's scope, the author email, `Decision: D13` as the last line, tools.ex at 563 lines, goal_live.ex at 367, and the work log at 196 lines.

## Implementation Log
- Data: each role in goal_templates.json has an ordered `stacks` list (recommended first, the planned lists). React.js is out of frontend-engineer and fullstack-engineer. There are four framework stacks: stack-react, stack-vue, stack-angular, stack-svelte. Svelte is added to the overlay: framework, parent JavaScript, 35 h, a hard prerequisite on JavaScript, transfers React.js 50 and Vue.js 60.
- Code:
  - `Seed` puts `:stacks` on every template.
  - `Skills.role_stacks/1` is new, and `get_template/2` combines only listed stacks.
  - GoalLive focuses the recommended stack and passes `role_stacks`.
  - In the stack step the recommended stack comes first (default button), the other stacks sit in `#other-stacks` behind `#other-stacks-toggle`, and "Any stack" is a quiet button with `aria-describedby` set to its consequence.
  - In Tools, `role_goal/2` refuses a role with no stack (the error names the stacks and says to use offer_replies), refuses an unfit stack, and turns `any` into the plain role. `@max_replies` is 5.
  - The set_goal spec lists each role's stacks as slug plus page name, built from the data.
  - The prompt has a new Goals rule.
- Docs: DESIGN.md 3.18 has a Stack step bullet and 3.22 says "Up to five". The work log's D13 Choice and Commits lines are edited in place (still 196 lines). docs/owner-todo.md has one line. docs/agent-decisions.md has a new TASK-107 section.
- Tests:
  - skills_test: the tier test now checks containment; there are 2 new tests (the data rule, and unfit stacks refused); the 110 count is derived from the data.
  - goal_live_test: line-135 rule change to React; 2 new tests (the stack step, and an unfit pick_stack refused).
  - tools_test: the stack-template, no-stack, any and spec-lists tests replace "from a template slug"; the unknown-stack test becomes the unfit-stack test; offer_replies takes 5 and refuses 6.
  - e2e E11: focus goes to stack-typescript, then Other stacks, then Elixir.
- TDD red, seen by hand in the worktree before implementing (base lib, new tests): 10 failures, each for the intended reason (role_stacks undefined, frontend+elixir combined, 16 language stacks offered, a 5-reply list refused, a role saved with no stack, `any` refused).
- Checks:
  - `mix precommit`: 964 passed (17 doctests, 20 properties, 927 tests), 50 excluded, credo no issues.
  - `mix test --only e2e`: 26 passed.
  - tools.ex 563 lines; goal_live.ex 367.
- Not done: red-run.sh capture (stopped at the coordinator's turn limit); E11 hand capture at base.

Coordinator notes:
- **New files.** If the implementer needs a file that is not listed, for example a new component module, the coordinator adds its exact path to `Files modified` with the Edit tool before the first write, and logs the change in `docs/agent-decisions.md`. The scope guard matches a new file only by its exact path.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base, from `red-run.sh` or a hand capture. The e2e file needs a hand capture at the base, run with `mix test --only e2e`, as for TASK-105. Never pad a test to satisfy the check.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 1895e4407456e6295dc4b0f81ead16bd5ec392d8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills_test.exs test/switchback_web/live/goal_live_test.exs test/switchback/coach/tools_test.exs` in a detached worktree at `1895e4407456e6295dc4b0f81ead16bd5ec392d8`; 4 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-07T13:56:31Z
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 1895e4407456e6295dc4b0f81ead16bd5ec392d8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills_test.exs test/switchback_web/live/goal_live_test.exs test/switchback/coach/tools_test.exs` in a detached worktree at `1895e4407456e6295dc4b0f81ead16bd5ec392d8`; 4 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-07T13:56:31Z
- red-run: test/switchback_web/live/goal_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 1895e4407456e6295dc4b0f81ead16bd5ec392d8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills_test.exs test/switchback_web/live/goal_live_test.exs test/switchback/coach/tools_test.exs` in a detached worktree at `1895e4407456e6295dc4b0f81ead16bd5ec392d8`; 4 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-07T13:56:31Z
<!-- red-run.sh:end -->
- Coordinator's per-case hand captures (red-run.sh reads no ExUnit case names). They were run in a scratch detached worktree at 1895e44, with the tip's test files copied in, `MIX_DEPS_PATH` set to the main deps and a separate `MIX_BUILD_ROOT`. The worktree has been removed. The red-run.sh entries above came from the same setup; an earlier attempt without deps failed on missing dependencies and recorded nothing.
  - **Default suite:** `mix test --exit-status 1` on the three files gives 10 failures at base, each for the intended reason:
    - skills_test: "a role combines only with a stack on its list" and "every role's stacks resolve to stack templates, and Frontend engineer · React holds React.js once" (`Switchback.Skills.role_stacks/1 is undefined`).
    - goal_live_test: "a stack that does not fit the role is refused and the goal stays", "a role offers only its own stacks, the recommended one first and the rest behind Other stacks", and "a new role and stack wait for Replace goal" (`#stack-choice-stack-react` not found).
    - tools_test: "set_goal refuses a stack that is not on the role's list…", "set_goal with stack any saves the plain role", "offer_replies returns bounded reply buttons" (five replies refused at base), "set_goal with a role and no stack asks for one…", and "the set_goal spec lists each role's stacks…".
  - **test/e2e/goal_picker_test.exs (tagged :e2e):** `mix test --only e2e` at base, with deps and _build/playwright linked in, fails E11: "a role then a stack by keyboard sets one goal…", `Could not find element "#stack-choice-stack-typescript:focus"`. red-run.sh cannot run it, because the e2e asset build needs `deps/` inside the checkout and red-run's own worktree has none.
