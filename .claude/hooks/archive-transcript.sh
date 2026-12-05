#!/bin/sh
# Copies the finished session's transcript into an ignored folder; only scrubbed copies get committed.
input=$(cat)
transcript=$(printf '%s' "$input" | jq -r '.transcript_path // empty')
session=$(printf '%s' "$input" | jq -r '.session_id // empty')
[ -f "$transcript" ] || exit 0
dest="$CLAUDE_PROJECT_DIR/.session-logs/raw"
mkdir -p "$dest" && cp "$transcript" "$dest/${session:-unknown}.jsonl"
