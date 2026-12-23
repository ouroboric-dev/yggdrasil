---
title: "Every product step and implement loop reads the operator's resource files delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (modified), in jormungandr steps/change-plan/step.yaml, input
  - Will read: steps/change-plan/step.yaml reads `input: [spec, proposal, project, decisions, realm_rules, rejection, refusal, date, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/change-plan/step.yaml changes.
  - Reads now: input: `[spec, proposal, project, decisions, realm_rules, rejection, refusal, date]`
- **R2** (modified), in jormungandr steps/change-spec/step.yaml, input
  - Will read: steps/change-spec/step.yaml reads `input: [proposal, project, realm_rules, decisions, rejection, refusal, date, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/change-spec/step.yaml changes.
  - Reads now: input: `[proposal, project, realm_rules, decisions, rejection, refusal, date]`
- **R3** (modified), in jormungandr steps/conformance/step.yaml, input
  - Will read: steps/conformance/step.yaml reads `input: [spec, design, decisions, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/conformance/step.yaml changes.
  - Reads now: input: `[spec, design, decisions]`
- **R4** (modified), in jormungandr steps/contract/step.yaml, input
  - Will read: steps/contract/step.yaml reads `input: [spec, design, decisions, realm_rules, rejection, refusal, date, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/contract/step.yaml changes.
  - Reads now: input: `[spec, design, decisions, realm_rules, rejection, refusal, date]`
- **R5** (modified), in jormungandr steps/design/step.yaml, input
  - Will read: steps/design/step.yaml reads `input: [brief, decisions, rejection, date, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/design/step.yaml changes.
  - Reads now: input: `[brief, decisions, rejection, date]`
- **R6** (modified), in jormungandr steps/plan/step.yaml, input
  - Will read: steps/plan/step.yaml reads `input: [spec, design, decisions, ui-design, realm_rules, rejection, refusal, date, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/plan/step.yaml changes.
  - Reads now: input: `[spec, design, decisions, ui-design, realm_rules, rejection, refusal, date]`
- **R7** (modified), in jormungandr steps/plan-bound/step.yaml, input
  - Will read: steps/plan-bound/step.yaml reads `input: [spec, design, decisions, ui-design, realm_rules, contract, feature-scenarios, rejection, refusal, date, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/plan-bound/step.yaml changes.
  - Reads now: input: `[spec, design, decisions, ui-design, realm_rules, contract, feature-scenarios, rejection, refusal, date]`
- **R8** (modified), in jormungandr steps/proposal/step.yaml, input
  - Will read: steps/proposal/step.yaml reads `input: [brief, project, decisions, rejection, date, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/proposal/step.yaml changes.
  - Reads now: input: `[brief, project, decisions, rejection, date]`
- **R9** (modified), in jormungandr steps/quality/step.yaml, input
  - Will read: steps/quality/step.yaml reads `input: [task, ui-design, change, open_findings, check_results, screens, rejection, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/quality/step.yaml changes.
  - Reads now: input: `[task, ui-design, change, open_findings, check_results, screens, rejection]`
- **R10** (modified), in jormungandr steps/retro/step.yaml, input
  - Will read: steps/retro/step.yaml reads `input: [record, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/retro/step.yaml changes.
  - Reads now: input: `[record]`
- **R11** (modified), in jormungandr steps/reuse-review/step.yaml, input
  - Will read: steps/reuse-review/step.yaml reads `input: [plan, spec, rejection, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/reuse-review/step.yaml changes.
  - Reads now: input: `[plan, spec, rejection]`
- **R12** (modified), in jormungandr steps/scenarios/step.yaml, input
  - Will read: steps/scenarios/step.yaml reads `input: [spec, contract, scenario_steps, design, ui-design, decisions, rejection, refusal, date, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/scenarios/step.yaml changes.
  - Reads now: input: `[spec, contract, scenario_steps, design, ui-design, decisions, rejection, refusal, date]`
- **R13** (modified), in jormungandr steps/simplicity/step.yaml, input
  - Will read: steps/simplicity/step.yaml reads `input: [task, change, open_findings, check_results, rejection, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/simplicity/step.yaml changes.
  - Reads now: input: `[task, change, open_findings, check_results, rejection]`
- **R14** (modified), in jormungandr steps/spec/step.yaml, input
  - Will read: steps/spec/step.yaml reads `input: [design, decisions, brief, realm_rules, rejection, refusal, date, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/spec/step.yaml changes.
  - Reads now: input: `[design, decisions, brief, realm_rules, rejection, refusal, date]`
- **R15** (modified), in jormungandr steps/spec-compliance/step.yaml, input
  - Will read: steps/spec-compliance/step.yaml reads `input: [task, ui-design, change, open_findings, check_results, screens, rejection, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/spec-compliance/step.yaml changes.
  - Reads now: input: `[task, ui-design, change, open_findings, check_results, screens, rejection]`
- **R16** (modified), in jormungandr steps/ui-outline/step.yaml, input
  - Will read: steps/ui-outline/step.yaml reads `input: [spec, design_input, earlier_ui, decisions, rejection, date, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/ui-outline/step.yaml changes.
  - Reads now: input: `[spec, design_input, earlier_ui, decisions, rejection, date]`
- **R17** (modified), in jormungandr steps/ui-recipes/step.yaml, input
  - Will read: steps/ui-recipes/step.yaml reads `input: [spec, design_input, earlier_ui, ui-outline, rejection, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/ui-recipes/step.yaml changes.
  - Reads now: input: `[spec, design_input, earlier_ui, ui-outline, rejection]`
- **R18** (modified), in jormungandr steps/ui-screen/step.yaml, input
  - Will read: steps/ui-screen/step.yaml reads `input: [design_input, ui-outline, ui-recipes, earlier_ui, rejection, date, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of steps/ui-screen/step.yaml changes.
  - Reads now: input: `[design_input, ui-outline, ui-recipes, earlier_ui, rejection, date]`
- **R19** (modified), in jormungandr loops/implement/loop.yaml, input
  - Will read: loops/implement/loop.yaml reads `input: [task, ui-design, api_contract, open_findings, check_results, rejection, refusal, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of loops/implement/loop.yaml changes.
  - Reads now: input: `[task, ui-design, api_contract, open_findings, check_results, rejection, refusal]`
- **R20** (modified), in jormungandr loops/implement-scenarios/loop.yaml, input
  - Will read: loops/implement-scenarios/loop.yaml reads `input: [task, ui-design, api_contract, scenarios, open_findings, check_results, rejection, refusal, resources]`: the input list is as before, in the same order, with `resources` added as its last entry. No other line of loops/implement-scenarios/loop.yaml changes.
  - Reads now: input: `[task, ui-design, api_contract, scenarios, open_findings, check_results, rejection, refusal]`
- **R21** (modified), in jormungandr bound_test.go, TestTheContractStepsManifestParses
  - Will read: TestTheContractStepsManifestParses expects contract's input to equal []string{"spec", "design", "decisions", "realm_rules", "rejection", "refusal", "date", "resources"}.
  - Reads now: want := []string{"spec", "design", "decisions", "realm_rules", "rejection", "refusal", "date"}
- **R22** (modified), in jormungandr scenarios_test.go, the test of the scenarios step's manifest
  - Will read: The test of the scenarios step's manifest expects its input to equal []string{"spec", "contract", schema.SourceScenarioSteps, "design", "ui-design", "decisions", "rejection", "refusal", "date", "resources"}.
  - Reads now: want := []string{"spec", "contract", schema.SourceScenarioSteps, "design", "ui-design", "decisions", "rejection",
            "refusal", "date"}
- **R23** (modified), in jormungandr change_steps_test.go, changeStepShapes
  - Will read: changeStepShapes expects these inputs, so TestTheChangeStepsParse pins them: proposal []string{"brief", "project", "decisions", "rejection", "date", "resources"}; change-spec []string{"proposal", "project", "realm_rules", "decisions", "rejection", "refusal", "date", "resources"}; change-plan []string{"spec", "proposal", "project", "decisions", "realm_rules", "rejection", "refusal", "date", "resources"}.
  - Reads now: {"proposal", []string{"brief", "project", "decisions", "rejection", "date"}, schema.ContractProposal},

    ```text
    {"change-spec", []string{"proposal", "project", "realm_rules", "decisions", "rejection", "refusal", "date"}, schema.ContractDelta},
    {"change-plan", []string{"spec", "proposal", "project", "decisions", "realm_rules", "rejection", "refusal", "date"}, schema.ContractPlan},
    ```

- **R24** (modified), in jormungandr bound_test.go, TestEachBoundStepsPromptNamesItsInputs
  - Will read: TestEachBoundStepsPromptNamesItsInputs skips the one input named `resources`, by that name, with a comment that says why: the section Odin writes names the resource files, and a run without resource files has no such section. For every other input of contract, plan-bound and scenarios it still fails with `"steps/<name>/prompt.md` does not name its input `<in>`" when the prompt lacks the text "input `<in>`". Example: with "input `contract`" taken out of steps/plan-bound/prompt.md, the test fails.
  - Reads now: for _, in := range parseStepFile(t, name).Input {

    ```text
        if !strings.Contains(prompt, "input `"+in+"`") {
            t.Errorf("steps/%s/prompt.md does not name its input `%s`", name, in)
        }
    }
    ```

- **R25** (modified), in jormungandr bound_test.go, TestPlanBoundsManifestIsACopyOfPlans
  - Will read: The case "one more input" of TestPlanBoundsManifestIsACopyOfPlans replaces the end of plan-bound's input list as it now reads, ", date, resources]", with ", date, resources, brief]", and the drift test still finds that drift. The test does not stop with "plan-bound's manifest has no ...". planBoundManifestAsPlan stays as it is, and plan-bound's manifest still equals plan's but for its header, its name and the inputs contract and feature-scenarios.
  - Reads now: {"one more input", ", date]", ", date, brief]"},
- **R26** (modified), in jormungandr scenarios_test.go, TestTheImplementScenariosDriftTestFailsOnDrift
  - Will read: The cases "implement gains an input" and "implement-scenarios gains an input" of TestTheImplementScenariosDriftTestFailsOnDrift replace ", rejection, refusal, resources]" with ", rejection, refusal, resources, date]" in the loop they name, and the drift test finds that drift in each. TestImplementScenariosIsACopyOfImplement still passes: implement-scenarios differs from implement only in its header, its name, scenarios: true, the input scenarios and the param scenarios-timeout.
  - Reads now: {"implement gains an input", "implement", ", rejection, refusal]", ", rejection, refusal, date]"},

    ```text
    {"implement-scenarios gains an input", "implement-scenarios", ", rejection, refusal]",
        ", rejection, refusal, date]"},
    ```

- **R27** (added), in jormungandr, a new test file (for example resources_test.go)
  - Will read: A new test reads every folder under steps/ and loops/. For each step other than experiment-retro-factory and experiment-retro-method, and for each loop, it fails when the manifest's input list (step.yaml or loop.yaml) does not hold `resources`. Its message names the manifest, for example "steps/design/step.yaml does not declare the input resources". On the manifests before this change it fails for each of the 18 product steps and both loops; after the change it passes. A step folder added later without `resources` makes it fail too.
- **R28** (added), in jormungandr experiment_steps_test.go and steps/experiment-retro-*/step.yaml
  - Will read: experiment-retro-factory and experiment-retro-method keep the input `[brief, project],` with no `resources`. experiment_steps_test.go still pins exactly []string{"brief", "project"} for both.
- **R29** (added), in jormungandr steps/*/prompt.md, loops/*/prompt.md, prompts_test.go
  - Will read: No prompt.md file under steps/ or loops/ changes, byte for byte. The pinned prompt hashes and TestEachPromptIsTheLegacyPromptByteForByte stay as they are and pass.
- **R30** (added), in jormungandr go.mod, go.sum
  - Will read: go.mod and go.sum do not change: gungnir stays pinned at v0.0.0-20261223041617-1cf5a554b3d8, and no module dependency is added.
- **R31** (added), in jormungandr, the module
  - Will read: After the change, `go test ./...` and `go vet ./...` pass in engine/jormungandr. Every graph test that resolves these steps and loops through the pinned gungnir (for example TestABoundGraphResolves) passes with `resources` declared.

## Leaves

The leaves the change touches:

- engine/jormungandr

## Notes

- Decision q1 (proposal gate): the prompts of contract, plan-bound and scenarios stay unchanged, and TestEachBoundStepsPromptNamesItsInputs skips only `resources`, by name, with a comment (R24).
- The proposal's decisions of 2026-12-23: the 18 product steps and both loops declare `resources` and the experiment-retro steps do not (R1-R20, R28); no pin moves (R30); no prompt changes (R29); `resources` goes at the end of each list (R1-R20).
- jormungandr has no spec of its own in project/, and docs/architecture.md does not list the steps' inputs, so each `where` names the manifest or test file it changes.
- R25 and R26 are not named in the proposal, but its change to plan-bound and the loops needs them: their drift tests search for the list endings ', date]' and ', rejection, refusal]'. Once `resources` is the last entry these endings no longer exist, and the tests stop with t.Fatalf unless the search text changes.
- Risk kept from the proposal: the copy of engine/gungnir in project/ is older than the pin 1cf5a554b3d8 and has no `resources` source. R31 holds only if the pinned gungnir knows `resources` as a built-in source and its prompt check does not refuse a declared input that a prompt does not name. If it does refuse, the builder should report it rather than change a prompt.
- Other leaves (Odin, packs) that pin these input lists are outside this change; the proposal names only engine/jormungandr.
