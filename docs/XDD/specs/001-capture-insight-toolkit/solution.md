---
title: "Tomo Tsukai — capture-insight toolkit"
status: draft
version: "1.2"
---

# Solution Design Document

> Adapted from the generic template to a **bash + MCP-client toolkit** (no database, no web UI,
> no server). Inapplicable sections (DB schema, UI design system, multi-service deployment) are
> marked **N/A** rather than removed. All ADRs were agreed with the user (status `CONFIRMED`).
>
> **v1.2 (2026-06-07):** note tag prefix made **fixed** `MiYo/Tsukai/<repo>` (removed config key
> `tagBase`) for a stable Tomo match (miyo-tomo#47); `extraTags` stays configurable. Also fixed a
> latent bug: an empty `extraTags` CSV wrote a 0-byte config (now an empty array). See ADR-13.
>
> **v1.1 (2026-06-06, PRD review):** template/`kado-read` dropped → inline notes, Kado write-only/inbox-only;
> configurable tag (`tagBase`+repo), `inboxPath`, `dateFormat`; opt-in `autoCapture` (`--auto`); install
> wires `mcpServers.kado-tsukai` (ip/port/token) into global `~/.claude.json`; global config =
> `global-config.json`; per-repo key = `<repo-name>-<sha1-8>`; splash screen. See ADR-5(rev), ADR-9..12.

## Validation Checklist

### CRITICAL GATES (Must Pass)
- [x] All required sections are complete
- [x] No [NEEDS CLARIFICATION] markers remain
- [x] Architecture pattern is clearly stated with rationale
- [x] All architecture decisions confirmed by user (discussion 2026-06-06)
- [x] Every interface has specification

### QUALITY CHECKS (Should Pass)
- [x] Context sources listed with relevance
- [x] Project commands discovered (install/update/uninstall scripts)
- [x] Constraints → Strategy → Design → Implementation path is logical
- [x] Every component has a directory mapping
- [x] Error handling covers all error types
- [x] Quality requirements specific and measurable
- [x] Component names consistent
- [x] A developer could implement from this design

---

## Constraints

CON-1 **Bash, macOS bash 3.2 safe** — no `${var^}`, no associative arrays, no `mapfile`; `jq`-guarded;
early-exit fast. `commit-nudge.sh` runs on *every* Bash call, so its non-commit early-exit is a hard latency requirement.
CON-2 **Privacy/local-first (MiYo constitution L1)** — no telemetry, no background network, vault content
treated as sensitive. All vault access via Kado only; **Kado scope is write-only, inbox-only**; Tsukai never touches the vault filesystem.
CON-3 **Outbound-only** — no port, no server, no listener. Tsukai is an MCP *client* of Kado.
CON-4 **Token handling (revised v1.1)** — install gathers ip/port/token and writes the `kado-tsukai`
MCP server entry to **global `~/.claude.json` only** (one host target). The token is never written to
a tracked repo file nor to any `~/.claude/tomo-tsukai/` config file.
CON-5 **Build/test split** — built in a Linux container; target is the macOS host; live `kado-write`
e2e needs host-side Kado and cannot be fully verified from the container.
CON-6 **Idempotency** — settings.json hook merges and artifact deploys must be safe to re-run (no dupes, no clobber of user config).

## Implementation Context

### Required Context Sources

#### Documentation Context
```yaml
- doc: _inbox/from-kouzou/2026-06-06_kouzou-to-tsukai_build-toolkit.md
  relevance: CRITICAL
  why: "The build spec — verbatim hook scripts, config, note template, settings merge JSON"
- doc: Kokoro/global/decisions/ADR-020-tomo-tsukai-charter.md
  relevance: HIGH
  why: "Charter / rationale for the toolkit (read on host; not in this repo)"
- doc: CLAUDE.md + .claude/rules/project-context.md
  relevance: HIGH
  why: "Repo conventions, deployed-artifact locations, scope boundary"
- doc: ~/Kouzou/projects/miyo/miyo-architecture.md (Kado section)
  relevance: HIGH
  why: "Kado MCP surface: kado-read, kado-write, default 127.0.0.1:23026, ACL+capability gates"
```

#### Code Context
```yaml
- file: .githooks/pre-commit, .githooks/commit-msg
  relevance: MEDIUM
  why: "House style for bash safety hooks; jq-guard + early-exit idioms to mirror"
- file: ~/.claude/skills/miyo-inbox/inbox-scan.sh
  relevance: LOW
  why: "Reference for bash 3.2-safe MiYo script style"
```

#### External APIs
```yaml
- service: Kado MCP server (entry name: kado-tsukai)
  doc: ~/Kouzou/projects/miyo/miyo-architecture.md
  relevance: CRITICAL
  why: "kado-write (operation=note) to write inbox notes ONLY. No kado-read (template idea dropped v1.1).
        bearer-auth; key scoped write-only + inbox-only; per-path ACL + per-capability gates (default-deny).
        ip/port/token gathered by install → mcpServers.kado-tsukai in global ~/.claude.json."
```

### Implementation Boundaries
- **Must Preserve:** outbound-only posture; no vault FS access; bash 3.2 safety; commit-nudge early-exit;
  Kado scope write-only + inbox-only.
- **Can Modify:** everything under `skills/`, `hooks/`, `config/`, install scripts, README (all new).
- **Must Not Touch:** the vault filesystem; tracked repo files for token storage (token → global
  `~/.claude.json` only); arbitrary target repos' tracked files (per-repo config/cache live under
  `~/.claude/`, only the gitignored `settings.local.json` is dropped into a target repo).

### External Interfaces

#### System Context Diagram
```mermaid
graph TB
    Dev[Owner-developer in a coding session]
    subgraph CC[Claude Code host session]
      Skill[capture-insight skill]
      CommitHook[commit-nudge.sh PostToolUse]
      RecapHook[recap-nudge.sh SessionStart]
      Cfg[(layered config + watermark cache<br/>~/.claude/tomo-tsukai, ~/.claude/cache/tomo-tsukai)]
    end
    Kado[Kado MCP server<br/>127.0.0.1:23026]
    Vault[(Obsidian vault inbox)]

    Dev -->|/capture-insight| Skill
    Dev -->|git commit / session start| CommitHook
    Dev --> RecapHook
    CommitHook -->|additionalContext nudge| Dev
    RecapHook -->|additionalContext nudge| Dev
    Skill -->|kado-write note inbox-only| Kado
    Kado --> Vault
    Skill --> Cfg
    RecapHook --> Cfg
    CommitHook --> Cfg
```

#### Interface Specifications
```yaml
outbound:
  - name: "Kado kado-write (server: kado-tsukai)"
    type: HTTP (MCP, StreamableHTTP)
    format: MCP tool call
    authentication: Bearer token (in global ~/.claude.json mcpServers.kado-tsukai)
    scope: write-only, inbox-only
    data_flow: "Write inbox note: operation=note, path=<inboxPath>/<timestamp(dateFormat)>_<slug>.md, content=<note md>"
    criticality: HIGH
  # NOTE: kado-read intentionally NOT used — vault-template idea dropped (v1.1). Notes built inline.

# Hook I/O (stdin JSON from Claude Code → stdout hookSpecificOutput JSON)
hooks:
  - name: "commit-nudge.sh"
    event: PostToolUse (matcher Bash)
    stdin: "{ tool_input.command, cwd }"
    stdout: "{ hookSpecificOutput: { hookEventName: PostToolUse, additionalContext } }  # only on notable commit"
  - name: "recap-nudge.sh"
    event: SessionStart
    stdin: "{ cwd }"
    stdout: "{ hookSpecificOutput: { hookEventName: SessionStart, additionalContext } }  # only when backlog exists"

data:
  - name: "Global config"   ; path: ~/.claude/tomo-tsukai/global-config.json
  - name: "Per-repo config" ; path: ~/.claude/tomo-tsukai/repos/<repo-name>-<sha1-8(repo-root)>.json
  - name: "Watermark cache" ; path: ~/.claude/cache/tomo-tsukai/<repo-name>-<sha1-8(repo-root)>.captured-sha
  - name: "MCP server"      ; path: ~/.claude.json  # mcpServers.kado-tsukai {url from ip:port, Bearer token} — one host target
  - name: "Settings (global)" ; path: ~/.claude/settings.json            # global install hook registration
  - name: "Settings (repo)"   ; path: <repo>/.claude/settings.local.json # per-repo install (gitignored)
```

#### Data Storage Changes
**N/A — no database.** State is flat files under `~/.claude/` (config JSON + watermark SHA text).

#### Application Data Models
```pseudocode
ENTITY: Config (JSON; same shape for global + per-repo)
  FIELDS:
    inboxPath: string            # e.g. "100 Inbox/"
    dateFormat: string           # filename timestamp, strftime-style, e.g. "%Y%m%d%H%M"
    createdFormat: string        # `created` frontmatter value, strftime-style ISO 8601, default "%Y-%m-%d" (decoupled from dateFormat)
    # note tag prefix is FIXED "MiYo/Tsukai/" (not a config key, v1.2) → tag = MiYo/Tsukai/<repo>
    extraTags: string[]          # optional additional tags (default [])
    kadoServer: string           # "kado-tsukai" (MCP entry name)
    autoCapture: boolean         # default false; true → commit-nudge emits --auto. PER-REPO OVERRIDABLE.
    recapMode: string            # "bundled" (default) | "per-commit"
    triggerSubjectRegex: string  # default "^feat(\\(.+\\))?:|BREAKING CHANGE"
  RESOLUTION: per-repo key → global key → built-in default (per key, not whole-file)
               → autoCapture/recapMode/etc. are all per-repo overridable for free via this chain.
  NOTE: kadoUrl + token are NOT in Tsukai config — they live in ~/.claude.json mcpServers.kado-tsukai.
        templateName removed (v1.1). Global file: global-config.json. Per-repo: <repo-name>-<sha1-8>.json.

ENTITY: Watermark (text file)
  CONTENT: last-captured git SHA (40 hex) for repo-root keyed by <repo-name>-<sha1-8(root)>
  WRITER: skill (after capture / on --skip) → HEAD
  READER: recap-nudge.sh

ENTITY: Note (markdown written via kado-write) — built INLINE, vault-agnostic, frontmatter configurable
  FRONTMATTER (minimal default; no owner-specific taxonomy hardcoded):
    title, tags[ MiYo/Tsukai/<repo> (fixed), ...extraTags ], category(feature|architecture|decision|fix),
    created(<date(createdFormat)>, ISO 8601, unquoted — decoupled from the filename's dateFormat stamp), Summary
  BODY: "# <Title>\n\n<what / why / consequence / follow-ups>"
  PATH: <inboxPath>/<timestamp(dateFormat)>_<slug>.md
  NOTE: Tomo owns downstream enrichment/routing of MiYo/Tsukai/<repo>-tagged notes (separate Tomo work).
```

#### Integration Points
```yaml
External_Service: Kado (kado-tsukai)
  - sections: [kado-write operation=note]   # write-only, inbox-only; no kado-read
  - integration: "MCP HTTP client; tool may surface as kado-write or mcp__kado-tsukai__kado-write — reference flexibly"
  - critical_data: [note markdown, inbox path]
```

### Project Commands
```bash
Install:   ./install.sh [--defaults] [--global|--repo]
Update:    ./update.sh [--reconfigure]
Uninstall: ./uninstall.sh
Test:      bash -n <script>      # syntax; plus crafted-input hook exercises with throwaway HOME
Audit:     /skill-author          # skill quality audit before shipping
```

## Solution Strategy

- **Architecture pattern:** *Trigger / Judge / Write* separation. Deterministic bash **hooks** supply
  triggers (nudges); the **model+skill** judges and authors; **Kado** is the sole vault gateway.
- **Integration approach:** Claude Code hook events (PostToolUse/SessionStart) + a skill invoked as
  `/capture-insight`; vault I/O via Kado MCP tools only.
- **Justification:** matches ADR-020 charter and MiYo constitution (default-deny, local-first,
  no side-channel vault access). Bash hooks keep the per-Bash-call path dependency-light and fast.
- **Key decisions:** see Architecture Decisions (ADR-1..8).

## Building Block View

### Components
```mermaid
graph LR
    subgraph Repo[miyo-tomo-tsukai repo]
      SK[skills/capture-insight/SKILL.md]
      REF[skills/.../reference/note-template.md]
      CH[hooks/tomo-tsukai/commit-nudge.sh]
      RH[hooks/tomo-tsukai/recap-nudge.sh]
      CFG[config/config.example.json]
      INS[install.sh] --- UPD[update.sh] --- UNI[uninstall.sh]
    end
    INS -->|deploy| DSK[~/.claude/skills/capture-insight/]
    INS -->|deploy| DHK[~/.claude/hooks/tomo-tsukai/]
    INS -->|merge| SET[settings.json or settings.local.json]
    INS -->|seed| GCFG[~/.claude/tomo-tsukai/global-config.json]
    INS -->|write MCP| MCP[~/.claude.json mcpServers.kado-tsukai]
    SK -->|reads| GCFG
    CH -->|reads regex| GCFG
    RH -->|reads/writes| WM[~/.claude/cache/tomo-tsukai/*.captured-sha]
```

### Directory Map
**Component**: tomo-tsukai (repo)
```
Tsukai/
├── README.md                       # NEW: install, Kado prereq (read+write), config keys, capture flow
├── LICENSE                         # NEW: MIT, "Copyright (c) 2026 Marcus Breiden"
├── VERSION                         # NEW: "0.1.0" — single source of version
├── install.sh                      # NEW: deploy + wizard (global|repo) + layered config + idempotent merge + Kado detect
├── update.sh                       # NEW: idempotent re-deploy; preserve config; --reconfigure; report old→new VERSION
├── uninstall.sh                    # NEW: remove artifacts + strip Tsukai settings entries; prompt config/cache removal
├── skills/
│   └── capture-insight/
│       ├── SKILL.md                # NEW: default / --recap / --skip; config resolution; Kado read+write; watermark
│       └── reference/
│           └── note-template.md    # NEW: inline ("none") Tomo-conformant frontmatter schema
├── hooks/
│   └── tomo-tsukai/
│       ├── commit-nudge.sh         # NEW: PostToolUse(Bash); early-exit; feat:/BREAKING → nudge
│       └── recap-nudge.sh          # NEW: SessionStart; watermark seed/compare; backlog nudge
└── config/
    └── config.example.json         # NEW: default config shape (§ data models)
```
**Deployed (host, by install.sh):** `~/.claude/skills/capture-insight/`, `~/.claude/hooks/tomo-tsukai/`,
`~/.claude/tomo-tsukai/global-config.json` (+ `repos/<repo-name>-<sha1-8>.json`),
`~/.claude/cache/tomo-tsukai/`, and `mcpServers.kado-tsukai` in `~/.claude.json`.

### Implementation Examples

#### Example: Layered config resolution (skill + hooks)
**Why this example:** the per-repo→global→default precedence is the core of ADR-3/ADR-2 and must be
applied **per key**, not per file.
```bash
# resolve one config key: per-repo overrides global overrides built-in default
_repo_key() {                    # <repo-name>-<sha1-8(root)>  (readable + collision-safe)
  root="$1"
  name=$(basename "$root")
  short=$(printf '%s' "$root" | shasum | cut -c1-8)
  printf '%s-%s' "$name" "$short"
}
_cfg_get() {                     # _cfg_get <key> <default>
  key="$1"; def="$2"
  root=$(git -C "$CWD" rev-parse --show-toplevel 2>/dev/null) || root=""
  if [ -n "$root" ]; then
    repo_cfg="$HOME/.claude/tomo-tsukai/repos/$(_repo_key "$root").json"
    if [ -f "$repo_cfg" ]; then
      v=$(jq -r --arg k "$key" '.[$k] // empty' "$repo_cfg" 2>/dev/null)
      [ -n "$v" ] && { printf '%s' "$v"; return; }
    fi
  fi
  glob_cfg="$HOME/.claude/tomo-tsukai/global-config.json"
  if [ -f "$glob_cfg" ]; then
    v=$(jq -r --arg k "$key" '.[$k] // empty' "$glob_cfg" 2>/dev/null)
    [ -n "$v" ] && { printf '%s' "$v"; return; }
  fi
  printf '%s' "$def"
}
```
*Note:* `shasum` is the macOS default (Perl); on the Linux build container it may be absent —
verification uses a guard/fallback to `sha1sum`. The deployed target is macOS, where `shasum` exists.

#### Example: Idempotent settings.json hook merge (install)
**Why this example:** re-running install must never duplicate entries (ADR-1/CON-6). Match on the
hook command path before appending.
```bash
# add PostToolUse Bash hook only if absent
HOOK_CMD='$HOME/.claude/hooks/tomo-tsukai/commit-nudge.sh'
tmp=$(mktemp)
jq --arg cmd "$HOOK_CMD" '
  .hooks //= {} | .hooks.PostToolUse //= [] |
  if any(.hooks.PostToolUse[]?; (.hooks // [])[]?.command == $cmd)
  then .
  else .hooks.PostToolUse += [ {matcher:"Bash", hooks:[ {type:"command", command:$cmd} ]} ]
  end' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
```
Same pattern for SessionStart. `update.sh`/`uninstall.sh` match on the identical `command` path;
uninstall removes only the matching entry and drops a now-empty `PostToolUse`/`SessionStart` array.

#### Example: Idempotent MCP-server merge (install) — coexist with existing servers
**Why this example:** the user may already have other `mcpServers` (and possibly a prior
`kado-tsukai`). Setting an *object key* is naturally idempotent — it overwrites `kado-tsukai` and
never duplicates, while sibling servers are untouched. (Contrast the hooks case, an array, which
needs the explicit "append-only-if-absent" guard above.)
```bash
URL="http://$IP:$PORT/mcp"
CFG="$HOME/.claude.json"
[ -f "$CFG" ] || printf '{}\n' > "$CFG"          # tolerate first-run absence
# If kado-tsukai already exists with a DIFFERENT token, confirm before overwriting (don't clobber a working key).
tmp=$(mktemp)
jq --arg url "$URL" --arg tok "$TOKEN" '
  .mcpServers //= {}
  | .mcpServers["kado-tsukai"] = {type:"http", url:$url, headers:{Authorization:("Bearer " + $tok)}}
' "$CFG" > "$tmp" && mv "$tmp" "$CFG"
# Re-run safe: same key overwritten in place, sibling servers preserved.
# uninstall.sh: jq 'del(.mcpServers["kado-tsukai"])' (prompted), preserving other servers.
```

## Runtime View

### Primary Flow: `/capture-insight` (default = manual; `--auto` skips the prompts)
1. User runs `/capture-insight` (or the nudge runs `--auto` when `autoCapture` is on); skill resolves config.
2. Manual: skill gathers occasion (title/summary/body/category). `--auto`: skill derives the occasion
   from commit context (subject/body/diff) without prompts.
3. Skill builds the note **inline**: minimal configurable frontmatter + fixed tag `MiYo/Tsukai/<repo>` (+ `extraTags`).
4. `kado-write(operation=note, path=<inboxPath>/<timestamp(dateFormat)>_<slug>.md, content)`.
5. On success: watermark = `HEAD`. On Kado-unavailable: report unmet prerequisite, **no fake write**.

```mermaid
sequenceDiagram
    actor Dev
    participant Skill as capture-insight
    participant Cfg as config+watermark
    participant Kado as kado-tsukai
    Dev->>Skill: /capture-insight  (manual)  OR  nudge → --auto
    Skill->>Cfg: resolve config (repo→global→default)
    alt manual
      Dev->>Skill: title/summary/body/category
    else --auto
      Skill->>Skill: derive occasion from commit context
    end
    Skill->>Skill: build note inline (frontmatter + fixed MiYo/Tsukai/<repo> tag)
    Skill->>Kado: kado-write(note → inboxPath/<ts>_<slug>.md)
    alt write ok
      Kado-->>Skill: success
      Skill->>Cfg: watermark = HEAD
    else kado unavailable
      Skill-->>Dev: report Kado prerequisite (no write)
    end
```

### Secondary Flow: recap / skip
- `--recap`: `git log <watermark>..HEAD` → summarize notable → write per `recapMode`
  (`bundled` = one recap note, section per commit; `per-commit` = one note each) via Kado → watermark = HEAD.
- `--skip`: watermark = HEAD, no write.

### Trigger Flows
- **commit-nudge (PostToolUse Bash):** parse stdin `command`; `case` early-exit unless `*git commit*`;
  resolve repo root + last commit message; if subject matches trigger regex or body has `BREAKING CHANGE`
  → emit `additionalContext`. The nudge text instructs `/capture-insight --auto` iff `autoCapture`
  resolves true (else it *suggests* manual `/capture-insight`). Otherwise exit 0 silently.
- **recap-nudge (SessionStart):** resolve repo root; `mkdir -p` cache; key = `<repo-name>-<sha1-8(root)>`;
  if no watermark → seed to HEAD, no nudge; if watermark==HEAD → exit; else list notable commits since
  watermark → emit nudge (does NOT advance watermark).

### Error Handling
- Missing `jq` → hooks/scripts exit 0 (hooks) / abort with message (install).
- Not a git repo (hook `cwd`) → exit 0 silently.
- Kado unreachable / tool missing → skill reports prerequisite + next-steps; never simulates a write.
- Malformed/locked settings.json → jq merge writes to a temp file then `mv` (atomic-ish); on jq error, abort without partial write.
- Per-repo install outside a git repo → fall back to global with a warning (Open Question O-1).

### Complex Logic
```
ALGORITHM: recap-nudge
INPUT: stdin{cwd}
1. jq-guard; parse cwd; root = git toplevel(cwd) else exit 0
2. cache=~/.claude/cache/tomo-tsukai; mkdir -p; key=<repo-name>-<sha1-8(root)>; WM=cache/key.captured-sha
3. HEAD = git rev-parse HEAD
4. IF !exists(WM): write HEAD→WM; exit 0          # first contact, no nudge over history
5. BASE = read(WM); IF BASE==HEAD: exit 0
6. NOTABLE = git log BASE..HEAD --pretty=%s | grep -iE trigger
7. IF empty(NOTABLE): exit 0
8. emit additionalContext(list up-to-5 NOTABLE + resolve options); DO NOT write WM
```

## Deployment View

### Single Application Deployment
- **Environment:** macOS host Claude Code sessions (primary). Linux/container = deferred pickup.
- **Configuration:** `~/.claude/tomo-tsukai/global-config.json` (+ per-repo overrides); `mcpServers.kado-tsukai`
  in global `~/.claude.json` (written by install; write-only/inbox-only key).
- **Dependencies:** `bash` (3.2-safe), `jq`, `git`, `shasum`; a reachable Kado server.
- **Performance:** commit-nudge must add negligible latency to non-commit Bash calls (early-exit before any git work where possible).

### Multi-Component Coordination
**N/A** for v0.1 (single host toolkit). Docker-template wiring is a separate later pickup.

## Cross-Cutting Concepts

### System-Wide Patterns
- **Security/Privacy:** default-deny via Kado gates; outbound-only; no token in tracked files; no telemetry; metadata-only local state (watermark SHA, config) — no vault content cached.
- **Error Handling:** local fail-safe — hooks never block the session (always exit 0); scripts abort loudly only for unrecoverable setup errors (missing jq).
- **Performance:** per-Bash-call early-exit; jq guards; no network in hooks.
- **Logging/Auditing:** none in Tsukai (Kado keeps its own audit log of writes). Nudges are transient `additionalContext`, not persisted.

### User Interface & UX
CLI only. Install opens with a **Tomo-style splash screen**, then `read` prompts with `[default]`
shown. `--defaults` is non-interactive *only if a global-config already exists* (else it prompts).
```
$ ./install.sh
   ╔══════════════════════════════╗
   ║   友使い  Tomo Tsukai  vX.Y   ║   ← splash (Tomo-style)
   ╚══════════════════════════════╝
Install scope?  [1] global (all projects)  [2] this repo only   > 1
Inbox path                 [100 Inbox/]        >
Filename date format       [%Y%m%d%H%M]        >
Extra tags (optional, CSV)  []                 >   # tag prefix MiYo/Tsukai/<repo> is fixed, not prompted
Auto-capture (--auto)?     [n]                 >
Kado server name           [kado-tsukai]       >
Kado host/ip               [127.0.0.1]         >
Kado port                  [23026]             >
Kado token                 (hidden input)      >
✓ Deployed skill + hooks · merged hooks into ~/.claude/settings.json · wrote global-config
✓ Wrote mcpServers.kado-tsukai → ~/.claude.json (one host target)
⚠ Kado: server 'kado-tsukai' not reachable yet — see README "Kado prerequisite"
```

## Architecture Decisions

- [x] **ADR-1 Install/update is an interactive wizard (not seed-if-absent):** prompts with `--defaults` fallback.
  - Rationale: config (scope/template/paths) is a per-environment choice best made at install time.
  - Trade-offs: more script logic than a static seed; needs a non-interactive path for CI.
  - User confirmed: **CONFIRMED** (2026-06-06)
- [x] **ADR-2 Layered config (per-repo → global → built-in), resolved per key:** global holds defaults.
  - Rationale: enables global OR per-repo installs; per-repo prompts pre-fill from global.
  - Trade-offs: per-key resolution logic in skill + both hooks.
  - User confirmed: **CONFIRMED**
- [x] **ADR-3 Per-repo config centralized under `~/.claude/tomo-tsukai/repos/` (filename per ADR-11):**
  - Rationale: keeps arbitrary target repos clean (no dropped files); mirrors watermark keying.
  - Trade-offs: config not visible inside the repo it governs; keyed by path (moves if repo relocates).
  - User confirmed: **CONFIRMED**
- [x] **ADR-4 Per-repo hook registration in `<repo>/.claude/settings.local.json` (gitignored):**
  - Rationale: private/per-machine; not forced on clones.
  - Trade-offs: not shared with collaborators (acceptable — single-owner).
  - User confirmed: **CONFIRMED**
- [x] **ADR-5 (revised v1.1) Notes built INLINE; no vault template, no `kado-read`:**
  - Rationale: simpler; Kado scope stays **write-only, inbox-only**; vault-agnostic; Tomo owns
    downstream handling of `MiYo/Tsukai/<repo>`-tagged notes. (Reverses the v1.0 kado-read template.)
  - Trade-offs: no central template; note shape lives in the skill + config (minimal default, configurable).
  - User confirmed: **CONFIRMED (revised 2026-06-06)**
- [x] **ADR-6 `update.sh` ships versions only; config change via `--reconfigure`:**
  - Rationale: non-destructive updates; predictable.
  - Trade-offs: users must remember `--reconfigure` to change config during an update.
  - User confirmed: **CONFIRMED**
- [x] **ADR-7 Plain `VERSION` file (not package.json), MIT LICENSE:**
  - Rationale: bash toolkit, no node deps; single source of version for update reporting.
  - Trade-offs: none significant.
  - User confirmed: **CONFIRMED**
- [x] **ADR-8 Trigger/Judge/Write separation (deterministic hooks nudge; model judges+writes):**
  - Rationale: ADR-020 charter; keeps judgment with the model, determinism with hooks.
  - Trade-offs: nudges can fire when no note is warranted (advisory, low cost).
  - User confirmed: **CONFIRMED**
- [x] **ADR-9 (v1.1) Opt-in automation (`autoCapture` → nudge carries `--auto`); manual is default:**
  - Rationale: hands-free capture for those who want it without forcing it on every commit.
  - Trade-offs: auto can write unwanted notes; mitigated by default-off + (Could-Have) per-repo override.
  - User confirmed: **CONFIRMED (2026-06-06)**
- [x] **ADR-10 (v1.1) Install writes the `kado-tsukai` MCP server (ip/port/token) to global `~/.claude.json`:**
  - Rationale: one Kado target per host; one guided setup pass; token in home (untracked), never a tracked file.
  - Trade-offs: install now handles a secret (mitigated: home-only, uninstall prompts removal, never tracked).
  - User confirmed: **CONFIRMED (2026-06-06)**
- [x] **ADR-11 (v1.1) Per-repo config/watermark key = `<repo-name>-<sha1-8(root)>`:**
  - Rationale: human-readable AND collision-safe (same-named repos at different paths don't clash).
  - Trade-offs: slightly longer filename than a bare name; still keyed by path so it moves if the repo relocates.
  - User confirmed: **CONFIRMED (2026-06-06)**
- [x] **ADR-12 (v1.1) Global config file = `global-config.json`; `--defaults` requires it to exist:**
  - Rationale: explicit global baseline; `--defaults` can't apply non-existent defaults, so it prompts instead.
  - Trade-offs: first run is always interactive (acceptable).
  - User confirmed: **CONFIRMED (2026-06-06)**
- [x] **ADR-13 (v1.2) Note tag prefix is FIXED `MiYo/Tsukai/` (removed config key `tagBase`):**
  - Rationale: a stable, predictable tag (`MiYo/Tsukai/<repo>`) makes Tomo's matching/skill-building
    trivial (miyo-tomo#47). The repo suffix stays; `extraTags` stays configurable.
  - Trade-offs: the prefix can no longer be re-branded per install — acceptable for a single-owner toolkit.
  - User confirmed: **CONFIRMED (2026-06-07)**

## Quality Requirements
- **Performance:** non-commit Bash calls incur only a jq-guard + `case` test (no git/network) before exit.
- **Usability:** install completes in one pass; defaults visible at every prompt; `--defaults` non-interactive.
- **Security:** no token persisted to tracked files; all vault writes via Kado; no vault content in local state.
- **Reliability:** hooks never block a session (always exit 0); settings merges idempotent (double-run = no dupes); config seeded only-if-absent unless `--reconfigure`.

## Acceptance Criteria (EARS)

**Capture (PRD F1):**
- [ ] WHEN the user runs `/capture-insight` with Kado reachable, THE SYSTEM SHALL write a Tomo-conformant note to `<inboxPath>/<YYYYMMDD-HHmm>_<slug>.md` via `kado-write` and set the watermark to `HEAD`.
- [ ] IF Kado is unreachable, THEN THE SYSTEM SHALL report the unmet prerequisite and SHALL NOT write or simulate a note.

**Recap/skip (PRD F2):**
- [ ] WHEN the user runs `--recap` with backlog commits, THE SYSTEM SHALL summarize notable commits, write note(s) via Kado, and advance the watermark to `HEAD`.
- [ ] WHEN the user runs `--skip`, THE SYSTEM SHALL advance the watermark to `HEAD` with no write.

**commit-nudge (PRD F3):**
- [ ] WHILE a Bash call is not a `git commit`, THE SYSTEM SHALL exit 0 with no output.
- [ ] WHEN a `git commit` subject matches the trigger regex, THE SYSTEM SHALL emit a PostToolUse `additionalContext` nudge.

**recap-nudge (PRD F4):**
- [ ] IF no watermark exists for the repo, THEN THE SYSTEM SHALL seed it to `HEAD` and emit no nudge.
- [ ] WHEN notable commits exist since the watermark, THE SYSTEM SHALL emit a SessionStart nudge and SHALL NOT advance the watermark.

**Install/update/uninstall (PRD F5):**
- [ ] WHEN install runs, THE SYSTEM SHALL let the user choose global vs per-repo and register hooks in the matching settings file.
- [ ] WHEN install runs twice, THE SYSTEM SHALL NOT create duplicate hook entries.
- [ ] WHERE `--defaults` is passed, THE SYSTEM SHALL apply defaults without prompting.
- [ ] WHEN update runs, THE SYSTEM SHALL re-deploy idempotently, preserve config, and report old→new VERSION.
- [ ] WHEN uninstall runs, THE SYSTEM SHALL remove artifacts and Tsukai hook entries and prompt before removing config/cache.

**Config / inline note (PRD F7):**
- [ ] WHERE a per-repo config key exists, THE SYSTEM SHALL prefer it over the global key, falling back to built-in defaults.
- [ ] THE SYSTEM SHALL build the note INLINE (no `kado-read`) and tag it the fixed `MiYo/Tsukai/<repo>` plus `extraTags`.

**Automation (PRD F2):**
- [ ] WHERE `autoCapture` is true, WHEN the commit-nudge fires for a notable commit, THE SYSTEM SHALL instruct `/capture-insight --auto`.
- [ ] WHEN `--auto` runs, THE SYSTEM SHALL derive the occasion from commit context and write without prompts.

**MCP wiring (PRD F6):**
- [ ] WHEN the install Kado step runs, THE SYSTEM SHALL write `mcpServers.kado-tsukai` (url from ip:port, Bearer token) to global `~/.claude.json` and SHALL NOT write the token to any tracked or `~/.claude/tomo-tsukai/` file.

## Risks and Technical Debt

### Known Technical Issues
- None yet (greenfield). PostToolUse `additionalContext` same-turn timing must be re-verified against current Claude Code docs during build.

### Technical Debt
- Recap trigger filter is lossy (`feat:`/`BREAKING` misses arch changes as `refactor:`) — ADR-020 §9; Could-Have refinement.

### Implementation Gotchas
- `commit-nudge.sh` runs on **every** Bash call — the non-commit early-exit must come before any expensive work.
- `shasum` (macOS) vs `sha1sum` (Linux) — the `<repo-name>-<sha1-8>` key MUST be computed identically by the skill, both hooks, and install; guard in the cross-platform test.
- jq present but `settings.json` / `~/.claude.json` may contain unrelated user entries — hook + MCP merges must preserve them.
- The Kado tool name may be `kado-write` or `mcp__kado-tsukai__kado-write` — reference it flexibly.
- Per-repo install drops a gitignored `.claude/settings.local.json` into the target repo — confirm `.gitignore` covers it (it does in MiYo repos).
- The token is a secret: never echo it back, never write it to `~/.claude/tomo-tsukai/*` or any tracked file — only to `~/.claude.json`. Use hidden `read` input.
- `--auto` must NOT prompt (it runs from a nudge context) — it derives everything from commit context and config.

## Glossary

### Domain Terms
| Term | Definition | Context |
|------|------------|---------|
| Capture | An initial Obsidian note recording a noteworthy coding event | The core output of the toolkit |
| Watermark | The last git SHA captured for a repo | Drives recap backlog detection |
| Nudge | A transient `additionalContext` prompt from a hook | Trigger, not an action |

### Technical Terms
| Term | Definition | Context |
|------|------------|---------|
| Layered config | per-repo overrides global overrides built-in default, per key | ADR-2/ADR-3 |
| Idempotent merge | re-running install adds no duplicate hook entries | CON-6, install |
| Trigger/Judge/Write | hooks trigger, model judges+writes, Kado persists | ADR-8 architecture |

### API/Interface Terms
| Term | Definition | Context |
|------|------------|---------|
| `kado-write` | Kado MCP tool; `operation=note` writes a vault note (inbox-only) | Only outbound call |
| `kado-tsukai` | The Kado MCP server entry in `~/.claude.json` | One host target; ip/port/token from install |
| `autoCapture` | Config flag; true → commit-nudge emits `--auto` | Opt-in automation (ADR-9) |
| PostToolUse / SessionStart | Claude Code hook events | commit-nudge / recap-nudge |
