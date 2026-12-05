# Switchback

Takes a developer's current skills and a goal (a role, a project or a new stack) and returns a personal learning path to work through step by step. An entry for the Proxify hackathon "Go beyond your stack".

**Status:** in progress. The app is scaffolded and the build is under way; this README grows with it.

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
| `ANTHROPIC_API_KEY` | For the AI coach, which will use Claude through the Anthropic API. The coach is not built yet; without the key it will be off and everything else will work by hand. Today the key only switches off the agent tooling endpoint used in development. |

## Where to look

- `docs/superpowers/specs/2026-12-05-switchback-design.md`: the design the build follows.
- `.worklog/README.md`: the decision log, with each decision linked to its commits.
- `docs/agent-setup.md`: how the coding agent was configured, and where its session logs are.
- `docs/challenge.md`: the hackathon brief. `skills.json` and `STACK_TIERS.md` are its kit files.

## Icons

Skill and brand marks come from [Simple Icons](https://simpleicons.org) v16.39.0 (CC0 1.0), vendored as one sprite at `priv/static/images/skill-icons.svg`. The marks are trademarks of their owners, used only to name the technology, with no endorsement implied. Fallback glyphs are Heroicons (MIT). See `priv/static/images/skill-icons.LICENSE.md`.
