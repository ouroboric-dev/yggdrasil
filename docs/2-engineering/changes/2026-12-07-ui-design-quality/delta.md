---
title: Delta for the UI design laid out, measured and reviewed
status: accepted
date: 2026-12-07
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../specs/2026-10-26-brand-tools.md, ../2026-12-06-ui-design-per-screen/delta.md, ../2026-12-05-reviewer-screenshots/delta.md]
style: spec
---

# Delta: v0 spec §4.2, §7.1 and §9.4, and the brand tools spec

The founder accepted the proposal on 2026-12-07 (Q1 to Q8, T1 to T3); UI-Q00 folded this delta into the specs. Every
number marked "(guess)" is settled by UI-Q04 from the measurements of UI-Q01.

Two tasks made this delta more exact as they were built, and the fold says the same: UI-Q09 (`notes`, `blocked` and
`reviews` of the review) and UI-Q05 (what is required in the outline, what a shell shows, and older documents). The
part headed "§9.4 Published design" is folded into §4.2, where the v0 spec says what is published; the prompts and
the realm's template are in §9.4, the pack layout.

## Brand tools spec: the reference stylesheet

**Added**, **layout classes**:

- The reference stylesheet MUST hold four layout classes, made only of the spacing tokens: `ds-page`, `ds-stack`,
  `ds-row` and `ds-grid`. They MUST NOT set a colour, a face, a weight or a size of text.
- `ds-page` MUST give its content side padding from the spacing scale at every width, and a largest width.
  `data-width="narrow"` MUST give the smaller largest width of a page of fields. A paragraph inside a page MUST NOT
  be wider than a set number of characters (guess: 65).
- `ds-stack`, `ds-row` and `ds-grid` MUST take their gap from `data-gap`, a step of the spacing scale, with a default.
  `ds-row` MUST wrap. `ds-grid` MUST wrap its equal columns. A link that stands alone in a row MUST have the target
  height.
- Inside `ds-page`, headings, paragraphs, lists, figures and sections MUST take their space from the spacing tokens,
  so that content with no layout class does not touch. A field MUST NOT make its box wider than its place.
- The reference stylesheet is the design input's list, as it is for the base components: the layout classes are
  the class names it holds, and the steps `data-gap` accepts are the `[data-gap="N"]` rules it holds, one for each
  step of the company's spacing scale. No other file lists them. A design input whose stylesheet has no `ds-page`
  MUST be refused by the design input's check with a reason that says to regenerate the reference.

**Modified**, **the field**: a checkbox or a radio button inside a field MUST keep its own size, beside its label.

**Added**, **the logo of the mode**: the file names are the list. The logo of light mode is `logo/logo.svg` and the
one of dark mode is `logo/logo-dark.svg`; a company with a mark has `logo/mark.svg` and `logo/mark-dark.svg`. The file
of dark mode is the file of light mode with `-dark` before `.svg`. No other file lists them.

## §4.2 The web realm graph

**Modified**, **ui-outline**:

- Each screen MUST also hold a brief: `first_read` (what a person must see first, one sentence), `primary_action`
  (the one action of the screen, or empty) and `density` (`compact`, `balanced` or `spacious`). `primary_action` is
  required and MAY be empty. Odin MUST refuse an outline where a screen has no `first_read` or an unknown `density`.
- `shell` is no longer prose. The outline MUST hold `shells`: a list of at most 4. Each shell has a name and a
  `header`, and MAY have a `footer`. The header and the footer are prototype markup, under the rules of a prototype,
  and MUST show base components only. Each screen MUST name one shell, or none: its `shell` is required and MAY be
  empty. Odin MUST refuse a shell that the prototype check refuses, and a screen that names a shell the list does not
  hold.
- Each state MUST hold a `kind`: `failure`, `empty`, `error` or `step`. A `failure` is as today: the spec names it,
  it holds the `requirement`, and a screen has at most 2. A screen MAY hold at most 4 states of the other kinds
  (guess); they need no `requirement`.
- The plan, the readiness check and the capture rung MUST read only the states of kind `failure`.
- An outline written before this change MUST be refused. A joined design (`ygg.ui/v1`) written before it MUST still
  be read: its state with no `kind` is a failure.

**Modified**, **ui-screen**:

- A screen's `prototype`, and each state's, MUST be one `main` element. It MUST NOT hold the navigation. Odin MUST
  write the page with the header of the screen's shell before it and the footer after it, and MUST mark the shell's
  link to the screen itself with `aria-current="page"`.
- The content of `main` MUST sit in one `ds-page`, and the session MUST use the layout classes of the design input.
- A prototype MUST show one moment of the screen: as a person first meets it. Another moment (an empty list, an
  error after a submit, a later step) MUST be a state of the outline, with its own prototype.
- A prototype MUST name a logo or a mark only by its file of light mode. Odin's page MUST show, in each mode, the
  file of that mode, for a mode the person set and for the mode of the system.
- The session's prompt MUST hold the design rules and stay within the UI prompt limit. It MUST NOT ask for a
  section that shows another moment.

**Modified**, **ui-design** (the fanout): its body MAY hold a second node, a review. For each screen Odin MUST do
these steps in order, and a failed step MUST send the screen's session back with the reasons, as one attempt of
the fanout. A screen that fails the structure check on its last attempt fails the node, as today. A screen that
fails only the measured check on its last attempt MUST be kept, with its open findings (the founder, 2026-12-07):

1. the structure check of the answer, as today;
2. the measured check (below);
3. the review, when the body has one.

**Added**, **the measured check**:

- Gungnir's prototype check MUST refuse, and the session's `check` MUST report before `submit`:
  - a `prototype` that is not one `main` with its content in one `ds-page`;
  - a paragraph over a word budget (guess: 30), and a prototype over a word budget (guess: 90, headings and labels
    counted);
  - more than one filled button in one `section`;
  - a link and a button that follow each other outside a `ds-row` or a `ds-stack`;
  - a logo or a mark named by its file of dark mode.
- Odin MUST draw each prototype of the screen (the screen and its states) with the realm's pinned browser, in light
  mode, at 390 and 1280 pixels wide, and MUST refuse:
  - content wider than the window, and the reason names what is widest;
  - content that touches the side of the window (guess: nearer than 12 pixels);
  - a paragraph line over the character limit of `ds-page`;
  - two elements a person presses (`a`, `button`, `input`, `select`, `textarea`) nearer than a set distance (guess:
    8 pixels);
  - a button or a field lower than the design system's target height, and a link that stands alone lower than a set
    height (guess: 24 pixels);
  - two blocks that follow each other with no space between them (guess: nearer than 4 pixels).
- Each reason MUST name the rule, the width and the element (its tag, its class and its first words). The same
  fault MUST be named once.
- Odin MUST also draw the screen in dark mode at 390 pixels wide, for the review and the UI gate.
- The drawing runs factory code only, in the sandbox, as the capture rung does. Odin MUST keep the pictures in the
  run folder with their hashes.
- The rules are Odin's, one set for every realm. A UI realm's `pack.yaml` names in `leaf.renders` the command
  that draws pages and runs Odin's rules in them; the command knows no rule. The sandbox of the drawing MUST have
  no network and MUST mount only a folder that Odin wrote.
- A fanout MAY set `render: skip` to switch the rendered check off, for a realm with no pinned browser; the static
  rules still hold. Without it, a UI realm that names no `leaf.renders` MUST stop the node before any screen
  session.
- A fault that lives only in a shell is not a reason for a screen (the founder, 2026-12-07). Odin MUST draw each
  shell alone before any screen session, and a fault MUST send the outline back to its session with the reasons,
  as a refused shell does. A shell that still has only faults of the measured check on the second answer of the
  outline's session MUST be kept, with its open findings (R3: R2 applied to the outline). A shell that the
  prototype check refuses on the second answer fails the node, as today.
- A drawing that fails (the browser stops, a picture is missing or out of bounds) MUST NOT be a reason for a
  session. Odin draws once more, and a second failure fails the node.

**Added**, **ui-review**:

- It MUST be a scratch agent of the role `design-reviewer`, in the body of the fanout, after the screen's node. It
  declares `ui-outline`, `ui-recipes`, `design_input` and the screen's answer, and it gets the pictures of the measured
  check, attached as the reviewer screenshots are: the screen and each state at 390 and 1280 pixels in light mode,
  and the screen at 390 pixels in dark mode. It answers with `ygg.ui-review/v1`.
- Its prompt MUST list, from `design_input`, the base components, their variants and the layout classes.
- `ygg.ui-review/v1` MUST hold: `screen`; `decision`, `pass` or `hold`; `findings`, at most 6, each with `widths` (390,
  1280 or both), `mode` (`light` or `dark`), `state` (empty for the screen itself), `seen`, `change` and `verify`;
  `keep`, a list of sentences; and the `notes`, a list of sentences, and the `blocked` that every agent output has. A
  `hold` MUST have at least one finding. A `pass` MUST have none.
- On `hold`, the screen's session MUST be asked again with the findings and the keep list in its `rejection` input.
- A screen MUST be reviewed at most `reviews` times. `reviews` is a field of the fanout, a whole number from 0 to 5.
  The default is 2 when the body has a review node, and 0 switches the review off. A graph that sets `reviews` above 0
  on a fanout with no review node MUST NOT load. After the last `hold`, the screen's last answer MUST be kept, and
  its findings MUST be kept with it.
- A review session that fails or answers nothing valid MUST NOT fail the screen: the screen is kept, and a warning
  says the review did not run.
- The reviewer's prompt MUST forbid: a finding with no visible evidence; a change that needs a token, a colour, a
  face or a component that the design input and the recipes do not have; a finding about words that the spec
  fixes (they go in `notes`); a finding about the words of a button where the brief names only the action; reading a
  web page.

## §7.1 Approval points

**Modified**, **the UI approval point**: it stops in every mode, as today. The gate file, `ygg review` and its export
MUST show, for each screen, the brief and the review's result: `pass`, or `hold` with the open findings, or "not
reviewed". They MUST show the open findings of the measured check too. A screen with open findings MUST be marked
before its prototype. Each state MUST be shown with its kind. They MUST name the shells of the design, each with
the screens it is written around, and MUST show the open findings of a shell once, there, and not on each screen.

**Unchanged**: approving, rejecting, the decisions file, and that a rejection reruns from the outline.

## §9.4 Published design

**Modified**, **`ui.md` and `ui.json`**: each screen's brief and the name of its shell are published with it, and the
shells are published once. A published page holds its shell, as Odin wrote it. The review's findings are not
published: they belong to the run.

## The web realm

**Added**: the realm's template MUST offer the four layout classes from the same tokens, and a logo that shows the
file of the mode.

**Added**: the realm's `pack.yaml` MAY name in `leaf.renders` the check that draws prototype pages for the rendered
check. It is no rung of the ladder. The web realm names one.

## `factory.yaml`

**Added**: the role `design-reviewer`. An operator who runs a graph with a review MUST give it a model that reads
images; `ygg doctor` MUST say so when the role is missing.
