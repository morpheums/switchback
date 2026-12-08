# Design reference

## Transit line (2026-12-07)

On 7 Dec the owner rejected the built book look. They chose the **Transit line** direction from three shown side by side, then approved the revised screen mockups and every recommendation that came with them.

- **The source of the look is `DESIGN.md`** in the repo root, rewritten from the built app: tokens, components, rules and the failure states. Where this folder and `DESIGN.md` differ, `DESIGN.md` wins.
- **The direction contract** is `.impeccable/surfaces/lib-switchback-web.md`. The mockups and critiques it cites live in `.impeccable/`, which is kept local.
- **The comp** is a critique reference, not a spec:
  - `transit-line.png` is a hand-built HTML mockup of the Skill profile, captured in headless Chromium at 1440 x 900 on 2026-12-07, after the owner's revision.
  - `transit-line-390.png` is the same mockup captured at 390 x 844 on the same day.
- **Superseded history.** The book-look pages below are kept as a record and no longer describe the app: `learning-path.html`, `screens.html`, `states.html` and their PNGs.
- **Still current.** `gap-route-rows.png` stays the layout benchmark of standing rule 12. Path's route line is the owner-approved exception to it.
- **Shipping rasters.** Everything the app ships is SVG or woff2, except `priv/static/favicon.ico`, which is the Phoenix generator's default icon.

## Book look (5 Dec, superseded)

The book look was defined by three self-contained HTML files with made-up sample data. Open them in a browser; they work offline.

- `learning-path.html` is the interactive reference for the Learning path page. You can add these tokens to the address, joined with `&`:
  - `#step-2` pins a step;
  - `folded` folds the AI coach to its rail;
  - `budget` opens the time budget;
  - `demo-running`, `demo-off` or `demo-changed` sets a demo state;
  - `still` skips the intro animation.

  For example: `learning-path.html#step-2&folded`.
- `screens.html` is the companion. It shows the app shell (tabs, the ribbon, the coach open, folded and as a drawer) and each screen as a 1440 px board with the first viewport marked: Start, Skill profile, Goal, Gap analysis, Progress check with coming back, Path changed, When the AI fails, and Extensions. The Gap analysis route rows are live: point, focus or click a row, and add `#pin-2` to the address to pin step 2. They are also the have-against-need chart.
- `states.html` is the gallery of every state and message, grouped by screen, with a contents list down the side. Each state is drawn as it renders, with a line on when it appears and what the person can do. It opens with the error hierarchy.
- `learning-path.png` shows the whole Learning path page.
- `learning-path-step-active.png` shows the same page with step 2 pinned. Its bar and its row light together, its prerequisite row is shaded, and its row is open with the needs-first and helped-by facts.
- `screens.png` shows all the boards.
- `start.png` shows the Start board alone, with the CV card's file chosen, reading, error and AI-off states, and the GitHub card's error and reading states.
- `gap-route-rows.png` is a close-up of the Gap analysis route rows at 2x.
- `states.png` shows the whole states gallery at 1440 px.

`DESIGN.md` (in the repo root) holds the tokens, the component specs and the failure-state table. `improvements.md` lists the UX-n items and the task that builds each one.

The strip above the shell switches the demo states. It belongs to the mock, not the app. The mock uses an installed Geist or the system sans, so it opens offline; the app self-hosts Geist.

## States and messages (5 Dec, D12, UX-61)

After approving the look, the owner asked: "Can I see states and error messages?" `states.html` draws all of them, screen by screen: 78 states, each a small rendering in the approved look with one line on when it appears and what the person can do.

- **Error hierarchy.** Errors stay inline, where the person acted, and are hard to miss: under the field with a 2 px danger border; in the card that started an action; in the coach's log; or, for the whole app, in a bar under the shell until it is fixed. Two or more field errors from one submit add a "2 things to fix" summary that takes focus. Toasts are only for success with Undo. The one modal is Start over, which nothing can undo. `DESIGN.md` 3.29 holds the rules and the reasons.
- **New wording** is in `DESIGN.md` sections 3, 5 and 6.

## Three equal ways in, no coach on Start, skill icons (5 Dec, D12, UX-58 to UX-60)

The owner liked the inline GitHub form but found the CV and by-hand doors read as links, not options: "They are equally valid." He also asked for a CV upload instead of a paste, for no AI coach on Start, and for icons wherever they help.

- **Start.** Three cards side by side in one format: an icon, a title, one line, the card's own action and a short limits or privacy line. GitHub keeps its username field; the CV card has a drop zone and "Choose a file" (PDF, DOCX or TXT, up to 5 MB); the by-hand card opens Skill profile with the add-skill search open. The three buttons share one solid plum style, so none outranks the others. The board draws the CV card's file chosen, reading, error and AI-off states. "How it goes" now sits on the endpaper.
- **No coach on Start.** The page takes the full width. The coach first appears on Skill profile; arriving from the CV it is open and shows the read as progress lines (drawn under the Skill profile board).
- **Icons.** Simple Icons marks, monochrome in the text colour, before every skill or tool name in tables, route rows, steps and schedule labels, in a fixed slot so names stay aligned; a category glyph where a skill has no mark. `DESIGN.md` 3.27 and 3.28 hold the specs and the slug map.

## Start leads with GitHub (5 Dec, D12, UX-57)

The owner found too much space under the header on Start, and the GitHub door read as a side note: the plum continue card, top right with the ribbon, means "pick up where you left off". Start is now top-aligned like every chapter, and the GitHub form sits inline under the question like a search box, with the screen's one plum button. Start has no continue field and no ribbon. The CV and by-hand doors are one quiet line under the form; "How it goes" is unchanged below. `DESIGN.md` 3.27 holds the form spec.

## The clean and readable rule on every screen (5 Dec, D12, UX-56)

On seeing the route rows the owner said: "This design is the way, love it, this is what I meant when I said clean and readable", and asked that every screen apply the same principles. `DESIGN.md` now opens with them, ten lines, each with a test. Tokens, colours, type and the book structure are unchanged; only the layout grammar moved.

What changed, screen by screen:

- **Shell** (tabs, ribbon, coach open, folded and as a drawer). Already met. The drawer toggle now names its state ("AI coach, AI on"), the page behind the open drawer is inert, and the rail's vertical label is a plain span.
- **Start.** The flow map (a line joining four circles and a curved replan arrow) became four columns on one grid, each with its badge, name and one line. The replan loop is a chip in Learning path.
- **Skill profile.** The two masonry-like columns of families became one table: skill, source, level, years and last used in aligned columns, families as row groups. Years are right-aligned figures. The import line now adds up: "Read 9 of 10 repos · 1 skipped", and the lede and the coach say 9.
- **Goal.** The rows became a table: skill, you have, target. The "In the graph" chip on all nine rows, and the source chip in the card head, are gone: the lede already says both. Each target meter cell is a radio with a 24 x 24 hit area.
- **Gap analysis.** The have-against-need list repeated every route row's hours, reason and prerequisite, so it is merged into the route rows: a "Have → need" column draws the level meter (held cells filled, cells to learn outlined), each row has its remove button, and "Add a skill" sits in the card head. The spec's have-against-need chart is that column. Skills already at target stay in the footer line.
- **Learning path.** The step list lost its leader dots and got column heads (Step, Level, Dates, Time), a fixed grid, dates aligned on the arrow, and an "In all 60 h" total that matches Gap. The "Moved by the AI coach" chip sits in the row (icon only on phones), not in the open detail. The schedule key says "Part-way", like the route rows. The schedule stays a chart.
- **Progress check.** Done against planned became a table that is still a chart: the bar on one sessions scale, then Done, Planned and Behind as right-aligned figures under column heads, instead of "0 of 42 sessions" sentences. The coming-back banner says only what changed; the new finish date is in the lede once.
- **Path changed.** "What changed" shows counts (Kept 4 · Moved 2 · Added 0 · Removed 0), since the line already names the moves. The changed rows use the step grid, on the endpaper.
- **When the AI fails.** Already met. Each disabled composer points at its notice with `aria-describedby`.
- **Extensions.** Already met: history, the calendar export in the budget drawer, and the distance meter in the running head each follow the rules.
- **Connected views, every screen.** Dimming is by colour, not opacity: plum and amber fall back to their soft tints with ink-2 text, transfer to muted, and dimmed shapes keep a line-graph ring. Every label keeps at least 6.8:1.

## Route rows replace the skill map (5 Dec, D12, UX-55)

The owner approved the book look but not the skill map: "it does not click 100%, it's very unstable on where it shows things, not standard". The family boxes were laid out differently from one another, the group labels sat on the borders like tabs, a prerequisite arrow looped round the outside, a grey line ran from Docker to GitHub Actions with no reason given, and the legend floated beside the map.

What changed:

- **Gap analysis.** The hero is now "Your route", a real table with one fixed grid and identical 52 px rows: each step in route order with its badge, what it needs first (step badges, no arrows), what you know that shortens it (skill and level, a quiet family label, a small transfer bar and the percentage), the hours that saves and the time left. One footer line lists the three skills already at target, and "In all" adds up to the lede's 49 h and the continue field's 60 h. The four known skills that shorten nothing are a count under the table, with "Show them". No lines are drawn anywhere.
- **Learning path.** The "Skill graph" tab is gone. The step list already is the route, in the same order with the same hours, so a compact copy of the route rows would repeat six rows to add two facts. Instead each open step starts with those two facts, "Needs first" and "Helped by", and its math drops the reason they now carry ("23 h base − 9 h = 14 h"). The page has one heading, "Steps 6", and one fewer control.
- **Connected views.** Pointing at, focusing or pinning a step still lights its row, its bar and (on Gap analysis) its route row, shades its prerequisites, and marks the known skill that shortens it.
- **Every figure comes from the page data,** the same data the schedule and the step math use.

`DESIGN.md` 3.13 holds the route-rows spec. The design's wording "the skill graph as a map" (5.1, 5.8, 5.10) is overridden by the owner's choice; the skill graph stays as data (families, prerequisites, transfer).

## Redesign after the owner's review (TASK-061, 5 Dec, D12)

The owner rejected the second look. The direction is now a technical book:

- each stage is a chapter;
- the shell is a deep plum cover band;
- the hero is a white page on a warm grey endpaper, and secondary matter sits on the endpaper;
- the AI coach has its own cool room;
- one plum "continue" field holds the only primary action;
- a bookmark ribbon marks where to continue.

The product, the screens, Geist, server-rendered SVG, the graph grammar, the connected views and the coach's states were unchanged by this pass. (The graph map was later replaced by route rows: see above.)

What changed for each complaint:

1. **Too much data.**
   - The goal band became a one-line running head.
   - The finish summary and the credit pill became one lede sentence with the numbers.
   - The time budget folds behind "20 min a day · Mon to Fri".
   - The week-number axis is gone, and dates outside bars show on hover or focus.
   - The steps became a one-line contents list, all folded, opening one at a time.
   - The compact graph moved to a "Skill graph" tab.
   - The path-changed banner is one line with "What changed".
2. **Every section the same colour.**
   - The shell is dark plum.
   - The page ground is a warm grey endpaper.
   - Each screen has one white page, its hero.
   - Wells are sunken.
   - The coach is cool slate.
   - The continue field is saturated plum.
   - Each job reads apart before any text is read.
3. **What to click next.**
   - Every screen has one continue field, top right of the chapter head, with one white button: "Read my GitHub", "Continue to Goal", "See the gap", "Open Learning path" or "Done for today". (Since UX-57, Start has no continue field: "Read my GitHub" is a plum button inline under the question.)
   - The ribbon marks the same place on the stage tab and on the current step.
   - No other plum button exists.
4. **The empty area beside the text.**
   - The chapter head pairs the lede with the continue field.
   - Cards span the work width.
   - The graph sits centred with its legend.
   - The coach is a full-height column that folds to a 52 px rail.
   - Under 1180 px it becomes a drawer.
   - Start centres its door and flow map in the first viewport (since UX-57 it is top-aligned, with GitHub inline).

## Earlier passes

The 5 Dec impeccable pass and the TASK-006 designer review shaped the chart grammar, the connected views, the coach states and the access work that this look keeps. Their notes are in git history (D4). The UX items they produced are in `improvements.md`, each marked kept or superseded.
