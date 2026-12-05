# DESIGN.md: Switchback design system

Source: `docs/design/learning-path.html` as revised in TASK-005 and the designer review (TASK-006). Tokens are taken from its CSS custom properties and literal values; nothing here is new unless marked **New** (each New item cites its UX-n in `docs/design/improvements.md`). Light theme only. No daisyUI, no `@apply`.

Principles that decide every open question: one reading column (who and goal, today's action, then the work); one hero graphic per stage, never two side by side; colour is never the only signal; every number carries its reason; the AI is a colleague, not a gate (PRODUCT.md).

## 1. Tokens

### 1.1 `@theme` block for `assets/css/app.css` (TASK-007)

Tailwind 4 namespaces used: `--color-*`, `--font-*`, `--text-*` (with `--text-*--line-height`), `--font-weight-*`, `--tracking-*`, `--leading-*`, `--radius-*`, `--shadow-*`, `--ease-*`, `--animate-*` (checked against tailwindcss.com/docs/theme, 5 Dec). `--color-*: initial` removes the stock palette so nothing stock-themed can leak in.

```css
@theme {
  --color-*: initial;
  --color-white: oklch(1 0 0);
  --color-bg: oklch(1 0 0);
  --color-surface: oklch(0.972 0.004 340);
  --color-ink: oklch(0.21 0.02 340);
  --color-ink-2: oklch(0.32 0.02 340);
  --color-muted: oklch(0.45 0.02 340);
  --color-line: oklch(0.915 0.006 340);
  --color-line-strong: oklch(0.80 0.01 340);
  --color-line-graph: oklch(0.66 0.015 340);
  --color-primary: oklch(0.36 0.147 340);
  --color-primary-hover: oklch(0.30 0.14 340);
  --color-primary-tint: oklch(0.965 0.02 340);
  --color-primary-soft: oklch(0.88 0.06 340);
  --color-primary-on-lvl: oklch(0.9 0.05 340);
  --color-known: oklch(0.38 0.02 340);
  --color-target: oklch(0.47 0.11 165);
  --color-target-ink: oklch(0.40 0.10 165);
  --color-target-tint: oklch(0.965 0.03 165);
  --color-partial: oklch(0.72 0.15 78);
  --color-partial-tint: oklch(0.955 0.06 88);
  --color-partial-edge: oklch(0.55 0.13 70);
  --color-partial-ink: oklch(0.40 0.09 70);
  --color-transfer: oklch(0.50 0.15 258);
  --color-transfer-tint: oklch(0.965 0.02 258);
  --color-danger: oklch(0.45 0.16 25);
  --color-tip-em: oklch(0.88 0.05 340);
  --color-tip-text: oklch(0.93 0.01 340);
  --color-tip-small: oklch(0.82 0.01 340);

  --font-sans: "Geist", "Geist Variable", ui-sans-serif, system-ui, -apple-system, "Segoe UI", "Helvetica Neue", Arial, sans-serif;

  --text-badge: 10.5px;
  --text-tick: 11px;
  --text-note: 11.5px;
  --text-caption: 12px;
  --text-meta: 12.5px;
  --text-small: 13px;
  --text-prose: 13.5px;
  --text-base: 14px;
  --text-base--line-height: 1.5;
  --text-button-lg: 15px;
  --text-title: 16px;
  --text-section: 17px;
  --text-lead: 19px;
  --text-page: 22px;          /* New, UX-1: the rubric-name h1 */
  --text-page--line-height: 1.2;
  --text-figure: 26px;
  --text-figure--line-height: 1.15;
  --text-display: clamp(28px, 3.2vw, 40px);
  --text-display--line-height: 1.08;

  --font-weight-normal: 400;
  --font-weight-medium: 500;
  --font-weight-label: 550;
  --font-weight-semibold: 600;
  --font-weight-heavy: 650;
  --font-weight-bold: 700;

  --tracking-display: -0.028em;
  --tracking-figure: -0.02em;
  --tracking-lead: -0.014em;
  --tracking-title: -0.012em;
  --tracking-section: -0.01em;

  --leading-tight: 1.35;
  --leading-snug: 1.45;

  --radius-hair: 2px;
  --radius-tail: 3px;
  --radius-tag: 4px;
  --radius-bar: 5px;
  --radius-inner: 6px;
  --radius-btn: 7px;
  --radius-btn-lg: 8px;
  --radius-seg: 9px;
  --radius-panel: 10px;
  --radius-card: 12px;
  --radius-family: 14px;
  --radius-full: 999px;

  --shadow-pop: 0 8px 24px -6px oklch(0.2 0.05 340 / 0.22), 0 2px 4px oklch(0.2 0.05 340 / 0.10);
  --shadow-primary: 0 6px 14px -6px oklch(0.36 0.147 340 / 0.55), inset 0 1px 0 oklch(1 0 0 / 0.14);
  --shadow-primary-hover: 0 9px 18px -6px oklch(0.36 0.147 340 / 0.6);
  --shadow-raised: 0 1px 3px oklch(0.2 0.05 340 / 0.16), 0 0 0 1px oklch(0.80 0.01 340);
  --shadow-bar: 0 2px 5px -1px oklch(0.36 0.147 340 / 0.4);
  --shadow-bar-partial: inset 0 0 0 1px oklch(0.55 0.13 70), 0 2px 5px -1px oklch(0.6 0.14 70 / 0.4);
  --shadow-input-focus: 0 0 0 3px oklch(0.21 0.02 340 / 0.10);

  --ease-out: cubic-bezier(0.25, 1, 0.5, 1);
}
```

Spacing: keep Tailwind's default `--spacing: 0.25rem` (4 px). The reference uses 2, 3, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 28, 32, 36, 48 and 64 px; all are multiples of 4 px or half-steps (`p-2.5` = 10 px, `p-3.5` = 14 px, `p-4.5` = 18 px, `p-5.5` = 22 px).

### 1.2 Plain `:root` variables (no Tailwind namespace exists)

```css
:root {
  --pad: 32px;            /* page gutter; 18px under 760px */
  --coach-w: 348px;       /* 320px at 1366px and below; drawer under 1180px */
  --focus: var(--color-ink);
  --z-sticky: 10; --z-tip: 30; --z-drawer: 35; --z-pop: 40;   /* schedule labels use z 2 inside the chart */
  --dur-tip: 140ms; --dur-fast: 150ms; --dur-base: 160ms; --dur-link: 180ms;
  --dur-drawer: 240ms; --dur-reflow: 260ms; --dur-rise: 300ms; --dur-draw: 620ms;
  --stagger: 110ms; --dur-route: 1.6s;
  --hover-intent: 90ms; --leave-grace: 120ms;
  --dim-text: 0.8;        /* New, UX-9 */
  --dim-line: 0.35;       /* New, UX-9 */
}
```

Use with arbitrary values: `z-(--z-pop)`, `duration-(--dur-fast)`, `opacity-(--dim-text)`.

### 1.3 Type rules

Geist for everything, self-hosted as the **variable** woff2 (weights 550 and 650 need it). `font-variant-numeric: tabular-nums` on `body`. Body 14 px / 1.5. Headings use `text-wrap: balance`, paragraphs `text-wrap: pretty`.

| Role | Size / weight / tracking |
|---|---|
| Goal title (display) | `display` / 600 / `display` |
| Page heading, rubric name (New, UX-1) | `page` / 600 / `section` |
| Section heading (`h2`) | `section` / 600 / `section` |
| Finish date | `figure` / 600 / `figure` |
| Today's step | `lead` / 600 / `lead` |
| Step title | `title` / 600 / `title` |
| Prose (step why, coach, focus) | `prose` / 400, max 62ch (coach 38ch) |
| UI text, buttons | `small`-`base` / 550 |
| Meta, captions, legends | `caption` / 400, muted |
| Axis ticks, levels, badges | `tick` / 600 |

### 1.4 Colour meaning (fixed)

| Token | Means | Never used for |
|---|---|---|
| primary (plum) | the primary action; missing skills; the route | navigation, chips, decoration |
| known (graphite) | a skill you have | |
| target (green) | already at target, done | success toasts, decoration |
| partial (amber) | part-way skill | warnings (it never carries text: ink on amber fill, or amber shape with an ink label) |
| transfer (blue) | time saved by what you know | links |
| danger | destructive action, form error text | missing skills |

### 1.5 Contrast (computed from the OKLCH values, against white unless stated)

Text: ink 17.8; ink-2 12.8; muted 7.5 (6.9 on surface, 6.7 on primary-tint); white on primary 11.7; primary-on-lvl on primary 8.5; target-ink 8.6 (7.8 on target-tint); ink on partial 7.0; partial-ink on partial-tint 8.2; transfer 6.1 (5.5 on transfer-tint); danger 8.1; tip text on ink 10.2 to 14.4. Graphics: line-graph 3.1; partial-edge 5.0 (carries the 3:1 for amber shapes, since amber alone is 2.5); target 6.4; ghost marker (muted at 0.7) 3.6. The route underlay (primary-soft, 1.5) and line / line-strong hairlines are non-essential: order is also carried by step numbers and the column.

Dimming (New, UX-9): at opacity 0.6 the reference dropped level text to 2.9 and white-on-plum to 4.0. Text-bearing elements dim to 0.8 (worst case ink on amber exactly 4.5); edges and route dim to 0.35.

### 1.6 Motion

One authored moment: bars draw in left to right (`--dur-draw`, `--stagger` per row) and the route line draws once (`--dur-route`, 0.3 s delay). Everything else is state feedback at 140 to 260 ms with `--ease-out`. Reflows after a budget change animate bars from old to new geometry (`--dur-reflow`). `prefers-reduced-motion: reduce` turns off all animation and makes transitions instant; the tip appears without the translate.

## 2. Layout

- Shell: top bar 56 px; goal band; then a two-column grid `minmax(0,1fr) var(--coach-w)`. Main column padding `28px var(--pad) 64px`, sections 48 px apart (36 px under 760 px).
- Band: grid `minmax(0,1fr) minmax(420px,520px)`, gap `24px 48px`. Left: who, goal title, meta, this week (New, UX-4). Right: Today card. Single column under 900 px.
- Coach: sticky, full viewport height, left hairline. Under 1180 px it becomes a right drawer (`--z-drawer`, `--shadow-pop`) opened by an "AI coach" button in the top bar; Esc closes and returns focus to the button.
- Wide desktop is the target (design 3). Under 760 px things only stack; no further polish.

## 3. Components

Every component lists: markup shape; tokens; states; non-colour signal; keyboard; ARIA. "Ported" means as in the reference; "New" cites the improvement.

States not listed for a component do not apply (for example a chip has no loading state).

### 3.1 Top bar with the four rubric tabs (ported; UX-2)

- Markup: `<header>` with brand link (mark in primary + "Switchback", 16/650), `<nav aria-label="Stages">` of four `<.link navigate>`: Skill profile, Gap analysis, Learning path, Progress check; right side: coach toggle (drawer widths only) and the account button.
- Each tab: 20 px index circle (11/600) + label. Done: surface circle with a tick, `<span class="sr">, done</span>`. Current: ink-filled circle with white number, label ink 600, 2 px ink underline, `aria-current="page"`. Upcoming: outlined circle, muted label.
- Hover: label to ink. Focus: 2 px ink ring inset 4 px. Disabled: never (UX-2); a stage without data opens on its empty state.
- Non-colour: tick vs number, filled vs outlined circle, underline, weight.
- Account menu (popover, `--z-pop`): "Copy resume link" (note: "Opens this path in another browser. Valid 180 days.", after copying: "Copied. Keep it private: it opens this path.") and "Start over" with an inline confirm (danger button + Cancel). Esc closes; focus returns to the button.

### 3.2 Skip links (ported; UX-37)

First focusable elements: "Skip to [hero name]", "Skip to AI coach". Hidden until focused; ink background, white 600 text, radius 8.

### 3.3 Goal band (ported; UX-1, UX-3, UX-4)

- Markup: `<section aria-labelledby>`; `p.goal__from` ("**Ana**, from **TypeScript (Node.js)** to", 13 muted with ink strong); goal title `p` at `display` (New: not a heading, UX-1; it labels the section); meta row: distance meter, source line ("Goal set by the AI coach from a pasted job ad"), version button ("v2 History", opens the history popover), and "Change goal" quiet link (New, UX-3); this-week strip (New position, UX-4).
- Distance meter: three 16x6 segments radius 2, gap 2, filled ink-2 vs line; then the word (Close, Medium, Far) in ink 600 and the effect sentence muted. Non-colour: count of filled segments plus the word.
- This week: seven 24 px day circles (date numeral 11/600) with the weekday letter under; off days hatched with muted numeral; today has a 2 px ink ring; done is target fill with a white tick. Then "This week **1 of 5** sessions" and right-aligned "Next milestone **Elixir done Thu 1 Apr**". Each day has an sr-only "Monday 7: done | today | study day | off".
- Empty (no goal yet): title "No goal yet" in muted display, primary button "Set a goal". Before a path exists the week strip is absent.

### 3.4 Today card (ported; UX-5, UX-29, UX-30)

- Markup: `<section aria-labelledby="today-h">`, border line, radius card, padding `16px 18px`. Top row: "Today · Mon 7 Dec" (12/600 muted, the `h2`) and "20 minutes" right. Step: "Elixir · session 1 of 84" (`lead`, the count in muted 500). Focus line: "**Focus:** ..." prose ink-2. Action row (`aria-live="polite"`, min-height 44).
- Default: primary button "Done for today" (check icon) + quiet "Done early with Elixir".
- Logged: target-ink 600 line with a circled tick "Logged: Elixir, session 1 of 84", muted "Next session Tue 8 Dec.", quiet Undo.
- Confirm early: a sentence stating the effect ("Its 84 sessions drop out and Phoenix starts today. Your profile gets Elixir at level 3."), button "Mark Elixir done", quiet Cancel.
- Planned time used (New, UX-29): "Planned sessions for Elixir are used. Done, or need more?" with primary "Done with Elixir" and secondary "Need more time", in the same slot as the primary action.
- Step completed (New, UX-30): one line with a tick, "Elixir is now level 3 in your Skill profile" and a link to it.
- Loading: the pressed button keeps its width, swaps its icon for a 14 px spinner, `aria-busy="true"` (UX-36).
- Error: inline danger line under the actions with an icon: "Could not save. Nothing changed." plus "Try again".
- Empty (path finished): "All steps done. Finished Fri 13 Aug." No primary button, no celebration.
- Where: in the band on Gap analysis and Learning path; enlarged as the hero on Progress check, and then absent from the band (UX-5).

### 3.5 Buttons (ported; UX-36)

| Variant | Spec |
|---|---|
| Primary | 44 px, padding 0 20, radius btn-lg, primary fill, white 15/600, `shadow-primary`; hover primary-hover, lift 1 px, `shadow-primary-hover`; active no lift; focus ring offset 3. One per view. |
| Default | 32 px, padding 0 12, radius btn, bg white, line-strong border, ink 13/550; hover surface fill and muted border. |
| Small | 26 px, padding 0 9, 12 px. |
| Quiet | no border, ink-2, underline in line-strong offset 3; hover surface and muted underline. |
| Danger | Default with danger text. |
| Icon (move up/down) | 28x28, radius inner, line border, ink-2 icon 12 px; at 0.75 opacity until its card is hovered, focused or active. |
| Send | 34x34, radius btn-lg, primary, white arrow. |

- Disabled: `disabled` attribute; `not-allowed` cursor; Send and Move turn line-strong / 0.3 opacity. Disabled controls always have a visible reason nearby (for example "One run at a time").
- Loading: `phx-click-loading` keeps width, spinner replaces the icon, `aria-busy`.
- Focus: 2 px ink outline, offset 2. Target size at least 24x24 (WCAG 2.2 2.5.8); all of the above meet it.

### 3.6 Segmented control and study-day toggles (ported)

- Minutes a day: `fieldset` + `legend` "Minutes a day"; radio inputs over spans; track surface with line border, radius seg, padding 3; option min-width 56, radius inner; checked option white with `shadow-raised`, weight 650. Arrow keys move between options (native radios). Changing it rescales the chart live and announces "Finish Fri 9 Apr 2027."
- Study days: `role="toolbar"` labelled "Study days", seven 32x30 toggle buttons with `aria-pressed` and full weekday `aria-label`; one tab stop, Left/Right move. Off days are struck through (non-colour). Turning off the last day is refused with "Keep at least one study day." in a polite message line.

### 3.7 Finish summary and credit pill (ported)

"Finish" caption; date at `figure`; "**36** weeks · **60** h · **180** sessions of 20 min"; credit pill (transfer-tint, transfer 13/600, inset 1 px transfer at 28%, circled tick): "3 skills skipped · 49 h saved by what you know"; reason line under it (12 muted, max 46ch). The calendar export (UX-27) sits under the reason as a quiet small button.

### 3.8 Schedule chart (hero of Learning path; ported with UX-6, UX-7, UX-8, UX-32)

- Structure: a sticky label column (168 px; 112 px under 760) and the plot (min width 560, scrolls horizontally inside its frame). Plot rows, top to bottom: flag band 30, month axis 22, week axis 22, one 40 px track per step, bottom band 34.
- Scale: x in days from today's Monday to the end of the latest of: the finish at the current budget, the finish at 20 min Mon to Fri, every bar's without-credit length, and the 40-minute ghost finish; rounded up to whole weeks. Week columns via a repeating 1 px line gradient.
- Axes: months as spans with a line-strong left border, name 12/600, year in muted only on the first month and January, and only when the span is 64 px or wider; name hidden under 30 px. Week ticks are Mondays (11 px muted; the first Monday of a month in ink 600), thinned to every k weeks with k the smallest of 1, 2, 4, 8, 13 giving at least 34 px.
- Label column row: step badge (20 px circle: primary with white number; partial: amber with ink number and partial-edge ring; done: target with tick), name 13/550 (ellipsis), partial tag "2→3" (11/600 partial-ink on partial-tint with partial-edge ring), hours right-aligned 12 muted.
- Bar: a button, top 8, height 24, radius bar. Fill = real length: primary with `shadow-bar` and a white date label "7 Dec → 1 Apr" (12/550); partial steps amber fill with ink label and `shadow-bar-partial`. When knowledge saves time, a saved segment continues the bar to its no-credit length: transfer-tint fill, 1.5 px dashed transfer border, no left border, label "−7 h · TypeScript" (11.5/600) shown on hover, focus and active. Today's first session is a white 16 px disc with the primary "1" at the start of the first unfinished bar.
- Saving label (New, UX-6): try "−7 h · TypeScript", then "−7 h", then nothing (the tip and the accessible name always have it).
- Date label placement (New, UX-8): inside the fill if it fits; otherwise outside right, unless that would cross the finish line, then outside left; if neither fits, outside right. Outside labels carry a 4 px white halo (`bg`, radius tag) above the marker lines, so no line runs through a date.
- Markers: today line 2 px ink with flag "● Today · Mon 7 Dec" (ink, white 12/600, square left edge); finish line 2 px ink with flag "⚑ Finish Fri 13 Aug 2027" (square right edge); ghost for 40 min: 2 px dashed muted at 0.7 with an outlined flag "At 40 min a day: Fri 9 Apr 2027" in the bottom band, flipped to end-aligned when it would overflow.
- Weeks you get back (New, UX-7): when the budget beats 20 min Mon to Fri, the span between the new finish and the baseline finish gets a quiet hatch (primary at 12%, 1 px every 8 px) drawn under the bars, and a caption in the bottom band, end-aligned to the zone: "**18 weeks** sooner than 20 min, Mon to Fri", falling back to "**12 weeks** sooner", or omitted if it would meet the ghost flag.
- Done step: no bar; "✓ Done early, today" in target-ink at the row start.
- Legend under the chart: study time, time saved, partial, weeks you get back (only when shown); note "Columns are weeks, labelled with their Monday. Holidays count as study days; a missed day moves the dates."
- States: hover/focus a bar lights its step everywhere (3.11) and opens the tip; active (pinned) adds a 2 px ring offset 2 (primary, or partial-edge for partial). Dimmed: 0.8. Loading: none (server render is immediate; the bars reflow). Empty (no steps): the plot area shows "No steps yet. Add a goal on Gap analysis." with a link. Error: n/a (pure data).
- Keyboard: the plot is one tab stop (`role="group"`, label "Schedule: 36 weeks from Mon 7 Dec 2026, one span per step. Arrow keys move between spans."); arrows, Home and End move between bars; Enter or Space pins; Esc clears. Each bar's `aria-label` is the full sentence (name, step, levels, hours, sessions, dates, saving, "Today's session is session 1"). `aria-pressed` reflects the pin.
- Geometry source: `Switchback.Planning.Schedule` gives day offsets; the component renders percentage positions. Fit decisions run on the server against a reference plot width of 728 px (the plot at a 1280 px window) with a per-character width estimate (12 px Geist: 6.6 px average); whatever fits there fits wider. Under 728 px labels clip rather than overflow.

### 3.9 Graph map (hero on Gap analysis, compact on Learning path; ported)

- Zones: "What you know" (left, ~62% of the width) and "What the goal needs" (right), zone titles 12/600 ink at the top corners, a dotted divider (line-graph, `1 5`, round caps).
- Left: family boxes (stroke line-graph 1, radius family), stacked with 12 px gaps, each with a category tab node (24 high, surface fill, line-graph stroke, 11/600 ink-2) straddling its top-left edge. The home-stack family is the first box and holds the taxonomy tree laid out by depth in columns, rows about 38 px apart, with smooth horizontal-tangent edges (line-graph 1 px). Families are ordered by the first route stop they transfer to; at-target goal skills sit in their family with a tick (green tint, target stroke).
- Right: the goal's steps in one straight column, centred on a fixed x, in route order, pitch about 60 px (compact) or 72 px (hero). A stop aligns with the row of the known skill that transfers to it when that keeps route order, which keeps transfer links near-horizontal. Route: a 7 px primary-soft line through the stop centres, drawn behind them.
- Node: height 28 (category 24), radius 8 (6), padding 8; optional badge (8.5 r circle: white with a primary number for missing; amber with ink number and partial-edge ring for partial) or a tick (target, done); name 12/500; level text 11/600 right-aligned ("4", or "0 → 3"). Width from the text estimate in Layout (no client measurement).

| State | Fill / stroke | Text | Non-colour signal |
|---|---|---|---|
| Known | white / known 1.2 | ink, level muted | plain outline |
| At target | target-tint / target | level target-ink | tick at the start |
| Partial | partial-tint / partial-edge 1.6 | level partial-ink | numbered amber badge, thicker edge |
| Missing | primary / primary | white, level primary-on-lvl | solid fill, numbered white badge |
| Done | target-tint / target | target-ink | tick, no number |

- Edges: transfer = straight dashed (5 4) transfer 1.6 with arrowhead and a 34x18 pill (white, transfer stroke, "20%" 11/600) at the midpoint; hard prerequisite = ink 1.6 with arrowhead, straight down when adjacent in route order (x = stop centre − 22), otherwise a right-hand bracket 10 px outside the widest node it spans, +8 px per extra bracket, corners 6 px (this is the tightened Elixir → OTP arrow); taxonomy and family links line-graph 1.
- States: hover stroke 2.2; active stroke 2.6; related (`.on`) gets a 1.5 primary ring 3 px out; focus a 2 px ink ring 6 px out (distinct from the related ring). Dimmed: nodes and pills 0.8, edges and route 0.35, only inside the map (never the legend). Empty: "Add a goal to see what it needs." in the right zone. Loading: none.
- Keyboard: one tab stop for the whole map; arrows, Home, End move between nodes in reading order; Enter or Space pins; Esc clears. Each node `role="button"` with label "Phoenix. Missing · step 2 of 6. Level 0 to 3. 14 h, 42 sessions, ... 9 h saved by Express.js."; category nodes `aria-hidden`.
- Legend under the map: one sample node per state built with the same node function, then route, hard prerequisite, transfer.
- Untrusted strings (skill names, custom skills) only through HEEx interpolation.

### 3.10 Step card (ported; UX-25)

- Markup: `<ol>` of `<li tabindex>` labelled by its `h3` ("Step 2: Phoenix level 0 → 3"). Grid `28px 1fr`. Badge 26 px (as the label column). Title 16/600 with level in 12 muted; move up/down buttons on the right. Meta: "**2 Apr → 31 May** · **14 h** · **42** sessions". Math: "23 h base − 9 h, you know Express.js at level 3 = 14 h" (saving in transfer 600, total in ink 600). Why: prose, max 62ch. Chips row.
- Rule check (inline under the card, `role="alert"`): coach mark + "Same rule as the AI coach" (12/600 muted) + the refusal or push-back in the coach's words; hard: OK; recommended: "Move anyway" and quiet "Keep the order". Esc dismisses.
- States: hover/focus = surface background and lights the step everywhere; related = surface; active = primary-tint; dimmed = badge and chips at 0.8 (text stays full); disabled move = first/last position; loading = the moved card keeps focus and the list reflows (FLIP on bars only); done = target badge with tick, meta "Done early · marked today", no math.
- Keyboard: one tab stop for the list; Up/Down move; Enter or Space pins; Alt+Up/Down moves the step; Esc clears the pin or the rule box. The shortcut hint becomes visible on `focus-within` (New, UX-25).
- After a move: status line above the list ("Saved as version 3. Moved Docker to step 4." with Undo), announced politely.

### 3.11 Connected views (ported; UX-9)

One shared active step: pointing at, focusing or pinning a step card, schedule bar or map node lights all three, plus the known skills that shorten it and its hard prerequisites; everything else dims (0.8 text-bearing, 0.35 lines). Hover waits `--hover-intent` and leaves after `--leave-grace`. Pin persists in the URL (`?step=2` via `push_patch`) so a pinned view can be shared and reloaded. The graph section is sticky while the steps scroll past.

### 3.12 Detail tip (ported)

Single tip, ink background, white, width 248, padding `11px 13px`, radius panel, `shadow-pop`, `--z-tip`. Title 13.5/600, state line in tip-em, body tip-text, hint "Click to pin. Esc to close." in tip-small. Opens below the target (above when it would not fit), stays while hovered, Esc closes. `aria-hidden`: the same sentence is the target's accessible name.

### 3.13 Chips and source tags (ported; UX-31)

22 px pill, 12/550, ink-2 on white with inset line-strong ring, 12 px icon in muted. Variants: prerequisite "→ Needs Elixir first" (icon ink); moved "⇅ Moved by the AI coach" / "Moved by you"; done "✓ Done early" (target-tint, target-ink); added (New) "＋ Added: needed for Phoenix"; source tags (New, UX-31): "GitHub", "CV", "Your answer", "AI coach", "By hand" with their own icons. Amber never appears on a chip. Chips are static text (no states).

### 3.14 Legend (ported)

Row of samples with 7 px gap, 12 muted text, 8x18 px between items. Samples are drawn with the real component (node function, bar swatches 16x10 radius hair). Never dimmed.

### 3.15 Popovers: history and account (ported; UX-28)

Native `popover`, anchored to its button, 320 wide (account 280), padding 6, line-strong border, radius panel, `shadow-pop`, `--z-pop`. History: "Path history" caption; one row per version, newest first: "**v2 · current**", the note and who ("Docker moved to step 5, GraphQL to step 6. By the AI coach."), a small "Restore" on older rows. Restoring saves a new version (never destructive). Esc closes and returns focus.

### 3.16 Have-against-need chart (Gap analysis, below the map; New, UX-12)

- It is the gap list: one row per goal skill, grouped Missing, Partial, Already there. Row: state badge (shape as in the map), name 13/550, a 0 to 5 level track (five 16x8 cells, radius hair): held cells ink-2 filled, needed-but-missing cells outlined primary (partial: outlined partial-edge), cells above target empty line; target marked by a 2 px ink tick after its cell; then the hours and the skip-credit reason in muted ("Skip about 40%: you know Express.js at level 3"); a remove icon button.
- Auto-added prerequisite rows carry the "Added: needed for Phoenix" chip. Already-there rows show "Skipped · 12 h you don't spend".
- Add: a search combobox ("Add a skill") over the graph; its last option is "Add "Absinthe" as a custom skill", which opens an inline form (category, base hours, prerequisites).
- States: hover/focus lights the node in the map (UX-13); remove is immediate with an inline "Removed Docker. Undo" line (UX-14); loading: the row keeps its place with a spinner on the button; error: inline danger line; empty: "No goal skills yet. Set a goal, or add a skill." Non-colour: filled vs outlined cells, target tick, badges.
- ARIA: a `<table>` with caption "Have against need, per goal skill"; the cells are `aria-hidden`, and a text cell says "level 1 of target 3".

### 3.17 Done-against-planned chart (Progress check hero, under the Today card; New, UX-24)

- One row per step, sessions as the unit, one shared scale: planned sessions as an outlined track (line-strong 1 px, radius bar, height 14); done sessions as a primary fill (amber for partial, with ink text outside); for the current step a 2 px ink tick at "planned by today"; sessions missed since then as a hatch between the fill end and the tick. Right text: "**12** of 42 sessions" and, when behind, "2 behind". Done steps: full target fill with a tick and "done".
- Non-colour: fill vs outline vs hatch, tick, text counts.
- Empty: "No sessions yet. Today's is above." Loading: none. ARIA: table with caption "Done against planned"; numbers in text.

### 3.18 Banners: path changed, since your last visit, missed day (ported; UX-21, UX-22, UX-23)

- Shape: grid icon / text / actions, padding `14px 16px`, line-strong border, radius card, surface fill. Title 14/600, body 13 ink-2.
- Path changed (diff): "Your path changed"; "Version 3, saved by the AI coach. Phoenix starts Fri 2 Apr instead of Mon 3 May. The finish stays Fri 13 Aug 2027."; diff line "Kept **4** · Added **none** · Removed **none** · Moved **Docker to step 5, GraphQL to step 6**", then the why. Actions: "Restore v2" and quiet "Dismiss" (dismissal remembered per version).
- Since your last visit (coming back): "Since Thursday" ; "2 sessions missed (Thu, Fri). Nothing is lost: the finish moved 2 study days, to Tue 17 Aug 2027." When the path also changed, the diff joins the same banner as a second line (UX-22). One banner, never two.
- Missed day alone: same wording, action "OK". No red, no streak language.
- `role="status"` on arrival; actions are real buttons; the icon is decorative. Affected steps and bars show their chip ("Moved", "Added").

### 3.19 Notices and status line (ported)

- Notice: grid icon / text, padding `12px 14px`, surface, line border, radius panel, 13 px; bold first sentence, ink-2 second. Used in the coach and for page-level info.
- Status line (after an edit): surface, radius btn-lg, padding `8px 12px`, 13 px, target tick icon, text, quiet small Undo. `role="status"`.

### 3.20 Flash (New, UX-35)

Phoenix flash restyled as a notice in the top right under the top bar (`--z-pop`): white, line-strong border, radius panel, `shadow-pop`, icon + text + close button. Info icon ink-2; error icon and title in danger. Never auto-dismisses. `role="alert"` for errors, `status` for info.

### 3.21 Form fields (New, UX-34)

Input and textarea: 36 px (textarea auto), radius btn, line-strong border, ink text, placeholder muted, focus border ink-2 with `shadow-input-focus`. Label above (12 muted), help text below (12 muted). Error: danger text with an icon under the field, `aria-invalid` and `aria-describedby`; the border turns ink-2 at 1.5 px (shape, not colour alone). Disabled: surface fill, line border.

### 3.22 Level meter and level control (New, UX-16, UX-17)

Five 16x8 cells (radius hair, gap 2): filled ink-2 vs line. Inferred, unconfirmed levels use dashed outlines on the filled cells plus an "Inferred" tag; confirmed are solid. As a control it is a `radiogroup` labelled "Elixir level", arrows change it, the value is spoken as "level 3 of 5, expert" style names from the level table.

### 3.23 Coach panel (ported; UX-18, UX-19, UX-20)

- Head: coach mark (24 px plum square, white switchback glyph) + "AI coach" 15/600; status pill on the right; Close on drawer widths.
- Status pill (text always present): "AI on" (target-ink, filled green dot with soft halo); "Working" (ink-2, pulsing primary dot); "Retrying" (ink-2, pulsing dot, New); "AI off" (muted, hollow ring); "Key rejected" / "Stopped" (muted, hollow ring, New). Non-colour: filled vs pulsing vs hollow, and the word.
- Log: `role="log"`, polite. Your messages: right-aligned bubble (surface, line border, radius `12 12 3 12`, max 88%). Coach messages: "AI coach" label, prose max 38ch.
- Action lines: a bordered list (line, radius panel), each line 13 px with a 16 px circled tick in target: "Moved Docker to step 5"; the last line "Saved as path version 2" with quiet Undo. Running line: grey ring with a spinning arc, "Setting 30 minutes a day…". Not done (New, UX-19): hollow circle with a dash, muted text "Not done: set 30 minutes a day".
- Reply buttons (New, UX-18): under the question, a `role="group"` labelled by the question; up to four default buttons at 32 px, the coach's suggested answer first; after a choice they collapse into "✓ You chose **Do that**". Disabled while a run is going.
- Compose: textarea in a bordered box (radius card), focus-within ring; Send (primary square). While running: textarea disabled with placeholder "Wait for the AI coach, or stop it", Send replaced by "■ Stop" (default button), hint "One run at a time. Stop cancels it and keeps nothing half-done." AI off: textarea disabled, placeholder "The AI coach is off. Everything else on this page works."
- Empty (new conversation): one coach message suited to the page, for example on Start "Paste a CV or a job ad here, or use the doors on the left." No avatar, no mascot.

### 3.24 Coach failure states (design 5.7, artboard 8; UX-19, UX-20)

Each is a notice in the log with icon, bold first sentence, plain second sentence, and at most one action; the status pill and compose box change as listed. After any failure a short "Done before this / Not done" action list follows when the run had acted.

| Failure | Notice (bold, then plain) | Action | Pill / compose |
|---|---|---|---|
| No key | "AI coach is off: ANTHROPIC_API_KEY is not set. Everything else works." / "Everything the coach does, you can do on this page: ..." | none | AI off / disabled |
| Key rejected (401, 403) | "The API key was rejected." / "Nothing was changed. The coach stays off until you try again." | Try again | Key rejected / disabled |
| Bad request (400, 404 model, 413) | "The request was refused: [what is wrong, e.g. unknown model in COACH_MODEL]." / "Nothing was changed." | none | AI on / enabled |
| Rate limit (429) | "Retrying (2 of 3)" / "The API is busy. Nothing has changed yet." | Stop | Retrying / Stop |
| Server error (500 to 529) | "Retrying (2 of 3)", then "The API did not answer after 3 tries." / "Nothing was changed." | Try again | Retrying, then AI on |
| Timeout | "Timed out after one retry." / "Nothing was changed." | Try again | AI on |
| Malformed reply | "The coach's reply could not be read, so nothing was run." | Try again | AI on |
| Refusal or truncated | "The coach could not finish that request. Nothing was run from it." | none | AI on |
| Loop cap or deadline | "Stopped: this took too long." / done and not-done list | none | AI on |
| Crash | "Coach stopped unexpectedly. Your data is safe." | Try again | AI on |
| Stop pressed (paused) | "Stopped. Nothing was changed: still 20 minutes a day." | none | AI on / enabled, focus to the textarea |
| GitHub unreachable or limited | "GitHub did not answer (rate limited until 14:05). You can add skills by hand." | Try again | unchanged |

Icons: info circle (off, refused), circular arrow (retrying), exclamation in a circle (rejected, crash). Never red fills; danger colour only on the icon of rejected and crash.

### 3.25 Empty and loading states (UX-33, UX-36)

- Empty: one sentence saying what is missing and one button or link to the action that fills it, in the place the content would be. Examples: Gap analysis without a goal: "No goal yet. Set one to see what you need." [Set a goal]; Learning path without gap: "Nothing to learn yet: you already meet the goal." ; Progress check before a path: "Your first session appears here once you have a path." [Open Learning path].
- Loading: no page spinners and no skeletons for server-rendered views. Buttons show their own spinner (`phx-click-loading`). The GitHub import is the only progressive load (3.26). Async assigns show a single muted line "Loading your path…" in place.

### 3.26 Import progress (Skill profile; New, UX-15)

One line "Reading 7 of 10 repos" with a thin progress bar (line track, ink-2 fill, 4 px, radius full) and a repo list that fills in: repo name, language, a tick, or "skipped: timed out". Rows fade in over `--dur-base` (none with reduced motion). A polite live region announces only the summary ("Read 10 repos, 14 skills found, 1 skipped").

## 4. Screens: one hero each (design 5.8)

| Screen | Page heading (h1) | Hero graphic and its data | Also on the page |
|---|---|---|---|
| Start | "Where are you starting from?" | None (not a stage). The focal point is the GitHub door (UX-10). | Two secondary doors; limits line; coach invites a paste |
| Skill profile | Skill profile | Skills by family with level meters, years, last used, evidence and source tags, from the profile skills; import progress while it runs (UX-15, UX-16) | Home stack line; Confirm all; coach interview with reply buttons |
| Goal | Goal | Goal skills list with target level meters, "in the graph" or "new custom skill", and the distance meter (UX-11) | Coach panel with the pasted job ad |
| Gap analysis | Gap analysis | The large graph map (Planning.Layout, hero pitch) | Have-against-need list below it, never beside (UX-12) |
| Learning path | Learning path | Schedule chart (Planning.Schedule) | Finish summary; steps and the compact map below, side by side as in the reference (the map is not a hero there) |
| Progress check | Progress check | Today's session, enlarged, with the done-against-planned chart directly under it (UX-24) | Next step; completion line |
| Path changed | (state of Learning path and Progress check) | The diff banner; changed items carry chips | |
| When the AI fails | (state of every page) | The workspace unchanged; the coach in its failure state | |
| Extensions | (in place) | History popover, calendar button under the finish, coach metrics in LiveDashboard (dev) | |
| Coming back | Progress check | As Progress check, with the since-your-last-visit banner on top | Resume link in the account menu |
