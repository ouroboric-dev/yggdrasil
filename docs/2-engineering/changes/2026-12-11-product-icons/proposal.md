---
title: Products draw the company's icons
status: accepted
date: 2026-12-11
related: [delta.md, tasks.md, ../2026-12-11-icon-set/proposal.md, ../../specs/2026-10-26-brand-tools.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: direction
---

# Change proposal: products draw the company's icons

## Bottom line

A company now chooses its icon set at step 6f, and the icons reach every web leaf: the design input is the company's
identity folder, and Odin copies all of it to the leaf's `design/`, `design/icons/` included. Nothing uses them. A
prototype cannot name an icon, the web template's `Icon` is an empty frame that draws what its children draw, and no
check sees an icon. The first built product showed the gap: the word "Uploaded" in place of a check mark, a status as
a word, no sun and moon on the theme switch, no eye on a password field (the founder's grade, 2026-12-11).

This change is the icon part of backlog B-388:

1. **A prototype names an icon** with an empty `<svg data-icon="check"/>`. The prototype check accepts a name of the
   minimum list that the design input has, and nothing inside the element. Odin draws the company's icon in its
   place when it renders the prototype.
2. **The template draws it by name**: `<Icon name="check"/>` reads `design/icons/check.svg` and draws it in the text
   colour. Its hand-drawn star goes; the styleguide shows the company's icons.
3. **The checks see it**: Odin refuses a design input whose `icons` names a set that lacks an icon of the list; the
   fidelity check finds each icon of the prototype in the built page by its name; the realm refuses an icon library
   in `package.json`.
4. **The design steps know the icons**: their prompts list the company's icons and the places a product uses them.

Products of a company with no icon set (`icons` is `null`) stay as they are: the prototype check refuses
`data-icon`, so no step names an icon the leaf cannot draw.

## Why

- **The founder asked for icons.** Four of the complaints of the 2026-12-11 grade need one: a check mark for a finished
  upload, status icons, the theme switch's sun and moon, the password field's eye. The design research for the design
  graphs (B-339) traced them to the missing vocabulary (B-388).
- **The contract is fixed.** The icon set change ([proposal](../2026-12-11-icon-set/proposal.md)) named it: the minimum
  list's names, `design/icons/<name>.svg`, `currentColor`, and `tokens.json`'s `icons`. This change builds the
  factory's side of it.
- **A product must not pick its own icons.** Left alone, an implementer adds `lucide-react` or draws an SVG by hand:
  another set than the company's, another licence, another weight. The icons are the company's decision.

## The design

### The name is the only thing a step writes

A step never copies an icon's paths. The prototype and the built page carry the name; the drawing comes from the one
copy in `design/icons/`, which comes from the company's identity, which is the source of truth. A company that
changes its set changes every product at the next run.

| Where | How an icon is named | Who draws it |
| --- | --- | --- |
| Prototype (XHTML) | `<svg data-icon="check"/>`, empty | Odin, when it renders the prototype |
| Built page (React) | `<Icon name="check"/>` | the template's `Icon`, from `design/icons/check.svg` |
| Both, rendered | `<svg data-icon="check" viewBox="…">` with the company's paths, `fill` or `stroke` in `currentColor` | |

An icon that stands for something has a label (`aria-label` in the prototype, `label` on `Icon`); one beside text that
says it is hidden from assistive technology. The size is the token contract's (22 px, and the touch target when it
stands alone).

### The list

The minimum list (brand tools spec §5.10) is one list in Gungnir's schema (`schema.IconNames`), read by the prototype
check and by Odin. The template reads the files that are in `design/icons/` and needs no list of its own. A product
that needs an icon not on the list asks for it, and the company adds it (`brand.sh icons-add`); until then the
prototype check refuses the name. Widening the list is a change to the brand tools spec.

### The checks

- **Odin, design input:** when `tokens.json`'s `icons` is set, every name of the list has `icons/<name>.svg` with a
  `viewBox`, or the run does not start (the company's own check already holds this; Odin holds it again because a
  design input can be any folder).
- **Gungnir, prototype:** `svg` with `data-icon` takes no children and no `viewBox`; its name is on the list and in the
  design input; with `icons` null, `data-icon` is refused with a reason that names step 6f.
- **midgard-react, fidelity:** every icon of a screen's prototype is in the built page, by name, in the same section.
- **midgard-react, dependency policy:** an icon library (`lucide-react`, `react-icons`, `@heroicons/*`,
  `@phosphor-icons/*`, `@tabler/icons-react`, `@mui/icons-material` and the like) in `package.json` fails the check,
  with a reason that names `Icon`.

## Not in this change

- The rest of B-388: tabs, the theme switch, the password field's reveal, the photo frame, the status badge, inline
  edit, the upload row. They will name icons through this change when they come.
- The favicon's link (B-395).
- Icons in the Go realm: it has no UI.

## Questions, with the recommendation that will be built

1. **Empty `svg` or `img` in the prototype?** Recommended: `<svg data-icon>`. An `img` cannot take the text colour,
   and the prototype's `img` is already the list of pictures.
2. **Keep `Icon`'s children for a hand-drawn icon?** Recommended: no. A product draws only the company's icons; a
   missing one is asked for, not drawn.
3. **Proof.** Recommended: the realms' content smoke on the real engine with a design input that has icons (free), and
   the next paid run with the founder's yes.
