---
status: DONE
---
# TASK-108: Coach year replies built from the level rubric (critique F13)

## Metadata
- **ID**: TASK-108
- **Group**: 17
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-107
- **Delegates to**: none
- **Files modified**: ["lib/switchback/skills/rubric.ex", "priv/data/level_rubric.json", "lib/switchback/coach/tool_specs.ex", "lib/switchback/coach/tools.ex", "lib/switchback/coach/prompt.ex", "README.md", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md", "test/switchback/coach/*_test.exs", "test/switchback/skills/*_test.exs", "test/switchback_web/live/coach_live_test.exs"]
- **Wave**: 67
- **Traces to**: owner critique 2026-12-07 (`.impeccable/critique/2026-12-07T12-54-43Z__lib-switchback-web.md`) F13, P1; work log D17 ("Levels follow a visible rubric"); design line 163 (one extra tool offers reply buttons)
- **Retry count**: 0/3
- **Created at**: 2026-12-07T13:06:29Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 4d3fe81a437f31b01b51d8474741b38bca4fca47
- **Decision**: D17, revised in place (no new D number). The commit that carries it out ends with `Decision: D17`.
- **UI task**: no (the panel's existing reply buttons draw the replies; no markup change)
- **Source**: manual (via /nazgul:task add)

## Description
Coach year replies built from the level rubric (critique F13).

When the coach asks how many years, or how deep someone's experience is, the reply buttons come from `Switchback.Skills.Rubric` on the server, never from strings the model invents.
- There is one button per rubric line: under 1 year, 1 to 2, 2 to 4, 4 to 7, and 7 or more years.
- All five levels, Expert included, can then be reached.
- The route is either an `offer_replies` kind or a dedicated tool. The prompt is updated to match.
- Tests use stubs, with no `test/live` change.

Facts. The base is TASK-107's merge commit, which the coordinator sets at claim:
- **How replies work now.** `offer_replies` (`tool_specs.ex`, about lines 101 to 107) takes free strings from the model.
  - `Tools.run("offer_replies", ...)` (`tools.ex`, about lines 172 to 180) checks the count against `@max_replies` (5 after TASK-107) and each length against 1 to 60.
  - It returns `%{replies: list}`, and `Loop.offered/3` (`loop.ex`, line 144) hands that list to the panel.
- **What went wrong.** The prompt (`prompt.ex`, lines 18 to 28) tells the coach to ask for the years and what was built, but leaves the buttons to the model. In the critique the model offered buckets ending at "4+", so Expert (7 years or more) could not be picked.
- **The rubric.** `Switchback.Skills.Rubric` reads `priv/data/level_rubric.json` at compile time.
  - The years text per level is "under 1 year", "about 1 to 2 years", "about 2 to 4 years", "about 4 to 7 years" and "7 years or more".
  - `Rubric.line/1` and `text/0` feed the prompt, and Skill profile shows the same rubric.
- **The levels-check starter.** `Coach.Walkthrough` (`walkthrough.ex`, lines 34 to 44) tells the coach to ask for years. The system prompt's rule covers it, so the walkthrough is not in scope.
- **MCP.** `offer_replies` is not served to coding agents: `McpController`'s `@tools` does not list it.
- **Line budget.** `tools.ex` must stay at 595 lines or fewer (addition section 5).

Design. The implementer may choose otherwise, with a logged reason:
1. **Labels from the rubric.** A `Rubric` function, for example `year_replies/0`, returns one label per level, lowest first: "Under 1 year", "1 to 2 years", "2 to 4 years", "4 to 7 years", "7 years or more".
   - They come from the rubric data: either derived from `years`, or from a short `reply` field added per level to `level_rubric.json`.
   - Either way there is one source, with no second copy of the ranges in code, and each label is at most 60 characters.
2. **Preferred route: an `offer_replies` kind.** `offer_replies` gets a `kind` property, the enum `answers` or `years`, and `replies` becomes nullable.
   - With `years`, the server ignores `replies` and returns the rubric labels.
   - The result keeps the `%{replies: [...]}` shape, so `loop.ex` and the panel do not change.
   - With `answers`, today's checks apply.
3. **Alternative route: a dedicated tool,** for example `offer_year_replies`. Then `Tools.names/0` and `loop.ex`'s `offered/3` change too, and the coordinator adds `lib/switchback/coach/loop.ex` to `Files modified` before the first write.
4. **The prompt rule.** When the coach asks how many years someone has used a skill, or how deep their experience is, it calls `offer_replies` with kind `years` and never writes year ranges itself.
   - A reply's text is a rubric line's years, so the coach names that line.
   - It still asks what was built when that is missing (D17).

## Acceptance Criteria
- [ ] **Rubric labels.** The `Rubric` function returns the five labels in level order, built from `level_rubric.json`.
- [ ] **`offer_replies` with kind `years`.** It returns exactly the five rubric labels, whatever the model sends in `replies`: null, an empty list, or invented buckets such as "4+". Kind `answers` behaves as before, with the same count and length checks.
- [ ] **Prompt.** `prompt.ex` carries the rule in Design item 4. The existing test in `prompt_test.exs` gains one assertion for it; no new test checks copy alone.
- [ ] **Tests.** Under standing rule 13, through `Req.Test` stubs (`Switchback.CoachScript`):
  - `Tools.dispatch` with kind `years` returns the rubric labels and ignores the model's strings;
  - one panel run in `coach_live_test.exs`: the scripted model calls `offer_replies` with kind `years` and invented buckets; the panel shows five reply buttons, the last being the Expert line's years; clicking it sends that text as the learner's message.

  No `test/live` change and no live run.
- [ ] **README.** Line 92, where the rubric feeds the page and the prompt, adds one clause: the rubric also builds the coach's year buttons.
- [ ] **Work log.** D17's Choice gains one clause in place: one file feeds the page, the prompt and the coach's year buttons. `.worklog/README.md` stays under 200 lines. The commit that carries this out ends with `Decision: D17` on the last line, after the co-author line.
- [ ] **Owner list.** `docs/owner-todo.md` gets one line: on the next keyed run, check that a years question shows the five rubric buttons.
- [ ] **Checks.** `mix precommit` passes. `tools.ex` is 595 lines or fewer. Comments are one line, and only where the why is not obvious. Commits are in the repo's style, with pushes held.

## Implementation Notes
_To be filled by implementer._

Coordinator notes:
- **Base SHA.** At claim, set it to TASK-107's merge commit on the feature branch.
- **New files.** If the implementer needs a file that is not listed (`loop.ex` on the dedicated-tool route, or a new module), the coordinator adds its exact path to `Files modified` with the Edit tool before the first write, and logs the change in `docs/agent-decisions.md`.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. Never pad a test to satisfy the check.

## Implementation Log
- Route: the preferred `offer_replies` kind. `ToolSpecs` adds `kind` (enum `answers`/`years`) and makes `replies` nullable. `Tools.run/4` gets one clause for `%{"kind" => "years"}` returning `%{replies: Rubric.year_replies()}`; every other call takes the unchanged answers clause. `loop.ex` and the panel are untouched.
- `Rubric.year_replies/0` derives each label from the level's `years` text (drop a leading "about ", raise the first letter). No `reply` field in `level_rubric.json`, so `priv/data/level_rubric.json` is unchanged.
- Prompt: a new "Years" line after "Levels" (Design item 4). README line 92, D17's Choice and Why edited in place (work log stays at 196 lines), one owner-todo line, judgment calls in `docs/agent-decisions.md`.
- Tests written first and seen red at base 4d3fe81 (one run of the three files: 3 failures, 110 passed):
  - `test/switchback/coach/tools_test.exs` "offer_replies kind years sends one reply per rubric line, whatever the model wrote": at base `{:error, "replies must be a list of at most 5"}` for `replies: nil`.
  - `test/switchback/coach/prompt_test.exs` existing test, one assertion added (`offer_replies with kind years`): at base the `=~` fails.
  - `test/switchback_web/live/coach_live_test.exs` "a years question shows one reply per rubric line, and Expert's years can be sent": at base the model's four buckets show, so `#coach-reply-4` with "7 years or more" is absent.
- `mix precommit` in the worktree: 966 passed (17 doctests, 20 properties, 929 tests), 50 excluded; credo clean. No e2e run: the panel markup did not change. `tools.ex` is 568 lines.
- The commit's subject runs into its body (no blank line after the subject); left as is because amending is not allowed. Trailers parse, and `git log --grep="Decision: D17"` finds it.

## Commits
b8562a39ebb65194a81b7a9926152eda6bfad17c (the unpushed e4c5d43 with a blank line added after its subject; the tree is identical)

## Merge Evidence
- Merged `--no-ff` at 9d8bfe3. The only conflict was docs/agent-decisions.md, where both sides added a section at the end; both are kept. The merged tree differs from the task's tree (b8562a3) only in that file's accessibility-reviewer section. So the worktree's `mix precommit` stands: 966 passed (17 doctests, 20 properties, 929 tests), 50 excluded, credo clean.
- No e2e file changed and the panel markup is unchanged.
- The coordinator checked: every file is in scope, tools.ex is 568 lines, the work log is 196 lines, and `Decision: D17` is the last line of b8562a3.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/prompt_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 4d3fe81a437f31b01b51d8474741b38bca4fca47
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/prompt_test.exs test/switchback/coach/tools_test.exs test/switchback_web/live/coach_live_test.exs` in a detached worktree at `4d3fe81a437f31b01b51d8474741b38bca4fca47`; 3 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 14s
  - captured-by: scripts/red-run.sh at 2026-12-07T13:56:24Z
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 4d3fe81a437f31b01b51d8474741b38bca4fca47
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/prompt_test.exs test/switchback/coach/tools_test.exs test/switchback_web/live/coach_live_test.exs` in a detached worktree at `4d3fe81a437f31b01b51d8474741b38bca4fca47`; 3 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 14s
  - captured-by: scripts/red-run.sh at 2026-12-07T13:56:24Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 4d3fe81a437f31b01b51d8474741b38bca4fca47
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/prompt_test.exs test/switchback/coach/tools_test.exs test/switchback_web/live/coach_live_test.exs` in a detached worktree at `4d3fe81a437f31b01b51d8474741b38bca4fca47`; 3 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 14s
  - captured-by: scripts/red-run.sh at 2026-12-07T13:56:24Z
<!-- red-run.sh:end -->
- Coordinator's per-case hand capture: a scratch detached worktree at 4d3fe81 with the tip's three test files copied in, `MIX_DEPS_PATH` set to the main deps and a separate `MIX_BUILD_ROOT`; the worktree has since been removed. `mix test --exit-status 1` gives 3 failures, each for the intended reason:
  - prompt_test: "the system prompt carries every rubric line…" fails on `assert system =~ "offer_replies with kind years"`.
  - coach_live_test: "a years question shows one reply per rubric line, and Expert's years can be sent" fails on `#coach-reply-4` with "7 years or more".
  - tools_test: "offer_replies kind years sends one reply per rubric line, whatever the model wrote" fails because at base the model's buckets come back, or nil is refused.
