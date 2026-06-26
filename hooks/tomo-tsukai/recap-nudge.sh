#!/usr/bin/env bash
# recap-nudge.sh — Tsukai SessionStart nudge.
#
# Why: at session start, if notable commits accumulated since the last capture, remind the user.
# Seeds the watermark on first contact (no nudge over pre-existing history) and never advances it —
# the nudge persists until /capture-insight --recap or --skip resolves it.
# macOS bash 3.2 safe; jq-guarded.
# version: 0.2.0

set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 0

INPUT="$(cat)"
CWD="$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)"
[ -n "$CWD" ] || exit 0
ROOT="$(git -C "$CWD" rev-parse --show-toplevel 2>/dev/null)" || exit 0
[ -n "$ROOT" ] || exit 0

# _sha1 MUST stay identical across the skill, both hooks, and install (lib.sh) so the key matches.
_sha1() { if command -v shasum >/dev/null 2>&1; then shasum; else sha1sum; fi; }
REPO="$(basename "$ROOT")"
KEY="$REPO-$(printf '%s' "$ROOT" | _sha1 | cut -c1-8)"
CACHE="$HOME/.claude/cache/tomo-tsukai"
mkdir -p "$CACHE" 2>/dev/null || exit 0
WM="$CACHE/$KEY.captured-sha"
HEAD_SHA="$(git -C "$ROOT" rev-parse HEAD 2>/dev/null)" || exit 0
[ -n "$HEAD_SHA" ] || exit 0

# First contact (or empty watermark): seed to HEAD, no nudge over old history.
if [ ! -f "$WM" ]; then printf '%s\n' "$HEAD_SHA" > "$WM"; exit 0; fi
BASE="$(cat "$WM" 2>/dev/null)"
[ -n "$BASE" ] || { printf '%s\n' "$HEAD_SHA" > "$WM"; exit 0; }
[ "$BASE" = "$HEAD_SHA" ] && exit 0

# --- config: trigger regex (per-repo -> global -> default) ---
GLOBAL_CFG="$HOME/.claude/tomo-tsukai/global-config.json"
REPO_CFG="$HOME/.claude/tomo-tsukai/repos/$KEY.json"
_cfg() { # _cfg <key> <default>
  _k="$1"; _d="$2"; _v=""
  if [ -f "$REPO_CFG" ]; then _v="$(jq -r --arg k "$_k" '.[$k] // empty' "$REPO_CFG" 2>/dev/null)"; fi
  if [ -z "$_v" ] && [ -f "$GLOBAL_CFG" ]; then _v="$(jq -r --arg k "$_k" '.[$k] // empty' "$GLOBAL_CFG" 2>/dev/null)"; fi
  [ -z "$_v" ] && _v="$_d"
  printf '%s' "$_v"
}
REGEX="$(_cfg triggerSubjectRegex '^feat(\(.+\))?:|BREAKING CHANGE')"

# Notable commits in BASE..HEAD (invalid/old BASE → git errors → empty → no nudge).
NOTABLE="$(git -C "$ROOT" log "$BASE..HEAD" --pretty=%s 2>/dev/null | grep -iE "$REGEX" || true)"
[ -n "$NOTABLE" ] || exit 0

COUNT="$(printf '%s\n' "$NOTABLE" | grep -c .)"
LIST="$(printf '%s\n' "$NOTABLE" | head -5 | sed 's/^/  - /')"
CTX="📝 capture-insight: $REPO has $COUNT unrecorded noteworthy commit(s) since the last capture:
$LIST
→ /capture-insight --recap to record them, or /capture-insight --skip to discard."
jq -n --arg c "$CTX" '{hookSpecificOutput:{hookEventName:"SessionStart",additionalContext:$c}}'
exit 0
