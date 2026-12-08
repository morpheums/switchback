# Domain code-quality review: `lib/switchback/**` and `lib/mix/tasks/**`

Reviewer: domain architect. Read-only review on 7 Dec 2026, against design sections 6 and 7, AGENTS.md and the official Elixir anti-pattern guides (code, design, process). Evidence that was already measured is used as given: credo --strict is clean and there are no xref cycles. The dependency counts and ABC complexity come from Credo's optional checks.

## Scores

| # | Area | Score | Justification |
|---|---|---|---|
| 1 | Architecture and boundaries | 6.5 | The planning core really is pure: a grep finds no `Repo.`, `Req.`, clock or `utc_now` in `planning/*`, `intake/{signals,evidence,cv}`, `tiers`, `calendar` or `study_days`. It is scope-first throughout and there is no custom process. Against that, `Paths` is a god context, read paths write, Learners queries the `Skills.Skill` schema directly, and view models and copy sit in the domain. |
| 2 | SOLID, mapped to Elixir | 6.0 | Good DIP at the transport through Req.Test plugs injected by config, a pure `Retry` policy, one `Error` type, and changesets split by trust level. Against that, `Coach.Tools` breaks OCP (13 tools in one multi-clause `run/4`), there is no LLM-client behaviour, and `GitHub` does six jobs. |
| 3 | Idioms and anti-patterns | 6.5 | Tagged tuples, `with`, pattern-matched heads, guards and assertive `Map.fetch!` are used well, and no atom is ever made from input. Against that: boolean parameters, `true <- x \|\| {:error, _}` inside `with`, mixed atom and string keys, a stringly-typed skip credit, a raise/rescue pair used for control flow, a nested module, and `Mix.env()` in `lib`. |
| 4 | Readability | 7.0 | Every module has a moduledoc, the docs are precise, doctests exist in the core, and comments are mostly one line. Against that: 7-arity functions in `Loop`, doc lines over 200 characters, one unreadable one-liner, generator boilerplate left in place, and public functions only tests call. |
| 5 | Types and specs | 6.5 | Context APIs and core structs carry specs, and the core structs use `@enforce_keys` with full field types. But 8 Ecto schemas declare `@type t :: %__MODULE__{}`, 34 specs use `term()`, `Paths.progress/3` and `today/3` return `map()`, and `prefs` is an untyped map. |
| 6 | Data and Ecto | 6.5 | Every query filters by `learner_id`, server facts are never cast, upserts use conflict targets, and `:immediate` transactions take SQLite's write lock. Against that: two N+1 loops, one Progress render derives the plan about three times, skip credit is stored as a `:map` with an atom-restore hack, and two transaction APIs are mixed. |
| 7 | Resilience | **5 capped** (chair ruling; 7.5 uncapped, about 8.5 after D-1) | Both HTTP clients are wrapped in `:telemetry.span`. Retry is pure and capped, sleeps are bounded by the deadline, `receive_timeout` is set explicitly, `async_stream_nolink` uses `:kill_task`, bodies are size-capped, and the key never enters error tuples. Against that: the `{:error, _}` from `prune_waivers` is discarded on a write path (`paths.ex:220-230`), which triggers the rubric's blocker cap, and there is a blanket `rescue` at `tools.ex:78-84`. D-1 lifts the cap in about 45 minutes. |

**Overall: 6.6 / 10 uncapped, 6.3 with the cap.** These are the mean of the seven areas; weighting them with the rubric's weights gives the same result. This is a disciplined codebase whose weak points are concentrated in two large modules (`paths.ex` and `coach/tools.ex`), in one data-modelling shortcut (skip credit stored as a map), and in one swallowed write error.

### Mapping onto the rubric (docs/quality/rubric.md)

These are domain-slice inputs. The web and test reviews feed the same categories, and categories 4 and 9 are mostly theirs.

| Rubric category (weight) | Domain score | Criteria with the main evidence |
|---|---|---|
| 1 Architecture (14) | 6.5 | Met: A2, the pure core (grep-clean; `planning.ex:30`); A5, no custom processes and `TaskSupervisor` (`application.ex:17`); external services behind `GitHub` and `Coach.Anthropic`. Missed: A4, `Paths` at 826 lines with five jobs (D-4); Learners querying the Skills schema (D-3). Not attempted: A6. This is the anchor-6 description ("a context over ~800 lines with several jobs"), plus a strong core. |
| 2 SOLID (10) | 6.0 | Met: S1 in the core modules; S5 through config-injected Req.Test plugs (`config/test.exs:26-29`); S6, a plain client is acceptable. Missed: S2, tool names in three places and a catch-all `run/4` (D-5), which is exactly the anchor-6 wording; S1, `Paths` and `GitHub` (D-4, D-20). |
| 3 Idioms (12) | 6.5 | Met: I2, no atoms from input (`skip_check.ex:86-98`, `plan_version.ex:75-76` uses `to_existing_atom`); I1, assertive `Map.fetch!`. Missed: I3, the stringly-typed credit and boolean parameters (D-7, D-11); I6, `Loop.handle/7` (D-19); E1-style raise used as flow (D-1). |
| 4 Phoenix/LiveView (12) | n/a | Web slice. Domain input: P1, every context function takes the scope first (`learners.ex:84`, `paths.ex:16`). |
| 5 Data/Ecto (8) | 6.5 | Met: D1, per-use-case changesets with server fields set on the struct (`profile_skill.ex:29-50`, `plan_version.ex:27-31`); D2, constraints mirrored. Missed: D3, five deprecated `Repo.transaction` calls (D-10); D4, two N+1 loops (D-2); D5, a free-form `:map` credit (D-7). |
| 6 Errors/resilience (10) | 5 (capped by chair ruling; 7.5 uncapped; about 8.5 after D-1) | Met: E4, explicit timeouts and bounded, capped retries (`retry.ex:24-44`, `anthropic.ex:121`); E5, `async_stream_nolink`; E7, the key never logged (`anthropic.ex:136`). Missed: E1/E2, the blocker (D-1). |
| 7 Readability (10) | 7.0 | Met: R5, moduledocs everywhere and doctests in the core (`gap.ex:20-28`); R1. Missed: R3/R6, the 7-arity `Loop` and ABC hot spots (`diff.ex:78` at 83); R5, generator comments (D-21). |
| 8 Types/specs (6) | 6.5 | Met: T3, context and core specs, with `@type t` and `@enforce_keys` on core structs (`step.ex:18-26`, `estimate.ex:28-36`). Missed: T3/T4, bare `%__MODULE__{}` types and `map()`/`term()` returns (D-17); T2 not applicable (no behaviours). |
| 9 Testing (13) | n/a | Test slice. Domain input: doctests and properties exist for the pure core. `tools_test.exs:405-419` pins today's rescue behaviour. |
| 10 Tooling (5) | n/a | Credo strict is clean and there are no xref cycles (given). M5: `Mix.env()` in `lib` (D-15). |

## Strengths worth keeping

- **The pure core is truly pure.** `planning.ex:5-6` says no database and no clock, and that holds: `today` comes in at `planning.ex:30` and `schedule.ex:66`. Loaded schemas go in and embedded schemas come out, and those are reused as snapshots without a mapping layer (`planning/plan.ex:14-23`, `paths/plan_version.ex:16`).
- **Determinism is designed in.** Ties break by skill id and hard cycles are broken explicitly, with the reason recorded (`planner.ex:8-11`, `planner.ex:144-165`).
- **Scope-first everywhere.** `%Scope{}` uses `@enforce_keys` (`learners/scope.ex:6`), and every query pins `learner_id` (for example `learners.ex:84-91` and `paths.ex:798-806`). In tools, the learner always comes from the scope, never from the model (`coach/tools.ex:2-4`).
- **Server facts are never cast.** See `learners/learner.ex:22`, `learners/skip_check.ex:31`, `paths/plan_version.ex:24` and `skills/skill.ex:52`. The two changesets split by trust level, `changeset` and `program_changeset` (`learners/profile_skill.ex:29-50`), are good interface segregation.
- **The resilience design is sound.**
  - `Coach.Retry.decide/2` is pure, caps Retry-After and is unit-testable (`coach/retry.ex:24-44`).
  - Sleep is injected and bounded by the run deadline (`coach/anthropic.ex:98-103`, `212`).
  - There is one tagged `Error` that carries no request (`coach/error.ex:1`), and every outcome is mapped to it (`anthropic.ex:165-199`).
- **Telemetry wraps external calls**: `anthropic.ex:105-110`, `github.ex:291-296`, and usage tokens at `anthropic.ex:148-161`.
- **Fault isolation follows the design**: `Task.Supervisor.async_stream_nolink` with `on_timeout: :kill_task`, bounded concurrency and an `ordered:` zip (`github.ex:190-203`).
- **Untrusted input is handled defensively.**
  - The body cap is enforced while streaming (`github.ex:332-342`).
  - Name and branch formats are validated before they reach a URL (`github.ex:32-33`, `247-251`).
  - Elixir is parsed without creating atoms (`coach/skip_check.ex:86-98`).
  - The DOCX size is checked before and after inflating (`intake/cv.ex:98-107`).
- **SQLite concurrency was thought through.** `:immediate` transactions take the write lock before the read, and the comment says why (`paths.ex:769-777`).
- **Compile-time data** is loaded with `@external_resource` (`tiers.ex:8`, `skills/rubric.ex:8`, `intake/signals.ex:11`).

## Findings (ordered by value for effort)

**D-1. Errors on the plan-version write path are swallowed or over-broad. This is a rubric blocker cap (E1, E2).**
- Severity: high. It caps rubric category 6 at 5. Category: error handling; design anti-pattern ("Exceptions for control flow").
- Evidence:
  - **Swallowed:** `prune_waivers/3` (`paths.ex:220-230`) calls `Learners.set_order/3`, and its `{:error, :unknown_skill | changeset}` is discarded with no log, both in `sync` (`paths.ex:88`) and on every read path that calls it.
  - **Over-broad:** `coach/tools.ex:78-84` has `rescue error -> Logger.warning(...)`. It logs the exception class, so it is not silent, but it is a blanket rescue (E2) and would also hide a `KeyError` or `FunctionClauseError` in `current_with_version`.
  - **Raise used as flow:** `insert_or_raise` (`paths.ex:791-795`) raises on a changeset error, and `paths.ex:771` asserts `{:ok, outcome} = Repo.transaction(...)`.
  - Note: the rescue does have one real job. A database-driver exception (for example the `disk full` trigger in `tools_test.exs:405-419`) must not undo the committed tool, and `@doc` (`tools.ex:36-38`) says so.
- Fix (about 45 minutes):
  - In `prune_waivers`, use `case` and log the failure: `{:error, reason} -> Logger.warning("waivers not pruned: #{inspect(reason)}")`. This is the test architect's version. It runs on the read path inside a page render, so a match crash would break the page, and the next render retries the prune anyway. Pin it with one trigger test in the `tools_test.exs:399` style: `BEFORE UPDATE ON learners`, then assert that the page renders and the line is logged.
  - Move the narrow rescue to the storage boundary in Paths. Use `rescue e in [Exqlite.Error, DBConnection.ConnectionError] -> {:error, :storage}` around the version insert (the same pattern as `learners.ex:211-216`), and drop the blanket rescue in Tools. Tools then branches on the tuple.
  - In `compare_and_store`, do `{:error, cs} -> Repo.rollback(cs)` and thread the tuple through `sync`.
- Effort: S. Regression risk: medium (raised by the test architect). `tools_test.exs:399-420` drives a real `Exqlite.Error` through a trigger, and it must stay green.

**D-2. N+1 queries in `Learners.set_goal`.**
- Severity: medium. Category: Ecto performance.
- Evidence:
  - `learners.ex:341-344` loops over the template skills, calling `Skills.get_by_name(name)` once each. `Skills.by_names/1` already exists (`skills.ex:19-23`) and Intake uses it.
  - `learners.ex:476-481` (`resolve_rows`) calls `skill_visible?/2`, one `Repo.exists?` per row.
- Why it matters: a 20-skill template costs 40 or more queries. Reviewers spot this instantly.
- Fix:
  - `known = Skills.by_names(Enum.map(template.skills, & &1.skill))`, then `for %{skill: n, level: l} <- template.skills, %Skill{id: id} <- [known[n]], do: {id, l}`.
  - In `resolve_rows`, compute `visible = visible_skill_ids(learner_id, ids) |> MapSet.new()` once.
- Effort: S. Regression risk: low.

**D-3. The skill-visibility rule is duplicated, and Learners reaches into the Skills schema.**
- Severity: medium. Category: boundaries; DRY; SRP.
- Evidence: the clause `is_nil(s.learner_id) or s.learner_id == ^learner_id` appears at `learners.ex:219-225`, `536-543` and `622-627`, and again in `skills.ex:151-154`. `learners.ex:11` does `alias Switchback.Skills.Skill`.
- Why it matters: ownership of custom skills is Skills' rule, and four copies will drift (this is a security-relevant scoping rule). It also inflates Learners' fan-out to 20 dependencies.
- Fix: add `Skills.visible?(scope, id) :: boolean` and `Skills.visible_ids(scope, ids) :: MapSet.t()` next to `visible_skills/1`, and delete the three private copies in Learners.
- Effort: S. Regression risk: low.

**D-4. `Paths` is a god context: 826 lines, 28 dependencies, about 30 public functions, five responsibilities.**
- Severity: high. Category: architecture; SRP.
- Evidence: plan derivation (`paths.ex:14-134`), reorder rules (`136-230`), versioning and history (`244-403`, `765-806`), session logging (`409-501`), and page view models plus copy (`503-718`, `160-176`, `326-335`). Credo ABC scores over 30 are at 358, 416, 509 and 552.
- Why it matters: this is the module a senior reviewer opens first. It also hides D-5 and D-6.
- Fix: keep `Switchback.Paths` as the façade (`current`, `reorder`, `take_route`, `subscribe`, `defdelegate` the rest so callers do not change), and extract:
  - `Paths.Versions`: `store_if_changed`, `restore_version`, `list_versions`, `history`.
  - `Paths.Sessions`: `record_session`, `record_minutes`, `undo_session`, `session_days`, `logged_minutes`.
  - `Paths.ProgressView`: pure `progress/2`, `today/2` and `since_last_visit/2` over a loaded snapshot (see D-6).
- Effort: M (about 3 hours). Regression risk: low with `defdelegate`, because the public API is unchanged.

**D-5. Tool names are listed in three places, and `Coach.Tools` is one large dispatch.**
- Severity: medium (revised after the panel). Category: OCP; DRY. The large `run/4` is borderline "unrelated multi-clause function".
- Evidence:
  - Tool names live in three places: `@names` (`tools.ex:16-17`), `@plan_inputs` (`20-21`) and `ToolSpecs.specs/0` (`tool_specs.ex:14-200`). Adding a tool means editing all three plus a `run` clause, and a name missed in `@plan_inputs` silently skips versioning.
  - `coach/tools.ex:86-212` has 13 `defp run("<tool>", ...)` clauses in a 568-line module with 23 dependencies.
- Fix, before the deadline: one source of names. Use `@names Enum.map(ToolSpecs.specs(), & &1.name)` (or a compile-time list in `ToolSpecs`), and mark plan-changing tools with a `changes_plan: true` key that `ToolSpecs` strips before sending.
- Fix, later: group the tools into modules by context (`Tools.Profile`, `Tools.Goal`, `Tools.Path`, `Tools.SkipCheck`), with a dispatch map and the input validators in `Tools.Input`. This is reorganisation, and the panel judged it too close to the over-engineering line to do under deadline pressure.
- Effort: S now, M later. Regression risk: low now, medium later. `tools_test` guards `dispatch/4`.

**D-6. A chatty context API re-derives the plan several times per render.**
- Severity: medium. Category: Ecto and performance; API design.
- Evidence: a Progress load (`progress_live.ex:133-176`) calls:
  - `current_with_version`, which derives the plan once;
  - `progress/3`, which calls `refresh_learner`, `session_days`, `today/3` (`refresh_learner` and `logged_minutes` again) and `icon_refs`;
  - `today/3` again;
  - `since_last_visit`, which reaches `finish_date`, which calls `current/1`, a full re-plan (`paths.ex:713-718`).

  `refresh_learner` has 18 call sites, and `finished_summary` loads up to 100 JSON snapshots (`paths.ex:629-634`).
- Why it matters: with SQLite this is roughly 3 plan derivations and 30 or more queries per page. The pure core is cheap, but the API forces the repeats.
- Fix: `Paths.load(scope) :: {:ok, %Paths.Snapshot{learner, inputs, logged, plan}}` once, then pure `ProgressView.build(snapshot, today)` and `ProgressView.since(snapshot, seen, latest_diff)`. It pairs with D-4.
- Joint item with the web review (W-7): this is the domain root of the "9 context calls per `load/1`" there. The agreed rule: pure data shaping lives in the domain (`Planning.Layout.path_rows/2` beside `move_hints/1`, `Planning.Gap.counts/1` shared by GapLive and ApiJSON, `Paths.stage_facts/1` beside `has_path?/1`), while wording and layout stay in the web. A LiveView `load/1` becomes one snapshot call plus `assign`.
- Effort: M. Regression risk: medium.

**D-7. Primitive obsession: skip credit is a stringly-typed map.**
- Severity: medium. Category: design anti-pattern ("Primitive obsession"); types.
- Evidence:
  - The field is `field :skip_credit, :map` (`planning/gap_item.ex:18`), so `basis: "generic"/"checked"`, `verdict` and `source` are strings (`skip_credit.ex:106-107`, `177-181`).
  - The atom-restore hack is `@credit_keys` plus `String.to_existing_atom` (`plan_version.ex:9-10`, `62-78`).
  - `Map.get(credit, :basis) == "checked"` repeats at `diff.ex:178`, `layout.ex:165`, `coach/skip_check.ex:37` and `coach/session_brief.ex:89`.
- Fix: a `Planning.SkipCredit.Credit` embedded schema with `embeds_one :skip_credit`. It holds `Ecto.Enum` fields `basis: [:generic, :checked]`, `source: [:transfer, :taxonomy, :tier]` and `verdict: [:shown, :partly, :not_shown]`, plus a full `@type t`. Ecto then loads old JSON snapshots into atoms, and `PlanVersion.restore/1` is deleted.
- Effort: M (2-3 hours). Regression risk: medium. Stored snapshots must load.
- Plan: later. First add a characterisation test: `Repo.insert_all` a `plan_versions` row with a raw old-shape JSON snapshot (no `basis`, `verdict` or `check_source`), then load it through Paths. No test does this today. `versions_test.exs:180-214` round-trips today's shape; `:216-247` is in-memory only. Do this after TASK-113, which edits `test/switchback/planning/*_test.exs`. Few judges will see it, so it is not deadline work (panel decision).

**D-8. The read path writes (command-query separation).**
- Severity: medium. Category: architecture; side effects.
- Evidence:
  - `current_with_version/2` (`paths.ex:38-42`) goes through `sync/4`, which stores a version, broadcasts, and calls `prune_waivers`. That function writes the learner and ignores the result (`paths.ex:220-230`).
  - It is called from LiveView `load` (`progress_live.ex:135`, `path_live.ex:302`), which `mount` runs on both the dead render and the connected render. PathLive also calls `load/1` after every event (`path_live.ex:58`, `66`, `72`, `119`, `140`, `166`, `228`, `265`, `285`). GapLive's load uses the read-only `Paths.current/1` (`gap_live.ex:303`).
- Why it matters:
  - A GET can mutate state. The compare-and-store is idempotent, but it opens an `:immediate` transaction, which takes SQLite's write lock on every page render, twice per mount.
  - The same "write, then version" job is done in two ways: atomically by `with_version/2` (`paths.ex:61-79`), and non-atomically by Tools (D-1).
- Fix, before the deadline: rename it `sync_version/2` and `case` on the `prune_waivers` result.
- Fix, later: make every plan-input write go through a public `Paths.change(scope, fun, author:)` (today's private `with_version`), and make `current_with_version` read-only.
- Effort: S (minimum) or L (full). Regression risk: low (minimum) or high (full).

**D-9. There is no LLM-client behaviour, so `Loop` is hard-wired to `Anthropic` (optional).**
- Severity: low (revised after the panel). Category: DIP.
- Evidence: `coach/loop.ex:68` calls `Anthropic.messages(body(...), api_opts(state))`.
- Why it matters: the spec does not ask for a behaviour. Section 6.1 calls it a "Req client", and section 7 makes Req.Test the seam, which works today. The phrase "LLM client behaviour" came from the review brief. A named contract still documents the boundary for a reader.
- Fix: `defmodule Switchback.Coach.Client do @callback messages(map(), keyword()) :: {:ok, map()} | {:error, Error.t()} end`, then `@behaviour` plus `@impl` in `Anthropic`, and `client = Keyword.get(state.opts, :client, Anthropic)` in `Loop`. Keep Req.Test as the test seam, with no Mox.
- Panel decision: rubric S6 and the over-engineering traps say one implementation plus an existing Req.Test seam does not earn a behaviour. Later, or never.
- Effort: S (30 minutes). Regression risk: low.

**D-10. The deprecated `Repo.transaction/2` is called five times, and a context exposes a generic transaction.**
- Severity: high (raised by the chair: a deprecated API, and `paths.ex:772` is a D-1 site, so it is bundled into plan item #1). Category: Ecto idioms (rubric D3); boundaries.
- Evidence:
  - `Repo.transaction` with `rollback` is used at `paths.ex:253`, `376` and `772`, `learners.ex:456` and `seed.ex:59`.
  - `Repo.transact` is used at `paths.ex:65`, `learners.ex:146` and `skills.ex:115`.
  - `Learners.transaction/2` (`learners.ex:139-146`) ignores its scope, and its only caller is `coach/tools.ex:68`.
  - `with_version` reads `latest_number` outside its transaction (`paths.ex:62`).
- Why it matters: rubric D3 notes that `Repo.transaction/2` is deprecated in Ecto 3.15, and this code uses it five times.
- Fix: convert all of these to `Repo.transact/2` with tagged returns. Replace `Learners.transaction/2` with the public `Paths.change/3` from D-8, or keep it and document why. Move the read into the transaction.
- Effort: S. Regression risk: low.

**D-11. Boolean parameters (boolean obsession).**
- Severity: medium. Category: design anti-pattern ("Boolean obsession").
- Evidence:
  - `sync(scope, cause, broadcast?, author)` (`paths.ex:84`).
  - `apply_restore(_, _, true | false, _)` (`paths.ex:372-374`).
  - `resolve_rows(_, _, false | true)` (`learners.ex:473-475`).
  - `reorder(scope, id, pos, insist? \\ false)` (`paths.ex:149`), while `Planner.classify_move` takes `insist:` as a keyword (`planner.ex:81`).
  - `recommended(_, _, _, true)` (`planner.ex:250`).
- Fix: use keyword options (`broadcast: false`, `insist: true`), and inline `if ids == current_ids, do: {:error, :no_change}`.
- Effort: S. Regression risk: low.

**D-12. Some public API is used only by tests.**
- Severity: medium. Category: dead code; API surface.
- Evidence:
  - `Learners.set_order_preferences/2` (`learners.ex:408-420`) is called only by tests; production uses `set_order/3`.
  - `Paths.store_version/4` (`paths.ex:249-267`) and `Paths.session_state/2` (`724`) have test callers only.
  - `Paths.preview/2` (`234`) has no caller outside `paths.ex:342`. `Paths.versions/2` is used only at `paths.ex:632` and by 19 test calls. `Paths.session_state/2` has 17 test calls.
- Why it matters: the quality bar is "no dead code", and each of these widens the surface a reader must learn.
- Fix, before the deadline (S):
  - Delete `set_order_preferences` (7 test calls) and `store_version` (6), and point those tests at `set_order/3` and `current_with_version`.
  - Make `preview` a `defp`.
- Fix, later (M, 36 test sites): `session_state/2` and `versions/2`.
- Sequencing: `versions_test.exs:180-214`, the round-trip guard for D-7, calls `store_version` (`:207`) and `versions` (`:208`). Repoint that guard before deleting `store_version`. Test-side tracking is T-16.
- Effort: S. Regression risk: low (a test edit, coordinated with the test architect).

**D-13. Presentation copy and view models live in the domain.**
- Severity: low. Category: SRP.
- Evidence: `Paths.refusal_text/route_label/history_note` (`paths.ex:160-176`, `326-335`), `Intake.failure_message/problem_text` (`intake.ex:61-97`), `ScheduleView` sentences and strftime (`schedule_view.ex:141-185`), and `Intake.CV` building Anthropic content blocks (`cv.ex:133`).
- Why it matters: this is defensible, because the coach reuses the same sentences (`tools.ex:472-477`) and the rule is "no logic in LiveViews". It is also scattered.
- Fix: gather the copy per context (`Paths.Text`, `Intake.Text`), so the context functions return data. Leave `ScheduleView` where it is (it is pure and tested).
- Effort: S-M. Regression risk: low.

**D-14. A nested module breaks the AGENTS.md rule.**
- Severity: low. Category: project rule.
- Evidence: `defmodule Slot` sits inside `planning/schedule.ex:15-29`.
- Fix: move it to `planning/schedule/slot.ex`.
- Effort: S. Regression risk: none.

**D-15. `Mix.env()` is used for conditional compilation in `lib`.**
- Severity: low. Category: idiom; configuration consistency.
- Evidence: `coach/demo.ex:1` does `if Mix.env() in [:dev, :test] do`. The fault list is duplicated at `demo.ex:18` and `32`. The web side has the same pattern (`demo_live.ex:1`).
- Why it matters: a top-level `if Mix.env()` is evaluated at compile time, so releases are not affected. But `elixirc_paths` is the idiomatic switch, and today three switches can disagree: `demo.ex:1`, `demo_live.ex:1` and the router's `dev_routes`.
- Fix: add `elixirc_paths(:dev), do: ["lib", "dev_support"]` in `mix.exs`, move the file there, and use `@faults` in the guard.
- Effort: S. Regression risk: low.

**D-16. Mixed atom and string keys, and `true <- … || {:error, _}` inside `with`.**
- Severity: low. Category: idioms; readability.
- Evidence:
  - `attrs[:skill_id] || attrs["skill_id"]` at `learners.ex:118` and `357`.
  - `%Goal{} = goal <- get_goal(scope) || {:error, :no_goal}` and `true <- skill_visible?(…) || {:error, :unknown_skill}` at `learners.ex:356-358`, `379-381` and `455`, and `tools.ex:181-183`.
- Fix: accept atom keys only (callers already build atom maps), and add `fetch_goal(scope) :: {:ok, Goal.t()} | {:error, :no_goal}`.
- Effort: S. Regression risk: low.

**D-17. Weak types on schemas and view models.**
- Severity: low. Category: types.
- Evidence:
  - `@type t :: %__MODULE__{}` in 8 schemas (`learner.ex:20`, `profile_skill.ex:24`, `goal.ex:21`, `goal_skill.ex:19`, `skip_check.ex:23`, `session_log.ex:19`, `plan_version.ex:22`, `skill.ex:25`).
  - `@spec progress(...) :: map()` (`paths.ex:508`) and `today/2,3 :: map()` (`542`, `551`).
  - `prefs` as `map()` in `Planning.plan/5` (`planning.ex:29`).
  - 34 `term()` specs.
- Fix: field types for `Learner`, `ProfileSkill` and `GoalSkill` (these flow into the core), `@type progress :: %{...}`, and `%Planning.Prefs{}` with `@enforce_keys`. Specs on internal private plumbing would be noise.
- Effort: M. Regression risk: none.

**D-18. Tool specs are rebuilt every turn, and the template JSON is decoded each time.**
- Severity: low. Category: performance; duplication.
- Evidence:
  - `Loop.body/2` calls `ToolSpecs.specs()` on every turn (`loop.ex:176`).
  - That calls `Skills.list_templates()`, which calls `Seed.goal_templates!()`, which does `Jason.decode!` once per role (`tool_specs.ex:205-215`, `seed.ex:27-30`).
  - The kinds enum is hard-coded and duplicates `Skill.kinds/0` (`tool_specs.ex:74`).
- Fix: `@templates` decoded at compile time in `Seed`, and `enum(Enum.map(Skill.kinds(), &to_string/1))`.
- Effort: S. Regression risk: low.

**D-19. `Coach.Loop` has long parameter lists and builds lists in O(n²).**
- Severity: low. Category: readability.
- Evidence: `handle/7` (`loop.ex:74-82`), `turn/6` and `request/6`; `results ++ [block]` (`132`) and `out.code ++ [...]` (`139`). This fits Credo's ABC of 48.
- Fix: a `%Loop.Run{scope, opts, history, new, turn, done, out}` struct threaded through the functions, and prepend-then-reverse.
- Effort: S-M. Regression risk: low.

**D-20. `GitHub` mixes transport, orchestration and caching.**
- Severity: low. Category: SRP.
- Evidence: HTTP plus streaming cap plus rate-limit parsing (`github.ex:270-374`), own-account check (`75-102`), cache shaping that calls the pure `Signals.for_repo` (`116-131`), and an `:on_total` option the docs omit (`58-59` vs `153`).
- Fix: extract `GitHub.Client` (`get_json`, `request`, `capped`, `rate_limit`, telemetry), so `GitHub` keeps `fetch/scan/cache`. Document `:on_total`.
- Effort: M. Regression risk: low.

**D-21. Generator boilerplate was left in place.**
- Severity: low. Category: readability; project comment rule.
- Evidence: comment blocks at `application.ex:2-3`, `18-20`, `24-25`, `30-31` and `39` (the file was edited to add the `Task.Supervisor`, so the rule applies), and the generic moduledoc at `lib/switchback.ex:2-8`.
- Fix: cut the comments to the rule, and write a one-line moduledoc naming the contexts.
- Effort: S. Regression risk: none.

**D-22. Readability nits.**
- Severity: low. Category: readability.
- Evidence:
  - `layout.ex:177` is a one-line nested `then` with interpolation.
  - Doc lines over 200 characters at `paths.ex:141` and `diff.ex:9`.
  - `def import` (`intake.ex:43`) shadows the special form's name.
  - `def today(scope, today)` shadows its own name (`paths.ex:543`).
  - `Coach` config reads are scattered over 5 keys (`coach.ex:12`, `anthropic.ex:34`, `59`, `73`), and `@default_model` is duplicated in `switchback.smoke.ex:21`.
  - `Clock` has no `now/0`, so the web rebuilds it from `Clock.offset()` (`calendar_controller.ex:14`; from web W-10).
- Fix: a named `family_label/2`, wrapped docs, a `Coach.Config` module, and `Clock.now/0`. Renaming `import` is optional.
- Effort: S. Regression risk: none.

**D-23. `refresh_learner/1` uses `Repo.get!`, although learners can be deleted.**
- Severity: low. Category: nil safety.
- Evidence: `learners.ex:51` sits beside `discard_unstarted/1` (`29-39`). `set_coach_on` handles `nil` itself (`402-405`), but the other 17 callers would raise `Ecto.NoResultsError`.
- Fix: keep the bang (a stale scope is a bug), but say so in the `@doc`. Alternatively, add `fetch_learner/1 :: {:ok, _} | {:error, :not_found}` for the coach path.
- Effort: S. Regression risk: none.

**D-24. There are no single-row reads, so callers list everything and then search (raised by the web review).**
- Severity: low. Category: context API; Ecto.
- Evidence: `Learners.fetch_profile_skill/2` exists but is private (`learners.ex:615-620`), and there is no goal-skill fetch. The web lists the whole collection to find one row: `profile_live.ex:351-355` (twice per event), `goal_live.ex:162-163`, `gap_live.ex:176-177`.
- Fix: make `fetch_profile_skill/2` public, and add `fetch_goal_skill/2` with the same `{:ok, row} | {:error, :not_found}` shape (matching `Skills.fetch_skill/2`).
- Effort: S. Regression risk: low.

Severity count: 3 high (D-1, the blocker cap; D-4; D-10); 8 medium (D-2, D-3, D-5, D-6, D-7, D-8, D-11, D-12); 13 low (D-9, D-13 to D-24). After the panel's challenges:
- D-5 was downgraded and D-9 lowered;
- D-1 was re-based on the blocker cap (the chair ruled that it applies);
- D-10 was raised for using a deprecated API;
- D-7 was moved to later.

### Plan per finding (effort; B = before the deadline, R = fold into the TASK-112 to TASK-114 restyle, L = later)

| ID | Effort | When | ID | Effort | When | ID | Effort | When |
|---|---|---|---|---|---|---|---|---|
| D-1 | S | B (#1) | D-9 | S | L (trap S6) | D-17 | M | L |
| D-2 | S | B | D-10 | S | B (#1) | D-18 | S | B |
| D-3 | S | B | D-11 | S | B | D-19 | S-M | L |
| D-4 | M | B (façade) | D-12 | S / M | B (S part), L (M part) | D-20 | M | L |
| D-5 | S / M | B (names), L (modules) | D-13 | S-M | L | D-21 | S | B |
| D-6 | M | R (with web W-7) | D-14 | S | B | D-22 | S | B |
| D-7 | M | L (after TASK-113, characterisation test first) | D-15 | S | B | D-23 | S | L |
| D-8 | S / L | B (minimum, in #1), L (full) | D-16 | S | L | D-24 | S | B |

## Five highest-leverage refactors (about 1.5 days, alongside the TASK-112 to TASK-114 restyle)

Revised after two panel rounds and the chair's rulings. About 9 hours of domain work, all before the deadline.

1. **Lift the blocker cap and adopt `Repo.transact`** (D-1, D-10, and the minimum fix for D-8). About 2 hours. Rubric category 6 goes from 5 (capped) to about 8.5, the largest overall gain in the plan.
   - Assert or log the `prune_waivers` result.
   - Narrow the Tools rescue to driver errors at the Paths storage boundary.
   - Roll back instead of `insert_or_raise`.
   - Replace the 5 deprecated `Repo.transaction` calls.
   - Keep `tools_test.exs:399-420` green.
2. **Split `Paths` along its seams: a façade plus `defdelegate`** (D-4). The new modules are `Versions`, `Sessions` and `ProgressView`, with no caller changes; 52 test calls stay valid. About 3 hours. Rubric A4 and S1 move from anchor 6 towards 8. The `Paths.load` snapshot (D-6, joint with web W-7) folds into the TASK-112 to TASK-114 restyle, because it changes the LiveViews that restyle rewrites.
3. **One skill-visibility API, the N+1 fixes, and `fetch_*` single-row reads** (D-2, D-3, D-24). About 1.5 hours. This covers rubric D4 and A4.
4. **One source for tool names, plus boolean options** (the D-5 minimum, D-11). About 1 hour. This covers rubric S2's "list of names repeated in several places" and I3's boolean obsession.
5. **Hygiene sweep** (the S part of D-12, D-14, D-15, D-18, D-21, D-22). About 1.5 hours:
   - delete the test-only `set_order_preferences` and `store_version`;
   - make `preview` a `defp`;
   - move the nested `Slot` out;
   - switch `elixirc_paths`;
   - compile-time templates;
   - remove the generator comments.

Fold into the restyle: D-6.
Later:
- the `SkipCredit` embed (D-7: characterisation test first, after TASK-113);
- the full CQS rework (D-8);
- grouping the tool modules (D-5);
- the `Coach.Client` behaviour (D-9, a trap under S6);
- the copy and types passes (D-13, D-17);
- D-16, D-19, D-20 and D-23.
