---
status: DONE
---
# TASK-106: Shrink Coach.Tools below 596 lines (addition section 5 requirement): move a cohesive part into its own module, no behaviour change, no test changes; also fix the work log's D12 Commits field and the D19/D20 day labels

## Metadata
- **ID**: TASK-106
- **Group**: 16
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: none
- **Delegates to**: none
- **Files modified**: ["lib/switchback/coach/tools.ex", "lib/switchback/coach/overview.ex", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 65
- **Traces to**: addition section 5 ("`Switchback.Coach.Tools` (596 lines) must end smaller than it is now even with two new tools"); `.worklog/README.md` rules 2 and 3; CLAUDE.md hackathon bookkeeping
- **Retry count**: 0/3
- **Created at**: 2026-12-07T12:34:12Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: c93a97a8efaa495b502203ca5aa37c036450baea
- **Decision**: none (a refactor and log corrections; no new decision, no trailer)
- **UI task**: no
- **Source**: manual (via /nazgul:task add)

## Description
Shrink Coach.Tools below 596 lines (addition section 5 requirement): move a cohesive part into its own module, no behaviour change, no test changes; also fix the work log's D12 Commits field and the D19/D20 day labels.

Facts at base c93a97a:
- `lib/switchback/coach/tools.ex` is 633 lines. The addition's figure is 596, so the file must end at 595 lines or fewer. The tool specs already moved to `Coach.ToolSpecs` (TASK-093), so another part has to go.
- The suggested part: the `read_overview` result builders. They are `profile_row/1`, `goal_view/2`, `path_view/1`, `plan_view/2`, `iso/1` and `@max_path_rows`, lines 494 to 557, about 64 lines. Only `run("read_overview", ...)` (lines 86 to 99) calls them. Moving them to `Switchback.Coach.Overview` in `lib/switchback/coach/overview.ex` leaves about 565 lines.
- An alternative: the input validators and error messages (`parse_id`, `position`, `note`, `minutes`, `text`, `optional_text`, `check_list`, `level`, `years`, `message`, `changeset_message`, `inspect_errors`). Choose one part, not both.
- Work log, D12 ("Look redesigned after owner review"): the Commits field is empty. Seven commits carry `Decision: D12`, from 33c24b0 to 37797c5. The first, 33c24b0 (2026-12-05), also added the entry.
- Work log, D19: it says "day 3", but its entry and first code landed in 5b5250e on 2026-12-06, so it should say day 2.
- Work log, D20: it says "day 4", but it landed in 8ef6448 on 2026-12-07, so it should say day 3.
- Day numbers count from the first commit, 6037662 (D1, 2026-12-05). By date: day 1 is 2026-12-05, day 2 is 2026-12-06, day 3 is 2026-12-07.

## Acceptance Criteria
- [ ] `wc -l lib/switchback/coach/tools.ex` reports 595 or fewer.
- [ ] One cohesive part has moved into its own module. The suggested part is the `read_overview` builders, going to `Switchback.Coach.Overview`. The new module:
  - takes `%Scope{}` first on every public function (standing rule 4);
  - has a one-line `@moduledoc` and `@spec`s on its public functions;
  - makes no Repo or HTTP calls beyond those that moved with it.
- [ ] No behaviour change: every tool returns the same shape and values as before, and `Coach.Tools.dispatch/4` and `names/0` are unchanged.
- [ ] No test changes: `git diff c93a97a -- test/` is empty.
- [ ] The full `mix test` passes with the same count as at the base.
- [ ] `mix precommit` passes, including credo, the formatter and agent-comment-lint. Comments stay to one line, and only where the why is not obvious.
- [ ] D12's Commits field holds `33c24b0`, in the sha form that D1 to D11 use, and keeps its `· **Looking back:**` tail.
- [ ] D19's When field reads `day 2` and D20's reads `day 3`. No other field changes.
- [ ] `.worklog/README.md` stays under 200 lines. It is 196 now.
- [ ] One commit in the repo's style, with no `Decision:` trailer. Pushes stay held until the owner has tested locally.

## Implementation Notes
- 2026-12-07 implementer: moved the whole `read_overview` result into `Switchback.Coach.Overview.build/1` (`lib/switchback/coach/overview.ex`, 89 lines): `profile_row`, `goal_view`, `path_view`, `plan_view`, `iso` and `@max_path_rows` verbatim (diffed against base lines 494-557: identical), plus the body of `run("read_overview", ...)`. `Tools` keeps `defp run("read_overview", scope, _input, _opts), do: {:ok, Overview.build(scope)}`, so it still runs inside the tool's transaction. `build/1` takes `%Scope{}` first, has a one-line `@moduledoc`, `@doc` and `@spec build(Scope.t()) :: map()`. Moving only the builders would have made them public helpers without a scope first, so the body moved too. `tools.ex`: 633 -> 554 lines. `dispatch/4` and `names/0` untouched.
- Work log: D12 Commits `33c24b0` (first of seven `Decision: D12` commits, 2026-12-05, adds the entry); D19 day 3 -> day 2 (5b5250e, 2026-12-06); D20 day 4 -> day 3 (8ef6448, 2026-12-07). All checked with `git log`. Still 196 lines.
- Judgment call logged in `docs/agent-decisions.md` ("TASK-106: Coach.Tools under the addition's 596 lines"), with the reverse steps.
- Evidence: `git diff c93a97a -- test/` is empty. `mix precommit` exit 0 (compile --warnings-as-errors, format with no changes, credo --strict no issues, 957 passed (17 doctests, 20 properties, 920 tests), 50 excluded, the same as the base). agent-comment-lint 1.8.0 `--files` on both .ex files: clean. No test files changed, so there is no red-run capture; the full base-count pass is the evidence (coordinator note above).
- Review-gate note: the Group field was reduced from "16 (follow-up after Group 15; its own review board)" to "16" because the unit resolver builds the review directory name from the raw field.

## Commits
fb0e444c0bb171412e8a644ce6305ef123c94e17

## Merge Evidence
- No test file changed (`git diff c93a97a -- test/` is empty), so there is no red-run capture. For this pure refactor, the evidence is the full pass at the base's count (957 passed, 50 excluded).
- Merged `--no-ff` at 1895e44. The feature tip was the worktree's base (c93a97a), and `git diff fb0e444 1895e44` is empty, so the merged tree is the one precommit passed on (957 passed, 50 excluded). The coordinator checked `tools.ex` at 554 lines and that no test file changed.

Coordinator notes:
- If the implementer picks a module other than `overview.ex`, the coordinator adds its exact path to `Files modified` with the Edit tool before the first write. The scope guard matches a new file only by its exact path. Log the change in `docs/agent-decisions.md`.
- No test file changes means there is no red-run capture. If the IMPLEMENTED gate asks for one, do not add a test to satisfy it (owner rule 13). Use the "full base pass is the evidence" route, log it in the task notes, and add a line to `docs/owner-todo.md` if the gate refuses.
