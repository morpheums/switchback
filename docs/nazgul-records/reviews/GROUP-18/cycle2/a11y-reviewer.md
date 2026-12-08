---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 14e95f48fe3b8cf6
---
Cycle 2 a11y review. PASS: item 4 (charts.ex:70-71 no opacity; app.css:202-212 dims by colour, ink-2 about 10:1, muted about 6.9:1), coach starter nil guard, goal fallback (goal_live.ex:134-136), ask_early error in role=alert (progress_live.ex:88-89), line-control token (3.95:1 white, 3.21:1 coach grey) and focus state on the ten guarded fields.

BLOCKING (item 7 incomplete, WCAG 1.4.11; DESIGN.md says "every text field"):
1. lib/switchback_web/live/start_live.ex:500-506 `#start-github-input` styled by `.way .in` at assets/css/app.css:306, border line-strong (about 1.44:1). MEDIUM, 85.
2. lib/switchback_web/components/agent_connect.ex:47 `#agent-token-field` readonly text input, border-line-strong. MEDIUM, 80 (frontend-reviewer rated readonly boxes non-blocking, 60).
3. lib/switchback_web/components/layouts.ex:346 `#resume-url-field` readonly text input, border-line-strong. MEDIUM, 80.
Guard gap: design_system_test.exs:41-45 inspects only lines containing focus:shadow-input-focus, so these pass; scan every input/select/textarea instead.
Non-blocking: dimmed ring/outline graphics 1.44-2.7:1 with numbers in text; `.drop` dashed edge; `.way .in` focus is a border change only.
