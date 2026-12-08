# Test-suite quality review

Reviewer: test architect. Read-only review on 7 Dec 2026. No mix commands were run.
Scope: `test/**` (93 files, about 18.8k lines, 1,001 `test`/`property` blocks), `test/support/**`, `mix.exs` aliases, `config/test.exs`, `.github/workflows/ci.yml`, `.credo.exs`, `.formatter.exs`, `.githooks/`.
Yardstick: the design's section 7, `AGENTS.md`, and the owner rule that every test must guard a real behaviour.

## Scores

| # | Area | Score | Justification |
|---|---|---|---|
| 1 | Seams and design | 8 | Tests go through public contexts (`Learners`, `Paths`, `Tools.dispatch/3`). Learner state is never inserted around the contexts. HTTP is stubbed at the Req layer, and `sleep:`, `now:` and `notify:` are injected. Missing: a shared fixtures module, so setup and stub helpers are copied into many files. |
| 2 | Coverage of risk | 8 | Every failure-table row has a test, most at two layers (pure, then HTTP or LiveView). 19 StreamData properties, including both that the design requires, plus doctests on every planning module. Cross-learner isolation and key leaks are tested. Gaps: a change made elsewhere is tested as refreshing only Learning path, which hid W-1 (T-15). The API fixtures were never recorded, though design 6.3 requires it (T-7). e2e and live never run in CI. *Revised from 9 after the web architect's challenge.* |
| 3 | Isolation and speed | 7 | No sleeps at all. `async` follows the design (DB tests false, pure tests true). Every app-env change is restored with `on_exit`. The e2e tests wait on `.phx-connected` and on animations. Weak spots: about 20 `assert_receive` calls use the 100 ms default on cross-process messages, and the DB suite is serial with no partitioning. |
| 4 | Readability | 8 | Test and describe names read as specifications. Asserts pattern-match, and there are 757 `has_element?` calls against 3 raw `render =~` matches. Weak spots: helper duplication, loops inside tests, and a few hacks (`apply/3`, `Process.get` to dodge the type checker). |
| 5 | Anti-patterns | 8 | No over-mocking: there is no Mox, and Req.Test stubs the real HTTP path. Problems: 20 `Req.Test.expect` calls are never verified, a few tests assert their own fixtures or act as change detectors, and some assertions are tied to copy. |
| 6 | Tooling | 7 | `precommit` runs `credo --strict`. CI matches the design, with pinned action SHAs. The commit gate has its own tests. Missing: `--warnings-as-errors` for test files and an unused-deps check in CI. Credo's `UnsafeToAtom` is off although the code would pass it. |

## Strengths worth keeping

- **Failure table through the real HTTP path.** `test/switchback/coach/anthropic_test.exs:174-279` covers rows 1 to 7 with Req.Test stubs. They count requests and capture the injected `sleep`, for example `assert_received {:slept, 30_000}` at `:207`. The pure policy is pinned separately in `retry_test.exs:9-83`, and the UI side in `coach_live_test.exs:423-628`.
- **Simulated clock for the deadline.** `loop_test.exs:222-238` advances an Agent clock inside the stub, so the deadline test needs no wall time.
- **Required properties, plus stronger ones.** `planner_property_test.exs:61-92` covers hard prerequisites, determinism and input-order invariance. Monotonicity properties sit in `estimate_test.exs:119-150`, `schedule_property_test.exs:65` and `planning_property_test.exs:101-121`.
- **Write failures from the real database.** A SQLite trigger is created inside the sandbox transaction, for example `import_test.exs:21-26` (`CREATE TRIGGER ... RAISE(ABORT, 'synthetic write failure')`). This tests real error paths without mocking `Repo`, and the rollback undoes it.
- **Security behaviour is tested, not assumed.**
  - Key never logged: `anthropic_test.exs:300-325`.
  - Cross-learner isolation: `api_controller_test.exs:200`, `mcp_controller_test.exs:367`.
  - CV never stored: `start_live_test.exs:267-313`.
  - Token never logged: `mcp_controller_test.exs:443`.
- **Synchronisation without sleeps.** The hang stub monitors the test process (`coach_live_test.exs:56-65`). `Process.monitor` with `assert_receive {:DOWN, ...}` is used as `AGENTS.md` prescribes (`failure_rows_test.exs:95-103`).
- **Expected values come from the context, not hard-coded numbers.** For example `path_live_test.exs:98-114` derives step ids and hours from `Paths.current/1`.
- **Tags and harness kept apart.** `test_helper.exs:1` excludes `:e2e` and `:live`. The live suite has a per-case call budget (`live_case.ex:62-78`). `DemoClock.restore_on_exit/0` (`test/support/demo_clock.ex`) restores the global clock offset.
- **E2E waits on state, not time.** Every journey first asserts `.phx-connected`. Geometry checks wait for `document.getAnimations()` to finish (`e2e/layout_test.exs:11`).

## Findings, ordered by value for effort

The ids stay stable because panel messages cite them, so the list order is T-1, T-2, T-15, T-3, T-7, T-4, and then T-5 onwards.

**T-1. Medium. Isolation/flakiness.** About 20 `assert_receive` calls rely on ExUnit's 100 ms default for messages sent by other processes.
- Evidence: `coach_live_test.exs:295` `send_message(coach, ...); assert_receive {:in_flight, _}`, and also `:308`, `:391`, `:413`, `:736`, `gap_live_test.exs:502` and `versions_test.exs:145`.
- The same file already observed the flake (`coach_live_test.exs:13`: "The default 100 ms flakes when the machine is loaded"), but it patched only `render_async` with local `@await 2_000` constants. These are copied into 3 files, and the literal `2_000` appears in 2 more.
- Why it matters: ExUnit's `assert_receive_timeout` setting is meant for this. LiveViewTest's `render_async`, `assert_patch` and `assert_redirect` read the same setting (`live_view_test.ex:1064`).
- Fix: in `test_helper.exs:1`, `ExUnit.start(exclude: [:e2e, :live], assert_receive_timeout: 1_000)`, then delete the `@await` constants.
- Effort S. Risk: none, because passing tests do not slow down.

**T-2. Medium. Anti-pattern: expectations never verified.**
- Evidence: `Req.Test.expect/3` appears 20 times (`coach_live_test.exs` 13, `loop_test.exs` 5, `start_live_test.exs` 2). `Req.Test.verify_on_exit!/1` is never called.
- Why it matters: an expectation that is never consumed passes silently. For example, `loop_test.exs:163-174` asserts only `{:slept, 5_000}`, not that the second request happened. Req.Test follows Mox semantics, and its docs (and Mox's) pair `expect` with `verify_on_exit!`.
- Fix: add `setup {Req.Test, :verify_on_exit!}` to those three modules.
- Effort S. Risk: low. Any failure it causes is a real gap.

**T-15. Medium. Coverage: "a change made elsewhere updates the open page" is tested on one page only.** (Raised by the web architect, verified.)
- Evidence:
  - Only Learning path has these tests: `path_live_test.exs:643`, `:740` and `:757-758`, plus e2e E4 and E7.
  - No test drives `{:plan_changed, _}` or `:coach_run_ended` into GapLive (`gap_live.ex:293-294`), ProgressLive or ProfileLive (`profile_live.ex:274`).
  - GoalLive subscribes to nothing, and `goal_live_test.exs` has no such test, so the stale-page bug W-1 went unnoticed.
- Why it matters: rubric Q7/Q1 ask that each behaviour be tested at its interface, and the coach changing data under an open page is a core flow of the design.
- Fix: one test per data page (Goal, Gap, Progress, Profile). Each writes through `Paths` or `Learners` (or ends a scripted coach run), then calls `_ = :sys.get_state(view.pid)` and asserts by element id, following `path_live_test.exs:643-660`.
- The Goal test fails today: it is W-1's red run.
- Effort S (about 1 h). Risk: none.

**T-3. Medium. Tooling: warnings in test files pass every gate.**
- Evidence: `mix.exs:94` has `"compile --warnings-as-errors"`, which compiles `lib` and `test/support` only. `ci.yml` runs plain `mix test`.
- Why it matters: warnings in the 93 `.exs` files never fail. That covers unused aliases and variables, deprecations, and Elixir 1.20 type warnings. `mix help test` documents `--warnings-as-errors` for exactly this.
- Fix:
  - `precommit`: `"test --warnings-as-errors"`.
  - CI: `mix test --warnings-as-errors` and `mix deps.unlock --check-unused`.
  - `.credo.exs:131`: move `Credo.Check.Warning.UnsafeToAtom` from disabled to enabled. It is disabled because that is Credo's generated default (`deps/credo/.credo.exs:166-209`), not by a project decision. There are no hits today, and it enforces an `AGENTS.md` rule.
- Effort S. Risk: low. The first run may surface a few warnings to fix.

**T-4. Medium. Design: no shared fixtures, so setup is copied everywhere.**
- Evidence:
  - 65 inline `Repo.insert!(%Skill{...})` across 30 files.
  - 87 calls to `Learners.create_learner()`.
  - `set_goal/…` is defined in 7 files (`path_live_test.exs:40`, `gap_live_test.exs:37`, `progress_live_test.exs:34`, …).
  - `skill/…` is defined in 5 files.
  - `learner_with_goal/…` is defined 3 times (`calendar_controller_test.exs:9`, `api_controller_test.exs:11`, `e2e_case.ex:55`).
  - 15 copies of `init_test_session(conn, %{"learner_id" => ...})`.
- Why it matters: Phoenix's convention is `test/support/fixtures/*_fixtures.ex` (as `phx.gen.context` generates) and a sign-in setup in ConnCase (as `phx.gen.auth`'s `register_and_log_in_user/1` does). A new required Skill field means about 30 edits today.
- Fix: one plain `Switchback.Fixtures` module with `skill_fixture/1`, `scope_fixture/0` and `goal_fixture/2`, plus a `ConnCase.sign_in_learner/1` setup. Migrate the six largest LiveView files now and the rest as they are touched. No ex_machina.
- Effort M. Risk: low, test-only.

**T-5. Low. Readability: coach stub and env helpers copied with drifting semantics.**
- Four ways to script the API:
  - `reply/3` and `count_requests/1` (`anthropic_test.exs:30-46`);
  - `forever/1` and `requests/1` (`loop_test.exs:26-56`);
  - `stub_json/2` and `stub_hang/0` (`coach_live_test.exs:44-65`);
  - `CoachScript.script/1`.
- The save-and-restore of `:anthropic_api_key` and `:coach_run_opts` is repeated in `coach_live_test.exs:18-30`, `start_live_test.exs:20-33`, `gap_live_test.exs:431-438`, `profile_live_test.exs:484-491` and `e2e_case.ex:72-82`.
- The trigger helper is copied in `import_test.exs:21`, `learners_test.exs:205` and `tools_test.exs:405`.
- Fix:
  - Move `stub_json`, `stub_hang` and `count_requests` into `CoachScript`.
  - Move `put_coach_key/1` into a support module that `DataCase`, `ConnCase` and `E2ECase` share, following `DemoClock`.
  - Add `DataCase.fail_inserts_into/2`.
- Effort S–M. Risk: low.

**T-6. Low. Tooling: case templates contradict the SQLite rule.**
- Evidence: `data_case.ex:9-15` and `conn_case.ex:10-16` keep the generator's text, which advertises `async: true` "if you are using PostgreSQL". Nothing stops a DB test from opting in.
- Why it matters: section 7 says "Database tests are not async on SQLite". With a shared sandbox on SQLite, `async: true` gives `Database busy` flakes. `CLAUDE.md` also asks for generator comment blocks to be cut when a file is edited.
- Fix: a one-line moduledoc, plus in `setup_sandbox/1`: `if tags[:async], do: raise ArgumentError, "DB tests run async: false on SQLite"`.
- Effort S. Risk: none, since no DB case is async today.

**T-7. Medium (raised from low). Coverage: the stub contract has never been reconciled.**
- Evidence:
  - Design 6.3 says the smoke run "writes key-free request and response bodies (success, tool use, 401, 429), which become the test fixtures".
  - `fixtures/anthropic.ex:2` still says "Hand-written ... Replace with the recorded ones after the live check".
  - `mix switchback.smoke` writes to `test/support/fixtures/anthropic/live`, which does not exist. The task also records no 429.
- Why it matters:
  - Every coach test trusts these hand-written shapes. Only the excluded live suite checks the real ones.
  - Rubric S3 says test doubles must return nothing production cannot. The rubric's 10 anchor for Testing asks for a contract test.
- Fix: the owner runs `mix switchback.smoke` once and commits the key-free bodies. Then add one test asserting that `Fixture.message()` keys are a subset of the recorded `success.json` keys. Otherwise, reword the moduledoc to name `test/live/` as the contract check.
- Effort S. Recording needs the owner's key.

**T-8. Low. Anti-pattern: tests that assert their own fixtures, and change detectors.**
- Fixture-shape asserts: `live_harness_test.exs:98-116` (word counts of eval fixtures) and `:130-141` (`assert length(cases) == 8`).
- A magic number: `:118-122` (`coach_cases = 7`).
- Source greps: `design_system_test.exs:13-21` (exactly `["core_components.ex", "layouts.ex"]` may use signal red) and `:31-42` (an old-token regex).
- These guard test data and design-system rules, not app behaviour. The two greps will trip on the TASK-112..114 restyle.
- A name that promises more than the test checks: `agent_connect_test.exs:32-41` "the dialog holds no token before the click".
  - Its helper (`:13-15`) reads the live resume token out of the same page's `#copy-resume-link[data-url]`, then refutes it only inside the dialog. The page does hold the token (W-4).
  - With W-4's fix, flip it to "the page holds no token before a click", scoped to the whole view.
- Fix:
  - Derive `coach_cases` from the live modules' tests.
  - **Restyle column:** keep the design-system greps as deliberate allowlists. The restyle commits update them and never delete them. TASK-113 already plans this (`nazgul/tasks/TASK-113.md:123`, "Widen `design_system_test.exs`'s `signal` guard").
  - Leave the README `file:LINE` check (`:165`), because it keeps the docs judges read honest.
- Effort S. Risk: none.

**T-9. Low. Readability: hacks that obscure intent.**
- `planning_property_test.exs:80-94` uses `apply(Planning, :plan, args)` where a direct call would do.
- `retry_test.exs:90-94` hides `:bogus` from the type checker with `Process.get/2`. The 1.20 type checker already proves the guard, so delete the test.
- `failure_rows_test.exs:74` branches on `Process.put/2`'s previous value. Name it, for example `first_call? = is_nil(Process.put(...))`.
- Effort S. Risk: none.

**T-10. Low. Readability: loops inside one test hide which row failed.**
- Evidence: `anthropic_test.exs:183`, `:193`, `:221` and `:248`, and `loop_test.exs:180`, all of the form `for status <- [...] do ... end` inside a single test.
- Why it matters: the first failing row aborts the rest and is reported only as the loop line.
- Fix: the ExUnit idiom is a module-level `for {status, kind} <- [...] do test "failure row 3: #{status} is not retried" ...`. That also gives each status its own named test.
- Effort S. Risk: none.

**T-11. Low. Placement: domain tests in a web file.**
- Evidence: `import_test.exs:162-200` tests `Intake.import/3`, `Intake.problem_text/1` and `Intake.percent/2`, which are pure context functions, from `test/switchback_web/live/`. There is no `test/switchback/intake_test.exs`.
- Fix: move them there. The domain reviewer should note that `problem_text/1` returns UI copy from a context.
- Effort S. Risk: none.

**T-12. Low. Readability: assertions tied to copy.**
- Evidence: 266 `has_element?(view, sel, "text")` calls and about 60 sentence matches, for example `progress_live_test.exs:422` `=~ "Nothing is lost: the finish moved 2 study days."` and `layouts_test.exs:85`.
- Many are specified copy and so count as behaviour: the failure-table messages are in the design. Others are prose.
- LiveViewTest guidance in `AGENTS.md`: "favor testing for the presence of key elements".
- Fix: rule for new and edited tests only. Assert the data fragment ("2 study days") or a `data-` attribute. Do not sweep now.
- Effort S (as a rule). Risk: none.

**T-13. Low. Tooling/coverage: e2e and live never run automatically.**
- Evidence: 31 e2e tests and 12 live tests are excluded from `precommit` and CI (`README.md:106`).
- Fix (later): a `workflow_dispatch` or nightly job running `mix e2e.setup && mix test --only e2e`.
- Effort M. Risk: CI browser flakes.

**T-14. Low. Speed: one fixed test database.**
- Evidence: `config/test.exs:4` has `Path.expand("../switchback_test.db", __DIR__)`. The serial DB suite cannot use `mix test --partitions`, and two runs in one tree collide.
- Fix (later): `"../switchback_test#{System.get_env("MIX_TEST_PARTITION")}.db"`.
- Effort S. Risk: low.

**T-16. Low. Anti-pattern: tests that guard a test-only API.** (Raised by the domain architect, verified.)
- Evidence:
  - `goal_test.exs:237-246` tests `Learners.set_order_preferences/2`, which has no production caller; production writes the order through `set_order/3`.
  - `path_live_test.exs:656`, `:749` and `:870`, and `progress_test.exs:105`, use it as setup.
  - `Paths.store_version/4` has 6 test calls and `Paths.session_state/2` has 17, both with no lib caller.
- Why it matters: the owner rule (every test guards a real behaviour) and rubric Q1.
- Fix, with D-12:
  - Repoint the setup at `set_order/3` or `current_with_version`, and delete `goal_test.exs:237-246`. This is S, before the deadline.
  - Leave the `session_state` sites until later (M).
- **Sequencing:** the D-7 guard (`versions_test.exs:180-214`) itself calls `store_version` and `versions`. Repoint it before D-12 deletes `store_version`.

Accepted with a note, not counted as findings:
- `start_live_test.exs:299-307` reaches into Plug's upload ETS table. It is brittle on a Plug upgrade, but it proves a privacy rule and is commented.
- `coach_live_test.exs:394` sends a raw `{:coach_progress, ...}`. It is the only way to test stale-message dropping.

Counts: high 0; medium 6 (T-1, T-2, T-3, T-4, T-7, T-15); low 10 (T-5, T-6, T-8 to T-14, T-16).

| Timing | Items |
|---|---|
| Before the deadline | T-1, T-2, T-15 (with W-1), T-3, T-6, T-9, T-10, T-11, T-16 (the S part) |
| With the restyle (TASK-112..114) | T-8: update the design-system allowlists, never delete them. T-12: the rule applies to the tests the restyle touches. |
| Later | T-4, plus T-5 (the module may be created now if a restyle-touched test needs it), T-13, T-14, the rest of T-16, and Sobelow (M4: run once and triage; not a new gate) |
| Owner | T-7 (`mix switchback.smoke` needs the key) |

**Guards to keep, not change detectors:** `versions_test.exs:180-214` round-trips a checked credit through the database and is D-7's regression guard. `:216-247` compares in memory only. D-7 should also add one test that inserts a pre-check JSON snapshot row with `Repo.insert_all` and loads it through `Paths`.

## Five highest-leverage improvements for the 1.5 days left

1. **T-1.** One line in `test_helper.exs` for `assert_receive_timeout`, then drop the `@await` constants. This removes the main flake source. About 20 minutes.
2. **T-2.** Add `setup {Req.Test, :verify_on_exit!}` to the 3 modules that use `expect`. About 15 minutes.
3. **T-15 with W-1.** Write the four "change made elsewhere" page tests, then fix GoalLive. The Goal test is the red run. About 1.5 hours.
4. **T-3.** Add `--warnings-as-errors` to `test` in `precommit` and CI, add `deps.unlock --check-unused` to CI, and enable `UnsafeToAtom`. About 30 minutes, plus any warnings it surfaces.
5. **T-6 and T-9.** Add the SQLite async guard and fix the moduledocs in the case templates, delete the type-dodging test, and remove `apply/3`. About 45 minutes. These are the first things a judge sees on opening `test/support`.

After the restyle merges: T-4 in part (`Switchback.Fixtures` and `ConnCase.sign_in_learner/1` in the six largest LiveView files, 2–3 h).

Owner action: T-7 (`mix switchback.smoke` needs the key).

Not before the deadline:
- a Mox or behaviour layer (Req.Test is already the right seam);
- ex_machina;
- the copy sweep (T-12);
- e2e in CI (T-13).

## Cross-boundary: are the architects' refactors safe on today's test seams?

| Proposal | Test seam today | Verdict |
|---|---|---|
| D-1: drop the raise and the `rescue` | `tools_test.exs:399-420` injects a SQLite trigger failure. Ecto then *raises* `Exqlite.Error`; it does not return `{:error, changeset}`. The test asserts `{:ok, _}` and logs `"Exqlite.Error"`. | **Agreed with the domain architect:** a narrow rescue at the Paths storage boundary returns `{:error, :storage}`, and the test stays green. Risk is medium. `prune_waivers` logs instead of crashing, pinned by one new trigger test (`BEFORE UPDATE ON learners`: the page still renders and the line is logged). |
| D-4: split `Paths` with `defdelegate` | 52 test calls to `Paths.current_with_version`, plus `progress_test` and `versions_test`, all on the public API | Safe |
| D-5: tools grouped by module | 66 tests go through `Tools.dispatch/3`, `Tools.names/0` and `ToolSpecs.specs/0`. `mcp_controller_test.exs:157` pins the specs. | Safe when done later |
| D-6: `Snapshot` API | 10 test calls to `progress/3`, `today/3` and `since_last_visit` | Medium, as stated |
| D-7: `SkipCredit` as an embedded schema | `versions_test.exs:180-214` round-trips today's shape through the DB; `:216-247` is in-memory only. No test loads a stored pre-check row. | Keep both as the guard; their literals change from strings to atoms. Add a stored-row test first. Collides with TASK-113's planning-test edits, so later. |
| D-9: `Coach.Client` behaviour | `Loop` already runs the real `Anthropic` client through Req.Test (`loop_test.exs`, `anthropic_test.exs:174-279`). Design 6.3 never asks for a behaviour. | One implementation, with no test seam gained. This is rubric S6 and the traps section: do not do it. |
| D-12: test-only public API | `set_order_preferences` has 7 test calls and `store_version` has 6; S to repoint. `session_state` has 17 test calls and no lib caller; `versions` has 19. | Delete the first two now. Leave the last two for later (M). |
| W-1, W-4, W-6, W-11 | W-1 has no test (T-15). W-4's fix breaks `coming_back_test.exs:95-118` and e2e `resume_link_test.exs:18-30`; the e2e runs by hand only. W-6's "cannot be tested with a fixed date" is overstated: 45 test sites pin the clock through `:clock_offset_days`. W-11's `on_mount` change is guarded by `coach_live_test.exs:77`. | W-4 is M, not S–M. W-6's claim should be softened. |

## Mapping to the rubric (`docs/quality/rubric.md`)

| My area | Rubric category and criteria | Score on the rubric | Basis |
|---|---|---|---|
| 1 Seams and design | 9 Testing: Q1, Q2; 2 SOLID: S5, S6 | feeds 9 | Q1 met: public contexts, `Tools.dispatch`, LiveView events. Q2 partly met: Req.Test is right, but `verify_on_exit!` is missing (T-2). |
| 2 Coverage of risk | 9 Testing: Q6, Q7; 2 SOLID: S3; 6 Errors: E7 | feeds 9 | Q6 and Q7 met (19 properties; every failure row; transport errors). S3 weak: the fixtures were never recorded (T-7). E7 tested (`anthropic_test.exs:300`, `mcp_controller_test.exs:443`, `:563`). |
| 3 Isolation and speed | 9 Testing: Q3, Q4 | feeds 9 | Q3 met under its SQLite fairness clause. Q4 met (no sleeps), with the 100 ms default as the residual risk (T-1). |
| 4 Readability | 9 Testing: Q5, Q8 | feeds 9 | Q5 met (757 `has_element?` against 3 raw matches). Q8 mostly met; the gaps are the loops (T-10) and the duplication (T-4, T-5). |
| 5 Anti-patterns | 9 Testing: the "every test guards a real behaviour" anchor and the coverage-padding trap | feeds 9 | There is no padding. A few fixture asserts and change detectors remain (T-8). |
| 6 Tooling | 10 Tooling: M1, M2, M5 (M3 and M4 belong to the others) | **10 Tooling: 7.5** | Meets the 8 anchor locally (`mix.exs:93-99`). CI lacks the unused-deps check, test warnings pass every gate (T-3), and there is no Sobelow. The tracked commit gate is beyond the rubric. |
| Areas 1–5 together | **9 Testing** | **9 Testing: 8.5** | Meets the 8 anchor in full. Toward 10: properties (yes) and browser e2e (yes, 31). Missing for 10: the contract test (T-7), `verify_on_exit!` (T-2), and refresh coverage (T-15). |
