---
verdict: CHANGES_REQUESTED
confidence: 82
review_token: e4fce2fc15eda10f
---

# Review: TASK-068 (dev loads .env automatically)

Diff and manifest read. Project .env not opened. No tests run.

### Finding: load/1 swallows every File.read error, not just a missing file
- Severity: HIGH
- Confidence: 82
- File: lib/switchback/dot_env.ex:81-91
- Category: Code Quality
- Verdict: REJECT (confidence >= 80)
- Issue: {:error, _} -> :ok treats every failure as "file missing". A .env that exists but is unreadable (EACCES, EISDIR, EIO) is silently ignored and the owner sees only "key not set". The design asks only that a missing file be a no-op (acceptance criterion 4).
- Fix: {:error, :enoent} -> :ok and {:error, reason} -> {:error, reason}; spec :ok | {:error, File.posix()}. In config/runtime.exs (line 34) match :ok = Switchback.DotEnv.load(...) so a real read failure stops boot visibly.

### Finding: Code.ensure_loaded?/1 guard in runtime.exs can silently disable the loader
- Severity: LOW. Confidence: 50. Verdict: CONCERN
- File: config/runtime.exs:33
- Issue: if evaluated before compile, .env is skipped with no message. The manifest says the wiring was probe-checked. The guard is not explained by a comment.
- Fix: confirm mix phx.server compiles before runtime.exs on a fresh clone; if so drop the guard, else say so in the one-line comment.

### Finding: pair/1 with is idiomatic
- LOW, confidence 40, lib/switchback/dot_env.ex:94-105. PASS. Catch-all else _ -> [] is deliberate (junk lines skipped). Regex check could move into a guard; taste only.

### Finding: unquote_value/1 quote handling is correct
- LOW, confidence 60, lib/switchback/dot_env.ex:107-111. PASS. Lone quote kept; empty pair becomes "" and is dropped by the value != "" guard.

### Finding: comments lean and compliant
- LOW, confidence 90. PASS. config/runtime.exs:32, test/switchback/dot_env_test.exs:2, .env.example:1 are one-line why-comments.

### Finding: no String.to_atom, no sleeps, no secrets, no home paths
- LOW, confidence 90. PASS.

### Finding: tests are meaningful
- LOW, confidence 75, test/switchback/dot_env_test.exs:135-166. PASS. Missing: a test for the unreadable-file arm; after the load/1 fix add one (a directory passed as path asserts the error).

### Out-of-scope candidate
- CLAUDE.md asks for a .worklog/README.md entry with a Decision: Dn trailer; the diff updates only docs/agent-decisions.md. A Bash-capable session should check.
- Red-run block records non-zero exit without naming a case; process evidence, outside this review.

### Summary
- PASS: with in pair/1; quote stripping; comments; no atom leak, sleeps, secrets; tests meaningful; @spec/@doc/@moduledoc present.
- CONCERN: Code.ensure_loaded? guard (confidence 50).
- REJECT: load/1 {:error, _} -> :ok swallows unreadable-file errors (confidence 82). Fix before approval.
