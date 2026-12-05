#!/bin/sh
# Copies every transcript of this project, subagents included, into an ignored folder for scrubbing.
transcript=$(jq -r '.transcript_path // empty')
src=$(dirname "$transcript")
[ -d "$src" ] || exit 0
dest="$CLAUDE_PROJECT_DIR/.session-logs/raw"
mkdir -p "$dest"
cd "$src" || exit 0
find . \( -name '*.jsonl' -path './*.jsonl' -o -path './*/subagents/*.jsonl' \) -type f | while IFS= read -r f; do
  mkdir -p "$dest/$(dirname "$f")" && cp "$f" "$dest/$f"
done
