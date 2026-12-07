---
title: The UI design is laid out, measured and reviewed before a person sees it
status: accepted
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

The UI gate stays as it is. These steps decide what reaches it. **The founder accepted every recommendation on
2026-12-07**, after a trial on the failed design (see "The trial"). The trial added three more steps, accepted the
same day:

- Step 5, **Odin writes the shell and the logo.** The navigation is written once, in the outline, and the logo is the
  one of the mode.
- Step 6, **one moment on a page.** An empty list, an error or a step is a state with its own page, not a section
  below.
- Step 7, **the review sees dark mode too**, and its prompt says what the trial's reviewers had to guess.

## Why

What the run produced, read from `outputs/ui-design.json`, the prompts and the stylesheet of the run's design input.
The trial below then drew and measured the pages, and confirmed it.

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

Every number (words, distances, line length) is a guess. The trial used a first set; UI-Q01 makes the measuring a
kept script, and UI-Q04 settles the numbers from it. The rules are fixed in the delta.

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

### 5. Odin writes the shell and the logo

- The outline holds each **shell** as markup, by name (for example `signed-out` and `signed-in`): the navigation, and
  a footer if the product has one. Each screen names its shell, or none. A screen session writes only the content of
  `main`. Odin puts the shell around it, and marks the link to the screen itself as the current page. The navigation
  is then the same on every screen that names the same shell.
- A prototype names the logo by its light file. Odin's page shows the picture of the mode: the dark file in dark
  mode. No session chooses a mode.

### 6. One moment on a page

- A screen's prototype shows the screen at one moment: as a person first meets it, with usual content. It holds no
  section that shows another moment or that describes the screen ("When a wrong pair is submitted", "Empty list").
- Another moment is a **state** with its own prototype. The outline's states get a `kind`: `failure` (the spec names
  it; planned and captured in the built product, as today) or a kind of the design only: `empty`, `error` or `step`.
  Design-only states are drawn, reviewed and shown at the UI gate. The plan and the capture rung do not read them.

### 7. The review sees dark mode, and its prompt is complete

- The reviewer also gets the screen at phone width in dark mode.
- Its input lists what the design system holds (the base components, their variants and the layout classes), so
  "stay inside the design system" can be obeyed.
- The brief's `primary_action` names the action, not the words on the button. Words that the spec fixes are not a
  finding: the reviewer puts them in `notes` for the person.
- A finding names every width it shows at. At most 6 findings; a smaller one is dropped, not moved to `notes`.

## The trial (2026-12-07)

Before the founder accepted, the proposal was tried on the kept design of run `20261207-000919-168588`, outside the
factory, with no change to a repository and no paid session. The pictures and the report stay on the founder's
machine: they carry a company's brand and belong in no Ouroboric repository.

- **Method.** Each of the 12 prototype pages was drawn as the run wrote it ("before"), and again after a fixed script
  put draft layout classes on the same content ("after"): no text changed, and no model designed anything. A draft of
  the measured check ran on both. Two fresh reviewer sessions (not the factory's model) judged the pictures against
  hand-written briefs with a draft of the reviewer prompt, one on "before" and one on "after".
- **Layout.** As written, no page has side padding: text and cards touch the window. With the layout classes the
  measured findings fall on every page, for example the home screen from 34 to 1 and log-in from 15 to 0. The
  gallery management screen keeps 17: a file control and an upload list that run out of their card.
- **The logo.** 11 of 12 pages show the light logo in dark mode, where it cannot be read. The founder saw the same
  at the UI gate. A prototype is one page for both modes and names one file, so no session can do better.
- **The shell.** The navigation has 9 different shapes on 9 screens: the size of the logo, a wordmark or none, the
  links.
- **The review.** It held all 9 screens before and after the re-layout, with 3 to 6 findings each. After the
  re-layout the findings are no longer about space. They are: sections that show other moments or describe the
  screen, on 7 of 9 screens (our own prompt asks for them: "show it too, in a section below"); every button filled,
  the destructive one like the main one; one-word error messages; the browser's own file control. So layout and
  measured checks do not replace the review.
- **What the reviewers had to guess** is now in step 7.
- **A bug of the design system, found on the way:** a checkbox inside a field is drawn at the height of a text
  field. UI-Q02 fixes it.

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
| Reviews the real screens at desktop and phone size, not a description | The reviewer gets pictures at both widths, and one in dark mode |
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

The order of the tasks lets C be tried first: steps 1, 2 and 4 to 6 are built and run once (UI-Q08) before the
review joins the fanout (UI-Q10). The trial says the review will still be needed; that run confirms it on a design
that a model wrote with the layout.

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
- **The reviewer holds everything.** In the trial it held all 9 screens twice. Part of that is the missing rules of
  step 7 and the sections our prompt asked for. The rest is unknown until a real run: UI-Q11 records how many screens
  pass, and the limit on reviews keeps a strict reviewer from stopping a run.
- **More sessions in the fanout.** With `parallel` above 1 the caps can be passed by more sessions. The cap rule is
  unchanged: checked before each launch.
- **The UI gate is not weakened.** It stops in every mode as today. The review only adds what the person sees.

## Not in this change

- The designer session seeing a picture of its own page while it works. It needs a browser in the session's sandbox
  and a designer model that reads images. A backlog item records it; the re-ask of this change carries words only
  (see Q5).
- A review of the built product's look. The spec-compliance and quality reviewers already see the built screens
  beside the prototypes.
- A stronger default model for the designer. The runs of UI-Q08 and UI-Q11 show whether it is needed.

## Decisions of the founder (2026-12-07)

The founder accepted every recommendation of Q1 to Q8, and the three steps the trial added.

| ID | Decision |
| --- | --- |
| Q1 | The layout lives in the design system's reference stylesheet, made of the company's spacing tokens, and in the web realm's template. |
| Q2 | Layout is not a choice in the playground: one set for every company. |
| Q3 | The review is our own typed stage that borrows the ideas (option B). It is built after one run without it (UI-Q08), which the founder looks at. |
| Q4 | A screen that still holds when its reviews are used up goes on to the UI gate with its open findings shown. |
| Q5 | The re-asked screen session gets words, not pictures, in this change. |
| Q6 | A new role, `design-reviewer`. |
| Q7 | UI-T10 waits for UI-Q11: a paid dry run that reaches the UI gate, and the founder says the screens are worth reviewing one by one. |
| Q8 | Run `20261207-000919-168588` stays stopped at the UI gate as the baseline. It is not approved and not rejected. |
| T1 | Odin writes the shell, from the outline, and the logo of the mode. |
| T2 | A page shows one moment; other moments are states with their own pages. |
| T3 | The review sees one picture in dark mode, and its prompt holds the rules of step 7. |
| R1 | A fault of the rendered check that lives only in a shell goes back to the outline's session. Odin draws each shell alone before any screen session. No screen session is refused for it. |
| R2 | A screen that still fails only the measured check on its last attempt is kept, and the UI gate shows its open findings. A screen that fails the structure check on its last attempt still fails the node. |
| R3 | A shell that still fails only the measured check on the second answer of the outline's session is kept, and the UI gate shows its open findings once, where the shells are named. A shell that the prototype check refuses on the second answer still fails the node. |

R1 and R2 came later the same day, when the design of the rendered check showed that the delta did not say either.
R3 came when the shells were built: R1 did not say what a second faulty answer does. It is R2 applied to the
outline. The agent proposed it, and the founder accepted it by approving the pull request that added this row.

The founder's view of the trial: the improvement is clear, and the process needs it. What is left on single pages is
design feedback, which is what the UI gate is for.
