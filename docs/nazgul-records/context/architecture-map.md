# Architecture Map

Two layers are described here and kept apart on purpose:

- **As built**: what the code proves today (generator output plus the empty sticky coach panel).
- **As designed**: the settled target from `docs/superpowers/specs/2026-12-05-switchback-design.md` section 6. It is not open for redesign; this map only restates it so reviewers can check changes against it.

## Entry Points

As built:
- `lib/switchback/application.ex:9-28`: OTP application start; supervision tree.
- `lib/switchback_web/endpoint.ex:1-55`: HTTP and websocket entry (`/live` socket at `:14-16`, session cookie options at `:7-12`).
- `lib/switchback_web/router.ex:17-21`: browser scope with one route, `GET /` to `PageController.home` (`:20`). There is no `live` route and no `live_session` yet.
- `lib/switchback_web/router.ex:29-42`: `/dev/dashboard` LiveDashboard, dev only.
- `assets/js/app.js:21-41`: LiveSocket boot with colocated hooks.
- `priv/repo/seeds.exs`: seed script, empty.
- Mix tasks: `mix setup`, `mix phx.server`, `mix test`, `mix precommit` (`mix.exs:82-97`).

As designed: one LiveView per capability (Skill profile, Gap analysis, Learning path, Progress check, plus Start and Goal) inside a single `live_session` whose `on_mount` hook loads the learner into a `%Scope{}` (design 5.9, 6.1); a resume-link route carrying a `Phoenix.Token`; dev-only demo controls (fault switch, clock offset; design 5.7).

## Module Boundaries

### As built

#### Switchback (domain)
- Path: `lib/switchback/`
- Purpose: contexts and data. Currently empty of domain logic.
- Key files: `lib/switchback.ex`, `lib/switchback/application.ex`, `lib/switchback/repo.ex`

#### SwitchbackWeb (web)
- Path: `lib/switchback_web/`
- Purpose: endpoint, router, components, controllers, LiveViews.
- Key files: `lib/switchback_web.ex` (the `use SwitchbackWeb, :live_view | :html | :controller` macros, `:22-101`), `endpoint.ex`, `router.ex`, `telemetry.ex`, `components/core_components.ex` (501 lines, daisyUI classes), `components/layouts.ex`, `components/layouts/root.html.heex`, `controllers/page_controller.ex`, `controllers/page_html/home.html.heex`, `controllers/error_html.ex`, `controllers/error_json.ex`

#### Coach panel (kept from the spike)
- `lib/switchback_web/live/coach_live.ex` (20 lines): `SwitchbackWeb.CoachLive`, an empty panel `<aside id="coach-panel" aria-label="Coach">` (`:17`) that mounts with `layout: false` (`:11`). No route points at it; it is rendered from the layout.
- `{Task.Supervisor, name: Switchback.TaskSupervisor}` (`lib/switchback/application.ex:17`), the `socket` attr on `Layouts.app` (`lib/switchback_web/components/layouts.ex:34`) and `live_render(@socket, SwitchbackWeb.CoachLive, id: "coach", sticky: true)` (`layouts.ex:73`), rendered only when a socket is passed.
- The spike is recorded as decision D2 in `.worklog/README.md`: the coach mounted once, the page navigated, and a task started before the navigation delivered its result to the same process afterwards. The spike's throwaway pages and routes were removed.

### As designed (design 6.1)

| Module | Role | Purity |
|---|---|---|
| `Switchback.Skills` | Skills, prerequisites, transfers, custom skills, search. Seeds from `skills.json` and the authored overlay | context (DB) |
| `Switchback.Learners` | Learners, the `%Scope{}`, the resume token, profile skills, goal, goal skills, order preferences, time budget | context (DB) |
| `Switchback.Planning.*` | `Gap`, `Estimate`, `Planner`, `Schedule`, `Diff`, `Layout`. Loaded schema structs in, embedded-schema structs out | **pure, no database calls** |
| `Switchback.Paths` | Current plan, versions, reorder, session log, step completion. Broadcasts on PubSub | context (DB) |
| `Switchback.Intake.*` | Signals to skills, evidence to levels | **pure** |
| `Switchback.GitHub` | The HTTP boundary for GitHub | HTTP (Req) |
| `Switchback.Coach` | `Tools` (specs and dispatch), `Loop` (tool loop), `Anthropic` (Req client), `Retry` (pure decision), `Error` | `Retry` pure; `Anthropic` HTTP |
| `Switchback.Tiers` | Stack distance from `STACK_TIERS.md` | pure |
| `SwitchbackWeb` | One LiveView per capability in one `live_session`; the coach as its own sticky LiveView; function components for the design system, the graph map and the charts (SVG) | web |

Rules that define the boundaries (design 6.1, 6.2, 7):
- Contexts are the only public API. No business logic in LiveViews or components.
- The plan is derived data: `Planning.plan(profile, goal, graph, prefs, today)`. Stored versions are snapshots (embedded schemas).
- Progress is keyed by skill, not by step row, so it survives every replan.
- Every context function and every coach tool takes the scope first. The learner is never taken from what the model sends.
- No custom GenServer. Processes only for state, concurrency or fault isolation.

## Data Flow

As built:
```
browser --HTTP--> Endpoint --> Router --> PageController.home --> PageHTML home.html.heex
(no LiveView route yet; Layouts.app renders CoachLive sticky once a LiveView passes its socket)
```

As designed (design 5, 6):
```
cookie / resume link ──> on_mount hook ──> %Scope{learner}
                                              │
 UI event or coach tool call ──> context fn (scope, attrs) ──> changeset ──> Repo (SQLite)
                                              │                                 │
                                              │                     Paths broadcasts on PubSub
                                              ▼                                 ▼
 loaded structs ──> Planning.plan(profile, goal, graph, prefs, today) ──> every LiveView re-renders
                      (pure: Gap → Estimate → Planner → Schedule → Diff, Layout)
                                              │
                          changed? ──> new stored version (embedded snapshot) + visible diff

 Coach:   CoachLive ─start_async─> Coach.Loop ──> Coach.Anthropic (Req, retry: false)
                                      │  ▲              │
                                      │  └─ Coach.Retry.decide(error, attempt)  (pure)
                                      └─> Coach.Tools.dispatch(scope, ...)  → same contexts as the UI
          progress and deadline messages carry the run reference; stale ones are ignored

 Intake:  LiveView ─start_async─> Switchback.GitHub (Req)
                                    └─ Task.Supervisor.async_stream_nolink per repo, bounded, on_timeout: :kill_task
                                  ──> Intake.* (pure: signals → skills, evidence → levels) ──> Learners
```

## Shared Code
- `SwitchbackWeb` macros (`lib/switchback_web.ex:22-101`): used by every controller, component and LiveView.
- `SwitchbackWeb.CoreComponents` (`lib/switchback_web/components/core_components.ex`): `flash`, `button`, `input`, `header`, `table`, `list`, `icon`, `show`/`hide`, `translate_error`; imported everywhere through `html_helpers` (`lib/switchback_web.ex:78-92`). Its classes are daisyUI and get rewritten (design 6.4).
- `SwitchbackWeb.Layouts` (`lib/switchback_web/components/layouts.ex`): `app`, `flash_group`, `theme_toggle`; aliased everywhere (`lib/switchback_web.ex:87`).
- `Switchback.DataCase` and `SwitchbackWeb.ConnCase` (`test/support/`): shared test cases.
- Designed shared code: the `%Scope{}` struct, the embedded plan structs reused as stored snapshots, the tagged `Switchback.Coach.Error` type.

## External Integrations
- None in code. No HTTP client is installed.
- Designed (design 5.2, 6.3, 12):
  - Anthropic Messages API, `POST https://api.anthropic.com/v1/messages`, through an own Req client of about 150 lines (`Switchback.Coach.Anthropic`), with `retry: false` and our own retry.
  - GitHub public REST API and `raw.githubusercontent.com` (`Switchback.GitHub`): unauthenticated at 60 requests an hour, optional `GITHUB_TOKEN`, results cached per username for an hour in a database table.
  - Tests reach neither: `Req.Test` stubs and synthetic fixtures only.

## Configuration
- Compile-time: `config/config.exs` (endpoint, esbuild, tailwind, logger), `config/dev.exs`, `config/test.exs`, `config/prod.exs`.
- Runtime: `config/runtime.exs` reads `PHX_SERVER`, `PORT`, and in prod `DATABASE_PATH`, `POOL_SIZE`, `SECRET_KEY_BASE`, `PHX_HOST`, `DNS_CLUSTER_QUERY` (`config/runtime.exs:19-67`).
- Designed: `ANTHROPIC_API_KEY`, `COACH_MODEL`, `GITHUB_TOKEN` read in `config/runtime.exs` and passed in at call time, never fetched inside the client and never logged (design 6.3, 7).
- Two dev servers share one database file and one cookie: the agent's keyless server on port 4000, the owner's keyed server on 4001 (design 8, 11).

## Dependency Graph

As built:
```
Switchback.Application
 ├─ SwitchbackWeb.Telemetry ── telemetry_metrics, telemetry_poller
 ├─ Switchback.Repo ── ecto_sqlite3 ── SQLite file
 ├─ Ecto.Migrator (release only)
 ├─ DNSCluster (ignored unless configured)
 ├─ Phoenix.PubSub (Switchback.PubSub)
 ├─ Task.Supervisor (Switchback.TaskSupervisor)
 └─ SwitchbackWeb.Endpoint ── Router ── PageController ── PageHTML
Layouts.app ── live_render ── CoachLive (sticky, when given a socket)
SwitchbackWeb.* ── use SwitchbackWeb ── CoreComponents, Layouts, VerifiedRoutes
```

As designed (allowed direction: web → contexts → pure core; never the reverse):
```
SwitchbackWeb (LiveViews, components, CoachLive)
      │  calls only context functions, scope first
      ▼
Learners   Skills   Paths   Coach.Tools ──> Coach.Loop ──> Coach.Anthropic ──> Req ──> Anthropic API
   │          │       │          │                └─> Coach.Retry (pure), Coach.Error
   │          │       │          └── dispatches into Learners / Skills / Paths
   │          │       └──> Phoenix.PubSub (broadcast)
   └────┬─────┴───────┘
        ▼
Planning.{Gap, Estimate, Planner, Schedule, Diff, Layout}   Intake.*   Tiers      (pure, no Repo, no HTTP)
        ▲
Switchback.GitHub ──> Req ──> GitHub API           Switchback.Repo ──> SQLite

Designed supervision tree (design 6.2): Telemetry, Repo, PubSub, Task.Supervisor, Endpoint.
```

Settled by the spike (design 12, last bullet; work log D2): the sticky coach works inside the Phoenix 1.8 function-component layout while a `start_async` task runs. The fallback (one workspace LiveView with patch navigation) is therefore not needed. Trade-off recorded with it: the layout needs the socket passed in, and all pages must share one `live_session`.
