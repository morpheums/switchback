# Switchback

Takes a developer's current skills and a goal (a role, a project or a new stack) and returns a personal learning path to work through step by step. An entry for the Proxify hackathon "Go beyond your stack".

## Stack

Elixir 1.20 on Erlang/OTP 29, Phoenix 1.8 with LiveView, SQLite through Ecto. Assigned tier: Far (home stack: TypeScript).

## Run it locally

You need Elixir 1.20 and Erlang/OTP 29 (`brew install elixir` on macOS). Nothing else to install: the database is a SQLite file.

```sh
mix dev
```

That is the one command, on a fresh clone or every day after. It fetches the dependencies, creates and migrates the database, builds the assets, installs the commit hooks, then starts the server, seeds the skill catalogue and opens [localhost:4000](http://localhost:4000) in your browser, reading `.env` if you have one. Every step is safe to repeat. `mix setup` and `mix phx.server` still work on their own; `mix phx.server` opens no browser.

## Environment variables

All are optional. The app runs with none of them set.

| Variable | What it does |
|---|---|
| `ANTHROPIC_API_KEY` | Turns the AI coach on. Without it the coach is off and the rest of the app works. |
| `COACH_MODEL` | The Claude model the coach uses. Default: `claude-opus-5-5`, run at low effort. An unknown name comes back as a "misconfigured request" (failure row 3). |
| `GITHUB_TOKEN` | Sent with GitHub requests to raise the rate limit for the GitHub import. Without it the import still works, with GitHub's anonymous limit of 60 requests an hour. |
| `GITHUB_READ_OWN_PRIVATE` | `true` lets an import of the token's own account read its private repos too (see Limits). Anything else, or unset, keeps every import to public repos. For running Switchback for yourself only. |

The app reads them in `config/runtime.exs`. Tests never need a key: they stub HTTP with `Req.Test`.

To keep them in a file, copy `.env.example` to `.env` (git-ignored) and fill it in. In dev, `mix phx.server` reads `.env` by itself (`Switchback.DotEnv`); a variable already set in your shell wins, and tests never read the file. Never put a value in `.env.example`.

When `ANTHROPIC_API_KEY` is set, the dev-only Tidewave endpoint (`/tidewave`) answers 403, so a coding agent cannot read the key through it.

## What the LLM is for

Everything that decides your path is plain Elixir: the gap, the time estimate, the plan and the schedule. The same input always gives the same path. The LLM does not change that.

The coach is a Claude model with tools. It operates the app the way the buttons do:

- After a GitHub import it reads the overview and asks only about weak or conflicting points (a work skill missing from public code, a skill untouched for years), one question at a time with reply buttons.
- It turns a pasted CV into profile skills, and a pasted job ad into goal skills.
- It argues about order. A move against a hard prerequisite is refused with the chain and the two legitimate routes (mark the prerequisite as known, or drop the dependent skill). A move against a recommended order gets one pushback with the reason, then goes through if you insist.
- It sets the time budget and records progress, and the path replans live while it works.
- It knows which page you are on. Each message you send goes with a short `[Page: Gap analysis]` line, and moving to another page shows "Now on Gap analysis" in the panel with two or three starter questions for that page. The conversation carries on across pages.

Its 11 tools (`lib/switchback/coach/tools.ex`) call the same context functions and changesets as the pages, for the signed-in learner only. A result that came from the coach is labelled with its source. A run stops after 8 model turns or 2 minutes.

Without a key the coach panel says "AI coach is off: ANTHROPIC_API_KEY is not set." and makes no request. With a rejected key it says "The API key was rejected." and stays off until "Try again". Either way every page still works by hand.

## The five capabilities

| Capability | Page | Where to look |
|---|---|---|
| Skill profile | Start, Profile, Goal | `Switchback.Learners`, `Switchback.Intake` (GitHub signals and evidence), `lib/switchback_web/live/start_live.ex`, `profile_live.ex`, `goal_live.ex` |
| Gap analysis | Gap | `Switchback.Planning.Gap`, `Planning.SkipCredit` (what you can skip from a related skill), `Planning.Layout` (route rows), `lib/switchback_web/live/gap_live.ex` |
| Learning path | Learning path | `Switchback.Planning.Planner`, `Planning.Estimate` (hours), `Planning.Schedule` (sessions and dates), `lib/switchback_web/live/path_live.ex` |
| Progress check | Progress | `Switchback.Paths` (sessions, step completion, versions), `Planning.Diff` (what changed and why), `lib/switchback_web/live/progress_live.ex` |
| Agent feature | Coach panel on every page | `Switchback.Coach.Loop`, `Coach.Tools`, `Coach.Anthropic`, `Coach.Retry`, `lib/switchback_web/live/coach_live.ex` |

## Limits

- GitHub import reads public repositories only, by default. With `GITHUB_READ_OWN_PRIVATE=true` it also reads your own private ones when `GITHUB_TOKEN` belongs to the account you import (checked with `GET /user`); without it, no `GET /user` call is made and the token only raises the rate limit. The app has no sign-in, so anyone using that server who imports that account would see skills drawn from those private repos: that is why it is off by default and meant only for a server you run for yourself. A published app should offer a GitHub sign-in instead (not built). An own import is never cached; evidence from a private repo says "includes private repos".
- After a thin import (under 5 repos scanned, or every skill at level 1) Skill profile says the levels may read low and offers Edit levels.
- Levels follow one 1 to 5 rubric (`priv/data/level_rubric.json`): years, what was built and how recent. Skill profile shows it under "What the levels mean", and the coach's system prompt carries the same text. An import's level is only an estimate: repo dates are a hint ("repos since 2019"), and a CV's years come from its job dates. Every level from an import, a CV or typed by hand is an estimate until you confirm it; "Check my levels with the coach" walks through the estimates and the coach sets a level only after you confirm it. Without the coach each estimate row has its own Confirm.
- Without `GITHUB_TOKEN`, GitHub allows 60 API requests an hour. A rate-limited import says when the limit resets; manual entry still works.
- A complete public import is cached per username for an hour. It reads up to 100 repos and scans the 10 most recently pushed non-fork repos for manifests.

## Tests and gates

`mix test` runs without network or key. It covers the planner and schedule, learner scoping, the coach loop and its failure handling, the GitHub import, and the LiveView pages (each page has its own LiveView test). It does not cover a real browser (see End-to-end tests) or a real Claude call. The dev-only page at `/dev/demo` (a fault switch and a clock offset, in dev only) is not covered by a browser test.

- `mix precommit` compiles with warnings as errors, drops unused deps, formats, runs `credo --strict` and the tests.
- CI (`.github/workflows/ci.yml`) runs `mix format --check-formatted`, `mix compile --warnings-as-errors`, `mix credo --strict` and `mix test`.
- The commit hooks in `.githooks/` (`mix switchback.commit_gate`) scan staged changes for keys, home paths and emails, check that a `Decision: Dn` trailer names an entry in the work log, and keep the work log under 200 lines.

### End-to-end tests

Browser journeys in `test/e2e/` run in headless Chromium through `phoenix_test_playwright`. They are tagged `:e2e`, so `mix test`, `mix precommit` and CI skip them.

- One-time install, after `mix setup`: `mix e2e.setup`. It needs Node.js and downloads the Playwright driver and Chromium into `_build/playwright/` (npm's cache goes there too). It sets `PLAYWRIGHT_BROWSERS_PATH` itself.
- Run: `mix test --only e2e`. The run rebuilds the assets, serves the app on port 4002 and points Playwright at `_build/playwright/browsers`.
- The coach and GitHub answer from in-VM `Req.Test` stubs, so no key and no network are needed.
- Artifacts stay under `_build/e2e/`: `PW_SCREENSHOT=true` saves screenshots to `_build/e2e/screenshots/`, `PW_TRACE=true` saves traces to `_build/e2e/traces/`, and the browser's temp profile lives in `_build/e2e/tmp/`.

### Live tests

`mix switchback.live` runs the tests in `test/live/` against the real Anthropic API and GitHub. It uses your own key, so every run costs money. `mix test`, `mix precommit` and CI never run them: they are tagged `:live` and excluded.

- Put `ANTHROPIC_API_KEY` in `.env` (or export it), then run `mix switchback.live`. Without the key it stops with a plain message. `--env-file PATH` reads another file instead of `.env`.
- Each case may make 8 model calls and a run at most 64, so no case starves another; a case that would go past either limit reports UNAVAILABLE (reason `call_cap`). `mix switchback.live test/live/coach_test.exs:105` runs one case. The coach uses `COACH_MODEL` at low effort, as the app does.
- It covers a smoke turn, a goal from a pasted job ad, an argued reorder (hard prerequisites stay first), an interview answer, a bad key (failure row 2), a GitHub import and a synthetic CV import.
- Set `E2E_GITHUB_USER` to the GitHub account to import. Without it the GitHub import test is skipped.
- Each test prints PASS, FAIL or UNAVAILABLE, then a summary line. Rate limits, server errors and timeouts are UNAVAILABLE, never PASS; a rejected key, a rejected request or a broken rule is FAIL.
- Artifacts (reply text, tools run, the summary) go to `_build/live/`. After the run, even a failing one, they are scanned, and the run fails if any file holds key-shaped text or the text of `ANTHROPIC_API_KEY` or `GITHUB_TOKEN`. The per-test lines and the summary are also in `_build/live/summary.txt`.
- The exit is non-zero on any FAIL or UNAVAILABLE. Do not run it alongside another `mix test`: both use the same SQLite database and fail each other.

## Where to look

| Path | What is there |
|---|---|
| `lib/switchback/skills*` | Skills, prerequisites, transfers, the graph, and the seed from `skills.json` and the overlay |
| `lib/switchback/learners*` | Learners, the `%Scope{}`, profile skills, goals |
| `lib/switchback/planning/` | The pure core: `Gap`, `Estimate`, `Planner`, `Schedule`, `Diff`, `Layout`. No database or HTTP calls |
| `lib/switchback/paths*` | The current plan, versions, session log, step completion |
| `lib/switchback/intake*`, `lib/switchback/github.ex` | Turning a CV, GitHub signals and evidence into skills; the GitHub HTTP boundary |
| `lib/switchback/coach*` | The coach: `Loop` (tool loop), `Tools`, `Anthropic` (Req client), `Retry` (retry decisions), `Error`, `Prompt`, `Demo` (dev only) |
| `lib/switchback/tiers.ex` | Stack distance, from `STACK_TIERS.md` |
| `lib/switchback_web/live/` | One LiveView per page (start, profile, goal, gap, path, progress) and the coach panel |
| `lib/switchback_web/components/` | The design system, route rows, schedule chart and charts |
| `test/` | Tests, mirroring `lib/` |

Also:

- `docs/superpowers/specs/2026-12-05-switchback-design.md`: the design the build follows.
- `.worklog/README.md`: the decision log, with each decision linked to its commits.
- `docs/agent-setup.md`: how the coding agent was configured, and where its session logs are.
- `docs/challenge.md`: the hackathon brief. `skills.json` and `STACK_TIERS.md` are its kit files.

## When something fails

Each row of the failure table in the design (section 5.7) has tests. Names are as they appear in `test/`.

| # | Failure | Behaviour | Tests |
|---|---|---|---|
| 1 | No API key | Coach says it is off. No request is made | `failure row 1: no key` (`coach_live_test.exs`); `failure row 1: Coach.run with no key makes no request` (`loop_test.exs`); `failure row 1: no key attempts no request` (`anthropic_test.exs`); `failure row 1: no API key is never retried` (`retry_test.exs`) |
| 2 | Key rejected (401, 403) | No retry. Coach stays off until "Try again" | `failure row 2: key rejected, then Try again` (`coach_live_test.exs`); `failure row 2: 401 and 403 are auth errors and are not retried` (`anthropic_test.exs`); `failure row 2: a rejected key (401, 403) is never retried` (`retry_test.exs`); `failure row 2: a bad key gets the 401 rejection and is not retried` (`test/live/coach_test.exs`, live run only) |
| 3 | Misconfigured request (400, 404, 413) | No retry. A message names the problem | `failure row 3: a refused request names the problem and keeps the box open` (`coach_live_test.exs`); `failure row 3: 400, 404 and 413 are not retried` (`anthropic_test.exs`); `failure row 3: 400, 404 and 413 are never retried` (`retry_test.exs`) |
| 4 | Rate limit (429) | Retry after `retry-after`, capped, with a notice. No retry at the spend limit | `failure row 4: a busy API shows the retry notice with Stop`, `failure row 4: the spend limit stops at once and says so` (`coach_live_test.exs`); `failure row 4: 429 honours a capped retry-after and notifies, then gives up`, `failure row 4: a spend limit is not retried` (`anthropic_test.exs`); `failure row 4: 429 honours retry-after`, `failure row 4: a long retry-after is capped`, `failure row 4: 429 without retry-after backs off`, `failure row 4: 429 stops after three retries`, `failure row 4: spend limit is not retried` (`retry_test.exs`) |
| 5 | Server error (500, 503, 504, 529) | Two retries with backoff and a notice, then stop | `failure row 5: a server error after 3 tries offers Try again` (`coach_live_test.exs`); `failure row 5: a server error after a tool ran still reports that tool as done` (`loop_test.exs`); `failure row 5: 5xx retries twice with backoff, then stops`, `failure row 5: a retry that succeeds returns the message` (`anthropic_test.exs`); `failure row 5: server errors get two retries with backoff` (`retry_test.exs`) |
| 6 | Timeout, connection error | One retry, then stop | `failure row 6: a timeout after its one retry offers Try again` (`coach_live_test.exs`); `failure row 6: timeout and connection errors retry once, then stop` (`anthropic_test.exs`); `failure row 6: timeout and connection error get one retry` (`retry_test.exs`) |
| 7 | Malformed reply, or a 200 that is not JSON | Treated as a failure. No tool runs | `failure row 7: an unreadable reply` (`coach_live_test.exs`); `failure row 7: a malformed reply runs no tool`, `failure row 7: a 200 that is not JSON runs no tool` (`loop_test.exs`); `failure row 7: malformed and non-JSON 200 replies are failures` (`anthropic_test.exs`); `failure row 7: a malformed reply is never retried` (`retry_test.exs`) |
| 8 | Refusal or truncated reply | No tool runs from that turn. A plain notice | `failure row 8: a refusal has no action`, `failure row 8: a refusal after a tool ran does not say nothing was run` (`coach_live_test.exs`); `failure row 8: refusal and truncated turns run no tool` (`loop_test.exs`); `failure row 8: a refusal or truncated reply is never retried` (`retry_test.exs`) |
| 9 | Invalid tool input | Returned to the model as an error. Nothing changes | `failure row 9: invalid tool input returns an error and changes nothing` (`tools_test.exs`) |
| 10 | Loop cap or deadline | Stop and report what was done | `failure row 10: the step cap lists what was done` (`coach_live_test.exs`); `failure row 10: the loop cap stops and reports what was done`, `failure row 10: the overall deadline stops the run` (`loop_test.exs`); `failure row 10: the loop cap and the deadline are never retried` (`retry_test.exs`) |
| 11 | Coach task crashes | "Coach stopped unexpectedly. Your data is safe." | `failure row 11: a crashed task says so and the panel survives` (`coach_live_test.exs`); `failure row 11: a crashed run is never retried` (`retry_test.exs`) |
| 12 | Stop pressed, or a run cut off after a tool call | The run is cancelled. Nothing half-finished is kept | `failure row 12: Stop cancels and nothing half-finished is kept`, `failure row 12: a turn cut off after a tool call never reaches later requests` (`coach_live_test.exs`); `failure row 12: a cancelled run is never retried` (`retry_test.exs`) |
| 13 | GitHub unreachable, unknown user, rate limited | A clear message with the reset time. Manual entry stays | `failure row 13: GitHub unreachable gives an error and no crash`, `failure row 13: an unknown user is reported as not found`, `failure row 13: rate limited carries the reset time` (`github_test.exs`); `failure row 13: a rate-limited import shows the reset time and manual entry still works` (`import_test.exs`) |
| 14 | One repo crashes or times out during import | That repo is skipped and reported. The import carries on | `failure row 14: a repo that crashes is skipped and the rest import`, `failure row 14: a repo that times out is skipped and the rest import` (`github_test.exs`); `failure row 14: a repo that crashes is named as skipped, and the rest still import` (`import_test.exs`) |

## Extensions

Five extensions from the design (section 10) are built. The three optional ones are not.

| Extension | Built | Where |
|---|---|---|
| Stack distance badge and effect, from the kit's tiers table | Yes | `lib/switchback/tiers.ex`, the badge on Goal and the running head (`lib/switchback_web/components/distance_badge.ex`) |
| Path history with a diff per version | Yes | `lib/switchback/paths*`, `lib/switchback/planning/diff.ex`, the history list and Restore on Learning path |
| Calendar export of the sessions (`.ics`) | Yes | `GET /path.ics`, `lib/switchback/calendar.ex`, the download in the budget drawer |
| JSON API for profile, gap and path | Yes | `GET /api/profile`, `/api/gap`, `/api/path`, with the resume token as a bearer token (`lib/switchback_web/controllers/api_controller.ex`) |
| Coach metrics in Phoenix LiveDashboard | Yes, dev only | `/dev/dashboard`, fed by the coach telemetry events (`lib/switchback_web/telemetry.ex`) |
| Goal from a target repository | No | |
| Twenty-minute focus timer | No | |
| Streaming coach replies | No | |

## Icons

Skill and brand marks come from [Simple Icons](https://simpleicons.org) v16.39.0 (CC0 1.0), vendored as one sprite at `priv/static/images/skill-icons.svg`. The marks are trademarks of their owners, used only to name the technology, with no endorsement implied. Fallback glyphs are Heroicons (MIT). See `priv/static/images/skill-icons.LICENSE.md`.
