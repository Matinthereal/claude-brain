#!/usr/bin/env bash
#
# test-install.sh — exercises the installer's three critical scenarios in a
# throwaway sandbox. Run from anywhere:  ./tests/test-install.sh
#
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT

PASS=0; FAIL=0
ok()   { PASS=$((PASS+1)); printf '  \033[32mPASS\033[0m %s\n' "$*"; }
bad()  { FAIL=$((FAIL+1)); printf '  \033[31mFAIL\033[0m %s\n' "$*"; }
check() { # check <description> <command...>
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then ok "$desc"; else bad "$desc"; fi
}

run_install() { # run_install <suffix>
  CLAUDE_DIR="$SANDBOX/$1/.claude" \
  BRAIN_DIR="$SANDBOX/$1/brain" \
  BACKUP_BASE="$SANDBOX/$1/backups" \
  HOME="$SANDBOX/$1" \
  bash "$SRC/install.sh"
}

echo "== 1. fresh install =="
run_install t1 >/dev/null
check "settings.json installed"        test -f "$SANDBOX/t1/.claude/settings.json"
check "route-check hook installed"     test -x "$SANDBOX/t1/.claude/hooks/route-check.js"
check "statusline installed"           test -f "$SANDBOX/t1/.claude/statusline.py"
check "vault CLAUDE.md installed"      test -f "$SANDBOX/t1/brain/CLAUDE.md"
check "all 7 skills installed"         test "$(ls "$SANDBOX/t1/brain/.claude/skills" | wc -l)" -eq 7
check "vault git-initialised"          test -d "$SANDBOX/t1/brain/.git"
check "no backups created on fresh"    test ! -d "$SANDBOX/t1/backups"

echo "== 2. idempotent re-run =="
run_install t1 >/dev/null
check "re-run exits 0 (idempotent)"    true
check "existing settings.json kept"    test -f "$SANDBOX/t1/.claude/settings.json"
check "ours parked as .claude-brain-new" test -f "$SANDBOX/t1/.claude/settings.json.claude-brain-new"

echo "== 3. existing vault is preserved =="
mkdir -p "$SANDBOX/t3/brain/projects"
echo "PRECIOUS" > "$SANDBOX/t3/brain/projects/real-note.md"
echo "MY MEMORY" > "$SANDBOX/t3/brain/MEMORY.md"
run_install t3 >/dev/null
check "user note untouched"            grep -q PRECIOUS "$SANDBOX/t3/brain/projects/real-note.md"
check "user MEMORY.md untouched"       grep -q "MY MEMORY" "$SANDBOX/t3/brain/MEMORY.md"
check "system skills still installed"  test -f "$SANDBOX/t3/brain/.claude/skills/checkpoint/SKILL.md"
check "example notes NOT injected"     test ! -f "$SANDBOX/t3/brain/projects/example-webapp.md"

echo "== 4. opt-in extras =="
check "non-interactive default: plugins NOT enabled" \
  bash -c "! grep -q enabledPlugins '$SANDBOX/t1/.claude/settings.json'"
CLAUDE_DIR="$SANDBOX/t4/.claude" BRAIN_DIR="$SANDBOX/t4/brain" BACKUP_BASE="$SANDBOX/t4/backups" \
  HOME="$SANDBOX/t4" CLAUDE_BRAIN_PLUGINS=1 CLAUDE_BRAIN_GSD=0 bash "$SRC/install.sh" >/dev/null
check "CLAUDE_BRAIN_PLUGINS=1: plugin bundle enabled" \
  grep -q enabledPlugins "$SANDBOX/t4/.claude/settings.json"
check "plugin settings variant is valid JSON" \
  python3 -m json.tool "$SANDBOX/t4/.claude/settings.json"

echo "== 5. uninstall =="
CLAUDE_DIR="$SANDBOX/t1/.claude" HOME="$SANDBOX/t1" bash "$SRC/uninstall.sh" >/dev/null
check "hook removed"                   test ! -e "$SANDBOX/t1/.claude/hooks/route-check.js"
check "parked settings removed"        test ! -e "$SANDBOX/t1/.claude/settings.json.claude-brain-new"
check "vault NOT deleted"              test -d "$SANDBOX/t1/brain"

echo
printf '%d passed, %d failed\n' "$PASS" "$FAIL"
exit "$((FAIL > 0 ? 1 : 0))"
