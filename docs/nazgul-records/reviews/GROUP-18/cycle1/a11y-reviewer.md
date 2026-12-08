---
verdict: CHANGES_REQUESTED
confidence: 82
review_token: 2719563adb83217f
---
GROUP-18 accessibility review. Read: app.css, level_line, path_components, profile_components, route_rows, schedule_chart, charts, coach_components, core_components, distance_badge, gap_components, goal_chooser, goal_components, layouts, session_components, skill_editor, skill_search, coach_live. Not read line by line: progress_live, path_live, start_live, gap_live, goal_live.

REQUIRED FIXES
1. lib/switchback_web/components/charts.ex:71 (progress chart row), HIGH, 85. A pinned step gives every other row `data-[lit=off]:opacity-55`, which fades the whole row including ink text to about 3.7:1 (WCAG 1.4.3) and breaks DESIGN.md's "Dimming in connected views is by colour, never opacity" (line 258). Orchestrator note: the class exists at the review base, so it predates this group, but the TASK-115 DESIGN.md states the opposite rule. Fix: drop the opacity class; dim by colour as Gap does (name to ink-2, bars to primary-soft with a line-graph ring), keep the data-lit hooks.
2. Text input boundaries (skill_editor.ex field() and years/last-used selects; profile_components.ex add-skill search and years input; goal_chooser.ex #ways-q; coach_components.ex textarea), MEDIUM, 80. White fill with border-line-strong (about 1.4:1) or coach-line (about 1.5:1) as the only boundary fails WCAG 1.4.11 (3:1). Fix: a 3:1 edge for text inputs only (for example `muted`, 4.9:1); hairlines stay line-strong on cards and rows. Orchestrator note: this touches the approved hairline look, so the coordinator may prefer to log it in docs/owner-todo.md as an owner decision rather than change it unattended.

KNOWN ITEMS
- (4) line-graph 2.7:1: acceptable exemption. Unreached stops are redundant; the level is written beside them as text and the level SVG is aria-hidden. Keep the DESIGN.md note; do not raise the token.
- (5) td::after frame: no a11y impact (empty, pointer-events none).
- (1) Midnight: not a WCAG failure, but a stale "Today" label would be read aloud as current. Non-blocking.

NON-BLOCKING
- Short stage-tab labels below 1024 px vs long accessible name: contained, 2.5.3 holds (low).
- `#suggest-*` role="status" with class "contents": some WebKit builds drop semantics on display: contents; owner Safari check.
- Per-row Confirm in Profile is tabindex="-1"; Apply passes confirm: true, so an equivalent path exists (low).
- "Change stack" text button is about 20 px tall; check the 2.5.8 spacing exception (owner's eyes).
- Teal tint summary segments: list beneath names each with words and swatch; acceptable.

PASS
- aria-current on the stage link and on the Goal | Gap switch. Coach switch role="switch", aria-checked, named, Off state in text.
- sb:focus targets exist; removals move focus to a neighbour. Roving tabindex with Arrow/Home/End/Escape in skill rows.
- Stations aria-hidden with words beside them; state shapes differ. Estimate chips carry the word "Estimate".
- Reduced motion: global rule plus matchMedia checks in all JS hooks. Toast role="status", rubric line polite sr-only, errors role="alert", coach log role="log".
