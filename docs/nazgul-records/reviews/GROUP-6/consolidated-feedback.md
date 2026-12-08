# GROUP-6 consolidated feedback, round 1

Verdicts: architect APPROVE, security APPROVE, db APPROVE, qa APPROVE, code CHANGES_REQUESTED, frontend CHANGES_REQUESTED.
Pre-checks passed: 640 tests, format, warnings-as-errors, credo --strict, smoke.
Adversarial cross-check: not dispatched; both blocking findings were verified directly against the files and design line 307.

## Blocking (re-opened tasks)

### TASK-031: schedule maths lives in the component
lib/switchback_web/components/schedule_chart.ex:248-370 (layout/2, bar/2, saved/5, place/4, fit_saved/2, summary).
saved/5 computes extra sessions `ceil((total + credit.hours) * 60 / minutes) - slot.sessions` and walks the calendar over the learner's weekdays to find where saved credit ends. Design line 307: no business logic in LiveViews or components.
Fix: move the saved-credit end date, session arithmetic, bar day spans (left/stop/right), ghost/freed spans, months and the summary sentence into a pure module under Switchback.Planning (extend Layout or add Planning.Schedule.Bars) that returns numbers and strings. The component keeps only pixel/percent mapping, classes, ids, aria. Unit-test the saved end date in the domain test file. Keep existing component behaviour (single tab stop, aria-labels, text alternative).
Also while there (non-blocking, optional): assert finish date and week count in the text-alternative test and drop existence-only asserts (qa); fix the `rows` attr doc (code).

### TASK-032: dead production code
lib/switchback_web/components/charts.ex:144-209: have_need_chart/1, cell/2, cell_class/1 are called only by charts_test.exs; GapLive renders RouteRows, which already has the Have -> need column.
Fix: delete them and their describe block in test/switchback_web/components/charts_test.exs, then note the choice in docs/agent-decisions.md. (Alternative: render it on Gap and drop RouteRows' duplicate column; deletion is the simpler option.)

## Dropped from blocking (verified, not this group)
Code-reviewer REJECTs A-D (undo_session swallowed error progress_live.ex:47; Paths errors shown as empty page; catch-all else messages; parse_minutes(nil)) blame to commits fe0280f7, ea3ae5ba and 9fd976e2, earlier groups, outside GROUP-6 diff. Filed below as later tasks.

## Non-blocking, worth a later task
- Earlier-group fixes A-D above (best landed as one hardening task).
- Up/Down roving keys on the step list: a keyboard-spec gap (TASK-033 area), does not break the design; should be built.
- Progress charts not pinned: docs/design/README.md says connected views on every screen; frontend conf 60; decide or document, not a break.
- Hooks write tabindex the server also renders (path_live.ex:447-496, 720-737; route_rows.ex:167-196): let server own tab stop or phx-update=ignore.
- hd(@learner.weekdays) path_live.ex:746; held_level nil in progress_live confirm_text; unused pinned_number (route_rows.ex:24) and @level_names (gap_live.ex).
- Alternative-budget rule and history in PathLive belong in Paths; duplicated still-to-learn predicate with Map.fetch!.
- Layout duplicates planner helper-pick rule; duplicated graph+profile assembly in two LiveViews.
- Tests: rename Esc-clears tests (they test clear_pin), drop CSS-class assertion gap_live_test (hero-light-bulb-mini), drop Saves-and-Time tautology, red-run evidence has no per-case FAIL lines.
- ProgressLive loads whole graph for icons; list_profile preload unused by Layout.
