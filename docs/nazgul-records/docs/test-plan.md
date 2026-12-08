# Test Plan: Switchback (FEAT-001)

Derived from design 5.7, 7, 15. Tests never use a real key or network (`Req.Test` stubs, synthetic fixtures). DB tests are not async on SQLite; pure tests are.

## Layers
| Layer | What | Rule |
|---|---|---|
| Planning core | Unit tests and doctests for Gap, Estimate, Planner, Schedule, Diff, Layout; StreamData properties: order respects hard prerequisites; planning twice gives the same plan | design 7 |
| Seed data | Every overlay name resolves; prerequisites acyclic | design 13 |
| Coach | One test per row of the failure table (below), `plug: {Req.Test, Switchback.Coach.Anthropic}`; `Retry.decide/2` unit tests; sleep injected; log-capture test asserts the key is absent | design 5.7, 6.3, 7 |
| Intake | Synthetic GitHub fixtures incl. partial failure, unknown user, rate limit, one repo crashing or timing out | design 5.2, 7 |
| LiveView | One test per capability using element ids and `render_async`; sticky coach via `find_live_child/2`; no-AI path for every capability | design 7, 12 |
| Contexts | Scope isolation (a tool cannot act on another learner); forward-only schedule; replan produces version and diff; progress survives replan | design 5.5, 5.6, 6.1 |
| Coming back | Cookie restore; valid and invalid resume token; start over | design 5.9 |

## Failure table coverage (design 5.7, one test each)
No key; 401/403; 400/404/413; 429 (with retry-after, and spend limit not retried); 500/503/504/529 (two retries); timeout and connection error (one retry); malformed or non-JSON 200; refusal and truncated reply (no tool run); invalid tool input returned to the model; loop cap and deadline; coach task crash; Stop and cut-off run (no half history); GitHub unreachable, unknown user, rate limited; one repo read crashes or times out.

## Gates
`mix format --check-formatted`, `mix compile --warnings-as-errors`, `mix credo --strict`, `mix test` (design 7); commit gate for key patterns, home paths, emails, `Decision:` trailers, work log length. Commands come from `nazgul/config.json` `project.*`.

## Manual and owner checks (go to `docs/owner-todo.md`, not blockers)
Live API smoke run and fixtures; keyed-server coach checks; screen review; video. Fault switch gives the designed message for timeout, 500, 429, garbage (design 15).

## Acceptance Criteria Verification
| Criterion | How verified | Where |
|---|---|---|
| AC1 AI-off | LiveView tests per capability with no key | LiveView layer |
| AC2 failure table | Named tests, listed in README | Coach layer |
| AC3 key messages | No-key and 401 tests | Coach layer |
| AC4 look | Owner review of rendered pages; impeccable detector against the running app at the end | Owner and P2 |
| AC5 gates | `mix precommit` and CI | Gates |
| AC6 coming back | Cookie and token tests | Coming back |
| AC7 no secrets | Commit gate and log scrub task; Nazgul state files checked before commit | Gates |
| AC8 fresh clone | Owner or final review runs `mix setup` | Final |
| AC9 README | Review checklist | P2 |

## Artifact Claim Evidence
| Claim | Class | Status | Command | Observed | Disposition |
|---|---|---|---|---|---|
| none: no exact generated path, package layout or build output is claimed | n/a | n/a | n/a | n/a | n/a |
