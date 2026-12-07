---
title: Delta for the UI design laid out, measured and reviewed
status: proposed
date: 2026-12-07
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../2026-12-06-ui-design-per-screen/delta.md, ../2026-12-05-reviewer-screenshots/delta.md]
style: spec
---

# Delta: v0 spec §4.2, §7.1 and §9.4, and the brand tools spec

Written for the recommendations of the proposal (Q1 to Q8). It is **not accepted**: UI-Q00 folds it into the specs
with the founder's answers, and changes it where an answer differs. Every number marked "(guess)" is settled by
UI-Q04 from the baseline of UI-Q01.

## Brand tools spec: the reference stylesheet

**Added**, **layout classes**:

- The reference stylesheet MUST hold four layout classes, made only of the spacing tokens: `ds-page`, `ds-stack`,
  `ds-row` and `ds-grid`. They MUST NOT set a colour, a face, a weight or a size of text.
- `ds-page` MUST give its content side padding from the spacing scale at every width, and a largest width. A
  paragraph inside it MUST NOT be wider than a set number of characters (guess: 70).
- `ds-stack`, `ds-row` and `ds-grid` MUST take their gap from `data-gap`, a step of the spacing scale, with a default.
  `ds-row` MUST wrap. `ds-grid` MUST wrap its equal columns.
- Inside `ds-page`, headings, paragraphs, lists and sections MUST take their space from the spacing tokens, so that
  content with no layout class does not touch.
- The design input MUST list the layout classes and the steps `data-gap` accepts. A design input without them MUST be
  refused by the design input's check with a reason that says to regenerate the reference.

## §4.2 The web realm graph

**Modified**, **ui-outline**: each screen MUST also hold a brief: `first_read` (what a person must see first, one
sentence), `primary_action` (the one action of the screen, or empty) and `density` (`compact`, `balanced` or
`spacious`). Odin MUST refuse an outline where a screen has no `first_read` or an unknown `density`.

**Modified**, **ui-design** (the fanout): its body MAY hold a second node, a review. For each screen Odin MUST do
these steps in order, and a failed step MUST send the screen's session back with the reasons, as one attempt of
the fanout:

1. the structure check of the answer, as today;
2. the measured check (below);
3. the review, when the body has one.

**Added**, **the measured check**:

- Gungnir's prototype check MUST refuse, and the session's `check` MUST report before `submit`:
  - a `prototype` whose content is not inside one `ds-page`;
  - a paragraph over a word budget (guess: 30), and a screen over a word budget (guess: 90, headings and labels
    counted);
  - more than one filled button in one `section`;
  - a link and a button that follow each other outside a `ds-row` or a `ds-stack`.
- Odin MUST draw each prototype of the screen (the screen and its states) with the realm's pinned browser, in light
  mode, at 390 and 1280 pixels wide, and MUST refuse:
  - content wider than the window;
  - content that touches the side of the window;
  - a paragraph line over the character limit of `ds-page`;
  - two elements a person presses (`a`, `button`, `input`, `select`, `textarea`) nearer than a set distance (guess:
    8 pixels);
  - one of them lower than the design system's target height;
  - two blocks that follow each other inside `main` with no space between them.
- Each reason MUST name the rule, the width and the element (its tag, its class and its first words).
- The drawing runs factory code only, in the sandbox, as the capture rung does. Odin MUST keep the pictures in the
  run folder with their hashes.
- A graph MAY switch the rendered check off for a realm with no pinned browser; the static rules still hold.

**Added**, **ui-review**:

- It MUST be a scratch agent of the role `design-reviewer`, in the body of the fanout, after the screen's node. It
  declares `ui-outline`, `ui-recipes`, `design_input` and the screen's answer, and it gets the pictures of the measured
  check, attached as the reviewer screenshots are. It answers with `ygg.ui-review/v1`.
- `ygg.ui-review/v1` MUST hold: `screen`; `decision`, `pass` or `hold`; `findings`, each with `width` (390 or 1280),
  `state` (empty for the screen itself), `seen`, `change` and `verify`; and `keep`, a list of sentences. A `hold`
  MUST have at least one finding. A `pass` MUST have none.
- On `hold`, the screen's session MUST be asked again with the findings and the keep list in its `rejection` input.
- A screen MUST be reviewed at most `reviews` times (a field of the fanout, default 2, 0 to 5; 0 switches the review
  off). After the last `hold`, the screen's last answer MUST be kept, and its findings MUST be kept with it.
- A review session that fails or answers nothing valid MUST NOT fail the screen: the screen is kept, and a warning
  says the review did not run.
- The reviewer's prompt MUST forbid: a finding with no visible evidence; a change that needs a token, a colour, a
  face or a component that the design input and the recipes do not have; reading a web page.

**Modified**, **ui-screen**: the session declares the brief through `ui-outline`, and MUST use the layout classes of
the design input. Its prompt MUST hold the design rules and stay within the UI prompt limit.

## §7.1 Approval points

**Modified**, **the UI approval point**: it stops in every mode, as today. The gate file, `ygg review` and its export
MUST show, for each screen, the brief and the review's result: `pass`, or `hold` with the open findings, or "not
reviewed". A screen with open findings MUST be marked before its prototype.

**Unchanged**: approving, rejecting, the decisions file, and that a rejection reruns from the outline.

## §9.4 Published design

**Modified**, **`ui.md` and `ui.json`**: each screen's brief is published with it. The review's findings are not
published: they belong to the run.

## `factory.yaml`

**Added**: the role `design-reviewer`. An operator who runs a graph with a review MUST give it a model that reads
images; `ygg doctor` MUST say so when the role is missing.
