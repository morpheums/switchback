# Design reference

`learning-path.html` is the approved Learning path page: one self-contained HTML file with made-up sample data. Open it in a browser. Add `#step-2` to the address to open it with step 2 pinned.

- `learning-path.png`: the whole page.
- `learning-path-step-active.png`: the whole page with step 2 pinned, showing the schedule bar, the step card and the graph node lit together.

The app's pages follow this look. The design document in `docs/superpowers/specs/` (section 5.10) says what to carry over.

The strip above the top bar switches demo states (AI coach working, AI coach off, path changed). It belongs to the mock, not the app. The mock uses an installed Geist or the system sans so it opens offline; the app self-hosts Geist. The screenshots were taken with Geist loaded.

## What changed in the impeccable pass (5 Dec)

A fresh critique (28/40, 60 findings) was fixed in full. The look, palette, Geist, graph grammar, connected views and the coach's refusal exchange stay.

- **Hero.** The schedule stays the hero, because "how long" must read at a glance and honesty about time is the brand. It is now Switchback's own chart: each bar is drawn at its real length over a dashed blue outline of the length it would take without what Ana knows, so the trimmed part reads as "saved by TypeScript". The finish summary leads with "3 skills skipped · 49 h saved by what you know". Week ticks thin out on long paths, labels are 11 px or more, and a date that does not fit sits outside its bar.
- **Today.** "Done for today" with a logged confirmation and Undo, "Done early" with a confirm step, a one-line session focus, this week's study days, and the next milestone. All of it derives from the same plan as the chart.
- **Control.** Move up and Move down on every step run the coach's rule check; a refusal or a push-back appears inline in the coach's words. Every change saves a version, and any version can be restored. Study days are real toggles that rescale the chart live.
- **States.** AI coach working (Stop, "Retrying (2 of 3)"), AI coach off, and the path-changed banner, each where the spec puts it.
- **Access.** Skip links, one tab stop per collection with arrow keys (about 22 stops, down from 43), a focus ring distinct from the related-skill ring, click or Enter to pin and Esc to clear, a single hoverable detail tip, a live region for the coach log, and dimming that never drops text below AA.
- **Colour.** Plum now means the primary action and the route's missing skills only; navigation, flags, chips and the avatar went neutral. "Moved" chips are neutral with an icon, so amber means partial only.

## Designer review (TASK-006, 5 Dec)

`DESIGN.md` (repo root) holds the tokens and component specs; `improvements.md` lists the accepted UX-n items. Fixed in this page: this week and the next milestone moved under the goal (UX-4); the saving label falls back to "−7 h" (UX-6); a quieter "weeks you get back" hatch with an in-place caption (UX-7); date labels never cross the finish line (UX-8); dimming keeps every label at AA and spares the legend (UX-9). Screenshots retaken.
