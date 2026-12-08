---
verdict: CHANGES_REQUESTED
confidence: 80
review_token: 99d0f400b4619ad3
---
Finding 1 (HIGH, confidence 80, REJECT): after "Mark <skill> done" confirms, #confirm-done leaves the DOM so focus falls to body, and #step-completed (session_components.ex:100-116) is a plain <p> with no role="status"/aria-live, so the completion is not announced. Sites: session_components.ex:534-553, :100-116; progress_live.ex:107-139 (complete_step pushes no sb:focus). Fix: persistent <div role="status"> wrapping #step-completed in session_field; after complete_step push sb:focus to #undo-complete (when undo_complete?) else a tabindex=-1 stable target; add a LiveViewTest on the sb:focus push. Orchestrator note: base 15e8460 has the same #step-completed and no sb:focus on complete_step, so this is pre-existing; the diff does not touch complete_step or #step-completed.
Finding 2 (LOW, confidence 55, CONCERN): phx-disable-with on #confirm-done sets native disabled; DESIGN.md busy rule says aria-disabled. Same pattern as base done-today.
PASS: title h3 tabindex=-1 focused on open; Escape on title/Cancel/confirm; group labelled; reading order; facts not colour-only; no motion.
