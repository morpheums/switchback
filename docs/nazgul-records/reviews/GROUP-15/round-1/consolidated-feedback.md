# GROUP-15 consolidated feedback
Verdict: CHANGES_REQUESTED (code-reviewer 85, qa-reviewer 80). Architect, security, db, frontend approve.

## TASK-103 (README)
1. README.md:194: grading live command uses `:14` and `:35`; change to `test/live/grading_eval_test.exs:15 test/live/grading_eval_test.exs:38` (test definition lines). docs/agent-decisions.md:1376 and :1378 quote the old numbers; update or note they were the pre-edit lines.

## TASK-105 (red-run bookkeeping)
2. Add red-run.sh entries (base 8f88bdf) for test/switchback_web/live/agent_connect_test.exs and test/e2e/agent_token_test.exs, and re-capture gap_live_test.exs, OR the coordinator records an explicit waiver citing the chunk 2b hand captures (TASK-105.md ~line 259). Adversarial cross-check refuted at 78 (<80), so it stands formally; it is bookkeeping, not a code defect.

## Non-blocking
See each reviewer file. Notable: session_brief_test.exs restating comment; Tools.skippable/2 catch-all; Tools.verdict/2 cond binding; mcp 413 test title; redundant Logger.configure in mcp_controller_test.
