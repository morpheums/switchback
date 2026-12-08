---
status: DONE
---
# TASK-068: Load .env automatically in dev

## Metadata
- **ID**: TASK-068
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: none
- **Files modified**: ["lib/switchback/dot_env.ex", "test/switchback/dot_env_test.exs", "config/runtime.exs", "README.md", ".env.example", "docs/agent-decisions.md"]
- **Retry count**: 0/3
- **Created at**: 2026-12-06T11:39:51Z
- **Source**: manual (via /nazgul:task add)
- **Base SHA**: 99af6afe45b9a8fc7b1376c1e1e8ca9da72a3ff6

## Commits
b66dfa64fe6532a3bc59704ff03a13e769799f99
23f9806330a0636832f85360c750641c3267edb1
d38f768036620f9d17ec552fbce8bc9f47a73a49

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/dot_env_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 99af6afe45b9a8fc7b1376c1e1e8ca9da72a3ff6
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/dot_env_test.exs` in a detached worktree at `99af6afe45b9a8fc7b1376c1e1e8ca9da72a3ff6`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 18s
  - captured-by: scripts/red-run.sh at 2026-12-06T11:40:51Z
<!-- red-run.sh:end -->

## Description
Load .env automatically in dev: a small Switchback.DotEnv module (parse/1, load/1; shell values win, empty values skipped, missing file is a no-op), called at the top of config/runtime.exs only when config_env() == :dev, so `mix phx.server` reads .env with no shell step. Tests never read .env. Update README and .env.example to the one-step instructions. Files: lib/switchback/dot_env.ex, test/switchback/dot_env_test.exs, config/runtime.exs, README.md, .env.example, docs/agent-decisions.md

## Acceptance Criteria
- [ ] `Switchback.DotEnv.parse/1` turns .env text into key/value pairs; `load/1` sets them in the environment.
- [ ] A variable already set in the shell is never overwritten by .env.
- [ ] Empty values in .env are skipped.
- [ ] A missing .env file is a no-op, not an error.
- [ ] `config/runtime.exs` calls the loader at the top, only when `config_env() == :dev`; the test env never reads .env.
- [ ] README and .env.example describe the one-step run (`mix phx.server` with a filled .env, no shell step).
- [ ] The judgment call is logged in `docs/agent-decisions.md` (call, why, how to reverse).
- [ ] Tests use obviously fake values; no key is read, printed or stored (Standing rule 6). `mix precommit` passes.

## Implementation Notes
Done inline by the coordinator (owner request). Red run: the new test file fails at base (module missing). `mix precommit`: 730 passed. Wiring checked in a throwaway worktree with a probe `.env` (only `COACH_MODEL`, no key): dev read it, a shell value won, the test env kept the default. The owner's own `.env` was never opened.
Rework 1 (code-reviewer blocker): `load/1` returns `{:error, reason}` for a `.env` that exists but cannot be read (only `:enoent` is a no-op), and `runtime.exs` raises with the path and reason. New test (directory as path) failed first with `:ok` vs `{:error, :eisdir}`. The `Code.ensure_loaded?` guard is gone: a fresh worktree with an empty `_build` ran `mix ecto.create` and `mix run` with the probe `.env` read, so Mix compiles before runtime config. 731 passed.
Rework 2 (qa-reviewer blocker, per-case red evidence for the new test). `red-run.sh` takes its pre-change tree from Base SHA (99af6af, before the module existed), so it cannot name this case; captured by hand instead, 2026-12-06: a detached worktree at b66dfa6 (round 1, before the fix) with the 23f9806 test file copied in, `mix test --exit-status 1 test/switchback/dot_env_test.exs` exited 1, "Result: 3/4 passed", failing case `test a .env that exists but cannot be read is an error, not silence`, `left: :ok`, `right: {:error, :eisdir}`. Worktree removed. Also: the missing-file test asserts again that no variable was set, and `load/1` returns the matched error tuple as is.
