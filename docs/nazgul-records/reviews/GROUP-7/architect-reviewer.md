---
verdict: APPROVE
confidence: 86
review_token: 87a676aba8f79999
---
Architect review, GROUP-7. No blocking findings.

Non-blocking:
1. TASK-036/040 lib/switchback/coach/demo.ex:20-33: fault and scripted switches live in :persistent_term (dev/test only). Prefer Application.put_env toggle.
2. TASK-037/038 lib/switchback/coach/tools.ex:227: record_progress is advertised but always returns "not available yet". Wire to Paths or drop.
3. lib/switchback/coach/loop.ex:55,145: deadline checked only at turn boundaries; retry sleeps (up to 30 s x3) can overshoot 120 s. Pass remaining time into retry.
4. coach_live.ex:151 and start_live.ex:299 read :coach_run_opts at runtime in the web layer; use one helper.
5. coach_live.ex:178-191: "Retrying (n of 3/2)" maxima hard-coded; expose from Retry.
