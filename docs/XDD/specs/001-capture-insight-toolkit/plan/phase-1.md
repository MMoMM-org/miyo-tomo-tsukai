---
title: "Phase 1: Repo skeleton & config"
status: pending
version: "1.0"
phase: 1
---

# Phase 1: Repo skeleton & config

## Phase Context

**GATE**: Read before starting.

**Specification References**:
- `[ref: SDD/Building Block View/Directory Map]`
- `[ref: SDD/Application Data Models]` (Config schema)
- `[ref: PRD/Feature 6]` (layered config + template)

**Key Decisions**:
- ADR-7 plain `VERSION` file + MIT LICENSE.
- ADR-2 config shape is shared by global + per-repo files.

**Dependencies**: none (first phase). Deliverable: the repo's static scaffolding + canonical config example.

---

## Tasks

Establishes the repo skeleton and the single source of truth for config and version.

- [ ] **T1.1 Top-level docs & license** `[activity: scaffolding]` `[parallel: true]`
  1. Prime: Read Directory Map `[ref: SDD/Building Block View]` and family license note (MIT).
  2. Test: Files exist and are well-formed — `LICENSE` is MIT with "Copyright (c) 2026 Marcus Breiden"; `VERSION` contains `0.1.0` and nothing else.
  3. Implement: Create `LICENSE`, `VERSION`.
  4. Validate: `cat VERSION` = `0.1.0`; license header correct.
  5. Success: VERSION is the single version source `[ref: SDD/ADR-7]`.

- [ ] **T1.2 `config/config.example.json`** `[activity: config]` `[parallel: true]`
  1. Prime: Read Config data model `[ref: SDD/Application Data Models]`.
  2. Test: `jq . config/config.example.json` parses; keys = `inboxPath, dateFormat, extraTags, kadoServer, autoCapture, recapMode, triggerSubjectRegex`; defaults: `inboxPath="100 Inbox/"`, `dateFormat="%Y%m%d%H%M"`, `extraTags=[]`, `kadoServer="kado-tsukai"`, `autoCapture=false`, `recapMode="bundled"`. (NO `tagBase` — tag prefix is fixed; NO token/url — those live in `~/.claude.json`.)
  3. Implement: Create `config/config.example.json` with documented defaults.
  4. Validate: `jq` parses; defaults match SDD.
  5. Success: Config example matches the schema both config files use `[ref: PRD/AC F7]`.

- [ ] **T1.3 README (initial)** `[activity: docs]`
  1. Prime: Read PRD value prop + SDD install/UX + Kado prereq (read+write scope).
  2. Test: README covers — install (global/per-repo), Kado prerequisite (read+write key, MCP config), config keys, capture flow, scope/template choices.
  3. Implement: Create `README.md` (install steps reference Phase 4 scripts; mark Kado prereq read+write).
  4. Validate: Section coverage check against PRD §Constraints + SDD §Deployment.
  5. Success: A new reader can install and wire Kado from the README alone `[ref: PRD/Success Metrics]`.

- [ ] **T1.4 Phase Validation** `[activity: validate]`
  - `jq` parses the config example; `VERSION`=`0.1.0`; LICENSE present; README sections complete. Commit (`chore`/`docs`).
