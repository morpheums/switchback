# Test Strategy

## Test Framework
- ExUnit (ships with Elixir): `test/test_helper.exs:1` (`ExUnit.start()`).
- `Phoenix.ConnTest`: `test/support/conn_case.ex:28-29`.
- `Phoenix.LiveViewTest` with `LazyHTML` for assertions: `mix.exs:50` (`lazy_html`, test only), `AGENTS.md` "LiveView tests". No LiveView test exists yet.
- Ecto SQL sandbox in manual mode: `test/test_helper.exs:2`, pool set at `config/test.exs:11`.
- Planned, not installed (design 7, 12): `stream_data` 1.4.0 for properties; `Req.Test` (part of `req` 0.7.5) for HTTP stubs.

## Test Location
- Separate `test/` tree mirroring `lib/`: `test/switchback_web/controllers/*_test.exs`. Support code in `test/support/`, compiled only in test (`mix.exs:35`).
- Files end in `_test.exs`.
- Existing tests (generator output, 5 tests):
  - `test/switchback_web/controllers/page_controller_test.exs` (asserts the generator home page text; goes when the home page is replaced)
  - `test/switchback_web/controllers/error_html_test.exs`
  - `test/switchback_web/controllers/error_json_test.exs`

## Test Types Present
- [x] Unit (controller and error-view tests only)
- [ ] Integration
- [ ] E2E
- [ ] Snapshot
- [ ] Property-based

Required by the design (section 7, "Tests"); none exists yet:
- **Planning core**: unit tests, doctests, and two StreamData properties: the order always respects hard prerequisites; planning twice gives the same plan.
- **Coach**: one test per row of the failure table (design 5.7), using `Req.Test` stubs with `plug: {Req.Test, Switchback.Coach.Anthropic}`. Test names are listed in the README (design 8, 15).
- **Key safety**: a test captures the logs of a failing call and asserts the API key is absent (design 6.3).
- **Intake**: synthetic GitHub fixtures, including partial failure and rate limit. No real person's data.
- **LiveView**: one test per capability, using element ids and `render_async`. The sticky coach is reached with `find_live_child/2`.
- **Overlay data**: every name resolves and prerequisites are acyclic (design 13).

## Coverage Tool
- Built-in `mix test --cover` (Erlang `:cover`); no coverage config in `mix.exs`, so the default 90% threshold applies and the command currently exits non-zero.
- Measured at discovery: **29.28% total**, 5 tests passing in 0.04 s. The number describes generator boilerplate and means little.
- No coverage gate is planned in the design. Do not add one.

## Test Commands
- `mix test`: creates and migrates the test database, then runs the suite (`mix.exs:87`).
- `mix test test/path/to/file_test.exs`: one file. `mix test --failed`: reruns failures (`AGENTS.md` "Mix guidelines").
- `mix format --check-formatted`: format gate.
- `mix compile --warnings-as-errors`: compile gate; type-checker warnings fail it too (design 12).
- `mix precommit`: compile with warnings as errors, `deps.unlock --unused`, `format`, `test`, in the test env (`mix.exs:28-32,95`). To be extended with `credo --strict` once Credo is installed.
- Nazgul scoping: `project.test_roots` is `["test"]` and `project.test_filter_template` is `{filter}`, where the filter is a test file path (for example `test/switchback/planning/gap_test.exs`), because `mix test` scopes by path.

## Fixtures & Mocks
- `Switchback.DataCase` (`test/support/data_case.ex`): sandbox owner per test (`:38-41`), `errors_on/1` helper (`:51-57`).
- `SwitchbackWeb.ConnCase` (`test/support/conn_case.ex`): builds a conn and sets up the sandbox (`:34-37`).
- No fixtures or factories yet.
- Rules for what comes next:
  - **Database tests are not async on SQLite**; pure tests are (`use ExUnit.Case, async: true`). The generator's `async: true` on `error_html_test.exs:2` and `error_json_test.exs:2` is safe only because those tests never touch the database.
  - HTTP is stubbed with `Req.Test`; stubs are found through `$callers` and `$ancestors`, so tasks started with `start_async` see them (design 12).
  - The retry function takes its sleep function as an argument; tests pass one that returns at once. **No `Process.sleep` in tests** (design 7; `AGENTS.md` "Test guidelines").
  - Start processes with `start_supervised!/1`; wait with `Process.monitor/1` and `assert_receive {:DOWN, ...}`.
  - Coach fixtures are key-free request and response bodies written by the owner's smoke command (design 6.3). Until they exist, fixtures are hand-written from the API reference and marked as such.
  - Tests never need, read or set an API key.

## CI Integration
- None detected: there is no `.github/workflows/`.
- Planned (design 7): GitHub Actions, `erlef/setup-beam@v1`, OTP 29, Elixir 1.20.5, running `mix format --check-formatted`, `mix compile --warnings-as-errors`, `mix credo --strict`, `mix test`. Plus a tracked git commit hook that scans staged changes for key patterns, home paths and emails, checks `Decision: Dn` trailers against the work log, and keeps the work log under 200 lines.
