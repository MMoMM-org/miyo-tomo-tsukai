#!/usr/bin/env bash
# lib.sh — shared helpers for Tsukai install/update/uninstall.
#
# Why: one place for paths, the repo-key scheme, idempotent JSON merges (hooks + MCP),
# config read/write, and the splash. Sourced by install.sh / update.sh / uninstall.sh.
# macOS bash 3.2 safe; all JSON via jq.
# version: 0.2.0
#
# Caller must set TSK_SRC_ROOT (the Tsukai repo root) before sourcing.

# Sourced library: the TSK_* variables are used by the scripts that source it, not here.
# shellcheck disable=SC2034

# --- deployed-artifact + state locations ---
TSK_DIR="$HOME/.claude/tomo-tsukai"
TSK_GLOBAL_CFG="$TSK_DIR/global-config.json"
TSK_REPOS_DIR="$TSK_DIR/repos"
TSK_VERSION_FILE="$TSK_DIR/.version"
TSK_CACHE="$HOME/.claude/cache/tomo-tsukai"
TSK_SKILL_DEST="$HOME/.claude/skills/capture-insight"
TSK_HOOKS_DEST="$HOME/.claude/hooks/tomo-tsukai"
TSK_SETTINGS_GLOBAL="$HOME/.claude/settings.json"
TSK_MCP_FILE="$HOME/.claude.json"

# Hook commands as registered in settings (literal $HOME — Claude Code expands it).
# shellcheck disable=SC2016
TSK_COMMIT_CMD='$HOME/.claude/hooks/tomo-tsukai/commit-nudge.sh'
# shellcheck disable=SC2016
TSK_RECAP_CMD='$HOME/.claude/hooks/tomo-tsukai/recap-nudge.sh'

# --- prerequisites ---
tsk_require_jq() {
  command -v jq >/dev/null 2>&1 || { echo "ERROR: jq is required but not found in PATH." >&2; return 1; }
}

# --- sha1 with fallback (shasum on macOS, sha1sum elsewhere) ---
# MUST stay byte-identical to the _sha1 used by the skill + both hooks so the repo key matches.
tsk_sha1() { if command -v shasum >/dev/null 2>&1; then shasum; else sha1sum; fi; }

# --- splash (Tomo-style; left-bordered to avoid CJK double-width misalignment) ---
tsk_splash() {
  ver="$(cat "$TSK_SRC_ROOT/VERSION" 2>/dev/null || echo '?')"
  printf '\n'
  printf '  ╭─ Tomo Tsukai 友使い ───────────────\n'
  printf '  │  capture-insight toolkit · v%s\n' "$ver"
  printf '  ╰────────────────────────────────────\n\n'
}

# --- repo key: <repo-name>-<sha1-8(root)> (matches the skill + hooks) ---
tsk_repo_key() { # <repo-root>
  printf '%s-%s' "$(basename "$1")" "$(printf '%s' "$1" | tsk_sha1 | cut -c1-8)"
}

# --- built-in config defaults (single source = config/config.example.json) ---
tsk_default() { # <key>
  jq -r --arg k "$1" '.[$k] | if type=="array" then (join(",")) else tostring end' \
    "$TSK_SRC_ROOT/config/config.example.json" 2>/dev/null
}

# value from an existing config file (for prefilling prompts), array → CSV
tsk_cfg_file_get() { # <file> <key>
  [ -f "$1" ] || return 0
  jq -r --arg k "$2" '.[$k] // empty | if type=="array" then (join(",")) else tostring end' "$1" 2>/dev/null
}

# --- write a config file (global or per-repo) from gathered values ---
# The note tag prefix is fixed (MiYo/Tsukai/) and is NOT a config key — only extraTags is.
tsk_write_config() { # <file> <inboxPath> <dateFormat> <createdFormat> <extraCSV> <kadoServer> <autoBool> <recapMode> <regex>
  f="$1"
  # Build the extraTags array via --arg (valid even when the CSV is empty — an empty CSV
  # piped to `jq -R` yields no output and breaks --argjson). Empty CSV -> [].
  extra="$(jq -cn --arg s "$5" '$s | split(",") | map(gsub("^[ ]+|[ ]+$";"")) | map(select(length>0))')"
  mkdir -p "$(dirname "$f")" 2>/dev/null
  jq -n --arg inboxPath "$2" --arg dateFormat "$3" --arg createdFormat "$4" \
        --argjson extraTags "$extra" --arg kadoServer "$6" \
        --argjson autoCapture "$7" --arg recapMode "$8" --arg triggerSubjectRegex "$9" \
        '{inboxPath:$inboxPath, dateFormat:$dateFormat, createdFormat:$createdFormat,
          extraTags:$extraTags, kadoServer:$kadoServer, autoCapture:$autoCapture,
          recapMode:$recapMode, triggerSubjectRegex:$triggerSubjectRegex}' > "$f"
}

# --- idempotent hook merge into a settings file ---
tsk_add_hook() { # <settings-file> <event> <matcher-or-empty> <command>
  sf="$1"; ev="$2"; mt="$3"; cmd="$4"
  [ -f "$sf" ] || printf '{}\n' > "$sf"
  tmp="$(mktemp)"
  jq --arg ev "$ev" --arg mt "$mt" --arg cmd "$cmd" '
    .hooks //= {} | .hooks[$ev] //= []
    | if any(.hooks[$ev][]?; (.hooks // [])[]?.command == $cmd) then .
      else .hooks[$ev] += [ (if $mt == "" then {hooks:[{type:"command",command:$cmd}]}
                            else {matcher:$mt, hooks:[{type:"command",command:$cmd}]} end) ]
      end' "$sf" > "$tmp" && mv "$tmp" "$sf"
}

tsk_remove_hook() { # <settings-file> <command>
  sf="$1"; cmd="$2"
  [ -f "$sf" ] || return 0
  tmp="$(mktemp)"
  jq --arg cmd "$cmd" '
    if (.hooks | type) == "object" then
      .hooks |= ( to_entries
        | map(.value |= map(select( ((.hooks // []) | map(.command) | index($cmd)) | not )))
        | map(select(.value | length > 0))
        | from_entries )
    else . end
    | if (.hooks // {}) == {} then del(.hooks) else . end' "$sf" > "$tmp" && mv "$tmp" "$sf"
}

# --- MCP server entry (object key → idempotent overwrite, siblings preserved) ---
tsk_mcp_token() { # <server-name> — prints its existing bearer token (without "Bearer "), if any
  [ -f "$TSK_MCP_FILE" ] || return 0
  jq -r --arg n "$1" '.mcpServers[$n].headers.Authorization // empty | sub("^Bearer ";"")' "$TSK_MCP_FILE" 2>/dev/null
}

tsk_write_mcp() { # <server-name> <url> <token>
  [ -f "$TSK_MCP_FILE" ] || printf '{}\n' > "$TSK_MCP_FILE"
  tmp="$(mktemp)"
  jq --arg name "$1" --arg url "$2" --arg tok "$3" '
    .mcpServers //= {}
    | .mcpServers[$name] = {type:"http", url:$url, headers:{Authorization:("Bearer " + $tok)}}
    ' "$TSK_MCP_FILE" > "$tmp" && mv "$tmp" "$TSK_MCP_FILE"
}

tsk_remove_mcp() { # <server-name>
  [ -f "$TSK_MCP_FILE" ] || return 0
  tmp="$(mktemp)"
  jq --arg name "$1" 'if (.mcpServers|type)=="object" then del(.mcpServers[$name]) else . end' \
    "$TSK_MCP_FILE" > "$tmp" && mv "$tmp" "$TSK_MCP_FILE"
}

# --- version stamp reader (matches '# version: X' comments and frontmatter 'version: X') ---
tsk_file_version() { # <file> → prints the stamp, or 'absent' when the file is missing
  [ -f "$1" ] || { printf 'absent'; return 0; }
  v="$(grep -m1 -E '^#? *version:' "$1" 2>/dev/null | sed -E 's/^#? *version:[[:space:]]*//' | tr -d "\"'")"
  printf '%s' "${v:-unknown}"
}

# --- deploy a single file only when its stamp differs from the installed copy ---
tsk_deploy_file() { # <src> <dst> <label>
  sv="$(tsk_file_version "$1")"; dv="$(tsk_file_version "$2")"
  if [ -f "$2" ] && [ "$sv" = "$dv" ]; then
    printf '  %s: %s (unchanged)\n' "$3" "$sv"; return 0
  fi
  mkdir -p "$(dirname "$2")" 2>/dev/null
  cp "$1" "$2"
  case "$2" in *.sh) chmod +x "$2" ;; esac
  printf '  %s: %s → %s\n' "$3" "$dv" "$sv"
}

# --- deploy the skill bundle as one unit, keyed off SKILL.md's stamp ---
tsk_deploy_skill() {
  src="$TSK_SRC_ROOT/skills/capture-insight"
  sv="$(tsk_file_version "$src/SKILL.md")"; dv="$(tsk_file_version "$TSK_SKILL_DEST/SKILL.md")"
  if [ -d "$TSK_SKILL_DEST" ] && [ "$sv" = "$dv" ]; then
    printf '  skill capture-insight: %s (unchanged)\n' "$sv"; return 0
  fi
  mkdir -p "$TSK_SKILL_DEST" 2>/dev/null
  rm -rf "${TSK_SKILL_DEST:?}/"* 2>/dev/null
  cp -R "$src/." "$TSK_SKILL_DEST/"
  printf '  skill capture-insight: %s → %s\n' "$dv" "$sv"
}

# --- deploy artifacts (idempotent, version-aware: only changed units are copied) ---
tsk_deploy() {
  mkdir -p "$TSK_SKILL_DEST" "$TSK_HOOKS_DEST" "$TSK_DIR" "$TSK_REPOS_DIR" "$TSK_CACHE" 2>/dev/null
  tsk_deploy_skill
  tsk_deploy_file "$TSK_SRC_ROOT/hooks/tomo-tsukai/commit-nudge.sh" "$TSK_HOOKS_DEST/commit-nudge.sh" "hook commit-nudge"
  tsk_deploy_file "$TSK_SRC_ROOT/hooks/tomo-tsukai/recap-nudge.sh" "$TSK_HOOKS_DEST/recap-nudge.sh" "hook recap-nudge"
  cat "$TSK_SRC_ROOT/VERSION" > "$TSK_VERSION_FILE"
}
