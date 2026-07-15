#!/usr/bin/env bash
#
# claude-brain installer
# ----------------------
# Installs the Claude Code config into ~/.claude and the brain vault into ~/brain.
# Safe and idempotent:
#   - backs up anything it would overwrite (timestamped, under ~/.claude-brain-backups/)
#   - NEVER touches your existing vault notes — if ~/brain already exists, only the
#     system files (skills, templates, scripts) are installed/refreshed.
#   - re-running is safe.
#
# Overrides:  CLAUDE_DIR=... BRAIN_DIR=... BACKUP_BASE=... ./install.sh
#
set -euo pipefail

# --- resolve paths ----------------------------------------------------------
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
BRAIN_DIR="${BRAIN_DIR:-$HOME/brain}"
BACKUP_BASE="${BACKUP_BASE:-$HOME/.claude-brain-backups}"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_ROOT="$BACKUP_BASE/$STAMP"

say() { printf '  %s\n' "$*"; }
hdr() { printf '\n\033[1m%s\033[0m\n' "$*"; }

# Back up a path (file or dir) into the timestamped backup root, preserving structure.
backup() {
  local target="$1"
  [ -e "$target" ] || return 0
  local rel="${target#"$HOME"/}"   # strip $HOME prefix when present
  rel="${rel#/}"                    # …and any leading slash for out-of-home paths
  local dest="$BACKUP_ROOT/$rel"
  mkdir -p "$(dirname "$dest")"
  cp -a "$target" "$dest"
  say "backed up $target"
}

# Copy a source file to a dest, backing up the dest first if it differs.
install_file() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [ -e "$dest" ] && ! cmp -s "$src" "$dest"; then
    backup "$dest"
  fi
  cp -a "$src" "$dest"
  say "installed $dest"
}

hdr "claude-brain installer"
say "source:     $SRC"
say "config  ->  $CLAUDE_DIR"
say "vault   ->  $BRAIN_DIR"
say "backups ->  $BACKUP_ROOT (only if something is replaced)"

# --- 1. global config: ~/.claude -------------------------------------------
hdr "1/3  Installing Claude Code config"
install_file "$SRC/claude/CLAUDE.md"            "$CLAUDE_DIR/CLAUDE.md"
install_file "$SRC/claude/statusline.py"        "$CLAUDE_DIR/statusline.py"
install_file "$SRC/claude/hooks/route-check.js" "$CLAUDE_DIR/hooks/route-check.js"
chmod +x "$CLAUDE_DIR/hooks/route-check.js" || true

# settings.json: don't clobber an existing one — it may hold your own config.
if [ -e "$CLAUDE_DIR/settings.json" ]; then
  install_file "$SRC/claude/settings.json" "$CLAUDE_DIR/settings.json.claude-brain-new"
  say "NOTE: you already have settings.json — installed ours as settings.json.claude-brain-new."
  say "      Merge the 'hooks' + 'statusLine' blocks into your settings.json by hand."
else
  install_file "$SRC/claude/settings.json" "$CLAUDE_DIR/settings.json"
fi

# settings.local.json: only seed if absent (it's per-machine + gitignored).
if [ ! -e "$CLAUDE_DIR/settings.local.json" ]; then
  install_file "$SRC/claude/settings.local.json.example" "$CLAUDE_DIR/settings.local.json"
else
  say "kept your existing settings.local.json"
fi

# --- 2. the vault: ~/brain --------------------------------------------------
hdr "2/3  Installing the brain vault"
if [ ! -d "$BRAIN_DIR" ]; then
  say "no vault found — installing the full starter vault"
  mkdir -p "$BRAIN_DIR"
  cp -a "$SRC/brain/." "$BRAIN_DIR/"
  say "installed starter vault at $BRAIN_DIR"
  if [ ! -d "$BRAIN_DIR/.git" ] && command -v git >/dev/null 2>&1; then
    if ( cd "$BRAIN_DIR" && git init -q && git add -A && git commit -qm "init brain vault" ) 2>/dev/null; then
      say "initialised the vault as a git repo"
    else
      say "(vault git repo created but not committed — set git user.name/user.email, then commit)"
    fi
  fi
else
  say "existing vault found — refreshing SYSTEM files only, leaving your notes untouched"
  # system files that are safe to (re)install
  install_file "$SRC/brain/scripts/vault-check.py" "$BRAIN_DIR/scripts/vault-check.py"
  for s in brain checkpoint decision doc log-bug newproject vault-lint; do
    install_file "$SRC/brain/.claude/skills/$s/SKILL.md" "$BRAIN_DIR/.claude/skills/$s/SKILL.md"
  done
  for t in daily debug decision knowledge project; do
    install_file "$SRC/brain/templates/$t.md" "$BRAIN_DIR/templates/$t.md"
  done
  # CLAUDE.md / MEMORY.md: only seed if absent (never overwrite your live ones)
  [ -e "$BRAIN_DIR/CLAUDE.md" ] || install_file "$SRC/brain/CLAUDE.md" "$BRAIN_DIR/CLAUDE.md"
  [ -e "$BRAIN_DIR/MEMORY.md" ] || install_file "$SRC/brain/MEMORY.md" "$BRAIN_DIR/MEMORY.md"
  say "left projects/ decisions/ debug/ knowledge/ daily/ and existing CLAUDE.md/MEMORY.md as-is"
fi

# --- 3. done ----------------------------------------------------------------
hdr "3/3  Done"
say "Next steps:"
say "  1. (Optional) install the plugins in docs/dependencies.md via /plugin"
say "  2. (Optional) add an MCP server from mcp/ (e.g. Exa web search)"
say "  3. If you had an existing settings.json, merge in the hooks/statusLine blocks"
say "  4. Start a session and run /brain"
if [ -d "$BACKUP_ROOT" ]; then
  say "Backups of anything replaced: $BACKUP_ROOT"
fi
echo
