#!/bin/sh
# Connect Claude Code to applemaild, my mail server (docs/agents.md). Claude
# Code keeps its MCP servers in a file it writes itself, so the entry is added
# through its CLI. Only the personal profile gets it: the mailbox holds private
# mail. The token is not copied: Claude Code asks `applemaild token` for it.
set -eu

BIN="$HOME/.local/bin/applemaild"
profile="$HOME/.claude-personal"

[ -d "$profile" ] || exit 0
if [ ! -x "$BIN" ] || ! command -v claude >/dev/null; then
  echo "mail: applemaild or claude is missing, Claude Code is not connected to mail"
  exit 0
fi
if CLAUDE_CONFIG_DIR="$profile" claude mcp get applemaild >/dev/null 2>&1; then
  exit 0
fi
CLAUDE_CONFIG_DIR="$profile" claude mcp add-json --scope user applemaild \
  "{\"type\":\"http\",\"url\":\"http://127.0.0.1:8025/mcp\",\"headersHelper\":\"$BIN token --header\"}"
