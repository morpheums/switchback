# Extensions

Eleven extensions are built beyond the five capabilities. The three optional ones from the design (section 10) are not.

| # | Extension | Built | Where |
|---|---|---|---|
| 1 | GitHub import | Yes | `lib/switchback/github.ex`, `lib/switchback/intake*`, the import on Start |
| 2 | CV import | Yes | The coach reads a pasted CV into profile skills (`lib/switchback/intake*`) |
| 3 | Resume link | Yes | `lib/switchback_web/controllers/resume_controller.ex`, the resume token as a link |
| 4 | Level rubric | Yes | `priv/data/level_rubric.json`, shown on Skill profile under "What the levels mean" |
| 5 | Agent endpoint (MCP) for coding agents | Yes | `POST /mcp`, `lib/switchback_web/controllers/mcp_controller.ex`, `lib/switchback_web/mcp/` |
| 6 | Evaluations against the real model | Yes | `test/live/extraction_eval_test.exs`, `test/live/grading_eval_test.exs`, `mix switchback.live` |
| 7 | Stack distance badge and effect, from the kit's tiers table | Yes | `lib/switchback/tiers.ex`, the badge on Goal and the running head (`lib/switchback_web/components/distance_badge.ex`) |
| 8 | Path history with a diff per version | Yes | `lib/switchback/paths*`, `lib/switchback/planning/diff.ex`, the history list and Restore on Learning path |
| 9 | Calendar export of the sessions (`.ics`) | Yes | `GET /path.ics`, `lib/switchback/calendar.ex`, the download in the budget drawer |
| 10 | JSON API for profile, gap and path | Yes | `GET /api/profile`, `/api/gap`, `/api/path`, with the resume token as a bearer token (`lib/switchback_web/controllers/api_controller.ex`) |
| 11 | Coach metrics in Phoenix LiveDashboard | Yes, dev only | `/dev/dashboard`, fed by the coach telemetry events (`lib/switchback_web/telemetry.ex`), including four `switchback.coach.usage.*` token sums tagged by model |
| | Goal from a target repository | No | |
| | Twenty-minute focus timer | No | |
| | Streaming coach replies | No | |
