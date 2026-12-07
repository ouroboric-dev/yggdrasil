---
title: Tasks for the UI design laid out, measured and reviewed
status: proposed
date: 2026-12-07
related: [proposal.md, delta.md, ../2026-12-06-ui-design-per-screen/tasks.md]
style: spec
---

# Tasks: the UI design laid out, measured and reviewed

Not accepted yet. Each task starts from its repository's `origin/main`, writes its named test first and sees it
fail, and ends with one pull request opened with `ouroboric/scripts/pr-open.sh`. A repository bumps its `go.mod` only
after its dependency merged. Test fixtures name only "Example Studio". Sizes: S is under 100 changed lines, M is 100
to 400. A paid run starts only with the founder's yes and a stated cap.

```text
UI-Q00 ── UI-Q01 ──┬─ UI-Q02 ── UI-Q03 ──┐
                   └─ UI-Q04 ────────────┼─ UI-Q05 ── UI-Q06 (run: layout and checks, no review)
                                         │                │ the founder looks
                      UI-Q07 ── UI-Q08 ──┴─ UI-Q09 ───────┴─ UI-Q10 (run: with the review) ── UI-T10
```

UI-Q07 and UI-Q08 can start with UI-Q02. UI-Q09 and UI-Q10 wait for the founder's view of UI-Q06 (Q3).

- [ ] **UI-Q00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's answers to Q1 to Q8.
  - Accept: the v0 spec and the brand tools spec hold the delta with the answers; UI-T10 names UI-Q10 as a
    dependency; UI-D10 is ticked as "reached the UI gate, design not reviewable" with a link here; B-236 is closed; a
    backlog item records the designer seeing its own page (Q5).
  - Test: the repository's pre-commit passes on the changed files (documents only).
- [ ] **UI-Q01 Measure the baseline.** Layer `ouroboric` (script). Size M. Depends on: UI-Q00.
  - Accept: a script draws the prototypes of a kept `ui-design.json` at 390 and 1280 pixels and prints, for each
    screen, the values the rendered rules measure (side padding, shortest distance between pressable elements,
    longest line, blocks that touch, words). Run on the design of run `20261207-000919-168588`; the table is kept in
    the run's folder, not in a repository.
  - Test: the script's test, on a two-screen fixture of "Example Studio" with one known fault for each rule.
- [ ] **UI-Q02 Layout classes in the reference stylesheet.** Layer `asgard`. Size M. Depends on: UI-Q00.
  - Accept: `ds-page`, `ds-stack`, `ds-row`, `ds-grid` and the content rhythm, made of the spacing tokens only; the
    reference page uses them in place of its private rules; the design input lists them and the `data-gap` steps.
  - Test: the brand tools' test that the generated stylesheet holds the four classes and names no colour, face or
    text size in them; the page check passes on the reference page.
- [ ] **UI-Q03 The design input and the prototype check know the layout.** Layer `gungnir`. Size M. Depends on:
  UI-Q02.
  - Accept: the design input's type holds the layout classes; a design input without them is refused with the
    reason; `CheckPrototype` accepts them and `data-gap`, and refuses a prototype outside `ds-page`.
  - Test: `schema/ui_prototype_test.go`, `TestAPrototypeSitsInThePageFrame`;
    `TestADesignInputWithoutLayoutIsRefused`.
- [ ] **UI-Q04 The static rules and the numbers.** Layer `gungnir`, then `gleipnir` (the vocabulary file). Size M.
  Depends on: UI-Q01, UI-Q03.
  - Accept: the word budgets, one filled button in a section, and a link beside a button inside a row or a stack,
    with the numbers UI-Q01 supports; each reason names the element; `check` in the session reports the same.
  - Test: `TestThePrototypeKeepsToItsWordBudget`, `TestOneFilledButtonInASection`; gleipnir's parity test on new
    fixtures.
- [ ] **UI-Q05 The rendered check, the layout in the realm, and the prompt.** Layers `odin`, `midgard-react`,
  `voluspa`. Size M each, one pull request each. Depends on: UI-Q03, UI-Q04.
  - Accept (`odin`): after the structure check of a screen, Odin draws its prototypes in the sandbox and applies
    the rendered rules; a refusal re-asks that screen with the reasons, as one attempt; the pictures are kept.
  - Accept (`midgard-react`): the template offers the four layout classes from the same tokens.
  - Accept (`voluspa`): `ui-screen.md` names the layout classes and holds the design rules, within the prompt limit;
    the test that the prompt's vocabulary is Gungnir's still passes.
  - Test: `internal/engine/fanout_render_test.go`, `TestAScreenThatTouchesTheWindowIsAskedAgain`; the template's
    fidelity check; `prompts_test.go`.
- [ ] **UI-Q06 Paid dry run: layout and measured checks, no review.** Depends on: UI-Q05; the founder's yes and cap.
  - Accept: the run reaches the UI gate; the baseline table of UI-Q01 is made again for it; the founder looks at
    the export and says whether the review (UI-Q07 to UI-Q10) is still needed.
- [ ] **UI-Q07 The brief and the review contract.** Layer `gungnir`. Size M. Depends on: UI-Q00.
  - Accept: `ygg.ui-outline/v1` holds the brief of each screen and its check; `ygg.ui-review/v1` has a type, a JSON
    Schema and a `Check` (a hold has a finding, a pass has none); the fanout takes `reviews` and a review node in its
    body; the role `design-reviewer` is known.
  - Test: `schema/ui_review_test.go`, `TestAHoldNamesWhatIsSeen`; `schema/graph_test.go`,
    `TestAFanoutMayReviewEachScreen`.
- [ ] **UI-Q08 The brief is shown and published.** Layer `odin`. Size S. Depends on: UI-Q07.
  - Accept: `ui.md`, `ui.json`, the gate file and the review page show each screen's brief; the join copies it from
    the outline.
  - Test: `internal/engine/uijoin_publish_test.go`, `TestTheBriefIsPublishedWithItsScreen`.
- [ ] **UI-Q09 The review in the fanout, and its prompt.** Layers `odin`, `voluspa`, `gleipnir`. Size M each. Depends
  on: UI-Q05, UI-Q07; the founder's view of UI-Q06.
  - Accept (`odin`): a screen that passed the measured check is reviewed with its pictures; a hold re-asks the
    screen with the findings and the keep list; at most `reviews` reviews; open findings are kept and shown at the
    UI gate; a failed review session keeps the screen with a warning.
  - Accept (`voluspa`): `ui-review.md`, with the rules of the delta; the software graph has the review node.
  - Accept (`gleipnir`): `submit` and `check` know `ygg.ui-review/v1`; the Tracker sees its acceptance.
  - Test: `internal/engine/fanout_review_test.go`, `TestAHeldScreenIsAskedAgainWithTheFindings`,
    `TestAScreenStillHeldGoesToTheGateWithItsFindings`; gleipnir's `TestTrackerSeesTheAcceptanceOfEveryContract`.
- [ ] **UI-Q10 Paid dry run: with the review.** Depends on: UI-Q09; the founder's yes and cap.
  - Accept: the run reaches the UI gate; the result records each screen's reviews, holds and cost; the founder says
    the screens are worth reviewing one by one. UI-T10 follows.
