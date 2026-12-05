# Owner to-do

Things the build agent could not settle alone. Newest at the bottom.

## Build profile is not fully clean

The first build session could see skills beyond superpowers, impeccable, agent-comment-lint, nazgul and the Claude Code built-ins. None of them was used.

- `anthropic-skills:*` (account skills synced from claude.ai): `built-in-browser`, `chrome-browser`, `cierre-mes`, `computer-use`, `deep-research`, `docs`, `docx`, `google-workspace`, `import-memory`, `morning`, `pdf`, `pptx`, `skill-creator`, `xlsx`.
- `dataviz`: could not tell whether it is built in. Not used.
- Tool servers also present and unused: `claude-artifacts`, `easel`, `claude-platform` docs.
- The global instructions file from the everyday profile was loaded into the session as well as this repo's `CLAUDE.md`. It names a slide-deck skill and a personal knowledge base.

All of these names appear in the session transcripts, so the scrub list for the session logs (design section 8) needs them.

## Nazgul runs in local mode

- Its ignore block also ignores `.mcp.json`, but the design (section 8) wants a tracked `.mcp.json` that registers Tidewave. Decide whether to force-add that file or drop it from the submitted agent files.
- Local mode keeps Nazgul's plan, task and review records out of git. The work log and the commit history are then the only build record judges see.
- Discovery generated nine reviewers that must all approve each task. If reviews run slow, the dependency, performance and accessibility reviewers are the cheapest to disable.
