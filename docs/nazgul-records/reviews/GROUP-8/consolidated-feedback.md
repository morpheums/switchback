# GROUP-8 round 1: CHANGES_REQUESTED

Pre-checks: 663 tests pass, format, `compile --warnings-as-errors`, `credo --strict` all clean.
Verdicts: architect APPROVE, security APPROVE, qa APPROVE, db APPROVE, frontend APPROVE, code CHANGES_REQUESTED.
Reviewer files were persisted by the review-gate from each reviewer's returned report (reviewers have no Write tool); bodies are condensed.

## Blocking (re-open TASK-045 only)
1. `lib/switchback/intake.ex` `record/4`: `{:error, _} -> :outside` reports a failed write as "not in the catalogue". Return a distinct `:failed` outcome, count it in the summary and surface it in `Intake.import_result/2` and the Start flash. Add a test where the write fails.
2. `lib/switchback/intake.ex` `set_home_stack/2`: drops a failed `Repo.update` and writes around `Learners`. Add `Learners.set_home_stack(scope, stack)` returning `{:ok, learner} | {:error, changeset}`, call it from Intake, and surface the error instead of falling back silently. Intake then needs no `Repo`/`Learner` alias.

## Required docs correction (TASK-050, verified)
3. `docs/design/improvements.md` row "UX-10, UX-15, UX-58, UX-59 | Built": UX-15 is not built. `#import-line` in `lib/switchback_web/live/profile_live.ex` has no thin bar, and `role="status"` wraps the per-repo text so every tick is announced. Either build the bar and move `role="status"` to a summary-only element (TASK-045 file), or split UX-15 into "Partly built" with the reason and owner task. Pick the honest status.

## Non-blocking, worth a later task
- Wrap the `GitHub` cache in one owning module; purge expired rows on store; cache derived signals, not raw manifests; log failed cache writes; resolve kit skills in one query and write the import in one transaction.
- `StartLive.start_github` creates a learner before the username is valid: validate first (public `GitHub.valid_username?/1`) or create after success.
- `DemoLive`: render the clock section only when `:demo_clock` is on; handle `{:error, :disabled}`.
- `github.ex` `true <- (is_map and is_list) || error`: match shapes in the clauses.
- Tests: page-level design row 14; token-never-logged test; literal refusal sentence in arguing_test; share the duplicated helpers in import_test/start_live_test; deterministic `busy?`.
- Small idiom items: Signals.scan integer mode, parse_date nested case, `import_line(assigns)`, Start counts skipped repos as read, profile import form via `to_form/2`.
- Unique partial index on kit skill names; CV-never-stored test belongs with TASK-063.
