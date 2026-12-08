---
verdict: APPROVE
confidence: 86
review_token: b42e2fae3c5eb29e
---
Frontend review of GROUP-20: no HIGH/MEDIUM findings. Focus return (opener captured before hidePopover, cleared every close, usable guard, #account fallback), onIdleClick guard defined before use and busy state restored in finally, CSS selector at app.css:348 keeps the disabled look, saved_text(0) -> "less than an hour", Clock.today consistent, no new inline script.
CONCERN (LOW, 35): usable check uses getClientRects as visibility proxy; falls back safely. CONCERN (LOW, 30): pre-existing, logged: saves N h includes held level hours. Out-of-scope candidate: none.
