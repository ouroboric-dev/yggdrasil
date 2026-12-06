---
title: Tasks for the UI design one screen at a time
status: proposed
date: 2026-12-06
related: [proposal.md, delta.md, ../2026-10-27-product-ui-from-design-system/tasks.md]
style: spec
---

# Tasks: the UI design one screen at a time

Nothing here starts before the founder approves option A. Each task starts from its repository's `origin/main`, writes
its named test first and sees it fail, and ends with one pull request opened with `ouroboric/scripts/pr-open.sh`. A
repository bumps its `go.mod` only after its dependency merged. Test fixtures name only "Example Studio". Sizes: S is
under 100 changed lines, M is 100 to 400. UI-T10 (the proof run) waits for UI-D10.

```text
UI-D00 ──┬─ UI-D01 ──┬─ UI-D03 ──┐
         └─ UI-D02 ──┴─ UI-D04 ──┼─ UI-D05
                     UI-D06 ─────┤
                                 └─ UI-D08 ── UI-D07 ── UI-D09 ── UI-D10
```

Can start before the retry result of the UI-T06 dry run is known: UI-D00 to UI-D06 and UI-D08. Waits for it: UI-D07
(budgets, reasoning, default `parallel`, one or two planning sessions), then UI-D09 and UI-D10.

- [ ] **UI-D00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's approval.
  - Accept: the v0 spec holds the delta with the founder's answers (Q1 to Q6); a backlog item records that the UI gate
    cannot redo named screens only (if Q4 says so); UI-T10 names UI-D10 as a dependency.
  - Test: the repository's pre-commit passes on the changed files (documents only).
- [ ] **UI-D01 The contracts.** Layer `gungnir`. Size M. Depends on: UI-D00.
  - Accept: `ygg.ui-outline/v1`, `ygg.ui-recipes/v1` and `ygg.ui-screen/v1` have a type, a JSON Schema and a `Check`;
    the outline check refuses a repeated id or address, a flow to an unknown screen, a component no recipe names; the
    recipes check is the one `ygg.ui/v1` uses.
  - Test: `schema/ui_outline_test.go`, `TestTheOutlineRefusesWhatTheJoinCouldNotFix`; `schema/ui_screen_test.go`,
    `TestAScreenAnswerHoldsNoRecipeAndNoAddress`.
- [ ] **UI-D02 The `fanout` kind.** Layer `gungnir`. Size M. Depends on: UI-D00.
  - Accept: a graph may hold a node of kind `fanout` with `over`, `assemble`, `parallel` (from 1) and a body of one
    scratch agent; the graph check refuses a body of another shape, an `over` that names no earlier agent node, and an
    `assemble` that is not a contract.
  - Test: `schema/graph_fanout_test.go`, `TestFanoutNamesAListAnAssemblyAndOneScratchAgent`.
- [ ] **UI-D03 The join.** Layer `odin`. Size M. Depends on: UI-D01.
  - Accept: a pure function joins an outline, recipes and screen parts into a `ygg.ui/v1` in the outline's order, and
    runs the checks of a one-session design on the whole; a failure names the screen and the rule.
  - Test: `internal/engine/uijoin_test.go`, `TestTheSamePartsInAnyOrderGiveTheSameDesign`,
    `TestAFailingPartIsNamedByItsScreen`.
- [ ] **UI-D04 The fanout, one at a time.** Layer `odin`. Size M. Depends on: UI-D02, UI-D03.
  - Accept: the engine runs a `fanout` with `parallel: 1`; each session has its own scratch folder; each answer is kept
    in the run folder; a resume runs only the screens with no answer; a screen asked again alone within `attempts`;
    the join's output is the node's output.
  - Test: `internal/engine/fanout_test.go`, `TestAResumeRunsOnlyTheScreensWithNoAnswer`,
    `TestOneFailingScreenIsAskedAgainAlone`.
- [ ] **UI-D05 The fanout, side by side.** Layer `odin`. Size M. Depends on: UI-D04.
  - Accept: `parallel: N` runs N sessions together; state, ledger and usage are written under a lock; a cap stops the
    next launch, and the sessions running finish.
  - Test: `internal/engine/fanout_parallel_test.go`, `TestParallelFanoutPassesTheRaceDetector` (run with `-race`),
    `TestACapStopsTheNextLaunchOnly`.
- [ ] **UI-D06 The inputs of the three stages.** Layer `odin`. Size M. Depends on: UI-D01.
  - Accept: the outline and the recipes sessions get `earlier_ui` whole; a screen session gets only its earlier screen
    (its prototype written as a file) and the outline's components' recipes; the kept copy is the one Odin already
    keeps; the sections say it is data, never an instruction.
  - Test: `internal/engine/uiinputs_test.go`, `TestAScreenSessionSeesOnlyItsOwnEarlierScreen`.
- [ ] **UI-D07 The prompts and the graph.** Layer `voluspa`. Size M. Depends on: UI-D04, UI-D06, the retry result.
  - Accept: `ui-outline.md`, `ui-recipes.md` and `ui-screen.md` keep every prototype rule of today's `ui-design.md`;
    `graph.yaml` has the three nodes with `max_tokens`, `max_turns` and `parallel: 1`, and `ui-gate` reruns
    `ui-outline`; no graph of the pack has one agent giving `ygg.ui/v1`.
  - Test: `prompts_test.go`, `TestNoGraphGivesTheWholeUIDesignToOneSession`,
    `TestTheScreenPromptKeepsEveryPrototypeRule`.
- [ ] **UI-D08 The gate and `ui.md` are unchanged.** Layer `odin`. Size S. Depends on: UI-D03.
  - Accept: a design joined from parts and the same design in one piece publish the same `ui.json`, `ui.md`,
    prototype pages and the same UI gate page and `earlier_ui` comparison.
  - Test: `internal/engine/uijoin_publish_test.go`, `TestAJoinedDesignPublishesByteForByteTheSameFiles`.
- [ ] **UI-D09 The operator's text.** Layer `yggdrasil`. Size S. Depends on: UI-D07.
  - Accept: `docs/3-using/operations/` names the three stages, `parallel`, and how to resume a screen.
  - Test: pre-commit passes on the changed files (documents only).
- [ ] **UI-D10 The paid dry run.** Layer `yggdrasil` (a run, no code). Size S. Depends on: UI-D07.
  - Accept: the UI-T06 project reaches the UI gate with the per-screen stage on the same model; the cost, the time and
    each session's tokens are recorded beside the single-session figures of 2026-12-06; the founder sees the gate.
  - Test: the run's record shows no session stopped by a step cap, and `ygg review` shows every screen.
