---
title: "Phase 5: Integration verification & skill audit"
status: pending
version: "1.0"
phase: 5
---

# Phase 5: Integration verification & skill audit

## Phase Context

**GATE**: Read before starting.

**Specification References**:
- `[ref: SDD/Acceptance Criteria]` (EARS), `[ref: PRD/Feature Requirements]` (all ACs)
- `[ref: SDD/Constraints]` CON-5 (build/test split)

**Key Decisions**:
- In-container verification covers everything except the live host Kado round-trip (CON-5).
- `/skill-author` audit is a release gate (house rule).

**Dependencies**: Phases 1–4 complete. Deliverable: a verified, audited, release-ready toolkit + the deferred host checklist.

---

## Tasks

Proves the toolkit works end-to-end as far as the container allows, audits the skill, and hands the host e2e to the user.

- [ ] **T5.1 Static + safety sweep** `[activity: validate]` `[parallel: true]`
  1. Prime: CON-1 bash 3.2 rules.
  2. Test: `bash -n` every `.sh`; grep finds no `${var^}` / `declare -A` / `mapfile`; every hook is `-x` with correct shebang.
  3. Implement: fix any findings.
  4. Validate: clean sweep.
  5. Success: all scripts bash 3.2 safe `[ref: SDD/CON-1]`.

- [ ] **T5.2 Hook behavior matrix** `[activity: validate]` `[parallel: true]`
  1. Prime: PRD F4/F5 acceptance criteria (commit-nudge / recap-nudge).
  2. Test: run the crafted-input matrix from Phase 3 (commit-nudge silent/notable + auto-flag text; recap-nudge seed/equal/backlog) in a temp git repo + throwaway HOME; assert exact presence/absence of `additionalContext`.
  3. Implement: capture results.
  4. Validate: all matrix rows green.
  5. Success: `[ref: PRD/AC F4,F5]`.

- [ ] **T5.3 Lifecycle idempotency** `[activity: validate]`
  1. Prime: PRD F6 acceptance criteria (install/update/uninstall + MCP wiring).
  2. Test: install→install (no dupe hooks/MCP) → update (config preserved, VERSION reported) → uninstall (clean); global and per-repo variants; **`HOME=$(mktemp -d)` so live settings are untouched**; grep proves token only in `~/.claude.json`.
  3. Implement: capture results.
  4. Validate: no residue; foreign settings/MCP entries survive.
  5. Success: `[ref: PRD/AC F6]`.

- [ ] **T5.4 `/skill-author` audit** `[activity: skill-authoring]`
  1. Prime: skill audit criteria.
  2. Test: run `/skill-author` against `skills/capture-insight/`; address findings.
  3. Implement: apply fixes; re-audit until clean.
  4. Validate: audit passes.
  5. Success: skill meets authoring standards (house rule).

- [ ] **T5.5 Host e2e checklist (deferred to user)** `[activity: docs]`
  1. Prime: CON-5 build/test split.
  2. Test: document the host steps — real `./install.sh` (splash + wizard + Kado ip/port/token → `~/.claude.json`); write-only/inbox-only key; `feat:` commit → PostToolUse nudge (manual or `--auto`); `/capture-insight` → tagged note visible in the configured inbox; new session w/ unrecorded commits → recap nudge; `--recap`/`--skip` advances watermark + clears nudge.
  3. Implement: add the checklist to README (or a `VERIFYING.md`).
  4. Validate: checklist complete and ordered.
  5. Success: user can self-verify the live round-trip `[ref: PRD/Success Metrics]`.

- [ ] **T5.6 Finalize** `[activity: validate]`
  - Update spec README phase → Implemented after ship; set handoff status `done`; report. Final commit (`docs`/`chore`).
