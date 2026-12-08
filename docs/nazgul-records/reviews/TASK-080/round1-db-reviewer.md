---
verdict: APPROVE
confidence: 80
review_token: 5e00af60e356a335
---
No blocking findings; no migration/schema/query change; years stays a 0..80 float, nullable, scoping untouched. CONCERN (LOW, 65): GitHub rows still store repo span as years and it reaches lib/switchback/coach/tools.ex:442, lib/switchback_web/controllers/api_json.ex:59 and the Years column (profile_live.ex:1041-1042) while the prompt and D17 say repo dates are a hint. Logged trade-off, acceptable; alternative is years: nil at lib/switchback/intake.ex:140 (level rule unaffected).
