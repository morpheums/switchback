# Owner to-do

Things the build agent could not settle alone. Newest at the bottom.

## Build profile is not fully clean

The first build session could see skills beyond superpowers, impeccable, agent-comment-lint, nazgul and the Claude Code built-ins. None of them was used.

- `anthropic-skills:*` (account skills synced from claude.ai): `built-in-browser`, `chrome-browser`, `cierre-mes`, `computer-use`, `deep-research`, `docs`, `docx`, `google-workspace`, `import-memory`, `morning`, `pdf`, `pptx`, `skill-creator`, `xlsx`.
- `dataviz`: could not tell whether it is built in. Not used.
- Tool servers also present and unused: `claude-artifacts`, `easel`, `claude-platform` docs.
- The global instructions file from the everyday profile was loaded into the session as well as this repo's `CLAUDE.md`. It names a slide-deck skill and a personal knowledge base.

All of these names appear in the first session's transcript, so the scrub list for the session logs (design section 8) needs them.

Fix, in the build profile's own `settings.json` (outside this repo), then restart the session:

- `"syncClaudeAiSkills": false` and `"syncClaudeAiPlugins": false` stop the account sync.
- `"claudeMdExcludes"` with the absolute path of the everyday global instructions file stops it loading.
- Unverified: `"disableArtifact": true` for the artifacts server. Toggle off any server still listed in `/mcp`.
- A `design` plugin with connector servers also synced in during the first session. Delete it from the profile's `plugins/synced/` folder if it survives the restart.

## Nazgul runs in local mode

- Its ignore block also ignores `.mcp.json`. The file that registers Tidewave was force-added, so it is tracked as the design wants.
- Local mode keeps Nazgul's plan, task and review records out of git. The work log and the commit history are then the only build record judges see.
- Discovery generated nine reviewers that must all approve each task. If reviews run slow, the dependency, performance and accessibility reviewers are the cheapest to disable.

## Tidewave

Restart the session to load Tidewave, then run `/nazgul:start --yolo`. It only connects while the dev server is running on port 4000, and it answers 403 on a server that has `ANTHROPIC_API_KEY` set.

## Session logs

- `elixir scripts/scrub_session_logs.exs` turns `.session-logs/raw/` into `.session-logs/scrubbed/` and fails if a home path, email, key pattern or listed term is left. The whole folder is git-ignored so no agent can commit a transcript by accident.
- Before submission: read the scrubbed copies, add anything private you spot to `.session-logs/scrub-terms.txt` (never committed), run the script again, then `git add -f .session-logs/scrubbed`. A commit cannot be taken back.
- The first session listed the neighbouring project folders. Distinctive names are on the terms list; generic ones (single common words) are not, so check that listing by eye.
- The archive hook copies every session of this project and its subagent transcripts. Tool-result side files are not copied.
- Hackathon checklist, agent files: Nazgul runs in local mode, so its config, plan and the generated reviewer agents are not in the repo. To have them reviewed, force-add `.claude/agents/generated/` and the Nazgul plan and config at submission, after checking them for paths.
- Hackathon checklist, plugins: the plugins in use are named only in the build profile outside the repo. The README should list them (superpowers, impeccable, agent-comment-lint, nazgul, security-guidance).
- Rule question for you: your own plugins (nazgul, agent-comment-lint) are allowed only if they are public and other people already use them.
