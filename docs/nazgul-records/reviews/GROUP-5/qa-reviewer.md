---
verdict: APPROVE
confidence: 88
review_token: 7009639c212ea0be
---
# QA review GROUP-5 round 2
Both round-1 blockers resolved. Isolation test (versions_test.exs:84-115) fails if the topic were global: B subscribed in the test process, A's listener in a supervised Task with positive control, no sleeps. Refutes now target #done-today and #done-early, which the page renders (progress_live.ex:273, 276). New StudyDays and Paths.progress tests hand-checked (behind 2, strip states, week_sum {1,3}, next_session) and guard real behaviour.
Non-blocking (45): the no-goal refute in progress_live_test.exs:71-72 passes structurally in that state; could be tightened with a goal set.
