---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 7009639c212ea0be
---
QA review GROUP-5. Blocking (both verified by the gate against the tree):
1. HIGH 85 test/switchback/paths/versions_test.exs (broadcast tests ~69-90): topic isolation between learners is untested. Only the owner's own subscription is asserted. Grep shows plan_changed appears in no other test. Fix: subscribe learner B, change learner A's plan, refute_receive {:plan_changed, _}, with a positive control for A in the same test.
2. MEDIUM 90 test/switchback_web/live/progress_live_test.exs:71: refute has_element?(view, "#today-session") is vacuous (no such id on the page; only bar-today-session exists in schedule_chart). Replace with refutes on #done-today and #done-early (real ids).
Non-blocking: (65) 640d0d6 deleted the nil-contract tests for since_last_visit/2 (nothing logged, no earlier visit => nil; no #since-banner); restore one at each layer. (70) red-run evidence is file-level only; red-run script resolves mix from PATH. (60) de6a170, 98bc4d7, 640d0d6 land tests with code in the same commit. (55) static prose asserted in places where ids would do.
