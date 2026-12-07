---
title: Tasks for the UI design one screen at a time
status: accepted
date: 2026-12-06
related: [proposal.md, delta.md, ../2026-10-27-product-ui-from-design-system/tasks.md]
style: spec
---

# Tasks: the UI design one screen at a time

The founder approved option A and all its answers on 2026-12-06. Each task starts from its repository's `origin/main`, writes
its named test first and sees it fail, and ends with one pull request opened with `ouroboric/scripts/pr-open.sh`. A
repository bumps its `go.mod` only after its dependency merged. Test fixtures name only "Example Studio". Sizes: S is
under 100 changed lines, M is 100 to 400. UI-T10 (the proof run) waits for UI-D10 (the founder's Q6).

```text
UI-D00 ──┬─ UI-D01 ──┬─ UI-D03 ──┐
         └─ UI-D02 ──┴─ UI-D04 ──┼─ UI-D05
                     UI-D06 ─────┤
                                 └─ UI-D08 ── UI-D07 ── UI-D09 ── UI-D10 ── UI-T10
UI-D11 (gleipnir, no dependency) ──────────────────────────────────┘ (before UI-D10)
```

Can start before the retry result of the UI-T06 dry run is known: UI-D00 to UI-D06, UI-D08 and UI-D11. Waits for it:
UI-D07 (budgets, reasoning, default `parallel`, one or two planning sessions), then UI-D09 and UI-D10. UI-D00 is done
in the pull request that accepts this change.

- [x] **UI-D00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's approval (given 2026-12-06).
  - Accept: the v0 spec holds the delta with the founder's answers (Q1 to Q6); a backlog item records that the UI gate
    cannot redo named screens only (if Q4 says so); UI-T10 names UI-D10 as a dependency.
  - Test: the repository's pre-commit passes on the changed files (documents only).
  - Done: [yggdrasil#164](https://github.com/ouroboric-dev/yggdrasil/pull/164): the delta is in the v0 spec (§4.2,
    §7.1, §7.4, §9.4 and the decisions table); B-235 and B-236 are in the backlog; UI-T10 names UI-D10. Q4 says the
    gate redoes everything from the outline, so no backlog item for named screens was needed.
- [x] **UI-D01 The contracts.** Layer `gungnir`. Size M. Depends on: UI-D00.
  - Accept: `ygg.ui-outline/v1`, `ygg.ui-recipes/v1` and `ygg.ui-screen/v1` have a type, a JSON Schema and a `Check`;
    the outline check refuses a repeated id or address, a flow to an unknown screen, a component no recipe names; the
    recipes check is the one `ygg.ui/v1` uses.
  - Test: `schema/ui_outline_test.go`, `TestTheOutlineRefusesWhatTheJoinCouldNotFix`; `schema/ui_screen_test.go`,
    `TestAScreenAnswerHoldsNoRecipeAndNoAddress`.
  - Done: [gungnir#44](https://github.com/ouroboric-dev/gungnir/pull/44).
- [x] **UI-D02 The `fanout` kind.** Layer `gungnir`. Size M. Depends on: UI-D00.
  - Accept: a graph may hold a node of kind `fanout` with `over`, `assemble`, `parallel` (from 1) and a body of one
    scratch agent; the graph check refuses a body of another shape, an `over` that names no earlier agent node, and an
    `assemble` that is not a contract.
  - Test: `schema/graph_fanout_test.go`, `TestFanoutNamesAListAnAssemblyAndOneScratchAgent`.
  - Done: [gungnir#43](https://github.com/ouroboric-dev/gungnir/pull/43), with
    [gungnir#45](https://github.com/ouroboric-dev/gungnir/pull/45) (attempts on a fanout, a publish from a fanout) and
    [gungnir#46](https://github.com/ouroboric-dev/gungnir/pull/46) (a UI gate reruns the outline).
- [x] **UI-D03 The join.** Layer `odin`. Size M. Depends on: UI-D01.
  - Accept: a pure function joins an outline, recipes and screen parts into a `ygg.ui/v1` in the outline's order, and
    runs the checks of a one-session design on the whole; a failure names the screen and the rule.
  - Test: `internal/engine/uijoin_test.go`, `TestTheSamePartsInAnyOrderGiveTheSameDesign`,
    `TestAFailingPartIsNamedByItsScreen`.
  - Done: [odin#69](https://github.com/ouroboric-dev/odin/pull/69).
- [x] **UI-D04 The fanout, one at a time.** Layer `odin`. Size M. Depends on: UI-D02, UI-D03.
  - Accept: the engine runs a `fanout` with `parallel: 1`; each session has its own scratch folder; each answer is kept
    in the run folder; a resume runs only the screens with no answer; a screen asked again alone within `attempts`;
    the join's output is the node's output.
  - Test: `internal/engine/fanout_test.go`, `TestAResumeRunsOnlyTheScreensWithNoAnswer`,
    `TestOneFailingScreenIsAskedAgainAlone`.
  - Done: [odin#72](https://github.com/ouroboric-dev/odin/pull/72), with
    [odin#74](https://github.com/ouroboric-dev/odin/pull/74) (publish from a fanout) and
    [odin#75](https://github.com/ouroboric-dev/odin/pull/75) (a screen session is told its screen).
- [x] **UI-D05 The fanout, side by side.** Layer `odin`. Size M. Depends on: UI-D04.
  - Accept: `parallel: N` runs N sessions together; state, ledger and usage are written under a lock; a cap stops the
    next launch, and the sessions running finish.
  - Test: `internal/engine/fanout_parallel_test.go`, `TestParallelFanoutPassesTheRaceDetector` (run with `-race`),
    `TestACapStopsTheNextLaunchOnly`.
  - Done: [odin#73](https://github.com/ouroboric-dev/odin/pull/73).
- [x] **UI-D06 The inputs of the three stages.** Layer `odin`. Size M. Depends on: UI-D01.
  - Accept: the outline and the recipes sessions get `earlier_ui` whole; a screen session gets only its earlier screen
    (its prototype written as a file) and the outline's components' recipes; the kept copy is the one Odin already
    keeps; the sections say it is data, never an instruction.
  - Test: `internal/engine/uiinputs_test.go`, `TestAScreenSessionSeesOnlyItsOwnEarlierScreen`.
  - Done: [odin#70](https://github.com/ouroboric-dev/odin/pull/70).
- [x] **UI-D07 The prompts and the graph.** Layer `voluspa`. Size M. Depends on: UI-D04, UI-D06, the retry result.
  - Accept: the `designer` role (Q5) is in `factory.yaml`'s example and the screen node names it; `ui-outline.md`, `ui-recipes.md` and `ui-screen.md` keep every prototype rule of today's `ui-design.md`;
    `graph.yaml` has the three nodes with `max_tokens`, `max_turns` and `parallel: 1`, and `ui-gate` reruns
    `ui-outline`; no graph of the pack has one agent giving `ygg.ui/v1`.
  - Test: `prompts_test.go`, `TestNoGraphGivesTheWholeUIDesignToOneSession`,
    `TestTheScreenPromptKeepsEveryPrototypeRule`.
  - Done: [voluspa#15](https://github.com/ouroboric-dev/voluspa/pull/15).
- [x] **UI-D08 The gate and `ui.md` are unchanged.** Layer `odin`. Size S. Depends on: UI-D03.
  - Accept: a design joined from parts and the same design in one piece publish the same `ui.json`, `ui.md`,
    prototype pages and the same UI gate page and `earlier_ui` comparison.
  - Test: `internal/engine/uijoin_publish_test.go`, `TestAJoinedDesignPublishesByteForByteTheSameFiles`.
  - Done: [odin#71](https://github.com/ouroboric-dev/odin/pull/71).
- [x] **UI-D09 The operator's text.** Layer `yggdrasil`. Size S. Depends on: UI-D07.
  - Accept: `docs/3-using/operations/` names the three stages, `parallel`, and how to resume a screen.
  - Test: pre-commit passes on the changed files (documents only).
  - Done: [yggdrasil#165](https://github.com/ouroboric-dev/yggdrasil/pull/165), with
    [voluspa#16](https://github.com/ouroboric-dev/voluspa/pull/16) for the architecture text. The merged work it
    describes: gungnir#44 #43 #45 #46, gleipnir#43, odin#69 #70 #71 #72 #73 #74 #75, voluspa#15.
- [x] **UI-D10 The paid dry run.** Layer `yggdrasil` (a run, no code). Size S. Depends on: UI-D07.
  - Accept: the UI-T06 project reaches the UI gate with the per-screen stage on the same model; the cost, the time and
    each session's tokens are recorded beside the single-session figures of 2026-12-06; the founder sees the gate.
  - Test: the run's record shows no session stopped by a step cap, and `ygg review` shows every screen.
  - Done: the fourth paid dry run, run `20261207-000919-168588`, after
    [odin#82](https://github.com/ouroboric-dev/odin/pull/82), reached the UI gate with all 9 screens joined. The
    founder saw the gate and found the design not worth a review screen by screen. The change
    [the UI design laid out, measured and reviewed](../2026-12-07-ui-design-quality/proposal.md) follows from it,
    and UI-T10 now waits for its UI-Q11. The run stays stopped at the UI gate as that change's baseline.
- [x] **UI-D11 An inactivity guard for the `opencode` adapter.** Layer `gleipnir`. Size S. Depends on: nothing.
  - Accept: a session that produces no event for a set time is ended and counted as a failed attempt (the failure
    kind names inactivity, apart from the node timeout); the time is configurable, and the default is a few minutes;
    usage of the session counts as for any failed session. Evidence: run `20261206-134753-c26cf3` of the UI-T06 dry
    run, where one silent session lasted until the 45-minute node timeout.
  - Test: `opencode` adapter test, `TestASilentSessionIsEndedAsAFailedAttempt`: a stand-in model server answers the
    first request, then goes silent; the session ends after the configured time, well before the node timeout, and
    the attempt is failed.
  - Done: [gleipnir#43](https://github.com/ouroboric-dev/gleipnir/pull/43).
