# Work log

Record the decisions that shaped your solution, and why you made them. Pick real choices you had to weigh, not every small step. Judges and reviewers read this alongside your code, demo and agent files.

Keep it short: a few lines per field is enough. Don't put your name or other personal details in this file.

## Linking decisions to your git history

Every decision must be traceable in your commits. Follow these three rules:

1. **Give each decision an ID**: `D1`, `D2`, `D3`, and so on, in the order you make them.
2. **Log it when you make it.** Add the entry to this file in the same commit as the first code that carries the decision out, or in an earlier commit. Don't write the log at the end.
3. **Tag every commit that carries the decision out** with a trailer on the last line of the commit message:

   ```
   Add retry wrapper for outbound HTTP calls

   Decision: D4
   ```

   A commit that carries out more than one decision gets one trailer line per decision.

Don't squash, rebase or force-push your history, because that removes the link between this log and your code.

Check your links before you submit:

```
git log --grep="Decision: D4" --oneline
git log --oneline -- .worklog/README.md
```

The first command should list the commits for that decision. The second should show this file growing over the five days, not appearing in one commit at the end.

## About your build

| | |
|---|---|
| Stack you built in | Elixir 1.20, Phoenix 1.8 LiveView, SQLite (assigned tier: Far; home stack: TypeScript) |
| Interface (API, CLI, UI, other) | UI (Phoenix LiveView) |
| Coding agent(s) and model(s) | Claude Code. Claude Fable 5.2 for design, planning and review; cheaper Claude models for implementation, run by the Nazgul loop plugin |
| LLM used in the agent feature | Claude through the Anthropic Messages API |
| Extensions built, if any | |

## Decisions

### D1. Elixir with Phoenix LiveView, not Rust

- **When:** day 1
- **Area:** architecture
- **Context:** the Far tier offers Rust or Elixir. The service needs a live UI, an LLM feature that survives failed calls, and a build that fits four days.
- **Options considered:** Elixir with Phoenix LiveView; Rust as a CLI or an axum API.
- **Choice:** Elixir 1.20 on OTP 29 with Phoenix 1.8 LiveView, generated with SQLite and no mailer.
- **Why:** supervised tasks and timeouts for failing LLM calls are part of the runtime, a server-rendered live UI keeps everything in one stack, and the edit-and-reload loop is fast. Trade-off: no static types, so the pure core leans on structs, typespecs and property tests.
- **Agent's role:** the agent compared both stacks and recommended Elixir. I accepted on the condition that the frontend could be really good, and had it check that before agreeing.
- **Commits:**
- **Looking back:**

## Anything else

Optional: known limitations, shortcuts you took because of the five-day window, or what you'd build next.
