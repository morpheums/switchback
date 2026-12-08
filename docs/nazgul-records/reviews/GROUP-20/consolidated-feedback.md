# GROUP-20 consolidated feedback (TASK-132)
Result: CHANGES_REQUESTED. 6 of 7 reviewers APPROVE; qa-reviewer blocks on evidence only. Adversarial cross-check CONFIRM (72), so no downgrade.

## Required fix (owner: TASK-132, evidence only, no product code)
1. nazgul/tasks/TASK-132.md:98-107, Red-Run Evidence. Re-run scripts/red-run.sh for test/switchback_web/live/path_live_test.exs at 7d2476b with the main tree's deps so the entry names the case "a known skill whose credit rounds to no hours saves less than an hour, never 0 h" (replaces the unattributed entry; the merge is by file).
2. test/e2e/open_in_vscode_test.exs and test/e2e/agent_token_test.exs have no entry. Add entries that cite the hand capture truthfully (base: 4/6 failing; `focused: false`), with `captured-by: hand (see docs/agent-decisions.md, TASK-132)` — never `scripts/red-run.sh`.

## Non-blocking (for the final report)
- a11y LOW (60): Safari mouse open from Progress returns focus to #account; optional fix `JS.focus() |> JS.dispatch("click", to: "#agent-connect-open")` at session_components.ex:183-184 (outside TASK-132's files). Safari default Tab setting skips buttons; busy state has no live region.
- code LOW (40): path_live_test.exs ~318-319 `refute sub =~ "0 h"` also matches "10 h"; anchor with ~r/(?<!\d)0 h/.
- code LOW (35): e2e focus checks depend on Chromium refocus timing (evidence 4/4 base fail, 10/10 pass).
- Manifest Files modified lists resume_link_test.exs and components/*_test.exs, untouched by the diff.
- Pre-existing, logged: "saves N h" includes the held level's hours on part-way steps.
