---
title: "Phase 2: capture-insight skill"
status: pending
version: "1.0"
phase: 2
---

# Phase 2: capture-insight skill

## Phase Context

**GATE**: Read before starting.

**Specification References**:
- `[ref: SDD/Runtime View/Primary Flow]` (capture), `[ref: SDD/Runtime View/Secondary Flow]` (recap/skip)
- `[ref: SDD/Implementation Examples]` (config resolution)
- `[ref: PRD/Feature 1,2,6]`

**Key Decisions**:
- ADR-5 (v1.1) notes built **inline** — no `kado-read`, no vault template; `kado-write` inbox-only.
- Tag every note with the fixed `MiYo/Tsukai/<repo>` (+ `extraTags`); minimal configurable frontmatter (no owner taxonomy hardcoded).
- ADR-9 `--auto` mode (no prompts; occasion derived from commit context) when nudge passes it.
- ADR-2/3 per-key config resolution: per-repo → global → default.
- Never fake a write when Kado is unavailable.

**Dependencies**: Phase 1 (config schema + example). Deliverable: the skill the user invokes as `/capture-insight`.

---

## Tasks

Delivers the model-facing capture skill with default (manual), `--auto`, `--recap`, and `--skip` modes.

- [ ] **T2.1 `skills/capture-insight/reference/note-shape.md`** `[activity: docs]` `[parallel: true]`
  1. Prime: Read Note data model (inline, configurable) `[ref: SDD/Application Data Models]`.
  2. Test: Documents the **minimal default** frontmatter (`title`, `tags`, `category`, `created`, `Summary`) + tag rule fixed `MiYo/Tsukai/<repo>`(+`extraTags`); makes clear NO owner-specific vault taxonomy is hardcoded and fields are config-driven.
  3. Implement: Create the inline note-shape reference (replaces the dropped vault template).
  4. Validate: Field set matches SDD; tag rule explicit.
  5. Success: Inline note built from this is valid + vault-agnostic `[ref: PRD/AC F1,F7]`.

- [ ] **T2.2 `skills/capture-insight/SKILL.md` — frontmatter & config resolution** `[activity: skill-authoring]`
  1. Prime: Read SKILL trigger description + config resolution example (incl. `_repo_key`) `[ref: SDD/Implementation Examples]`.
  2. Test: Frontmatter `name: capture-insight`, trigger description; documents resolution per-repo→global→default, the `<repo-name>-<sha1-8>` key, and the watermark path.
  3. Implement: Write SKILL.md header + "resolve config" + "derive context" (project, timestamp via `dateFormat`, slug) sections.
  4. Validate: `/capture-insight` resolves; description triggers on intended phrases.
  5. Success: Skill invocable and reads layered config `[ref: PRD/AC F7]`.

- [ ] **T2.3 Default (manual) + `--auto` capture (kado-write only)** `[activity: skill-authoring]`
  1. Prime: Read Primary Flow sequence `[ref: SDD/Runtime View]`.
  2. Test (scenarios in SKILL): Kado reachable → inline tagged note written to `<inboxPath>/<timestamp(dateFormat)>_<slug>.md` + watermark=HEAD; `--auto` derives occasion from commit context with no prompts; Kado unavailable → report prereq, no write. Flexible tool name (`kado-write`/`mcp__kado-tsukai__kado-write`).
  3. Implement: Write default + `--auto` procedures (no `kado-read`).
  4. Validate: Trace matches SDD sequence; auto path prompts nothing; failure path documented.
  5. Success: `[ref: PRD/AC F1,F2]` (write + watermark; no fake write; auto no-prompt).

- [ ] **T2.4 `--recap` and `--skip` modes** `[activity: skill-authoring]`
  1. Prime: Read Secondary Flow `[ref: SDD/Runtime View]`.
  2. Test: `--recap` summarizes `git log <watermark>..HEAD`, writes per `recapMode` (`bundled` default = one note section-per-commit; `per-commit` = one each), watermark=HEAD; `--skip` advances watermark, no write.
  3. Implement: Write both mode procedures honoring `recapMode`.
  4. Validate: Both advance the watermark; `--skip` writes nothing.
  5. Success: `[ref: PRD/AC F3]`.

- [ ] **T2.5 Phase Validation** `[activity: validate]`
  - SKILL.md parses as a valid skill; note-shape reference present; all four modes documented (inline kado-write only + watermark behavior). Commit (`feat`).
