#!/usr/bin/env bash
#
# claude-brain uninstaller / restore
# ----------------------------------
# Removes the config files this project installed into ~/.claude, and optionally
# restores the most recent backup made by install.sh.
#
# It NEVER deletes your brain vault (~/brain) — your notes are yours. Remove it by
# hand if you really want to.
#
# Overrides:  CLAUDE_DIR=... ./uninstall.sh
#
set -euo pipefail

CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
BACKUP_ROOT="$HOME/.claude-brain-backups"

say()  { printf '  %s\n' "$*"; }
hdr() { printf '\n\033[1m%s\033[0m\n' "$*"; }

hdr "claude-brain uninstaller"

# Remove the files we install (leave anything we never touched).
for f in \
  "$CLAUDE_DIR/hooks/route-check.js" \
  "$CLAUDE_DIR/settings.json.claude-brain-new"
do
  if [ -e "$f" ]; then rm -f "$f" && say "removed $f"; fi
done

say "NOTE: statusline.py, CLAUDE.md and settings.json were left in place in case you edited"
say "      them. Restore a backup below to revert them, or delete by hand."

# Offer to restore the latest backup.
if [ -d "$BACKUP_ROOT" ]; then
  latest="$(ls -1d "$BACKUP_ROOT"/*/ 2>/dev/null | sort | tail -1 || true)"
  if [ -n "${latest:-}" ]; then
    hdr "Latest backup found: $latest"
    say "To restore it, copy its contents back into your home directory:"
    say "  cp -a \"${latest}.\" \"\$HOME/\""
    say "(Left as a manual step so you can review it first.)"
  fi
fi

hdr "Your vault at \$HOME/brain was NOT touched."
echo
