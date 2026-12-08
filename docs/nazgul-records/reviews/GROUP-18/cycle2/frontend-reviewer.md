---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 14e95f48fe3b8cf6
---
Cycle 2 frontend review. Fixes 1-6 verified PASS (coach_live.ex:79; goal_live.ex:134 fallback; progress_live.ex:88-89 error in #progress-action-error role=alert; charts.ex colour dimming via app.css:203-206; E8 e2e checks real).

BLOCKING (MEDIUM, 85, confirmed by the gate against HEAD): fix 7 is incomplete. The Start page GitHub username field (lib/switchback_web/live/start_live.ex:500-508, `<.input class="in">`) is styled only by `.way .in` at assets/css/app.css:306 with `border: 1px solid var(--color-line-strong)` (about 1.4:1), failing WCAG 1.4.11 and DESIGN.md's "border of every text field" rule. The design_system_test guard misses it because `.in` carries no `focus:shadow-input-focus`. Fix: use `var(--color-line-control)` in `.way .in` and widen the guard to cover the `in` class / every input.

Non-blocking: readonly copy boxes agent_connect.ex:42-48 and layouts.ex:340-347 keep border-line-strong (DESIGN.md says "every text field"; either use line-control or narrow the doc and log it). ask_early maps every preview error to the stale copy (LOW, 40).
