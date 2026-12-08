---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 87a676aba8f79999
---
Code review, GROUP-7.
Blocking:
1. TASK-038, test/switchback_web/live/coach_live_test.exs:365-416: tests "every row has its words, icon and action" and "the danger colour is only on the key and crash icons" test static copy / CSS classes (plan rule 13). Delete or reduce to behaviour (conf 85, MEDIUM).
2. TASK-034, test/switchback/coach/retry_test.exs:73-91: "every kind gets a decision" is vacuous; "new/2 rejects an unknown kind" uses Enum.random([:bogus]). Remove (conf 85, LOW, blocking under rule 13).
3. TASK-038, coach_components.ex:34,50: :spend_limit shown as "The API did not answer after 2 tries" though Retry.decide stops at once. Give it its own row and copy (conf 88, MEDIUM).
Non-blocking: retry label bases differ (coach_live.ex:189-191); demo.ex:23 set_fault(nil) returns false vs :ok spec; empty COACH_MODEL sent as model (anthropic.ex:45); Loop/Coach spec mismatch; :coach_run_opts seam; with/else in anthropic.ex:47-58; Mix.env gate in lib; commit gate treats missing worklog as empty; config/dev.exs secret_key_base literal (generator boilerplate).
