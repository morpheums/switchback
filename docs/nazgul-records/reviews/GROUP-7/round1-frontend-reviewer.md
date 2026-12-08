---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 87a676aba8f79999
---
Frontend review, GROUP-7.
Blocking (verified in files):
1. TASK-038, coach_live.ex:47-54 + coach_components.ex:376-392: reply buttons on an older turn (chosen nil) stay rendered; "reply" handler writes chosen onto the newest turn and sends the text. Show replies only on the current turn and carry the turn id (conf 85, MEDIUM).
2. TASK-038, coach_components.ex:34,50: spend_limit rendered as "did not answer after 2 tries" (conf 90, MEDIUM). Own row/copy.
Non-blocking: retry label basis differs by kind and budgets duplicated in web layer; DemoLive layout: false (check in browser, conf 70) and nested <main id="main"> (demo_live.ex:79); hard-coded oklch in status dot; Send silent without learner; two Stop controls while retrying; :unfinished/malformed copy says "Nothing was run" even when ticks shown; clock-offset demo control absent (design 5.7).
