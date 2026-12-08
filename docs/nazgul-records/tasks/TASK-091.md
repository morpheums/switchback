---
status: DONE
---
# TASK-091: Skip checks table and plan version author: schema, Learners functions, real author in the history note (D19)

## Metadata
- **ID**: TASK-091
- **Group**: 12
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-090
- **Delegates to**: none
- **Files modified**: ["priv/repo/migrations/*_create_skip_checks.exs", "lib/switchback/learners/skip_check.ex", "lib/switchback/learners.ex", "lib/switchback/paths/plan_version.ex", "lib/switchback/paths.ex", "test/switchback/learners/skip_checks_test.exs", "test/switchback/paths/versions_test.exs", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 50
- **Traces to**: addition section 6.2, goal 1; anti-goal "a check that cannot be undone by hand"
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 94dd17752cafdc481cc3d651581aa645ec23955b
- **Decision**: D19. THIS task owns the D19 work-log entry and the `Decision: D19` trailer. It is the commit that first carries out the skip check.
- **UI task**: no

## Commits
5b5250ed530011541d28c85b0ff2594b12e63598

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/learners/skip_checks_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 94dd17752cafdc481cc3d651581aa645ec23955b
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/skip_checks_test.exs` in a detached worktree at `94dd17752cafdc481cc3d651581aa645ec23955b`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 169s
  - captured-by: scripts/red-run.sh at 2026-12-07T03:24:35Z
- red-run: test/switchback/paths/versions_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 94dd17752cafdc481cc3d651581aa645ec23955b
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/paths/versions_test.exs` in a detached worktree at `94dd17752cafdc481cc3d651581aa645ec23955b`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 78s
  - captured-by: scripts/red-run.sh at 2026-12-07T03:25:58Z
<!-- red-run.sh:end -->
Per-case hand capture (one test per line, detached scratch worktree at base 94dd177):
- skip_checks_test.exs, all cases: the file does not compile at base (CompileError, `Switchback.Learners.SkipCheck` undefined); the module does not exist.
- versions_test.exs "the history names the author of each version": UndefinedFunctionError, `Paths.current_with_version/2` undefined.
- versions_test.exs "store_version takes the author and defaults to you": KeyError, `:author` not found on `%PlanVersion{}`.
- versions_test.exs "author is never cast by the version changeset": assertion failed, left nil, right :you.
<!-- Filled by scripts/red-run.sh before IN_PROGRESS -> IMPLEMENTED. One entry per changed test file; a brand-new test file fails at base because the module does not exist. -->

## Merge Evidence
- Merged `--no-ff` at 463fb06. `mix test` passed 813, with 33 excluded. The migration ran on the test and dev DBs. The commit's last line is `Decision: D19`, and the commit gate passed.
- For the group review, the coordinator notes that `record_skip_check/2` refuses an unknown `source` as `:unknown_skill`, which names the wrong error. A distinct error, or a server-side guard, would be clearer. The caller always sets `source`, so a user never sees it.

## Description
Piece B of the addition, the data (section 6.2). Read the addition sections 6.1 to 6.5 in full first.

1. **Migration** (`mix ecto.gen.migration create_skip_checks`). It creates table `skip_checks` with:
   - `learner_id` and `skill_id` (references), unique together. A new check for the same skill replaces the old one.
   - `verdict` (`:shown | :partly | :not_shown`, an `Ecto.Enum` stored as a string).
   - `question` (max 500 characters), `answer` (the quoted words, max 500) and `reason` (max 300).
   - `source` (`:coach | :editor`) and timestamps.

   The same migration adds `plan_versions.author` (`:you | :coach | :editor`, default `"you"`, not null). One migration for both keeps the schema step atomic.
2. **Schema** `Switchback.Learners.SkipCheck` (`lib/switchback/learners/skip_check.ex`). The changeset casts only `verdict`, `question`, `answer` and `reason`. It validates the lengths and the verdict. `learner_id`, `skill_id` and `source` are set by the server, never cast (AGENTS.md: programmatic fields are not cast).
3. **Learners functions**, scope first:
   - `record_skip_check(scope, attrs)`: upsert on `[learner_id, skill_id]`. `attrs` carries `skill_id` and `source` as server facts beside the cast fields. SQLite does not turn a missing reference into a changeset error, so check the skill exists and is visible to the learner before inserting (reuse `skill_visible?/2`, learners.ex ~533).
   - `list_skip_checks(scope)`.
   - `clear_skip_check(scope, skill_id)`: returns the cleared row, so Undo can put it back.
   - `restore_skip_check(scope, %SkipCheck{})`: for Undo, the same shape as `restore_profile_skill/2`.

   Scoping is by the scope's learner only.
4. **Plan version author.**
   - `PlanVersion` gains `field :author, Ecto.Enum, values: [:you, :coach, :editor], default: :you`. It is set by the server, never cast.
   - `Paths.store_version/4` takes an `author:` option (default `:you`) and passes it through `PlanVersion.build`. `Paths.current_with_version` (the call the coach tools make, tools.ex ~163) takes the same option.
   - `history_note` (paths.ex ~284-289) prints the real author: "By you.", "By the coach." or "By your coding agent.".

   The coach tools start passing `author: :coach` in TASK-093, and the editor endpoint passes `:editor` in TASK-097.
5. **Work log D19.** Add "D19. The skip check: the model gives a verdict, the engine sets the numbers" to `.worklog/README.md`, before `## Anything else`, in the style of D17 and D18. Say what it is (a short check in the coach, verdict only, the engine maps it), the alternatives (reading repository files, a fixed question bank, the model picking a percent) and how to reverse it. The log is at 186 of 200 lines. Shorten older entries in this same commit to fit: tighten wording, never delete an entry and never change an id. The commit message ends with `Decision: D19` as the very last line, after the `Co-Authored-By:` line. The commit gate checks the trailer names a work-log entry and the log stays under 200 lines.

Follow the Standing rules in nazgul/plan.md. DB tests `async: false`.

## Acceptance Criteria
- [ ] Learners tests: a check is recorded, listed and cleared for the scope's learner. A second check for the same skill replaces the first. An unknown or invisible skill id returns an error and inserts nothing. Another learner's scope cannot list or clear the row. `source` in the attrs map is not cast from user params.
- [ ] A version stored with `author: :coach` reads "By the coach." in `Paths.history/1`, and the default stays "By you.". D19 is in the work log, the log is under 200 lines (`wc -l`), no entry is deleted or renumbered, and the commit's last line is `Decision: D19`.
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored. Any HTTP in tests goes through `Req.Test` stubs.

## Pattern Reference
- priv/repo/migrations/20261205185539_create_session_logs.exs (a learner-and-skill table with a unique index)
- lib/switchback/learners/profile_skill.ex and lib/switchback/learners.ex:107-145, 229-252, 533-540 (upsert, remove and restore, visible-skill check)
- lib/switchback/paths/plan_version.ex:20-26 (fields set by the server in `build/4`)
- lib/switchback/paths.ex:41-58, 205-231, 278-289 (current_with_version, store_version and history_note)
- .worklog/README.md:177-184 (the D18 entry's shape)

## File Scope

**Creates**:
- priv/repo/migrations/<timestamp>_create_skip_checks.exs
- lib/switchback/learners/skip_check.ex
- test/switchback/learners/skip_checks_test.exs

**Modifies**:
- lib/switchback/learners.ex
- lib/switchback/paths/plan_version.ex
- lib/switchback/paths.ex
- test/switchback/paths/versions_test.exs
- .worklog/README.md
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition 6.2; goal 1; verification item 2 ("Clear check restores the generic credit", data half)
- **TRD Component**: Learners context, Paths context (nazgul/docs/trd.md, Data)
- **ADR Reference**: ADR-001; work-log D19

## Implementation Log

### Attempt 1
Built migration (skip_checks + plan_versions.author), SkipCheck schema, Learners record/list/clear/restore (upsert on learner+skill, visibility check, skill_id and source read from atom keys only), PlanVersion.author, `author:` option on Paths.store_version and current_with_version, real author in history_note, D19 in the work log (193 lines). Tests: 813 pass; precommit clean; migration rolled back and forward on the test DB.

## Review Results

### Attempt 1
