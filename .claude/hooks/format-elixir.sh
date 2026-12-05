#!/bin/sh
# Formats the Elixir file an agent just edited, from that file's own checkout so worktrees work.
f=$(jq -r '.tool_response.filePath // .tool_input.file_path // empty')
case "$f" in
  *.ex | *.exs | *.heex) ;;
  *) exit 0 ;;
esac
root=$(git -C "$(dirname "$f")" rev-parse --show-toplevel) || exit 0
cd "$root" && mix format "$f"
