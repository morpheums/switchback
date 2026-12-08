---
status: DONE
---
# TASK-103: README: what the LLM changes, with and without the coach, failure rows 15-17, the editor path, Evaluations, extensions recounted

## Metadata
- **ID**: TASK-103
- **Group**: 15
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-102
- **Delegates to**: none
- **Files modified**: ["README.md", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 62
- **Traces to**: addition sections 6.5 (rows in the README), 8 (Evaluations section), 9 (README bullets 1-2); verification items 4 and 7; never-cut list
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 0cabdc37c345c0f56663f46c1d61e1b3af7bfbfd
- **Decision**: none
- **UI task**: no

## Commits
ffa180929c15a966ec2967fbabb14f36eaa12fc5
a643c6c (attempt 2: the GROUP-15 rework)

## Red-Run Evidence
- red-run: N/A — docs-only

## Merge Evidence
- Merged `--no-ff` at 0a85c5a. The change is docs only (README.md, docs/agent-decisions.md). `mix precommit` passed 933 in the worktree.
- The coordinator checked the README's numbers against the TASK-101 and TASK-102 Merge Evidence: they match.

## Description
Piece E of the addition, the README (section 9). Read the README as it stands and the addition's section 9 in full. Write in the README's voice: plain, short sentences, no marketing.

1. **"What the LLM is for"** (README.md ~36-50).
   - It opens with what the LLM changes:
     - it moves hours after a check;
     - it reads a CV or a job ad into skills;
     - it argues about order.
   - The sentence "The LLM does not change that" goes. Keep that the engine owns every number: the model gives a verdict, and the planning core maps it (D19).
   - Add a two-column table: each capability with the coach and without it. Without a key, rows read "generic estimate" and the check is off, and the editor path still works.
   - Recount the tools sentence ("Its 11 tools").
2. **Failure table.** Add rows 15, 16 and 17 from addition 6.5. Each names its test exactly as it appears in `test/` (grep for `"failure row 15`, and so on).
3. **Use it from your editor.** A short section:
   - what `/mcp` is;
   - the "Connect your coding agent" menu item;
   - the `claude mcp add` command shape;
   - that no API key is needed on the server;
   - that no source code is sent.
4. **Evaluations.** A new section with the numbers from the real live run:
   - extraction precision and recall (pooled, with per-document numbers if short);
   - grading agreement out of 8;
   - the date, the model and the full-run cost in calls (from the TASK-101 and TASK-102 notes).

   If no real run has happened yet, leave a clearly marked placeholder (`<!-- EVAL NUMBERS PENDING: owner live run -->` plus a visible "Numbers pending the owner's run" line). Add an owner-todo line to fill it. Never invent numbers.
5. **Extensions, recounted.** Name everything beyond the five capabilities that the video shows:
   - the GitHub import;
   - the CV import;
   - the resume link;
   - the level rubric;
   - the agent endpoint;
   - the evaluations;
   - the existing five extensions.

   Number them again.
6. **Environment variables.** Add `COACH_SPEED` if TASK-100 shipped it.
7. **Where to look.** Add the new modules: `Coach.SkipCheck`, `Coach.ToolSpecs`, `Coach.SessionBrief`, `McpController`, the plugs and the new component modules.

## Acceptance Criteria
- [x] The README's "What the LLM is for" opens with what the LLM changes, no longer says "The LLM does not change that", and has the with-and-without table. Rows 15-17 each name a test that exists (a grep over `test/` finds every name).
- [x] The "Evaluations" section holds the real run's numbers, date and model, or a marked placeholder with an owner-todo line. The extensions list names the six additions above. The editor section shows the connect command shape and names no token value.
- [x] Gates: `mix precommit` passes. No API key, token, home path or email is in the README. Comments are not applicable.

## Pattern Reference
- README.md:36-52 (the section to rework), 121-141 (the failure table's row format), 142-157 (extensions)
- docs/superpowers/specs/2026-12-06-evidence-and-editor-design.md section 9

## File Scope

**Creates**:
- none

**Modifies**:
- README.md
- docs/agent-decisions.md (judgment calls)
- docs/owner-todo.md (only for the pending-numbers line)

## Traceability
- **PRD Acceptance Criteria**: addition 9; verification items 4 and 7; AC9 README (first design)
- **TRD Component**: documentation
- **ADR Reference**: ADR-001; work-log D19, D20

## Implementation Log

### Attempt 1
Reworked README.md: LLM section with with/without table, 13-tool count, editor section, rows 15-17 (names from tools_test.exs), Evaluations with real 2026-12-07 numbers, 11 extensions renumbered, COACH_SPEED, where-to-look modules. Decisions logged in docs/agent-decisions.md. mix precommit passed (933 tests). No secrets in the diff. owner-todo untouched (real numbers exist).

### Attempt 2 (GROUP-15 rework, by the coordinator)
The blocker was from code-reviewer: README.md:194 gave grading lines :14 and :35. TASK-105 had moved the tests to :15 and :38. The fix:
- the README grading command now reads :15 and :38;
- the decisions-log TASK-102 lines are annotated with when they changed;
- the Live tests section had two stale details: "a run at most 64" is now 168 (21 x 8), and `coach_test.exs:105`, a line inside L4, is now `:34`, the smoke turn.

Every `test/live/*.exs:N` in the README was then checked to be the line a test starts on. Precommit 957. A guard test follows in TASK-105.

## Review Results

### Attempt 1
