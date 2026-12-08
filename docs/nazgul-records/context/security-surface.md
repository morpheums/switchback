# Security Surface

The dominant risk in this project is not an attacker. It is a **secret or a personal detail reaching the repository or the session logs**: the history cannot be rewritten (hackathon rule), so a leak cannot be removed (design 3 anti-goals, 8). Every item below is read with that in mind.

## Authentication
- None detected in code. There are no accounts and no passwords, by design (design 3 non-goals).
- Session: signed cookie `_switchback_key`, `same_site: "Lax"`, not encrypted (`lib/switchback_web/endpoint.ex:7-12`).
- Designed (design 5.9): a learner record is created on first visit and its id kept in the signed session cookie. A private resume link carries a `Phoenix.Token` valid 180 days; nothing secret is stored in the database. "Start over" removes the browser's tie to the learner.

## Authorization
- None detected in code.
- Designed (design 5.6, 5.9): an `on_mount` hook loads the learner into a `%Scope{}`; every context function and every coach tool takes the scope first. **Tools act only on the learner in the current session; the learner is never taken from what the model sends.** Custom skills belong to one learner only (design 5.3).
- LiveDashboard is mounted only when `dev_routes` is set (`lib/switchback_web/router.ex:29-42`, `config/dev.exs:53`) and has no authentication. It must stay dev-only.

## Input Validation
- Library: Ecto changesets (`ecto` 3.15, `mix.exs:45`). No schema or changeset exists yet.
- Designed (design 5.6, 7): changesets for all validation; coach tool inputs are validated by the same changesets as the UI; an invalid tool input goes back to the model as an error result (design 5.7). Every skill the model proposes is checked against the graph before it is saved (design 5.2).
- Fields set programmatically (such as `learner_id`) are never listed in `cast` (`AGENTS.md` "Ecto Guidelines").
- Untrusted inputs to plan for: the GitHub username, pasted CV or job-ad text, GitHub API payloads and manifest files, model output, the resume token.

## Data Sanitization
- HEEx escapes interpolated values by default; no `raw/1` call exists in `lib/`.
- SQL goes through Ecto queries only; no raw SQL exists.
- CSRF: `protect_from_forgery` in the browser pipeline (`lib/switchback_web/router.ex:9`); the token reaches LiveView through `assets/js/app.js:28-31`.
- Risk to watch: GitHub repo names, descriptions and model text are attacker-influenced strings that end up in SVG and chat markup. They must be rendered through HEEx interpolation, never `raw/1`.

## Secrets Management
- Environment variables read in `config/runtime.exs`; no `.env`, no vault.
- Committed generator defaults, dev and test only: `secret_key_base` at `config/dev.exs:23` and `config/test.exs:17`; salts at `config/config.exs:23` and `lib/switchback_web/endpoint.ex:10`. These are standard `phx.new` output, not real secrets. Prod reads `SECRET_KEY_BASE` (`config/runtime.exs:58-63`).
- Designed (design 6.3, 8):
  - `ANTHROPIC_API_KEY` and `GITHUB_TOKEN` are read in `config/runtime.exs` and passed in at call time.
  - Req hides only the `authorization` header when a request is inspected, and the Anthropic key travels in `x-api-key`. So: never log or inspect the request, and keep it out of error tuples.
  - A test captures the logs of a failing call and asserts the key is absent.
  - Tidewave must refuse requests on a server that has an API key configured.
  - The agent's dev server (port 4000) runs with no key.
- Agent rule: never read, print, store or set an API key (`CLAUDE.md` "Never").

## CORS/CSP
- CORS: None detected (same-origin app, none needed).
- CSP: `put_secure_browser_headers` (`lib/switchback_web/router.ex:10`) sets Phoenix's default headers. No custom policy.
- `check_origin: false` in dev only (`config/dev.exs:20`). `force_ssl` with HSTS in prod (`config/prod.exs:14-21`), unused because nothing is deployed.

## Rate Limiting
- None detected, and none needed inbound (local app, not deployed).
- Outbound limits are a design concern: 60 unauthenticated GitHub requests an hour with a per-username cache (design 5.2, 12); Anthropic 429 handling honours `retry-after` with a cap and is not retried when the spend limit is reached (design 5.7).

## Known Vulnerable Patterns
- `String.to_atom`, `Code.eval_*`, `raw(`: none in `lib/`.
- `root.html.heex:11-38` holds an inline theme script from the generator. The design keeps the theme script (design 6.4); `AGENTS.md` forbids adding any new inline `<script>`.
- `String.to_integer(System.get_env("PORT", "4000"))` (`config/runtime.exs:24`) raises on a non-numeric value: generator behaviour, acceptable.

## Recommendations
These restate the design; none is a new decision.
- Treat any diff that logs, inspects or returns a Req request, or puts one in an error tuple, as a blocker (design 6.3).
- Reject `String.to_atom/1` on any input, including model tool names and GitHub fields (design 7). Tool dispatch matches on known strings.
- Reject any context function or coach tool that takes a learner id from its arguments instead of the scope (design 5.6).
- Reject real personal data in fixtures, seeds, docs or tests (design 5.2); reject home-folder paths, email addresses and token-shaped strings in any tracked file (design 3, 7 commit gate).
- Keep the fault switch and clock offset dev-only (design 5.7).
- Verify the resume token with `Phoenix.Token.verify/4` and an explicit `max_age` (180 days), with a salt that is not reused elsewhere.
- Bound everything the model or GitHub can make large: loop cap and overall deadline for the coach (design 5.7), repo count and concurrency for the import (design 5.2, 6.2), `receive_timeout` set explicitly (design 6.3).
