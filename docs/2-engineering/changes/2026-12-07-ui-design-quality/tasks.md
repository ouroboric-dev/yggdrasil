---
title: Tasks for the UI design laid out, measured and reviewed
status: accepted
date: 2026-12-07
related: [proposal.md, delta.md, ../2026-12-06-ui-design-per-screen/tasks.md]
style: spec
---

# Tasks: the UI design laid out, measured and reviewed

The founder accepted the change on 2026-12-07. Each task starts from its repository's `origin/main`, writes its named
test first and sees it fail, and ends with one pull request opened with `ouroboric/scripts/pr-open.sh`. A repository
bumps its `go.mod` only after its dependency merged. Test fixtures name only "Example Studio". Sizes: S is under 100
changed lines, M is 100 to 400. A paid run starts only with the founder's yes and a stated cap.

```text
UI-Q00 ─┬─ UI-Q01 ────────────────────┐
        ├─ UI-Q02 ── UI-Q03 ──────────┼─ UI-Q04 ─┐
        ├─ UI-Q05 ── UI-Q06 ──────────┴──────────┼─ UI-Q07 ── UI-Q08 (run: no review)
        └─ UI-Q09 ───────────────────────────────┴─ UI-Q10 ── UI-Q11 (run: with the review) ── UI-T10
```

Can start at once: UI-Q01, UI-Q02, UI-Q05 and UI-Q09. UI-Q10 also waits for the founder's view of UI-Q08 (Q3).

- [x] **UI-Q00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's acceptance (given 2026-12-07).
  - Accept: the v0 spec and the brand tools spec hold the delta; UI-T10 names UI-Q11 as a dependency; UI-D10 is
    ticked as "reached the UI gate; the design was not worth a review" with a link here; B-236 is closed; backlog
    items record the designer seeing its own page (Q5) and the checkbox drawn as a text field.
  - Test: the repository's pre-commit passes on the changed files (documents only).
  - Done: [yggdrasil#168](https://github.com/ouroboric-dev/yggdrasil/pull/168): the delta is in the v0 spec (§4.2,
    §5, §7.1, §9.4 and the decisions table) and in the brand tools spec (§5.5, §5.8 and §9). UI-T10 names UI-Q11, and
    UI-D10 is ticked. B-235 and B-236 are in Done, and B-237 (Q5) and B-238 (the checkbox) are new. UI-T06 stays
    open: the run published no `ui.md`.
- [x] **UI-Q01 The measuring script.** Layer `ouroboric` (script). Size M. Depends on: UI-Q00.
  - Accept: a script draws the prototype pages of a `ygg review --export` file at 390 and 1280 pixels, in light mode
    and in dark mode, and prints for each page the findings of the rendered and static rules of the delta, each fault
    once. The trial's scripts are its start. Its thresholds are arguments with the delta's guesses as defaults.
  - Test: the script's test, on a two-screen export of "Example Studio" with one known fault for each rule.
- [x] **UI-Q02 Layout classes in the reference stylesheet.** Layer `asgard`. Size M. Depends on: UI-Q00.
  - Accept: `ds-page` (and its narrow width), `ds-stack`, `ds-row`, `ds-grid` and the content rhythm, made of the
    spacing tokens only; the reference page uses them in place of its private rules; the stylesheet holds one
    `data-gap` rule for each step of the company's spacing scale; a checkbox or radio button in a field keeps its
    size. The logo and mark files keep their fixed names, which are the list (decided while building it).
  - Test: the brand tools' test that the generated stylesheet holds the four classes and names no colour, face or
    text size in them; the page check passes on the reference page; a test of the checkbox in a field.
- [x] **UI-Q03 The design input and the prototype check know the layout.** Layer `gungnir`. Size M. Depends on:
  UI-Q02.
  - Accept: the design input's reading holds the layout classes and the `data-gap` steps, read from the
    stylesheet, and pairs each logo and mark file with its `-dark` file; a design input whose stylesheet has no
    `ds-page` is refused with the reason; `CheckPrototype` accepts the classes and `data-gap`, refuses a prototype
    that is not one `main` with one `ds-page`, and refuses a logo named by its dark file.
  - Test: `schema/ui_prototype_test.go`, `TestAPrototypeIsOneMainInThePageFrame`,
    `TestALogoIsNamedByItsLightFile`; `TestADesignInputWithoutLayoutIsRefused`.
- [x] **UI-Q04 The static rules and the numbers.** Layer `gungnir`, then `gleipnir` (the vocabulary file). Size M.
  Depends on: UI-Q01, UI-Q03.
  - Accept: the word budgets, one filled button in a section, and a link beside a button inside a row or a stack,
    with the numbers UI-Q01 supports; each reason names the element; `check` in the session reports the same.
  - Test: `TestThePrototypeKeepsToItsWordBudget`, `TestOneFilledButtonInASection`; gleipnir's parity test on new
    fixtures.
- [x] **UI-Q05 The outline holds the brief, the shells and the kinds of state.** Layer `gungnir`. Size M. Depends
  on: UI-Q00.
  - Accept: `ygg.ui-outline/v1` holds each screen's brief and the name of its shell, `shells` as prototype markup,
    and each state's `kind`; its check refuses a missing `first_read`, an unknown `density`, an unknown shell, a shell
    the prototype check refuses, a third failure state and a fifth state of the other kinds; `ygg.ui/v1` carries the
    brief, the shells and the kinds.
  - Test: `schema/ui_outline_test.go`, `TestAScreenNamesItsBriefAndItsShell`, `TestAShellIsPrototypeMarkup`,
    `TestOnlyFailureStatesNeedARequirement`.
- [x] **UI-Q06 Odin writes the shell and the logo, and shows the brief.** Layers `gleipnir`, then `odin`. Size M
  each, one pull request each. Depends on: UI-Q05.
  - Accept (`gleipnir`): `submit` and `check` know the outline's new shape and rules (the brief, the shells as
    markup with base components only, the kinds of state) and the new fields of `ygg.ui/v1`; the parity fixtures of
    the outline have the new shape.
  - Accept (`odin`): the join copies the brief, the shell names and the kinds from the outline; every page is written with
    its shell around `main`, the link to the screen itself marked; a logo shows the file of the mode; `ui.md`,
    `ui.json`, the gate file and the review page show the brief and each state's kind; the plan, the readiness check
    and the capture rung read only the states of kind `failure`; a shell is checked with the classes of the design
    input before any screen starts; the gate file, `ui.md` and the review page print a `requirement` only for a
    failure state.
  - Test: gleipnir's `TestSubmitAgreesWithGungnir` on the new fixtures; `internal/uipage/uipage_test.go`, `TestEveryPageOfAShellHasTheSameNavigation`,
    `TestTheLogoIsTheOneOfTheMode`; `internal/engine/uijoin_publish_test.go`, `TestTheBriefIsPublishedWithItsScreen`;
    `TestThePlanReadsOnlyFailureStates`.
- [x] **UI-Q07 The rendered check, the layout in the realm, and the prompts.** Layers `odin`, `midgard-react`,
  `voluspa`. Size M each, one pull request each. Depends on: UI-Q03, UI-Q04, UI-Q06.
  - Accept (`odin`): after the structure check of a screen, Odin draws its prototypes in the sandbox and applies
    the rendered rules; a refusal re-asks that screen with the reasons, as one attempt; a screen that still fails
    on its last attempt is kept with its open findings; each shell is drawn alone first, and its fault goes back to
    the outline; a shell still faulty on the outline's second answer is kept with its open findings; the pictures
    are kept, the dark one too.
  - The `odin` part is several pull requests, not one of size M: the structure check for each screen as it answers;
    the rules package; the sandbox of the drawing and the kept pictures; the check in the fanout; the shells.
    Before them, `gungnir` declares `leaf.renders`, `render: skip` and the numbers, and `midgard-react` adds the
    command that draws.
  - Accept (`midgard-react`): the template offers the four layout classes from the same tokens, and a logo that
    shows the file of the mode.
  - Accept (`voluspa`): `ui-outline.md` asks for the brief, the shells and the kinds of state; `ui-screen.md` names
    the layout classes, holds the design rules, asks for one `main` and one moment, and no longer asks for a section
    below; both within the prompt limit; the test that the prompt's vocabulary is Gungnir's still passes.
  - Test: `internal/engine/fanout_render_test.go`, `TestAScreenThatTouchesTheWindowIsAskedAgain`; the template's
    fidelity check; `prompts_test.go`.
- [x] **UI-Q08 Paid dry run: layout, shell and measured checks, no review.** Depends on: UI-Q07; the founder's yes
  and cap.
  - Accept: the run reaches the UI gate; the script of UI-Q01 is run on its export; the founder looks at the
    export.
  - Done: run `20261207-233144-8fdffa` on 2026-12-08, with the founder's yes and a cap of $3.00. It reached the UI
    gate for $2.17 in 59 minutes: the two shells and all 9 screens passed the measured check, 5 screens on their
    first answer and 4 after being asked again, none kept with open findings. The script of UI-Q01 found nothing in
    the export's 26 pages, once its own fault was repaired
    ([ouroboric#100](https://github.com/ouroboric-dev/ouroboric/pull/100)). The founder looked at the export and
    approved the design as it is: "All the pages are looking great this time". The backlog holds what the run and
    its retro showed (B-241, B-244 to B-253).
  - The founder's decision after it (2026-12-08): this run goes on from its UI gate to the build, with the approved
    design, before UI-Q10 and UI-Q11. The review stage is built after that build; UI-Q10 no longer waits for a view
    of UI-Q08.
- [x] **UI-Q09 The review contract.** Layer `gungnir`. Size M. Depends on: UI-Q00.
  - Accept: `ygg.ui-review/v1` has a type, a JSON Schema and a `Check` (a hold has a finding, a pass has none, at
    most 6 findings, known widths and mode); the fanout takes `reviews` and a review node in its body; the role
    `design-reviewer` is known.
  - Test: `schema/ui_review_test.go`, `TestAHoldNamesWhatIsSeen`; `schema/graph_test.go`,
    `TestAFanoutMayReviewEachScreen`.
  - Done: [gungnir#49](https://github.com/ouroboric-dev/gungnir/pull/49). Two facts it decided, which the delta and
    the spec now say: `notes` is the list of sentences that every agent output has, and the contract has the shared
    `blocked` too; the fanout's field is `reviews` (0 to 5, default 2 when the body has a review node), and `reviews`
    above 0 with no review node is refused.
- [ ] **UI-Q10 The review in the fanout, and its prompt.** Layers `odin`, `voluspa`, `gleipnir`. Size M each. Depends
  on: UI-Q07, UI-Q09; the founder's view of UI-Q08.
  - Accept (`odin`): a screen that passed the measured check is reviewed with its pictures; a hold re-asks the
    screen with the findings and the keep list; at most `reviews` reviews; open findings are kept and shown at the
    UI gate; a failed review session keeps the screen with a warning.
  - Accept (`voluspa`): `ui-review.md`, with the rules of the delta; the software graph has the review node.
  - Accept (`gleipnir`): `submit` and `check` know `ygg.ui-review/v1`; the Tracker sees its acceptance.
  - Test: `internal/engine/fanout_review_test.go`, `TestAHeldScreenIsAskedAgainWithTheFindings`,
    `TestAScreenStillHeldGoesToTheGateWithItsFindings`; gleipnir's `TestTrackerSeesTheAcceptanceOfEveryContract`.
- [ ] **UI-Q11 Paid dry run: with the review.** Depends on: UI-Q10; the founder's yes and cap.
  - Accept: the run reaches the UI gate; the result records each screen's reviews, holds, passes and cost; the
    founder says the screens are worth reviewing one by one. UI-T10 follows.
