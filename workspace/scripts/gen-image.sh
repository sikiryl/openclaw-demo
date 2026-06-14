#!/bin/sh
# Wrapper for executor — always runs on gateway, outputs path to stdout.
# Usage: sh /home/node/.openclaw/workspace/scripts/gen-image.sh "English prompt here"
set -eu
PROMPT="${1:-}"
if [ -z "$PROMPT" ]; then
  echo "ERROR: missing prompt" >&2
  exit 1
fi
exec node /home/node/.openclaw/workspace/scripts/ollama-image.mjs "$PROMPT"
