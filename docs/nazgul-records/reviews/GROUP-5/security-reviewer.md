---
verdict: APPROVE
confidence: 88
review_token: 7009639c212ea0be
---
Security review GROUP-5. No blocking findings. Resume token: Phoenix.Token sign/verify with own salt, max_age 180 days; tampered/forged/expired/deleted learner all give one generic flash + redirect; session renewed on login. Start over is DELETE inside the browser pipeline (CSRF-protected), takes no params, drops the session and keeps data. All new Paths functions scoped by scope learner id; no client-supplied ids; PubSub topic scoped per learner. No home paths/emails/keys in diff. Non-blocking (LOW, 40): GET /resume is a bearer link that logs in whoever opens it (inherent to the no-accounts design; note in work log). Non-blocking (LOW, 30): resume token re-signed on every render and present in DOM (expected).
