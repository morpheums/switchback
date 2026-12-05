# Agent setup

How the coding agent that built Switchback was configured. The files named here are in the repo.

## Tool and plugins

Claude Code, in a dedicated profile that holds only public plugins and skills:

| Plugin or skill | Version | Used for |
|---|---|---|
| superpowers | 7.0.2 | Brainstorming, planning, test-first and review workflows |
| impeccable | 4.13.2 | The visual design process (the look was produced with 3.8.0) |
| nazgul | 2.36.1 | The unattended build loop: plan, implement, review per group |
| agent-comment-lint | 1.8.0 | Keeps agent-written comments to one line that says why (1.7.0 until Elixir support arrived on day 1) |
| security-guidance | 2.0.23 | Flags risky code as it is written |
| claude-api (built in) | | The API reference used for the coach's HTTP client |

## Files

- `CLAUDE.md`: the standing directions for the unattended agent. It imports `AGENTS.md`, the Phoenix usage rules.
- `.claude/settings.json`: two hooks. One formats every Elixir file after an edit. One archives transcripts when a session ends.
- `.claude/agents/generated/`: the reviewer, specialist and post-loop agents Nazgul generated for this project from the design.
- `.mcp.json`: registers Tidewave, which gives the agent docs for the exact library versions installed. It answers 403 on a server that has an API key.
- `docs/superpowers/specs/`: the approved design the build follows.
- `docs/owner-todo.md`: where the unattended agent leaves questions for the owner instead of stopping.

## Build loop settings

Nazgul keeps its own state out of git (local mode), so its settings are recorded here.

- Mode: autonomous, with the owner's confirmation at the start.
- Models: the top model for planning, mid-tier models for implementation and review, the cheapest for post-loop work.
- Reviews: once per group of tasks, one group per stage of the design's priorities. Six reviewers must all approve: architecture, code, security, tests, database and frontend.
- Merges: plain merge commits. No squash, rebase or force push.

## Session logs

`.session-logs/scrubbed/` holds the transcripts of the build sessions and their subagents, added in one commit at submission after the owner has read them. `scripts/scrub_session_logs.exs` produces them from the raw copies: home paths, email addresses, key patterns and a private list of terms are replaced, ids become stable placeholders, and the script fails if any of those is still present. Raw copies are never committed.
