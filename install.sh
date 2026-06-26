#!/usr/bin/env bash
# install.sh — deploy the Tsukai toolkit and run the setup wizard.
#
# Splash → choose scope (global|per-repo) → gather config → wire the kado-tsukai MCP server
# → register the nudge hooks (idempotent). Never generates or fabricates a Kado token.
# macOS bash 3.2 safe.
#
# Usage: ./install.sh [--defaults] [--global|--repo]
#   --defaults : non-interactive; requires an existing global-config (else falls back to prompts).
#                Kado creds via env: TSK_KADO_HOST, TSK_KADO_PORT, TSK_KADO_TOKEN.
# version: 0.2.0

set -uo pipefail
TSK_SRC_ROOT="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib.sh
. "$TSK_SRC_ROOT/lib.sh"

tsk_require_jq || exit 1

WANT_SCOPE=""; INTERACTIVE=1
for arg in "$@"; do
  case "$arg" in
    --defaults) INTERACTIVE=0 ;;
    --global)   WANT_SCOPE="global" ;;
    --repo)     WANT_SCOPE="repo" ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

# --defaults requires a global-config to draw from; otherwise we must prompt.
if [ "$INTERACTIVE" -eq 0 ] && [ ! -f "$TSK_GLOBAL_CFG" ]; then
  echo "Note: --defaults needs an existing global-config ($TSK_GLOBAL_CFG); none found — switching to interactive." >&2
  INTERACTIVE=1
fi

ask() { # ask <prompt> <default>  → echoes answer (stderr prompt; tty read)
  _p="$1"; _d="$2"; _a=""
  if [ "$INTERACTIVE" -eq 0 ]; then printf '%s' "$_d"; return; fi
  printf '%s [%s]: ' "$_p" "$_d" >&2
  IFS= read -r _a </dev/tty 2>/dev/null || _a=""
  [ -z "$_a" ] && _a="$_d"
  printf '%s' "$_a"
}
ask_secret() { # ask_secret <prompt>  → echoes hidden input
  _p="$1"; _a=""
  printf '%s: ' "$_p" >&2
  if [ "$INTERACTIVE" -eq 0 ]; then printf ''; return; fi
  stty -echo 2>/dev/null; IFS= read -r _a </dev/tty 2>/dev/null || _a=""; stty echo 2>/dev/null
  printf '\n' >&2
  printf '%s' "$_a"
}

tsk_splash

# --- 1. scope ---
SCOPE="$WANT_SCOPE"
if [ -z "$SCOPE" ]; then
  if [ "$INTERACTIVE" -eq 0 ]; then SCOPE="global"
  else
    _s="$(ask 'Install scope?  1) global (all projects)   2) this repo only' '1')"
    case "$_s" in 2|repo) SCOPE="repo" ;; *) SCOPE="global" ;; esac
  fi
fi

REPO_ROOT=""; REPO_KEY=""
if [ "$SCOPE" = "repo" ]; then
  REPO_ROOT="$(git -C "$PWD" rev-parse --show-toplevel 2>/dev/null || true)"
  if [ -z "$REPO_ROOT" ]; then
    echo "WARNING: not inside a git repo — falling back to a global install." >&2
    SCOPE="global"
  else
    REPO_KEY="$(tsk_repo_key "$REPO_ROOT")"
  fi
fi

# config + settings targets per scope
if [ "$SCOPE" = "repo" ]; then
  CFG_FILE="$TSK_REPOS_DIR/$REPO_KEY.json"
  SETTINGS_FILE="$REPO_ROOT/.claude/settings.local.json"
else
  CFG_FILE="$TSK_GLOBAL_CFG"
  SETTINGS_FILE="$TSK_SETTINGS_GLOBAL"
fi

# --- 2. gather config (defaults: existing global-config, else built-in) ---
def() { # def <key> : prefill value = global-config value or built-in default
  _v="$(tsk_cfg_file_get "$TSK_GLOBAL_CFG" "$1")"
  [ -n "$_v" ] && { printf '%s' "$_v"; return; }
  tsk_default "$1"
}
INBOX="$(ask 'Inbox path' "$(def inboxPath)")"
DATEF="$(ask 'Filename date format' "$(def dateFormat)")"
CREATEDF="$(ask 'Note created-date format (frontmatter)' "$(def createdFormat)")"
# Note tag prefix is fixed (MiYo/Tsukai/<repo>) — not prompted. extraTags stays configurable.
EXTRA="$(ask 'Extra tags (comma-separated, optional)' "$(def extraTags)")"
KSERVER="$(ask 'Kado MCP server name' "$(def kadoServer)")"
_autodef="$(def autoCapture)"; AUTOA="$(ask 'Auto-capture on notable commits? (true/false)' "$_autodef")"
case "$AUTOA" in true|yes|y|1) AUTO="true" ;; *) AUTO="false" ;; esac
RECAP="$(ask 'Recap mode (bundled|per-commit)' "$(def recapMode)")"
REGEX="$(ask 'Trigger subject regex' "$(def triggerSubjectRegex)")"

# --- 3. deploy artifacts (idempotent) ---
tsk_deploy
echo "✓ Deployed skill → $TSK_SKILL_DEST and hooks → $TSK_HOOKS_DEST (v$(cat "$TSK_SRC_ROOT/VERSION"))"

# --- 4. write config ---
tsk_write_config "$CFG_FILE" "$INBOX" "$DATEF" "$CREATEDF" "$EXTRA" "$KSERVER" "$AUTO" "$RECAP" "$REGEX"
echo "✓ Wrote config → $CFG_FILE ($SCOPE)"

# --- 5. register hooks (idempotent merge) ---
mkdir -p "$(dirname "$SETTINGS_FILE")" 2>/dev/null
tsk_add_hook "$SETTINGS_FILE" "PostToolUse" "Bash" "$TSK_COMMIT_CMD"
tsk_add_hook "$SETTINGS_FILE" "SessionStart" "" "$TSK_RECAP_CMD"
echo "✓ Registered hooks → $SETTINGS_FILE (idempotent)"

# record this settings file so uninstall can strip it cleanly (dedup)
REG="$TSK_DIR/registered-settings.list"
mkdir -p "$TSK_DIR" 2>/dev/null; touch "$REG"
grep -qxF "$SETTINGS_FILE" "$REG" 2>/dev/null || printf '%s\n' "$SETTINGS_FILE" >> "$REG"

# --- 6. wire the kado-tsukai MCP server (one target per host: global ~/.claude.json) ---
KHOST="${TSK_KADO_HOST:-}"; KPORT="${TSK_KADO_PORT:-}"; KTOKEN="${TSK_KADO_TOKEN:-}"
if [ "$INTERACTIVE" -eq 1 ]; then
  KHOST="$(ask 'Kado host/ip' "${KHOST:-127.0.0.1}")"
  KPORT="$(ask 'Kado port' "${KPORT:-23026}")"
  KTOKEN="$(ask_secret 'Kado token (write-scoped, inbox-only; hidden)')"
fi
if [ -n "$KTOKEN" ]; then
  EXISTING="$(tsk_mcp_token "$KSERVER")"
  if [ -n "$EXISTING" ] && [ "$EXISTING" != "$KTOKEN" ]; then
    _c="$(ask "An existing '$KSERVER' token differs — overwrite? (yes/no)" 'no')"
    case "$_c" in yes|y) : ;; *) echo "Kept existing MCP token; skipping MCP write." >&2; KTOKEN="" ;; esac
  fi
fi
if [ -n "$KTOKEN" ]; then
  tsk_write_mcp "$KSERVER" "http://${KHOST:-127.0.0.1}:${KPORT:-23026}/mcp" "$KTOKEN"
  echo "✓ Wrote mcpServers.$KSERVER → $TSK_MCP_FILE (one host target)"
elif [ -n "$(tsk_mcp_token "$KSERVER")" ]; then
  echo "✓ Existing mcpServers.$KSERVER kept in $TSK_MCP_FILE"
else
  echo "⚠ No Kado token provided — MCP server '$KSERVER' not wired. See README \"Kado prerequisite\"."
fi

# --- 7. light reachability check (non-fatal) ---
if command -v curl >/dev/null 2>&1 && [ -n "${KHOST:-}" ]; then
  if curl -s -m 2 -o /dev/null "http://${KHOST:-127.0.0.1}:${KPORT:-23026}/mcp" 2>/dev/null; then
    echo "✓ Something is listening at http://${KHOST:-127.0.0.1}:${KPORT:-23026}/mcp"
  else
    echo "⚠ Kado not reachable yet at http://${KHOST:-127.0.0.1}:${KPORT:-23026}/mcp — start Obsidian/Kado, then open a new session."
  fi
fi

echo ""
echo "Done. Open a NEW Claude Code session to load the skill, hooks, and MCP server."
