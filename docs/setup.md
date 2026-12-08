# Setup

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
| `COACH_SPEED` | Unset by default. `fast`, in any case and with spaces around it trimmed, turns on fast mode; any other value leaves it off. Fast mode answers sooner but doubles the price on `claude-opus-5-5`, has its own rate limit and only works on models with fast mode. |
| `GITHUB_TOKEN` | Sent with GitHub requests to raise the rate limit for the GitHub import. Without it the import still works, with GitHub's anonymous limit of 60 requests an hour. |
| `GITHUB_READ_OWN_PRIVATE` | `true` lets an import of the token's own account read its private repos too (see Limits). Anything else, or unset, keeps every import to public repos. For running Switchback for yourself only. |

The app reads them in `config/runtime.exs`. Tests never need a key: they stub HTTP with `Req.Test`.

To keep them in a file, copy `.env.example` to `.env` (git-ignored) and fill it in. In dev, `mix phx.server` reads `.env` by itself (`Switchback.DotEnv`); a variable already set in your shell wins, and tests never read the file. Never put a value in `.env.example`.

When `ANTHROPIC_API_KEY` is set, the dev-only Tidewave endpoint (`/tidewave`) answers 403, so a coding agent cannot read the key through it.

## Use it from your editor

`POST /mcp` is a hand-written Model Context Protocol endpoint (D20), so a coding agent such as Claude Code can read your path and report work. It takes the same bearer resume token as the JSON API.

- Tools: `read_overview`, `search_skills`, `record_progress`, `record_skip_check` and `todays_session` (editor only). There is also a `today` prompt.
- In the account menu, "Connect your coding agent" shows the setup command with your token masked. "Copy command" copies the whole command, your token included, and the server sends the token only when you click it. Run it in a terminal, from the folder you will practise in.
- The command has this shape, with your server's URL and your token:

```sh
claude mcp add --transport http --scope user switchback <url>/mcp --header "Authorization: Bearer <token>"
```

- To start today's session, type `/mcp__switchback__today` in Claude Code. Or, on a study day, use "Open in VS Code" under Progress's "Done for today". It opens a Claude Code tab in VS Code with that prompt typed in, and you press Enter to start: Claude Code never sends a prompt a link carries. It needs the Claude Code extension. The command saves the server at user scope, so every folder you open in Claude Code has it. The link opens in whichever VS Code window has focus.
- The session's rules ask your agent to open the exercise folder in your editor for you (in VS Code, `code -n <folder>`), then give you its path and the test command.
- The server needs no `ANTHROPIC_API_KEY` for this path: your own agent is the model. No source code is sent. Your agent sends only what it chooses to put in a tool call, such as the minutes spent and a one-line note.
