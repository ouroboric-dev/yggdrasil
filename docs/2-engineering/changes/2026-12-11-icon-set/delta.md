---
title: "Delta: the icon set"
status: accepted
date: 2026-12-11
related: [proposal.md, tasks.md, ../../specs/2026-10-26-brand-tools.md, ../../../1-product/design/2026-10-17-asgard-v0-design.md]
style: spec
---

# Delta: Asgard v0 design §6.1, §8; brand tools spec; kickstart guide

The founder approved the change on 2026-12-11. The Asgard v0 design and the brand tools spec hold this delta since
IS-T00 folded it; the kickstart guide holds its part from IS-T04, in Asgard.

## Design §6.1, step 6 (modified)

A sub-step is added after 6e; the playground becomes 6g and the board and applications 6h. Every reference to them
moves with them.

**6f Icons (added).** The company chooses its icon set, by one of three paths: an open set from Asgard's curated
catalogue, a paid collection it buys, or a set it draws itself. The open sets are offered as the typefaces are (6c):
*taste*, one card for each style group (line, rounded, solid and multi-weight) with two or three sets each, every set
drawing the same twelve icons in the company's palette, corners and sizes; *depth*, only the groups she liked, with
more icons and each set's styles (outline, filled). A paid collection or an own set is a card that says what the
company must bring: the files, the licence, and for its own set the grid and stroke rules. The icons the company uses
are copied into its identity with their licence, and the company's checks decide.

**6g Playground (modified).** The icons are shown on every component that has one, in the chosen style.

## Design §8, readiness (modified)

Level 1 gains:

| ID | Item | How |
| --- | --- | --- |
| RB-26 | Is the icon set chosen, every icon of the minimum list present, under a licence that allows use in the company's products, with its review recorded where the check asks for one? | auto + human |

Level 2, RL-06 (modified): the icon set leaves it; it keeps the component baseline in both modes, logo usage rules and
the remaining applications.

## Brand tools spec (modified and added)

- **§3.2 `brand.sh` (added):** `brand.sh icons-page DIR [--stage taste|depth]`, the pages of step 6f (§5.7);
  `brand.sh icons-fetch DIR SET` copies the minimum list of a catalogue set into `identity/icons/` from its pinned
  release, checking the archive's SHA-256, with its licence file; `brand.sh icons-add DIR NAME` adds one icon from the
  same pinned release. A paid or own set is copied in by a person; the tools do not fetch it.
- **§4.1 `tokens.json` (added):** `icons`: `set`, `path` (`open`, `paid` or `own`), `version`, `style`, `files`
  (`icons`), `licence` (an SPDX id, or `LicenseRef-own`, or `LicenseRef-paid`), `source`, and the optional
  `licence_review` of a font role. `components.icons` must be a style the set has.
- **§5.5 The token contract, `icon` (modified):** the icon set is `tokens.json`'s `icons`; a product draws a named icon
  of the minimum list from `identity/icons/<name>.svg` in `currentColor`. "The icon set and its licence are RL-06"
  becomes "RB-26".
- **§5.7 The choice pages (added):** the icons pages (`icons-page`), as the typography pages, from Asgard's curated
  list `icon-sets.json` (each set pinned by the SHA-256 of its release archive, its licence and styles read from the
  archive at build time; `icon-sets-source.json` the hand-edited source; `pin_icon_sets.py` makes the list). Every
  icon a page shows is shown to load (`check-page`).
- **§5.10 The icon check (added):** the company check reads `identity/icons/`:
  1. Every name of the minimum list has an SVG, each with a `viewBox` and no fixed colour (`currentColor` or none).
  2. The licence file is present. The check knows MIT, ISC and Apache-2.0 by their text, and CC-BY-4.0, which also
     needs `NOTICE` with the credit. A licence whose text limits use (the font check's list, plus "logo", "brand
     identity", "artificial intelligence", "machine learning" in a prohibition) fails. Any other licence, a paid one
     included, is flagged until `icons.licence_review` records who read it and when.
  3. `LicenseRef-own` needs no licence file; the check reports the set as the company's own.
  4. `components.icons` names a style the set has.
- **§9 Decisions (added):** the founder's decision of 2026-12-11 (the proposal's bottom line).

## Amendment, 2026-12-11: the brand readiness command (added)

- **Brand tools spec §3.1 (added):** `.ouroboric/checks/brand.py readiness [--json]`: the readiness items RB-21 to
  RB-26, each `met`, `missing` or `n/a`, with the checks behind it and what a person still judges (proposal,
  amendment). An item not yet started is `missing`. Exit 0 when every company item is met, 1 otherwise. Not run by
  `run.sh`.
- **Brand tools spec §5.11 (added):** the table of the proposal's amendment, as the rule each item follows; `--json`
  gives `[{"id", "status", "checks", "open", "human"}]`.
- **Design §8 (modified):** "auto" for a brand item means `brand.py readiness` answers it.
- **Kickstart guide, step 9 (modified):** **Run** `brand.py readiness` and copy its lines into the assessment's brand
  rows; a company assessed before the design system process reruns it and adds the rows it lacks.
- **The company's checks (modified):** `run.sh`'s brand step is named "brand: contrast, fonts, foundations, components,
  icons, generated files".

## Kickstart guide (modified)

A section **6f Icons** is added, in the guide's form (Ask, Write, Run, Approve):

- **Ask** which path: an open set, a paid collection, or her own.
- **Write** nothing by hand for an open set; for a paid or own set, the files go into `identity/icons/` as she hands
  them over, with the licence.
- **Run** `brand.sh icons-page DIR`, twice (taste, then depth), then `brand.sh icons-fetch DIR SET` for an open set,
  then the company's checks.
- **Approve** the set and its style; for a flagged licence, the review, with her name and the date.

The sections 6f and 6g become 6g and 6h.
