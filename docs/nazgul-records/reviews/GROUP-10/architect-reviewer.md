---
verdict: APPROVE
confidence: 88
review_token: 23b9af38300ae1f3
---
No blocking findings.

Scope. Every diff path (about 55 files) is README.md, test/support/* or test/**. Nothing under lib/, assets/, priv/ or config/, so dependency direction, purity, supervision and scope-first are untouched.

Plug.Upload coupling (non-blocking, confidence 70). The CV-never-stored test in test/switchback_web/live/start_live_test.exs reaches into Plug internals: line 284 matches the private ETS table Plug.Upload.Path (undocumented {pid, path} rows); line 292 looks up the PartitionSupervisor registered under {Plug.Upload, channel}. upload_dir/0 (lines 64-68) uses only public API. The coupling is justified: the test proves the temp file is deleted when the upload channel exits, and no public API exposes that. It could break on a Plug upgrade; the comment at line 283 explains the behaviour, not the fragility. Suggest a one-line note that the lookup depends on Plug.Upload internals and needs a recheck on a Plug bump. Non-blocking: the failure would be loud (a match error), not a silent pass.

Coach hang stub (no issue). The diff does not use @async_shutdown_timeout or await_asyncs_on_graceful_shutdown; it only names LiveViewTest's 5 s teardown wait in a comment (diff line 1797). The stub uses only public API (Req.Test.stub, send, Process.monitor on the test pid, exit(:shutdown) on DOWN). The comment is one line and explains the why.

Shared test modules. Switchback.CoachScript communicates through the Req.Test stub; boundary clean. SwitchbackWeb.ImportHelpers mounts a path with the per-test GitHub stub through public means. Switchback.DemoClock uses Application.put_env for :clock_offset_days, inside test/support only.

Reviewer note: the three support modules were not read in full; checks rest on grep and diff hunks.
