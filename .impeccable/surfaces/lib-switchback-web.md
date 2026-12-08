---
version: 1
slug: "lib-switchback-web"
primary_target: "lib/switchback_web"
related_targets: []
---

# Switchback app (all stage screens and the coach)

Scope: the signed-in app, Start through Progress check, plus the sticky AI coach column. Mode: Operate.

Audience and job: a developer moving into a new stack, at a desk in daylight 20 minutes before standup, the app beside their editor. They set their skills, pick a goal, read what they can skip, follow today's session. Hackathon judges see it in a 3-minute recording.

Constraints: Phoenix LiveView and HEEx, Tailwind 4 tokens in assets/css/app.css, standard web controls, WCAG 2.2 AA, every coach failure state, fully usable with the AI off. Owner asks: Apply and Cancel instead of saving on every change, a plainly editable level, Expert reachable from the coach, the coach asks for the stack, and all 38 findings of the 2026-12-07 critique fixed.

Approved comp (code-led critique reference): .impeccable/mocks/decision/transit-line.png and transit-line.html.

Build reference (owner-approved 2026-12-07, with every recommendation that came with them): the revised screen mockups .impeccable/mocks/screens/{goal,gap,path,progress}.html, the revised comp transit-line.html with its captures .impeccable/mocks/screens/shots/transit-line-profile-{1440,390}.png, and every state shot in .impeccable/mocks/screens/shots/. Where the build and the decision comp differ, these win.

Header plan approved 2026-12-08: .impeccable/mocks/headers/joint-recommendation.md (p2r.png for Progress)

## Direction contract

THESIS: The route to a new stack drawn as a rail line: each skill a station, everything you already know an interchange that saves time, the finish date an arrival. It refuses the category's one-hue course dashboard with progress rings and tinted cards.

OWN-WORLD: Anthracite shell bar; true-grey ground; white cards with soft offset elevation; one line colour per skill family (blue, green, violet and more as needed) carrying meters, family badges and path lines; signal red only for "you are here" and the stage's one primary action; amber for estimate and part-way; Source Sans 3 with tabular figures.

STORY: The learner sees where they stand on the line, changes a level in one clear editor and applies it, sees what their known skills save, and knows today's stop.

FIRST VIEWPORT: Anthracite top bar with wordmark, four stage tabs (red disc and underline on the current one) and the goal at right; the work area on grey with the stage heading, one red primary action and a white card holding the table; the coach column at right on its own grey. Signature: levels as five-stop lines in the family colour; on Path the route as a line with stations and interchanges.

FORM: Transit line, position 1 of my ordered grounded list (the pick card; the owner chose it over the assigned direction), seed: d3090e36b8683714.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
