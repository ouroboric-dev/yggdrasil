---
title: A look a tool can wear, the tool's values and a fourth look
status: proposed
date: 2026-12-14
related: [delta.md, tasks.md, ../../specs/2026-10-26-brand-tools.md, ../../backlog.md]
style: direction
---

# Change proposal: a look a tool can wear

| | |
| --- | --- |
| **Author** | the teaching agent (OpenCode), with the founder, in lesson 11 of the design course |
| **Part of** | backlog B-461, the first Now item of the brand lessons' triage (yggdrasil#292) |
| **Process** | tier 2: one spec paragraph, one page's candidate list |
| **Changes** | `asgard` (`scripts/brand/foundations.json`, the kickstart guide, one test); `yggdrasil` (this spec) |

## Bottom line

The foundations page offers every company three looks and none of them fits a tool: the smallest target it offers is
36 px, every corner set is rounded, every depth has a shadow and only "Still" moves without character. A company whose
first product is a graph editor or a terminal's companion therefore starts from a consumer page's answers, and its
founder has nothing better to pick.

This change adds the four values a dense tool needs and the look that names them:

1. **Five target sizes**: 36, 44 and 48 stay, and 24 (the WCAG floor, a value button) and 32 (a control in a dense
   desktop tool) are added.
2. **A sharp corner set** (0, 2, 4 px; button 2), a **hairline depth** (cards flat, only what floats gets a close
   shadow) and a **precise motion** (150 ms, ease-out, no overshoot).
3. **A fourth look, Tool**: 16 px body, a 1.2 scale, 1.5 line height, compact space, sharp corners, hairline depth,
   precise motion, a text focus ring, 32 px targets, standard breakpoints.
4. **One sentence in §5.7** saying what a look is: a named set of ten answers, not a theme.

The founder chose this shape (grow the defaults, rather than ship a candidates file or add a free value) in lesson 11
on 2026-12-14. The look's ten answers are the author's proposal, drawn from the founder's own candidates file and the
graph editor's DESIGN.md; the founder reviews each at the Asgard pull request.

## Why

- **Proved in lesson 7** (2026-12-13): the page's three looks all read as consumer pages, and the founder rebuilt them
  with a candidates file to get "sober and pragmatic" — smaller targets, 0/2/4 px corners, a hairline overlay shadow.
  B-461 records it.
- **The candidates file is one company's.** It fixed Ouroboric's page and changed nothing for the next tool company.
  A founder who runs step 6e with the defaults never meets the tool's values, and a look whose answers are not
  offered is dropped from the page (the `looks` filter in `foundationspage.py`), so the values and the look are one
  change.
- **A tool's numbers exist already.** The graph editor's DESIGN.md asks 32 px controls, 24 px value buttons, 2 and
  4 px corners and a dark ground (`yggdrasil/engine/odin/DESIGN.md`). The founder's candidates file has the same
  numbers. Nothing here is invented for the spec.

## Why not more candidates

The founder, in lesson 11, asked for 8 or 10 candidates per foundation: "3 is too low and 4 barely moves the bar."

The page offers a founder one card at a time, each option shown on one sample, and a look is the whole set or nothing.
Ten target heights (24, 26, 28, 30 …) would be a menu she cannot evaluate, not a choice, and no look could name a set
she has to scan. The useful "more" is a **range a product picks inside**: the brand says 24 to 32, a value button is
24, a control is 32, a phone is 44. WCAG's own note on target size names it as the legitimate mechanism — "a density
control the user changes" — and a range is the same idea one level up.

That is the second half of B-461 (a per-mode range, or a free value checked against the same minimums). It is not this
change: it changes the contract from a value to a range in `tokens.css`, the reference stylesheet and the checks, and
it deserves its own delta. This change makes the missing values exist and gives them one name.

## What the page shows

| Foundation | Today | Added |
| --- | --- | --- |
| Touch size | 36, 44, 48 | 24 (the floor; value buttons), 32 (a dense control) |
| Corners | crisp (2/4/6), soft, round | sharp (0/2/4; button 2) |
| Depth | flat, soft, lifted | hairline (cards flat; a close overlay shadow) |
| Motion | still, gentle, lively | precise (150 ms, `cubic-bezier(.2,0,0,1)`, 4 px) |
| Looks | airy, warm, playful | tool (16, 1.2, 1.5, compact, sharp, hairline, precise, text focus, 32, standard) |

The source of every value is `practice/ouroboric-company/candidates-ouroboric.json` in the course workspace, which the
founder built in lesson 7, plus the graph editor's numbers. The page's own check (`check-page`) shows that each new
option changes the preview, so none of them is a blind choice.

## How it is checked

- **The page check**, as for every candidate: each option visibly changes the preview, light and dark, at 390, 820
  and 1280 px.
- **Two new checks in `scripts/tests/brand.test.sh`**: the Tool look sets sharp, hairline, precise and 32 px at once;
  and 24 px is offered and comes back as the chosen target.
- **The guide** names four looks, and says what a look is.

## Left to the founder

1. **The ten answers of the Tool look.** The focus ring is the one that matters: the proposal keeps the text ring
   (the strongest contrast, and it survives a filled accent button, which F5 is about). 36 px stays as a candidate no
   look picks; it is a compact size a small product may still want.
2. **Whether the next step is the range** (B-461's other half) or the free value. The lesson's evidence says a range:
   the graph editor already needs 24 and 32 at once.

## Left to the builder

Nothing beyond the two tests and the guide sentence.
