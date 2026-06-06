---
title: "Phase 4: Install / update / uninstall wizard"
status: pending
version: "1.0"
phase: 4
---

# Phase 4: Install / update / uninstall wizard

## Phase Context

**GATE**: Read before starting.

**Specification References**:
- `[ref: SDD/Implementation Examples]` (idempotent settings merge, config resolution)
- `[ref: SDD/Runtime View/Trigger Flows]`, `[ref: SDD/Detailed Feature Specifications]` (PRD)
- `[ref: PRD/Feature 6]`, `[ref: SDD/Constraints]` CON-4(rev)/CON-6, `[ref: SDD/User Interface & UX]` (splash + Kado prompts)

**Key Decisions**:
- ADR-1 interactive + `--defaults` (defaults need global-config; else prompt — ADR-12).
- ADR-2/3/11 layered config; global=`global-config.json`; per-repo key=`<repo-name>-<sha1-8>`; ADR-4 per-repo → `settings.local.json`.
- ADR-10 install wires `mcpServers.kado-tsukai` (ip/port/token) into global `~/.claude.json`; token never to a tracked/`tomo-tsukai` file.
- Idempotent JSON merges (hooks + MCP, no dupes). Config seeded only-if-absent unless `--reconfigure`. Tomo-style splash screen.

**Dependencies**: Phases 1–3 (artifacts to deploy). Deliverable: the lifecycle scripts that the user runs.

---

## Tasks

Delivers the install/update/uninstall lifecycle with the interactive wizard and layered config.

- [ ] **T4.1 Shared lib: config resolution, repo-key, jq-guard, scope helpers** `[activity: bash]`
  1. Prime: Read config-resolution + `_repo_key` + merge examples `[ref: SDD/Implementation Examples]`.
  2. Test: `_cfg_get key default` returns per-repo→global→default; `_repo_key` = `<repo-name>-<sha1-8>` and matches the hook keying byte-for-byte; jq-guard aborts install with a clear message when jq absent.
  3. Implement: inline helpers (or sourced `lib.sh`) for `_repo_key`, config read/write, settings path selection, idempotent JSON merge.
  4. Validate: unit-exercise `_cfg_get`/`_repo_key` against crafted global/per-repo files.
  5. Success: resolution precedence + key scheme proven `[ref: PRD/AC F7]` `[ref: SDD/ADR-11]`.

- [ ] **T4.2 `install.sh` — splash + deploy + wizard + MCP wiring + merge + Kado detect** `[activity: bash]`
  1. Prime: Read Detailed Feature Spec flow + UX mock (splash + Kado prompts) `[ref: SDD/User Interface & UX]`.
  2. Test (throwaway `HOME=$(mktemp -d)`):
     - shows splash; deploys skill+hooks (`chmod +x`); records VERSION.
     - prompts global vs per-repo; `--defaults` applies only if `global-config.json` exists, else prompts.
     - global → writes `~/.claude/tomo-tsukai/global-config.json` + merges hooks into `~/.claude/settings.json`.
     - per-repo → writes `repos/<repo-name>-<sha1-8>.json` + merges into `<repo>/.claude/settings.local.json`.
     - **Kado step:** prompts ip/port/token (hidden), writes `mcpServers.kado-tsukai` into `~/.claude.json`; **token never in `tomo-tsukai/*` or any tracked file**; one host target.
     - **run twice → no duplicate hook OR MCP entries** (idempotent).
     - Kado unreachable → prints next-steps.
  3. Implement: `install.sh` with `--defaults`/`--global`/`--repo` flags + splash.
  4. Validate: assertions above via scripted run; `jq` validates settings + config + `~/.claude.json`; grep proves token absent from `tomo-tsukai/*`.
  5. Success: `[ref: PRD/AC F6]` (splash, scope choice, MCP wiring, idempotent merge, defaults-need-global, Kado guidance).

- [ ] **T4.3 `update.sh` — version-only redeploy** `[activity: bash]`
  1. Prime: ADR-6 update semantics `[ref: SDD/Architecture Decisions]`.
  2. Test: re-deploys skill+hooks idempotently; **preserves** existing config; reports old→new VERSION; `--reconfigure` re-runs the wizard.
  3. Implement: `update.sh` reusing T4.1 helpers + T4.2 merge.
  4. Validate: config unchanged without `--reconfigure`; VERSION delta reported.
  5. Success: `[ref: PRD/AC F6]` (update preserves config).

- [ ] **T4.4 `uninstall.sh` — reverse cleanly** `[activity: bash]`
  1. Prime: deployed-artifact + settings/MCP-entry inventory `[ref: SDD/Building Block View]`.
  2. Test: removes deployed skill+hooks; strips Tsukai hook entries from global and any repo `settings.local.json`; leaves other hooks/MCP servers intact; prompts before removing config/cache AND the `mcpServers.kado-tsukai` entry.
  3. Implement: `uninstall.sh` with the same jq match used for the merge.
  4. Validate: post-uninstall settings/`~/.claude.json` contain no Tsukai entries and all foreign entries survive.
  5. Success: `[ref: PRD/AC F6]` (clean reversal, prompted config + MCP removal).

- [ ] **T4.5 Phase Validation** `[activity: validate]`
  - Full install→update→uninstall cycle under throwaway HOME leaves no residue and never duplicates entries; live session settings untouched. Commit (`feat`).
