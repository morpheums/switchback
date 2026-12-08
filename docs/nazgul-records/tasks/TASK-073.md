---
status: DONE
---
# TASK-073: Live e2e suite with the real key (owner approved 2026-12-06): `@moduletag :live` tests run only through `mix switchback.live`

## Metadata
- **ID**: TASK-073
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-072
- **Files modified**: ["lib/mix/tasks/switchback.live.ex", "test/live/*_test.exs", "test/support/live_case.ex", "test/support/live_formatter.ex", "test/test_helper.exs", "test/support/e2e_case.ex", "config/test.exs", ".env.example", "README.md", "docs/agent-decisions.md", ".gitignore", "mix.exs", "test/support/live_gate.ex", "test/support/live_unavailable.ex", "test/mix/tasks/switchback_live_test.exs", "test/switchback/live_harness_test.exs", "test/live/coach_test.exs", "test/live/intake_test.exs"]
- **Base SHA**: eea898835ead7d487d7f4ee99190250947337da1
- **Traces to**: owner approval 2026-12-06; design section 7 (quality bar); design failure table (401 row)
- **Retry count**: 0/3
- **Created at**: 2026-12-06T13:30:05Z
- **Source**: manual (via /nazgul:task add)

## Description
Live e2e suite with the real key (owner approved 2026-12-06): `@moduletag :live` tests under test/live/, excluded by default, run only through a new `mix switchback.live` task that loads .env via Switchback.DotEnv (never reads, prints or logs the key itself; the task only calls DotEnv.load and checks ANTHROPIC_API_KEY is non-empty, failing with a plain message otherwise) then runs `mix test --only live` in MIX_ENV=test with the real Anthropic and GitHub HTTP (no Req.Test plug for these tests: clear the req_options plug in setup and restore on exit). Model: the app's COACH_MODEL (default claude-opus-5-5), effort low. Tests: L1 smoke (one coach turn answers); L2 goal from a pasted synthetic job ad sets a goal whose skill names all resolve; L3 argue a reorder: the prerequisite invariant holds after the coach acts; L4 interview adds a coach-sourced skill; L5 a deliberately bad key (not sk-ant- shaped) gives the 401 failure row; L6 GitHub import of the user named by E2E_GITHUB_USER (owner said: morpheums; skip with a clear message when unset) builds a profile with at least one inferred skill and states the evidence; the CV import uses a synthetic CV fixture (owner chose to skip a real CV). Cap 20 model calls per run via a telemetry handler on [:switchback,:coach,:request]; 429/5xx/timeouts report UNAVAILABLE (never counted as pass); 401/400/invariant breaks FAIL. A summary formatter prints PASS/FAIL/UNAVAILABLE per test. Artifacts only under _build/live/, scanned after the run for anything key-shaped (sk-ant-) and failing if found. No personal data in tracked files: the GitHub user comes only from the env. README 'Live tests' section; decisions in docs/agent-decisions.md. Depends on TASK-072. Files: lib/mix/tasks/switchback.live.ex, test/live/*_test.exs, test/support/live_case.ex, test/support/live_formatter.ex, test/test_helper.exs, test/support/e2e_case.ex, config/test.exs, .env.example, README.md, docs/agent-decisions.md, .gitignore

## Acceptance Criteria
- [x] `test/live/*_test.exs` carry `@moduletag :live`; `test/test_helper.exs` keeps `:live` excluded, so `mix test`, `mix precommit` and CI never run them or touch the network.
- [x] `mix switchback.live` calls `Switchback.DotEnv.load`, checks only that `ANTHROPIC_API_KEY` is non-empty (plain failure message otherwise), then runs `mix test --only live` in `MIX_ENV=test`. The key is never read into a variable beyond that check, printed, logged or written.
- [ ] Live tests clear the `req_options` `Req.Test` plug in setup and restore it on exit, so Anthropic and GitHub calls are real; the model is the app's `COACH_MODEL` (default `claude-opus-5-5`) at effort low.
- [ ] L1 smoke: one coach turn returns an answer.
- [ ] L2: a pasted synthetic job ad sets a goal whose skill names all resolve to catalogue skills.
- [ ] L3: arguing a reorder leaves the prerequisite invariant intact after the coach acts.
- [ ] L4: the interview adds a coach-sourced skill.
- [ ] L5: a deliberately bad key (not `sk-ant-` shaped) gives the 401 failure row; test named `"failure row N: ..."`.
- [ ] L6: GitHub import of the user in `E2E_GITHUB_USER` builds a profile with at least one inferred skill and states its evidence; skipped with a clear message when the variable is unset. CV import uses a synthetic CV fixture only.
- [x] A telemetry handler on `[:switchback, :coach, :request]` caps a run at 20 model calls.
- [x] 429, 5xx and timeouts report UNAVAILABLE (never PASS); 401, 400 and invariant breaks report FAIL. A summary formatter prints PASS/FAIL/UNAVAILABLE per test.
- [x] Artifacts go only under `_build/live/`; after the run they are scanned for anything `sk-ant-` shaped and the run fails if one is found.
- [x] No personal data in tracked files: the GitHub user comes only from the env; `.env.example` documents `E2E_GITHUB_USER` with no value.
- [x] README gains a short 'Live tests' section; the judgment calls are logged in `docs/agent-decisions.md`.
- [x] `mix precommit` passes.

## Implementation Notes
Coordinator, live run and evidence (2026-12-06): on the owner's instruction the coordinator ran `mix switchback.live` in the main tree against the real Anthropic API and GitHub (E2E_GITHUB_USER set by the owner). Result: 7 PASS, 0 FAIL, 0 UNAVAILABLE, 0 SKIPPED; exit 0; "Artifacts in _build/live hold no key-shaped text"; 0 key-shaped lines in the console output. Real tool use observed: L2 search_skills x5 then set_goal (5 skills, all in the catalogue); L3 reorder refused by the hard-prerequisite rule, path unchanged (Elixir, Phoenix, OTP); L4 update_profile (PostgreSQL 3, source answer), with one offer_replies rejected before a valid retry and an empty final text (follow-up); L6 GitHub 8 skills with evidence; L6 CV 3 skills with CV evidence. Evidence for test/live/* and test/test_helper.exs: the owner chose the real run as the evidence (at base they can only fail for a missing harness); red_run_evidence switched off for this one IMPLEMENTED move and back on (docs/agent-decisions.md, commit 26d7e36). Commits: add 26d7e36.
Commit a32b3b1513cbfff84346a64816e5aabbbbf57080 on feat/FEAT-001/TASK-073 (base eea8988).

**What the owner runs:** put `ANTHROPIC_API_KEY` (and optionally `E2E_GITHUB_USER=morpheums`) in `.env`, then `mix switchback.live`. Expect: a line saying whether E2E_GITHUB_USER is set, "Live run: real calls with your key, at most 20 model calls.", the normal ExUnit output, one PASS/FAIL/UNAVAILABLE/SKIPPED line per test, `Live run: N PASS, N FAIL, N UNAVAILABLE, N SKIPPED`, then "Artifacts in _build/live hold no key-shaped text." Seven tests, in order (`--seed 0`): failure row 2 (bad key, 1 call), L1 smoke, L2 job ad, L3 argued reorder, L4 interview answer (coach_test.exs); L6 GitHub import (no model call) and L6 CV synthetic CV (intake_test.exs). Expected cost: roughly 12-18 model calls, hard-capped at 20. Exit code is non-zero if anything is FAIL or UNAVAILABLE.

**Design:** `lib/mix/tasks/switchback.live.ex` (preferred env :test via `mix.exs` cli/0) loads the env file with `Switchback.DotEnv.load/1`, checks the key only for being non-empty, clears `_build/live/`, runs `Mix.Task.run("test", ["--only", "live", "--seed", "0", "--formatter", ExUnit.CLIFormatter, "--formatter", Switchback.LiveFormatter])` in the same VM, then scans `_build/live/` for `sk-ant-` and raises if found. `test/test_helper.exs` calls `Switchback.LiveCase.start!/0` when :live is included: refuses without a key (plain Mix error), starts `Switchback.LiveGate` (cap 20). `Switchback.LiveCase` setup puts the env key into app env, removes the `Req.Test` plug from the coach's and GitHub's `req_options` (coach adapter becomes `Switchback.LiveGate`, which refuses past the cap), restores all three on exit. Model = `Anthropic.model()` (COACH_MODEL), effort low from `Coach.Loop`. `Switchback.LiveUnavailable` marks 429/5xx/timeouts/connection/deadline (and GitHub rate limit/unreachable, cap reached) as UNAVAILABLE; any other error or assertion is FAIL. Judgment calls logged in docs/agent-decisions.md.

**Verified by the agent, without key or network:**
- Default suite: `mix test` 746 passed, 22 excluded (live and e2e excluded); `mix precommit` passes (compile --warnings-as-errors, format, credo --strict, tests), all with ANTHROPIC_API_KEY unset.
- `mix switchback.live --env-file _build/live-check/throwaway.env` (file held only `E2E_GITHUB_USER=probe-user`; ANTHROPIC_API_KEY and E2E_GITHUB_USER unset in the shell): printed "E2E_GITHUB_USER is set..." (so the file was loaded), then `** (Mix) ANTHROPIC_API_KEY is not set. Add it to _build/live-check/throwaway.env ...`, exit 1, no value printed, no test run.
- `mix test --only live` with ANTHROPIC_API_KEY unset: fails fast in test_helper with `** (Mix) ANTHROPIC_API_KEY is not set, so the live tests cannot run...`, no request made.
- Unit tests (default suite): test/switchback/live_harness_test.exs (3 tests: error-kind to verdict chain through `LiveCase.unavailable_or_fail!` and `LiveFormatter.classify`; summary line; cap counting real stubbed `Anthropic.messages` requests and refusing the call past the cap with reason :call_cap) and test/mix/tasks/switchback_live_test.exs (2 tests: child `mix switchback.live` with the key unset; key-shape scan on a tmp dir with and without a planted fake key built at runtime).
- Scratch checks (not committed, deleted): `LiveCase.coach!` collects tools and `record/2` writes JSON, with stubbed HTTP; `go_live/0` swaps req_options to `[adapter: Switchback.LiveGate]` / `[retry: false]` and restores the `Req.Test` plugs on exit.
- `mix test --only e2e` could NOT be run here: no Playwright install exists in this worktree or the main tree, and `mix e2e.setup` downloads over the network, which this task forbids. The e2e block in test_helper is unchanged; the coordinator should run it where Playwright is installed.

**Red runs (hand capture at eea8988, detached worktree, file copied in):** test/switchback/live_harness_test.exs: 0/3 passed; failing: "each coach request counts toward the cap, and a call past it is refused before the network", "the summary line counts every verdict", "429, 5xx and timeouts report UNAVAILABLE, never PASS; 401, 400 and broken invariants FAIL" (modules undefined). test/mix/tasks/switchback_live_test.exs: 0/2 passed; failing: "with no key it stops with a plain message, after reading the given env file" (task missing), "the artifact scan finds key-shaped text and nothing else". red-run.sh captures for both files are below.

**test/live/* are not run by the agent:** they are owner-run with the real key. They compile in the default suite and are excluded. The coordinator decides on red-run evidence for them (they cannot run pre-change or without the key).

**Only the owner's live run can prove:** L1-L6 and failure row 2 against the real API and GitHub; the per-test formatter output on a real run; the cap in a real run; the post-run scan on real artifacts. Those boxes stay unticked. Note for docs/owner-todo.md (outside this task's scope): run `mix switchback.live` once and read `_build/live/summary.txt`.

## Commits
a32b3b1513cbfff84346a64816e5aabbbbf57080

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/live_harness_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: eea898835ead7d487d7f4ee99190250947337da1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/live_harness_test.exs` in a detached worktree at `eea898835ead7d487d7f4ee99190250947337da1`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 26s
  - captured-by: scripts/red-run.sh at 2026-12-06T14:09:37Z
- red-run: test/mix/tasks/switchback_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: eea898835ead7d487d7f4ee99190250947337da1
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/mix/tasks/switchback_live_test.exs` in a detached worktree at `eea898835ead7d487d7f4ee99190250947337da1`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 8s
  - captured-by: scripts/red-run.sh at 2026-12-06T14:09:50Z
<!-- red-run.sh:end -->
