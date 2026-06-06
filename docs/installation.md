# Installation

## Prerequisites

- `bash` (macOS bash 3.2 compatible), `jq`, and `git` on your PATH.
- Obsidian with the Kado plugin, and a reachable Kado server.
- A Kado API key that is **write-scoped and limited to your inbox folder** — you create it in
  Kado's settings; install wires it but never generates it.
- macOS host sessions are the primary target. (Container/Docker sessions are a separate, later setup.)

## Install

Run the wizard from the repo root:

```bash
./install.sh
```

It walks you through:

1. **Splash + scope** — *global* (hooks fire in every project, registered in
   `~/.claude/settings.json`) or *this repo only* (`<repo>/.claude/settings.local.json`).
2. **Config prompts** — pre-filled from your global config, or built-in defaults if there is none.
3. **Kado connection** — host, port, and write-scoped token, written to `mcpServers.kado-tsukai`
   in `~/.claude.json` (one target per host; the token is stored only there, never in a tracked file).
4. **Hook registration** — idempotent; re-running install never duplicates entries.

Non-interactive: `./install.sh --defaults` applies your existing global config without prompts
(falls back to prompting if none exists). Provide Kado credentials via the `TSK_KADO_HOST`,
`TSK_KADO_PORT`, and `TSK_KADO_TOKEN` environment variables.

Where things land:

```
~/.claude/skills/capture-insight/        the skill
~/.claude/hooks/tomo-tsukai/             commit-nudge.sh, recap-nudge.sh
~/.claude/tomo-tsukai/global-config.json (+ repos/<repo-name>-<sha1-8>.json)
~/.claude/cache/tomo-tsukai/             watermarks
~/.claude.json                           → mcpServers.kado-tsukai
```

Open a **new** Claude Code session afterwards so the skill, hooks, and MCP server load.

## Verify the installation

Self-test (no Kado required):

```bash
./test/run-tests.sh
```

Exit 0 means the hooks and the install/update/uninstall lifecycle work.

Live check (Kado wired): in a fresh session, make a `feat:` commit — the commit-nudge suggests
`/capture-insight`; run it, and a tagged note appears in your inbox in Obsidian. The full
end-to-end checklist is in the README under "Verifying end-to-end (host)".

## Updating

```bash
git pull
./update.sh
```

`update.sh` re-deploys the skill + hooks to the current VERSION, **preserves your config**, and
reports the old → new version. `./update.sh --reconfigure` also re-runs the wizard.

## Next steps

- [Configuration](configuration.md) — every setting plus the layered global/per-repo resolution.
- [Usage](usage.md) — capturing insights and the nudge-driven flow.
- If you skipped Kado during install, complete the Kado prerequisite before your first capture.
