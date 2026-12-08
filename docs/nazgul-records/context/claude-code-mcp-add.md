# Claude Code MCP facts for TASK-099 (fetched 2026-12-07)

Source: https://code.claude.com/docs/en/mcp, read by two web-fetch agents on 2026-12-07. "Verbatim" marks text quoted from the page. "Summary" marks text that came back only as a model summary and is unverified.

## Adding a remote HTTP server (verbatim)
- Syntax, under "Option 1: Add a remote HTTP server": `claude mcp add --transport http <name> <url>`. The name comes before the URL.
- Header example, verbatim:
  ```
  # Example with Bearer token
  claude mcp add --transport http secure-api https://api.example.com/mcp \
    --header "Authorization: Bearer your-token"
  ```
- "If the instructions also give an API key or token header, pass it with `--header`."
- Scope: "Each command writes to local scope unless you add `--scope project` or `--scope user`."

## Environment variables (verbatim)
- `.mcp.json` supports `${VAR}` and `${VAR:-default}` in a server's `command`, `args`, `env`, `url` or `headers`. Example: `"Authorization": "Bearer ${API_KEY}"`.
- The page does not state whether this applies to a server added with `claude mcp add`, which is stored in `~/.claude.json`.
- These credential names read as empty in a remote server's url and headers: `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN`, `AWS_BEARER_TOKEN_BEDROCK`, `HTTPS_PROXY`, `NPM_TOKEN`, and others introduced with "such as". "A name outside this set, such as `API_KEY`, expands as written."

## Coordinator call for the dialog's command
Use the shell form, which certainly works: the shell expands `$SWITCHBACK_TOKEN` when the command runs, so the token is never typed into the command or shown on screen.
```
export SWITCHBACK_TOKEN="<paste the token>"
claude mcp add --transport http switchback <Endpoint.url()>/mcp --header "Authorization: Bearer $SWITCHBACK_TOKEN"
```
`SWITCHBACK_TOKEN` is not a credential name that reads as empty. Claude Code stores the expanded header in its local-scope config. Say so in agent-decisions.md, since the page does not confirm `${VAR}` expansion for `claude mcp add` servers.

## Prompts (SUMMARY ONLY, unverified)
- "Claude Code lists each MCP prompt as `/servername:promptname (MCP)`. Typing `/mcp__servername__promptname` also runs it."
- With the name `switchback`, the prompt would be listed as `/switchback:today (MCP)` and typed as `/mcp__switchback__today`. The owner's check should note this is unverified.

## /mcp command (verbatim)
- `/mcp` (within Claude Code) checks server status. The panel "shows the tool count next to each connected server". Failure detail appears in the server's detail view under an "Issue:" row.
