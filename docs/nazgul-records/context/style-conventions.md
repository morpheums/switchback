# Style Conventions

Evidence comes from the generator output, which is the only code so far. Where the design sets a convention the code cannot show yet, the design section is cited instead.

## Naming Conventions
- Variables: `snake_case` — `database_path`, `secret_key_base` (`config/runtime.exs:42,58`); `children`, `opts` (`lib/switchback/application.ex:10,26`).
- Functions: `snake_case`; predicates end in `?` and never start with `is_` — `skip_migrations?/0` (`lib/switchback/application.ex:38`); `static_paths/0` (`lib/switchback_web.ex:20`).
- Modules: `PascalCase`, namespaced `Switchback.*` for the domain and `SwitchbackWeb.*` for the web layer — `Switchback.Repo` (`lib/switchback/repo.ex:1`), `SwitchbackWeb.Layouts` (`lib/switchback_web/components/layouts.ex:1`). LiveViews end in `Live` (`SwitchbackWeb.CoachLive`; `AGENTS.md` "LiveView guidelines"). One module per file (`AGENTS.md` "Elixir guidelines").
- Files: `snake_case.ex` matching the module — `core_components.ex`, `page_controller.ex`; templates `name.html.heex`; tests `*_test.exs`.
- Directories: `snake_case` — `lib/switchback_web/components/`, `controllers/`, `live/`; template directories named after the HTML module (`page_html/`, `layouts/`).
- Atoms for kinds and tags: `kind={:info}` (`layouts.ex:92`); DOM ids are kebab-case strings (`"flash-group"`, `"client-error"`, `"coach-panel"`).

## Directory Structure
- Pattern: layer-based at the top (domain `lib/switchback/` against web `lib/switchback_web/`), with Phoenix contexts as the domain's public API.
- Evidence: `lib/switchback.ex:2-8` ("Switchback keeps the contexts that define your domain"), `lib/switchback_web.ex:2-18`. Tests mirror `lib/` under `test/`.
- Designed additions (design 6.1): `lib/switchback/skills*`, `learners*`, `planning/`, `paths*`, `intake/`, `github.ex`, `coach/`, `tiers.ex`; `lib/switchback_web/live/` for one LiveView per capability; function components under `lib/switchback_web/components/`.

## Import Style
- `use SwitchbackWeb, :live_view | :html | :controller | :router` pulls in the shared imports (`lib/switchback_web.ex:22-101`). `CoreComponents` is imported and `Layouts` and `Phoenix.LiveView.JS` are aliased for every template (`lib/switchback_web.ex:83-87`), so they are not re-aliased.
- Full module names or `alias` at the top of the module; `import` kept narrow with `only:` (`lib/switchback_web.ex:70-71`, `test/switchback_web/controllers/error_html_test.exs:5`).
- Routes are verified routes with the `~p` sigil; route helpers are off (`lib/switchback_web.ex:24`, `layouts.ex:43`).
- No barrel files (not an Elixir concept).

## Error Handling
- Pattern in code so far: `raise` with a clear message for missing prod configuration (`config/runtime.exs:43-47,59-63`); bang functions where failure is a bug (`Application.fetch_env!/2`, `lib/switchback/application.ex:14`; `Map.fetch!/2`, `core_components.ex:103-107`).
- Designed (design 6.3, 7): tagged tuples `{:ok, value} | {:error, reason}`; `with` over nested `case`; one tagged error type for every LLM outcome (`Switchback.Coach.Error`); branch on status and error type, never on message text; changesets for all validation; bang functions only where failure is a bug.

## Logging
- Logger: Elixir `Logger`, default formatter, `request_id` metadata.
- Evidence: `config/config.exs:53-55`, `config/dev.exs:56`, `config/test.exs:21`, `config/prod.exs:24`. No `Logger` call exists in `lib/` yet.
- Designed: telemetry spans around external calls (design 6.3, 7). A request struct is never logged (design 6.3).

## Comments
- Style: `@moduledoc` on modules (`lib/switchback.ex:2-8`), `@moduledoc false` for plumbing (`application.ex:4`), `@doc` with `## Examples` on public components (`layouts.ex:14-27`, `core_components.ex:33`), `doc:` on `attr` declarations (`layouts.ex:28-34`).
- Project rule for new code (`CLAUDE.md` "Hackathon bookkeeping"): **comments are one line, and only where the why is not obvious.** The pure core additionally gets typespecs, docs and doctests (design 7).
- The generator files carry multi-line explanatory comment blocks (for example `config/runtime.exs:3-18`, `mix.exs:76-81`, `lib/switchback_web/controllers/error_html.ex:9-20`). Those are generator output, not the house style; do not imitate them, and trim them when a file is touched for a real reason.
- No dead or commented-out code (design 7). The generator's commented-out examples (`lib/switchback/application.ex:18-19`, `router.ex:23-26`) fall under that when their file is edited.
- The one hand-written comment so far shows the house style, one line saying why: `# A sticky LiveView must not render the layout that renders it.` (`lib/switchback_web/live/coach_live.ex:10`).

## Linter/Formatter
- `mix format`: `.formatter.exs` (plugin `Phoenix.LiveView.HTMLFormatter`, inputs `*.{heex,ex,exs}` under `config`, `lib`, `test`, plus `priv/*/seeds.exs`); `priv/repo/migrations/.formatter.exs` for migrations. `mix format --check-formatted` passes at discovery.
- Compiler as linter: `mix compile --warnings-as-errors` (`mix.exs:95`).
- Credo: planned with `--strict` (design 7); not installed, no `.credo.exs`.
- agent-comment-lint (a public plugin the owner uses) checks CSS, JavaScript, YAML and shell, not Elixir (design 8).

## HEEx and LiveView conventions (from `AGENTS.md`, binding)
- Every LiveView template starts with `<Layouts.app flash={@flash} ...>` (`AGENTS.md:10`).
- `{...}` for interpolation, `<%= %>` only for block constructs; class lists as lists (`core_components.ex:68-72`).
- Function components declare `attr` and `slot` (`layouts.ex:28-36`).
- Forms through `to_form/2` and `<.form for={@form} id="...">` with `<.input field={@form[:field]}>`; never a changeset in the template.
- Collections through streams with `phx-update="stream"` and a parent id. Prepend is `at: 0` (the `at: -1` in `AGENTS.md` is a known error, design 8).
- `<.link navigate|patch>`, `push_navigate`, `push_patch`; never `live_redirect`/`live_patch`. Avoid LiveComponents.
- Unique DOM ids on key elements; tests select by id.
- JavaScript only as colocated hooks whose names start with a dot; transitions through `Phoenix.LiveView.JS`; no new inline `<script>`.
- Tailwind 4 with `@theme` tokens in `assets/css/app.css`; never `@apply`; no daisyUI classes in new code.
- Icons through `<.icon name="hero-...">` only.

## Git Conventions
- Commit style: freeform imperative subject in sentence case, no type prefix; an optional body; then the trailer block. Not Conventional Commits.
- Evidence (the four commits on `main`):
  - `Generate the Phoenix app and add the hackathon kit` with a three-line body, the co-author line, then `Decision: D1` as the last line.
  - `Add the approved design, product brief and look reference` with the co-author line.
  - `Render the coach as a sticky LiveView and record the spike` (carries decision D2 and its work-log entry in the same commit).
  - `Set up the Nazgul build loop in local mode`.
- Rules (`CLAUDE.md`; `.worklog/README.md:9-23`; design 8):
  - A commit that first carries out a decision also adds its entry to `.worklog/README.md` and ends with `Decision: Dn` on the last line, after the co-author line. One trailer line per decision.
  - Small commits, on `main` or merged with plain merge commits. Never squash, rebase, amend a pushed commit, or force push.
  - The author email is the repo's configured noreply address.
  - No home-folder paths, emails or tokens in anything tracked.
- No tags exist.
