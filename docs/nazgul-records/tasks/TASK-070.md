---
status: DONE
---
# TASK-070: `mix dev` opens the browser: `phx.server --open` in the dev alias's last step

## Metadata
- **ID**: TASK-070
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-069
- **Files modified**: ["mix.exs", "README.md", "docs/agent-decisions.md"]
- **Retry count**: 0/3
- **Created at**: 2026-12-06T12:23:37Z
- **Source**: manual (via /nazgul:task add)
- **Base SHA**: f113f4f25f83ba53946838165efce9a7b435931e

## Commits
41f2d5bd18211ad276a5074257ec7511b2ae7b2f

## Red-Run Evidence

## Description
mix dev opens the browser: add Phoenix's --open flag to the dev alias's last step (`phx.server --open priv/repo/seeds.exs`), so the default browser opens the app once the endpoint is up. README Run it locally says so. Files: mix.exs, README.md, docs/agent-decisions.md.

Depends on TASK-069 (DONE), which added the `dev` alias this task edits.

Checked in the installed Phoenix (`deps/phoenix/lib/mix/tasks/phx.server.ex`): `--open` is a documented `phx.server` option; the task removes it from the args and passes the rest (`priv/repo/seeds.exs`) to `mix run`, so the seed run is unchanged. The browser opens from `Phoenix.Endpoint.Supervisor` when the endpoint starts, which can be just before the seed script finishes.

## Acceptance Criteria
- [ ] The `dev` alias's last step in `mix.exs` is `phx.server --open priv/repo/seeds.exs`; every other step, and the `setup` alias, are unchanged.
- [ ] `mix dev` still seeds (skills and prerequisites present after a run) and serves on localhost:4000; the default browser opens the app once.
- [ ] If the browser opens before seeding ends and the first page shows no skills, note it here and in `docs/agent-decisions.md` (a reload fixes it); do not reorder the alias to work around it unless the page is broken.
- [ ] `mix phx.server` on its own does not open a browser (no config-level `browser_open`).
- [ ] README "Run it locally" says `mix dev` opens the app in the default browser, and that `mix setup` then `mix phx.server` is the way to start without opening one.
- [ ] `docs/agent-decisions.md` records the call (flag on the alias, not a config setting), why, and how to reverse it (drop `--open`).
- [ ] No new test: a Mix alias flag has no behaviour of its own to guard (Standing rule 13); verify by running `mix dev` and recording the result here.
- [ ] `mix precommit` passes.

## Implementation Notes
Done by the coordinator. Only the alias's last step changed, to `phx.server --open priv/repo/seeds.exs`; `setup` is untouched. Checked in a throwaway worktree (local deps link, PORT=4100) with a stand-in `open` first on PATH that only logs its arguments, so no real browser opened: `mix dev` reached HTTP 200 after 39 s and `open` was called once with `http://localhost:4100`; plain `mix phx.server` reached HTTP 200 and `open` was never called. The first page showed no empty-catalogue problem worth reordering for (the database already held the seed from the run before). No test file changed (an alias has no test seam). `mix precommit`: 731 passed, credo clean. Worktree removed.
