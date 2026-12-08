# GROUP-8 round 2: CHANGES_REQUESTED (TASK-045 only)

Pre-checks in the main worktree: `mix test --exit-status 1` 680 passed (exit 0), `mix format --check-formatted` 0, `mix compile --warnings-as-errors --force` 0, `mix credo --strict` no issues.
Reviewers run as real agents this round: code-reviewer APPROVE (86), qa-reviewer APPROVE (80), frontend-reviewer CHANGES_REQUESTED (82). Architect, security and db approvals from round 1 stand. Reviewer files were persisted by the review-gate from the returned reports (reviewers have no Write tool); bodies are condensed. Round-1 files are kept as round1-<reviewer>.md.

Round-1 blockers 1 (`:failed` outcome), 2 (`Learners.set_home_stack/2`) and 3 (UX-15 docs row) are resolved, as confirmed by code-reviewer and qa-reviewer.

## Blocking (re-open TASK-045 only)
1. `lib/switchback_web/live/profile_live.ex` line 300: `import_bar(%{import_done: %{repos: repos}}), do: length(repos)` is a count used as a percent. A finished 2-repo import shows a 2% bar. Fix: `defp import_bar(%{import_done: _done}), do: 100`. Keep the running clause `min(read + skipped, 99)`. Update the assertion in `test/switchback_web/live/import_test.exs` that pins `[value='2']` to `value='100'`, and reword the `docs/agent-decisions.md` TASK-045 round 2 entry (the bar is full when done).
2. Same file, `#import-summary` (about line 577): drop `empty:hidden` from the `role="status"` element so the live region stays in the accessibility tree while empty (the reviewer rates this a concern, fold it into the same fix). Drop or replace `empty:hidden` on `#import-line` so no empty block is left (`:if={@import || @import_done}` on the div).

## Non-blocking
- Tests: `failed >= 1` to `failed: 1`; drop the tautological `refute summary.home_stack_failed?` or unit-test `problem_text(%{failed: 0, home_stack_failed?: true})`; move the happy-path first case out of "a write that fails"; add a test for the running bar cap if cheap.
- `problem/1` wrapper called twice in the template; `read[:problem]` could match in the head; inline `if` plural in `problem_text/1`.
- Native `<progress>` styling in Safari is the owner's look check (already in docs/owner-todo.md).
- Red-run captures for TASK-045 name no failing case.
- Round-1 non-blocking items stand.

## State
Only TASK-045 goes to CHANGES_REQUESTED. TASK-043, 044, 046, 047, 048, 049 stay IN_REVIEW and TASK-050 is held at IN_REVIEW for the unit re-review after the fix.
