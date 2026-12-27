#!/usr/bin/env bash
# commit-nudge.sh — Tsukai PostToolUse(Bash) nudge.
#
# Why: after a notable commit, gently suggest capturing an initial Obsidian note.
# This hook fires on EVERY Bash call, so the non-commit path MUST early-exit fast.
# macOS bash 3.2 safe; jq-guarded; no network.
# version: 0.2.1

set -uo pipefail

# jq is required; absent → silently do nothing.
command -v jq >/dev/null 2>&1 || exit 0

INPUT="$(cat)"
CMD="$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)"

# Only proceed for a git commit — otherwise exit immediately (hot path).
case "$CMD" in
  *"git commit"*) ;;
  *) exit 0 ;;
esac

CWD="$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)"
[ -n "$CWD" ] || exit 0
ROOT="$(git -C "$CWD" rev-parse --show-toplevel 2>/dev/null)" || exit 0
[ -n "$ROOT" ] || exit 0
MSG="$(git -C "$ROOT" log -1 --pretty=%B 2>/dev/null)" || exit 0
[ -n "$MSG" ] || exit 0

# --- config resolution: per-repo -> global -> default (per key) ---
# _sha1 MUST stay identical across the skill, both hooks, and install (lib.sh) so the key matches.
_sha1() { if command -v shasum >/dev/null 2>&1; then shasum; else sha1sum; fi; }
REPO="$(basename "$ROOT")"
KEY="$REPO-$(printf '%s' "$ROOT" | _sha1 | cut -c1-8)"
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
AUTO="$(_cfg autoCapture 'false')"

SUBJ="$(printf '%s' "$MSG" | head -1)"

# Notable if subject matches the trigger regex OR the body contains BREAKING CHANGE.
# Here-strings, not pipes: under pipefail an early-exiting `grep -q` can SIGPIPE the writer
# and turn a match into a pipeline failure (SC2337).
if grep -qiE "$REGEX" <<< "$SUBJ" || grep -q 'BREAKING CHANGE' <<< "$MSG"; then
  if [ "$AUTO" = "true" ]; then
    CTX="📝 capture-insight: '$SUBJ' ($REPO) is a notable change and autoCapture is on — run /capture-insight --auto now to record an initial Obsidian note (via Kado, into Tomo's inbox)."
  else
    CTX="📝 capture-insight: '$SUBJ' ($REPO) looks like a noteworthy feature/change. If so, run /capture-insight to record an initial Obsidian note (via Kado, into Tomo's inbox)."
  fi
  jq -n --arg c "$CTX" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$c}}'
fi
exit 0
