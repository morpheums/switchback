---
name: Switchback
description: Learning paths for engineers, drawn as a transit line.
colors:
  shell: "oklch(0.238 0.006 256)"
  shell-hover: "oklch(0.30 0.006 258)"
  on-shell: "oklch(1 0 0)"
  on-shell-muted: "oklch(0.80 0.006 260)"
  ground: "oklch(0.961 0.003 265)"
  page: "oklch(1 0 0)"
  sunken: "oklch(0.975 0.002 258)"
  coach: "oklch(0.930 0.004 258)"
  coach-line: "oklch(0.86 0.006 256)"
  coach-you: "oklch(0.875 0.006 256)"
  ink: "oklch(0.212 0.006 256)"
  ink-2: "oklch(0.377 0.006 256)"
  muted: "oklch(0.468 0.006 256)"
  line: "oklch(0.933 0.004 258)"
  line-strong: "oklch(0.878 0.006 254)"
  line-graph: "oklch(0.70 0.006 256)"
  line-control: "oklch(0.60 0.006 256)"
  signal: "oklch(0.555 0.215 27)"
  signal-press: "oklch(0.49 0.19 27)"
  family-language: "oklch(0.485 0.161 260)"
  family-framework: "oklch(0.521 0.106 165)"
  family-tool: "oklch(0.49 0.171 307)"
  family-practice: "oklch(0.50 0.11 118)"
  family-platform: "oklch(0.42 0.006 256)"
  primary: "oklch(0.30 0.006 258)"
  primary-hover: "oklch(0.238 0.006 256)"
  primary-tint: "oklch(0.945 0.004 258)"
  primary-soft: "oklch(0.878 0.006 254)"
  ribbon: "oklch(0.66 0.006 256)"
  partial: "oklch(0.80 0.13 75)"
  partial-tint: "oklch(0.973 0.026 82)"
  partial-edge: "oklch(0.645 0.137 69)"
  partial-ink: "oklch(0.494 0.109 67)"
  transfer: "oklch(0.50 0.09 205)"
  transfer-tint: "oklch(0.965 0.02 205)"
  transfer-2: "oklch(0.63 0.08 205)"
  transfer-3: "oklch(0.82 0.05 205)"
  danger: "oklch(0.45 0.16 25)"
  distance-close: "oklch(0.50 0.12 150)"
  distance-medium: "oklch(0.53 0.11 62)"
  distance-far: "oklch(0.52 0.18 27)"
  distance-close-on-dark: "oklch(0.80 0.15 150)"
  distance-medium-on-dark: "oklch(0.85 0.13 82)"
  distance-far-on-dark: "oklch(0.73 0.16 27)"
typography:
  page:
    fontFamily: "Source Sans 3, ui-sans-serif, system-ui, sans-serif"
    fontSize: "28px"
    fontWeight: 650
    lineHeight: 1.1
    letterSpacing: "-0.015em"
  lead:
    fontFamily: "Source Sans 3, ui-sans-serif, system-ui, sans-serif"
    fontSize: "17px"
    fontWeight: 400
    lineHeight: 1.45
    letterSpacing: "-0.01em"
  title:
    fontFamily: "Source Sans 3, ui-sans-serif, system-ui, sans-serif"
    fontSize: "17px"
    fontWeight: 600
    letterSpacing: "-0.005em"
  base:
    fontFamily: "Source Sans 3, ui-sans-serif, system-ui, sans-serif"
    fontSize: "15px"
    fontWeight: 400
    lineHeight: 1.45
    fontFeature: "tnum, lnum"
  small:
    fontFamily: "Source Sans 3, ui-sans-serif, system-ui, sans-serif"
    fontSize: "14px"
    fontWeight: 550
  caption:
    fontFamily: "Source Sans 3, ui-sans-serif, system-ui, sans-serif"
    fontSize: "13px"
    fontWeight: 400
  tick:
    fontFamily: "Source Sans 3, ui-sans-serif, system-ui, sans-serif"
    fontSize: "12px"
    fontWeight: 650
rounded:
  xs: "4px"
  sm: "6px"
  md: "8px"
  frame: "10px"
  lg: "12px"
  full: "999px"
spacing:
  pad: "32px"
  pad-narrow: "18px"
  shell-h: "56px"
  coach-w: "360px"
  coach-w-1366: "336px"
  rail-w: "52px"
  frame-max: "1600px"
components:
  button-go:
    backgroundColor: "{colors.signal}"
    textColor: "{colors.page}"
    rounded: "{rounded.md}"
    height: "40px"
    padding: "0 16px"
  button-go-hover:
    backgroundColor: "{colors.signal-press}"
  button-solid:
    backgroundColor: "{colors.shell}"
    textColor: "{colors.page}"
    rounded: "{rounded.md}"
    height: "44px"
    padding: "0 20px"
  button-solid-hover:
    backgroundColor: "{colors.shell-hover}"
  button-default:
    backgroundColor: "{colors.ink-2}"
    textColor: "{colors.page}"
    rounded: "{rounded.md}"
    height: "40px"
    padding: "0 16px"
  button-default-hover:
    backgroundColor: "{colors.primary}"
  button-outline:
    backgroundColor: "{colors.page}"
    textColor: "{colors.ink}"
    rounded: "{rounded.md}"
    height: "40px"
    padding: "0 16px"
  button-outline-hover:
    backgroundColor: "{colors.primary-tint}"
  button-small:
    backgroundColor: "{colors.page}"
    textColor: "{colors.ink}"
    rounded: "{rounded.md}"
    height: "26px"
    padding: "0 9px"
  button-small-filled:
    backgroundColor: "{colors.ink-2}"
    textColor: "{colors.page}"
    rounded: "{rounded.md}"
    height: "26px"
    padding: "0 9px"
  card:
    backgroundColor: "{colors.page}"
    rounded: "{rounded.lg}"
  shell-bar:
    backgroundColor: "{colors.shell}"
    textColor: "{colors.on-shell}"
    height: "{spacing.shell-h}"
  coach-panel:
    backgroundColor: "{colors.coach}"
    textColor: "{colors.ink}"
    width: "{spacing.coach-w}"
  estimate-chip:
    backgroundColor: "{colors.partial-tint}"
    textColor: "{colors.partial-ink}"
    rounded: "5px"
    height: "22px"
    padding: "0 8px"
  toast:
    backgroundColor: "{colors.shell}"
    textColor: "{colors.on-shell}"
    rounded: "{rounded.frame}"
---

# Design System: Switchback

**Source.** The Transit line, chosen by the owner on 2026-12-07. It comes from the direction contract (`.impeccable/surfaces/lib-switchback-web.md`) and the owner-approved screen mockups (`.impeccable/mocks/screens/`, with `transit-line.html` and its shots), and is written from the built app on 2026-12-08: the tokens in `assets/css/app.css` and the components in `lib/switchback_web/components/`. Where an older line and the code disagree, the code wins.

- Light theme only (`color-scheme: light`).
- No daisyUI, no `@apply`. Tailwind 4 utilities on `@theme` tokens, plus plain rules in `app.css` for the shell grid, the level control, the route line, the open frames and Start.
- The book-look files in `docs/design/` (learning-path, screens, states) are superseded history; `docs/design/README.md` explains them. Their plum, Geist, cover band and endpaper are gone.

## Overview

**Creative North Star: "The Transit Line"**

The route to a new stack is drawn as a rail line: each skill a station, everything you already know an interchange that saves time, the finish date an arrival. The system refuses the category's one-hue course dashboard with progress rings and tinted cards.

The own world: an anthracite shell bar; a true-grey ground; white cards with a soft offset elevation; one line colour per skill family (blue, green, violet, olive, graphite) carrying meters, family badges and path lines; signal red only for "you are here" and the stage's one primary action; amber for estimate and part-way; teal for time saved; Source Sans 3 with tabular figures.

The first viewport, on every stage: the anthracite top bar with the wordmark, five stage tabs (a red disc and a red underline on the current one) and the goal chip at right; the work area on grey with the stage heading, one red primary action and a white card holding the table; the coach column at right on its own grey.

The signature: levels are five-stop lines in the family colour; on Learning path the route is one vertical line with a station per step and interchanges where a known skill shortens the step, ending in an arrival terminus.

**Key Characteristics:**
- Four surfaces read apart before any text: anthracite shell, grey ground, white cards, grey coach.
- Colour carries meaning, never decoration; every state also has a shape, fill or word.
- Dense, aligned tables; detail opens one row at a time inside a single outlined frame.
- One red action per stage screen.

### Clean and readable (owner's rule)

The owner, on the route rows: "This design is the way, love it, this is what I meant when I said clean and readable." Every screen follows these rules (UX-56). Each line ends with the test a reviewer applies.

1. **Fixed grids.** Lists are tables or one shared grid: equal row heights, columns aligned. Test: a ruler down any column edge touches the same edge in every row.
2. **Figures right-aligned,** Source Sans 3 tabular figures (`tabular-nums lining-nums` on body, tables and inputs), with the unit in the cell or the column head, written the same way everywhere ("14 h", "2 → 4"). Test: the ones digits line up.
3. **No drawn lines between items.** Relationships are inline badges, chips or small bars inside a row. Two owner-approved exceptions: Path's route line, stations on one line in the family colours, and Start's "How it goes", a short neutral grey line of five stations. Charts keep their axes. Test: outside those two, no line or arrow starts on one item and ends on another.
4. **One primary action:** one signal-red `go` button, in each stage's continue field. Start has nothing to continue yet and offers three equal ways in, so it has no single primary: each option card holds one anthracite `solid` button. Test: one red button on a stage screen; on Start, three identical anthracite buttons, one per card, and no red.
5. **Detail on request:** folded rows, counts with "Show them", hover, focus or pin. Test: no row is taller than its neighbours until someone asks.
6. **Legends inline above** what they explain, never floating beside it. Test: the key sits in the card head, or in the column head.
7. **States by shape and fill as well as colour.** Test: in greyscale, every state still reads.
8. **Every number agrees** with the others on the screen, and totals add up. Test: sum the column and compare it with the lede.
9. **No boxes around secondary matter.** It sits on the grey `ground`; the hero is a white card. Test: one hero card per screen (on Start, the three option cards, which together are its hero; on Gap, the hours summary and the route table; on Path, the route and the schedule), plus popovers and state notices.
10. **Text left-aligned and short;** one line where one line will do. Test: no data cell wraps at 1440 px or 1920 px (the same layout at 2560 px, with gutters).

## Colors

A neutral, slightly cool grey world in which every hue has one job.

### Primary
- **Signal Red** (`signal`; pressed `signal-press`): the one primary `go` button of a stage, the current stage tab's disc and underline, and Path's "you are here" station. Nothing else.

### Secondary: the family lines
- **Language Blue** (`family-language`), **Framework Green** (`family-framework`), **Tool Violet** (`family-tool`), **Practice Olive** (`family-practice`), **Platform Graphite** (`family-platform`): skill families only. They draw level lines, stations, route segments, family badges, the open editor's level track and the toast's row wash. The caret and the selection tint borrow Language Blue.

### Tertiary
- **Estimate Amber** (`partial`, `partial-tint`, `partial-edge`, `partial-ink`): an unconfirmed estimate and a part-way skill. The dashed Estimate chip is tint fill, edge border and ink text. Amber fill never carries text itself; `partial-edge` carries the 3:1 for amber shapes.
- **Transfer Teal** (`transfer`, `transfer-tint`, `transfer-2`, `transfer-3`): hours saved by what you know. The three steps fill Gap's hours bar (at level, part-way, carries over); `transfer` is the "saved N h" text and the lit helper ring.
- **Danger** (`danger`): the outline of the one destructive button (Start over), a field error and its 2 px border, an action failure, the error summary's border, the folded rail's failure dot, and the icon of a rejected key or a crash. Never a fill, never a toast.
- **Distance** (`distance-close`, `distance-medium`, `distance-far`; on the shell `distance-close-on-dark`, `distance-medium-on-dark`, `distance-far-on-dark`): the distance badge only, as a traffic light: green Close, amber Medium, red Far. They sit near Framework Green, Estimate Amber and Signal red in hue, an overlap the owner accepted on 2026-12-08, but they are their own tokens: the badge never borrows `family-framework`, `partial` or `signal`, so each of those keeps one meaning. The word and the bars carry the distance too.

### Neutral
- **Anthracite Shell** (`shell`, `shell-hover`, `on-shell`, `on-shell-muted`): the top bar, the toast, the open-row frame outline, Start's `solid` buttons.
- **Grey Ground** (`ground`): the work area behind everything. **Page White** (`page`): cards. **Sunken** (`sunken`): wells, the budget drawer, hovered step rows.
- **Coach Grey** (`coach`, `coach-line`, `coach-you`): the coach column, its border, and the learner's own bubbles.
- **Ink** (`ink`, `ink-2`, `muted`): text, from figures and names down to meta.
- **Lines** (`line`, `line-strong`, `line-graph`): row rules, card and button borders, and graphic strokes (empty stops, dimmed rings, scrollbars).
- **Field edge** (`line-control`): the border of every text field (read-only link and command fields included), select and the coach's ask field, at 3:1 or more against white and the coach grey (WCAG 1.4.11). Hover darkens it to `muted`, and focus to `ink` with the focus shadow. design_system_test guards it. It is also the edge of the coach's reply buttons.
- **Anthracite Primary** (`primary`, `primary-hover`, `primary-tint`, `primary-soft`): neutral emphasis despite the name. Lit rows take `primary-tint`, dimmed fills fall back to `primary-soft`, a lit station takes a `primary` ring.
- **Continue Grey** (`ribbon`): the small notched continue-here marker on a stage tab. Decoration only; screen-reader text says "continue here". On Progress check it is replaced by the white "Today" tag.

### Named Rules
**The One Red Rule.** Signal red appears only on the stage's one primary button, the current tab, and Path's "you are here". A second red thing on a screen is a bug. The one exception is the owner's: Progress check has two red buttons, Done for today (the session) and I've finished <skill> (the whole skill). Every other screen keeps one.

**The Family Line Rule.** Family colours belong to skill families. A line that is not a skill, such as Start's stages, is neutral grey.

**The Action Rule.** Anything you click is a button, whether it acts or goes somewhere. The default is anthracite, a step lighter and smaller than the solid (`ink-2` fill, white label, 40 px); a lesser answer beside a filled button takes `outline` (page fill, 1.5 px `ink` edge). Three sizes: 40 px for a page's actions (the continue field, in-body forms, questions that open in place), 26 px for tools inside a card (`small`, the outline, and `small-filled`, the anthracite), 44 px for Start's solid alone. Red keeps the only hue. In a row the lesser button sits on the left and the leader on the right, and source order matches. There is no underlined text. Only the skip links and the error-summary anchors stay links; the brand, the stage tabs and the goal chip are the shell's chrome. core_components_test guards it.

**The Colour-Plus Rule.** No state is colour alone: estimates are dashed and say Estimate, part-way stations are half filled, done is a check, interchanges take a second ring, dimmed rows keep a line-graph ring.

### Contrast

WCAG 2.x ratios, computed on 2026-12-08 from the `@theme` oklch values through OKLab to sRGB. Text needs 4.5:1, and graphics that carry meaning need 3:1.

| Pairing | Ratio | Use |
|---|---|---|
| `ink` on `page` | 17.6:1 | body text |
| `ink-2` on `page` | 10.1:1 | secondary text |
| `ink-2` on `coach` | 8.2:1 | coach text |
| `muted` on `page`, `sunken`, `ground`, `primary-tint`, `coach` | 6.9, 6.4, 6.1, 5.9, 5.6:1 | captions and help |
| `on-shell` on `shell` | 16.5:1 | the current tab |
| `on-shell-muted` on `shell` | 8.9:1 | the other tabs |
| white on `signal` | 5.3:1 | the primary button |
| white on `signal-press` | 6.9:1 | the pressed primary |
| white on `primary` | 13.6:1 | the anthracite button |
| white on `ink-2` | 10.1:1 | the default button's label, and the busy anthracite button |
| `ink-2` on `ground` | 9.0:1 | the default button's fill against the page ground |
| `ink` on `page`, `ground` | 17.6, 15.8:1 | the outline and small buttons' edge and label |
| `partial-ink` on `partial-tint` | 5.8:1 | Estimate chip text |
| `partial-ink` on `page` | 6.3:1 | estimate text |
| `transfer` on `page` | 5.7:1 | hours saved |
| `transfer` on `transfer-tint` | 5.2:1 | hours saved on a tint |
| `family-language` on `page` | 6.6:1 | family names |
| `family-framework` on `page` | 5.2:1 | family names |
| `family-tool` on `page` | 6.8:1 | family names |
| `family-practice` on `page` | 5.9:1 | family names |
| `family-platform` on `page` | 8.5:1 | family names |
| `danger` on `page` | 8.1:1 | error text and outlines |
| `distance-close` on `page` | 5.67:1 | Close badge word, edge and bars |
| `distance-medium` on `page` | 5.45:1 | Medium badge word, edge and bars |
| `distance-far` on `page` | 6.04:1 | Far badge word, edge and bars |
| `distance-close-on-dark` on `shell` | 9.36:1 | Close badge in the running head |
| `distance-medium-on-dark` on `shell` | 10.36:1 | Medium badge in the running head |
| `distance-far-on-dark` on `shell` | 6.46:1 | Far badge in the running head |
| `partial-edge` on `page` | 3.4:1 | the estimate outline, as a graphic |
| `line-control` on `page`, `sunken`, `coach` | 3.95, 3.67, 3.21:1 | text field edges |
| `line-control` on `page`, `ground`, `sunken`, `primary-tint`, `coach` | 3.95, 3.52, 3.67, 3.36, 3.21:1 | the coach's reply button edges |
| `line-graph` on `page` | **2.7:1** | unreached level stops and quiet rings |
| `partial` on `page` | 1.9:1 | amber fill, always with `partial-edge` or text |

`line-graph` falls below 3:1. The stops it draws never carry a level alone: the level is always written beside them ("2 · Beginner", "2 → 4"). Whether it should still reach 3:1 is open, for the Group 18 accessibility review.

Dimming in connected views is by colour, never opacity, and lowers contrast only on text and bar fills:
- names go to `ink-2`, and savings to `muted`;
- fills go to `primary-soft` with a `line-graph` ring; part-way fills go to `partial-tint`.

Route lines, stations and level lines keep their family colours.

## Typography

**Body Font:** Source Sans 3 (fallback `ui-sans-serif, system-ui, -apple-system, "Segoe UI", "Helvetica Neue", Arial, sans-serif`), one family for everything, self-hosted as two variable woff2 subsets (latin, latin-ext, weights 200 to 900, `font-display: swap`) in `priv/static/fonts/`, under the SIL Open Font License.

**Character:** a plain humanist sans that stays legible in dense tables; figures are always tabular and lining.

### Hierarchy
- **Page** (650, 28 px, 1.1, -0.015em): the stage `h1`, or Start's question.
- **Lead** (400, 17 px, 1.45, -0.01em, `ink-2`): the lede, the stage's conclusion in one or two sentences, max `66ch` (`max-w-[66ch]`). Only the key figures are bold in `ink`; saved hours are in `transfer`.
- **Title** (600, 17 px, -0.005em): card heads, step names, Start's card headings and stations.
- **Base** (400, 15 px, 1.45): body and table text.
- **Small** (14 px, label weight 550 or semibold 600): UI text, column heads, meta.
- **Caption** (13 px): sub lines, chips, keys.
- **Tick** (650, 12 px): station numbers, tab discs, the Today tag, axis ticks.

Weights in use: 400, 500, 550 (`label`), 600, 650 (`heavy`). Headings use `text-wrap: balance`, paragraphs `pretty`.

### Named Rules
**The No Kicker Rule.** No eyebrow or kicker text above headings; the stage tabs say where you are.

## Layout

- **Shell.** A 56 px (`--shell-h`) anthracite bar, sticky at the top: wordmark, the five stage tabs (Skill profile, Goal, Gap analysis, Learning path, Progress check, numbered 1 to 5), the goal chip, the account button. The tabs never shrink: the goal name in the chip truncates first. Below 1024 px the tabs move to a second row as a five-column grid, labelled Profile, Goal, Gap, Path and Progress.
- **Frame.** The work area sits on `ground` with a 32 px pad (18 px at 760 px and below) and a `--gutter` that centres a 1600 px frame on wide screens.
- **Coach column.** From Skill profile on, a full-height column at right: 360 px, 336 px at 1366 px and below, on `coach` with a `coach-line` left border. Switched off at full width it folds to a 52 px rail. Below 1180 px it becomes a drawer opened from the bar (`shadow-pop`, at most 380 px). Start has no coach.
- **Chapter head.** The bare h1 at left, the continue field at right (max 460 px), both top-aligned; below 900 px they stack.
- **Breakpoints in use.** 1366 px (coach width), 1180 px (coach becomes a drawer), 1024 px (tabs wrap), 960 px (Start's cards stack), 900 px (chapter head and continue field stack; Gap's route rows stack at a 900 px container width), 760 px (pad, Path's steps stack at a 760 px container, the profile table and level control stack, continue actions go full width at 44 px, Start's line turns vertical), 560 px (Progress's facts stack).
- **Rhythm.** Card heads 20 px side padding; rows 48 px on Skill profile, 64 px on Path; Start's cards 18/20 px padding with a 20 px gap.

### Named Rules
**The Title Line Rule.** Nothing sits above the h1, and it starts at the same top on every stage page at a given width. The continue field aligns to the top. App-wide bars such as connection lost move every title equally.

**The Bare Head Rule.** A stage page's head holds the h1 on the left and the continue field on the right, nothing else: no lede, no second paragraph, no inline link, and no meta or hint line. The continue field holds one status line and one row of buttons. Empty states follow the rule, since the status line says what to do. Every fact a head used to carry lives in the first card that shows it: the home stack in Your skills' head, the finish line in Your route's head, the estimates row at the foot of Gap's hero, and the week in Progress's This week card. Done for today keeps `aria-keyshortcuts="Control+Enter"`. With the Title Line Rule: nothing above the h1 and nothing under it. Start is not a stage page and keeps its one sentence. design_system_test guards it on all five pages.

**The Card-Head Rule.** A card head is one line, about 54 px: the h2, its count and key, and its tools. Card-head tools are 26 px: `small` where the tool was outline and `small-filled` where it was anthracite. Shrinking never changes a colour. Nothing hangs under a card head's tools: a help line is `sr-only` and stays the button's `aria-describedby`.

## Elevation & Depth

A hybrid: tonal layering (ground, page, sunken, coach) does most of the work, and soft offset shadows lift white things off the grey.

### Shadow Vocabulary
- **Card** (`--shadow-card`): every white card on the ground.
- **Lift** (`--shadow-lift`): the open row's frame on Skill profile and the open step on Path.
- **Signal** (`--shadow-signal`): the red `go` button only.
- **Pop** (`--shadow-pop`): popovers, the Start over dialog, the coach drawer.
- **Msg** (`--shadow-msg`): coach message bubbles.
- **Raised** (`--shadow-raised`): small raised controls with a hairline ring.
- **Bar** (`--shadow-bar`): under the shell bar.
- **Input focus** (`--shadow-input-focus`): a 3 px ink halo on focused inputs.

### Named Rules
**The Soft Offset Rule.** Shadows are soft and offset downward with a negative spread; no hard offset shadows.

## Shapes

Gently rounded rectangles: controls 8 px (`md`), cards 12 px (`lg`), open frames 10 px, chips 5 px, tab discs and stations full circles. Hairline borders in `line-strong` on cards, a `line-control` edge on text fields and default and small buttons; `line` between rows. The open row or step is one 1.5 px `shell` outline with `shadow-lift`. Lines are 3 px (Start) to 6 px (Path's route) with rounded caps.

## Components

### Shell and stage tabs (`layouts.ex`)
- Each tab: a 22 px disc and the label. Current: `signal` disc with its number, semibold `on-shell` label, a 3 px `signal` underline, `aria-current="page"`. Done: a check in an `on-shell/14` disc and ", done" in screen-reader text. Ahead: a `line-graph` ring with the number, `on-shell-muted` label. Before any skills exist the tabs are plain text with the reason in screen-reader text.
- Goal is the second tab, between Skill profile and Gap analysis, and is current on /goal. It is ticked once a goal is set. Before a path exists the continue marker is on Goal without a goal, else on Gap analysis (Learning path while on Gap); once a path exists it is on Progress check.
- Goal chip: one 34 px button at the bar's right, radius `md`, a 1.5 px `on-shell/38` edge and a transparent fill (hover `on-shell/8`, focus ring `on-shell`). It holds a muted "Goal", the name in semibold (it truncates first), the distance badge and `hero-chevron-right-micro`, and opens /goal (`#change-goal`). With no goal it reads "No goal yet · Set a goal" (`#set-goal`). On /goal it shows the same goal without the link or the chevron; it is never the current marker, which is the Goal tab's.
- Continue marker: the grey notched marker at a tab's top right; on Progress check a white "Today" tag instead.
- Focus: the ring turns `on-shell`, inset 4 px.

### Chapter head (`core_components.ex` `chapter/1`)
- `#chapter` holds the bare `h1` and the continue field (the Bare Head Rule). Its `.Chapter` hook fades the head and the hero from 0.6 to 1 in 180 ms on arrival from another stage, never on the first page load and never under reduced motion.

### Continue field (`continue_field/1`)
- One status line ("Next: set your goal", semibold `ink-2`) above one row of buttons, right-aligned; it has no meta and no hint. The primary `go` button goes last in its row, after any lesser button. Below 900 px it left-aligns; below 760 px the actions stack full width at 44 px. Titles in use: "Next: set your goal", "Next: see what you can skip", "Next: your learning path", "Next: choose a goal", and once a path exists "Today: <skill>, session N of M". The question once a step's sessions are used reads "Done with <skill>, or need more?".

### Cards and card head (`card/1`, `card_head/1`)
- White `page`, 1 px `line-strong`, radius `lg`, `shadow-card`. The head (the Card-Head Rule): the `h2` at title size with an optional muted count ("Your skills 10"), an inline fact or key, then 26 px tools pushed right.

### Buttons (`button/1`)
- **go:** 40 px, signal fill, white semibold text, `shadow-signal`; hover `signal-press`; press moves 1 px down. One per stage screen.
- **solid:** 44 px, min 172 px, `shell` fill, white text; hover `shell-hover` and 1 px up. Start's three cards. The profile editor's Apply is the same anthracite fill in the editor's own 40 px style.
- **default:** 40 px, `ink-2` fill and edge, white label at 600 (10.1:1); hover `primary`; expanded `shell`. Change goal, Copy command, Start over's Cancel. **outline:** 40 px, page fill, 1.5 px `ink` edge, ink label at 600; hover and expanded `primary-tint`. The lesser answer beside a filled leader: Need more time, Cancel, Keep my goal, Close, Remove, Check my levels with the coach, and Add to calendar (.ics) in the budget drawer. **small:** the outline at 26 px with caption text, a tool inside a card: Connect your coding agent, See the whole path, Confirm on Skill profile, Open Skill profile, Add your skills, the logged line's Undo, Show them, Restore, Dismiss, What the levels mean. **small-filled:** the default at 26 px, for card-head tools that were anthracite: Open in VS Code, Add a skill, Read GitHub, Confirm all N estimates, Check what I can skip, the Schedule card's toggle and History. **quiet:** the same as outline; it is kept as a name only. **icon:** 32 px square. **danger:** page fill with a danger edge and danger text.
- On Progress, I've finished <skill> is a `go` with `hero-flag`, at the right end of the skill line in Today's session; its question opens in its place in Today's session (see the session card) and takes focus on its title, and Cancel or Escape hands focus back to I've finished.
- `link_button/1` is an outline `button/1` with a `phx-click`; pass `variant="small"` inside a card. There is no underlined text (the Action Rule).
- Busy: a spinner shows, the width holds, `aria-busy="true"`, pointer events off. A busy button takes `aria-disabled="true"`, never native `disabled`, so it keeps focus. Busy solid: `ink-2` fill, white label and spinner (10.1:1), no shadow and no lift; the spinner and the word ("Reading…") carry the state, not the colour. Copy command is a default button, so it keeps the same `ink-2` fill while busy. Disabled: `not-allowed`; default, outline and small go to `sunken` with a `line-strong` edge, muted text and no shadow; solid goes to `sunken` with muted text.
- Focus: a 2 px `ink` ring, offset 2 px.

### Skill table and open editor (`profile_components.ex`, `skill_editor.ex`)
- `#skills-table`: family group rows (a filled family badge and "N skills"), then one 48 px row per skill: chevron, icon and name, source (icon plus "By hand" or "GitHub"), level line, Estimate chip and Confirm where unconfirmed, Years and Last used. The Years and Last used columns are hidden until a skill has data (`data-no-years`, `data-no-last-used`).
- Open: the row and its detail row read as one white container: one 1.5 px `shell` outline, radius 10, `shadow-lift`, drawn from the detail cell up over the row. The editor holds the level control (five real radios drawn as stops on the family line, each with a "4 Strong" pill; the chosen stop is a 24 px ring with a dot and a 2 px family-colour pill; hovering another previews its rubric line), Years, Last used (month and year selects), the suggestion ("0 years usually reads as 1 · Novice" with "Use 1 · Novice"), then Remove (outline), Cancel (outline) and Apply (`shell` fill, white text, the editor's own 40 px action style, not the `go` red: Apply commits a draft inside the table, it does not move the stage on). Nothing is saved before Apply; after Apply a toast offers Undo.
- Hover: rows take a near-white wash. Below 760 px rows stack and the frame becomes borders on the row and its detail.

### Level lines and stations (`level_line.ex`)
- `level_line/1`: a 96 px line of five stops in the family colour, solid up to the level held, then "4 · Strong". An estimate is dashed with hollow stops and adds the Estimate chip.
- `level_meter/1`: held and needed on one line: solid to what you have, dashed to what is left, the target an outlined stop, then "2 → 4".
- `station/1`: the step number in a ring of the family colour. Part-way: half amber. Done: a neutral fill with a check. Here (today's step): the `signal` disc with a 1.5 px signal outline offset 2. Interchange: a second ring. The caller supplies the screen-reader text.

### Family key (`family_key/1`)
- Inline in the card head: each family as its own line-and-stop swatch and name, plus optional entries for still-to-learn (dashed), you are here (red disc), shortened by what you know (double ring), part-way (half-amber disc) and saved by what you know (teal bar). Goal, Gap and Path pass only the families in use.

### Estimate chip (`estimate_chip/1`)
- A 22 px dashed `partial-edge` tag on `partial-tint`, caption semibold `partial-ink`, the word "Estimate". On every level the learner has not confirmed: profile rows, Gap's have level and helpers, Path's level column, Progress's Time row.

### Distance badge (`distance_badge.ex`)
- How far the goal stack is from the home stack: one outlined pill with bars and a word ("Far"); the hours multiplier is screen-reader text. Light and dark (in the shell's running head) and tile variants; the chooser tiles use it too.
- Traffic-light colour (owner's pick, 2026-12-08): the edge, the word and the lit bars take `distance-close` (green), `distance-medium` (amber) or `distance-far` (red) on page, and the `-on-dark` versions in the running head. The background stays page on light and tile, and clear on dark; unlit bars stay `line-strong` (light) and white at 30% (dark). Each word is 4.5:1 or more on its ground, so the edge and bars clear 3:1 (see Contrast); design_system_test checks the six pairs.

### Gap's hours bar and route table (`gap_components.ex` `summary/1`, `route_rows.ex`)
- `#gap-summary`: the sum as a heading ("149 h from zero − 36 h you already know = 113 h to learn", with spoken minus and equals), then a 34 px bar: the three teal steps (at level, part-way, carries over) and the hours still to learn as a dashed `ink-2` box with "113 h to learn · N sessions of 20 min", the finish date tagged at its end. A segment with zero hours is not drawn. When a change moves the total, a ghost mark and "was N h" show the old figure.
- `#gap-table`, "Steps to learn N": Step (station, icon, name, family and "part-way" or "after X"), Have → need (meter and Estimate chip), Helped by what you know (helper chip with level, an Estimate chip and a teal percentage bar), Time ("27 h" and teal "saved 15 h"), and a chevron that opens a detail row (Needs first, the check detail when pinned, Remove). The footer reads "In all, N steps". Hover dims the other rows by colour. Rows stack at a 900 px container width with no empty labels.

### Path's route line, terminus and step detail (`path_components.ex` `steps_section/1`)
- `#steps-table`, "Your route N", with the key in the head. A 6 px vertical line runs down the first column through each step's station, each segment in its step's family colour, ending in a terminus bar and "Arrive <date>", "N weeks from today", and the total hours. Columns: Step (icon, name, family name in family colour, "today, session N of M" or sessions and "X saves N h"), Have → need (72 px meter, Estimate chip), Dates, Time, chevron.
- Open step: one white container with a 1.5 px `shell` outline, radius 10 and `shadow-lift`, starting right of the line so the line stays outside it; the detail holds what it needs first, what it is helped by, and the Time row as a worked sum. The chevron and Escape close it. Hover: `sunken` background, never a shadow. Lit from another view: `primary-tint`. Below a 760 px container the rows stack into station, name and hours, then labelled level and dates.

### Budget drawer (`path_components.ex`)
- Opened from the schedule card's "20 min a day · Mon to Fri" button (`aria-expanded`, chevron turns): a `sunken` well inside the card, with minutes per day as a segmented control on page, study days, and the calendar export.

### Progress: week strip, session card, done against planned (`session_components.ex`, `charts.ex`)
- This week card (`#week-card`), directly below Today's session: its head is "This week" (or "Last 7 days") with one line, "0 of 5 sessions · SQL ends Mon 28 Dec · On plan, finish Fri 3 Sep 2027". Under it `#week-strip`: seven 26 px day dots with date and weekday: today a solid ink ring, done a check, planned a dashed `line-graph` ring, day off a dash. Its key sits below it in words.
- Session card, "Today's session": the station (signal for today) on a family-colour line, name, meter, family, session count and dates, then label and value rows (What it covers, Why first, Time with the Estimate chip). The line, in today's family colour, ends at the next stop (owner's pick, 2026-12-08): a small plain station of the next step in its own family colour, then, past a `line` hairline, one row `#next-step` with "Next stop", the next skill's icon and name, its family word in the family colour, its start date and sessions, and "See the whole path" pushed right (on its own line at 390 px). On the last step the line ends at Path's terminus bar and `#session-finish` reads "Then you're done: finish <date>". The line never runs off the card's edge. The continue field holds only "Today: X, session N of M" and "Done for today" (go, `aria-keyshortcuts="Control+Enter"`). The card's head is one line, about 54 px: "Connect your coding agent" (`small`, `hero-link`, opens the account menu's dialog) and then "Open in VS Code" (`small-filled`, the VS Code icon at 16 px). Its help, "Opens Claude Code with today's prompt typed in. Press Enter to start.", is `sr-only` and stays Open in VS Code's `aria-describedby`. "I've finished X" (go, `hero-flag`) sits at the right end of the skill line. These actions show only when a session is still to do today, not on a day off and not once it is logged. I've finished X opens its question in its own place under the skill line (placement A, signed by impeccable and the designer, owner's pick 2026-12-08): `#confirm-early`, a `role="group"` labelled by its title, in the open-row frame (1.5 px `shell` outline, radius 10, `shadow-lift`). It reads, in order: the title "Mark X done?" (`tabindex="-1"`, focused on open); three facts as caption-label-over-value columns, stacked below a 760 px container: Sessions ("N left drop out. Y starts today."), Finish (the old date muted, an arrow, the new date semibold; or "Stays <date>") and Profile ("X at level N"); then "You can undo it." muted on the left, Cancel (outline) and Mark X done (go) at the right edge, all 40 px, stacked full width below a 480 px container. Escape on the title or either button cancels, and focus goes back to I've finished. While it is open I've finished hides, the skill line keeps its 40 px height, the head's two buttons stay, and the continue field shows only its status line, without Done for today.
- The VS Code icon is a brand asset: Microsoft's icon, served unmodified from `/images/vscode.svg` as a 20 px `<img>` with an empty alt at the label's left. Never tint, recolour, redraw or inline it (its fixed SVG ids would clash).
- Done against planned: a server-rendered table with planned and done bars per skill (`planned-bar-<id>`, `done-bar-<id>`), keyed by shape and fill, with interchange rings where a known skill shortened the step.

### Coach panel (`coach_components.ex`)
- On `coach`: the On/Off switch (its name never changes; `aria-checked` carries the state), a status word with a dot, the log (learner bubbles on `coach-you` with a 12/4/12/12 radius; coach messages in white bubbles with `shadow-msg`), quiet page dividers when the learner moves, starter questions as reply buttons, and the compose box pinned at the bottom, where Send becomes Stop during a run. Off at full width: a 52 px rail reading "AI coach · No API key".

### Toasts and notices (`toast/1`, `app_bar/1`)
- Toast: success and Undo only. An anthracite pill (`shell`, radius 10) with a white check disc, the message and the action, `role="status"`, entering with a 150 ms fade and 3 px rise; the `.Toast` hook closes it after 8 s and holds while hovered or focused. A saved row takes a brief wash in its family colour.
- App-wide bars sit under the shell (connection lost, server error); notices for coach failures live in the coach log.

### Start's options and "How it goes" (`.ways`, `.flow` in `app.css`)
- Three equal white cards on a shared subgrid (head, line, body, action, help): Start from your GitHub (username field), Upload your CV (a dashed drop zone, or a solid sunken one with the reason when the coach is off), Pick skills by hand (a well naming the four kinds). Each has one `solid` button: "Read my GitHub", "Choose a file", "Choose skills". Below 960 px they stack.
- While one card reads (one flag: a GitHub run or a CV read), its button is busy and the other cards' buttons take native `disabled` in the sunken grey; "Choose skills" becomes a disabled button with no href. During a GitHub read the CV drop zone is off (no drop target, `aria-disabled`, the solid sunken look) and the hidden file input is disabled. The server ignores a GitHub read during a CV read and the reverse.
- One spinner, the button's: the progress lines are still. A check when done, `ellipsis-horizontal` in `muted` while in progress, a still `arrow-path` on retry. The pending CV line reads "Reading <file>…".
- The action row aligns its lines to the top (`align-content: flex-start`), so the three button tops stay equal when one card shows its progress lines; the layout e2e test guards it at 1440.
- "How it goes": four `station`s of kind `:neutral` on a 3 px `ink-2` line. The stages are not skills, so no `family-*` colour marks them, and start_live_test guards that. Each station has a title-size name and a muted line; Learning path carries the "Replans after a change or a missed day" chip. Below 760 px the line runs vertically.

### Motion
- **State feedback, 150 to 320 ms** with `--ease-out` (`cubic-bezier(0.16, 1, 0.3, 1)`), `--dur-fast` 150 ms and `--dur` 200 ms: chevrons rotate, rows wash, the level track grows (320 ms), stops resize (220 ms), the coach drawer slides (240 ms).
- **`tween/1` (`.Tween`):** a number the server changes counts from old to new in about 180 ms; a date crossfades. It always ends on the server's text and marks its live region busy while it runs.
- **`.RowMotion`:** a streamed row fades in and rises 4 px; on removal it fades and drops 4 px.
- **`.Chapter`:** the arrival fade described above.
- **Toast:** the 150 ms entrance; the check draws its tick once.
- **One authored moment:** schedule spans on Path draw in left to right, 620 ms, staggered 110 ms by step.
- **Errors arrive once:** a 150 ms fade and 3 px slide. Nothing shakes.
- **Reduced motion and first render.** `prefers-reduced-motion: reduce` stops all animation and makes transitions instant, and every hook checks it. Nothing moves on the first render: the tween, row and chapter hooks answer only to later changes.

## Do's and Don'ts

### Do:
- **Do** put exactly one `go` button in a stage's continue field, last in its row.
- **Do** draw a skill's level as the five-stop line in its family colour, dashed with an Estimate chip when unconfirmed.
- **Do** open detail one row at a time inside a single 1.5 px `shell` outline with `shadow-lift`.
- **Do** pass `family_key/1` only the families on screen.
- **Do** give every state a shape, fill or word as well as a colour.
- **Do** use tabular figures and write units the same way everywhere ("14 h", "2 → 4").

### Don't:
- **Don't** use signal red for anything but the one primary, the current tab and "you are here".
- **Don't** use a family colour for something that is not a skill family.
- **Don't** put an error in a toast, or use red fills for errors.
- **Don't** add eyebrows or kickers above headings.
- **Don't** draw lines between items outside Path's route and Start's "How it goes".
- **Don't** add a dark theme, daisyUI or `@apply`.

## Screens: one hero, one continue action

| Screen | `h1` | Facts the head once held, now in | Continue field | Hero | Below, on request |
|---|---|---|---|---|---|
| Start | "Where are you starting from?" | Not a stage page: it keeps its one sentence, what Switchback does and that the next screen fixes mistakes | None: three equal ways in, each with one anthracite button ("Read my GitHub", "Choose a file", "Choose skills"). Stage tabs show but are not links yet. | The three option cards | "How it goes" on the ground: five stations on a neutral line, named as the tabs are. The privacy line. No coach. |
| Skill profile | Skill profile | the home stack in Your skills' head; the count and the estimates in that card | "Next: set your goal", "Continue to Goal" | The skill table by family | The open editor, the GitHub import, the add panel, the coach's interview |
| Goal | Goal | the goal and its distance in the bar's chip; "<goal> from <home stack>" beside Change goal; the count in Goal skills | "Next: see what you can skip", to Gap analysis | The goal skill table, one "Have → need" column | The "Change goal" chooser (open as the hero when there is no goal) |
| Gap analysis | Gap analysis | the hours in the hero; the estimates row at the hero's foot, with "Confirm on Skill profile" | "Next: your learning path", "Open Learning path" | The hours bar, then the route table | Each step's detail; the known skills that shorten nothing, behind "Show them"; "Add a skill"; "Check what I can skip" |
| Learning path | Learning path | "Finish <date> at N minutes a day, <days>" in Your route's head; weeks in the route's last row | "Today: <skill>, session N of M", "Go to today's session" | The route line | The schedule card with its budget drawer and history; one open step |
| Progress check | Progress check | the week and the finish in the This week card | "Today: <skill>, session N of M", "Done for today" | Today's session card, with "Connect your coding agent" and "Open in VS Code" in its head and "I've finished X" on its skill line, its line ending at the next stop | The This week card, then done against planned |

Once a path exists the continue marker moves to Progress check (the "Today" tag), and the continue field of Skill profile, Goal and Gap analysis follows it. On a day off the field names the next session and offers "Study anyway". The workspace never depends on the coach.

## Error hierarchy

Errors stay inline, where the person acted, and are made hard to miss. A modal would hide the field to fix, demand a dismissal first, and leave the person to remember the error while they fix it. Inline errors at the point of action, with focus management and live regions, are the current standard in GOV.UK, Stripe, GitHub, Linear and Material 3.

1. **Field errors** (`field_error/1`).
   - Directly under the field: a 16 px exclamation icon and danger text at 14/500 naming the problem and the fix ("Not saved: enter 0 to 80 years.").
   - The field gets a 2 px danger border, `aria-invalid="true"` and `aria-describedby` pointing at the message, then the help.
   - On submit, focus moves to the first invalid field.
   - **Error summary** (`error_summary/1`). When one submit finds two or more problems, a box leads the form or the card: page fill, a 2 px danger border, radius md, the icon and "2 things to fix" at 14/600, then one line per problem as a danger link that moves focus to its field. It is `role="alert"`, takes focus (`tabindex="-1"`), and the field messages stay too.
2. **Action failures** (reading GitHub, reading a CV; `action_error/1`).
   - Inside the card that started the action, between the input and the button, as `role="alert"`.
   - The button comes back from its busy state to its label, ready to try again.
   - Focus stays in the field (GitHub) or moves to the drop zone (CV).
   - It arrives once: a 150 ms fade and 3 px slide, none under reduced motion. No shaking.
3. **Coach failures** stay in the coach's log with the status word (Coach failure states). Folded, the rail shows a danger dot and the problem in words.
4. **App-wide problems** (connection lost, server error, a dead resume link): a bar under the shell until it is resolved. `role="status"` while reconnecting, `role="alert"` for a failure. Never a toast. A page that cannot render at all shows an error page on the ground, under the shell bar alone, with the page heading style:
   - 404: "Page not found", "There is nothing at this address. Your path and progress are safe.", "Go to Switchback".
   - 500: "Something went wrong", "Switchback hit an error and could not show this page. Your saved work is safe.", "Reload the page" and "Go to Switchback".
5. **Success and Undo:** a toast, at least 8 s, kept while hovered or focused. Never a toast for an error (WCAG 2.2.1, 4.1.3).
6. **Modals only for what nothing can undo.** Today that is one: Start over.
   - A native `<dialog>` opened with `showModal()`, so focus is trapped and the page behind is inert. Esc cancels.
   - Page fill, radius lg, `shadow-pop`, max 440 wide, over a shell-coloured scrim.
   - "Start over?" at lead size, semibold, then "This browser forgets your profile, goal, path and progress. Only your resume link can bring them back."
   - "Cancel", a default button, has focus when it opens; "Start over" is a 36 px button with a danger outline and danger text, the only one in the app. Focus returns to the account button.

**Keyboard focus.** Every control shows the 2 px ring: `ink` on page and ground surfaces with offset 2, `on-shell` in the shell bar, and inset on table rows so the ring is not clipped. A focus moved by script after a mouse click draws no ring.

## Coach failure states

- **One notice per failure,** in the log: an icon, a bold first sentence, a plain second sentence, and at most one action.
- **Status word and compose** change as the table lists.
- **Action list first.** After a run that had acted, a "done / not done" list comes before the notice.
- **Danger colour** appears only on the icon for a rejected key or a crash, and on the folded rail. Never red fills.
- **The workspace** beside the coach never changes and is never disabled.

| Failure | Notice (bold, then plain) | Action | Status / compose |
|---|---|---|---|
| No key | "AI coach is off: ANTHROPIC_API_KEY is not set. Everything else works." / "Open a step to move it under the same rules, and set your minutes and study days from the schedule." | none | AI off / disabled |
| Key rejected (401, 403) | "The API key was rejected." / "Nothing was changed. The coach stays off until you try again." | Try again | Key rejected / disabled |
| Bad request (400, 404 model, 413) | "The request was refused: [what is wrong, e.g. unknown model in COACH_MODEL]." / "Nothing was changed." | none | AI on / enabled |
| Rate limit (429) | "Retrying (2 of 3)" / "The API is busy. Nothing has changed yet." | Stop | Retrying / Stop |
| Server error (500 to 529) | "Retrying (2 of 3)", then "The API did not answer after 3 tries." / "Nothing was changed." | Try again | Retrying, then AI on |
| Timeout | "Timed out after one retry." / what was saved and what was not, e.g. "RabbitMQ moved and was saved as version 3. The minutes did not change." | Try again | AI on |
| Malformed reply | "The coach's reply could not be read, so nothing was run." | Try again | AI on |
| Refusal or truncated | "The coach could not finish that request. Nothing was run from it." | none | AI on |
| Loop cap or deadline | "Stopped: this took too long." / the done and not-done list | none | AI on |
| Crash | "Coach stopped unexpectedly. Your data is safe." | Try again | AI on |
| Stop pressed | "Stopped." / "Nothing was changed: still 20 minutes a day." | none | AI on / enabled, focus to the textarea |
| GitHub unreachable or limited | "GitHub did not answer (rate limited until 14:05)." / "You can add skills by hand." | Try again | unchanged |
| CV yields nothing (no text, locked, or no skills) | "Could not read skills from ana-cv-2026.pdf." / "Nothing was added. Try another file, or add skills by hand." | none | AI on |

Icons:

- info circle, in `ink-2`: no key, bad request, malformed reply, refusal or truncated, loop cap, stop pressed, CV yields nothing;
- circular arrow, in `ink-2`: rate limit, server error, timeout, GitHub unreachable or limited;
- exclamation circle, in `danger`: key rejected, crash.

A bad request reads "The request was refused: unknown model in COACH_MODEL." The CV row's action list holds what was read and what was not, such as "Read ana-cv-2026.pdf: 2 pages" and "Not done: no skills found".

## Empty, loading and errors

**Empty.** The continue field's status line names what is missing, and the one action that fills it sits beside it. A stage page adds no sentence under its h1 (the Bare Head Rule).

- Gap analysis and Learning path without a goal: "Next: choose a goal", with "Set a goal".
- Gap analysis and Learning path with nothing to learn: "First: raise a target", with "Back to Goal".
- Progress check before a path exists: "Next: your learning path", with "Open Learning path".
- Skill profile with no skills: "No skills yet. Add the ones you know, or go back to Start to read GitHub or a CV."
- Goal with no goal: the chooser, with its `go` button as the primary.

**Loading.**

- No page spinners or skeletons.
- A pressed button keeps its width and shows a spinner, with `aria-busy` (UX-36).
- The GitHub import and the CV read (its progress lines on the card and in the coach) are the only progressive loads.

**Errors.** Where each kind goes, and how it is announced, is the error hierarchy. The wording, by screen:

- Start: GitHub and CV, in their cards.
- Skill profile: years, level, save failed, add skill and custom skill.
- Goal: template failed, a goal skill added again.
- Learning path: the rule check and its chain, the budget.
- Progress check: "Could not save. Nothing changed." with "Try again".
- AI coach: Coach failure states.
- App-wide: the bars and the error pages.

## Departures from the approved mockups

- **Gap's rows stack at a 900 px container width, not 760 px:** the route table needs about 900 px with the coach open.
- **Years and Last used are hidden until a skill has data:** empty columns of dashes said nothing.
- **Start's "How it goes" line is neutral grey:** the stages are not skills, so no family colour applies.
- **The card keys list only the families in use** (Goal adds the dashed still-to-learn entry), not all five: a key entry with nothing on screen is noise.
- **Progress's "What it covers" uses the level rubric:** the data has no per-skill prose.
- **Gap has no per-skill "check this skill" button and no "far stack" sub line:** neither exists in the product's events or data.