#!/bin/bash
# Pull the live Claude Code status line back into this repo.
#
# install.sh pushes repo -> ~/.claude. This is the inverse: it copies the
# live ~/.claude/statusline-command.sh into the repo's statusline.sh so edits
# made in place can be committed. Run before committing if you edit the live
# file directly.

set -euo pipefail

REPO_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
LIVE="$CLAUDE_DIR/statusline-command.sh"
DEST="$REPO_DIR/statusline.sh"

[ -f "$LIVE" ] || { echo "monoline: no live status line at $LIVE" >&2; exit 1; }

if cmp -s "$LIVE" "$DEST"; then
  echo "monoline: already in sync — nothing to do."
  exit 0
fi

cp "$LIVE" "$DEST"
chmod +x "$DEST"
echo "monoline: synced $LIVE -> $DEST"
git -C "$REPO_DIR" --no-pager diff --stat -- statusline.sh 2>/dev/null || true
