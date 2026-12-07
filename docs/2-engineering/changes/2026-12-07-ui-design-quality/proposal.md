---
title: The UI design is laid out, measured and reviewed before a person sees it
status: proposed
date: 2026-12-07
related: [delta.md, tasks.md, ../2026-12-06-ui-design-per-screen/proposal.md, ../2026-12-05-reviewer-screenshots/proposal.md, ../2026-10-27-asgard-design-system/proposal.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: direction
---

# Change proposal: the UI design is laid out, measured and reviewed before a person sees it

## Bottom line

The first design that reached the UI gate (UI-D10, run `20261207-000919-168588`) was too poor for the founder to
review screen by screen. The founder's words: "weird margins, link close to buttons, too much text". The main cause is
not the model. **A screen session has no way to lay out a page**: the design system gives it eight components and
no layout, and it may write no style of its own. This proposal recommends four steps, in this order:

1. **Layout** in the design system: a page frame, a stack, a row and a grid, made of the spacing tokens.
2. **Measured checks**: Odin renders each prototype and measures it, and static rules limit the words. A failure goes
   back to that screen's session.
3. **A design brief and a design review**: the outline says what each screen is for the eye, and a reviewer session
   that sees the pictures answers pass or hold against that brief.
4. **Design rules in the screen prompt**, a few lines.

The UI gate stays as it is. These steps decide what reaches it. Nothing here is accepted yet: the founder's questions
are at the end.

## Why

What the run produced, read from `outputs/ui-design.json`, the prompts and the stylesheet of the run's design input.
The rendered pages were not measured: no browser was at hand for this proposal, and task UI-Q01 measures them first.

- **No layout exists.** The reference stylesheet (`reference/components.css`, 7 KB) has eight classes: `ds-btn`,
  `ds-card`, `ds-field`, `ds-icon`, `ds-image`, `ds-link`, `ds-message`, `ds-nav`. It has no class for a page, a
  column, a row or a gap. Odin's page sets `body { margin: 0 }` and the sizes of `h1` to `h3`, and nothing for `main`
  or `section`. The prototype rules refuse the `style` attribute and `<style>`. A recipe styles only a component of
  the product. So no session can set the padding of the page, the width of the text, or the space between a button
  and the link after it.
- **The design system's own reference page has layout, and does not export it.** `asgard/scripts/brand/reference.py`
  lays its page out with `section { padding: var(--space-5) var(--space-4); display: grid; gap: var(--space-3) }`,
  `.row` and `.grid`. Those rules stay in that page. The prototypes get the components without them.
- **What it looks like in the answers.** The home screen's hero is a heading, a paragraph, then
  `<a class="ds-btn">Sign up</a>` directly followed by `<a class="ds-link">Log in</a>`: two inline elements with no
  gap. Three `ds-card` articles follow each other in a `section` with no gap. `main` has no padding. The log-in card
  puts the "Forgot password?" link directly before the submit button.
- **Nobody sees the page.** The session writes XHTML and never sees it drawn. `check` and the join test structure
  only: elements, attributes, classes, parts, link targets.
- **The prompt asks for speed and validity, not for design.** `ui-screen.md` (7.1 KB) holds "Work fast" and "What
  Odin accepts". It has no rule on what comes first on a screen, on density or on the length of a text. The home
  prototype has 117 words; client-gallery 103; gallery-manage 85.
- **The first reviewer is the founder.** Nothing judges a design between the join and the UI gate.
- **The model was the cheap one of the dry run** (`qwen/qwen3.8-27b`, reasoning low). A stronger model writes better
  text. It cannot fix the layout either: the rules above bind every model.

## What changes

The path of one screen, with the new steps in bold:

```text
ui-outline (+ a brief for each screen) ──► ui-recipes ──► ui-design (fanout, for each screen:)
   ui-screen ──► Odin: structure ──► Odin: render and measure ──► ui-review (sees the pictures) ──► kept
        ▲                │ refused            │ refused                  │ hold
        └────────────────┴────────────────────┴──────────────────────────┘ asked again, with the reasons
──► join ──► ui-gate (the person; the review's open findings are shown)
```

### 1. Layout in the design system

- The reference stylesheet gains layout classes made only of the company's spacing tokens: a **page** (side padding
  and a largest width for content and for text), a **stack** (children one below the other, one gap), a **row**
  (children side by side, one gap, wrapping), and a **grid** (equal columns that wrap). The gap is chosen by
  `data-gap` from the spacing scale. They carry no colour, face or size of text.
- The stylesheet also sets the rhythm of plain content inside a page: headings, paragraphs, lists and sections get
  their space from the tokens, so a page with no layout class is still readable.
- The design input lists the layout classes beside the base components. Gungnir's prototype check accepts them, and
  the screen prompt names them. A screen's `prototype` MUST sit in the page frame.
- The web realm's template offers the same classes, so the built screen can match the prototype.
- Layout is not a choice of the playground in this change: one set, built from the tokens the company already chose.

### 2. Measured checks

Two kinds. Both answer with reasons that name the element, and a failed screen is asked again alone, on the path
the join's refusals already use.

- **Static, in Gungnir's prototype check** (so `check` in the session reports them before `submit`): the page frame
  is there; a word budget for each paragraph and for the screen; at most one filled button in a section; a link and
  a button that follow each other are in a row or a stack.
- **Rendered, by Odin** with the realm's pinned browser, at phone and desktop width: nothing is wider than the
  window; the content has side padding; a paragraph's line is not too long; any two things a finger presses are a
  set distance apart; each is at least the design system's target height; two blocks that follow each other do not
  touch.

Every number (words, distances, line length) is a guess until the baseline run of UI-Q01 gives the values of the
failed design. The rules are fixed in the delta; the numbers are settled in UI-Q04.

### 3. A design brief and a design review

This is the part borrowed from the "UI Finish-Gate Reviewer" (see the next section).

- **Brief.** The outline gives each screen three short fields: `first_read` (what the eye must find first),
  `primary_action` (the one action of the screen, or none) and `density` (`compact`, `balanced` or `spacious`). The
  screen session designs to it. `ui.md` and the UI gate show it, so the founder can reject a wrong brief in words
  before judging pixels.
- **Review.** After a screen passes the measured checks, a `ui-review` session of a new role `design-reviewer` gets
  the pictures (phone and desktop, light mode, the screen and its states), the brief and the outline's entry. It
  answers with `ygg.ui-review/v1`: `decision` (`pass` or `hold`); `findings`, each with the width, what is seen, the
  change required and how to see that it is done; and `keep`, the choices that work and must not be rewritten.
- **Hold.** The screen session is asked again with the findings and the keep list. Reviews are bounded (default 2
  for a screen). When they are used up, the screen goes on to the UI gate with its open findings shown beside it. A
  reviewer can delay a screen; it cannot stop a run or spend without limit.
- **The reviewer's rules.** Each finding names something a person can see in a picture. No word of taste alone
  ("modern", "clean"). It never asks for a token, a colour, a face or a component the design system or the recipes
  do not have: a real lack is a note for the person, not a finding. It reads no web page.

### 4. Design rules in the screen prompt

About ten lines, inside the 8 KB limit of a UI prompt: the brief's first-read comes first; one filled button; a
form is one column; a text says one thing and fits the word budget; the page frame and the stack carry the space.

## The "UI Finish-Gate Reviewer": use it, or borrow from it

The source is `design/design-ui-finish-gate-reviewer.md` of `github.com/msitarzewski/agency-agents` (MIT licence),
read on 2026-12-07. Its sibling `design-ui-designer.md` was read too: it writes its own design system (colours,
type scale, spacing, components), which breaks the rule that the tokens are the company's. It is not used.

What the reviewer file gets right, and this proposal takes:

| Its idea | Here |
| --- | --- |
| A written "design contract" before any critique: user and job, first-read object, primary action, density, responsive priority | The brief in the outline: `first_read`, `primary_action`, `density`. The user, the job and the responsive order are already in the spec and the screen's `layout`. |
| A hard decision, PASS or HOLD, never a list of nice-to-haves | `decision` in `ygg.ui-review/v1` |
| Evidence before opinion: every finding is something visible, with a change and a way to verify it | The fields of a finding |
| A "Keep" list, so a rework does not rewrite what works | `keep`, given to the re-asked session |
| Reviews the real screens at desktop and phone size, not a description | The reviewer gets pictures at both widths |
| States (empty, error, loading) are part of the finished screen | The state prototypes are reviewed too |

What does not fit, and why the file is not used as it is (option A below):

- It is a persona for a person's chat session: 9 KB, a third of it identity, tone and examples from other domains.
  A UI prompt here has 8 KB for everything, and an answer is a typed contract, not Markdown.
- It tells the agent to gather 3 to 5 references from other products, and names an outside catalogue service. A
  session's sandbox has no route to the web, and repository content from outside is data, never an instruction.
- Its target is a "generic" product look. Our failure is more basic: spacing, order and length. Its "forbidden
  defaults" (gradients, glass, giant rounded cards) cannot happen here: the tokens forbid them already.
- It may propose changes the design system does not allow. Our reviewer must stay inside the tokens and the
  recipes.
- It expects to ask the user questions. A factory session cannot.

### Options for the review

- **A. Vendor the file as the reviewer's prompt.** Fast to try. The points above apply, and its text would have to
  travel with its licence notice. Not recommended.
- **B. Our own typed stage that borrows the ideas (recommended).** The brief, the pass or hold, the evidence rule
  and the keep list, written as a short prompt and a contract. No text is copied; this proposal credits the source.
- **C. No review session: layout and measured checks only.** The cheapest. It catches spacing and length, which are
  most of the founder's list. It cannot judge order and emphasis: whether the first thing seen is the right one.

The order of the tasks lets C be tried first for free: steps 1, 2 and 4 are built and run once (UI-Q06) before the
review (UI-Q07 onward). If the founder finds that run reviewable, the review can wait.

## Cost

Guesses, to be replaced by the runs. The fourth dry run cost $1.55 for 15 sessions on 9 screens: about $0.10 for a
screen session.

- Layout and static checks: no cost in a run.
- Rendered checks: no tokens. Time: one browser start for a screen, some seconds. A refusal costs one more screen
  session (about $0.10).
- Review: the reviewer-screenshots change measured 12,000 to 21,000 input tokens for a screen with twelve pictures.
  Here a screen has two pictures and each state two more, and the answer is short. A guess: $0.01 to $0.03 for a
  review on the dry run's model, if that model reads images (not checked). Each hold costs one more screen session
  and one more review.
- A 9-screen product with one hold on every second screen: about $0.50 to $0.70 more than today's $1.55. The
  reviewer's model must read images; the designer's need not.

## Risks

- **The reviewer and the designer disagree for ever.** The reviews are bounded, and the screen goes to the person
  with the findings.
- **A reviewer of the same model shares the designer's blind spots.** The role is separate so the operator can give
  it another model. The measured checks do not depend on any model.
- **Measured rules refuse a good design.** Each rule's number comes from the baseline, and a rule that refuses a
  screen the founder accepts is loosened in a pull request, like the design checks of the brand tools (they advise;
  the founder may keep a choice).
- **The layout classes change every company's design input.** A company that has a design system regenerates its
  reference and commits it, in its own repository, before its next run. An older design input has no layout classes:
  the design input's check says so, and the UI stage stops before any session.
- **More sessions in the fanout.** With `parallel` above 1 the caps can be passed by more sessions. The cap rule is
  unchanged: checked before each launch.
- **The UI gate is not weakened.** It stops in every mode as today. The review only adds what the person sees.

## Not in this change

- The designer session seeing a picture of its own page while it works. It needs a browser in the session's sandbox
  and a designer model that reads images. A backlog item records it; the re-ask of this change carries words only
  (see Q5).
- A review of the built product's look. The spec-compliance and quality reviewers already see the built screens
  beside the prototypes.
- A stronger default model for the designer. The runs of UI-Q06 and UI-Q10 show whether it is needed.

## Questions for the founder

| ID | Question | Recommendation |
| --- | --- | --- |
| Q1 | Where does the layout live? | In the design system's reference stylesheet, made of the company's spacing tokens, and in the web realm's template. Not in Odin's page: the built product would not have it. |
| Q2 | Is layout a choice in the playground? | No, for now: one set for every company. |
| Q3 | The review: A (vendor the file), B (own typed stage that borrows the ideas) or C (no review)? | B, built after one run of C (UI-Q06) that the founder looks at. |
| Q4 | When the reviews of a screen are used up and it still holds? | The screen goes on to the UI gate with its open findings shown. The other choice is to stop the run for a person. |
| Q5 | May the re-asked screen session get the pictures of its last answer? | Not in this change. It forces a designer model that reads images. |
| Q6 | A new role `design-reviewer`, or the existing `reviewer`? | A new role: its model must read images, and the operator may want it different from the designer's. |
| Q7 | What unblocks UI-T10 now? | UI-Q10: a paid dry run that reaches the UI gate, and the founder says the screens are worth reviewing one by one. |
| Q8 | The run stopped at the UI gate (`20261207-000919-168588`)? | Leave it stopped as the baseline. Do not approve or reject it: a rejection spends. |
