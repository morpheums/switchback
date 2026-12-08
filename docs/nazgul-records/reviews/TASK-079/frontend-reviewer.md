---
verdict: APPROVE
confidence: 88
review_token: 73d606f3682a5d42
---
Profile (profile_live.ex:747) and Start (start_live.ex:555) help now say "Reads public repos." with no private/opt-in mention; the only other "private" in lib/switchback_web is the resume link (start_live.ex:756). Evidence label "includes private repos" (intake/evidence.ex:97) only arises from an own import, which needs the flag. README env row and Limits bullet explain the opt-in accurately; .env.example blank.
Non-blocking (conf 70): start_live_test.exs:98 `refute has_element?(..., "private")` would pass if the element vanished; pairing it with a positive assert on "Reads public repos." would be stronger (the element renders unconditionally today). Placement inside the error-path test is a style note (conf 50).
Out-of-scope candidate: .worklog D3/D5/D12 reflow.
