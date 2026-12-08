---
verdict: APPROVE
confidence: 90
review_token: 23b9af38300ae1f3
---
No blocking findings. TASK-067 removes or merges tests and loses no security guard.

(a) The two new start_live tests are real checks.
- "CV file is never stored" (start_live_test.exs:252-298): first proves the uploaded temp file exists with the exact CV bytes, so the later absence is not vacuous. It monitors the upload channel that owns the file, runs the read, waits for DOWN, syncs the Plug.Upload partition, then asserts refute File.exists?(path). stored_text/0 (lines 70-78) reads every row of every table from sqlite_master; the test asserts the scan is non-empty and finds the coach evidence "CV: five years", then asserts no stored value contains the unique CV marker. Not a tautology.
- "GitHub token never reaches the log, even when a repo read crashes" (lines 495-518): sets a fake token in the GitHub config (same mechanism as the removed github_test), restores it in on_exit. The stub raises for one repo; capture_log wraps both the submit and render_async. assert log =~ "synthetic crash" proves the crash was logged, so refute log =~ fake is meaningful. Moving it to the UI level covers a wider path.

(b) No secrets in test files. A grep of test/ for sk-ant, ghp_, github_pat, email-like strings and /Users/ or /home/ found only synthetic data in test/mix/tasks/switchback_commit_gate_test.exs (@fake_key line 6, a repeated-"a" string; a /Users/<name> placeholder line 36; [email] line 120). Those fixtures exercise the commit gate and were not added by the diff. The added tests use fake-github-token-for-tests.

(c) Security guards retained. Key-absent-from-logs: anthropic_test.exs:206-229, smoke_test.exs:86-95, loop_test.exs:231. Learner scoping: tools_test.exs:333 and 402, profile_skills_test:131, progress_test:146, versions_test:114/123/180, skills_test:132, calendar_controller_test:48, the LiveView "another learner" tests. Non-cast fields: goal_test:92, profile_skills_test:108, schemas_test:41, tools_test:395. Resume tokens: learners_test:97-115, start_controller_test:26-68, start_live_test:528. Dev-only tools: keyless_dev_tools_test. Removed learner_auth and "invalid token" tests are duplicated by retained controller and learners tests. The only telemetry test removed is the metrics/0 structure test; event-emission tests remain.

Non-blocking: removals outside the security domain (e.g. the estimate transfer test) were not reviewed.
