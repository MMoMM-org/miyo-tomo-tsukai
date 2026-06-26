# Specification: 001-capture-insight-toolkit

## Status

| Field | Value |
|-------|-------|
| **Created** | 2026-06-06 |
| **Current Phase** | Implemented |
| **Last Updated** | 2026-06-06 |

## Documents

| Document | Status | Notes |
|----------|--------|-------|
| requirements.md | completed | WHAT/WHY — 6 features, MoSCoW, EARS-ready ACs; market/user-research N/A (internal toolkit) |
| solution.md | completed | HOW — Trigger/Judge/Write arch, layered config, Kado read/write, 8 ADRs (all confirmed), traced algorithms |
| plan/ | completed | 5 phases, ~22 tasks, Prime→Test→Implement→Validate (bash-adapted), all ACs mapped |

**Status values**: `pending` | `in_progress` | `completed` | `skipped`

## Decisions Log

| Date | Decision | Rationale |
|------|----------|-----------|
| 2026-06-06 | Author formal XDD spec before implementation | User wants to read/annotate the full spec (PRD+SDD+PLAN) before any code is written |
| 2026-06-06 | Install/update is an interactive wizard (not seed-if-absent) | User-chosen config at install time; `--defaults` flag for non-interactive |
| 2026-06-06 | Layered config: global defaults + per-repo override | Lets the user run a global OR per-repo install; per-repo prompts pre-fill from global |
| 2026-06-06 | Per-repo config centralized at `~/.claude/tomo-tsukai/repos/<hash>.json` | Keeps arbitrary target repos clean; mirrors watermark cache keying |
| 2026-06-06 | Per-repo hook registration in `.claude/settings.local.json` (gitignored) | Private, per-machine; not forced on repo clones |
| 2026-06-06 | `update.sh` ships versions only; config change via `--reconfigure` | Non-destructive updates |
| 2026-06-06 | **v1.1 review: drop vault template** — notes built inline; Kado **write-only, inbox-only** | Simpler; vault-agnostic; Tomo owns downstream handling (supersedes the earlier kado-read decision) |
| 2026-06-06 | v1.1: configurable `tagBase` (default `MiYo/Tsukai/`)+`<repo>`, `inboxPath`, `dateFormat`; minimal configurable frontmatter | No owner-specific vault taxonomy hardcoded |
| 2026-06-06 | v1.1: opt-in `autoCapture` → nudge carries `--auto`; manual default | Hands-free option without forcing it |
| 2026-06-06 | v1.1: install wires `mcpServers.kado-tsukai` (ip/port/token) into global `~/.claude.json`; one host target | One guided setup; token home-only, never tracked |
| 2026-06-06 | v1.1: global config = `global-config.json`; per-repo key = `<repo-name>-<sha1-8>`; `--defaults` needs global-config; splash screen | Readability + collision-safety + explicit baseline |
| 2026-06-06 | Filed miyo-tomo#47 — Tomo-side Tsukai-tag handling | Downstream routing is Tomo's responsibility |
| 2026-06-06 | Frontmatter default = `title, tags, category, created, Summary` (configurable) | category is a free routing signal for Tomo; no owner taxonomy hardcoded |
| 2026-06-06 | Recap default `bundled`; config `recapMode = bundled\|per-commit` | Less inbox clutter by default; granular when wanted |
| 2026-06-06 | `autoCapture` per-repo overridable (not global-only) | Falls out of layered config for free; auto-in-some-repos is useful |
| 2026-06-06 | Implementation complete | Built on feat/capture-insight-toolkit: skill (PICS, /skill-author audited), 2 hooks (10/10 matrix), lib+install/update/uninstall (25/25 lifecycle). bash 3.2 clean. Host Kado e2e left to operator (README). |
| 2026-06-07 | v1.2: note tag prefix made **fixed** `MiYo/Tsukai/<repo>` (removed config key `tagBase`); `extraTags` stays configurable | Stable, predictable tag simplifies Tomo matching/skill-building (miyo-tomo#47). See ADR-13. |
| 2026-06-07 | Bugfix: empty `extraTags` CSV no longer writes a 0-byte config (built via `jq -n --arg`); test assertion hardened to check real keys | A latent bug — `jq -R` on empty input broke `--argjson`, so a default install persisted no config; the weak `jq -e .` test passed an empty file. |
| 2026-06-26 | New config key `createdFormat` (default `%Y-%m-%d`) decouples the `created` frontmatter from the filename `dateFormat`; `created` now emitted as unquoted ISO 8601 | Tomo handoff (spec 025 tag-handler compose): `created` rendered verbatim into a Dev Log table's Date column — the compact `%Y%m%d%H%M` stamp was unreadable and not date-parseable. Filename stamp unchanged. |

## Context

Build the Tomo Tsukai toolkit per Kouzou handoff
`_inbox/from-kouzou/2026-06-06_kouzou-to-tsukai_build-toolkit.md` (charter: Kokoro ADR-020).
A Claude Code toolkit (not a plugin) that captures noteworthy coding events as initial notes
into the Obsidian inbox **via Kado's MCP tools** for later sifting by Tomo. The model judges and
writes; deterministic nudge hooks supply the trigger. Outbound MCP client of Kado only — no
server, no port, never touches the vault filesystem.

The spec departs from the embedded build spec in four discussed ways: interactive install wizard,
layered global/per-repo config, per-repo storage centralized by repo-root hash, and
vault-fetched templates via Kado. Full decision context: `.claude/plans/jaunty-riding-babbage.md`.

---
*This file is managed by the xdd-meta skill.*
