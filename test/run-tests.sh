#!/usr/bin/env bash
# run-tests.sh — Tsukai toolkit self-tests (no Kado required).
#
# Exercises the nudge hooks (crafted PostToolUse/SessionStart input) and the install/update/
# uninstall lifecycle against a throwaway HOME and temp git repos. Verifies happy AND failure/
# denial paths (constitution L1 Testing). Pure bash + jq + git; macOS bash 3.2 safe.
#
# Usage: ./test/run-tests.sh   (exit 0 = all pass)

set -uo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"
HOOKS="$SRC/hooks/tomo-tsukai"
command -v jq  >/dev/null 2>&1 || { echo "jq required"; exit 2; }
command -v git >/dev/null 2>&1 || { echo "git required"; exit 2; }

P=0; F=0
ok(){ if [ "$2" = "$3" ]; then echo "  PASS $1"; P=$((P+1)); else echo "  FAIL $1 (got:[$3] want:[$2])"; F=$((F+1)); fi; }
cnt(){ jq --arg c "$1" '[.. | .command? // empty] | map(select(.==$c)) | length' "$2" 2>/dev/null; }
sha1(){ if command -v shasum >/dev/null 2>&1; then shasum; else sha1sum; fi; }

TH="$(mktemp -d)"; TMP="$(mktemp -d)"
REPO="$TMP/proj"; mkdir -p "$REPO"
( cd "$REPO" && git init -q && git config user.email t@t && git config user.name t && echo a>a && git add . && git commit -qm "chore: init" )
KEY="proj-$(printf '%s' "$REPO" | sha1 | cut -c1-8)"
# Literal $HOME on purpose: these match the commands install.sh registers in settings.json.
# shellcheck disable=SC2016
CMD_C='$HOME/.claude/hooks/tomo-tsukai/commit-nudge.sh'
# shellcheck disable=SC2016
CMD_R='$HOME/.claude/hooks/tomo-tsukai/recap-nudge.sh'

echo "== hooks: commit-nudge =="
cn(){ printf '{"tool_input":{"command":"%s"},"cwd":"%s"}' "$1" "$REPO" | HOME="$TH" bash "$HOOKS/commit-nudge.sh"; }
ok "non-commit -> silent" "" "$(cn 'ls -la')"
( cd "$REPO" && git commit -q --allow-empty -m "feat: add widget" )
OUT="$(cn 'git commit -m x')"
ok "feat -> nudge" "1" "$(printf '%s' "$OUT" | jq -r '.hookSpecificOutput.additionalContext' 2>/dev/null | grep -c 'capture-insight')"
ok "default -> no --auto" "0" "$(printf '%s' "$OUT" | jq -r '.hookSpecificOutput.additionalContext' | grep -c -- '--auto')"
( cd "$REPO" && git commit -q --allow-empty -m "chore: tweak" )
ok "chore -> silent" "" "$(cn 'git commit -m x')"

echo "== hooks: recap-nudge =="
rn(){ printf '{"cwd":"%s"}' "$REPO" | HOME="$TH" bash "$HOOKS/recap-nudge.sh"; }
ok "first contact -> silent" "" "$(rn)"
ok "watermark seeded" "1" "$([ -f "$TH/.claude/cache/tomo-tsukai/$KEY.captured-sha" ] && echo 1 || echo 0)"
ok "watermark==HEAD -> silent" "" "$(rn)"
( cd "$REPO" && git commit -q --allow-empty -m "feat: since-capture" )
ok "notable since wm -> recap" "1" "$(rn | jq -r '.hookSpecificOutput.additionalContext' 2>/dev/null | grep -c 'recap')"
WM="$(cat "$TH/.claude/cache/tomo-tsukai/$KEY.captured-sha")"; HN="$( cd "$REPO" && git rev-parse HEAD )"
ok "watermark NOT advanced" "1" "$([ "$WM" != "$HN" ] && echo 1 || echo 0)"

echo "== hooks: autoCapture on =="
mkdir -p "$TH/.claude/tomo-tsukai"; printf '{"autoCapture":true}\n' > "$TH/.claude/tomo-tsukai/global-config.json"
( cd "$REPO" && git commit -q --allow-empty -m "feat: auto one" )
ok "autoCapture on -> --auto text" "1" "$(cn 'git commit -m x' | jq -r '.hookSpecificOutput.additionalContext' | grep -c -- '--auto')"
rm -f "$TH/.claude/tomo-tsukai/global-config.json"

echo "== lifecycle =="
TH2="$(mktemp -d)"; mkdir -p "$TH2/.claude"
printf '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"/foreign/x.sh"}]}]}}\n' > "$TH2/.claude/settings.json"
printf '{"mcpServers":{"other":{"type":"http","url":"http://x/mcp"}}}\n' > "$TH2/.claude.json"
HOME="$TH2" bash "$SRC/install.sh" --global >/dev/null 2>&1
ok "skill deployed"     "1" "$([ -f "$TH2/.claude/skills/capture-insight/SKILL.md" ] && echo 1 || echo 0)"
ok "hook executable"    "1" "$([ -x "$TH2/.claude/hooks/tomo-tsukai/commit-nudge.sh" ] && echo 1 || echo 0)"
# Assert real keys, not just `jq -e .` — an empty file passes `jq -e .` on some jq versions.
ok "global-config has inboxPath" "100 Inbox/" "$(jq -r '.inboxPath // empty' "$TH2/.claude/tomo-tsukai/global-config.json" 2>/dev/null)"
ok "global-config extraTags is array" "true" "$(jq -e '.extraTags | type == "array"' "$TH2/.claude/tomo-tsukai/global-config.json" 2>/dev/null)"
ok "global-config has no tagBase (fixed tag)" "true" "$(jq -e 'has("tagBase") | not' "$TH2/.claude/tomo-tsukai/global-config.json" 2>/dev/null)"
ok "commit hook (1)"    "1" "$(cnt "$CMD_C" "$TH2/.claude/settings.json")"
ok "recap hook (1)"     "1" "$(cnt "$CMD_R" "$TH2/.claude/settings.json")"
ok "foreign hook kept"  "1" "$(cnt "/foreign/x.sh" "$TH2/.claude/settings.json")"
HOME="$TH2" bash "$SRC/install.sh" --global >/dev/null 2>&1
ok "idempotent: commit hook still 1" "1" "$(cnt "$CMD_C" "$TH2/.claude/settings.json")"
HOME="$TH2" TSK_KADO_HOST=127.0.0.1 TSK_KADO_PORT=23026 TSK_KADO_TOKEN=kado_test bash "$SRC/install.sh" --defaults --global >/dev/null 2>&1
ok "mcp written"        "kado_test" "$(jq -r '.mcpServers["kado-tsukai"].headers.Authorization // empty | sub("^Bearer ";"")' "$TH2/.claude.json")"
ok "foreign mcp kept"   "1" "$(jq -r '.mcpServers.other.url' "$TH2/.claude.json" | grep -c 'http://x/mcp')"
HOME="$TH2" TSK_KADO_HOST=127.0.0.1 TSK_KADO_PORT=23026 TSK_KADO_TOKEN=kado_test bash "$SRC/install.sh" --defaults --global >/dev/null 2>&1
ok "mcp count == 2 (no dupe)" "2" "$(jq '.mcpServers | length' "$TH2/.claude.json")"
HOME="$TH2" bash "$SRC/update.sh" >/dev/null 2>&1
ok "version recorded"   "$(cat "$SRC/VERSION")" "$(cat "$TH2/.claude/tomo-tsukai/.version")"
HOME="$TH2" bash "$SRC/uninstall.sh" --yes >/dev/null 2>&1
ok "skill removed"      "0" "$([ -e "$TH2/.claude/skills/capture-insight" ] && echo 1 || echo 0)"
ok "tsukai hook gone"   "0" "$(cnt "$CMD_C" "$TH2/.claude/settings.json")"
ok "foreign hook survives" "1" "$(cnt "/foreign/x.sh" "$TH2/.claude/settings.json")"
ok "kado-tsukai mcp gone" "" "$(jq -r '.mcpServers["kado-tsukai"] // empty' "$TH2/.claude.json")"
ok "foreign mcp survives" "1" "$(jq -r '.mcpServers.other.url' "$TH2/.claude.json" | grep -c 'http://x/mcp')"

rm -rf "$TH" "$TH2" "$TMP"
echo ""
echo "== RESULT: PASS=$P FAIL=$F =="
[ "$F" -eq 0 ] || exit 1
