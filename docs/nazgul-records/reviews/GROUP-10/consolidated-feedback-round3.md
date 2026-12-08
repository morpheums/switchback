# GROUP-10 round 3 consolidated feedback (token 6b62309ad42ae5bb)

Pre-checks: mix test 797 passed (exit 0), format 0, compile --warnings-as-errors 0, credo --strict 0.
Verdicts: all six APPROVE (architect 90, code 88, security 92, qa 88, db 88, frontend 88). No blocking findings. Round-2 blocker (false "not a PDF" copy on failed learner insert) resolved; code and frontend confirmed every Intake/CV/create_learner error reaches a cv_failure clause.

## Non-blocking, worth a later task
- Test the new cv_failure changeset clause (stub learner insert failure; assert #start-cv-error "could not be started").
- Test goal_live empty-title sb:focus push; nil step_number branch (paths.ex:520, session_components.ex:61-62); discard_unstarted non-:has_goal error arm.
- db: Learners.transaction/2 opens a DEFERRED transaction; let it accept opts and pass mode: :immediate from discard_unstarted (LOW).
- Carry-overs left alone by instruction: streams for rows, leading-! modifiers, generator theme script, migration down/0, locking items, commit-gate line, style items, clock helper, 429 path test, coming_back_test name, action-error placement.
