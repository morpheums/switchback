# Project Profile

Switchback: a solo hackathon entry ("Go beyond your stack"). State at discovery: the Phoenix generator output, the hackathon kit files, the approved design, and an empty sticky coach panel (`lib/switchback_web/live/coach_live.ex`) left by the one-hour spike. No product code exists yet.

**Source of truth for everything not yet in code:** `docs/superpowers/specs/2026-12-05-switchback-design.md` (the approved design). Discovery describes; it does not re-decide. Where this profile says "planned", the citation is a design section, not code.

## Language(s)
- Elixir 1.20.5 on Erlang/OTP 29: `mix.exs:8` (`elixir: "~> 1.17"`), installed toolchain reports `Elixir 1.20.5 (compiled with Erlang/OTP 29)`; design section 12 fixes the versions.
- HEEx templates: `lib/switchback_web/components/layouts/root.html.heex`, `lib/switchback_web/controllers/page_html/home.html.heex`, `~H` sigils in `lib/switchback_web/components/core_components.ex`.
- JavaScript, generator boilerplate only: `assets/js/app.js:21-33` (LiveSocket setup). `assets/tsconfig.json` exists for editor completion only (`assets/tsconfig.json:1-2`); there is no TypeScript source.
- CSS (Tailwind 4): `assets/css/app.css:4`.
- **Hackathon rule: product code is Elixir only** (`CLAUDE.md` "Never"; `docs/challenge.md:74`). JavaScript is allowed only as colocated LiveView hooks (design 6.4).

## Framework(s)
- Phoenix 1.8.17: `mix.exs:43`, `mix.lock` (`phoenix 1.8.17`).
- Phoenix LiveView 1.2.15: `mix.exs:49`, `mix.lock`; compiler registered at `mix.exs:13`.
- Ecto 3.15 / ecto_sql 3.15: `mix.exs:45`, `mix.lock`.
- Bandit 1.15 HTTP server: `mix.exs:72`, `config/config.exs:17`.
- Tailwind CSS 4.3.3 via the `tailwind` hex wrapper: `config/config.exs:41-42`; esbuild 0.25.4: `config/config.exs:31-32`.
- daisyUI 5.5.20 is present from the generator (`mix.exs:61-67`, `assets/css/app.css` `@plugin "daisyui/..."`) and is **planned for removal** (design 6.4).

## Package Manager
- Mix + Hex: `mix.exs:41-74`, lockfile `mix.lock` (36 locked packages).
- No npm: there is no `package.json`; JS deps resolve from `deps/` through `NODE_PATH` (`config/config.exs:37`).

## Build System
- Mix aliases, `mix.exs:82-97`:
  - `setup` (`mix.exs:84`), `ecto.setup` / `ecto.reset` (`mix.exs:85-86`)
  - `test` runs `ecto.create --quiet`, `ecto.migrate --quiet`, `test` (`mix.exs:87`)
  - `assets.setup`, `assets.build`, `assets.deploy` (`mix.exs:88-94`)
  - `precommit: ["compile --warnings-as-errors", "deps.unlock --unused", "format", "test"]` (`mix.exs:95`), run in the test env (`mix.exs:28-32`)
- Formatter: `.formatter.exs:1-6` (imports `:ecto, :ecto_sql, :phoenix`; plugin `Phoenix.LiveView.HTMLFormatter`).
- No Makefile, no Dockerfile.
- Planned: `mix precommit` extended with `credo --strict` (design 7, "Gates"). Credo is **not installed** (absent from `mix.exs` and `mix.lock`).

## Monorepo Structure
- Single project: one Mix app `:switchback` (`mix.exs:6`), standard Phoenix layout `lib/switchback` (domain) and `lib/switchback_web` (web).

## Database
- SQLite through `ecto_sqlite3` 0.27.0 (exqlite 0.43.0): `mix.exs:46`, `lib/switchback/repo.ex:1-5` (`adapter: Ecto.Adapters.SQLite3`).
- Database files: `switchback_dev.db` (`config/dev.exs:5`), `switchback_test.db` (`config/test.exs:9`), prod path from `DATABASE_PATH` (`config/runtime.exs:42-51`). `*.db` and `*.db-*` are git-ignored (`.gitignore:39-40`).
- Migrations directory `priv/repo/migrations/` holds only `.formatter.exs`: **no migrations and no schemas yet**. `priv/repo/seeds.exs` is comments only.
- Migrations run at boot only in a release (`lib/switchback/application.ex:13-14,38-41`).
- SQLite caveats verified in design 12: WAL and `busy_timeout: 2000` by default; `:map` and `:array` stored as JSON text; no async tests with the SQL sandbox; `foreign_key_constraint/3` may not work; equality is case-sensitive.

## API Style
- None detected in code. An `:api` pipeline exists but no route uses it (`lib/switchback_web/router.ex:13-15,23-26`).
- The interface is server-rendered LiveView over a websocket (`lib/switchback_web/endpoint.ex:14-16`).
- Planned: a small JSON API for profile, gap and path as extension 4 (design 10). Not core.

## State Management
- None detected (no client-side store). State lives in LiveView socket assigns on the server; planned cross-page updates go through `Phoenix.PubSub` (`lib/switchback/application.ex:16`, design 6.2).

## Deployment Target
- None. Deployment is an explicit non-goal (design 3) and forbidden by `CLAUDE.md` ("Never ... deploy it, or publish anything"). Judges score from a video and the code; nobody runs the app (design 2).
- The generator's release-oriented settings remain (`config/runtime.exs:41-79`, `config/prod.exs`), unused.

## Cloud Provider
- None detected.

## IaC Tool
- None detected.
- NOTE: no cloud provider exists and deployment is a non-goal, so no IaC is recommended. `config.json` keeps the template default `iac_tool: "terraform"` only because discovery must not drop it; it must not be read as a plan to add Terraform.

## Container Orchestration
- None detected (no Dockerfile, no compose file, no Kubernetes manifests).

## CI/CD Platform
- None detected: there is no `.github/` directory.
- Planned: GitHub Actions with `erlef/setup-beam@v1`, OTP 29, Elixir 1.20.5, running `mix format --check-formatted`, `mix compile --warnings-as-errors`, `mix credo --strict`, `mix test` (design 7, "Gates"). CI stays minimal until the capabilities work (design 9, P0).

## Observability
- Logging: Elixir `Logger`, plain-text formatter with `request_id` metadata: `config/config.exs:53-55`; dev format `config/dev.exs:56`; test level `:warning` (`config/test.exs:21`); prod level `:info` (`config/prod.exs:24`). Destination: stdout.
- Monitoring: `telemetry_metrics` + `telemetry_poller` in `lib/switchback_web/telemetry.ex:1-93`; Phoenix LiveDashboard mounted in dev only at `/dev/dashboard` (`lib/switchback_web/router.ex:29-42`, `config/dev.exs:53`).
- Error tracking: None detected.
- Planned: `:telemetry.span/3` around every Anthropic and GitHub call (design 6.3, 7) and coach metrics in LiveDashboard (design 10, extension 5).

## Secret Management
- Environment variables read in `config/runtime.exs` (`config/runtime.exs:19,24,42-65`). No `.env` file, no vault.
- Dev and test `secret_key_base` values are generator defaults committed in `config/dev.exs:23` and `config/test.exs:17`; prod requires `SECRET_KEY_BASE` (`config/runtime.exs:58-63`).
- Planned variables: `ANTHROPIC_API_KEY`, optional `COACH_MODEL`, optional `GITHUB_TOKEN`, read in `config/runtime.exs` and passed in at call time (design 6.3, 8).
- **Standing rule:** agents never read, print, store or set an API key; tests use stubbed HTTP (`CLAUDE.md` "Never"; design 8 "Key handling").

## Key Dependencies
1. `phoenix` 1.8.17 — web framework (`mix.exs:43`)
2. `phoenix_live_view` 1.2.15 — server-rendered live UI, `start_async`, streams, sticky nested LiveViews (`mix.exs:49`)
3. `ecto_sql` 3.15.0 + `ecto_sqlite3` 0.27.0 — persistence on SQLite (`mix.exs:45-46`)
4. `phoenix_ecto` 4.7.0 — changeset/form integration, SQL sandbox plug (`mix.exs:44`)
5. `bandit` 1.15.0 — HTTP server (`mix.exs:72`)
6. `phoenix_live_dashboard` 0.8.7 + `telemetry_metrics` 1.2.0 + `telemetry_poller` 1.3.0 — metrics (`mix.exs:51,68-69`)
7. `jason` 1.4.5 — JSON (`mix.exs:70`, `config/config.exs:58`)
8. `tailwind` 0.5.2 (Tailwind 4.3.3) + `esbuild` 0.10.1 — asset pipeline (`mix.exs:52-53`)
9. `lazy_html` 0.1.16 — HTML assertions in tests, test only (`mix.exs:50`)
10. `heroicons` v2.2.0 — icons, kept (`mix.exs:54-60`, design 6.4)

Planned, **not installed yet** (design 12; the builder adds them):
- `req` 0.7.5 — HTTP client for the Anthropic and GitHub boundaries. `--no-mailer` means the generator did not add it, although `AGENTS.md:6` calls it "already included".
- `credo` 1.7.19, `stream_data` 1.4.0, `tidewave` 0.9.2 (dev only).

To remove: `daisyui` (`mix.exs:61-67`), per design 6.4. `dns_cluster` (`mix.exs:71`) is generator output with no planned use.

## GitHub Integration
- **GitHub repo**: detected, private, remote `origin` on github.com (owner and name available from `git remote get-url origin`)
- **gh CLI**: installed
- **project scope**: present
- **Existing projects**: 1 project found (unrelated to this repo)
- Repo rules from `CLAUDE.md`: squash and rebase merging are switched off; the repo must not be made public by an agent.
