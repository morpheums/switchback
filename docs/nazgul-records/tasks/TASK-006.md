---
status: DONE
---
# TASK-006: DESIGN-B: designer review, tokens, component specs and accepted improvements

## Metadata
- **ID**: TASK-006
- **Group**: 2
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-005
- **Delegates to**: designer
- **Files modified**: ["DESIGN.md", "docs/design/improvements.md", "docs/owner-todo.md", "docs/design/learning-path.html", "docs/design/README.md", "docs/design/learning-path.png", "docs/design/learning-path-step-active.png"]
- **Wave**: 2
- **Traces to**: AC4; R7; design 5.1, 5.8, 5.10, 6.4
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: f27cded5d5f65661ec78b054182ce62e65fe1ec0
- **UI task**: no

## Commits
- bab58a66a7276f9d7819d9c4b353a3d1e6ba0aaa Write DESIGN.md and the accepted UX improvements; fix four rough edges in the reference page

## Red-Run Evidence
- red-run: N/A — docs-only

## Merge Evidence
- merge commit: d9700dbbe71f8c5a6d18c1d69b5f921c43eb8a1d (plain merge into the feature branch, recorded by the GROUP-2 review; not re-merged)
- review: nazgul/reviews/GROUP-2/ (all six reviewers APPROVE)

## Description
Delegated to the designer agent (the implementer writes the delegation brief and checks the result).
Review the revised look (`docs/design/learning-path.html` after TASK-005) and every screen in design 5.8 (Start, Skill profile, Goal, Gap analysis, Learning path, Progress check, Path changed, When the AI fails, Extensions, Coming back) for UI/UX improvements.
Write `DESIGN.md`: the design tokens (OKLCH colours, type, spacing, radius, shadows, motion, z-layers) in a form TASK-007 can port to Tailwind 4 `@theme`, and component specs (top bar with the four rubric tabs, goal band, today card, step card, buttons, chips, legend, schedule chart, graph map, have/need chart, done/planned chart, diff banner, coach panel with action lines and reply buttons, coach failure states, empty and loading states) with states and accessibility notes.
Write `docs/design/improvements.md`: a numbered list of accepted improvements (ID `UX-n`, what, why, which screen, which task builds it). Only improvements within the design's product scope; nothing that adds features. UI tasks cite these IDs.
Add one line to `docs/owner-todo.md` asking the owner to look over DESIGN.md and the list. Red-run evidence: `- red-run: N/A — docs-only`.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] DESIGN.md holds tokens and a spec for every component listed above, matching the revised reference page
- [ ] docs/design/improvements.md lists numbered UX-n improvements, each mapped to a screen and a planned task
- [ ] Nothing in either file changes product scope, architecture or stack

## Pattern Reference
- docs/design/learning-path.html:11-360 (tokens and component CSS)
- docs/superpowers/specs/2026-12-05-switchback-design.md 5.8 table
- PRODUCT.md 'Design Principles'

## File Scope

**Creates**:
- DESIGN.md
- docs/design/improvements.md

**Modifies**:
- docs/owner-todo.md

## Traceability
- **PRD Acceptance Criteria**: AC4; R7; design 5.1, 5.8, 5.10, 6.4
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
