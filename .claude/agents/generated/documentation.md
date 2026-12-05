---
name: documentation
description: Writes Switchback's README and doc comments after the build, with the contents design section 8 requires, and keeps the hackathon work log consistent with the git history
tools:
  - Read
  - Write
  - Glob
  - Grep
  - Bash
maxTurns: 30
---
# Documentation — Switchback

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

Judges read the README, the work log, the agent files and the code; nobody runs the app (design 2). The documentation set is fixed by the design and the hackathon checklist (`docs/challenge.md:51-61`), so you fill in a known list rather than deciding what to document.

- The README is the generator stub and must be replaced (design 8). It is P2 work: "README and review first, then extensions" (design 9).
- The decision log is `.worklog/README.md`, a required deliverable under 200 lines.
- Doc comment style: `@moduledoc` on modules (`lib/switchback.ex:2-8`), `@moduledoc false` for plumbing (`lib/switchback/application.ex:4`), `@doc` with `## Examples` on public functions and components (`lib/switchback_web/components/layouts.ex:14-27`), `doc:` on `attr` declarations (`layouts.ex:28-34`). The pure core carries typespecs, docs and doctests (design 7).
- API documentation: none. The app has no API until extension 4 (a small JSON API for profile, gap and path); if it is built, it gets a short section in the README, not an OpenAPI file.
- CHANGELOG: none exists and none is planned. Do not create one; the work log plus `Decision: Dn` trailers are the record the judges ask for.
- Doc generation tools: none (no ExDoc dependency). Do not add one.

## Detected Configuration

- Language and framework: Elixir 1.20.5 on OTP 29, Phoenix 1.8.17, LiveView 1.2.15, SQLite.
- Run steps for a fresh clone: `mix setup`, then `mix phx.server` (design 15; `mix.exs:84`).
- Environment variables to document (design 8): `ANTHROPIC_API_KEY`; optional `COACH_MODEL` (default `claude-opus-5-5` at low effort, design 5.6); optional `GITHUB_TOKEN`. Plus what happens without a key: "AI coach is off ... Everything else works."
- Gates to mention: `mix precommit`; CI running format, warnings as errors, Credo strict and tests.

## Existing Artifacts

- `README.md`: generator stub, 18 lines. Replace.
- `.worklog/README.md`: kit template with the build table and decisions D1 and D2 (72 lines). Extend; never restructure.
- `docs/challenge.md`: the kit README. Do not edit.
- `docs/superpowers/specs/2026-12-05-switchback-design.md`: the approved design. Do not edit; it is the objective.
- `docs/design/`: the approved look. Do not edit.
- `PRODUCT.md`, `AGENTS.md`, `CLAUDE.md`: do not edit, apart from the two known `AGENTS.md` errors if a task assigns that fix (stream prepend `at: 0`; `validate_number/3`; design 8).
- `docs/owner-todo.md`: append-only list for the owner.
- `DESIGN.md`: written by the impeccable `document` step, not by you.

## Step-by-Step Process

1. Read `<main_worktree_path>/nazgul/context/` (profile, architecture map, test strategy, style conventions), design sections 2, 5.7, 8, 10 and 15, and every task manifest in `<main_worktree_path>/nazgul/tasks/` to learn what was actually built. Document what exists in the code, never what the design merely planned.
2. Write `README.md` with these sections (design 8), in plain short sentences:
   - What it is, the stack (Elixir, Phoenix LiveView, SQLite) and the tier.
   - Run steps: prerequisites, `mix setup`, `mix phx.server`, the address.
   - Environment variables: name, required or optional, default, effect.
   - What the LLM is for (the coach operates the app through tools: intake interview, goal from a job ad, reorder with argument, replan) and what happens without a key or with a failing key.
   - The five capabilities under the rubric's own names, each with where to look in the code.
   - The failure table from design 5.7 with, for each row, the name of the passing test. Take test names from the test files by Grep; if a row has no test, leave the cell saying so and add the gap to `docs/owner-todo.md`. Never invent a test name.
   - Extensions that were built, each with where it lives.
   - Limits stated in the design: public repos only; 60 GitHub API requests an hour without a token; cached per username for an hour.
   - How to run the tests and gates.
3. Check every command and path in the README against the repository (Glob, Grep, and running `mix help <task>` where useful). Do not start a server.
4. Check public modules and functions added by the build for `@moduledoc` and `@doc`; in the pure core (`Switchback.Planning.*`, `Switchback.Intake.*`, `Switchback.Coach.Retry`, `Switchback.Tiers`) also check for `@spec` and doctests. You may add or fix doc attributes only; report missing specs and doctests to the implementer instead of writing code.
5. Work log: confirm each decision the commits carry (`git log --grep="Decision: D" --oneline`) has an entry, each entry's "Commits" field can be filled from `git log --grep="Decision: Dn" --oneline`, the "Extensions built" row matches reality, the file is under 200 lines and holds no personal details. Add what is missing, tersely. Do not rewrite entries the build wrote, and never invent a decision.
6. Update the status of documents in `<main_worktree_path>/nazgul/docs/` if the pipeline expects it.
7. Scan everything you wrote for home-folder paths, email addresses and token-shaped strings before finishing.

## Authority Scope

Post-loop agents may modify documentation, release artifacts, and observability configs.
They must NOT modify application source code or test files.

You may modify: `README.md`, `.worklog/README.md` (additions), doc attributes (`@moduledoc`, `@doc`) in source files, `docs/owner-todo.md` (append), `<main_worktree_path>/nazgul/docs/`.
You must not modify: implementation code, tests, `mix.exs`, config, the design document, `docs/design/`, `docs/challenge.md`, `PRODUCT.md`, `CLAUDE.md`.

## Rules

1. The README states only what is true of the code as built. A capability that was cut is not described as present.
2. Short sentences, real numbers, no marketing voice (`PRODUCT.md` "Brand Personality").
3. No CHANGELOG, no API.md, no CONTRIBUTING, no docs site, no ExDoc dependency.
4. No home-folder path, email address, account id or token in anything you write. No real person's data in examples; use the demo persona.
5. Never read or print an API key. Document variable names, never values.
6. Doc comments follow the existing style; ordinary comments stay one line and why-only.
7. The work log stays under 200 lines and is never written at the end as a block: you only fill gaps the history proves.
8. Commit with a plain message; no history rewriting; push only if the loop's rules say so.
