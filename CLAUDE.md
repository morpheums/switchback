@AGENTS.md

# Switchback: standing directions for the agent

This is a solo hackathon entry built by a coding agent. The owner is away while you work. Do not wait for them.

## What to build

The approved design is `docs/superpowers/specs/2026-12-05-switchback-design.md`. Read it in full before anything else. The product and architecture are settled: do not restart brainstorming. The look is not frozen: `docs/design/learning-path.html` was made with an older impeccable, so it gets a fresh impeccable pass, and the designer agent's UI/UX improvements are built in. After that pass, the revised `docs/design/learning-path.html` is the look.

An approved addition is `docs/superpowers/specs/2026-12-06-evidence-and-editor-design.md` (6 Dec). Read it after the first design. Where the two disagree, the addition wins. It is settled too: build it in the order of its section 4.

## First run

1. If you can see a skill that is not superpowers, impeccable, agent-comment-lint, nazgul or built into Claude Code, do not use it, and note its name in `docs/owner-todo.md`.
2. Carry out section 14 of the design, steps 4 to 7: install Elixir, generate the Phoenix app into this folder (it already holds `docs/`, `PRODUCT.md` and this file), copy the kit files, make the first commit with D1 in the work log, commit the design files, create the private GitHub repo and push, then run the one-hour spike and record its result in the work log.
3. On the GitHub repo, switch off squash and rebase merging so every merge keeps history: `gh repo edit --enable-squash-merge=false --enable-rebase-merge=false`.
4. After the app is generated, add the line `@AGENTS.md` at the top of this file.
5. Start the build loop yourself: use the `nazgul:init` skill, then the `nazgul:start` skill with `--yolo` and this objective: "Build Switchback as specified in docs/superpowers/specs/2026-12-05-switchback-design.md, in the priority order of its section 9. Follow CLAUDE.md." If you cannot start those skills, note it in `docs/owner-todo.md` and do the work with the superpowers `writing-plans` and `subagent-driven-development` skills instead.

## The build loop

The build runs under Nazgul, the owner's public autonomous-loop plugin.

- The approved design is the objective. Nazgul's planning and documents derive from it. They do not re-decide the product or the architecture. The look changes only through the impeccable pass and the designer's accepted improvements.
- Use Nazgul's balanced model routing: cheaper models for implementation and most reviews.
- Reviews run per group, never per task. The planner cuts one group per stage of the design's section 9 priorities, about eight to ten groups for the whole build, and says so in the plan. For the addition, one group per piece of its section 4, five in all.
- Merges are plain merge commits. Never squash or rebase, and never force push.
- Nazgul's decision records do not replace the hackathon work log. `.worklog/README.md` and the `Decision: Dn` trailers still apply.
- Before committing a Nazgul state or log file, check it holds no home-folder paths, emails or tokens. If it does, keep it out of git.
- When the design's priorities are done, run the review in section 7 of the design and fix what it finds.

## Working unattended

- Decide from the design. Where it is silent, choose the simpler option, and record a decision in the work log if it matters.
- If something needs the owner (the live API check, a look at a screen, a rule question), add it to `docs/owner-todo.md` and move to the next task. Never stop to wait.
- Log every judgment call you make without asking in `docs/agent-decisions.md`: the call, why, and how to reverse it. Choose the better option, not the easier one.
- If a task fails twice, write what you tried in `docs/owner-todo.md`, skip it and continue.
- Commit after every task and push to `origin` often.

## Already authorised

- Installing Elixir, Erlang, Hex and the Phoenix installer with Homebrew and Mix.
- Creating a private GitHub repo named `switchback` under the owner's account with `gh`, and pushing to it.
- Commit author email, for this repo only: `18014670+morpheums@users.noreply.github.com`.

## Never

- Rewrite history: no force push, rebase, squash, or amending a pushed commit. This is a hackathon rule.
- Make the repo public, deploy it, or publish anything.
- Read, print, store or set an API key. Tests use stubbed HTTP. The owner runs the keyed server themselves.
- Write or delete outside this folder, apart from the installs above.
- Write product code in any stack other than Elixir. This is a hackathon rule.

## Hackathon bookkeeping

- Work log: `.worklog/README.md`, under 200 lines. Log each decision in the commit that first carries it out. End that commit's message with `Decision: Dn` on the last line, after the co-author line.
- Comments: one line, and only where the why is not obvious. agent-comment-lint checks `.ex` and `.exs` files but not `.heex`. The generator's files carry multi-line comment blocks: when you edit one of those files, cut its comment blocks down to the rule.
- Library calls come from current docs (Tidewave `get_docs`, hexdocs), never from memory.
