#!/usr/bin/env bash
# uninstall.sh — remove the Tsukai toolkit.
#
# Removes the deployed skill + hooks, strips the Tsukai hook entries from every settings file we
# registered into (global + any per-repo settings.local.json), and prompts before removing the
# config/cache and the kado-tsukai MCP server entry.
# macOS bash 3.2 safe.
#
# Usage: ./uninstall.sh [--yes]   (--yes: assume "yes" to the optional removals)
# version: 0.2.0

set -uo pipefail
TSK_SRC_ROOT="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib.sh
. "$TSK_SRC_ROOT/lib.sh"

tsk_require_jq || exit 1

ASSUME_YES=0
for arg in "$@"; do
  case "$arg" in
    --yes|-y) ASSUME_YES=1 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

confirm() { # confirm <prompt> ; returns 0 for yes
  [ "$ASSUME_YES" -eq 1 ] && return 0
  printf '%s [y/N]: ' "$1" >&2
  IFS= read -r _a </dev/tty 2>/dev/null || _a=""
  case "$_a" in y|Y|yes) return 0 ;; *) return 1 ;; esac
}

# --- 1. strip hook entries from every registered settings file ---
REG="$TSK_DIR/registered-settings.list"
if [ -f "$REG" ]; then
  while IFS= read -r sf; do
    [ -n "$sf" ] || continue
    [ -f "$sf" ] || continue
    tsk_remove_hook "$sf" "$TSK_COMMIT_CMD"
    tsk_remove_hook "$sf" "$TSK_RECAP_CMD"
    echo "✓ Stripped Tsukai hooks from $sf"
  done < "$REG"
else
  # Fallback: at least clean the global settings file.
  tsk_remove_hook "$TSK_SETTINGS_GLOBAL" "$TSK_COMMIT_CMD"
  tsk_remove_hook "$TSK_SETTINGS_GLOBAL" "$TSK_RECAP_CMD"
  echo "✓ Stripped Tsukai hooks from $TSK_SETTINGS_GLOBAL"
fi

# --- 2. remove deployed artifacts ---
rm -rf "$TSK_SKILL_DEST" 2>/dev/null
rm -rf "$TSK_HOOKS_DEST" 2>/dev/null
echo "✓ Removed deployed skill + hooks"

# --- 3. optional: MCP server entry ---
KSERVER="$(tsk_cfg_file_get "$TSK_GLOBAL_CFG" kadoServer)"; [ -n "$KSERVER" ] || KSERVER="kado-tsukai"
if [ -n "$(jq -r --arg n "$KSERVER" '.mcpServers[$n] // empty' "$TSK_MCP_FILE" 2>/dev/null)" ]; then
  if confirm "Remove the '$KSERVER' MCP server entry from $TSK_MCP_FILE (contains your token)?"; then
    tsk_remove_mcp "$KSERVER"; echo "✓ Removed mcpServers.$KSERVER"
  else
    echo "• Kept mcpServers.$KSERVER"
  fi
fi

# --- 4. optional: config + cache ---
if [ -d "$TSK_DIR" ] || [ -d "$TSK_CACHE" ]; then
  if confirm "Remove Tsukai config + cache ($TSK_DIR, $TSK_CACHE)?"; then
    rm -rf "$TSK_DIR" "$TSK_CACHE" 2>/dev/null
    echo "✓ Removed config + cache"
  else
    echo "• Kept config + cache"
  fi
fi

echo ""
echo "Uninstalled. Other hooks and MCP servers were left untouched."
