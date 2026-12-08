# GROUP-23 consolidated feedback (TASK-137)
BLOCKING (a11y, confirmed by adversarial cross-check): after confirming "Mark <skill> done", focus falls to body and the completion is not announced.
Fix: wrap #step-completed (session_components.ex ~100-116) in a persistent role="status" region; in complete_step (progress_live.ex ~107-139) push sb:focus to #undo-complete when undo_complete?, else a tabindex=-1 stable target; add a LiveViewTest on the sb:focus push (pattern: the "focus goes to the title" test).
Non-blocking: stale comment progress_live.ex:315; duplicated continue_field :if split; untested confirm_facts branches; red-run entries name no failing case; phx-disable-with native disabled vs DESIGN.md aria-disabled.

## Cycle 2
All 7 reviewers APPROVE. No blocking findings. Non-blocking: qa red-run entries name no failing case; a11y Undo leaves focus on body after undo (progress_live.ex:159-161, predates retry); frontend LOW Undo read within status announcement. Cycle 1 evidence kept in cycle-1/.
