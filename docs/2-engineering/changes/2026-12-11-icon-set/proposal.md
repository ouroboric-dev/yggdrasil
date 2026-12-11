---
title: The icon set, a choice of the design system process
status: accepted
date: 2026-12-11
related: [delta.md, tasks.md, ../../specs/2026-10-26-brand-tools.md, ../../../1-product/design/2026-10-17-asgard-v0-design.md, ../2026-10-27-asgard-design-system/proposal.md]
style: direction
---

# Change proposal: the icon set, a choice of the design system process

## Bottom line

A company's design system has no icon set, so its products have none: the screens say "Uploaded" in place of a check
mark, and the factory's base component for an icon is an empty frame. This change makes the icon set one of the
choices of step 6, **Brand: look**, made the way the typefaces are:

1. **A new sub-step, 6f Icons**, after the foundations and before the playground. The founder chooses one of three
   paths: an open set from Asgard's curated catalogue of 10, a paid collection the company buys, or a set the company
   draws itself. It is the company's decision.
2. **A choice page in two stages**, as the typography's: *taste* shows three style groups, two or three sets each,
   every set drawing the same twelve icons in the company's palette, corners and sizes; *depth* shows only the groups
   she liked, with more icons and each set's styles. She never compares 10 sets at once.
3. **The company keeps the icons**, in `docs/7-branding/identity/icons/`, with the licence, as it keeps its fonts. It
   is the source of truth. Products take a copy through the design input, as they take the favicon (B-395).
4. **The company's checks read the licence and the list.** A licence that limits use ("personal use",
   "non-commercial", a ban on use in a logo or by AI) is refused; a paid or unknown licence needs a person's recorded
   review; the set must hold every icon of the minimum list.
5. **Readiness:** the icon set moves from level 2 (RL-06) to level 1, as RB-26, because the first product needs it.

**The founder chose this on 2026-12-11**, after grading the first product built from a company's design system: "this
is a company decision and they might want a paid collection, which should be fine. They can also choose to build their
own somehow. We should be able to provide a few open source options, as long as the licence isn't conflicting."

## Why

- **No icons reach a product.** The design system records an icon *style* (`components.icons: "outline"` in
  `tokens.json`) and no set. The design input has no icons; the web template's `icon` component draws nothing; the
  design research for the factory's design graphs (backlog B-339, B-388) found the gap behind several of the founder's
  complaints: a word in place of a check mark, a status as a word, no sun and moon for the theme switch, no eye for a
  password.
- **The icon set was planned, not built.** The Asgard design (§8) puts "an icon set with its licence" in RL-06, level 2,
  and the brand tools spec's icon contract (§5.5) says "the icon set and its licence are RL-06". No step chooses it.
- **Icon licences have traps.** A research pass over 20 sets on 2026-12-11 found two well-known sets whose licences
  changed: Remix Icon from v4.9.0 bans use as a logo or brand identity (in a brand tool, a trap), and css.gg since 2.1.2
  needs permission for commercial use. Another set bans any use by AI. Mirrors and package metadata still list the old
  licences. The choice needs the same care as the fonts': facts from the source, pinned by hash.

## The design

### The paths

| Path | What the company has | What the check needs |
| --- | --- | --- |
| **An open set** | the set's SVG files at a pinned release, and its licence file | a known licence (MIT, ISC, Apache-2.0; CC-BY-4.0 with its credit recorded), files matching their hashes |
| **A paid collection** | the files it bought, and the licence it bought them under | the licence file, and a person's review recorded (`licence_review`), as for a font the check flags |
| **Its own set** | SVG files it drew, on the grid and stroke rules the guide gives | the company's own licence (`LicenseRef-own`) and the minimum list complete |

### The catalogue

Asgard keeps the curated list, `icon-sets.json`, as it keeps `faces.json`: each set with its licence (SPDX id), its
release, the SHA-256 of its release archive, its styles, its style group and the names it uses for the minimum
list. `icon-sets-source.json` is the hand-edited source; `pin_icon_sets.py` makes the list and prints a review table.
The first catalogue, from the research of 2026-12-11, in three style groups:

| Group | Sets |
| --- | --- |
| Line, thin and neutral | Lucide (ISC), Tabler (MIT), Iconoir (MIT) |
| Rounded and friendly | Phosphor (MIT), Hugeicons Free (MIT), MingCute (Apache-2.0), Ionicons (MIT) |
| Solid, multi-weight and system | Material Symbols (Apache-2.0), Fluent UI System Icons (MIT), Carbon (Apache-2.0) |

The research found every icon of the minimum list (below) in each of them. Left out: Remix Icon from v4.9.0, css.gg, Boxicons v4 (licence
clauses above); Streamline's free sets (a link to the maker for every asset); Solar (no licence file); Feather, Eva,
Akar and IconPark (unmaintained); Radix and Octicons (too narrow). Bootstrap Icons, Heroicons and Font Awesome Free pass
and wait as reserves.

### The minimum list

The icons every product of the factory may name: check, lock, sun, moon, heart, trash, pencil, upload, download, eye,
eye-off, search, menu, close, plus, chevron-left, chevron-right, chevron-down, user, settings, image, link, share,
calendar, star, alert, info. A product that needs another icon asks the company's set for it; the company adds it with
`brand.sh icons-add DIR NAME` from the same pinned release, so the set stays one source.

### What the company keeps

`docs/7-branding/identity/icons/` holds the icons the company uses (the minimum list and what its products added), each
an SVG with `currentColor`, plus `LICENSE` and, for CC-BY, `NOTICE` with the credit. `tokens.json` gains:

```json
"icons": {
  "set": "lucide",
  "path": "open",
  "version": "1.89.0",
  "style": "outline",
  "files": "icons",
  "licence": "ISC",
  "source": "https://github.com/lucide-icons/lucide/releases/tag/1.89.0"
}
```

`components.icons` stays the variant (`outline` or `filled`) and must be a style the set has.

### What the products get

The design input already copies the company's identity into the project, so the icons reach the web leaf's
`design/icons/`. The web realm's `icon` component draws a named icon from there (`data-icon="check"`), and the design
steps may name only icons of the company's set. That side is the factory's (backlog B-388), and this change only names
the contract: the names of the minimum list, the folder, `currentColor`.

## Not in this change

- The factory's side: the web template's icon component and the prototype vocabulary (B-388), and the favicon's link
  (B-395).
- Icons drawn by an agent for a company. A company that wants its own set draws it, or has it drawn; the guide gives
  the rules.
- Icon fonts. The catalogue is SVG only.

## Questions, with the recommendation that will be built

1. **Level 1 or level 2?** Recommended: level 1 (RB-26), because the first product needs icons; RL-06 keeps the logo
   usage rules.
2. **The whole set, or the icons used?** Recommended: the icons used, the minimum list and what products add. A set of
   7,000 files in the company's repo is noise; the pinned release keeps the rest one command away.
3. **Where in step 6?** Recommended: 6f, after the foundations (the icons are shown with her corners and sizes) and
   before the playground, which then shows them on every component; the playground becomes 6g and the board 6h.
4. **CC-BY sets.** Recommended: allowed, with the credit in `NOTICE` and in the product's third-party notices; none of
   the first ten needs it.

## Amendment, 2026-12-11: the brand readiness command

The founder asked to add the icon set check to the readiness check for branding. There was no such check to add it
to: the readiness checklist marks RB-21 to RB-24 and RB-26 `auto`, but a person fills in the assessment by hand, and
the guide's step 9 ("Run the readiness check on the company's files") names no tool. A company made before the design
system process (level 1 from the old RB-21 alone) has no way to see which brand items it now misses.

**The change:** `brand.py readiness [--json]` answers the automatic part of each brand item from the checks that
already exist, and says what a person still judges.

| Item | Met when | The person still judges |
| --- | --- | --- |
| RB-21 | the logo's light and dark SVGs exist, `contrast` passes, the board is fresh | the logo and the board, at the `brand` stop |
| RB-22 | every type role has a family, `fonts` and `type` pass | the reasons, and a flagged licence |
| RB-23 | `foundations` passes with no key missing | nothing |
| RB-24 | the focus and motion foundations are set and reach their minimums, `components` passes | the states, on the playground |
| RB-25 | `n/a`: a product item | the product's own kickstart |
| RB-26 | an icon set is chosen and `icons` passes | a flagged licence's review |

An item not yet started (no icon set chosen, a `null` colour) is **missing**, never met: this is where it differs from
`brand.py check`, which passes a new company so its pull requests can merge. `readiness` exits 0 when every company
item is met, 1 otherwise, and is not part of `run.sh`. The guide's step 9 runs it and copies its lines into the
assessment as evidence; the company CI's step is renamed to say it checks the icons too.
