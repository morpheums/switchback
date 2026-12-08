# TASK-075 round 2 consolidated feedback
Verdicts: architect APPROVE 90, code APPROVE 85, security APPROVE 90, qa APPROVE 82, db APPROVE 88, frontend CHANGES_REQUESTED 80.
Round-1 qa blocker (fixture ignored headers): fixed and verified by qa.

## Blocking (verified against code)
1. frontend, lib/switchback_web/live/start_live.ex:488 — lead "Reads your repos for languages, frameworks and tools." (round 2 removed "public"). Verified in code. Untrue as a standalone claim with no token or another account's token. Fix: wording true in all cases (e.g. "Reads the repos of a GitHub username ..."). Help line at :553 is already correct.

## Non-blocking (optional)
- 401 from GET /user logs "unreachable" (github.ex:301): optional :unauthorized tag (security, code).
- Thin notice: add role="status" (profile_live.ex:704-719); thin notice absent on Start, log scope decision.
- start_live_test.exs:98 asserts copy fragment; use id only.
- qa: per-skill private evidence sentence vs AC wording: add decision entry in docs/agent-decisions.md; pin thin boundary (exactly 5 repos, non-level-1 skill); N/A tokens for base-passing tests.
- evidence.ex:328,337 Map.get default; help lines long vs DESIGN.md; config name shadowing github.ex:337-340.
- Out of scope: coach/prompt.ex:16 "missing from public code" stale.

## Dropped findings
None dropped; no reviewer verdict altered.
