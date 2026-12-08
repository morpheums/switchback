---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 881dc48a48f400f1
---
QA review GROUP-3 round 3. Blocking: (1) no Red-Run Evidence entry for test/switchback/learners_test.exs (TASK-062 manifest lists other files only). (2) design_system_test.exs 'app.css carries the book tokens and none of the old names' pins static CSS text, rule 13; delete it, keep the lib-scan test. (3) error_html_test.exs uses ConnCase with async: true, but ConnCase sets up the SQL sandbox; use async: false (rule 5). Non-blocking: 404/500 only tested as templates, add one endpoint test; plum-button and size-6 class checks repeated across goal/profile/start tests; goal focus-after-remove assertion is a disjunction; four-stages test is static copy; toast test name overclaims the 8 s hold; sprite test restates the slug list; CV token single-use not decided or tested. Passes: handoff_test deletion justified, CV seam via Req.Test with failure paths, tokenised Start post, graph privacy, icon fallback, no sleeps.
