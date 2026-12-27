---
name: capture-insight
description: Use when a noteworthy coding event occurred — a new feature shipped, an architecture decision or change, or a significant fix — and an initial note should be captured into Obsidian (via the Kado MCP server) for later sifting by Tomo. Triggers include "capture this", "capture insight", "note this decision", the /capture-insight command, and the Tsukai commit-nudge / recap-nudge hooks.
argument-hint: "[--auto | --recap | --skip]"
allowed-tools: Bash
# version: 0.2.1
---

## Persona

**Active skill: capture-insight**

You capture a noteworthy coding event as an **initial Obsidian inbox note**, written through Kado's
`kado-write` MCP tool (write-only, inbox-only). The note is built inline and tagged so Tomo can route
it later. You never touch the vault filesystem and never fabricate a write.

## Interface

Mode {
  default     // interactive: gather the occasion from the user / current session
  --auto      // no prompts: derive the occasion from the latest commit subject/body/diff
  --recap     // record the backlog of notable commits since the watermark
  --skip      // discard that backlog (advance the watermark, write nothing)
}

Config {  // resolved per key: per-repo → global → built-in default
  inboxPath: string
  dateFormat: string        // filename timestamp only
  createdFormat: string     // `created` frontmatter value (ISO 8601 — date-column friendly)
  extraTags: string[]       // note tag prefix is FIXED (MiYo/Tsukai/<repo>) — not a config key
  kadoServer: string
  autoCapture: boolean
  recapMode: string         // "bundled" | "per-commit"
  triggerSubjectRegex: string
}

State {
  root      = git toplevel of cwd
  key       = "<repo-name>-<sha1-8(root)>"   // MUST match the nudge hooks
  watermark = "~/.claude/cache/tomo-tsukai/<key>.captured-sha"
}

**In scope:** writing one initial note (or a recap set) to the vault inbox via Kado; maintaining the watermark.
**Out of scope:** editing/curating existing notes, any direct vault filesystem access, anything beyond the inbox.

## Constraints

**Always:**
- Resolve config per key (per-repo → global → built-in default) before building a note.
- Build the note inline and tag it `MiYo/Tsukai/<repo>` (fixed prefix) plus any `extraTags`.
- After a successful write, set the watermark to HEAD.
- Compute the watermark key identically to the nudge hooks (`shasum` of the repo-root path, first 8).

**Never:**
- Fabricate, simulate, or partially write a note when the Kado tool is unavailable — report the unmet prerequisite and stop.
- Touch the vault filesystem directly; all vault contact is via Kado.
- Add owner-specific vault taxonomy to the frontmatter — keep it minimal and config-driven.
- Prompt the user in `--auto` mode.

## Reference Materials

- reference/note-shape.md — the minimal, vault-agnostic note shape and field rules.

## Workflow

Determine the mode from the arguments, then: **default** / **`--auto`** → steps 1–5;
**`--recap`** → the Recap step; **`--skip`** → the Skip step.

### 1. Resolve context and config

Run once; computes the repo key and a `cfg` helper (per-repo → global → default, per key). bash 3.2 safe.

```bash
CWD="$(pwd)"
ROOT="$(git -C "$CWD" rev-parse --show-toplevel 2>/dev/null)"
[ -n "$ROOT" ] || { echo "capture-insight: not inside a git repo — aborting."; exit 1; }
# _sha1 MUST stay identical across the skill, both hooks, and install (lib.sh) so the key matches.
_sha1() { if command -v shasum >/dev/null 2>&1; then shasum; else sha1sum; fi; }
REPO="$(basename "$ROOT")"
KEY="$REPO-$(printf '%s' "$ROOT" | _sha1 | cut -c1-8)"
GLOBAL_CFG="$HOME/.claude/tomo-tsukai/global-config.json"
REPO_CFG="$HOME/.claude/tomo-tsukai/repos/$KEY.json"

cfg() { # cfg <key> <default>
  k="$1"; d="$2"; v=""
  if [ -f "$REPO_CFG" ]; then v="$(jq -r --arg k "$k" '.[$k] // empty' "$REPO_CFG" 2>/dev/null)"; fi
  if [ -z "$v" ] && [ -f "$GLOBAL_CFG" ]; then v="$(jq -r --arg k "$k" '.[$k] // empty' "$GLOBAL_CFG" 2>/dev/null)"; fi
  [ -z "$v" ] && v="$d"
  printf '%s' "$v"
}

INBOX="$(cfg inboxPath '100 Inbox/')"
DATEF="$(cfg dateFormat '%Y%m%d%H%M')"
CREATEDF="$(cfg createdFormat '%Y-%m-%d')"
KADO_SERVER="$(cfg kadoServer 'kado-tsukai')"
TAG="MiYo/Tsukai/$REPO"   # fixed prefix + repo name; not configurable (stable for Tomo, miyo-tomo#47)
TS="$(date +"$DATEF")"          # compact, sortable — drives the filename
CREATED="$(date +"$CREATEDF")"  # ISO 8601 — the `created` frontmatter value (date-column friendly)
HEAD_SHA="$(git -C "$ROOT" rev-parse HEAD 2>/dev/null)"
WM="$HOME/.claude/cache/tomo-tsukai/$KEY.captured-sha"
echo "project=$REPO key=$KEY inbox=$INBOX ts=$TS created=$CREATED tag=$TAG head=$HEAD_SHA"
```

`extraTags` (a JSON array) — read separately (prefer per-repo if present and non-empty):
```bash
jq -r '.extraTags[]?' "$REPO_CFG" 2>/dev/null; jq -r '.extraTags[]?' "$GLOBAL_CFG" 2>/dev/null
```

### 2. Gather the occasion

- **default:** Determine a short **title**, a one-sentence **Summary**, a **body** (what / why /
  consequence / follow-ups), and a **category** ∈ `feature | architecture | decision | fix`. Ask the
  user only for what you cannot confidently infer from the session.
- **`--auto`:** Do not prompt. Derive everything from the latest commit
  (`git -C "$ROOT" log -1 --pretty='%s%n%n%b'`) and, if useful, `git -C "$ROOT" show --stat HEAD`.

Compute the **slug**: kebab-case of the title (lowercase; spaces/punctuation → `-`; collapse repeats).

### 3. Build the note inline

Minimal, vault-agnostic frontmatter — see `reference/note-shape.md`. Default fields:

```markdown
---
title: "<Title>"
tags:
  - MiYo/Tsukai/<repo>       # fixed prefix + repo name, e.g. MiYo/Tsukai/Tsukai
  - <each extraTag, if any>
category: <feature|architecture|decision|fix>
created: <CREATED>          # ISO 8601 (createdFormat) from Step 1 — unquoted, date-parseable
Summary: "<one-sentence summary>"
---

# <Title>

<body: what was done, why, the consequence, and any follow-ups>
```

### 4. Write via Kado

Call the Kado write tool (it may surface as `kado-write` or `mcp__<kadoServer>__kado-write`, e.g.
`mcp__kado-tsukai__kado-write` — use whichever is available):

- `operation`: `"note"`
- `path`: `"<INBOX><TS>_<slug>.md"`  (`INBOX` already ends with `/`)
- `content`: the full note markdown from Step 3
- omit `expectedModified` (new file)

If the Kado tool is **not** available, tell the user to complete the Kado prerequisite (repo README,
"Kado prerequisite") and stop — do not fabricate the write or advance the watermark.

### 5. Set the watermark

After a successful write, fill in the `key` and `head` values Step 1 printed (shell variables do
not carry over between Bash calls):
```bash
KEY="<key>"; HEAD_SHA="<head>"
WM="$HOME/.claude/cache/tomo-tsukai/$KEY.captured-sha"
mkdir -p "$(dirname "$WM")" && printf '%s\n' "$HEAD_SHA" > "$WM"
echo "watermark set: $KEY -> $HEAD_SHA"
```

**Sandbox:** the watermark lives under `~/.claude/`, which a Bash sandbox usually denies for
writes (`operation not permitted`). Run this command **outside the sandbox from the start**
(Bash tool: `dangerouslyDisableSandbox: true`) — it writes only the watermark file. If the write
is still refused, report that the note was written but the watermark was not advanced (the next
recap will list these commits again); never re-write the note.

### Recap step (`--recap`)

1. Resolve config (Step 1). `BASE="$(cat "$WM" 2>/dev/null)"`. If absent, seed the watermark to HEAD
   (as in Step 5, outside the sandbox) and report "nothing to recap" (never flood the inbox with old history).
2. `git -C "$ROOT" log "$BASE..HEAD" --pretty='%h %s'`; keep the **notable** ones (subject matches the
   configured `triggerSubjectRegex`, default `^feat(\(.+\))?:|BREAKING CHANGE`).
3. Read `recapMode` (`cfg recapMode bundled`):
   - **`bundled`** (default): write **one** recap note — a section per notable commit.
   - **`per-commit`**: write **one note per** notable commit.
4. Write via Kado (Step 4); set the watermark to HEAD (Step 5).

### Skip step (`--skip`)

Resolve config (Step 1), then set the watermark to HEAD (Step 5) **without writing any note**.
