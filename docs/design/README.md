# Design reference

The look is defined by two self-contained HTML files with made-up sample data. Open them in a browser; they work offline.

- `learning-path.html` is the interactive reference for the Learning path page. You can add these tokens to the address, joined with `&`:
  - `#step-2` pins a step;
  - `folded` folds the AI coach to its rail;
  - `budget` opens the time budget;
  - `graph` shows the Skill graph tab;
  - `demo-running`, `demo-off` or `demo-changed` sets a demo state;
  - `still` skips the intro animation.

  For example: `learning-path.html#step-2&folded`.
- `screens.html` is the companion. It shows the app shell (tabs, the ribbon, the coach open, folded and as a drawer) and each screen as a static 1440 px board with the first viewport marked: Start, Skill profile, Goal, Gap analysis, Progress check with coming back, Path changed, When the AI fails, and Extensions.
- `learning-path.png` shows the whole Learning path page.
- `learning-path-step-active.png` shows the same page with step 2 pinned. Its bar, its row and its graph node light together, and its row is open.
- `screens.png` shows all the boards.

`DESIGN.md` (in the repo root) holds the tokens, the component specs and the failure-state table. `improvements.md` lists the UX-n items and the task that builds each one.

The strip above the shell switches the demo states. It belongs to the mock, not the app. The mock uses an installed Geist or the system sans, so it opens offline; the app self-hosts Geist.

## Redesign after the owner's review (TASK-061, 5 Dec, D12)

The owner rejected the second look. The direction is now a technical book:

- each stage is a chapter;
- the shell is a deep plum cover band;
- the hero is a white page on a warm grey endpaper, and secondary matter sits on the endpaper;
- the AI coach has its own cool room;
- one plum "continue" field holds the only primary action;
- a bookmark ribbon marks where to continue.

The product, the screens, Geist, server-rendered SVG, the graph grammar, the connected views and the coach's states are unchanged.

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
   - Every screen has one continue field, top right of the chapter head, with one white button: "Read my GitHub", "Continue to Goal", "See the gap", "Open Learning path" or "Done for today".
   - The ribbon marks the same place on the stage tab and on the current step.
   - No other plum button exists.
4. **The empty area beside the text.**
   - The chapter head pairs the lede with the continue field.
   - Cards span the work width.
   - The graph sits centred with its legend.
   - The coach is a full-height column that folds to a 52 px rail.
   - Under 1180 px it becomes a drawer.
   - Start centres its door and flow map in the first viewport.

## Earlier passes

The 5 Dec impeccable pass and the TASK-006 designer review shaped the chart grammar, the connected views, the coach states and the access work that this look keeps. Their notes are in git history (D4). The UX items they produced are in `improvements.md`, each marked kept or superseded.
