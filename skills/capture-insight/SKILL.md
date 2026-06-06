---
name: capture-insight
description: >-
  Use when a noteworthy coding event occurred — a new feature shipped, an architecture
  decision/change, or a significant fix — and an initial note should be captured into Obsidian
  (via the Kado MCP server) for later sifting by Tomo. Triggers: "capture this", "/capture-insight",
  and nudges from the Tsukai commit/recap hooks. Modes: default (interactive), --auto (no prompts,
  derive from commit context), --recap (record backlog since last capture), --skip (discard backlog).
---

# capture-insight

Capture a noteworthy coding event as an **initial Obsidian inbox note**, written through Kado's
`kado-write` MCP tool (write-only, inbox-only). The note is built **inline** and tagged so Tomo can
route it later. Tsukai never touches the vault filesystem and never fabricates a write.

## Modes (from the invocation arguments)

- **default** (no flag): interactive — gather the occasion from the user / current context.
- **`--auto`**: no prompts — derive the occasion from the latest commit's subject/body and the diff.
- **`--recap`**: record the backlog of notable commits since the watermark.
- **`--skip`**: discard that backlog (advance the watermark, write nothing).

## Step 1 — Resolve context and config

Run this once; it computes the repo key and a `cfg` helper (per-repo → global → built-in default,
per key). It is macOS bash 3.2 safe.

```bash
CWD="$(pwd)"
ROOT="$(git -C "$CWD" rev-parse --show-toplevel 2>/dev/null)"
[ -n "$ROOT" ] || { echo "capture-insight: not inside a git repo — aborting."; exit 1; }
REPO="$(basename "$ROOT")"
KEY="$REPO-$(printf '%s' "$ROOT" | shasum | cut -c1-8)"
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
TAGBASE="$(cfg tagBase 'MiYo/Tsukai/')"
KADO_SERVER="$(cfg kadoServer 'kado-tsukai')"
TS="$(date +"$DATEF")"
HEAD_SHA="$(git -C "$ROOT" rev-parse HEAD 2>/dev/null)"
WM="$HOME/.claude/cache/tomo-tsukai/$KEY.captured-sha"
echo "project=$REPO key=$KEY inbox=$INBOX ts=$TS tag=${TAGBASE}${REPO} head=$HEAD_SHA"
```

`extraTags` (a JSON array) — read separately when building the note:
```bash
jq -r '.extraTags[]?' "$REPO_CFG" 2>/dev/null; jq -r '.extraTags[]?' "$GLOBAL_CFG" 2>/dev/null
```
(Prefer the per-repo list if it is present and non-empty; otherwise the global one.)

## Step 2 — Gather the occasion

- **default:** Determine a short **title**, a one-sentence **Summary**, a **body** (what / why /
  consequence / follow-ups), and a **category** ∈ `feature | architecture | decision | fix`. Ask the
  user only for what you cannot confidently infer from the session.
- **`--auto`:** Do **not** prompt. Derive title/Summary/body/category from the latest commit
  (`git -C "$ROOT" log -1 --pretty='%s%n%n%b'`) and, if useful, `git -C "$ROOT" show --stat HEAD`.

Compute the slug: kebab-case of the title (lowercase, spaces/punctuation → `-`, collapse repeats).

## Step 3 — Build the note inline

Frontmatter is minimal and vault-agnostic — do **not** add any vault-specific taxonomy. Default fields:

```markdown
---
title: "<Title>"
tags:
  - <tagBase><repo>          # e.g. MiYo/Tsukai/Tsukai
  - <each extraTag, if any>
category: <feature|architecture|decision|fix>
created: "<TS>"               # the dateFormat timestamp from Step 1
Summary: "<one-sentence summary>"
---

# <Title>

<body: what was done, why, the consequence, and any follow-ups>
```

See `reference/note-shape.md` for the canonical shape and rules.

## Step 4 — Write via Kado

Call the Kado write tool (it may surface as `kado-write` or `mcp__<kadoServer>__kado-write` — e.g.
`mcp__kado-tsukai__kado-write`; use whichever is available):

- `operation`: `"note"`
- `path`: `"<INBOX><TS>_<slug>.md"`  (note: `INBOX` already ends with `/`)
- `content`: the full note markdown from Step 3
- omit `expectedModified` (this is a new file)

**If the Kado tool is not available** (server not wired): tell the user to complete the Kado
prerequisite (see the repo README "Kado prerequisite") and **stop — do not fabricate or simulate the
write, and do not advance the watermark.**

## Step 5 — Set the watermark

After a successful write:
```bash
mkdir -p "$(dirname "$WM")" && printf '%s\n' "$HEAD_SHA" > "$WM"
echo "watermark set: $KEY -> $HEAD_SHA"
```

## `--recap` mode

1. Resolve config (Step 1). Read the watermark: `BASE="$(cat "$WM" 2>/dev/null)"`.
   If absent, there is no recorded baseline — treat all of history as out of scope; seed the watermark
   to HEAD and report "nothing to recap" (do not flood the inbox with old history).
2. `git -C "$ROOT" log "$BASE..HEAD" --pretty='%h %s'` — keep the **notable** ones (subject matches
   the configured `triggerSubjectRegex`, default `^feat(\(.+\))?:|BREAKING CHANGE`).
3. Read `recapMode` (`cfg recapMode bundled`):
   - **`bundled`** (default): write **one** recap note — a section per notable commit (each with a
     one-line summary). Same frontmatter as Step 3 (title e.g. "Recap: <repo> <date>", category
     `feature` unless one clearly dominates).
   - **`per-commit`**: write **one note per** notable commit.
4. Write via Kado (Step 4) and set the watermark to HEAD (Step 5).

## `--skip` mode

Resolve config (Step 1), then set the watermark to HEAD (Step 5) **without writing any note**. This
deliberately discards the recap backlog.

## Notes

- All vault contact is via Kado. Never write to the vault filesystem directly.
- The watermark key `<repo-name>-<sha1-8>` MUST match the one the nudge hooks use — both derive it
  from `shasum` of the repo-root path. Do not change the keying in isolation.
