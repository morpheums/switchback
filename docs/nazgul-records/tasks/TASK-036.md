---
status: DONE
---
# TASK-036: Coach.Tools: specs and scope-bound dispatch to the contexts (D10)

## Metadata
- **ID**: TASK-036
- **Group**: 7
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-035
- **Delegates to**: none
- **Files modified**: ["lib/switchback/coach/tools.ex", "lib/switchback/skills.ex", "test/switchback/coach/tools_test.exs", ".worklog/README.md"]
- **Wave**: 23
- **Traces to**: R5, AC2; design 5.6, 5.7 row 9
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 379ff859140b119a1de1b4356c3f110cb3e66ef2
- **Decision**: D10 (work-log entry and `Decision: D10` trailer in this task's commit)
- **UI task**: no

## Commits
63a4865f718044e69c0644ef80f7a4f586631bf6
c0d3bb9aad6966b3e39c8da1854eaf0197b9b07a

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 379ff859140b119a1de1b4356c3f110cb3e66ef2
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs` in a detached worktree at `379ff859140b119a1de1b4356c3f110cb3e66ef2`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 23s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:39:58Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Tool specs as `strict: true` JSON schemas (`additionalProperties: false`, `required` on every object, design 6.3) mapping one-to-one to the operations behind the buttons (design 5.6): read_overview, search_skills, update_profile, set_goal, adjust_goal, add_custom_skill, reorder, set_time_budget, record_progress, offer_replies (reply buttons under a question). `import_from_github` is added in TASK-046.
`dispatch(scope, name, input)` matches known tool-name strings (never `String.to_atom`), validates through the same changesets as the UI, runs each call in one transaction, and returns `{:ok, result}` or `{:error, message}` for the model. The learner always comes from the scope, never from the input. Reorder returns the Planner classification (refuse with chain, push back with reason).
Log D10 (coach tools mirror the UI operations, bound to the session's learner) and end with `Decision: D10`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] `failure row 9: invalid tool input` test: bad input returns an error result and changes nothing
- [ ] Scope test: an input naming another learner's id cannot affect that learner
- [ ] D10 is in the work log and the commit ends with `Decision: D10`

## Pattern Reference
- lib/switchback/learners.ex and lib/switchback/paths.ex (context functions the tools call)
- nazgul/context/security-surface.md 'Recommendations'

## File Scope

**Creates**:
- lib/switchback/coach/tools.ex
- test/switchback/coach/tools_test.exs

**Modifies**:
- .worklog/README.md

## Traceability
- **PRD Acceptance Criteria**: R5, AC2; design 5.6, 5.7 row 9
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design); work-log D10

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
