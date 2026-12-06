# Switchback

Takes a developer's current skills and a goal (a role, a project or a new stack) and returns a personal learning path to work through step by step. An entry for the Proxify hackathon "Go beyond your stack".

## Stack

Elixir 1.20 on Erlang/OTP 29, Phoenix 1.8 with LiveView, SQLite through Ecto. Assigned tier: Far (home stack: TypeScript).

## Run it locally

You need Elixir 1.20 and Erlang/OTP 29 (`brew install elixir` on macOS). Nothing else to install: the database is a SQLite file.

```sh
mix setup
mix phx.server
```

Then open [localhost:4000](http://localhost:4000).

Run the tests with `mix test`.

## Environment variables

All are optional. The app runs with none of them set.

| Variable | What it does |
|---|---|
| `ANTHROPIC_API_KEY` | Turns the AI coach on. Without it the coach is off and the rest of the app works. |
| `COACH_MODEL` | The Claude model the coach uses. Default: `claude-opus-5-5`. An unknown name comes back as a "misconfigured request" (failure row 3). |
| `GITHUB_TOKEN` | Sent with GitHub requests to raise the rate limit for the GitHub import. Without it the import still works, with the lower anonymous limit. |

The app reads them in `config/runtime.exs`. Tests never need a key: they stub HTTP with `Req.Test`.

When `ANTHROPIC_API_KEY` is set, the dev-only Tidewave endpoint (`/tidewave`) answers 403, so a coding agent cannot read the key through it.

## What the LLM is for

Everything that decides your path is plain Elixir: the gap, the time estimate, the plan and the schedule. The same input always gives the same path. The LLM does not change that.

The coach is a Claude model with tools. It helps with the work around the path: reading a CV or a GitHub profile into skill suggestions, adding skills and goals, and explaining or adjusting the plan. Its tools call the same functions as the pages, for the signed-in learner only. A result that came from the coach is labelled with its source.

Without a key the coach panel says it is off and makes no request. Every page still works by hand.

## What the tests cover

`mix test` runs without network or key. It covers the planner and schedule, learner scoping, the coach loop and its failure handling, the GitHub import, and the LiveView pages (each page is loaded in a smoke test). It does not cover a real browser or a real Claude call. The dev-only page at `/dev/demo` (a fault switch and a clock offset, in dev only) is not covered by a browser test.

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
| 2 | Key rejected (401, 403) | No retry. Coach stays off until "Try again" | `failure row 2: key rejected, then Try again` (`coach_live_test.exs`); `failure row 2: 401 and 403 are auth errors and are not retried` (`anthropic_test.exs`); `failure row 2: a rejected key (401, 403) is never retried` (`retry_test.exs`) |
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
