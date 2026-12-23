---
title: "Every product step and implement loop reads the operator's resource files tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## steps-read-resources-T001: Product steps and implement loops declare the input resources

- **Acceptance criteria:**
  - [ ] resources_test.go TestEveryProductStepAndLoopDeclaresResources fails on the parent commit with `"steps/<name>/step.yaml` does not declare the input resources" for each of the 18 product steps, and `"loops/<name>/loop.yaml` does not declare the input resources" for both loops. It passes after the change.
  - [ ] Each of the 18 product step.yaml files and both loop.yaml files differ from the parent commit only in their input line, which ends in `, resources]`. Both experiment-retro steps still read `input: [brief, project]`.
  - [ ] No prompt.md file, go.mod or go.sum differs from the parent commit.
  - [ ] With "input `contract`" taken out of steps/plan-bound/prompt.md, TestEachBoundStepsPromptNamesItsInputs still fails. It does not fail for `resources`.
  - [ ] `go test ./...` and `go vet ./...` pass, including TestABoundGraphResolves, TestPlanBoundsManifestIsACopyOfPlans, TestTheImplementScenariosDriftTestFailsOnDrift and TestChangePlansManifestIsACopyOfPlans.
- **Named test:** resources_test.go TestEveryProductStepAndLoopDeclaresResources
- **Layer:** engine/jormungandr
- **Size:** S
- **Depends on:** nothing

### What the plan says

Add the input `resources` to every product step and both implement loops of this library, and pin it with a test. Write the new test first; it fails on the parent commit.

1. New test, in the new file `resources_test.go` (package jormungandr), function `TestEveryProductStepAndLoopDeclaresResources`. It reads every folder under `steps/` with `os.ReadDir("steps")` (not the list `everyStep`), so a step folder added later is checked too. For each folder except `experiment-retro-factory` and `experiment-retro-method`, it parses `steps/<name>/step.yaml` with `parseStepFile` (bound_test.go). It fails with `t.Errorf("steps/%s/step.yaml does not declare the input resources", name)` when `slices.Contains(s.Input, "resources")` is false. It does the same for every folder under `loops/`: it parses `loops/<name>/loop.yaml` with `schema.ParseLoop` and `readFile`, and fails with `"loops/%s/loop.yaml does not declare the input resources"`. A comment above the skip says that the experiment-retro steps keep the input `[brief, project]` on purpose.

2. Manifests. In each file, change only the `input:` line: add `, resources` before the closing `]`. Change no other line, and no comment header. The new lines are:

   - steps/change-plan/step.yaml: `input: [spec, proposal, project, decisions, realm_rules, rejection, refusal, date, resources]`
   - steps/change-spec/step.yaml: `input: [proposal, project, realm_rules, decisions, rejection, refusal, date, resources]`
   - steps/conformance/step.yaml: `input: [spec, design, decisions, resources]`
   - steps/contract/step.yaml: `input: [spec, design, decisions, realm_rules, rejection, refusal, date, resources]`
   - steps/design/step.yaml: `input: [brief, decisions, rejection, date, resources]`
   - steps/plan/step.yaml: `input: [spec, design, decisions, ui-design, realm_rules, rejection, refusal, date, resources]`
   - steps/plan-bound/step.yaml: `input: [spec, design, decisions, ui-design, realm_rules, contract, feature-scenarios, rejection, refusal, date, resources]`
   - steps/proposal/step.yaml: `input: [brief, project, decisions, rejection, date, resources]`
   - steps/quality/step.yaml: `input: [task, ui-design, change, open_findings, check_results, screens, rejection, resources]`
   - steps/retro/step.yaml: `input: [record, resources]`
   - steps/reuse-review/step.yaml: `input: [plan, spec, rejection, resources]`
   - steps/scenarios/step.yaml: `input: [spec, contract, scenario_steps, design, ui-design, decisions, rejection, refusal, date, resources]`
   - steps/simplicity/step.yaml: `input: [task, change, open_findings, check_results, rejection, resources]`
   - steps/spec/step.yaml: `input: [design, decisions, brief, realm_rules, rejection, refusal, date, resources]`
   - steps/spec-compliance/step.yaml: `input: [task, ui-design, change, open_findings, check_results, screens, rejection, resources]`
   - steps/ui-outline/step.yaml: `input: [spec, design_input, earlier_ui, decisions, rejection, date, resources]`
   - steps/ui-recipes/step.yaml: `input: [spec, design_input, earlier_ui, ui-outline, rejection, resources]`
   - steps/ui-screen/step.yaml: `input: [design_input, ui-outline, ui-recipes, earlier_ui, rejection, date, resources]`
   - loops/implement/loop.yaml: `input: [task, ui-design, api_contract, open_findings, check_results, rejection, refusal, resources]`
   - loops/implement-scenarios/loop.yaml: `input: [task, ui-design, api_contract, scenarios, open_findings, check_results, rejection, refusal, resources]`

   Do not touch steps/experiment-retro-factory/step.yaml or steps/experiment-retro-method/step.yaml. They keep `input: [brief, project]`, and experiment_steps_test.go stays as it is.

3. Tests that pin input lists. Update them in the same change:

   - bound_test.go, TestTheContractStepsManifestParses: `want := []string{"spec", "design", "decisions", "realm_rules", "rejection", "refusal", "date", "resources"}`.
   - scenarios_test.go, TestTheScenariosStepsManifestParses: `want := []string{"spec", "contract", schema.SourceScenarioSteps, "design", "ui-design", "decisions", "rejection", "refusal", "date", "resources"}`.
   - change_steps_test.go, changeStepShapes: add "resources" at the end of the input of proposal, change-spec and change-plan.
   - bound_test.go, TestEachBoundStepsPromptNamesItsInputs: inside the loop over `parseStepFile(t, name).Input`, `continue` when `in == "resources"`. Add a comment that says why: the section Odin writes names the resource files, and a run without resource files has no such section, so no prompt names `resources`. Every other input keeps the check and its error message as they are.
   - bound_test.go, TestPlanBoundsManifestIsACopyOfPlans: the case "one more input" becomes `{"one more input", ", date, resources]", ", date, resources, brief]"}`. planBoundManifestAsPlan stays as it is.
   - scenarios_test.go, TestTheImplementScenariosDriftTestFailsOnDrift: the cases "implement gains an input" and "implement-scenarios gains an input" both replace `", rejection, refusal, resources]"` with `", rejection, refusal, resources, date]"`.
   - change_plan_test.go, changePlanManifestAsPlan: it matches the whole input line. Make it replace `input: [spec, proposal, project, decisions, realm_rules, rejection, refusal, date, resources]` with `input: [spec, design, decisions, ui-design, realm_rules, rejection, refusal, date, resources]`, so TestChangePlansManifestIsACopyOfPlans still passes.
   - scenarios_test.go, pinnedParts: the sha256 of `loops/implement/loop.yaml` changes with its input line. Move that one pin to the new file's sha256, with the comment `// moved by steps-read-resources, which adds the input resources`. Leave the pins of the prompts as they are.

Limits:

- Change no prompt.md under steps/ or loops/. The prompt hashes in prompts_test.go and pinnedParts stay, and TestEachPromptIsTheLegacyPromptByteForByte passes.
- Do not change go.mod or go.sum: gungnir stays at v0.0.0-20261223041617-1cf5a554b3d8. Add no dependency.
- No other field of any manifest changes: name, version, role, output, params, reviewers, skills.
- The graph tests (TestABoundGraphResolves, TestAScenariosGraphResolves, TestEveryPartResolves and the others) resolve through the pinned gungnir. One may fail because the pinned gungnir does not know the source `resources`, or because its prompt check refuses a declared input that a prompt does not name. If so, stop and report the error. Do not change a prompt, and do not move the pin.

The task is done when `go test ./...` and `go vet ./...` pass with GOWORK=off.
