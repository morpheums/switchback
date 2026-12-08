# Architecture

## Where to look

| Path | What is there |
|---|---|
| `lib/switchback/skills*` | Skills, prerequisites, transfers, the graph, and the seed from `skills.json` and the overlay |
| `lib/switchback/learners*` | Learners, the `%Scope{}`, profile skills, goals |
| `lib/switchback/planning/` | The pure core: `Gap`, `Estimate`, `Planner`, `Schedule`, `Diff`, `Layout`. No database or HTTP calls |
| `lib/switchback/paths*` | The current plan, versions, session log, step completion |
| `lib/switchback/intake*`, `lib/switchback/github.ex` | Turning a CV, GitHub signals and evidence into skills; the GitHub HTTP boundary |
| `lib/switchback/coach*` | The coach: `Loop` (tool loop), `Tools`, `ToolSpecs` (the tool schemas), `SkipCheck` (the skip check's starter, Elixir parsing and quote matching; `Planning.SkipCredit` maps the verdict to hours), `SessionBrief` (the editor's session brief), `Anthropic` (Req client), `Retry` (retry decisions), `Error`, `Prompt`, `Demo` (dev only) |
| `lib/switchback_web/controllers/mcp_controller.ex`, `lib/switchback_web/mcp/` | The agent endpoint: `McpController`, `Mcp.BodyParser`, `Mcp.Protocol` |
| `lib/switchback_web/plugs/` | `BearerAuth` (the resume token, for the JSON API and `/mcp`) and `OriginCheck` (for `/mcp`) |
| `lib/switchback/tiers.ex` | Stack distance, from `STACK_TIERS.md` |
| `lib/switchback_web/live/` | One LiveView per page (start, profile, goal, gap, path, progress) and the coach panel |
| `lib/switchback_web/components/` | The design system, route rows, schedule chart and charts; `AgentConnect` (the connect dialog), with `SwitchbackWeb.AgentToken` serving the token on click |
| `test/` | Tests, mirroring `lib/` |

Also:

- `docs/superpowers/specs/2026-12-05-switchback-design.md`: the design the build follows.
- `.worklog/README.md`: the decision log, with each decision linked to its commits.
- `docs/agent-setup.md`: how the coding agent was configured, and where its session logs are.
- `docs/challenge.md`: the hackathon brief. `skills.json` and `STACK_TIERS.md` are its kit files.
