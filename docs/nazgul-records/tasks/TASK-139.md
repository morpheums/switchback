---
status: IMPLEMENTED
---
# TASK-139: Design only: the joint parity plan for page heads, actions vs links, Goal reachability and card-head buttons

## Metadata
- **ID**: TASK-139
- **Group**: 24
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-138
- **Delegates to**: impeccable-side and designer-side (joint debate)
- **Files modified**: ["tmp/**", ".impeccable/mocks/headers/**", ".impeccable/mocks/headers/parity-plan.md", ".impeccable/mocks/headers/parity-before.html", ".impeccable/mocks/headers/parity-after.html", "tmp/parity/patch/common.js", "tmp/parity/patch/gap.js", "tmp/parity/patch/goal.js", "tmp/parity/patch/path.js", "tmp/parity/patch/profile.js", "tmp/parity/patch/progress.js", "tmp/parity/render_test.exs"]
- **Wave**: 92, after TASK-138
- **Traces to**:
  - The owner on 2026-12-08, about the Gap analysis head: "What did i say about all this texs in titles/headers!, and regaridng links!, i want full parity!, dont fix it only in one place and leave the other suntoched!"
  - The owner: "Also from the gap analysis how do i see back the goal? i dont know what you did".
  - The owner, about the session card: "Lets make top 2 buttons smaller/thinner, so they do not push the content that much, i want the "Todays session" to be closer to Elixir".
- **Retry count**: 0/3
- **Created at**: 2026-12-08T19:40:00Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 8679bba
- **Decision**: none (no work-log change)
- **UI task**: yes (a plan only; the owner picks before any build)
- **Source**: manual

## Description
This task changes no product code. Impeccable and the designer debate directly and sign one cost-ranked plan, .impeccable/mocks/headers/parity-plan.md. It comes with before and after renders of all five stage pages at 1440 px (parity-*.png).

The plan covers:
- one page-head rule;
- one rule for actions vs links, with every instance listed;
- a visible route to Goal from every page;
- one card-head button rule.

Throwaway render scripts live in tmp/. The owner picks from the plan, and the build is a separate task.

## Acceptance Criteria
- [ ] parity-plan.md, signed by both agents, ranked by build cost, with a pick and a fallback.
- [ ] Before and after PNGs of all five stage pages at 1440 px.
- [ ] Nothing changed in lib/ or test/.

## Implementation Notes
- Signed by impeccable-side and designer-side: .impeccable/mocks/headers/parity-plan.md. The pick is P (bare heads, about 95 min); the fallback is F (one fact line, about 50 min).
- Renders: parity-*-before/after.png, two open states, and parity-overview.png, from the real app on :4002 with DOM patches (tmp/parity/).
- The mocks are gitignored, so the only tracked change is the decisions-log entry. Nothing in lib/ or test/ changed.
- Waiting for the owner's pick. The build is a separate task.

## Commits
- bf30916 Log the design agents' early scratch writes for TASK-139

## Red-Run Evidence
- red-run: N/A — docs-only
