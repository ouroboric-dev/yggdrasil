---
title: Delta for the brand writes its own document
status: proposed
date: 2026-12-14
related: [proposal.md, tasks.md, ../../specs/2026-10-26-brand-tools.md]
style: spec
---

# Delta: brand tools spec §3.2

## §3.2 `brand.sh` (Asgard script)

**Added**, one line to the command list, after `reference`:

```text
brand.sh design-md DIR                        write DIR/docs/7-branding/DESIGN.md from the company's tokens: the header and the sections skeleton
```

The line's contract: the command writes `docs/7-branding/DESIGN.md` from the company's `tokens.json`, in the shape
`brand-copy` reads. The front matter carries `name` (the README's title), `description`, and the four groups —
`colors` with the light and dark palettes, `typography` for the five roles at their scale steps, `rounded` and
`spacing`. The body holds the canonical sections — Overview, Colors, Typography, Layout, Elevation & Depth, Shapes,
Do's and Don'ts — with five empty `### Named Rules`, one under each design section; the prose and the rules are the
brand's to write. There is no `## Brand` wrapper: `brand-copy` demotes the document's sections under
`## Brand: <name>` itself.

The writer refuses, with code 2 and every finding named: tokens that are not the canonical shape (an old per-role
scale, no `languages`, no `accepted`), values the brand has not chosen (the template's nulls), a README without a
title, a folder that is not a company, and an existing `DESIGN.md` — which is written once, then edited by hand.
It opens no connection and needs no browser.

## Not changed

The command list's other lines, the choice tools' write scope, the token contract (§4.1), the board (§5.4), the
reference (§5.8), `brand.py`'s checks and the guide's procedure. Nothing here edits a company's tokens or reads a
product's files; the product's copy is `brand-copy`'s work, unchanged.
