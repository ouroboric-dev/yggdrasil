---
title: "Delta: products draw the company's icons"
status: accepted
date: 2026-12-11
related: [proposal.md, tasks.md, ../../specs/2026-10-26-brand-tools.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: brand tools spec §5.5, §5.10; Yggdrasil v0 spec §4.2, §9.5, §9.6

## Brand tools spec §5.5, the token contract, `icon` (modified)

A product names an icon of the minimum list (§5.10) and draws it from `design/icons/<name>.svg` in `currentColor`. A
prototype names it with an empty `<svg data-icon="NAME"/>`; the built page with the realm's icon component by name.
Neither copies an icon's paths. An icon that stands for something MUST have a label; one beside text that says it
MUST be hidden from assistive technology.

## Brand tools spec §5.10, the icon check (modified)

The minimum list is `schema.IconNames` in Gungnir; this section and that list MUST hold the same names.

## Yggdrasil v0 spec §4.2, the web realm graph: the prototypes (modified)

- `svg` with `data-icon` is an icon: it MUST be empty and MUST NOT have `viewBox`, `width` or `height`; its name MUST be
  on the minimum list and MUST have a file in the design input's `icons/`. With `tokens.json`'s `icons` null, the
  check MUST refuse `data-icon` with a reason that names step 6f.
- Odin, rendering a prototype, MUST put the design input's icon in place of each `<svg data-icon>`: its `viewBox` and
  its shapes, in `currentColor`, keeping `data-icon` and the label.
- The design input's check (spec §4.1) MUST refuse a design input whose `icons` is set and that lacks an icon of the
  list, or one without a `viewBox`.

## Yggdrasil v0 spec §9.5, the check ladder, web realm (modified)

- The fidelity check MUST find every icon of a screen's prototype in the built page, by `data-icon`, in the same
  section.
- The realm's icon component MUST draw `design/icons/<name>.svg` and MUST NOT take shapes as children.

## Yggdrasil v0 spec §9.6, the dependency policy (modified)

A web leaf MUST NOT depend on an icon library; the dependency check names the realm's icon component in its reason.
