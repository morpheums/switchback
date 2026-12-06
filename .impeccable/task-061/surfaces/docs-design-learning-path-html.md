---
version: 1
slug: "docs-design-learning-path-html"
primary_target: "docs/design/learning-path.html"
related_targets: ["docs/design/screens.html"]
---

# Surface brief: Switchback app screens (reference: docs/design/learning-path.html, docs/design/screens.html)

Scope: every screen of design 5.8, the app shell and the coach panel. Visitor mode: Operate.
Audience: a developer moving stacks, 20 minutes before standup, at a desk beside the editor; judges watching a 3-minute recording.
Job: see where you are, what to do today, and continue in one click. Proof: real dates, hours and skip credit for the demo persona Ana.
Constraints: Geist; OKLCH tokens for Tailwind 4 `@theme`; server-rendered SVG; WCAG 2.2 AA; one hero graphic per stage; coach as a panel.
Owner rejection of the second look (5 Dec): too much data, every section the same colour, unclear what to click next, a large empty area beside the text.

## Direction contract

THESIS: Each stage is one chapter of a technical book written for this learner. One chapter is open at a time; everything else is a contents line. Refuses the white dashboard of equal cards and the always-expanded list.
OWN-WORLD: A deep plum-ink cover band as the shell, white pages for the hero, a warm grey endpaper ground for secondary matter, a cool slate panel for the coach, and one saturated plum field that holds the only primary action. Geist, contents-page leaders, tabular figures.
STORY: The learner reads where they are, sees the one figure that matters on this stage, and presses the single button in the plum field to continue. Detail opens on request.
FIRST VIEWPORT: Shell band with chapter tabs; a running head with the goal; a chapter head row with the h1 and key figure on the left and the plum continue field on the right; the hero graphic on a white page below, fully above the fold at 1440x900.
FORM: Technical book series, candidate 5 of 7; seed: none (degraded roll, telemetry off, no reference issued). Signature move: a bookmark ribbon marks "continue here" on the chapter tab, the continue field and the current contents line.
FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
