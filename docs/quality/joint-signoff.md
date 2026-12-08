# Joint signoff: code-quality diagnosis

Date: 7 Dec 2026. Status: **signed by all four members**, with no dissent.

## The panel

| Seat | Role | Report |
|---|---|---|
| Chair | Researcher, owner of the rubric | [rubric.md](rubric.md) |
| Domain | `lib/switchback`, `lib/mix` | [review-domain.md](review-domain.md) |
| Web | `lib/switchback_web` | [review-web.md](review-web.md) |
| Test | `test/`, gates and CI | [review-tests.md](review-tests.md) |

The review was read-only. Nobody ran `mix`. Two facts were measured before the panel and taken as given: `credo --strict` is clean, and there are no xref cycles.

Each pair had at most two rounds of challenges. Every challenge was conceded or defended in the members' files.

## Joint scores

Scale: 0–10 per category, weighted to 100, scored against the rubric's anchors. Each slice reports its own inputs, and joint scores weight the slices by the code they hold (lib: domain 8.0k lines, web 11.9k lines).

| # | Category | Wt | Score | Pts | Rationale |
|---|---|---|---|---|---|
| 1 | Architecture and boundaries | 14 | 6.5 | 9.1 | The pure planning core is grep-clean, there is no `Repo` in the web layer, and every query is scope-first. Against that, `Paths` is a god context (826 lines, five jobs), and view models and queries sit in LiveViews and components (D-4, W-6, W-7). |
| 2 | SOLID as it maps to Elixir | 10 | 6.0 | 6.0 | The anchor-6 text fits exactly: tool names live in three places with a catch-all `run/4`, and the skill search is built three times. DIP gets full credit through the config-injected `Req.Test` transport (S5). |
| 3 | Elixir idioms and anti-patterns | 12 | 7.0 | 8.4 | No atoms from input, and the code is assertive and pattern-matched. Against that: boolean parameters, a stringly-typed credit map, mixed atom and string keys, `\|\| {:error, _}` inside `with`, and a catch-all `else`. The domain slice scores 6.5 and the web slice 7.0. |
| 4 | Phoenix and LiveView practice | 12 | 7.0 | 8.4 | Async work is exemplary (`start_async`, ref filter, `cancel_async`, an `{:exit, _}` clause on every async), scope is checked on every event, and params are never trusted. Against that: GoalLive goes stale after the coach acts (W-1), a token is signed in render (W-4), and `assigns` is passed wholesale (W-16). |
| 5 | Data and Ecto | 8 | 6.5 | 5.2 | Server facts are never cast, changesets are split by trust level, and `:immediate` transactions are used. Against that: five deprecated `Repo.transaction/2` calls, two N+1 loops, and a free-form `:map` for skip credit. |
| 6 | Error handling and resilience | 10 | **5.0 (capped)** | 5.0 | `prune_waivers` drops the `{:error, _}` from a write with no log (`paths.ex:220-230`), so the blocker cap applies. Uncapped, this would be **7.5**: pure capped retry, telemetry spans, explicit timeouts, a key that never reaches logs, and every failure row rendered and tested. |
| 7 | Readability | 10 | 7.0 | 7.0 | Every module has a moduledoc, comments are one line and say why, and the core has doctests. Against that: 7-arity `Loop` functions, generator leftovers (120 dead component lines and comment blocks), and date formatting in about 12 places. |
| 8 | Types and specs | 6 | 6.5 | 3.9 | Contexts and the core are specced, and the core structs use `@enforce_keys` with full field types. Against that: 8 schemas declare a bare `%__MODULE__{}` type, there are 34 `term()` specs and about 40 `:any` attrs, and `progress/3` returns `map()`. |
| 9 | Testing | 13 | 8.5 | 11.05 | Meets anchor 8 in full: 19 properties, 31 e2e tests, every failure-table row tested at two layers, no sleeps, and 757 `has_element?` calls against 3 raw-HTML matches. Short of 10: no recorded contract fixtures (T-7), unverified `expect`s (T-2), and refresh tested on one page only (T-15). |
| 10 | Tooling and maintainability | 5 | 7.5 | 3.75 | The precommit gate covers compile `--warnings-as-errors`, unused deps, format, `credo --strict` and the tests, and there is a tracked commit gate. Gaps: test-file warnings pass every gate, CI has no unused-deps check, and Sobelow has never run. |
| | **Overall** | **100** | | **67.8** | **70.3 uncapped.** J-1 is worth about 3.9 points: +2.5 from lifting the cap, and the rest from the E1/E2 and D3 fixes. |

Projected overall, if the plan below is followed:

| Scenario | Score |
|---|---|
| J-1 to J-9 done before the deadline | about 75.5 |
| Plus the restyle folds (J-10 to J-13) | about 78 |

No score is disputed: all four members gave the same category scores after round 1.

### Chair's rulings

1. **Live session (web challenge, conceded).** One `live_session` with an `on_mount` per page satisfies P2, because the sticky coach requires a single session. The rubric was amended.
2. **Blocker cap (domain asked for a ruling).** It applies to `prune_waivers`. A logged, deliberate degrade does not trigger it, which is why `tools.ex:78-84` does not. The rubric was clarified.
3. **`prune_waivers` fix (domain against test).** The test architect's position is adopted: `prune_waivers` runs on the mount read path, where SQLite errors can happen, so it logs the error kind and continues rather than crashing the page. A trigger test pins this.
4. **D-9, the `Coach.Client` behaviour.** It is not recommended. It has one implementation, `Req.Test` already provides the seam, and the design does not ask for one (rubric S6 and the traps section).

## Strengths a judge should see

- **A functional core that is genuinely pure.** `planning.ex:5-6` promises no database and no clock, and a grep confirms it. `today` is passed in (`planning.ex:30`). Ties break deterministically by skill id, and the reason is recorded (`planner.ex:8-11`).
- **Scope-first security, end to end.**
  - `%Scope{}` uses `@enforce_keys` (`learners/scope.ex:6`), and every query pins `learner_id`.
  - Coach tools take the learner from the scope, never from the model (`coach/tools.ex:2-4`).
  - Cross-learner isolation is tested (`api_controller_test.exs:200`, `mcp_controller_test.exs:367`).
- **Untrusted input handled at the door.**
  - `Params.parse_id/1` is used for every id.
  - Routes are taken by index from server state (`path_live.ex:110-123`).
  - Elixir source is parsed without creating atoms (`coach/skip_check.ex:86-98`).
  - Response bodies are capped while streaming (`github.ex:332-342`).
  - DOCX size is checked before and after inflating (`intake/cv.ex:98-107`).
- **Resilience by design.**
  - The retry policy is pure and capped (`coach/retry.ex:24-44`), and sleep is injected and bounded by the deadline.
  - One tagged `Error` type is used everywhere.
  - Telemetry spans wrap both HTTP clients.
  - The API key never reaches a log, and a test proves it (`anthropic_test.exs:300-325`).
- **A textbook LiveView async model.**
  - `start_async` runs under a `Task.Supervisor`, stale messages are dropped by ref, and Stop calls `cancel_async`.
  - Every `handle_async` has an `{:exit, _}` clause (`coach_live.ex:114-160, 237-303`).
- **Phoenix 1.8 idioms.**
  - `current_scope` is set by both the plug and `on_mount`.
  - Cross-cutting concerns use `attach_hook` (`action_error.ex`, `agent_token.ex`, `coach_page.ex`).
  - The MCP endpoint is layered: a pure protocol module, a body parser that answers JSON-RPC errors, plus origin and bearer plugs.
- **Tests that guard behaviour.**
  - The failure table is exercised through the real HTTP path with `Req.Test` (`anthropic_test.exs:174-279`).
  - Database write failures come from real SQLite triggers, not a mocked `Repo` (`import_test.exs:21-26`).
  - The deadline is tested on a simulated clock.
  - There are 19 StreamData properties, and the suite uses no Mox and no sleeps.
- **A clean gate.** `credo --strict` is clean, the build has no warnings, there are no xref cycles, the action SHAs in CI are pinned, and the commit gate has its own tests.

## Enhancement plan

Deadline: 9 Dec 09:00 CET, about 40 working hours away. The Goal, Gap, Path and Progress restyle (TASK-112 to TASK-114) must also land in that time.

**Gain** is the expected rise in the overall score out of 100. **When** is one of three calls:
- **Before**: do it before the deadline, outside the restyle.
- **Restyle**: fold it into TASK-112 to TASK-114, which rewrite those files anyway.
- **Later**: after the deadline.

Order is priority. **J-1 to J-7 are the committed set, about 12.5 h.** J-8 and J-9 go in if time remains after the restyle.

| ID | Title | Files | Principle | Gain | Effort | Risk | When |
|---|---|---|---|---|---|---|---|
| J-1 | Lift the error blocker. `prune_waivers` handles its result: log the kind and continue, with a trigger test. Narrow the rescue to driver errors at the Paths storage boundary. Use `Repo.rollback` in place of `insert_or_raise`. Move all five `Repo.transaction` calls to `Repo.transact`. (D-1, D-10, D-8 minimum) | `paths.ex:84-88, 220-230, 253, 376, 771-795`; `coach/tools.ex:66-84`; `learners.ex:139-146, 456`; `skills/seed.ex:59`; `tools_test.exs:399-420` | E1/E2: "Exceptions for control-flow" anti-pattern. D3: deprecated API | +3.9 | S–M (2 h) | Medium: the trigger test must stay green | Before |
| J-2 | GoalLive subscribes and reloads on plan and coach events, plus "a change made elsewhere updates the open page" tests for Goal, Gap, Progress and Profile, with a red run first. (W-1, T-15) | `goal_live.ex:22-49`; `test/switchback_web/live/*_live_test.exs` | P anchor 8 (stale page); Q7 | +0.9 | S (1.5 h) | Low | Before, ahead of the GoalLive restyle |
| J-3 | Complete the gate: `test --warnings-as-errors` in precommit and CI, `deps.unlock --check-unused` in CI, and Credo `UnsafeToAtom` on. (T-3) | `mix.exs:93-99`; `.github/workflows/ci.yml:34-38`; `.credo.exs:131` | M2, T1 | +0.3 | S (0.5 h) | Low | Before |
| J-4 | Test seam hygiene: `assert_receive_timeout` in `test_helper` (T-1); `verify_on_exit!` wherever `expect` is used (T-2); a SQLite async guard and one-line docs in the case templates (T-6); remove the type-dodging hacks (T-9); turn in-test loops into named tests (T-10); move the Intake tests to the domain (T-11). | `test/test_helper.exs`; `coach_live_test`, `loop_test`, `start_live_test`, `anthropic_test`, `retry_test`, `planning_property_test`, `import_test`; `test/support/{data,conn}_case.ex` | Q2, Q4, Q8 | +0.65 | S (2 h) | Low | Before |
| J-5 | One source of tool names (`changes_plan:` key in `ToolSpecs`), boolean parameters turned into keyword options, atom-only attrs, and `fetch_goal/1`. (D-5 light, D-11, D-16) | `coach/tools.ex:16-21`; `coach/tool_specs.ex`; `paths.ex:84, 149, 372`; `learners.ex:118, 357, 473`; `planner.ex:250` | S2 (OCP); "Boolean obsession"; I1 | +1.1 | S (2 h) | Low | Before |
| J-6 | Split `Paths` into a façade plus `Paths.Versions` and `Paths.Sessions`, with `defdelegate` so no caller changes. Do it before the restyle builds on `Paths`. (D-4) | `paths.ex` → `paths/versions.ex`, `paths/sessions.ex` | S1 (SRP); A4 | +1.2 | M (3 h) | Low: 52 test calls use the public API | Before |
| J-7 | `Skills` owns the visibility rule (`visible?/2`, `visible_ids/2`). Remove two N+1 loops. Make `fetch_profile_skill/2` public and add `fetch_goal_skill/2`. (D-2, D-3, D-24) | `learners.ex:219-225, 341-344, 476-481, 536-543, 615-627`; `skills.ex:19-23, 151-154` | A4; D4 (N+1) | +0.75 | S (1.5 h) | Low | Before; the web callers switch over in the restyle |
| J-8 | Hygiene sweep (details below the table) | `core_components.ex:648-828`; `coach_components.ex:53-55`; all 8 LiveViews; `application.ex`; `lib/switchback.ex`; `planning/schedule.ex:15-29`; `learners.ex:408-420`; `paths.ex:249-267`; `seed.ex:27-30`; `coach/demo.ex:1`; `mix.exs` | R5; dead code; AGENTS.md rules | +0.8 | S–M (2.5 h) | Low | Before, if time |
| J-9 | Fetch the resume link on click, not signed during render. Rewrite the two tests that read it, and flip `agent_connect_test.exs:32-41` to "the page holds no token before a click". Capture a red run for the hand-run e2e test. (W-4) | `layouts.ex:315-366`; `agent_token.ex`; `coming_back_test.exs:95-118`; `e2e/resume_link_test.exs:18-30` | Pure function components; consistent token handling (E7) | +0.3 | M (2.5 h) | Medium | Before, if time |
| J-10 | Move view models out of LiveViews and components (details below the table). (D-6, W-6, W-7) | `paths.ex`; `planning/{gap,layout}.ex`; `gap_live.ex:297-346`; `path_live.ex:341-372`; `progress_live.ex:133-176`; `layouts.ex:27-34`; `session_components.ex:9-14`; `api_json.ex:17-26` | A1/A2/P8 (thin shell); S1 | +1.5 | L (5–6 h) | Medium | Restyle |
| J-11 | Change tracking and component APIs on the restyled screens (details below the table). (W-16, W-11, W-13, W-12, W-8, T-8, T-12) | `progress_live.ex:231-314`; `gap_live.ex:114-124, 365`; `path_live.ex:76-86`; `path_components.ex:23-30, 168-179`; `goal_components.ex:75-82`; `design_system_test.exs` | P4, P7, T3, R4 | +0.85 | M (3 h) | Low | Restyle |
| J-12 | A `SkillSearch` function component plus helpers for Goal and Gap. Profile follows later. (W-5) | `goal_components.ex:109-157`; `gap_components.ex:130-170`; `goal_live.ex`; `gap_live.ex` | S2 / DRY; P4 | +0.55 | M (3 h) | Low–medium | Restyle |
| J-13 | Forms built from context changesets through `Learners.change_time_budget/2`, `Learners.change_goal/2` and `Skills.change_custom_skill/2`, deleting the validation copied into the UI. The contexts return the plain changeset, and the LiveView calls `to_form(changeset, action: :validate)`. (W-17) | `path_budget.ex:5, 55`; `goal_live.ex:95-101`; `learners.ex`; `skills.ex` | D1/D2; AGENTS.md form rule | +0.5 | M (2 h) | Low–medium | Restyle |
| J-14 | `SkipCredit` as an embedded schema with `Ecto.Enum` fields. Write a legacy-snapshot test first. (D-7) | `planning/gap_item.ex:18`; `plan_version.ex:9-78`; `diff.ex:178`; `layout.ex:165` | "Primitive obsession"; D5 | +0.6 | M (3 h) | Medium | Later: it collides with TASK-113 |
| J-15 | A shared `Switchback.Fixtures` module, `ConnCase.sign_in_learner/1`, and single stub and env helpers. (T-4, T-5) | `test/support/*`; the six largest LiveView test files | Q8; DRY | +0.3 | M | Low | Later. Create it now only if a restyle test needs it |
| J-16 | Types: schema field types, `@type progress`, a `Prefs` struct, typed attrs elsewhere, and a `CoachTurn` struct. (D-17, W-13 rest, W-15) | 8 schemas; `paths.ex:508-551`; `planning.ex:29`; `coach_live.ex:257-351` | T3/T4; I3 | +0.5 | M | Low | Later |
| J-17 | SRP extractions (details below the table). (D-20, D-19, W-14, W-9, D-5 full, D-13) | `github.ex`; `coach/loop.ex`; `start_live.ex`; `profile_import.ex`; `coach/tools.ex` | S1, S2; "Long parameter list" | +0.8 | L | Medium | Later |
| J-18 | Full command-query separation: a public `Paths.change/3` and a read-only `current_with_version`, plus a `PageSync` hook with an explicit `@callback`. (D-8 full, W-1 later) | `paths.ex`; `learners.ex:139-146`; the four data LiveViews | Command-query separation; A2 | +0.5 | L | High | Later |
| J-19 | Contract and CI breadth: recorded API fixtures with a subset test (needs the owner's key), a nightly e2e job, a partitioned test DB, and one Sobelow run with triage. (T-7, T-13, T-14, M4) | `test/support/fixtures/anthropic*`; `ci.yml`; `config/test.exs:4` | S3 (contract), M4 | +0.5 | M | Low–medium | Later / owner |

Details for the larger rows:
- **J-8 (hygiene sweep)** covers:
  - delete the dead generator components (W-2);
  - derive retry counts from `Retry` (W-3);
  - drop the redundant `layout: false` and declare CoachLive's `on_mount` (W-11);
  - cut the generator comment blocks and the generic moduledoc (D-21);
  - un-nest `Schedule.Slot` (D-14);
  - delete the test-only `set_order_preferences` and `store_version`, repointing `versions_test` first (D-12, T-16);
  - decode the templates at compile time (D-18);
  - move the `Mix.env()` switch to `elixirc_paths` (D-15);
  - fix the readability nits (D-22).
- **J-10 (view models)** covers:
  - a `Paths.load/1` snapshot with a pure `ProgressView`;
  - `Planning.Gap.counts/1`, shared with `ApiJSON`;
  - `Planning.Layout.path_rows/2`;
  - `Paths.stage_facts/1` with `SwitchbackWeb.Stages.marks`;
  - `PageContext.assign`;
  - `today` passed in as an attr.
- **J-11 (change tracking)** covers:
  - no `lede(assigns)`;
  - no constants assigned in render;
  - `:key` on route rows and step groups only;
  - typed attrs and named streams;
  - a pin-and-patch helper;
  - `SwitchbackWeb.Format`;
  - the design-system allowlists updated, never deleted;
  - T-12 applied as a rule to every test the restyle touches: assert on data fragments or `data-` attributes, not prose.
- **J-17 (SRP extractions)** covers:
  - `GitHub.Client`;
  - a `Loop.Run` struct;
  - `ImportRun`;
  - a `Handoff` module;
  - coach tools grouped by context;
  - copy moved out of the contexts.

**Not recommended**, as over-engineering traps in the rubric:
- a `Coach.Client` behaviour (D-9);
- a Mox layer;
- adopting the Boundary library before the deadline;
- blanket `@spec` on `defp`;
- `:key` on every comprehension;
- `assign_async` for the millisecond-fast SQLite page loads.

## Signatures

| Member | Verdict | Notes |
|---|---|---|
| Chair (researcher) | SIGN | |
| Domain architect | SIGN | Non-blocking nit: the J-1 gain wording, now applied. |
| Web architect | SIGN | No dissent on J-9 being "before, if time". Added the J-13 detail: plain changesets from the contexts, with `to_form(..., action: :validate)` in the LiveView. |
| Test architect | SIGN | Non-blocking notes on J-9 (flip the no-token test, a red run for the e2e test) and J-11 (T-12 as a rule), both now applied. |
