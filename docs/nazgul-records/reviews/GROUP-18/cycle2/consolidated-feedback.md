# GROUP-18 consolidated feedback, cycle 2

Verdict: CHANGES_REQUESTED. Architect, security, code, db APPROVE. Frontend, a11y, qa request changes. All seven cycle-1 fixes verified at HEAD 5c13897 (1112 tests, e2e 42, lint, build, smoke pass). One required fix remains, a gap in cycle-1 fix 7. (Cycle-1 files are archived in nazgul/reviews/GROUP-18/cycle1/. The db reviewer's claim that goal_live lacks fallback clauses was checked and refuted: goal_live.ex:134-136.)

## Required fix (owner: TASK-111, fix 7 follow-through)
Give every remaining text field the `line-control` edge (WCAG 1.4.11; DESIGN.md "border of every text field"):
1. assets/css/app.css:306 `.way .in` border -> `var(--color-line-control)` (Start `#start-github-input`, start_live.ex:500-506). frontend 85, a11y 85, qa 82.
2. lib/switchback_web/components/agent_connect.ex:47 `#agent-token-field` (readonly) and lib/switchback_web/components/layouts.ex:346 `#resume-url-field` (readonly): `border-line-control`. a11y 80 (frontend 60 non-blocking). Alternative: narrow DESIGN.md:218 to "editable" and log the call in docs/agent-decisions.md.
3. test/switchback_web/design_system_test.exs:38-45: guard scans only `focus:shadow-input-focus` lines; make it cover every input/select/textarea class string and the `.way .in` rule. (Tightening a test only; the test-file evidence rule applies.)

## Non-blocking
- progress_live.ex:88 `{:error, _}` also catches :no_goal; stale copy slightly imprecise (TASK-115).
- Dimmed planned-bar outline / fill ring 1.44-2.7:1 with numbers in text; `.drop` dashed edge.
- Cycle-1 non-blocking follow-ups unchanged.
