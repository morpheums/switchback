---
verdict: APPROVE
confidence: 85
review_token: 87a676aba8f79999
---
DB review, GROUP-7. No blocking findings. No migrations or schemas; tools scoped, atomic, no connection held across HTTP.

Non-blocking (LOW):
1. lib/switchback/coach/tools.ex:7,126-133: raw Repo.transaction in Coach.Tools; move behind a context transact.
2. lib/switchback/skills.ex:20-36: Skills.search ignores the learner's own custom skills; add scope variant.
3. lib/switchback/skills.ex:89-90: slug cast from attrs; use put_change.
4. Outside group: intake.ex:70-86,127 non-atomic import, Repo from Intake; github.ex:79,93 Repo outside context.
5. loop_test deadline assertion weakened (length(done)==2 -> done != []); restore exact count.
