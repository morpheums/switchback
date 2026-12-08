---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 0c44ccd3484f30aa
---
BLOCKING (MEDIUM, 85), lib/switchback_web/live/start_live.ex:334-341 and 369-375. The round-2 removal of create_reader/:not_started sent Learners.create_learner/0's {:error, %Ecto.Changeset{}} into prepare_read's else, which calls cv_failure(reason, name); its catch-all cv_failure(_unsupported, name) then says "is not a PDF, DOCX or TXT file", false copy for a learner-insert failure. (review-gate verified in the file: the else passes any {:error, reason}, the catch-all matches any term.) Fix: add a clause for the changeset in prepare_read (or cv_failure) with a message like "Could not start the read. Try again, or pick skills by hand.", following start_github (start_live.ex:269-273); narrow the catch-all to :unsupported so each CV.prepare/2 reason has its own clause.
Round-1 blocker (hardcoded "step 1 of N") RESOLVED: Paths.today/3 computes step_number, session_components.ex:64 renders it, ProgressLive takes today_info from Paths.today/3, tests at progress_live_test.exs:164-176 and progress_test.exs.
Verified fine: discard_unstarted returns its error and StartLive.discard logs it; refresh_learner in progress/today/alternative_budget and CalendarController; DTSTAMP via Clock.offset; :not_started gone; Params.step_from_number equivalent to the old code; SessionComponents uses :html; padding tests replaced.
Non-blocking: clock_offset_days env save/restore in four test files (helper in test/support); progress_live_test step count via map_size(skills); round-1 style leftovers (StartController.skills/1 shared, success-in-else in signals.ex:112 and learner_auth.ex:76, valid_username? || inside with at start_live.ex:259).
Read: rework diff in full, group diff to line 487, paths.ex, learners.ex, clock.ex, calendar.ex, schedule.ex, cv.ex, start_live.ex, progress_live.ex, session_components.ex, params.ex, progress_live_test.exs.

(Persisted by review-gate from the reviewer's returned report, round 2; the reviewer ran as an agent and has no Write tool.)
