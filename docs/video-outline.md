# Video outline

This replaces section 11 of `docs/superpowers/specs/2026-12-05-switchback-design.md`, which stays as approved. The table is section 9 of `docs/superpowers/specs/2026-12-06-evidence-and-editor-design.md`, word for word. The owner cuts it.

| Time | Shows |
|---|---|
| 0:00 | Title, stack, tier, and the line "Switchback does not take your word for it" |
| 0:08 | **Skill profile** from a GitHub username or a CV; estimates until confirmed |
| 0:30 | Goal from a pasted job ad. **Gap analysis** with generic skip credit |
| 0:50 | **Agent feature:** the check. One answer shown, one not. Hours and the finish date move; the banner says why |
| 1:25 | **Learning path:** order, hours, sessions. One argued reorder |
| 1:45 | **Progress check** from the editor: the terminal on the left, the page updating on the right |
| 2:10 | **When the LLM fails:** a fault during a check, the retry notice, nothing recorded. No key: rows read "generic estimate", and the editor path still works |
| 2:35 | Extensions, each labelled. Evaluation numbers, tests and CI |

## Setup per shot

The demo controls are on `/dev/demo` (`dev_support/switchback_web/live/demo_live.ex`): the fault switch (timeout, 500, 429, garbage) and the clock, which moves today forward by days. "Keyed" means `ANTHROPIC_API_KEY` is set in the owner's own terminal; "keyless" means it is not.

| Time | Learner state | Server | Demo control |
|---|---|---|---|
| 0:00 | None | Either | None |
| 0:08 | New learner; GitHub username or the chosen CV, nothing confirmed yet | Keyed | None |
| 0:30 | Profile confirmed; goal set by pasting the chosen job ad | Keyed | None |
| 0:50 | Gap with a skip credit on a step; the check run on the chosen account, one answer that shows the skill and one that does not | Keyed | Fault switch off |
| 1:25 | Path built, finish date visible; one reorder argued with the coach | Keyed | None |
| 1:45 | Same learner, a session due today | Keyed or keyless: the editor path needs no key | None, or the clock if no session is due |
| 2:10 | Same learner; a check started, then the keyless tab for the rows | Keyed for the fault, then keyless | Fault switch on timeout or 500 before the check; switch off after |
| 2:35 | Same learner | Either | None |

Editor shot (1:45): the terminal runs Claude Code connected to `/mcp`, started from a scratch folder. Copy the command from the account menu's "Connect your coding agent" and run it in that folder. Run the prompt by typing `/mcp__switchback__today`, the form the owner's live run confirmed on 2026-12-08. To shoot it in VS Code instead, open that folder in VS Code and click "Open in VS Code" on Progress: Claude Code's tab opens with the prompt typed in, and you press Enter. Either way the session's rules ask the agent to open the exercise folder in VS Code with `code -n`.

## Recording notes still in force

- Latency decides the model and the effort. The outline needs about a dozen coach calls in about a minute of screen time, so choose `COACH_MODEL` and effort from the latency measured by `mix switchback.smoke`. Import with a GitHub token or a warm cache.
- The keyed and keyless servers share one database file and one cookie, so the second tab shows the same learner without a restart.

## Anti-goal

A piece that is rough on Tuesday is left out of the recording. The owner makes the cut. A half-finished piece in the video is worse than a missing one.
