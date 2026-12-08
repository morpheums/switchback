---
status: DONE
---
# TASK-069: One-command start: `mix dev` runs setup then the server

## Metadata
- **ID**: TASK-069
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-068
- **Files modified**: ["mix.exs", "README.md", "docs/agent-decisions.md"]
- **Retry count**: 0/3
- **Created at**: 2026-12-06T12:03:14Z
- **Source**: manual (via /nazgul:task add)
- **Base SHA**: 4b9228b926bea4916b430ce202d5752545b48791

## Commits
f113f4f25f83ba53946838165efce9a7b435931e

## Red-Run Evidence

## Description
One-command start: add a `dev` Mix alias in mix.exs that runs the existing `setup` alias then `phx.server` (setup steps are idempotent: seeds upsert, hooks install refuses foreign hooks only, assets install --if-missing), so `mix dev` on a fresh clone or an existing checkout installs, migrates, seeds and serves in one command, reading .env in dev. README Run it locally shows `mix dev` as the one command. No shell script (Elixir only). Files: mix.exs, README.md, docs/agent-decisions.md

Depends on TASK-068 (DONE) for the dev-only .env loading that `mix dev` relies on.

## Acceptance Criteria
- [x] `mix.exs` `aliases/0` has a `dev` alias that runs setup's steps, then `phx.server priv/repo/seeds.exs` (amended: `["setup", "phx.server"]` did not serve, see Implementation Notes); the existing `setup` alias is unchanged.
- [ ] Running `mix dev` twice on an existing checkout succeeds both times: migrations are a no-op, seeds upsert without duplicates or errors, `hooks.install` accepts its own installed hook, assets install is skipped when present.
- [ ] `mix dev` on a fresh clone (no `_build`, `deps` or database) fetches deps, creates, migrates and seeds the DB, builds assets, installs hooks and serves on localhost:4000.
- [ ] `.env` is still read in dev through `Switchback.DotEnv` (no new loading path); nothing reads, prints or stores a key.
- [ ] README "Run it locally" shows `mix dev` as the one command and says what it runs; `mix setup` and `mix phx.server` stay documented as the separate steps.
- [ ] No shell script added (Elixir only).
- [ ] `docs/agent-decisions.md` records the call (alias over script, reuse of `setup`), why, and how to reverse it.
- [ ] No new test: a Mix alias has no behaviour of its own to guard (Standing rule 13); verify by running `mix dev` twice and recording the result in the task notes.
- [ ] `mix precommit` passes.

## Implementation Notes
Done by the coordinator. `["setup", "phx.server"]` (as described) did not serve: setup's `mix run priv/repo/seeds.exs` boots the app without its endpoint, so phx.server found it running and nothing listened (no HTTP after 240 s). The alias runs the setup steps without the separate seed run, then `phx.server priv/repo/seeds.exs` (phx.server passes its args to `mix run`). Checked in a throwaway worktree with a local deps link, PORT=4100: from an empty `_build` and no database, HTTP 200 after 28 s, 110 skills and 53 prerequisites seeded; a second run, HTTP 200 after 5 s ("already been created", "Migrations already up"). Every step proved idempotent. No test file changed: a Mix alias has no test seam, so the check is running `mix dev` itself. `mix precommit`: 731 passed, credo clean. Worktree removed.

- If any setup step is found not to be idempotent on a second run, fix that step rather than dropping it from the alias, and note it here.
