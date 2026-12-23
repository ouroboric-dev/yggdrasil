---
title: "Every product step and implement loop reads the operator's resource files proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

A session gets only the inputs its step or loop declares. Today no step and no loop of jormungandr declares the operator's resource files, so no agent session sees them. The founder decided on 2026-12-23 that every agent session can read the resource files: design, spec, the implementer, the reviewers and the retrospective. Static checks are not sessions. The implementer's session comes from the loops implement and implement-scenarios, not from a step, so the two loops must declare the input too.

## What changes

- Each of the 18 product step manifests under steps/ declares `resources` as the last entry of its input list: change-plan, change-spec, conformance, contract, design, plan, plan-bound, proposal, quality, retro, reuse-review, scenarios, simplicity, spec, spec-compliance, ui-outline, ui-recipes and ui-screen.
- Both loop manifests, loops/implement and loops/implement-scenarios, declare `resources` as the last entry of their input list, so the implementer's session gets the resource files.
- A new test in jormungandr fails when a product step or a loop does not declare `resources` in its input.
- The tests that pin a step's exact input list (contract, scenarios and the change steps proposal, change-spec and change-plan) expect `resources` at the end of the list.

## What does not change

- The two experiment-retro steps (experiment-retro-factory and experiment-retro-method) keep their input `[brief, project],` and their test still pins it.
- Every other entry of every input list stays as it is, in the same order; `resources` is only added at the end.
- No prompt.md changes. The section that Odin writes names the resource files (B-558). The pinned prompt hashes stay the same.
- The go.mod pin of gungnir stays at 1cf5a554b3d8, the merge of B-556.
- No other field of a manifest changes: name, version, role, output, params, reviewers and skills.
- No other leaf, library, realm or the umbrella is edited, and no module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/jormungandr

## Success criteria

- Each of the 18 product step manifests lists `resources` as the last entry of its input.
- loops/implement/loop.yaml and loops/implement-scenarios/loop.yaml each list `resources` as the last entry of their input.
- Neither experiment-retro step lists `resources` in its input.
- The new test fails, before the manifests change, for each product step and each loop that lacks `resources`, and passes after.
- `go test ./...` and `go vet ./...` pass in jormungandr.
- No prompt.md file and no line of go.mod differs from before the change.

## Risks

- TestEachBoundStepsPromptNamesItsInputs requires each input of contract, plan-bound and scenarios to be named in its prompt as input `name`. With no prompt change, that test fails for `resources`. See q1.
- The resolver runs Gungnir's prompt check over each graph. If that check, at the pinned gungnir, refuses a declared input that the prompt does not name, the graphs that use these steps would not resolve without a prompt change. See q1.
- Tests that pin exact input lists (bound_test.go, scenarios_test.go, change_steps_test.go) must be updated together with the manifests, or they fail.
- If `resources` is not a built-in source in the pinned gungnir, every graph that uses these steps would fail to resolve. The owner says the pin at 1cf5a554b3d8 holds it; the copy of gungnir here is older and cannot confirm it.
- Other leaves (for example Odin or a pack that resolves these steps) may pin input lists or prompt sections of these steps in their own tests. This leaf alone cannot change them.

## Decisions

- **Decided 2026-12-23:** The 18 product steps and both loops, implement and implement-scenarios, declare `resources` in their input; the two experiment-retro steps do not.
  The founder decided every agent session reads the resource files, the implementer included, and the implementer's session is defined by the loops. The reviewer of the last proposal asked for the loops to be in scope.
- **Decided 2026-12-23:** No pin moves: go.mod already pins gungnir at 1cf5a554b3d8, the merge of B-556.
  The reviewer of the last proposal said that pin holds the built-in source `resources`.
- **Decided 2026-12-23:** No prompt changes.
  The section Odin writes names the resource files (B-558), as the reviewer of the last proposal said.
- **Decided 2026-12-23:** `resources` goes at the end of each input list, unless a test needs another place.
  The reviewer of the last proposal said so.

## Open questions

- **q1:** TestEachBoundStepsPromptNamesItsInputs requires the prompts of contract, plan-bound and scenarios to name each declared input as input `name`, and the prompts must not change. Should that test skip `resources` (since Odin's section names the files, B-558), or should those three prompts name it after all?
  (Who can answer: The owner of jormungandr, who decided that no prompt changes.)

## Notes

- The copy of engine/gungnir in project/ is older than the pin in jormungandr's go.mod (1cf5a554b3d8). It has no `resources` source, so this proposal relies on the owner's word that the pinned gungnir has it.
- jormungandr has no guardrails.yaml in this copy, so no guarded path is known to be touched.
- The 18 product steps were counted from steps/: 20 step folders less the two experiment-retro steps.
