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
# Optional extras (each prompted interactively; force with env vars):
#   CLAUDE_BRAIN_PLUGINS=1|0   enable the third-party plugin bundle in settings.json
#                              (everything-claude-code + document-skills — fetched by
#                              Claude Code from their own GitHub marketplaces)
#   CLAUDE_BRAIN_GSD=1|0       install the GSD project workflow (npx get-shit-done-cc)
# Non-interactive runs (CI, curl|bash) default to NO for both.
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

# ask <question> — returns 0 on yes. Only prompts on a TTY; otherwise defaults to no.
ask() {
  local q="$1" reply
  if [ -t 0 ]; then
    read -r -p "  $q [y/N] " reply
    [[ "$reply" =~ ^[Yy] ]]
  else
    return 1
  fi
}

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
hdr "1/4  Installing Claude Code config"
install_file "$SRC/claude/CLAUDE.md"            "$CLAUDE_DIR/CLAUDE.md"
install_file "$SRC/claude/statusline.py"        "$CLAUDE_DIR/statusline.py"
install_file "$SRC/claude/hooks/route-check.js" "$CLAUDE_DIR/hooks/route-check.js"
chmod +x "$CLAUDE_DIR/hooks/route-check.js" || true

# Choose the settings variant. The plugin bundle enables THIRD-PARTY code
# (everything-claude-code + Anthropic document-skills) that Claude Code will fetch
# from their own GitHub marketplaces — opt-in, never silent.
SETTINGS_SRC="$SRC/claude/settings.json"
case "${CLAUDE_BRAIN_PLUGINS:-ask}" in
  1) SETTINGS_SRC="$SRC/claude/settings.plugins.json" ;;
  0) : ;;
  *)
    say "Optional: enable the plugin bundle (everything-claude-code workflows/agents +"
    say "Anthropic document-skills)? Claude Code fetches these from their own GitHub"
    say "repos on first run — review them first if unsure (docs/dependencies.md)."
    if ask "Enable the plugin bundle?"; then
      SETTINGS_SRC="$SRC/claude/settings.plugins.json"
    else
      say "skipped — enable later by merging claude/settings.plugins.json"
    fi
    ;;
esac

# settings.json: don't clobber an existing one — it may hold your own config.
if [ -e "$CLAUDE_DIR/settings.json" ]; then
  install_file "$SETTINGS_SRC" "$CLAUDE_DIR/settings.json.claude-brain-new"
  say "NOTE: you already have settings.json — installed ours as settings.json.claude-brain-new."
  say "      Merge the 'hooks' + 'statusLine' (and any plugin) blocks by hand."
else
  install_file "$SETTINGS_SRC" "$CLAUDE_DIR/settings.json"
fi

# settings.local.json: only seed if absent (it's per-machine + gitignored).
if [ ! -e "$CLAUDE_DIR/settings.local.json" ]; then
  install_file "$SRC/claude/settings.local.json.example" "$CLAUDE_DIR/settings.local.json"
else
  say "kept your existing settings.local.json"
fi

# --- 2. the vault: ~/brain --------------------------------------------------
hdr "2/4  Installing the brain vault"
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

# --- 3. optional: GSD project workflow ---------------------------------------
hdr "3/4  Optional: GSD project workflow"
GSD_WANTED=0
case "${CLAUDE_BRAIN_GSD:-ask}" in
  1) GSD_WANTED=1 ;;
  0) say "skipped (CLAUDE_BRAIN_GSD=0)" ;;
  *)
    say "GSD (get-shit-done) adds a structured plan -> execute -> verify project workflow"
    say "(/gsd-new-project, /gsd-plan-phase, /gsd-execute-phase, ...). It is a third-party"
    say "npm package installed via npx — review it first if unsure (docs/dependencies.md)."
    if ask "Install GSD now (npx get-shit-done-cc)?"; then GSD_WANTED=1; else say "skipped — install later with: npx get-shit-done-cc"; fi
    ;;
esac
if [ "$GSD_WANTED" = 1 ]; then
  if command -v npx >/dev/null 2>&1; then
    if npx --yes get-shit-done-cc; then
      say "GSD installed"
    else
      say "GSD install failed — run 'npx get-shit-done-cc' manually later (non-fatal)"
    fi
  else
    say "npx not found — install Node.js, then run: npx get-shit-done-cc"
  fi
fi

# --- 4. done ----------------------------------------------------------------
hdr "4/4  Done"
say "Next steps:"
say "  1. (Optional) more plugins + details: docs/dependencies.md (/plugin in Claude Code)"
say "  2. (Optional) add an MCP server from mcp/ (e.g. Exa web search)"
say "  3. If you had an existing settings.json, merge in the hooks/statusLine blocks"
say "  4. Start a session and run /brain"
if [ -d "$BACKUP_ROOT" ]; then
  say "Backups of anything replaced: $BACKUP_ROOT"
fi
echo
