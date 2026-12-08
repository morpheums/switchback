---
status: DONE
---
# TASK-046: Coach interview, paste-anything and the import tool

## Metadata
- **ID**: TASK-046
- **Group**: 8
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-045
- **Delegates to**: none
- **Files modified**: ["test/switchback/coach/interview_test.exs", "lib/switchback/coach/tools.ex", "lib/switchback/coach/prompt.ex", "test/switchback/coach/tools_test.exs", "test/switchback/coach/loop_test.exs"]
- **Wave**: 32
- **Traces to**: R1, R5; design 5.2 ('Coach interview', 'Paste anything'), 5.6
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: b1bdb72b7f004c21ce77dd33a92db63a638072c8
- **UI task**: no

## Commits
84accc683e524c426835d0bedb0fcdc17c135cbf
bdce862e3832dae02520d89ca4165a27f75e1e04
0646e82cd73bce6b46ff0e77c64a73d0d4299e1e

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/interview_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b1bdb72b7f004c21ce77dd33a92db63a638072c8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach` in a detached worktree at `b1bdb72b7f004c21ce77dd33a92db63a638072c8`; 3 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 21s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:33:51Z
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b1bdb72b7f004c21ce77dd33a92db63a638072c8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach` in a detached worktree at `b1bdb72b7f004c21ce77dd33a92db63a638072c8`; 3 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 21s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:33:51Z
- red-run: test/switchback/coach/loop_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b1bdb72b7f004c21ce77dd33a92db63a638072c8
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach` in a detached worktree at `b1bdb72b7f004c21ce77dd33a92db63a638072c8`; 3 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 21s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:33:51Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Add the `import_from_github` tool. Extend the system prompt so the coach reads the evidence summary and asks only about weak or conflicting points (work skills absent from public code, skills untouched for years), offering reply buttons. **CV upload (owner's request, 2026-12-05).** The CV arrives as a file upload on Start, not as a paste: PDF, DOCX or TXT, up to 5 MB, through LiveView `allow_upload`, consumed in memory and never stored.
- A PDF goes to Claude as a document content block; check the current docs (build-with-claude/pdf-support) for the exact block shape.
- TXT becomes text.
- DOCX becomes text. Choose the extraction approach from current docs, and log any new dependency as a decision. If it is not practical, accept PDF and TXT only and log that decision.
- The coach then reads it on Skill profile and reports its progress as lines.
- When the AI coach is off, the upload is disabled and shows the reason.

A pasted job ad becomes goal skills, and an uploaded CV becomes profile skills, through the existing tools; every proposed skill is checked against the graph before it is saved, and unknown ones are proposed as custom skills. Results are labelled with their source (your answer, CV, coach). Tests with Req.Test stubs of scripted model turns.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Stubbed test: an interview turn produces offer_replies with buttons and an answer updates the profile with source `answer`
- [ ] Stubbed test: a pasted job ad sets goal skills; a name not in the graph is not saved as a graph skill
- [ ] import_from_github acts only on the scope's learner

## Pattern Reference
- lib/switchback/coach/tools.ex (TASK-036)
- test/switchback/coach/loop_test.exs stubs (TASK-037)

## File Scope

**Creates**:
- test/switchback/coach/interview_test.exs

**Modifies**:
- lib/switchback/coach/tools.ex
- lib/switchback/coach/prompt.ex
- test/switchback/coach/tools_test.exs

## Traceability
- **PRD Acceptance Criteria**: R1, R5; design 5.2 ('Coach interview', 'Paste anything'), 5.6
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Added `import_from_github` (outside the transaction, scope learner only), a `basis` field and whitelist on `update_profile set`, and interview and paste guidance in the prompt. Tests: interview_test (2), tools_test (+3). Decision logged in docs/agent-decisions.md. CV upload was already built by TASK-063 on Start (allow_upload(:cv) in start_live.ex), so it is not a gap here. loop_test.exs line 88 now expects the full tool list and checks import_from_github is offered.

## Review Results

### Attempt 1
