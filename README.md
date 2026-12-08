<p align="center">
  <img src="docs/images/logo.svg" alt="Switchback logo" width="96">
</p>

<h1 align="center">Switchback</h1>

<p align="center">A personal learning path for engineers: your skills, a goal, and the steps between.</p>

<p align="center">
  <img alt="Elixir 1.20" src="https://img.shields.io/badge/Elixir-1.20-4B275F?logo=elixir&logoColor=white">
  <img alt="Phoenix LiveView 1.2" src="https://img.shields.io/badge/Phoenix_LiveView-1.2-F0532D?logo=phoenixframework&logoColor=white">
  <img alt="Claude" src="https://img.shields.io/badge/Claude-coach-D97757?logo=anthropic&logoColor=white">
  <img alt="1162 tests passing" src="https://img.shields.io/badge/tests-1162%20passing-2EA043">
  <img alt="MIT licence" src="https://img.shields.io/badge/licence-MIT-6E7681">
</p>

![Gap analysis: what you know trims the path](docs/images/gap.png)

Switchback takes your current skills and a goal (a role, a project or a new stack) and returns a path to work through step by step. An entry for the Proxify hackathon "Go beyond your stack". Assigned tier: Far (home stack: C# (.NET)).

**Watch the 3-minute demo:** [youtu.be/rvwGz4Fc1jo](https://youtu.be/rvwGz4Fc1jo)

## How it works

Five steps, one tab each:

1. **Skill profile**: your skills and levels, read from a CV, from GitHub, or added by hand.
2. **Goal**: the role, project or stack you are switching to.
3. **Gap analysis**: what you already have against what the goal needs, in hours.
4. **Learning path**: ordered steps with dates, fitted to your minutes a day.
5. **Progress check**: today's session, done from the app or from your coding agent in VS Code.

An AI coach works beside every step. Switchback's own code computes the numbers.

## Quick start

You need Elixir 1.20 and Erlang/OTP 29. The database is a SQLite file.

```sh
mix dev
```

It fetches dependencies, sets up the database and assets, starts the server, seeds the skill catalogue and opens [localhost:4000](http://localhost:4000). `mix setup` then `mix phx.server` also work. More in [docs/setup.md](docs/setup.md).

## Environment variables

All are optional. The app runs with none of them set.

| Variable | What it does |
|---|---|
| `ANTHROPIC_API_KEY` | Turns the AI coach on. |
| `COACH_MODEL` | The Claude model the coach uses. Default `claude-opus-5-5`, at low effort. |
| `GITHUB_TOKEN` | Raises GitHub's rate limit for the import. |

**What the LLM is for.** The coach is a Claude model with tools. It interviews you about weak points, reads a CV or a job ad into skills, checks your own work to move your hours, and argues about order. The engine still owns every number: the gap, the estimate and the schedule are plain Elixir.

**Without a key,** the coach panel says "AI coach is off: ANTHROPIC_API_KEY is not set." and makes no request. Every page still works by hand. A rejected key shows "The API key was rejected." and the coach stays off until "Try again".

## Documentation

| Doc | What is in it |
|---|---|
| [docs/setup.md](docs/setup.md) | Run it locally, every variable, use it from your editor |
| [docs/how-it-works.md](docs/how-it-works.md) | What the LLM is for, the five capabilities, limits |
| [docs/architecture.md](docs/architecture.md) | Where to look: the module map |
| [docs/testing.md](docs/testing.md) | Tests and gates, end-to-end and live tests, evaluations, the failure table with test names |
| [docs/extensions.md](docs/extensions.md) | The eleven extensions and where they live |
| [docs/credits.md](docs/credits.md) | Icons and licences |
| [docs/design/](docs/design/README.md) | The look: `DESIGN.md`, the states gallery |
| [docs/quality/](docs/quality/) | Reviews and sign-off |
| [docs/superpowers/specs/](docs/superpowers/specs/) | The approved design and its addition |
| [.worklog/README.md](.worklog/README.md) | The decision log |
| [docs/agent-decisions.md](docs/agent-decisions.md) | Every judgment call the coding agent made |
| [docs/nazgul-records/](docs/nazgul-records/) | The build loop's records: the plan, 141 task manifests and every reviewer's verdict per group |
| [.session-logs/scrubbed/](.session-logs/scrubbed/) | The coding agent's 12 main session logs, with paths, emails, keys, images and diagnostics removed |
| [docs/challenge.md](docs/challenge.md) | The hackathon brief |

## Built with

Elixir 1.20 on Erlang/OTP 29, Phoenix 1.8 with LiveView, SQLite through Ecto, Claude through the Anthropic API.

**Tests:** 1162 tests (ExUnit, including doctests and properties) run with `mix test`, with no network and no key. Browser (e2e) and live suites run separately. See [docs/testing.md](docs/testing.md).

Built for the Proxify hackathon "Go beyond your stack".

## Licence

MIT, see [LICENSE](LICENSE). Third-party icons and the font keep their own licences: see [docs/credits.md](docs/credits.md).
