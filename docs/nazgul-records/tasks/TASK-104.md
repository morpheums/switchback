---
status: DONE
---
# TASK-104: PRODUCT.md principle 4 restated, CLAUDE.md names the addition, the new video outline, the work log checked, the recording items for the owner

## Metadata
- **ID**: TASK-104
- **Group**: 15
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-103
- **Delegates to**: none
- **Files modified**: ["PRODUCT.md", "CLAUDE.md", "docs/video-outline.md", ".worklog/README.md", "docs/owner-todo.md", "docs/agent-decisions.md"]
- **Wave**: 63
- **Traces to**: addition sections 9 (CLAUDE.md, PRODUCT.md, the work log, the video outline), 10 (third and fourth owner items); anti-goal "a half-finished piece in the video"
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 0a85c5aedcda4826b2c81e91065f233dec4d1e27
- **Decision**: none (D19 and D20 were logged by TASK-091 and TASK-097; this task only checks them)
- **UI task**: no

## Commits
d8b1a83fd2e9f1e3b501d53a1ac02351c9fbc57d

## Red-Run Evidence
- red-run: N/A — docs-only

## Merge Evidence
- Merged `--no-ff` at 8f88bdf. The change is docs only: PRODUCT.md, docs/video-outline.md, docs/owner-todo.md and docs/agent-decisions.md. `mix precommit` passed 933 in the worktree.
- The coordinator checked that `mix switchback.smoke` and the `/dev/demo` fault switch, both named in the outline, exist.

## Description
Piece E of the addition, everything in section 9 but the README.

1. **PRODUCT.md principle 4.** A person cannot grade themselves, so principle 4 ("Everything it does, the person can do by hand") is restated: nothing is blocked without the AI, and anything it records can be cleared by hand. Keep "a colleague, not a gate" and "its failures are plain and calm". Change only that principle.
2. **CLAUDE.md** already names the addition beside the first design (its "What to build" section). Check that it does. Change CLAUDE.md only if the naming is missing or wrong.
3. **Video outline.** Write `docs/video-outline.md`. It says it replaces section 11 of `docs/superpowers/specs/2026-12-05-switchback-design.md`; leave that approved file unedited. It carries:
   - the addition's section 9 table, word for word;
   - per shot, the setup: which learner state, key or keyless server, which demo control (fault switch, clock), and the terminal for the editor shot;
   - the first design's recording notes that still apply (latency decides model and effort; the keyed and keyless servers share one database and cookie).

   State the anti-goal: a piece that is rough on Tuesday is left out of the recording. The owner cuts it.
4. **Work log.** Check `.worklog/README.md`:
   - D19 and D20 are present and say what the code does now;
   - no entry was deleted or renumbered (compare the D1 to D20 headings with `git log -p`);
   - the file is under 200 lines.

   Fix wording only. Do not add a decision.
5. **Owner items** (addition section 10), added to `docs/owner-todo.md`:
   - "Choose the account or CV for the recording, and try the check on it before recording to see which questions come up."
   - "Decide the cut of the video (`docs/video-outline.md`)."

   Check that the other two section-10 items (added by TASK-099 and TASK-102) are present.

## Acceptance Criteria
- [x] PRODUCT.md principle 4 says nothing is blocked without the AI and anything it records can be cleared by hand. CLAUDE.md names both designs. `docs/video-outline.md` carries the section 9 table and the per-shot setup.
- [x] `.worklog/README.md` is under 200 lines, with D1 to D20 present in order and none deleted or renumbered. All four section-10 owner items are in `docs/owner-todo.md`.
- [x] Gates: `mix precommit` passes (the commit gate checks the work-log length). No API key, token, home path or email is in any file.

## Pattern Reference
- PRODUCT.md:29-35 (Design Principles)
- docs/superpowers/specs/2026-12-05-switchback-design.md:376-392 (the old outline and its recording notes)
- docs/owner-todo.md:1-60 (headings and item style)

## File Scope

**Creates**:
- docs/video-outline.md

**Modifies**:
- PRODUCT.md
- CLAUDE.md (only if the naming is missing)
- .worklog/README.md (wording only)
- docs/owner-todo.md
- docs/agent-decisions.md

## Traceability
- **PRD Acceptance Criteria**: addition 9, 10
- **TRD Component**: documentation
- **ADR Reference**: ADR-001; work-log D19, D20

## Implementation Log

### Attempt 1
PRODUCT.md principle 4 restated. CLAUDE.md already names both designs: unchanged. docs/video-outline.md written (section 9 table verbatim, per-shot setup, editor-shot terminal with the unverified prompt form, recording notes, anti-goal). Work log checked, unchanged: D1-D20 in order, none deleted, D19/D20 match the code, 196 lines. Owner-todo: added the two recording items; the Editor path and grading-eval items were already present. Precommit passed (933 tests). Decisions in docs/agent-decisions.md.

## Review Results

### Attempt 1
