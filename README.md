# Tsukai (友使い) — capture-insight toolkit

A Claude Code toolkit that captures noteworthy coding events — a feature shipping, an architecture
decision, a significant fix — as initial notes into your Obsidian inbox, for later sifting by Tomo.

The **model judges** whether an event is worth a note and **writes** it; deterministic **nudge hooks**
only supply the trigger. All vault contact goes through **Kado**'s `kado-write` MCP tool — Tsukai is
an outbound MCP client only: no server, no port, and it never touches the vault filesystem.

Toolkit id: `tomo-tsukai` · first skill: `capture-insight` → `/capture-insight`.
Full spec: [`docs/XDD/specs/001-capture-insight-toolkit/`](docs/XDD/specs/001-capture-insight-toolkit/).

> **Status:** in build (2026-06-06). Host coding sessions first; Docker-template wiring is a later pickup.

## What it does

- **`/capture-insight`** — capture the current occasion as a tagged inbox note (manual).
- **`/capture-insight --auto`** — capture without prompts, deriving the occasion from commit context
  (the commit-nudge uses this automatically when `autoCapture` is on).
- **`/capture-insight --recap`** — record the backlog of notable commits since the last capture.
- **`/capture-insight --skip`** — discard that backlog (advance the watermark, write nothing).
- **commit-nudge** (PostToolUse) — after a `feat:` / `BREAKING CHANGE` commit, suggests a capture.
- **recap-nudge** (SessionStart) — reminds you when notable commits accumulated since the last capture.

Each note is built **inline** and tagged `<tagBase><repo>` (default `MiYo/Tsukai/<repo>`). Tsukai does
not impose a vault schema — Tomo owns downstream routing/enrichment (see `miyo-tomo#47`).

## Requirements

- `bash` (macOS bash 3.2 compatible), `jq`, `git`.
- A reachable **Kado** server with a **write-scoped, inbox-only** API key.

## Install

```bash
./install.sh            # interactive wizard (splash → scope → config → Kado → hooks)
./install.sh --defaults # non-interactive (only if a global config already exists)
```

The wizard:

1. Asks **global** install (registers hooks in `~/.claude/settings.json`, fires in all projects) or
   **per-repo** install (registers in `<repo>/.claude/settings.local.json`, fires only there).
2. Gathers config (defaults pre-filled from your global config) — see **Config** below.
3. **Wires the Kado MCP server**: prompts host/port/token and writes `mcpServers.kado-tsukai` into
   global `~/.claude.json` (one Kado target per host). The token is stored only there — never in a
   tracked repo file or any `~/.claude/tomo-tsukai/` config.
4. Registers the two nudge hooks (idempotent merge — re-running never duplicates entries).

Update and uninstall:

```bash
./update.sh                 # re-deploy skill+hooks to the current VERSION; preserves config
./update.sh --reconfigure   # also re-run the config wizard
./uninstall.sh              # remove skill+hooks and Tsukai settings/MCP entries (config removal prompted)
```

## Kado prerequisite

Tsukai writes nothing until Kado is reachable. In Obsidian → Kado settings, create a **write-scoped**
key whose path-ACL covers your inbox folder (default `100 Inbox/`) and whose capability allows note
writes. `install.sh` collects the host/port/token and writes the MCP entry for you; it never generates
or fabricates a token. Host sessions use `127.0.0.1`; container sessions (a later pickup) use
`host.docker.internal`.

## Config

Layered: a per-repo config overrides the global config, which overrides built-in defaults — resolved
**per key**.

- Global: `~/.claude/tomo-tsukai/global-config.json`
- Per-repo: `~/.claude/tomo-tsukai/repos/<repo-name>-<sha1-8>.json`

| Key | Default | Meaning |
|-----|---------|---------|
| `inboxPath` | `100 Inbox/` | Vault folder notes are written to (via Kado) |
| `dateFormat` | `%Y%m%d%H%M` | `date`-style format for the filename timestamp |
| `tagBase` | `MiYo/Tsukai/` | Note tag = `tagBase` + repo name |
| `extraTags` | `[]` | Additional tags applied to every note |
| `kadoServer` | `kado-tsukai` | Name of the Kado MCP server entry |
| `autoCapture` | `false` | `true` → commit-nudge captures via `--auto` (per-repo overridable) |
| `recapMode` | `bundled` | `--recap` output: `bundled` (one note) or `per-commit` |
| `triggerSubjectRegex` | `^feat(\(.+\))?:\|BREAKING CHANGE` | Which commits the hooks treat as notable |

> The Kado URL and token are **not** in this config — they live in `~/.claude.json`
> (`mcpServers.kado-tsukai`), written by install.

## Deployed layout (on the host)

```
~/.claude/skills/capture-insight/      the skill
~/.claude/hooks/tomo-tsukai/           commit-nudge.sh, recap-nudge.sh
~/.claude/tomo-tsukai/global-config.json
~/.claude/tomo-tsukai/repos/<repo-name>-<sha1-8>.json   (per-repo installs)
~/.claude/cache/tomo-tsukai/<repo-name>-<sha1-8>.captured-sha   (watermark)
~/.claude.json  →  mcpServers.kado-tsukai
```

## Tests

```bash
./test/run-tests.sh   # no Kado required — exercises hooks + install/update/uninstall lifecycle
```

Runs against a throwaway `HOME` and temp git repos; covers the nudge behavior matrix and the full
lifecycle (idempotent merges, foreign hook/MCP preservation, clean uninstall). Exit 0 = all pass.

## Verifying end-to-end (host)

The hooks and lifecycle scripts are covered by automated checks, but the live Kado round-trip can
only be verified on the host (the toolkit deploys to `~/.claude/` and needs Kado reachable). After
`./install.sh`:

1. **Wire Kado** — create a write-scoped, inbox-only key; install writes `mcpServers.kado-tsukai`.
   Open a new Claude Code session so the MCP tool loads.
2. **commit-nudge** — make a `feat:` commit; confirm the PostToolUse nudge appears (suggesting
   `/capture-insight`, or `--auto` if `autoCapture` is on).
3. **capture** — run `/capture-insight`; confirm a tagged note appears in your inbox folder in Obsidian.
4. **recap-nudge** — start a new session with notable commits since the last capture; confirm the
   SessionStart recap nudge lists them.
5. **resolve** — run `/capture-insight --recap` (writes the backlog) or `--skip` (discards it);
   confirm the watermark advanced and the nudge no longer fires next session.

## Privacy

Local-first, outbound-only, no telemetry. All vault access is via Kado (write-only, inbox-only);
local state is metadata only (a watermark SHA + your config). See the MiYo constitution (privacy L1).

<!-- doc-product:documentation:start -->
## Documentation

- [Installation](docs/installation.md) — TODO: Guide a new user from zero to a working Tsukai install (including the Kado prerequisite) and verify it responds.
- [Configuration](docs/configuration.md) — TODO: Document every user-configurable option — name, type, default, and what it controls — including the layered global/per-repo resolution.
- [Usage](docs/usage.md) — TODO: Show how to capture insights after install — the /capture-insight modes and the nudge-driven flow.
- [Troubleshooting](docs/troubleshooting.md) — TODO: Help a user recover from common failure modes (Kado not wired, nudges not firing, write rejected) without reaching the author.
<!-- doc-product:documentation:end -->

## License

MIT — see [LICENSE](LICENSE).
