---
title: "Redesign steps: spec, conformance and plan for a rebuild of an existing product tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## redesign-steps-T001: The step redesign-spec writes a full spec of the product as it will be from the proposal and the project copy

- **Acceptance criteria:**
  - [ ] `steps/redesign-spec/step.yaml` parses with `schema.ParseStep` as name `redesign-spec`, version `1.0.0`, role `planner`, prompt `prompt.md`, `scratch: true`, output `ygg.spec/v1`, input exactly `[proposal, project, realm_rules, decisions, rejection, refusal, date, resources]`, with turns (count, default 80, min 1, max 200, sets max_turns) and timeout (duration, default 60m, sets timeout).
  - [ ] The prompt says "It is a copy", "what you write there is thrown away", "every screen", "redesigned", "removed", "unchanged", "`umbrella.yaml`", "path", "realm", "version", "`AGENTS.md`" and "differs", and says neither "inputs/project" nor "ui-design".
  - [ ] `redesignSteps` in `parts_test.go` is `[]string{"redesign-spec"}`, `everyStep` includes it, and `TestEveryPartParses`, `TestEveryTurnsParameterIsACountFromOneTo200` and `TestEveryProductStepAndLoopDeclaresResources` pass.
  - [ ] The new tests fail before `steps/redesign-spec` exists, because `readFile` fails on `steps/redesign-spec/step.yaml`; `go test ./...` and `go vet ./...` pass after.
- **Named test:** redesign_steps_test.go: TestTheRedesignStepsParse
- **Layer:** engine/jormungandr
- **Size:** M
- **Depends on:** nothing

### What the plan says

Add the step `redesign-spec`: a scratch planner that reads an approved proposal for the rebuild of an existing product's screens and a copy of the project, and writes a complete spec (`ygg.spec/v1`) of the product as it will be, with its leaves.

Tests first, in a new file `redesign_steps_test.go` (package `jormungandr`; model it on `change_steps_test.go`):

- A table `redesignStepShapes` of {name, role, input, output}. This task adds one row: `redesign-spec`, role `planner`, input `[]string{"proposal", "project", "realm_rules", "decisions", "rejection", "refusal", "date", "resources"}`, output `schema.ContractSpec`.
- `TestTheRedesignStepsParse`: for each row, `parseStepFile(t, name)` (in `bound_test.go`) has that Name, Version `1.0.0`, Role, Prompt `prompt.md`, Scratch true, Output, and Input (`slices.Equal`).
- A table `redesignDefaults` of {name, turns, timeout}; this task adds `{"redesign-spec", 80, "60m"}`. `TestTheRedesignStepsDeclareTheirTurnsAndTimeout`: for each row, `s.Params["turns"]` has Kind `schema.ParamCount`, Default the row's turns (compare as `TestTheChangeStepsParse` does), Min 1, Max 200 and Sets `max_turns`; `s.Params["timeout"]` has Kind duration, Default the row's timeout and Sets `timeout`. It fails when any of these differs.
- `TestTheRedesignSpecPromptSaysWhatItReads`: flatten the prompt with `strings.Join(strings.Fields(promptOf(t, "redesign-spec")), " ")` and find each of "`project/`", "It is a copy", "what you write there is thrown away", "`ygg.spec/v1`", "every screen", "redesigned", "removed", "unchanged", "`umbrella.yaml`", "path", "realm", "version", "`AGENTS.md`" and "differs". It fails if the prompt says "inputs/project" or "ui-design".
- In `parts_test.go`, add `var redesignSteps = []string{"redesign-spec"}` with a comment (the steps of the redesign graph, change 2026-12-23-redesign-steps; they have no legacy copy), and add `redesignSteps` to the `slices.Concat` of `everyStep`. Leave `twelveSteps` and `prompts_test.go` as they are.

Run the tests: they fail because `steps/redesign-spec/step.yaml` does not exist. Then build.

New file `steps/redesign-spec/step.yaml`, laid out as `steps/change-spec/step.yaml`: `name: redesign-spec`, `version: 1.0.0`, `role: planner`, `prompt: prompt.md`, `scratch: true`, `input: [proposal, project, realm_rules, decisions, rejection, refusal, date, resources]`, `output: ygg.spec/v1`, params `turns` (kind count, default 80, min 1, max 200, sets max_turns) and `timeout` (kind duration, default 60m, sets timeout).

New file `steps/redesign-spec/prompt.md`. Take the parts of a `ygg.spec/v1` answer (the spec's sections, the leaves field, acceptance criteria) from `steps/spec/prompt.md`, and how a step reads the proposal and the project copy from `steps/change-spec/prompt.md`. It says:

- It is the spec stage of the rebuild of a product that already runs. Its input `proposal` is the approved proposal: what changes, what stays, and why. A copy of the project's committed files is in `project/`: "It is a copy: what you write there is thrown away. Read it; do not edit it." Its input `project` lists the leaves with their commits. It also reads `realm_rules`, `decisions` (cite their ids), `rejection`, `refusal`, `date` and `resources`, as change-spec says of them.
- Where a leaf's own `AGENTS.md` in the project copy differs from the realm's rules, the agent follows the leaf's `AGENTS.md`.
- It writes a complete spec (`ygg.spec/v1`) of the product as it will be, with its leaves file. It is not a delta.
- The spec states the data model, the routes and the client calls that stay, as they are in the code of the project copy.
- The spec lists every screen the product has today, each marked redesigned or removed, with what it shows, what a user does on it and which calls it makes. No screen is marked unchanged.
- The leaves file names each existing leaf at its own path, realm and realm version, as the project's `umbrella.yaml` records them. It renames and moves no leaf.
- In place of spec's "Deviations from the design doc", the deviations are from the proposal: empty unless the proposal cannot be built as written.

The prompt never says "inputs/project" or "ui-design", and names no input `brief` or `design`.

## redesign-steps-T002: The step redesign-conformance checks a redesign spec against the proposal and the project copy

- **Acceptance criteria:**
  - [ ] `steps/redesign-conformance/step.yaml` parses as name `redesign-conformance`, version `1.0.0`, role `reviewer`, prompt `prompt.md`, `scratch: true`, output `ygg.conformance/v1`, input exactly `[spec, proposal, project, decisions, resources]`, with turns (count, default 30, min 1, max 200, sets max_turns) and timeout (duration, default 30m, sets timeout).
  - [ ] The prompt says "not a deviation", "`project/`", "`AGENTS.md`" and "differs", and does not say "Your input `design`" or "realm_rules".
  - [ ] `redesignSteps` is `[]string{"redesign-spec", "redesign-conformance"}`, and `TestEveryPartParses` and `TestEveryProductStepAndLoopDeclaresResources` pass.
  - [ ] The new test rows fail before `steps/redesign-conformance` exists, because `readFile` fails on its `step.yaml`; `go test ./...` and `go vet ./...` pass after.
- **Named test:** redesign_steps_test.go: TestTheRedesignConformancePromptChecksStatementsAgainstTheProject
- **Layer:** engine/jormungandr
- **Size:** S
- **Depends on:** redesign-steps-T001

### What the plan says

Add the step `redesign-conformance`: a scratch reviewer that checks a redesign spec against the approved proposal, not against a design, and checks the spec's statements of what the product already does against a copy of the project.

Tests first, in `redesign_steps_test.go` (it holds `redesignStepShapes`, `redesignDefaults`, `TestTheRedesignStepsParse` and `TestTheRedesignStepsDeclareTheirTurnsAndTimeout`):

- Add a row to `redesignStepShapes`: `redesign-conformance`, role `reviewer`, input `[]string{"spec", "proposal", "project", "decisions", "resources"}`, output `schema.ContractConformance`.
- Add `{"redesign-conformance", 30, "30m"}` to `redesignDefaults`.
- New `TestTheRedesignConformancePromptChecksStatementsAgainstTheProject`: flatten `promptOf(t, "redesign-conformance")` with `strings.Join(strings.Fields(...), " ")` and find "not a deviation", "`project/`", "It is a copy", "`AGENTS.md`", "differs" and "`ygg.conformance/v1`". It fails if the prompt says "Your input `design`" or "realm_rules".
- In `parts_test.go`, `redesignSteps` becomes `[]string{"redesign-spec", "redesign-conformance"}`.

Run the tests: they fail because `steps/redesign-conformance/step.yaml` does not exist. Then build.

New file `steps/redesign-conformance/step.yaml`, laid out as `steps/conformance/step.yaml`: `name: redesign-conformance`, `version: 1.0.0`, `role: reviewer`, `prompt: prompt.md`, `scratch: true`, `input: [spec, proposal, project, decisions, resources]`, `output: ygg.conformance/v1`, params `turns` (kind count, default 30, min 1, max 200, sets max_turns) and `timeout` (kind duration, default 30m, sets timeout).

New file `steps/redesign-conformance/prompt.md`, built from `steps/conformance/prompt.md`, with the same verdict: `deviation`, an `amendment` under 2,000 characters when it is true, `blocked` when it cannot judge. What changes:

- The authority is the input `proposal`, the approved proposal of the rebuild, with the input `decisions`. The input `spec` is a full spec of the product as it will be, with its leaves. There is no design input; say "proposal" where conformance says "design", and "Deviations from the proposal" for the spec's own section.
- A copy of the project's committed files is in `project/`: "It is a copy: what you write there is thrown away. Read it; do not edit it."
- A statement of what the project already does (a data model, a route, a client call, a screen of today, a leaf with its path, realm and version) is not a deviation, even though the proposal does not ask for it. The reviewer checks each such statement against the copy of the project in `project/`. A statement that the copy does not bear out is a finding: `deviation` is `true`, and the amendment names the statement, where it is in the spec, and what the copy holds instead.
- Where a leaf's own `AGENTS.md` in the project copy differs from the realm's rules, the spec follows the leaf's `AGENTS.md`, and that is not a deviation.

The prompt does not name `realm_rules`; the step does not read it.

## redesign-steps-T003: The step redesign-plan, a marked copy of plan that plans changes to the existing code from the spec, the project and the UI design

- **Acceptance criteria:**
  - [ ] `steps/redesign-plan/step.yaml` parses as name `redesign-plan`, version `1.0.0`, role `planner`, prompt `prompt.md`, `scratch: true`, output `ygg.plan/v1`, input exactly `[spec, proposal, project, decisions, ui-design, realm_rules, rejection, refusal, date, resources]`, turns default 60 (min 1, max 200, sets max_turns) and timeout default 45m; `redesignSteps` is `[]string{"redesign-spec", "redesign-conformance", "redesign-plan"}`.
  - [ ] `TestRedesignPlanDiffersFromPlanOnlyInItsSections` passes, and `TestTheRedesignPlanDriftTestFailsOnDrift` shows that the drift test finds an edit of either prompt outside the sections, an edit of plan's text under a section, and a lost end marker.
  - [ ] `TestRedesignPlansManifestIsACopyOfPlans` passes: the header names `steps/plan`, a 40-hex commit, `2026-12-23-redesign-steps` and `redesign_plan_test.go`, and the manifest differs from plan's only in its header, name, input and turns and timeout defaults.
  - [ ] The prompt says "`project/`", "It is a copy", "what you write there is thrown away", "`ui-design`", "shell", "first", "old test", "`AGENTS.md`" and "differs".
  - [ ] `docs/architecture.md` §Steps and loops holds the new paragraph on the three steps; `go test ./...` and `go vet ./...` pass, and no file under `steps/plan`, `steps/change-plan`, `steps/plan-bound` or `loops/` changes, nor `prompts_test.go`, `change_plan_test.go` or `bound_test.go`.
- **Named test:** redesign_plan_test.go: TestRedesignPlanDiffersFromPlanOnlyInItsSections
- **Layer:** engine/jormungandr
- **Size:** M
- **Depends on:** redesign-steps-T002

### What the plan says

Add the step `redesign-plan`: a copy of `steps/plan` that plans the rebuild of an existing product's screens as tasks that change the existing code. It reads the spec, the proposal, a copy of the project and the approved UI design. Do not edit `steps/plan`, `steps/change-plan`, `steps/plan-bound`, `change_plan_test.go`, `bound_test.go` or `prompts_test.go`.

Tests first.

1. In `redesign_steps_test.go`, add a row to `redesignStepShapes`: `redesign-plan`, role `planner`, input `[]string{"spec", "proposal", "project", "decisions", "ui-design", "realm_rules", "rejection", "refusal", "date", "resources"}`, output `schema.ContractPlan`; add `{"redesign-plan", 60, "45m"}` to `redesignDefaults`. In `parts_test.go`, `redesignSteps` becomes `[]string{"redesign-spec", "redesign-conformance", "redesign-plan"}`.

2. New file `redesign_plan_test.go`, modelled on `change_plan_test.go`, using the helpers of `bound_test.go` (`section`, `copyDrift`, `promptOf`, `yamlHeader`, `parseStepFile`) and `readFile` of `parts_test.go`:

   - `redesignPlanSections = []section{...}`: the three sections of step 4 below, in order, each with the sha256 (hex) of the exact bytes of `steps/plan/prompt.md` that it stands in place of. Compute each from plan's prompt. The insertion pins the sha256 of nothing, `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
   - `redesignPlanDrift(plan, redesign string) []string` returns `copyDrift("redesign-plan", plan, redesign, redesignPlanSections)`.
   - `TestRedesignPlanDiffersFromPlanOnlyInItsSections` reports every problem of `redesignPlanDrift(promptOf(t, "plan"), promptOf(t, "redesign-plan"))`.
   - `TestTheRedesignPlanDriftTestFailsOnDrift`, as `TestTheChangePlanDriftTestFailsOnDrift`, finds each of these edits, made once: in plan, `Prefer S.` to `Prefer M.`; in redesign-plan, `Prefer S.` to `Prefer M.`; in plan, `# Plan:` to `# The plan:`; in plan, `and what is built\nfirst.` to `and what is built first.`; in plan, under the first section, `is the approved design.` to `is the design.`; in plan, under the second section, `is the words the implementer reads, whole.` to `is the words the implementer reads.`; in redesign-plan, `<!-- redesign-plan end -->\n` removed. It stops with `t.Fatalf` when an old text is not in its prompt.
   - `TestRedesignPlansManifestIsACopyOfPlans`, as `TestChangePlansManifestIsACopyOfPlans`: plan's step.yaml has no header; the header of redesign-plan's names `steps/plan`, `2026-12-23-redesign-steps` and `redesign_plan_test.go`, and matches `\b[0-9a-f]{40}\b`; `redesignPlanManifestAsPlan(body)` equals plan's body; and the test finds drift in a changed version. `redesignPlanManifestAsPlan` undoes, each once: `name: redesign-plan\n` to `name: plan\n`; redesign-plan's input line to `input: [spec, design, decisions, ui-design, realm_rules, rejection, refusal, date, resources]`; `default: 60\n` to `default: 40\n`; `default: 45m\n` to `default: 30m\n`.
   - `TestTheRedesignPlanPromptReadsTheProjectAndTheUIDesign`: in the flattened prompt find "`project/`", "It is a copy", "what you write there is thrown away", "Your input `proposal`", "`ui-design`", "names the files and functions it changes", "shell", "first", "old test", "`AGENTS.md`", "differs" and "the contract `ygg.plan/v1`". It fails on "inputs/project" or "Your input `design`".

   Run them: they fail because `steps/redesign-plan` does not exist.

3. New file `steps/redesign-plan/step.yaml`: a `#` comment header, then plan's manifest with `name: redesign-plan`, the input above, turns default 60 and timeout default 45m, all else as plan's. The header says: a copy of steps/plan at Jormungandr commit <the leaf's HEAD when you copy, from `git rev-parse HEAD`, 40 hex digits>, for the redesign graph (change 2026-12-23-redesign-steps). It differs from steps/plan in its name, its input (the spec, the proposal, a copy of the project and the UI design; no design) and its turns and timeout defaults. Its prompt differs only in its marked sections. Plan does not change. redesign_plan_test.go fails when either file drifts from plan's.

4. New file `steps/redesign-plan/prompt.md`: a byte-for-byte copy of `steps/plan/prompt.md` with three marked sections. Each opens with a line `<!-- redesign-plan: <name> -->` and closes with a line `<!-- redesign-plan end -->`.

   - Section `reads the spec the proposal and the project` stands in place of plan's two bullets on the inputs `spec` ("is the approved spec, with the leaves. ...") and `design` ("is the approved design."), with their newlines. It says: the input `spec` is the approved spec of the product as it will be, with its leaves, which are the only layers a task may name; it states what stays as the code has it and marks every screen of today redesigned or removed. Your input `proposal` is the approved proposal: what changes, what must stay, and why. A copy of the project's committed files is in `project/`. It is a copy: what you write there is thrown away. Read it; do not edit it. The input `project` lists the leaves with their commits. Read the files that each task will change. Where a leaf's own `AGENTS.md` in the project copy differs from the realm's rules, follow the leaf's `AGENTS.md`. Plan's `ui-design` bullet, which follows, stays outside the section, unchanged.
   - Section `a task names the files and functions it changes` stands in place of plan's bullet on `text` ("is the words the implementer reads, whole. A task that adds or calls a route also has `contract`, a string with the OpenAPI text.", both lines). It keeps both sentences and adds: tasks change the existing code; `text` names the files and functions it changes, each file by its path in the task's leaf, found in `project/`, and each function or component by its name there; a file that the task creates is named as new.
   - Section `the shell first and old tests with their screen` is an insertion right after plan's bullet "**A thin working slice first.**" (after "tasks add to it." and its newline). It says: the shared shell (layout, navigation, header) and the shared components come first, before the first screen that uses them. The task that replaces a screen changes the old test or scenario of that screen in the same task, so no old test fails on the new screen. The task that removes a screen removes its route, its files and its old tests.

5. In `docs/architecture.md`, section "Steps and loops", after the paragraph that ends "`change_plan_test.go` fails on any other drift.", add this paragraph, wrapped at 120 columns like its neighbour:

"The steps `redesign-spec` (`ygg.spec/v1`), `redesign-conformance` (`ygg.conformance/v1`, a reviewer) and `redesign-plan` (`ygg.plan/v1`) serve the rebuild of an existing product's screens; each reads `project/`. `redesign-spec` writes a full spec of the product as it will be: what stays as the code has it, every screen of today marked redesigned or removed, and each leaf as `umbrella.yaml` records it. `redesign-conformance` does not count a statement of what the project already does as a deviation; it checks it against `project/`. `redesign-plan` is a copy of `plan` that reads the spec, the proposal, `project/` and `ui-design`; its prompt differs from `plan`'s only in marked sections, and `redesign_plan_test.go` fails on any other drift."
Change nothing else in the docs.
