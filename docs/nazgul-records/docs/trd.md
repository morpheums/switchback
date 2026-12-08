# TRD: Switchback (FEAT-001)

Derived from the design (`docs/superpowers/specs/2026-12-05-switchback-design.md`). Stack, modules and processes are already decided; this file maps them to build units and names the constraints implementers must not forget.

## Current state
Generator output only (Phoenix 1.8.17, SQLite, no mailer, no gettext), kit files, one empty sticky `SwitchbackWeb.CoachLive` from the spike (`nazgul/context/architecture-map.md`). No migrations, no domain code.

## Stack (design 4, 12)
Elixir 1.20.5 / OTP 29; Phoenix 1.8.17; LiveView 1.2.15; ecto_sqlite3 0.27.0; Req 0.7.5 (add it: not generated with `--no-mailer`); credo 1.7.19 and stream_data 1.4.0 (add); tidewave 0.9.2 (dev only). Remove daisyUI (design 6.4).

## Architecture (design 6.1, 6.2)
Modules: `Switchback.Skills`, `Learners` (with `%Scope{}`), `Planning.*` (pure: Gap, Estimate, Planner, Schedule, Diff, Layout), `Paths`, `Intake.*`, `GitHub`, `Coach.{Tools, Loop, Anthropic, Retry, Error}`, `Tiers`, `SwitchbackWeb`. Supervision tree and process rules: design 6.2. Key rules:
- Plan is derived: `Planning.plan(profile, goal, graph, prefs, today)`; stored versions are snapshots; progress is keyed by skill (design 6.1).
- Coach and import run under `Switchback.TaskSupervisor` with `start_async`; no custom GenServer. GitHub per-repo reads use `async_stream_nolink`, bounded, `on_timeout: :kill_task`. Messages carry the run ref (design 6.2).
- Every context function and coach tool takes the scope first; the learner never comes from model output (design 5.6, 5.9).
- The coach is a sticky nested LiveView in one `live_session`, mounted `layout: false`; `Layouts.app` needs a `socket` attr (design 6.4, 12). The spike result is in the work log; fallback is one workspace LiveView with patch navigation (design 12).

## LLM client (design 6.3)
Own Req client, `retry: false`, retry via pure `Retry.decide/2` with an injected sleep, one tagged error type, `:telemetry.span/3` per call. Request rules (no `temperature`, strict tools, append-only history, one user message for all tool results, refusal fallback header) are design 6.3: implementers read it and the `claude-api` skill references it names before writing the module. The key is read in `config/runtime.exs`, passed at call time, never logged.

## Data
SQLite caveats (design 12): no async DB tests, `foreign_key_constraint/3` may not work, case-sensitive equality, JSON text for `:map`. Seed `skills.json` plus an authored overlay (design 5.3, 13): kind and hours for 100 skills, about 10 added stacks, about 50 prerequisite pairs, about 40 transfer pairs, about 8 role templates, one per tier-table stack, and the GitHub signal table. Tests check names resolve and prerequisites are acyclic. GitHub cache is a table (design 6.2).

## Frontend (design 5.10, 6.4)
Port tokens and markup from `docs/design/learning-path.html` into `@theme` in `app.css`; Geist self-hosted; SVG from server via pure `Layout`; colocated hooks only; shared active-step highlighting; tighten the Elixir-to-OTP arrow. Heex comments: agent-comment-lint does not cover `.heex` (design 8).

## Constraints that bind every task
- Process rules from `CLAUDE.md`: plain merge commits, no squash/rebase/force push, `Decision: Dn` trailer, work log under 200 lines, one-line comments, reviews per group (about 8 to 10 groups, one per design 9 stage).
- Use Tidewave `get_docs` before any Phoenix, LiveView, Ecto or Req call (design 8).
- Tests use stubbed HTTP only (`Req.Test`); no key ever.
- No product code outside Elixir.

## Configuration surface
`ANTHROPIC_API_KEY`, `COACH_MODEL` (default `claude-opus-5-5`), `GITHUB_TOKEN` (optional), dev fault switch and clock offset (dev only, design 5.7).

## Artifact Claim Evidence
| Claim | Class | Status | Command | Observed | Disposition |
|---|---|---|---|---|---|
| none: this TRD names no exact generated path, package layout or build output | n/a | n/a | n/a | n/a | n/a |
