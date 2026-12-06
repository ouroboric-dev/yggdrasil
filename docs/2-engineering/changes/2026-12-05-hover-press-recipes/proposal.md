---
title: Every pressable part answers hover and press, and two recipe values follow the reference
status: accepted
date: 2026-12-05
related: [delta.md, tasks.md, ../../specs/2026-10-26-brand-tools.md]
style: spec
---

# Every pressable part answers hover and press, and two recipe values follow the reference

## Why

The [brand tools spec](../../specs/2026-10-26-brand-tools.md#55-the-token-contract) and the reference generator
disagreed in three places:

| What | Spec §5.5 said | The generator drew |
| --- | --- | --- |
| a framed image's shadow | `--color-text` mixed 18% | `--color-text` mixed 25% |
| a navigation link's weight | 500 | the company's `--weight-ui` |
| hover and press | every pressable part | buttons only |

A product is compared with the reference, so it drew what the generator drew.

## Decision

Chosen by the founder on 2026-12-05:

1. The spec follows the generator for the shadow (25%) and for the navigation link's weight (`--weight-ui`).
2. The generator follows the spec for hover and press: links and navigation links get what buttons have. A
   colour-only link still gains its underline on hover.
3. A link inside a line of text stays a run of text, with hover and no press transform
   ([below](#a-link-inside-a-line-of-text)).

The spec also names the pressable parts: a button, a link and a navigation link.

## Impact

| Repo | Change |
| --- | --- |
| asgard | the recipes of the reference and the playground |
| midgard-react | the base components' recipes, `/styleguide`, the fidelity check and the two fixture design inputs, made again |
| odin | its copy of the first fixture and the pinned hash |

A company's reference made before this change draws no hover or press on a link. `brand.py reference-fresh` does not
report it, because its inputs did not change. A product built from the new template differs from such a reference in
the fidelity check until the company runs `brand.sh reference` again and the run takes that design input.

## A link inside a line of text

CSS applies `transform` to boxes only. A link that runs inside a sentence is not a box: a pointer's press changes
nothing, although the computed style still reports the matrix. So the fidelity check, which compares computed styles,
cannot tell the difference; a test of the reference with a real pointer can. Hover works there, because `filter`
applies to a run of text. A link that is an item of a flex or grid row, such as each one on the reference page, is a
box and scales. A navigation link is a box too.

The founder chose option A on 2026-12-05: it is what is built. The options were:

| Option | A press on a link inside a sentence | Cost |
| --- | --- | --- |
| **A. Keep it, and say so in §5.5 (chosen)** | no scale; hover has already lowered the brightness | the press has no cue of its own there |
| B. Make every link an inline block | scales to 0.97 | a long link no longer wraps with its sentence: it moves to its own block and wraps inside it |
| C. A second cue for press in the recipes, such as lower brightness again, beside the scale | darkens everywhere | a new value in the token contract's recipes, in all three repos |
