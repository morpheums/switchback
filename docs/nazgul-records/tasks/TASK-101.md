---
status: DONE
---
# TASK-101: Extraction evaluation in the live suite: three synthetic CVs and three synthetic job ads, precision and recall at least 0.8

## Metadata
- **ID**: TASK-101
- **Group**: 14
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-100
- **Delegates to**: none
- **Files modified**: ["test/live/extraction_eval_test.exs", "test/support/fixtures/evals/*", "test/support/eval_score.ex", "test/support/live_case.ex", "test/switchback/live_harness_test.exs", "lib/mix/tasks/switchback.live.ex", "test/mix/tasks/switchback_live_test.exs", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 60
- **Traces to**: addition section 8 (Evaluations: extraction; the call ceiling); goal 5; verification item 7
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: e20b4c9ab73ecb1ee6033e1833f953e06ee766db
- **Decision**: none
- **UI task**: no

## Commits
152fd598f2ab4ca3d304fbf2966a742057edca92

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/live_harness_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: e20b4c9ab73ecb1ee6033e1833f953e06ee766db
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/live_harness_test.exs` in a detached worktree at `e20b4c9ab73ecb1ee6033e1833f953e06ee766db`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 34s
  - captured-by: scripts/red-run.sh at 2026-12-07T08:02:23Z
<!-- red-run.sh:end -->
<!-- Standing owner rule for test/live/*: the coordinator's real `mix switchback.live` run after merge is the evidence for test/live/extraction_eval_test.exs, not a red run. Live tests are excluded from the default run, so a red run cannot reach them. The coordinator switches `guards.red_run_evidence` off for that one IMPLEMENTED move, switches it straight back on, and logs it in this manifest's notes. The pure scorer's unit test (test/switchback/live_harness_test.exs) still needs a genuine red run from scripts/red-run.sh. -->

## Merge Evidence
- Merged `--no-ff` at 44bcd2a. `mix test` passed 929, with 40 excluded.
- **Live run (the evidence for test/live/extraction_eval_test.exs).** The coordinator ran `mix switchback.live test/live/extraction_eval_test.exs:23 test/live/extraction_eval_test.exs:37` on 2026-12-07 against claude-opus-5-5.
  - Result: 7 PASS, 0 FAIL, 0 UNAVAILABLE in 141.7 s. Artifacts in _build/live hold no key-shaped text.
  - The task requires a line number on every path, so a bare file path is refused. The six document tests share line 23.
  - **Pooled: precision 0.90, recall 0.97** over 6 documents (README summary line: "Extraction eval: pooled precision 0.90, recall 0.97 over 6 documents (claude-opus-5-5, 2026-12-07)").
  - Per document (precision / recall, then what differed):

    | Document | Precision | Recall | Differences |
    |---|---|---|---|
    | ad-fullstack-node | 1.00 | 1.00 | none |
    | ad-mobile-developer | 0.71 | 1.00 | extra: Mobile Accessibility, Technical Writing |
    | ad-platform-engineer | 1.00 | 1.00 | none |
    | cv-data-ml | 0.86 | 1.00 | extra: AWS S3 |
    | cv-junior-frontend | 0.88 | 1.00 | extra: Web Accessibility |
    | cv-senior-backend | 1.00 | 0.83 | missed: Terraform, which the CV only implies through HCL |
- **Gate switch, under the owner's live-files rule.** `guards.red_run_evidence` was switched off for this one IN_PROGRESS → IMPLEMENTED move and straight back on (true). The run above is the evidence for the live file. live_harness_test.exs has its own red-run block and hand capture. Logged in docs/agent-decisions.md.

## Description
Piece D of the addition, the extraction evaluation (section 8). It is part of the live suite the owner runs with a key (`mix switchback.live`). It needs no stubs, because it measures the real model. The agent never reads the key; the coordinator runs the suite with the key loaded by `Switchback.DotEnv`, and nothing prints `.env`.

1. **Fixtures.** Three synthetic CVs and three synthetic job ads in `test/support/fixtures/evals/` (plain text). Each comes with the catalogue skills a careful reader would list (skill names or slugs that exist in the seeded catalogue). Write them yourself: no real person, company contact, email or URL to a real profile. Keep each short (about 150 to 300 words), varied in stack and seniority, with at least one skill implied but not named.
2. **Scorer.** A pure helper, `test/support/eval_score.ex` (for example `Switchback.EvalScore.precision_recall(found, expected)`), with a small unit test in `test/switchback/live_harness_test.exs`. The test covers exact match, a miss, an extra and the empty cases. It is pure, `async: true`.
3. **The run** (`test/live/extraction_eval_test.exs`, `@moduletag :live`, through `LiveCase`):
   - CVs go through the same path the app uses: `Intake.CV` with the coach, as the L6 CV case does.
   - Job ads go through the coach's `set_goal` from a pasted ad, as L2 does.
   - Score the skills each run produced against the fixture. Pool the six documents: one precision and one recall over all of them, which resolves "the run records precision and recall". Assert both are at least 0.8.
   - Write per-document and pooled numbers, the date and the model to an artifact in `_build/live/`. The suite scans it for key-shaped text. Print one summary line for the README.
4. **Call ceiling.** Count the calls a full run now makes. Raise `@run_ceiling` in `lib/mix/tasks/switchback.live.ex`, and the per-case budget if one document needs more, so the new cases fit. Do not let early cases starve later ones. Update the moduledoc and the start message, and any test that pins the numbers. TASK-102 raises it again for grading and states the final cost.

Follow the Standing rules in nazgul/plan.md and the owner's live-suite rules (plan Recovery Pointer).

## Acceptance Criteria
- [x] The scorer's unit test passes, and fails at base where the module is missing. The extraction eval case compiles and is excluded from the default `mix test` run (tagged `:live`).
- [x] The coordinator's real `mix switchback.live` run after merge passes the extraction case with pooled precision and recall of at least 0.8. The numbers, date and model are recorded in this manifest's notes for the README (TASK-103), and the key-text scan passes.
- [x] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored; fixtures hold no real personal data. Default-suite HTTP goes through `Req.Test` stubs.

## Pattern Reference
- test/live/coach_test.exs:41-57 (L2: a pasted job ad sets a goal)
- test/live/intake_test.exs:51-80 (L6 CV: a synthetic CV import)
- test/support/live_case.ex, test/support/live_gate.ex (the case budget, the run ceiling, UNAVAILABLE versus FAIL)
- lib/mix/tasks/switchback.live.ex:1-60 (the ceiling, the budget, the artifacts scan)

## File Scope

**Creates**:
- test/live/extraction_eval_test.exs
- test/support/fixtures/evals/* (six text fixtures and their expected skills)
- test/support/eval_score.ex

**Modifies**:
- test/support/live_case.ex (only if a helper is needed)
- test/switchback/live_harness_test.exs
- lib/mix/tasks/switchback.live.ex
- test/mix/tasks/switchback_live_test.exs (only if it pins the ceiling)
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition 8 (Evaluations); goal 5; verification item 7
- **TRD Component**: live suite, Intake, Coach (nazgul/docs/test-plan.md)
- **ADR Reference**: ADR-001

## Implementation Log

### Attempt 1
- Commit 152fd598f2ab4ca3d304fbf2966a742057edca92 (base e20b4c9). Files: test/support/fixtures/evals/documents.ex (six invented documents with expected skills), test/support/eval_score.ex, test/live/extraction_eval_test.exs (six per-document tests plus one pooling test), test/switchback/live_harness_test.exs (scorer, pooling and fixture tests), lib/mix/tasks/switchback.live.ex (ceiling), docs/agent-decisions.md.
- `mix precommit` clean; `mix test`: 929 passed (17 doctests, 20 properties, 892 tests), 40 excluded (live).
- Red run: scripts/red-run.sh confirmed RED (exit 1) for test/switchback/live_harness_test.exs but named no case. Hand capture at the base in a scratch detached worktree (removed afterwards), with only the test file copied in: 4 of 9 failed, each with `UndefinedFunctionError ... Switchback.EvalScore.precision_recall/2` or `.pooled/1` or `Switchback.Fixtures.Evals` undefined: "the extraction score is exact, case-blind, and counts a miss and an extra", "the extraction score fixes the empty cases", "pooling keeps each document's names apart", "the extraction fixtures are three CVs and three ads, sized, with expected skills in the catalogue". The other 5 are the old tests.
- Call count: before, worst case 6 coach cases at 8 calls plus the bad-key case at 1 = 49 (the GitHub import makes no model call). Now six more cases (one per document) at 8 = 97 worst case. `@run_ceiling` 64 to 104 (13 cases at 8); `@case_budget` stays 8. The pooling test makes no call. TASK-102 adds eight grading cases: raise the ceiling in the moduledoc sentence and `@run_ceiling` together.
- Live run not done by the implementer. For the coordinator: run `mix switchback.live test/live/extraction_eval_test.exs:<line>` or the full suite; the pooling test needs all six document tests to have run in the same run.

## Review Results

### Attempt 1
