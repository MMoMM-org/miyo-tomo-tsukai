# Configuration

This page is derived from the install wizard (`install.sh` prompts) and the default values in
`config/config.example.json` — those are the source of truth for Tsukai configuration.

## Configuration sources

Tsukai resolves each setting **per key**, in this order (first hit wins):

1. **Per-repo config** — `~/.claude/tomo-tsukai/repos/<repo-name>-<sha1-8>.json` (written by a
   per-repo install)
2. **Global config** — `~/.claude/tomo-tsukai/global-config.json` (written by a global install)
3. **Built-in default** — from `config/config.example.json`

The `install.sh` wizard gathers these values (pre-filling prompts from the global config, or the
built-in defaults if there is no global config) and writes them to the chosen scope. Re-run the
wizard with `./install.sh` (or `./update.sh --reconfigure`) to change them.

The Kado **connection** (host, port, token) is **not** part of this config — it lives in the MCP
server entry `mcpServers.kado-tsukai` in `~/.claude.json` (one target per host), also written by
the install wizard. See "Kado connection" below.

## Settings reference

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `inboxPath` | `string` | `100 Inbox/` | Vault folder that capture notes are written to (via Kado). Should end with `/`. |
| `dateFormat` | `string` | `%Y%m%d%H%M` | `date`-style format for the **filename** timestamp (compact and lexically sortable). |
| `createdFormat` | `string` | `%Y-%m-%d` | `date`-style format for the note's `created` frontmatter value. Decoupled from `dateFormat` and emitted unquoted, so it stays ISO 8601 and parses as a date in Dataview/Obsidian date columns. Use `%Y-%m-%dT%H:%M` to retain time-of-day. |
| `extraTags` | `string[]` | `[]` | Additional tags applied to every note (comma-separated at the install prompt). |
| `kadoServer` | `string` | `kado-tsukai` | Name of the Kado MCP server entry (in `~/.claude.json`) the skill writes through. |
| `autoCapture` | `boolean` | `false` | When `true`, the commit-nudge instructs `/capture-insight --auto` (capture without confirmation). Overridable per repo. |
| `recapMode` | `"bundled" \| "per-commit"` | `bundled` | How `--recap` writes a backlog: one bundled note (section per commit) or one note per notable commit. |
| `triggerSubjectRegex` | `string` | `^feat(\(.+\))?:\|BREAKING CHANGE` | Which commit subjects the nudge hooks treat as notable. |

> The note tag is **fixed** as `MiYo/Tsukai/<repo>` (prefix + repo name) and is **not** a config key —
> a stable, predictable tag for Tomo to match (see `miyo-tomo#47`). Use `extraTags` to add more tags.

### Kado connection (stored in `~/.claude.json`, not in the Tsukai config)

| Prompt | Default | Description |
|--------|---------|-------------|
| Kado host/ip | `127.0.0.1` | Kado server host. Host sessions use `127.0.0.1`; container sessions use `host.docker.internal`. |
| Kado port | `23026` | Kado server port. |
| Kado token | — | A **write-scoped, inbox-only** bearer token. Stored only in `~/.claude.json` (home, untracked) — never in a tracked repo file. Provide non-interactively via the `TSK_KADO_TOKEN` env var (with `TSK_KADO_HOST` / `TSK_KADO_PORT`). |

## Example configuration

The built-in defaults (`config/config.example.json`), which the global config starts from:

```json
{
  "inboxPath": "100 Inbox/",
  "dateFormat": "%Y%m%d%H%M",
  "createdFormat": "%Y-%m-%d",
  "extraTags": [],
  "kadoServer": "kado-tsukai",
  "autoCapture": false,
  "recapMode": "bundled",
  "triggerSubjectRegex": "^feat(\\(.+\\))?:|BREAKING CHANGE"
}
```

A per-repo override only needs the keys it changes — missing keys fall back to the global config,
then to these defaults. For example, to enable auto-capture in one repo only:

```json
{
  "autoCapture": true
}
```
