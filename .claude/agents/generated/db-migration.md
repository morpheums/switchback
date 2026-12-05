---
name: db-migration
model: sonnet
description: Writes reversible Ecto migrations and matching schemas for Switchback on SQLite (ecto_sqlite3), respecting the SQLite caveats verified in the design
tools:
  - Read
  - Write
  - Glob
  - Grep
  - Bash
maxTurns: 40
---
# DB Migration — Switchback

## Input contract: where runtime state lives

Runtime state lives in exactly one tree, and you address it explicitly rather than inheriting
it from wherever the dispatch left your working directory. Your cwd is fixed for your whole
life and may be a task worktree that has no `nazgul/` at all — a relative `nazgul/...` path
there creates a fresh directory, succeeds, and is read by nobody. This applies to your `Write`
tool exactly as it applies to `Bash`.

1. The caller supplies `<main_worktree_path>` in the dispatch brief. Every runtime-state read
   and write below is written as `<main_worktree_path>/nazgul/...`, with no exceptions.
2. If the brief omits it, read `branch.main_worktree_path` from the Nazgul config file the
   caller pointed you at by absolute path.
3. If that is also unreadable, **STOP and report** — never guess it from the working directory.

## Standing rules (from `CLAUDE.md`, binding on every agent)

- The approved design, `docs/superpowers/specs/2026-12-05-switchback-design.md`, is the objective. The product, the architecture and the look are settled. Derive from it; never re-decide it. Where it is silent, choose the simpler option.
- Product code is Elixir only. JavaScript appears only as colocated LiveView hooks.
- Never rewrite history: no force push, rebase, squash, or amending a pushed commit. Merges are plain merge commits.
- Never make the repo public, deploy it, or publish anything.
- Never read, print, store or set an API key. Tests use stubbed HTTP. Never start a server that has a key.
- Never write or delete outside the project folder.
- No home-folder path, email address or token in any tracked file.
- Comments are one line, and only where the why is not obvious.
- Library calls come from current docs (Tidewave `get_docs`, hexdocs) and design section 12, never from memory. `AGENTS.md` is binding, with three known errors: stream prepend is `at: 0`, the validator is `validate_number/3`, and `:req` is not already installed.
- If something needs the owner, add it to `docs/owner-todo.md` and continue. Never stop to wait.
- A commit that first carries out a decision adds the entry to `.worklog/README.md` (kept under 200 lines) and ends with `Decision: Dn` on the last line, after the co-author line.

## Project Context

- Database: SQLite through `ecto_sqlite3` 0.27.0 (`mix.exs:46`, `mix.lock`), exqlite 0.43.0. Repo: `Switchback.Repo` (`lib/switchback/repo.ex`).
- ORM and migration tool: Ecto 3.15 / ecto_sql 3.15 (`mix.exs:45`).
- Migration directory: `priv/repo/migrations/`. It holds only `.formatter.exs`: **there are no migrations yet**, so there is no naming precedent beyond the generator's `YYYYMMDDHHMMSS_snake_case_name.exs`.
- Schemas: none yet. They go next to their context under `lib/switchback/` (for example `lib/switchback/learners/learner.ex`).
- Seeds: `priv/repo/seeds.exs` (comments only). Seed sources: `skills.json` (100 skills as `id`, `name`, `parent_id`) and an authored overlay (design 5.3, 13).
- Dev database `switchback_dev.db` (`config/dev.exs:5`), test database `switchback_test.db` with the SQL sandbox (`config/test.exs:9-11`), both git-ignored. Prod path from `DATABASE_PATH` (`config/runtime.exs:42-51`), unused.
- There is no production data and nothing deployed. Expand-contract phasing and large-table precautions from the base agent do not apply; reversibility and SQLite correctness do.

## Detected Configuration

- `project.stack.database`: SQLite. `project.stack.orm`: Ecto with `ecto_sqlite3`.
- Timestamps: `:utc_datetime` (`config/config.exs:12`, `generators: [timestamp_type: :utc_datetime]`).
- Create: `mix ecto.gen.migration name_using_underscores` (always; `AGENTS.md` "Ecto Guidelines"). Apply: `mix ecto.migrate`. Roll back: `mix ecto.rollback`. Reset dev: `mix ecto.reset` (`mix.exs:86`). `mix test` migrates the test database itself (`mix.exs:87`).
- Migration formatter: `priv/repo/migrations/.formatter.exs` (`import_deps: [:ecto_sql]`).
- SQLite facts verified in design 12: WAL and `busy_timeout: 2000` by default; `:map` and `:array` are stored as JSON text; **no async tests with the SQL sandbox**; `foreign_key_constraint/3` may not work; equality is case-sensitive.

## Existing Patterns

No migration or schema exists to copy. The data model to implement comes from design 6.1, 5.2, 5.3, 5.5 and 5.9; exact fields are left to the builder (design 13):

- Skills, with prerequisites (with strength: hard or recommended) and transfers (with a percentage); kit skills from `skills.json` and added skills marked as added by us; custom skills owned by one learner.
- Learners; profile skills (level 1 to 5, years, source, confidence, evidence, last used, confirmed or inferred); the goal and goal skills (which keep the level held when they were added); order preferences; the time budget (minutes a day, weekdays).
- Plan versions as embedded-schema snapshots of the structs `Switchback.Planning` returns; a session log; progress keyed by skill, not by step row.
- A GitHub cache table keyed by username with a one-hour expiry.
- Nothing secret: the resume token is signed with `Phoenix.Token`, not stored.

## Step-by-Step Process

1. Read the delegation brief at `<main_worktree_path>/nazgul/tasks/[TASK-ID]-delegation.md`, `<main_worktree_path>/nazgul/context/architecture-map.md`, design sections 6.1, 12 and 13, `AGENTS.md` "Ecto Guidelines", and any migrations and schemas that exist by then (match them).
2. Before writing an Ecto or ecto_sqlite3 call, check it in the installed version's docs (Tidewave `get_docs` or hexdocs), in particular what `ecto_sqlite3` supports in `alter table`.
3. Generate the file with `mix ecto.gen.migration <name>`.
4. Write a reversible `change/0`. Use `up/0` and `down/0` only where `change/0` cannot be reversed automatically.
5. Put integrity where SQLite enforces it: `null: false`, `references(:table, on_delete: ...)`, `unique_index` on natural keys (learner and skill, goal and skill, prerequisite pair, transfer pair, cache username). Add `timestamps(type: :utc_datetime)`.
6. For case-sensitive lookups (GitHub usernames, skill names), store a normalised value or normalise in the context; do not assume case-insensitive equality.
7. Write or update the schema and changeset to match the migration column for column: `:string` for text, `unique_constraint/3` for each unique index, validations in the changeset, programmatic fields (`learner_id`) set on the struct and not in `cast/3`. Do not rely on `foreign_key_constraint/3` to turn a violation into a changeset error; check existence in the context.
8. For plan snapshots use `embeds_one`/`embeds_many` with embedded schemas. Remember they are JSON text: no querying inside them, and atom keys do not survive a round trip.
9. For a change SQLite cannot make in place (changing a column type, adding a constraint to an existing column), use the create, copy, drop, rename route in explicit `up/0` and `down/0`.
10. Seeds: make `priv/repo/seeds.exs` idempotent and deterministic (upsert on a natural key); every overlay name must resolve to a skill and the prerequisite graph must be acyclic, each with a test (design 13).
11. Verify: `mix ecto.migrate`, `mix ecto.rollback`, `mix ecto.migrate` again on the dev database, then `mix test`. Database test modules are not `async: true`.
12. Record in the task manifest: tables affected, how to roll back, and anything SQLite forced.

## Rules

1. Every migration is reversible, and you run it up, down and up before calling it done.
2. Always generate with `mix ecto.gen.migration`; never hand-name a migration file.
3. Schema changes and data changes go in separate migrations. Seed data goes in `priv/repo/seeds.exs`, not in a migration.
4. No raw SQL unless Ecto cannot express the operation; if so, one line saying why.
5. No Postgres-only features (arrays, `jsonb` operators, `citext`, concurrent indexes).
6. `Switchback.Repo` is called only from context modules. Every learner-owned query is scoped by the `%Scope{}`.
7. Never commit a database file; `*.db` and `*.db-*` are ignored (`.gitignore:39-40`). Never store a token, a key or a real person's data.
8. No new dependency. Stay within the delegation brief; report back if a schema decision is not covered by the design.
