#!/usr/bin/env bash
# update.sh — re-deploy the Tsukai skill + hooks to the current VERSION.
#
# Preserves config and hook registrations (the registered command paths are unchanged — only the
# deployed files are refreshed). Use --reconfigure to also re-run the install wizard.
# macOS bash 3.2 safe.
#
# Usage: ./update.sh [--reconfigure]
# version: 0.2.0

set -uo pipefail
TSK_SRC_ROOT="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib.sh
. "$TSK_SRC_ROOT/lib.sh"

tsk_require_jq || exit 1

RECONFIGURE=0
for arg in "$@"; do
  case "$arg" in
    --reconfigure) RECONFIGURE=1 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

if [ ! -f "$TSK_VERSION_FILE" ] && [ ! -d "$TSK_SKILL_DEST" ]; then
  echo "Tsukai does not appear to be installed. Run ./install.sh first." >&2
  exit 1
fi

OLD="$(cat "$TSK_VERSION_FILE" 2>/dev/null || echo 'unknown')"
NEW="$(cat "$TSK_SRC_ROOT/VERSION")"

tsk_deploy
echo "✓ Re-deployed skill + hooks (idempotent). Version: $OLD → $NEW"
echo "  Config and hook registrations preserved."

if [ "$RECONFIGURE" -eq 1 ]; then
  echo "→ Re-running the configuration wizard…"
  exec "$TSK_SRC_ROOT/install.sh"
fi
