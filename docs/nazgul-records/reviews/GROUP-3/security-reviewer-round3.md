---
verdict: APPROVE
confidence: 86
review_token: 881dc48a48f400f1
---
Security review GROUP-3 round 3. Blocking: none. CV upload: accept list, 5 MB cap, server-side extension recheck, in-memory only, DOCX reads only word/document.xml with declared-size check, no XML parsing. Start post: Phoenix.Token own salt, max_age 300, learner id only from the verified token. Error pages static. Sprite is a compile-time constant. No home paths, emails or keys in added lines. Non-blocking: DOCX size trusts the declared size (also check byte_size after unzip); orphan learner on failed read; no %PDF- magic-number check; token replayable for 300 s.
