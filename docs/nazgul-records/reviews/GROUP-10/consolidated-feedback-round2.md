# GROUP-10 round 2 consolidated feedback (token 0c44ccd3484f30aa)

Pre-checks: mix test 797 passed (exit 0), format 0, compile --warnings-as-errors 0, credo --strict 0, smoke ok.
Verdicts: architect APPROVE 88, security APPROVE 90, db APPROVE 85, qa APPROVE 86 (round-1 blocker resolved), code CHANGES_REQUESTED 85, frontend CHANGES_REQUESTED 85 (read the full pass 3a-3c list; not the 7.9k-line diff.patch).
Round-1 blockers (step number, Start retry test): both resolved.

## Blocking (one finding, two reviewers; lands on TASK-059)
1. lib/switchback_web/live/start_live.ex:334-341 prepare_read and 369-375 cv_failure. A failed Learners.create_learner/0 returns {:error, %Ecto.Changeset{}}; it reaches cv_failure's catch-all and the learner reads "X is not a PDF, DOCX or TXT file". Introduced by removing create_reader/:not_started in rework 1. Fix: add a changeset clause with a "could not be started. Try again, or pick skills by hand." message (pattern: start_github, start_live.ex:264-273), narrow the catch-all to :unsupported, and cover the copy with a test if cheap. Adversarial cross-check not run: MEDIUM severity, not security-relevant, so not eligible. TASK-058 has no blockers.

## Non-blocking, worth a later task
- goal_live manual form: add phx-disable-with to manual-submit and push sb:focus to #manual-title on an empty title (goal_live.ex:88-90, 603-607).
- progress_live.ex:261-263 done-with-step lacks phx-disable-with.
- paths.ex:79-80 step_number: return nil instead of raising when find_index is nil.
- discard_unstarted: check-then-delete in two statements; wrap in an immediate transaction.
- Tests: clock_offset_days save/restore helper; progress_live_test step count via map_size; 429 not driven through StartLive; assert_receive default timeout at start_live_test.exs:419; coming_back_test.exs:98 name overclaims; discard error branch untested.
- Frontend: path/progress/gap rows are lists not streams (owner call); action failure sits at card top not between input and button (3.29.2); verify leading-! Tailwind modifiers; root.html.heex inline theme script is generator output.
- Round-1 leftovers: style items, TASK-067 test items, migration down/0, locking items, commit-gate line (none worse than round 1).
