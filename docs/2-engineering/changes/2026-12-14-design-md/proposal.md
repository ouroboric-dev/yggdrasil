---
title: The brand writes its own document
status: proposed
date: 2026-12-14
related: [delta.md, tasks.md, ../../specs/2026-10-26-brand-tools.md, ../../backlog.md]
style: direction
---

# Change proposal: the brand writes its own document

| | |
| --- | --- |
| **Author** | the teaching agent (OpenCode), with the founder, after lesson 13 of the design course |
| **Part of** | backlog B-463 |
| **Process** | tier 2: one command, one spec line |
| **Changes** | `asgard` (`scripts/brand/design.py`, `scripts/brand.sh`, one test block); `yggdrasil` (this spec) |

## Bottom line

A company ends step 6 with tokens.json, icons, a voice and a reference page — and no `DESIGN.md`. impeccable's map
reads only a project's own DESIGN.md header, so every product's agent starts without the brand's tokens and rules:
the graph viewer's drift, repeated in every company (B-463, proved in lesson 9, 2026-12-13).

`brand.sh design-md DIR` writes the company's `docs/7-branding/DESIGN.md` in shape C: the token header — the
company's name, the colors of both modes, the five type roles, the radii and the space scale — and the canonical
sections, their Named Rules left empty for the brand. A product then runs `brand-copy` (ouroboric#143) to place the
two blocks in its own DESIGN.md, and `check-brand` keeps them fresh.

## Why

- **Proved in lesson 9**: odin's map was drawn against the brand's tokens by hand, because nothing wrote the
  document. Every product since then would repeat it.
- **The consumer exists.** `brand-copy` (ouroboric#143, merged) reads exactly this shape: the four groups in the
  front matter and the sections from the first `##` heading on. The writer emits what it reads.
- **Tokens in, document out.** The writer emits only what the tokens say. The prose and the Named Rules are the
  brand's to write: in lesson 13 the founder never chose rules, and impeccable's document spec says to omit
  irrelevant sections rather than invent rules. The document starts as an honest skeleton, and the brand fills it.
- **No `## Brand` wrapper.** `brand-copy` demotes the document's sections under `## Brand: <name>` itself; a
  wrapper in the source would double-nest them (lesson 13's hybrid fixture settles this). The backlog's loose
  "a `## Brand` section" means the section a product ends up with, not one the brand writes.

## What the document holds

- **Front matter**: `name` (the README's title, the one place new-company.sh writes it), `description`, and the
  four groups `brand-copy` reads — `colors` (light and dark, all eleven keys), `typography` (the five roles, each
  with its family and fallback, its scale step, weight and leading), `rounded` and `spacing`.
- **Sections**: Overview, Colors, Typography, Layout, Elevation & Depth, Shapes and Do's and Don'ts, with five
  empty `### Named Rules`, one under each design section.
- **No Components section**: component recipes are the brand's own writing, not derived from tokens. Motion stays
  out too, as on the board; Elevation & Depth holds the two token levels, card and overlay.

## How it is checked

- **A new block in `scripts/tests/brand.test.sh`** (the tools shard): the header's values against the fixtures'
  palette and fonts, the seven sections, the five empty Named Rules, and every refusal — unset template values, an
  old token shape, a README without a title, a folder that is not a company, and an existing document.
- **End to end**: the writer's document is the source of `brand-copy`, and the product's copy passes
  `brand-copy --check` (the acceptance run of this change).

## Left to the founder

1. Merging the two pull requests.
2. Whether the Named Rules skeleton should offer candidate rules. The proposal says no: the brand writes its own,
   and a skeleton that guesses is the drift this change removes.

## Left to the builder

Nothing beyond the one test block and the spec line.
