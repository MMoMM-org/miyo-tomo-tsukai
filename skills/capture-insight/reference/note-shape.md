# Note shape (inline, vault-agnostic)

Tsukai builds the capture note **inline** — there is no vault template and no `kado-read`. The shape
below is the **minimal default**; the field set is configurable and Tomo owns downstream enrichment
(see `miyo-tomo#47`). Do **not** add vault-specific taxonomy (status flags, type tags, owner-specific
conventions) here — keep it portable.

## Default frontmatter

```markdown
---
title: "<Title>"
tags:
  - MiYo/Tsukai/<repo>   # fixed prefix + the repo name (not configurable)
  - <extraTags…>         # zero or more, from config.extraTags
category: <feature|architecture|decision|fix>
created: <date>          # ISO 8601, formatted with config.createdFormat (default %Y-%m-%d)
Summary: "<one-sentence summary>"
---

# <Title>

<body>
```

## Field rules

| Field | Rule |
|-------|------|
| `title` | Short, human title of the occasion. |
| `tags` | **Always** includes the fixed `MiYo/Tsukai/<repo>` (the routing identifier for Tomo). Plus any `extraTags`. |
| `category` | Exactly one of `feature`, `architecture`, `decision`, `fix`. |
| `created` | An ISO 8601 date (`config.createdFormat`, default `%Y-%m-%d`) — **decoupled** from the filename's compact `dateFormat` stamp, so it renders/sorts cleanly in a Dataview/Obsidian date column. Emitted **unquoted** so it parses as a date. |
| `Summary` | One sentence; what happened, at a glance. |

## Body

Plain markdown. A useful default structure: **what** was done, **why**, the **consequence**, and any
**follow-ups**. No callouts or vault-specific syntax are required.

## Filename

`<inboxPath><timestamp>_<slug>.md` — e.g. `100 Inbox/202606061452_add-capture-skill.md`.
`inboxPath` already ends with `/`; `slug` is the kebab-cased title.

## Why minimal

Tsukai captures *initial* notes for Tomo to sift. Keeping the schema small and vault-agnostic means:
captures never fail a strict vault for missing owner-specific fields, the toolkit stays portable
across vaults, and the routing/enrichment decision lives in one place (Tomo, via the fixed `MiYo/Tsukai/<repo>` tag).
