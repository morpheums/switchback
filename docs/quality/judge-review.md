# Judge review: pure core and coach (design §7 and §5.7, with the 6 Dec addition)

Run 2026-12-08 by the top model (Opus 5.5), read-only, as design section 7 asks at the end of the build. The coordinator re-checked B1, B2 and B3 against the code, and B2 against the current API docs (platform.claude.com/docs/en/api/errors, "Error codes"), before planning the fixes: TASK-127 (coach) and TASK-128 (planning).

## Verdict

The pure core is in good shape. It is truly pure, with no Repo, clock, Application or Logger calls. It is deterministic, its structs carry `@enforce_keys` and types, and it has doctests. Both required StreamData properties are there, and so are the addition's two. The coach's HTTP layer, retry policy and tool loop are clean and follow §6.3.

The problems are at the seams that unit tests don't cross:
- the skip check's server rules see the page-prefixed message;
- the spend limit is matched against a response shape the API doesn't send;
- `classify_move` counts prerequisites the learner already holds.

## Findings

| ID | Severity | Where | Finding | Fix | Test |
|---|---|---|---|---|---|
| B1 | blocking, fixed in TASK-127 | coach_live.ex:263,304; loop.ex:49,121; tools.ex:232,236,291-306; skip_check.ex:116 | The tools get `turn.sent` (`CoachPage.line(page, today) <> text`) as `:message`. So `dont_know?` never matches "I don't know", the server-side `:not_shown` override (addition 6.4) never fires, and the quote rule (row 15) accepts words from the page line. | Keep the learner's own words beside the API message (for example `reply: text` in the run opts). The Loop passes them to `Tools.dispatch` as `message:`, and the API still gets `turn.sent`. | Yes. A CoachLive test: "I don't know" with a scripted `"verdict" => "shown"` stores `:not_shown`; a quote found only in the page line is refused. |
| B2 | blocking, fixed in TASK-127 | anthropic.ex:196-199; anthropic_test.exs:215-218; coach_live_test.exs:491 | The spend limit is detected as a 429 with `error.type == "billing_error"`. The API sends a 429 `rate_limit_error` with `error.details.error_code == "enforced_spend_limit_reached"` and no `retry-after`. The real response is retried 3 times, which breaks §5.7 row 4. | Match `error.details.error_code == "enforced_spend_limit_reached"` → `:spend_limit`. Change the fixtures to the documented body. | Yes. The row-4 tests use the real body and assert exactly one request. |
| B3 | blocking, fixed in TASK-128 (a hard chain may still pass through a finished step, and the planner lifts a finished step's rank; see agent-decisions) | planner.ex:75-89, 213-222, 252-275; callers tools.ex:133-141, paths.ex:107, path_live.ex:185-192 | `classify_move` checks hard and recommended edges against every step, including steps already at target, and `hard_violation` follows all of `graph.hard`. With a held prerequisite it refuses and offers "I already know X", a route that changes nothing, so the coach loops. Path's move buttons can cross a finished step too. | Check only open steps: `follow` over `in_path(graph.hard, open)`, and filter `late`/`early` in `recommended/3` to open ids. | Yes. A planner unit test: a prerequisite already at its target never refuses or pushes back a move. |
| S1 | should-fix, fixed in TASK-127 | anthropic.ex:79-96, 115-121; loop.ex:182-193 | `receive_timeout` is computed once per turn, and `attempt/4` retries without checking the time left. A timed-out first attempt can be followed by a second full one, ending at 240 s against a 120 s deadline (row 10, §6.2). | Stop retrying when `remaining.() <= 0`, and give each attempt `receive_timeout: min(configured, max(remaining.(), 1_000))`. | Yes. A simulated-clock test: a timeout that uses up the deadline makes exactly one request. |
| S2 | should-fix, fixed in TASK-128 | estimate.ex:84-91; layout.ex:222,238 | `Estimate.credit/2` drops a credit that rounds to 0 h, and `Layout` builds the row helper from it. A checked credit under an hour loses its helper and its "checked · not shown" label, against addition 6.3. | Build `helper` from the gap item's `skip_credit`, and take only carry/saves from the estimate's hours, with 0 when nil. | Yes. A layout test: a checked credit that rounds to 0 h keeps a helper with `basis: "checked"`. |
| S3 | should-fix, fixed in TASK-127 | coach_components.ex:15-27; coach_live.ex:316 | `@tools` has no `"import_from_github"`, so a coach-run import shows no tick line (§5.6). | Add the entry. | Yes. A drift guard: every name in `ToolSpecs.names() -- ["offer_replies"]` has a line. |
| S4 | should-fix, fixed in TASK-127 | anthropic.ex:182-194; coach_components.ex:53 | A 400 shows "The request was refused: the API did not accept it", which doesn't name the problem (§5.7 row 3). A spend limit the owner sets is also a 400 (API docs). | Keep a sliced `error.message` (about 200 chars) from 400 bodies and show it as the notice detail. Display only; never branch on it. | Yes. A 400 case at the LiveView layer. |
| N1 | nit, fixed in TASK-127 | error.ex:21,41; coach_components.ex:47; retry_test.exs:81 | The `:cancelled` kind is never built (Stop uses `:stopped`). | Delete the kind, its clause and its test. | No |
| N2 | nit, fixed in TASK-127 | tool_specs.ex:15,204 | `specs/0` and `protocol/1` are public with no `@spec`. | Add them. | No |
| N3 | nit, fixed in TASK-128 | skip_check_test.exs:94-123 | Five pure tests run under `DataCase, async: false`. | Move them to an async `ExUnit.Case` file. | No |
| N4 | nit, fixed in TASK-128 | planner_property_test.exs:63; planning_property_test.exs:61-67 | The properties never feed waivers or skip checks. | Widen the existing generators. No new properties. | Widening only |
| N5 | nit | overview.ex:60 | The coach's `position` counts finished steps, while the pages number open steps only. | Waits on the owner's numbering question (owner-todo). | No |
| N6 | nit, fixed in TASK-128 | schedule.ex:119-131 | `validate_weekdays/1` raises but has no `!`. | Rename it. | No |

## Checked and sound
- **Purity and determinism:** the core passes `today` in and breaks ties by skill id.
- **Types:** `@enforce_keys` and types throughout, with doctests on the core modules.
- **SkipCredit:** matches addition 6.3 exactly.
- **Diff:** its credit wording is right.
- **Retry:** follows rows 4-6.
- **Telemetry:** one span per attempt, and no key in logs.
- **Loop:** one result message per turn, history kept only on success, and the cap and deadline are checked between turns.
- **Tools:** scope-only learner, one transaction per call, strict specs.
- **CoachLive:** `start_async` under TaskSupervisor, stale refs dropped, cancel on Stop.
- **Failure table:** rows 1-17 each have named tests.
- **Test speed:** pure tests are async and database tests are not.
