#!/usr/bin/env bash
# bootstrap.sh — install / update Tsukai without a local checkout.
#
# Why: lets a host coding session pull the toolkit straight from the public repo. Fetches the
# files listed in manifest.txt one-by-one into a temp source root, then delegates to the normal
# install/update/uninstall entrypoint running from there — so install.sh and lib.sh stay
# source-root-relative and need no remote-awareness of their own.
# macOS bash 3.2 safe; curl-only; no network surface (outbound fetch only).
# version: 0.2.0
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/MMoMM-org/miyo-tomo-tsukai/main/bootstrap.sh | bash
#   curl -fsSL .../bootstrap.sh | bash -s -- --update
#   curl -fsSL .../bootstrap.sh | bash -s -- --uninstall
# Env:
#   TSUKAI_REF        git ref to fetch (default: main); set to a tag or commit sha to pin a version.
#   TSUKAI_RAW_BASE   override the raw base URL (for forks, mirrors, or local testing). When set,
#                     TSUKAI_REF is ignored. e.g. file:///path/to/checkout

set -uo pipefail

REPO="MMoMM-org/miyo-tomo-tsukai"
REF="${TSUKAI_REF:-main}"
RAW="${TSUKAI_RAW_BASE:-https://raw.githubusercontent.com/$REPO/$REF}"

command -v curl >/dev/null 2>&1 || { echo "ERROR: curl is required but not found in PATH." >&2; exit 1; }

# Pick the entrypoint from the first flag (default: install).
ENTRY="install.sh"
case "${1:-}" in
  --update)    ENTRY="update.sh";    shift ;;
  --uninstall) ENTRY="uninstall.sh"; shift ;;
esac

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# 1. fetch the manifest
if ! curl -fsSL "$RAW/manifest.txt" -o "$TMP/manifest.txt"; then
  echo "ERROR: could not fetch manifest from $RAW/manifest.txt" >&2
  echo "       Check that the ref '$REF' exists and the repo is reachable." >&2
  exit 1
fi

# 2. fetch each listed file, preserving directory structure
while IFS= read -r path || [ -n "$path" ]; do
  case "$path" in ''|\#*) continue ;; esac
  mkdir -p "$TMP/$(dirname "$path")" 2>/dev/null
  if ! curl -fsSL "$RAW/$path" -o "$TMP/$path"; then
    echo "ERROR: failed to fetch $path from $RAW/$path" >&2
    exit 1
  fi
done < "$TMP/manifest.txt"

chmod +x "$TMP/install.sh" "$TMP/update.sh" "$TMP/uninstall.sh" 2>/dev/null

# 3. run the entrypoint from the fetched source root. install/update/uninstall read their own
#    prompts from /dev/tty (not stdin), so they stay interactive even under `curl | bash`.
echo "→ Fetched Tsukai ($REF) — running $ENTRY"
bash "$TMP/$ENTRY" "$@"
