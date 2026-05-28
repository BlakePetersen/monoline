#!/bin/bash
# Install monoline as the Claude Code status line.
#
# Copies statusline.sh to ~/.claude/ and wires the `statusLine` entry into
# ~/.claude/settings.json (preserving every other setting). Idempotent.

set -euo pipefail

SRC_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
DEST="$CLAUDE_DIR/statusline-command.sh"
SETTINGS="$CLAUDE_DIR/settings.json"

command -v jq >/dev/null 2>&1 || { echo "monoline: jq is required (brew install jq)" >&2; exit 1; }

mkdir -p "$CLAUDE_DIR"
cp "$SRC_DIR/statusline.sh" "$DEST"
chmod +x "$DEST"
echo "monoline: installed script -> $DEST"

# Seed settings.json if absent.
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"

# Merge the statusLine block without clobbering existing settings.
tmp=$(mktemp)
jq '.statusLine = {
      "type": "command",
      "command": "bash ~/.claude/statusline-command.sh",
      "padding": 0
    }' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
echo "monoline: wired statusLine into $SETTINGS"
echo "monoline: done — open a new Claude Code prompt to see it."
