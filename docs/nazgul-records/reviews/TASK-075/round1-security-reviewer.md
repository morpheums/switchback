---
verdict: APPROVE
confidence: 88
review_token: 54e023c8da2adebd
---
Security review of TASK-075. No blocking issues.

Token containment (pass): authorize/3 in lib/switchback/github.ex (~340) attaches the Bearer token only for :api and :contents (both api.github.com); raw host never gets it (existing test asserts). Private manifests via @api/repos/{owner}/{repo}/contents/{file}?ref= with accept application/vnd.github.raw+json. Redirects: max_redirects 2; deps/req/lib/req/steps.ex:1582-1593 remove_credentials_if_untrusted drops authorization on cross-host redirect; redirect_trusted not set. Logging: only Logger call is the cache-write failure (line 97); telemetry metadata only kind/outcome; errors collapse to atoms. Token from Application config, never stored; cache test asserts payload holds neither token nor hidden-svc.

/user comparison (pass): requires binary non-empty token and map with binary "login"; any other result false (401, malformed, transport error, nil login); String.downcase(login) == name (relies on validate_username lowercasing, not re-verified by reviewer). Failure falls back to public. No token -> no /user call (tested).

Cache/leak (pass): own import never calls GitHubCache.get; cache/3 guarded by listing == :public; test public -> own -> public shows no private data. Other-account token takes public path.

Untrusted input on contents path (pass): owner validated; repo name \A[\w.-]{1,100}\z (no "/", "?", "#"); file from fixed @manifest_names; branch via URI.encode_www_form, capped; size caps, timeout and retry limit still apply via request/4.

Documented limit (acceptable, LOW): keyed server serves owner's private repos to anyone importing the owner's name. Documented in README Limits, README GITHUB_TOKEN row, D14, docs/agent-decisions.md with reversal path. Adequate for a local-only, login-free app. Residual: import repo list may show private repo names to whoever imports the owner's name. Optional hardening (LOW, 60): explicit opt-in env (e.g. GITHUB_PRIVATE=1); owner chose current behaviour, not blocking.

Other: no new String.to_atom/raw/eval; edit_levels takes no client id; fixtures synthetic.
