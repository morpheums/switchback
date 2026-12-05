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

## Tidewave and the keyed server

Tidewave is plugged into the dev endpoint and answers on port 4000. It does not yet refuse requests on a server that has an API key configured (design section 8). Until the build adds that, do not point an agent session at the keyed server on port 4001.
