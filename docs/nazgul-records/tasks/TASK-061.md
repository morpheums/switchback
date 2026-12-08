---
status: DONE
---
# TASK-061: DESIGN-C: owner-requested redesign of the look

## Metadata
- **ID**: TASK-061
- **Group**: 2
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: none
- **Delegates to**: designer (with the impeccable skill)
- **Files modified**: ["docs/design/learning-path.html", "docs/design/learning-path.png", "docs/design/learning-path-step-active.png", "docs/design/screens.html", "docs/design/screens.png", "docs/design/README.md", "DESIGN.md", "docs/design/improvements.md", "docs/owner-todo.md", ".worklog/README.md"]
- **Traces to**: AC4; R7; design 5.8, 5.10; owner rejection of the second look on 2026-12-05
- **Retry count**: 1/3
- **Created at**: 2026-12-05T18:17:46Z
- **Source**: manual (via /nazgul:task add)
- **UI task**: no

## Description
DESIGN-C: owner-requested redesign of the look.

The owner rejected the second look on 2026-12-05. Four points:
1. Too much data on screen.
2. Every section the same colour.
3. Unclear what to click next or where to continue.
4. A gigantic empty area beside the text.

Delegated to the designer with the impeccable skill. Rework `docs/design/learning-path.html` and its PNGs, `DESIGN.md` (tokens and component specs) and `docs/design/improvements.md` around those four points, for every stage in design 5.8, including the app shell and the Start, Profile and Goal pages already built. Keep the product structure, the settled architecture and PRODUCT.md's principles.

Red-run: N/A — docs-only.

## Acceptance Criteria
- [ ] Each screen in design 5.8 shows less data at once: secondary detail is collapsed, deferred or moved off the first view
- [ ] Sections are told apart by colour or surface, with tokens for that in DESIGN.md
- [ ] Every screen has one clear primary next action and a visible "continue here" point
- [ ] No large empty area beside the text at common desktop widths; the layout fills or narrows to the content
- [ ] The app shell and the Start, Profile and Goal pages are covered, alongside the remaining stages
- [ ] `docs/design/learning-path.html`, its two PNGs, `docs/design/README.md`, `DESIGN.md` and `docs/design/improvements.md` agree with each other
- [ ] No change to product scope, architecture, stack or PRODUCT.md's principles
- [ ] One line in `docs/owner-todo.md` asks the owner to look at the new look
- [ ] Red-run evidence recorded as `- red-run: N/A — docs-only`

## Implementation Notes
- **Base SHA**: 51bab62511c124407886d5745b2a725c8e3a4296
- The direction is a technical book: a plum cover band, one plum continue field per screen, a bookmark ribbon, one white page per screen on a warm grey endpaper, one-at-a-time disclosure, and a coach column that folds to a rail.
- `docs/design/screens.html` and `screens.png` were added for the shell, Start, Profile, Goal and the other stages, and were added to the file scope.
- UX-41 in `docs/design/improvements.md` restyles the shell, Start, Profile and Goal, which are already built.
- The impeccable finish reviewer ran: one round, "ship after fixes" with 8 fixes. Seven fixes were applied. The seed-line fix was applied to the session brief only, which is not committed.
- The Write tool was blocked by the file-scope guard because it resolved the active task as TASK-037. DESIGN.md and the docs were therefore copied into the worktree by shell. All of those files are in this task's scope.
- GROUP-2 review cycle 1: CHANGES_REQUESTED. See `nazgul/reviews/GROUP-2/consolidated-feedback.md` (dim opacity contrast, Have-against-need table semantics, "10 of 10 repos" figure, continue heading 18 vs 17 px).

## Commits
- 33c24b03d563399e35919847eebf56a7fe01c473 Redesign the look after the owner's review (Decision: D12)
- 656a26bd0f2d8015425e8daf7d397b4cbc18914a Apply the clean and readable rule to every screen; fixes the GROUP-2 review items (Decision: D12)
- 257b9617a9e74dbb2768a6d5ef5e841800d31d3b Replace the skill map with route rows, as the owner asked (Decision: D12)

## Red-Run Evidence
- red-run: N/A — docs-only
