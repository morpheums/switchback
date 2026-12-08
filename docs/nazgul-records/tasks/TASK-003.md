---
status: DONE
---
# TASK-003: Authored skill overlay and seed loader (D5)

## Metadata
- **ID**: TASK-003
- **Group**: 1
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-002
- **Delegates to**: none
- **Files modified**: ["priv/data/skill_overlay.json", "lib/switchback/skills/seed.ex", "test/switchback/skills/seed_test.exs", "priv/repo/seeds.exs", ".worklog/README.md"]
- **Wave**: 2
- **Traces to**: R2, R3; TRD Data; design 5.3, 13
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T14:40:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 39741e13bf868db904ad1b844be0e7436af2d514
- **Decision**: D5 (work-log entry and `Decision: D5` trailer in this task's commit)
- **UI task**: no

## Commits
fc8e702330b7a6efd17d7b94ace51bd76b8e4b9b

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/skills/seed_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 39741e13bf868db904ad1b844be0e7436af2d514
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test test/switchback/skills/seed_test.exs` in a detached worktree at `39741e13bf868db904ad1b844be0e7436af2d514`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /private/tmp/claude-501/s/444794615115/scratchpad/shim/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 2s
  - captured-by: scripts/red-run.sh at 2026-12-05T17:42:36Z
<!-- red-run.sh:end -->

## Merge Evidence

Merged to the feature branch in ae93861 (plain merge commit); group fixes in be5ded2.

## Description
Author the overlay (design 13) as JSON data in `priv/data/skill_overlay.json`: kind and base hours for all 100 kit skills in `skills.json`; about ten added skills marked `added_by_us` (Elixir, Rust, Ruby, Swift, Scala, Clojure, Phoenix, OTP and what the demo persona needs), each with hours, parent, prerequisites and transfers; about 50 prerequisite pairs with strength; about 40 transfer pairs with percent. Every entry refers to a skill by name.
`Switchback.Skills.Seed.run!/0` reads `skills.json` and the overlay with Jason and upserts idempotently (running twice changes nothing). Call it from `priv/repo/seeds.exs` (trim that file's comment block).
Log D5 in `.worklog/README.md` (authored prerequisite and transfer overlay, added stacks marked as ours) in this commit; end the commit message with `Decision: D5`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Seed test: every name in the overlay resolves to a skill, and the hard-prerequisite graph is acyclic
- [ ] Running `Seed.run!/0` twice gives the same row counts (idempotent); `mix ecto.reset` seeds without error
- [ ] D5 entry is in the work log (under 200 lines total) and the commit ends with `Decision: D5`

## Pattern Reference
- skills.json (shape: id, name, parent_id)
- lib/switchback/skills/skill.ex (TASK-002)
- .worklog/README.md:58-69 (D2 entry shape)

## File Scope

**Creates**:
- priv/data/skill_overlay.json
- lib/switchback/skills/seed.ex
- test/switchback/skills/seed_test.exs

**Modifies**:
- priv/repo/seeds.exs
- .worklog/README.md

## Traceability
- **PRD Acceptance Criteria**: R2, R3; TRD Data; design 5.3, 13
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design); work-log D5

## Implementation Log

### Attempt 1
Overlay JSON (100 kit skills, 10 added, 53 prerequisites, 41 transfers), Seed.run!/0 upsert by kit_id or slug, seeds.exs call, D5 entry, 5 seed tests. All gates pass in the worktree.

## Review Results

### Attempt 1
GROUP-1 review: CHANGES_REQUESTED. Seed must stop relying on Skill.changeset/2 casting kit_id/added_by_us/parent_id (TASK-002 fix); switch seed.ex to the seed-only path. Full list: nazgul/reviews/GROUP-1/consolidated-feedback.md
