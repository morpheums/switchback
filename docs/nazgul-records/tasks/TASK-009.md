---
status: DONE
---
# TASK-009: Learner, %Scope{} and the resume token (D6)

## Metadata
- **ID**: TASK-009
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-004
- **Delegates to**: none
- **Files modified**: ["lib/switchback/learners.ex", "lib/switchback/learners/learner.ex", "lib/switchback/learners/scope.ex", "priv/repo/migrations/*_create_learners.exs", "test/switchback/learners_test.exs", ".worklog/README.md"]
- **Wave**: 4
- **Traces to**: R6, AC6; design 5.9, 6.1
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 57b19ba91d60f10a5050fdb0a1c313a8edef6889
- **Decision**: D6 (work-log entry and `Decision: D6` trailer in this task's commit)
- **UI task**: no

## Commits
80e5b268f454043af44cfb17140bad48e39acb15
426c8fb4d4c39ae6a53b52a7ad26c8c23e99cb7b
a330bccceec1560d8bae35cd6a5a86b88e9b51f6

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/learners_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 57b19ba91d60f10a5050fdb0a1c313a8edef6889
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners_test.exs` in a detached worktree at `57b19ba91d60f10a5050fdb0a1c313a8edef6889`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 16s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:27:53Z
<!-- red-run.sh:end -->

## Merge Evidence
- merge TASK-009: 700b95e; GROUP-3 review fixes merge: da42938 (round 2 approved)

## Description
`Learner` schema: display_name (optional), home_stack, minutes_per_day (default 20), weekdays (JSON array, default Monday to Friday), order_preferences (JSON array of skill ids, design 5.4), last_seen_at, timestamps.
`Switchback.Learners.Scope` (Phoenix 1.8 scope, design 5.9) with `for_learner/1`. `Learners.create_learner/0`, `get_learner/1`, `touch_last_seen/2`, and `sign_resume_token/2` / `verify_resume_token/2` that take the endpoint or secret as an argument (so the domain does not depend on the web layer) and use `Phoenix.Token` with its own salt and `max_age` of 180 days (design 5.9). Every context function that acts on a learner takes the scope first.
Log D6 (signed cookie plus resume link, no accounts) in the work log in this commit; end with `Decision: D6`.
Coordinator note from TASK-002: `skills.learner_id` was created without a foreign key because `learners` did not exist yet. Add the reference to `learners` here (SQLite: recreate-table migration or `references` in a new table-copy; check ecto_sqlite3 docs), and remember `foreign_key_constraint/3` does not produce changeset errors on SQLite, so check existence in the context.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Token round-trip works; an expired, tampered or wrong-salt token is rejected (tests)
- [ ] Learner defaults are 20 minutes a day on Monday to Friday; functions take `%Scope{}` first
- [ ] D6 is in the work log and the commit ends with `Decision: D6`

## Pattern Reference
- lib/switchback/skills.ex (TASK-004, context style)
- Phoenix 1.8 scopes guide via Tidewave get_docs
- nazgul/context/security-surface.md 'Recommendations'

## File Scope

**Creates**:
- lib/switchback/learners.ex
- lib/switchback/learners/learner.ex
- lib/switchback/learners/scope.ex
- priv/repo/migrations/*_create_learners.exs
- test/switchback/learners_test.exs

**Modifies**:
- .worklog/README.md

## Traceability
- **PRD Acceptance Criteria**: R6, AC6; design 5.9, 6.1
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design); work-log D6

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
