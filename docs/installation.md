# Installation

## Prerequisites

- `bash` (macOS bash 3.2 compatible), `jq`, and `git` on your PATH.
- Obsidian with the Kado plugin, and a reachable Kado server.
- A Kado API key that is **write-scoped and limited to your inbox folder**. You create it in Kado's
  settings — see the [Kado documentation](https://github.com/MMoMM-org/miyo-kado) for how to issue a
  scoped key (that is the source of truth). Install wires the key but never generates it.
- macOS host sessions are the primary target. (Container/Docker sessions are a separate, later setup.)

## Quick install (no clone)

The fastest path — fetches the toolkit straight from the public repo, no local checkout:

```bash
curl -fsSL https://raw.githubusercontent.com/MMoMM-org/miyo-tomo-tsukai/main/bootstrap.sh | bash
```

`bootstrap.sh` downloads the files listed in `manifest.txt` into a temporary directory and runs the
normal install wizard from there. The wizard's prompts still work under `curl … | bash` (it reads
the terminal directly). Variants:

```bash
curl -fsSL …/main/bootstrap.sh | bash -s -- --update      # re-deploy/update an existing install
curl -fsSL …/main/bootstrap.sh | bash -s -- --uninstall   # remove the toolkit
```

Pin a specific version instead of the latest `main` by exporting `TSUKAI_REF` (a git tag or commit
sha) before the pipe: `TSUKAI_REF=v0.2.0 curl -fsSL …/bootstrap.sh | bash`.

## Get the repo (local / development)

For development, or to run the test suite, clone instead:

```bash
git clone https://github.com/MMoMM-org/miyo-tomo-tsukai.git
cd miyo-tomo-tsukai
```

The install, update, uninstall, and test commands below are all run from this repo root.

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

**Optional self-test (no Kado required):**

```bash
./test/run-tests.sh
```

Exit 0 means the hooks and the install/update/uninstall lifecycle work. This is a quick confidence
check; it does not exercise the live Kado round-trip.

**End-to-end check (Kado wired):** the live round-trip can only be verified on the host. After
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

## Updating

From a clone:

```bash
git pull
./update.sh
```

Or remotely, without a clone:

```bash
curl -fsSL https://raw.githubusercontent.com/MMoMM-org/miyo-tomo-tsukai/main/bootstrap.sh | bash -s -- --update
```

`update.sh` re-deploys **only the artifacts whose `# version:` stamp changed** (the skill bundle is
keyed off `SKILL.md`), **preserves your config**, and reports each unit's old → new version plus the
root VERSION. `./update.sh --reconfigure` also re-runs the wizard.

## Next steps

- [Configuration](configuration.md) — every setting plus the layered global/per-repo resolution.
- [Usage](usage.md) — capturing insights and the nudge-driven flow.
- If you skipped Kado during install, complete the Kado prerequisite before your first capture.
