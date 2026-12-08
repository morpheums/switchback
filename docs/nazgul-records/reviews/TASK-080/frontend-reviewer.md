---
verdict: APPROVE
confidence: 74
review_token: 4d2406a5953e2a2b
---
# TASK-080 round 2 frontend review
Round-1 wording fixes are in (L1 recency "no recent use needed", L5 depth/recency, note "count too"); level names single-sourced; import failure path honest on Profile and Start.
- CONCERN (MEDIUM, conf 70) profile_live.ex:1041-1042 (Last used 1044-1046): format_years(nil) returns bare "—" (1132) with no screen-reader label; the folded column (w-0/px-0, 826/835/1041) stays in the accessibility tree. Fix: `<span aria-hidden="true">—</span><span class="sr-only">No years</span>` (same for Last used), and hide the folded cells. Pattern: route_rows.ex:378, charts.ex:115, goal_live.ex:766.
- Verified: data-no-years/group-data-no-years/skills wiring (815-817); no_years? (465) keeps the column for mixed rows; caption still accurate; rubric note renders at 914; toast/problem text paths (learners.ex:161-163, intake.ex:82-97, profile_live.ex:246/376/705-710, start_live.ex:183-212, start_controller.ex:52-64); tests assert data-no-years and nil years.
REJECT: none. Out-of-scope candidate: Last used "—" at profile_live.ex:1045 has the same bare-glyph issue.
