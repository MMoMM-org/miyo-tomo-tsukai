---
title: "Tomo Tsukai — capture-insight toolkit"
status: draft
version: "1.0"
---

# Implementation Plan

## Validation Checklist

### CRITICAL GATES (Must Pass)
- [x] All `[NEEDS CLARIFICATION]` markers addressed
- [x] All specification file paths correct and exist
- [x] Each phase follows Prime → Test → Implement → Validate (adapted for bash: crafted-input exercises)
- [x] Every task has verifiable success criteria
- [x] A developer could follow this plan independently

### QUALITY CHECKS (Should Pass)
- [x] Context priming section complete
- [x] All phases defined with linked phase files
- [x] Dependencies between phases clear (linear, no cycles)
- [x] Parallel work tagged `[parallel: true]`
- [x] Activity hints provided
- [x] Every phase references SDD sections
- [x] Every test references PRD acceptance criteria
- [x] Integration & E2E defined in final phase
- [x] Project commands match actual setup

---

## Specification Compliance Guidelines
Reference `requirements.md` (PRD) and `solution.md` (SDD) before each phase. Record any deviation
with rationale here and update the SDD if it improves the design.

## Metadata Reference
- `[parallel: true]` — concurrent-safe tasks
- `[ref: doc/section]` — specification link
- `[activity: type]` — specialist hint

---

## Context Priming

*GATE: Read these before any implementation.*

**Specification**:
- `docs/XDD/specs/001-capture-insight-toolkit/requirements.md` — PRD
- `docs/XDD/specs/001-capture-insight-toolkit/solution.md` — SDD
- `_inbox/from-kouzou/2026-06-06_kouzou-to-tsukai_build-toolkit.md` — original build spec (verbatim scripts/config)
- `CLAUDE.md`, `.claude/rules/project-context.md` — repo conventions + deployed-artifact locations

**Key Design Decisions** (from SDD ADRs):
- **ADR-1** Interactive install wizard (`--defaults` fallback)
- **ADR-2/3/11** Layered config: per-repo (`~/.claude/tomo-tsukai/repos/<repo-name>-<sha1-8>.json`) → global (`global-config.json`) → built-in, per key
- **ADR-4** Per-repo hooks register in `<repo>/.claude/settings.local.json` (gitignored)
- **ADR-5 (v1.1)** Notes built **inline**; no `kado-read`/template; Kado scope write-only + inbox-only
- **ADR-6** `update.sh` ships versions; `--reconfigure` for config
- **ADR-8** Trigger/Judge/Write: hooks nudge, model judges+writes, Kado persists
- **ADR-9** Opt-in `autoCapture` (nudge → `--auto`); manual default
- **ADR-10** Install wires `mcpServers.kado-tsukai` (ip/port/token) into global `~/.claude.json`
- **ADR-12** `--defaults` requires existing `global-config.json`, else prompts

**Implementation Context**:
```bash
# Build/verify (bash toolkit — no npm)
bash -n <script>                         # syntax check every script
HOME=$(mktemp -d) ./install.sh --defaults # install into throwaway HOME (don't touch live session)
printf '%s' "$JSON" | hooks/tomo-tsukai/commit-nudge.sh   # crafted-input hook exercise
/skill-author                             # skill audit before shipping
```

---

## Implementation Phases

Tasks follow Prime → Test → Implement → Validate (bash "test" = crafted-input/bats-style assertions + `bash -n`).

- [ ] [Phase 1: Repo skeleton & config](phase-1.md)
- [ ] [Phase 2: capture-insight skill](phase-2.md)
- [ ] [Phase 3: Nudge hooks](phase-3.md)
- [ ] [Phase 4: Install / update / uninstall wizard](phase-4.md)
- [ ] [Phase 5: Integration verification & skill audit](phase-5.md)

---

## Plan Verification

| Criterion | Status |
|-----------|--------|
| A developer can follow this plan without additional clarification | ✅ |
| Every task produces a verifiable deliverable | ✅ |
| All PRD acceptance criteria map to specific tasks | ✅ |
| All SDD components have implementation tasks | ✅ |
| Dependencies are explicit with no circular references | ✅ |
| Parallel opportunities are marked | ✅ |
| Each task has specification references | ✅ |
| Project commands in Context Priming are accurate | ✅ |
| All phase files exist and are linked | ✅ |

## Deviations Log
| Date | Deviation from build spec | Rationale | SDD updated? |
|------|---------------------------|-----------|--------------|
| 2026-06-06 | Interactive wizard instead of seed-if-absent | User decision (ADR-1) | Yes |
| 2026-06-06 | Layered config + per-repo install; key `<repo-name>-<sha1-8>` | User decision (ADR-2/3/4/11) | Yes |
| 2026-06-06 | **No template** — notes built inline; Kado write-only/inbox-only | User decision v1.1 (ADR-5 rev) | Yes |
| 2026-06-06 | Opt-in `autoCapture` (`--auto`) | User decision (ADR-9) | Yes |
| 2026-06-06 | Install wires `kado-tsukai` MCP (ip/port/token → `~/.claude.json`) | User decision (ADR-10) | Yes |
| 2026-06-06 | `kado` → `kado-tsukai`; `config.json` → `global-config.json`; splash screen | User decision (ADR-12) | Yes |
