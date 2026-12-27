# Tsukai (友使い) — MiYo Tomo Coding-Session Sender Toolkit

A Claude Code toolkit (skill + nudge hooks + scripts) that captures noteworthy coding
events into the Obsidian vault inbox via Kado's `kado-write` MCP tool, for later sifting
by Tomo. Outbound MCP client only — no port, no server, no external surface.

@~/Kouzou/standards/general.md
@~/Kouzou/projects/miyo/team.md
@.claude/rules/project-context.md

## Charter
- Kokoro **ADR-020** (`Kokoro/global/decisions/ADR-020-tomo-tsukai-charter.md`) — the *why*.
- Build spec: `_inbox/from-kouzou/` (the *what to build*, forwarded from the Kokoro→Kouzou handoff).

## Status
Scaffold stage (2026-06-06). Repo + Docker dev environment set up; the `capture-insight`
skill, nudge hooks, and install/update/uninstall scripts are not yet built.

## Rules
- More than 2 files: short plan in chat; features via `/xdd`. No self-started Plan Mode (see `~/Kouzou/standards/general.md`)
- Commit after every completed task (feature branches only — pre-commit blocks `main`)
- All scripts bash, macOS bash 3.2 safe (no `${var^}`, no assoc arrays, no `mapfile`); `jq`-guarded; early-exit fast
- Audit the skill with `/skill-author` before shipping
- Tsukai never touches the vault filesystem — all vault contact is via Kado's MCP tools
- When changes affect other repos → create handoff in `_outbox/`
- Write to memory immediately — do not wait for end of session

## Scope boundary
Kado is the only external-inbound vault surface; Tsukai reaches outward to Kado as a client
and accepts no inbound traffic. Wiring Tsukai into the claude-docker template (so MiYo Docker
sessions get the toolkit) is a separate, later pickup — not part of the initial build.
