---
status: DONE
---
# TASK-005: DESIGN-A: impeccable pass over the look (coordinator-run, D4)

## Metadata
- **ID**: TASK-005
- **Group**: 2
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: none
- **Delegates to**: none
- **Files modified**: ["docs/design/learning-path.html", "docs/design/README.md", "docs/design/learning-path.png", "docs/design/learning-path-step-active.png", ".worklog/README.md"]
- **Wave**: 1
- **Traces to**: AC4; R7; design 5.8, 5.10, 6.4; owner direction of 5 Dec (CLAUDE.md 'What to build')
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 8101bb929d98eeb3cf9be5a02112af57c9d0c1a8
- **Executor**: coordinator (main session, needs the impeccable skill; implementers must not claim it)
- **Decision**: D4 (work-log entry and `Decision: D4` trailer in this task's commit)
- **UI task**: no

## Commits
- 83f01a14fcc084de38e15d9183788fa3bf278087 Revise the reference look in an impeccable pass (Decision: D4)

## Red-Run Evidence
- red-run: N/A — docs-only

## Merge Evidence
- merge commit: f27cded5d5f65661ec78b054182ce62e65fe1ec0 (plain merge into the feature branch, recorded by the GROUP-2 review; not re-merged)
- review: nazgul/reviews/GROUP-2/ (all six reviewers APPROVE)

## Description
EXECUTOR NOTE: coordinator-run. The main session runs this task with the impeccable skill, because implementer and designer agents have no Skill tool. An implementer dispatched to it must not claim it: hand it back to the coordinator. It has no dependencies, so the coordinator may run it at once, alongside Group 1.
Run a fresh impeccable pass (current impeccable version) over `docs/design/learning-path.html`, which was made with an older impeccable. Product scope, architecture and stack stay as the design says; only visual and interaction design is reopened. Keep the page self-contained with made-up sample data (no real person's data) and keep the design's structural requirements unless the pass finds a better way to meet the same goal: one reading column, one hero graphic per stage, connected views, graph grammar and schedule grammar (design 5.10), WCAG 2.2 AA (PRODUCT.md).
Produce the revised `learning-path.html`, refreshed screenshots, and a short note in `docs/design/README.md` on what changed and why.
Log the look change as decision D4 in `.worklog/README.md` in the same commit and end the commit message with `Decision: D4`. Append the entry before `## Anything else`; if the work log conflicts with a parallel task on merge, keep both entries in D-number order.
Red-run evidence: `- red-run: N/A — docs-only`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] `docs/design/learning-path.html` is revised by an impeccable pass and still opens standalone with sample data
- [ ] `docs/design/README.md` says in a few lines what changed and why
- [ ] D4 is in the work log and the commit ends with `Decision: D4`

## Pattern Reference
- docs/design/learning-path.html (current reference)
- docs/superpowers/specs/2026-12-05-switchback-design.md 5.8, 5.10
- PRODUCT.md

## File Scope

**Creates**:
- none

**Modifies**:
- docs/design/learning-path.html
- docs/design/README.md
- docs/design/learning-path.png
- docs/design/learning-path-step-active.png
- .worklog/README.md

## Traceability
- **PRD Acceptance Criteria**: AC4; R7; design 5.8, 5.10, 6.4; owner direction of 5 Dec (CLAUDE.md 'What to build')
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design); work-log D4

## Implementation Log

### Attempt 1
Coordinator-run impeccable pass: critique 28/40 with 60 findings, all fixed. Detector 4/28/28 before, 2/1/1 after; the remainder are accepted false positives (Geist set by spec 5.10, data-encoding hatch). Commit 83f01a1 on feat/FEAT-001/TASK-005.

## Review Results

### Attempt 1
