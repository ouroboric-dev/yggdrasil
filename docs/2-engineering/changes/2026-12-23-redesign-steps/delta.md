---
title: "Redesign steps: spec, conformance and plan for a rebuild of an existing product delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in jormungandr steps/redesign-spec/step.yaml (new)
  - Will read: The folder `steps/redesign-spec` holds `step.yaml` and a non-empty `prompt.md`. `step.yaml` parses with `schema.ParseStep` as a step with name `redesign-spec`, version `1.0.0`, role `planner`, prompt `prompt.md`, `scratch: true`, output `ygg.spec/v1`, and input exactly `[proposal, project, realm_rules, decisions, rejection, refusal, date, resources]`, in that order. It has no input `brief` and no input `design`.
- **R2** (added), in jormungandr steps/redesign-conformance/step.yaml (new)
  - Will read: The folder `steps/redesign-conformance` holds `step.yaml` and a non-empty `prompt.md`. `step.yaml` parses as a step with name `redesign-conformance`, version `1.0.0`, role `reviewer`, prompt `prompt.md`, `scratch: true`, output `ygg.conformance/v1`, and input exactly `[spec, proposal, project, decisions, resources]`, in that order. It has no input `design` and no input `realm_rules`.
- **R3** (added), in jormungandr steps/redesign-plan/step.yaml (new)
  - Will read: The folder `steps/redesign-plan` holds `step.yaml` and a non-empty `prompt.md`. `step.yaml` parses as a step with name `redesign-plan`, version `1.0.0`, role `planner`, prompt `prompt.md`, `scratch: true`, output `ygg.plan/v1`, and input exactly `[spec, proposal, project, decisions, ui-design, realm_rules, rejection, refusal, date, resources]`, in that order. It has no input `design`.
- **R4** (added), in jormungandr steps/redesign-*/step.yaml params (new)
  - Will read: Each of the three new `step.yaml` files declares two parameters. `turns`: kind `count`, min 1, max 200, sets `max_turns`. `timeout`: kind `duration`, sets `timeout`. The defaults are: `redesign-spec` turns 80 and timeout `60m`; `redesign-conformance` turns 30 and timeout `30m`; `redesign-plan` turns 60 and timeout `45m`. A new test reads each `step.yaml` and fails when a default, min, max or `sets` differs from these values.
- **R5** (added), in jormungandr steps/redesign-spec/prompt.md (new)
  - Will read: The `redesign-spec` prompt tells the agent that it reads the approved proposal and a copy of the project in `project/`, says "It is a copy" and "what you write there is thrown away", and asks for a complete spec (`ygg.spec/v1`) of the product as it will be, with its leaves file. The prompt names neither `inputs/project` nor `ui-design`. A test finds these phrases and fails on either name.
- **R6** (added), in jormungandr steps/redesign-spec/prompt.md (new)
  - Will read: The `redesign-spec` prompt asks the spec to state the data model, the routes and the client calls that stay, as they are in the code of the project copy. It asks the spec to list every screen the product has today, each marked redesigned or removed, with what it shows, what a user does on it and which calls it makes. It says that no screen is marked unchanged. A test finds "every screen", "redesigned", "removed" and "unchanged" in the prompt.
- **R7** (added), in jormungandr steps/redesign-spec/prompt.md (new)
  - Will read: The `redesign-spec` prompt asks the leaves file to name each existing leaf at its own path, realm and realm version, as the project's `umbrella.yaml` records them. A test finds "`umbrella.yaml`", "path", "realm" and "version" in the prompt.
- **R8** (added), in jormungandr steps/redesign-conformance/prompt.md (new)
  - Will read: The `redesign-conformance` prompt tells the reviewer to check the spec against the approved proposal, not against a design. It says that a statement of what the project already does is not a deviation, and that the reviewer checks such a statement against the copy of the project in `project/`. A statement that the copy does not bear out is a finding. A test finds "not a deviation" and "`project/`" in the prompt.
- **R9** (added), in jormungandr steps/redesign-plan/prompt.md and redesign_plan_test.go (new)
  - Will read: `steps/redesign-plan/prompt.md` is a copy of `steps/plan/prompt.md` that differs only in marked sections. Each section opens with `<!-- redesign-plan: <name> -->` and closes with `<!-- redesign-plan end -->`. A new test file `redesign_plan_test.go` holds the list of sections, each with the sha256 of the text of plan's prompt that it stands in place of, and calls `copyDrift` as `change_plan_test.go` does. The test fails when either prompt changes outside the sections, when plan's text under a section changes, or when an end marker is lost. A second test proves that the drift test finds each of these edits, as `TestTheChangePlanDriftTestFailsOnDrift` does.
- **R10** (added), in jormungandr steps/redesign-plan/step.yaml (new)
  - Will read: `steps/redesign-plan/step.yaml` starts with a comment header. The header names `steps/plan`, the Jormungandr commit (40 hex digits) it was copied at, the change `2026-12-23-redesign-steps` and `redesign_plan_test.go`. A test, like `TestChangePlansManifestIsACopyOfPlans`, fails when the manifest differs from plan's in anything other than its header, its name, its input and its `turns` and `timeout` defaults.
- **R11** (added), in jormungandr steps/redesign-plan/prompt.md (new)
  - Will read: The marked sections of the `redesign-plan` prompt tell the planner that it reads the spec, the proposal, a copy of the project in `project/` ("It is a copy", "what you write there is thrown away") and the approved UI design (`ui-design`). They tell it to plan tasks that change the existing code, where each task's `text` names the files and functions it changes. They tell it to put the shared shell and shared components first, and to change an old test or scenario of a screen in the same task that replaces that screen. A test finds "`project/`", "shell", "first" and "old test" in the prompt.
- **R12** (added), in jormungandr steps/redesign-*/prompt.md (new)
  - Will read: Each of the three new prompts says that where a leaf's own `AGENTS.md` in the project copy differs from the realm's rules, the agent follows the leaf's `AGENTS.md`. A test finds "`AGENTS.md`" and "differs" in each of the three prompts.
- **R13** (added), in jormungandr parts_test.go (step lists)
  - Will read: `parts_test.go` gains a list of its own, `redesignSteps = []string{"redesign-spec", "redesign-conformance", "redesign-plan"}`, and `everyStep` includes it. The list `twelveSteps` and the hash table `promptHashes` in `prompts_test.go` stay as they are, with twelve entries. `TestEveryPartParses` and `TestEveryTurnsParameterIsACountFromOneTo200` pass with the three new folders.
- **R14** (added), in jormungandr tests (test first)
  - Will read: The new tests of R1 to R13 are committed before the step folders and fail on that commit because `steps/redesign-spec`, `steps/redesign-conformance` and `steps/redesign-plan` do not exist (for example, `readFile` fails on `steps/redesign-spec/step.yaml`). After the change, `go test ./...` and `go vet ./...` pass in `engine/jormungandr`, including `TestEveryProductStepAndLoopDeclaresResources` with no new exception.
- **R15** (added), in jormungandr unchanged parts
  - Will read: `git diff` against the commit before the change shows no change to any file under `steps/spec`, `steps/conformance`, `steps/plan`, `steps/change-plan`, `steps/change-spec`, `steps/proposal`, `steps/plan-bound` or `loops/`, and no change to `library.yaml`, `prompts_test.go`, `change_plan_test.go`, `go.mod` or `go.sum`. No file outside `engine/jormungandr` changes. `TestEveryPartResolves` and the existing resolution tests of the graphs pass unchanged, so `software`, `change` and `change-small` resolve as before.
- **R16** (modified), in jormungandr docs/architecture.md §Steps and loops
  - Will read: The library's steps and loops are in `steps/` and `loops/`. The steps `proposal` and `change-spec` (change graph,
    `ygg.proposal/v1` and `ygg.delta/v1`) are scratch planners that read a copy of the project in `project/`: `proposal`
    turns a change request (`brief`) into a proposal and widens nothing, and `change-spec` turns the proposal into a delta
    that names only leaves the project lists. The step `change-plan` (`ygg.plan/v1`) is a copy of `plan` that reads the
    delta (`spec`), the proposal and `project/`; each task's `text` names the files and functions it changes, and it has no
    `ui-design`. Its prompt differs from `plan`'s only in marked sections; `change_plan_test.go` fails on any other drift.

    The steps `redesign-spec` (`ygg.spec/v1`), `redesign-conformance` (`ygg.conformance/v1`, a reviewer) and
    `redesign-plan` (`ygg.plan/v1`) serve the rebuild of an existing product's screens; each reads `project/`.
    `redesign-spec` writes a full spec of the product as it will be: what stays as the code has it, every screen of today
    marked redesigned or removed, and each leaf as `umbrella.yaml` records it. `redesign-conformance` does not count a
    statement of what the project already does as a deviation; it checks it against `project/`. `redesign-plan` is a copy
    of `plan` that reads the spec, the proposal, `project/` and `ui-design`; its prompt differs from `plan`'s only in
    marked sections, and `redesign_plan_test.go` fails on any other drift. No other part of the docs changes.
  - Reads now: The library's steps and loops are in `steps/` and `loops/`. The steps `proposal` and `change-spec` (change graph,
    `ygg.proposal/v1` and `ygg.delta/v1`) are scratch planners that read a copy of the project in `project/`: `proposal`
    turns a change request (`brief`) into a proposal and widens nothing, and `change-spec` turns the proposal into a delta
    that names only leaves the project lists. The step `change-plan` (`ygg.plan/v1`) is a copy of `plan` that reads the
    delta (`spec`), the proposal and `project/`; each task's `text` names the files and functions it changes, and it has no
    `ui-design`. Its prompt differs from `plan`'s only in marked sections; `change_plan_test.go` fails on any other drift.

## Leaves

The leaves the change touches:

- engine/jormungandr

## Notes

- Step inputs follow decision q1. redesign-plan as a marked copy of plan with a drift test follows q2. Roles and turn and timeout defaults follow q3. The docs/architecture.md paragraph (R16) follows q4. Test first (R14) follows the proposal's third decision; `resources` on every step follows its second.
- R4 pins the new steps' defaults in a new test, not in `turnDefaults`/`timeoutDefaults` of parts_test.go: those tables are checked against `allGraph`, which does not hold the new steps.
- `library.yaml` lists no steps (only `levels: [steps, loops]`), so it needs no entry for the new steps.
- The input names `proposal`, `project`, `ui-design` and `realm_rules` are names Gungnir and Odin already bind (plan, change-spec and change-plan use them), which addresses the proposal's type-check risk for B-551.
- Out of scope: the `init` copy of the design input into the web leaf (Odin), and the graph `voluspa/redesign` (B-551).
