# Code quality rubric: Elixir, Phoenix and LiveView (December 2026)

This rubric scores an Elixir 1.20 / Phoenix 1.8 / LiveView 1.2 / Ecto app.
Each criterion cites a primary source, checked on 7 Dec 2026 against these versions:
Elixir 1.20.5, Phoenix 1.8.17, LiveView 1.2.15, Ecto 3.15, Credo 1.7.19, Req 0.7.5, Mox 1.3.2 and StreamData 1.4.
Hexdocs now redirects `hexdocs.pm/<pkg>/…` to `<pkg>.hexdocs.pm/…`. Either form works.

## How to score

- Score each category 0–10. Half points are allowed. Overall = Σ (weight × score) / 10, out of 100.
- Every score needs evidence: at least two `file:line` references, at least one of them a strength.
- Anchors describe whole-codebase states. Pick the nearest anchor, then move up or down by the criteria.
- **Blocker cap:** some findings cap their category at 5, whatever else is true:
  - data reachable without the owner's scope;
  - atoms created from untrusted input;
  - a secret or personal data written to logs;
  - an error on a write path that is swallowed, meaning neither returned nor logged. A logged, deliberate degrade is scored under E1/E2 instead.
- Judge against Elixir idiom, not OOP habit. See the traps section before recommending a fix.

| # | Category | Weight |
|---|---|---|
| 1 | Architecture and boundaries | 14 |
| 2 | SOLID as it maps to Elixir | 10 |
| 3 | Elixir idioms and anti-patterns | 12 |
| 4 | Phoenix and LiveView practice | 12 |
| 5 | Data and Ecto | 8 |
| 6 | Error handling and resilience | 10 |
| 7 | Readability | 10 |
| 8 | Types and specs | 6 |
| 9 | Testing | 13 |
| 10 | Tooling and maintainability | 5 |
| | **Total** | **100** |

## 1. Architecture and boundaries (14)

- **3:** LiveViews call `Repo` and hold business rules. Contexts are thin CRUD wrappers or god modules. Core modules reach into the web layer. GenServers organise code.
- **6:** Contexts exist and the web layer mostly uses them. There are leaks: a query in a LiveView, a context over ~800 lines with several jobs, or one core-to-web call.
- **8:** A pure functional core sits under an imperative shell. Contexts are the only public API to data. Dependencies point one way: web → contexts → core. External services sit behind one boundary module. Exceptions are rare and documented.
- **10:** As 8, plus boundaries are checked by a tool (the Boundary library, or an xref/test guard in CI), and every context states its responsibility in its moduledoc.

**Criteria:**
- **A1** The web layer calls context functions only. No `Repo`, `Ecto.Query` or schema internals in LiveViews, controllers or components. [Phoenix: Your first context](https://phoenix.hexdocs.pm/your_first_context.html)
- **A2** Business rules live in pure functions: no Repo, HTTP, process or clock calls inside them. The shell does the I/O. [Designing Elixir Systems with OTP (Gray, Tate)](https://pragprog.com/titles/jgotp/designing-elixir-systems-with-otp/)
- **A3** The core never depends on the interface layer: no `*Web` modules, routes or HEEx in the core. The interface normalises input, and the core makes the business checks. [Jurić, Core and Interface](https://medium.com/very-big-things/towards-maintainable-elixir-the-core-and-the-interface-c267f0da43), [Jurić, Boundaries](https://medium.com/very-big-things/towards-maintainable-elixir-boundaries-ba013c731c0a)
- **A4** Contexts are cohesive and plainly named. Cross-context work calls the other context's public functions, and any deliberate data coupling is stated. [Phoenix: Cross-context boundaries](https://phoenix.hexdocs.pm/cross_context_boundaries.html)
- **A5** Processes exist only for runtime needs: concurrency, isolation or state. Each one is supervised, and its API is wrapped in one module. [Process anti-patterns](https://elixir.hexdocs.pm/process-anti-patterns.html)
- **A6** (score-10 differentiator) Boundary rules are enforced at compile time. [Boundary](https://boundary.hexdocs.pm/Boundary.html)

## 2. SOLID as it maps to Elixir (10)

Fairness note: map S to modules and contexts, O to behaviours, protocols and data-driven dispatch, I to small behaviours, and D to config- or argument-injected adapters.
L is "an ill fit … very much rooted in the OO world" ([McFadyen, ElixirConf EU 2018](https://www.simplybusiness.co.uk/about-us/tech/2018/07/notes-from-elixirconf-eu-2018-part-2/)). Score L only as substitutability of behaviour implementations, and give credit for referential transparency (pure functions) in its place.

- **3:** Modules change for several reasons, such as rendering plus persistence plus HTTP. Adding a variant means editing `case` statements in several files. The HTTP client is hard-wired into business code.
- **6:** The main external dependency sits behind a behaviour or an injected transport. Some modules still carry two or more jobs, and extension points are ad hoc: a list of names repeated in several places, or a catch-all dispatcher.
- **8:** Each module has one reason to change. Variation points are behaviours, protocols or data tables. Implementations honour the callback contract. Adapters are injected.
- **10:** As 8, plus each behaviour's implementations (real and test) share a contract test, and there are no speculative abstractions.

**Criteria:**
- **S1** SRP: a module's moduledoc can state its single job in one sentence. Telemetry, formatting and persistence are not tangled together. [Averyanov, Why SOLID may be useful in Elixir](https://dev.to/savonarola/why-solid-may-be-useful-for-you-in-elixir-58me)
- **S2** OCP: a new variant means a new module, a new clause in one place, or a new data entry. It never means coordinated edits across files. No "unrelated multi-clause function". [Design anti-patterns](https://elixir.hexdocs.pm/design-anti-patterns.html), [Averyanov](https://dev.to/savonarola/why-solid-may-be-useful-for-you-in-elixir-58me)
- **S3** LSP: every implementation of a behaviour returns the same shapes and error vocabulary, and test doubles return nothing production cannot. `@impl true` is on every callback. [Typespecs and behaviours](https://elixir.hexdocs.pm/typespecs.html)
- **S4** ISP: behaviours are small, with only the callbacks callers need ("use behaviours to keep interfaces small and focused"). [McFadyen notes](https://www.simplybusiness.co.uk/about-us/tech/2018/07/notes-from-elixirconf-eu-2018-part-2/)
- **S5** DIP: business code depends on a behaviour, or on a transport injected from config (`plug: {Req.Test, name}`). Tests swap it with Mox or a `Req.Test` plug, never by redefining modules. Give full credit to an injected Req transport when HTTP is the only seam. [Valim, Mocks and explicit contracts](https://dashbit.co/blog/mocks-and-explicit-contracts), [Req.Test](https://req.hexdocs.pm/Req.Test.html)
- **S6** Do not penalise a plain module with one implementation and no test seam. An abstraction needs a second caller or a test boundary to earn its keep. [Valim](https://dashbit.co/blog/mocks-and-explicit-contracts)

## 3. Elixir idioms and anti-patterns (12)

- **3:** Several official anti-patterns recur: `try/rescue` for expected errors, `String.to_atom` on input, `map[:key]` on required keys, boolean-flag soup, GenServers used for code organisation.
- **6:** Mostly idiomatic. There are a handful of anti-patterns off the critical path, and some defensive nil checks.
- **8:** The code is assertive: pattern matching in function heads, structs for domain data, tagged tuples and `with` for happy paths. Any anti-pattern is isolated and has a reason.
- **10:** Nothing from the four official catalogues in `lib/`. A reviewer cannot find a non-idiomatic construct.

**Criteria:**
- **I1** Code is assertive. Required keys use `map.key` or a pattern, never `map[:key]`, and there are no nil checks for impossible states. [Code anti-patterns](https://elixir.hexdocs.pm/code-anti-patterns.html), [Valim, Writing assertive code](https://dashbit.co/blog/writing-assertive-code-with-elixir)
- **I2** No atoms are built from untrusted input: params, JSON keys or model output. Use `String.to_existing_atom/1` or an explicit map. [Code anti-patterns: Dynamic atom creation](https://elixir.hexdocs.pm/code-anti-patterns.html)
- **I3** Domain data is modelled with structs and atoms, not raw strings or overlapping booleans. [Design anti-patterns: Primitive and Boolean obsession](https://elixir.hexdocs.pm/design-anti-patterns.html)
- **I4** Each function has one return shape, with no option-dependent return types. [Design anti-patterns: Alternative return types](https://elixir.hexdocs.pm/design-anti-patterns.html)
- **I5** `with` has no catch-all `else` that hides which step failed. Errors are normalised in the step functions. [Code anti-patterns: Complex else clauses in with](https://elixir.hexdocs.pm/code-anti-patterns.html)
- **I6** Long parameter lists (more than about 5) are grouped into a struct, map or keyword options. [Code anti-patterns: Long parameter list](https://elixir.hexdocs.pm/code-anti-patterns.html)
- **I7** No macros or `use` where a function or `import` would do, and no `Module.concat` on runtime values. [Meta-programming anti-patterns](https://elixir.hexdocs.pm/macro-anti-patterns.html)

## 4. Phoenix and LiveView practice (12)

- **3:** Authorisation is enforced only in the UI. LiveComponents are used to split templates. Blocking HTTP calls run in `mount` or `handle_event`. `assigns` is passed wholesale to helpers.
- **6:** Function components and `on_mount` auth are in place, but some blocking work remains in callbacks, or an async path lacks a loading or error state.
- **8:** Function components declare `attr` and `slot`. Slow work runs in `assign_async` or `start_async` and renders all its states. Every event re-checks ownership through a scoped context call. Collections are handled correctly. A page updates when the data it shows changes elsewhere.
- **10:** As 8, plus no change-tracking pitfalls, no expensive work on the disconnected render, and no private view that can mount without its auth `on_mount` check.

**Criteria:**
- **P1** Context functions on user data take the scope first and filter by it ("CRUD operations must be properly scoped"). [Phoenix 1.8: Scopes](https://phoenix.hexdocs.pm/scopes.html)
- **P2** Authorisation runs in `mount/3`, `handle_params/3` and every `handle_event/3`, and payloads are treated as untrusted. Shared checks live in `on_mount`, attached to the `live_session` or to each private LiveView. Both are documented. Score whether every private view enforces scope, not how many sessions exist. [LiveView security model](https://phoenix-live-view.hexdocs.pm/security-model.html)
- **P3** Function components are preferred. LiveComponents appear only to hold state plus events ("Avoid using LiveComponents merely for code organization"). [Phoenix.LiveComponent](https://phoenix-live-view.hexdocs.pm/Phoenix.LiveComponent.html)
- **P4** Components declare `attr`/`slot`, which gives compile-time call-site checks and generated docs. [Phoenix.Component](https://phoenix-live-view.hexdocs.pm/Phoenix.Component.html)
- **P5** Slow or external work goes through `assign_async`/`start_async`, with loading, ok and failed states rendered. The task captures only the values it needs, never the socket. [Phoenix.LiveView: async operations](https://phoenix-live-view.hexdocs.pm/Phoenix.LiveView.html)
- **P6** Streams are used for large or unbounded collections. Small fixed lists as plain assigns are fine. [Phoenix.LiveView stream/4](https://phoenix-live-view.hexdocs.pm/Phoenix.LiveView.html)
- **P7** Templates do not compute variables, and helpers do not receive the whole `assigns` map. [Assigns and HEEx: pitfalls](https://phoenix-live-view.hexdocs.pm/assigns-eex.html)
- **P8** Callbacks stay thin: they turn an event into a context call and assign the result, with no business rules in `handle_event`. [Jurić, Core and Interface](https://medium.com/very-big-things/towards-maintainable-elixir-the-core-and-the-interface-c267f0da43)

## 5. Data and Ecto (8)

- **3:** Validation happens in the UI only. Uniqueness is enforced only in code. Owner IDs are `cast` from params. Multi-step writes run without a transaction. There are N+1 queries.
- **6:** Changesets validate input, but some database constraints are missing, or there is an occasional N+1 or a preload in a template.
- **8:** Changesets are written per use case. `cast` covers only user-editable fields. Database constraints are mirrored by `*_constraint` calls. Writes are atomic. Preloads happen in the context.
- **10:** As 8, plus reversible migrations, indexes on foreign keys and lookup columns, and validated embedded schemas for JSON snapshots.

**Criteria:**
- **D1** `cast/4` is for external input only. Programmatic fields, such as owner IDs and derived values, are set with `put_change` or on the struct. [Ecto.Changeset](https://ecto.hexdocs.pm/Ecto.Changeset.html)
- **D2** Integrity lives in the database: unique, foreign-key and check constraints, each paired with its changeset `*_constraint` ("constraints rely on the database and are always safe"). [Ecto.Changeset](https://ecto.hexdocs.pm/Ecto.Changeset.html)
- **D3** Multi-step writes are atomic, using `Repo.transact/2` or `Ecto.Multi`. `transaction/2` is deprecated in Ecto 3.15. [Ecto.Repo](https://ecto.hexdocs.pm/Ecto.Repo.html)
- **D4** Associations are preloaded in the context. There are no queries inside `Enum.map` and no lazy loading from templates. [Ecto.Query.preload/3](https://ecto.hexdocs.pm/Ecto.Query.html#preload/3)
- **D5** Structured JSON uses `embedded_schema` or `embeds_*` with its own changeset, not free-form maps. [Ecto.Schema](https://ecto.hexdocs.pm/Ecto.Schema.html)
- **D6** Migrations are reversible: `change/0` uses only reversible commands, and anything else has `up`/`down` or `execute/2`. [Ecto.Migration](https://ecto-sql.hexdocs.pm/Ecto.Migration.html)

## 6. Error handling and resilience (10)

- **3:** Errors are swallowed (`_ -> nil`, `rescue _ ->`). External calls have no timeouts. Failures show as a blank UI or raw exception text.
- **6:** Tagged tuples are used at most boundaries, but some errors are swallowed or logged without context. Retries are missing or unbounded.
- **8:** Expected failures are `{:error, reason}` from a closed set, each mapped to a user message. Unexpected failures crash under supervision. External calls have timeouts and bounded retries. Every failure state is rendered.
- **10:** As 8, plus external calls are instrumented without secrets or personal data, and every failure branch has a stubbed test.

**Criteria:**
- **E1** Expected errors are tagged tuples, and `raise`/`rescue` is not used for control flow ("Exceptions for control-flow"). [Design anti-patterns](https://elixir.hexdocs.pm/design-anti-patterns.html)
- **E2** Unexpected states crash and are supervised. There is no blanket `rescue` and no catch-all clause returning `nil` or `:ok`. [Valim, assertive code](https://dashbit.co/blog/writing-assertive-code-with-elixir), [LiveView error handling](https://phoenix-live-view.hexdocs.pm/error-handling.html)
- **E3** Expected errors reach the UI as flash messages or inline states. LiveView crashes are kept for the truly unexpected. [LiveView error handling](https://phoenix-live-view.hexdocs.pm/error-handling.html)
- **E4** HTTP calls set explicit timeouts and bounded retries. Req's default `:safe_transient` retries only GET/HEAD, so a POST to a model API needs a deliberate choice. [Req.Steps retry](https://req.hexdocs.pm/Req.Steps.html)
- **E5** Async and background work runs under `Task.Supervisor` or `start_async`. There is no bare `spawn`. [Process anti-patterns: Unsupervised processes](https://elixir.hexdocs.pm/process-anti-patterns.html)
- **E6** `!` variants raise and non-bang variants return tuples, following `get`/`fetch`/`fetch!` semantics. [Naming conventions](https://elixir.hexdocs.pm/naming-conventions.html)
- **E7** Logs and telemetry carry context but no tokens, keys or sensitive personal data. [OWASP Logging Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html)

## 7. Readability (10)

- **3:** Functions run over 50 lines with nesting three or more deep. Names are vague. Comments narrate the code. There are no moduledocs.
- **6:** Mostly clear, but a few long functions or deep `case` nests remain, and documentation is uneven.
- **8:** Functions are short and stay at one level of abstraction. Function heads match patterns instead of nesting conditionals. Pipes start from a bare value. Naming conventions are kept. Public modules have docs, and comments say why.
- **10:** The code reads like the domain, a newcomer finds any feature from module names alone, and pure helpers carry doctests.

**Criteria:**
- **R1** Names follow convention: `?` for booleans, `is_` only for guards, `!` for raising variants, `size` vs `length`. [Naming conventions](https://elixir.hexdocs.pm/naming-conventions.html)
- **R2** Size and nesting stay within Credo's defaults (Nesting max 2, CyclomaticComplexity, FunctionArity) with no blanket disables. [Credo Refactor.Nesting](https://credo.hexdocs.pm/Credo.Check.Refactor.Nesting.html)
- **R3** Each function works at one level of abstraction ("Keep the left margin skinny"). [Designing Elixir Systems with OTP](https://pragprog.com/titles/jgotp/designing-elixir-systems-with-otp/)
- **R4** Pipelines start from a bare value, with no single-step pipes. Branching uses multi-clause heads instead of nested `if`/`case`. [Elixir style guide](https://github.com/christopheradams/elixir_style_guide)
- **R5** Public modules and functions carry `@moduledoc`/`@doc`, internal modules are `@moduledoc false`, and comments explain why, never what. [Writing documentation](https://elixir.hexdocs.pm/writing-documentation.html), [Code anti-patterns: Comments overuse](https://elixir.hexdocs.pm/code-anti-patterns.html)
- **R6** Function heads extract only what patterns and guards need. Everything else is bound in the body. [Code anti-patterns: Complex extractions in clauses](https://elixir.hexdocs.pm/code-anti-patterns.html)

## 8. Types and specs (6)

Context: Elixir 1.20 infers types for all constructs and type-checks code without annotations ([v1.20 release](https://elixir-lang.org/blog/2026/06/03/elixir-v1-20-0-released)).
Typespecs "may be phased out" as set-theoretic signatures arrive ([Typespecs](https://elixir.hexdocs.pm/typespecs.html), [Gradual types](https://elixir.hexdocs.pm/gradual-set-theoretic-types.html)).
Today a `@spec` is documentation and Dialyzer input, not compiler input. Score its precision and coverage of the public API, not its volume.

- **3:** No structs or types for core domain data, compiler type warnings present, or specs that contradict the code.
- **6:** Specs on some public functions, domain types partly modelled, and zero compiler warnings.
- **8:** Every behaviour callback and the public functions of contexts and core modules have accurate specs, and domain structs have `@type t`. It compiles warning-free on 1.20.
- **10:** As 8, plus `@typedoc` on key domain types, `@opaque` where internals must stay hidden, and no `any()` where the shape is known.

**Criteria:**
- **T1** Zero type-checker warnings, with `mix compile --warnings-as-errors` in the gate. [Elixir v1.20 release](https://elixir-lang.org/blog/2026/06/03/elixir-v1-20-0-released)
- **T2** Every behaviour has precise `@callback` specs, and every implementation marks callbacks `@impl true`. [Typespecs](https://elixir.hexdocs.pm/typespecs.html)
- **T3** Public context and core functions have `@spec`, and domain structs have `@type t`. Credo's opt-in Specs check covers public functions only by default. [Credo Readability.Specs](https://credo.hexdocs.pm/Credo.Check.Readability.Specs.html)
- **T4** Specs are accurate: no lying return types, and `no_return()` only for functions that never return. [Typespecs](https://elixir.hexdocs.pm/typespecs.html)
- **T5** Specs on `defp` are not required. Do not penalise their absence. [Gradual set-theoretic types](https://elixir.hexdocs.pm/gradual-set-theoretic-types.html)

## 9. Testing (13)

- **3:** Tests are few and target private helpers. The network is called for real. `Process.sleep` is used for synchronisation. Assertions match raw HTML strings.
- **6:** The happy paths are covered, but failure branches are patchy. Some tests are coupled to internals, or `async` is off without a reason.
- **8:** The pure core is tested async through public functions. Contexts are tested on the SQL sandbox. External services are stubbed at their behaviour (Mox or `Req.Test`). LiveViews are tested by element ID. Failure branches are covered, with no sleeps.
- **10:** As 8, plus:
  - property tests guard core invariants;
  - a shared contract test runs against every adapter;
  - a few browser e2e tests cover the critical flows;
  - every test guards a real behaviour.

**Criteria:**
- **Q1** Tests exercise public APIs (context functions, LiveView events), not internals. Interface tests complement core tests and do not duplicate them. [Jurić, Testing](https://medium.com/very-big-things/towards-maintainable-elixir-testing-b32ac0604b99)
- **Q2** HTTP is stubbed with `plug: {Req.Test, name}` or Mox on a behaviour ("mock as a noun"). Expectations use `verify_on_exit!`, and there is no global module patching. [Req.Test](https://req.hexdocs.pm/Req.Test.html), [Mox](https://mox.hexdocs.pm/Mox.html)
- **Q3** `async: true` wherever no global state is touched, and always for pure-core tests. SQLite DB tests may run `async: false`, since only PostgreSQL supports a concurrent sandbox. [ExUnit.Case](https://ex-unit.hexdocs.pm/ExUnit.Case.html), [SQL Sandbox](https://ecto-sql.hexdocs.pm/Ecto.Adapters.SQL.Sandbox.html)
- **Q4** No `Process.sleep` for synchronisation. Use `assert_receive`, monitors and `render_async/2`. [Phoenix.LiveViewTest](https://phoenix-live-view.hexdocs.pm/Phoenix.LiveViewTest.html)
- **Q5** LiveView tests assert with `element/3` and `has_element?/3` on stable IDs, not on raw HTML. [Phoenix.LiveViewTest](https://phoenix-live-view.hexdocs.pm/Phoenix.LiveViewTest.html)
- **Q6** Property tests cover core invariants with wide input spaces, such as parsers, graph algorithms and scoring. [StreamData ExUnitProperties](https://stream-data.hexdocs.pm/ExUnitProperties.html)
- **Q7** Every external failure mode has a test: timeout, transport error, 4xx/5xx and a malformed body. `Req.Test.transport_error/2` covers network failures. [Req.Test](https://req.hexdocs.pm/Req.Test.html)
- **Q8** Tests read well: `describe` per function or behaviour, named setups instead of nesting, and one behaviour per test. [ExUnit.Case](https://ex-unit.hexdocs.pm/ExUnit.Case.html)

## 10. Tooling and maintainability (5)

- **3:** No formatter check, Credo absent or ignored, a build with warnings, and no single gate.
- **6:** Format and Credo run locally, but checks are disabled without reasons, or the gate skips a step.
- **8:** One `mix precommit` (or CI) step runs compile `--warnings-as-errors`, the unused-deps check, format and tests, and `credo --strict` is clean.
- **10:** As 8, plus Sobelow is triaged, there are no compile-connected cycles, and the README's architecture section matches the tree.

**Criteria:**
- **M1** `mix format --check-formatted` is clean. The formatter supersedes manual layout rules. [Elixir style guide](https://github.com/christopheradams/elixir_style_guide)
- **M2** `mix credo --strict` is clean, and every inline disable is justified. [Credo config](https://credo.hexdocs.pm/config_file.html)
- **M3** There are no compile-connected cycles in `mix xref graph --label compile-connected` ("The biggest concern are the transitive compile time dependencies"). [Mix.Tasks.Xref](https://mix.hexdocs.pm/Mix.Tasks.Xref.html)
- **M4** Sobelow findings are fixed or triaged. [Sobelow](https://sobelow.hexdocs.pm/readme.html)
- **M5** Dependencies are minimal, scoped (`only: [:dev, :test]`) and locked. [Library guidelines: dependency handling](https://elixir.hexdocs.pm/library-guidelines.html)

## What judges and senior reviewers notice first

1. **Open one LiveView.** Is it a thin shell over context calls, or does it hold rules, queries and HTTP? A file over 600 lines gets noticed at once.
2. **The context API shape:** scope-first arguments, `{:ok, _} | {:error, reason}` returns, and a moduledoc that says what the context owns.
3. **The gate:** do `mix precommit`, `credo --strict` and a warning-free compile pass on the first try, and is the test suite green and quick?
4. **Swallowed errors:** grep for `rescue`, `_ -> nil`, `{:error, _} -> :ok` and `catch`. Each one costs credibility unless it carries a reason.
5. **Untrusted input:** `String.to_atom`, `map[:key]` on model or JSON output, and missing ownership checks in `handle_event`.
6. **The test seams:** external calls stubbed at a behaviour or `Req.Test`, no sleeps, and test names that state behaviour.
7. **Duplication across layers:** the same list of names or the same rule in two or three places signals an OCP break.
8. **Does the README's architecture match the tree?** A clear functional-core story that holds up in code is the single strongest signal.

## Over-engineering traps (do not recommend these)

- **OOP-style SOLID:**
  - a behaviour for every module with one implementation;
  - repository or service-object layers wrapping `Repo`;
  - inheritance-like `use` hierarchies.

  Add a behaviour only at a real variation point or test seam ([Valim](https://dashbit.co/blog/mocks-and-explicit-contracts)).
- **Blanket `@spec` on `defp`, or a new Dialyzer gate added in the final days.** Specs are docs, and the 1.20 checker already runs on every compile.
- **A GenServer per domain concept.** This is "Code organization by process" ([Process anti-patterns](https://elixir.hexdocs.pm/process-anti-patterns.html)).
- **LiveComponents for layout, or streams for short fixed lists.** Both add surface for no gain ([LiveComponent](https://phoenix-live-view.hexdocs.pm/Phoenix.LiveComponent.html)).
- **Umbrella apps, micro-contexts, or the Boundary library adopted the day before a deadline.** Splitting one god context along its real seams is enough. Enforcement tooling is a "later" item.
- **Macros or `use` DSLs to save a few lines of repetition** ([Meta-programming anti-patterns](https://elixir.hexdocs.pm/macro-anti-patterns.html)).
- **Mocking internal modules.** Mock only external boundaries. Do not use Mox where a `Req.Test` stub already covers the seam.
- **Coverage padding.** Every test must guard a real behaviour.
- **Wrapping infallible functions in `{:ok, _}`.** That is the inverse of "Alternative return types".
- **Pushing config injection onto values that never vary.**
- **Comments on every function.** Docs belong on the public API. Comments explain only a non-obvious why.
