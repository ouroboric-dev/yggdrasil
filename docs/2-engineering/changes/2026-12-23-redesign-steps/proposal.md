---
title: "Redesign steps: spec, conformance and plan for a rebuild of an existing product proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

The planned graph `voluspa/redesign` (backlog item B-551) rebuilds the screens of a product that already runs. It needs a spec, a review of that spec and a plan that all start from the code the product has. No step of Jormungandr does this today. `spec` reads a design doc and never the project. `plan` reads the UI design and never the project. `change-plan` reads the project and never the UI design. `conformance` counts a statement of what the project already does as a deviation. The founder decided on 2026-12-23 to add three new steps for this, as the redesign graph proposal (docs/2-engineering/changes/2026-12-23-redesign-graph/proposal.md) describes.

## What changes

- The library `jormungandr` gains a step `redesign-spec`. It reads the approved proposal and a copy of the project. It writes a complete spec (`ygg.spec/v1`) of the product as it will be, with its leaves file.
- A `redesign-spec` spec states the data model, routes and client calls that stay as they are in the code. It lists every screen the product has today, each marked redesigned or removed and none marked unchanged. It names each existing leaf at its own path, realm and realm version, as the project's `umbrella.yaml` records them.
- The library gains a step `redesign-conformance`, a reviewer with the output `ygg.conformance/v1`. It does not count a statement of what the project already does as a deviation. It checks that statement against the copy of the project instead.
- The library gains a step `redesign-plan` with the output `ygg.plan/v1`. It reads the spec, the proposal, a copy of the project and the approved UI design. It plans tasks that change the existing code.
- Each of the three steps declares the input `resources`, as every product step does after B-557.
- Where a leaf's own `AGENTS.md` in the project copy differs from the realm's rules, the new prompts tell the agent to follow the leaf's file.
- The `redesign-plan` prompt tells the planner to put the shared shell and components first. It also tells the planner to change an old test or scenario of a screen in the task that replaces that screen.
- New tests pin the three steps: their names, inputs, outputs and roles, and what their prompts say. The tests are written first and fail before the steps exist.
- The library's lists of steps in its tests include the three new steps, so the check that every folder under `steps/` is a known step still passes.

## What does not change

- The existing steps `spec`, `conformance`, `plan`, `change-plan`, `change-spec` and `proposal` and their prompts are not edited. No fingerprint of an existing graph moves.
- The twelve legacy prompts keep their pinned hashes in `prompts_test.go`. The legacy hash table does not gain the new steps, because they have no copy in `voluspa/software/prompts/`.
- The drift tests that keep `change-plan` and `plan-bound` in step with `plan` keep passing as they are.
- No loop under `loops/` changes.
- No other leaf changes: Gungnir, Odin, Gleipnir, `voluspa`, the realms and the umbrella stay as they are. The contracts `ygg.spec/v1`, `ygg.conformance/v1` and `ygg.plan/v1` are used as they are.
- No module dependency is added. No guardrail, approval point, sandbox setting or policy is weakened.
- The graphs `software`, `change` and `change-small` resolve to the same graphs as before.

## Leaves

The leaves the change expects to touch:

- engine/jormungandr

## Success criteria

- `steps/redesign-spec`, `steps/redesign-conformance` and `steps/redesign-plan` each hold a `step.yaml` and a non-empty `prompt.md`, and each `step.yaml` parses as a step of its folder's name.
- `redesign-spec` outputs `ygg.spec/v1`, `redesign-conformance` outputs `ygg.conformance/v1`, and `redesign-plan` outputs `ygg.plan/v1`.
- Each of the three steps reads a copy of the project and declares the input `resources`.
- `redesign-plan` reads the spec, the proposal, the project and the UI design.
- The `redesign-spec` prompt asks for every existing screen marked redesigned or removed, none unchanged, and for each existing leaf at the path, realm and realm version `umbrella.yaml` records.
- The `redesign-conformance` prompt says that a statement of what the project already does is not a deviation, and that it is checked against the copy of the project.
- The new tests failed before the step folders existed, for the reason that the steps were missing.
- `go test ./...` and `go vet ./...` pass in `engine/jormungandr`.
- `git diff` shows no change to any file under `steps/spec`, `steps/conformance`, `steps/plan`, `steps/change-plan`, `steps/change-spec`, `steps/proposal` or `loops/`.
- No file outside `engine/jormungandr` changes.

## Risks

- Tests pin the set of steps: `parts_test.go` fails when a folder under `steps/` is not in its lists. The new steps must be added to a list of their own, not to the twelve legacy steps, or `prompts_test.go` fails on the count of its hash table.
- `resources_test.go` fails for any new step that does not declare `resources`. This is wanted and must not be bypassed.
- Not proved by a run. The steps can only be run once B-551 adds the `redesign` graph in `voluspa`. A tested prompt can still fail in a real run.
- A spec of a whole product is long. The default turn cap of `redesign-spec` may be too low for a large product.
- If the step's input names differ from those Odin binds (for example the UI design or the proposal), B-551's graph will not type-check. The names must be ones Gungnir and Odin already know.
- The redesign proposal also expects `init` to copy the design input into the web leaf. That is in Odin, not in this leaf, and this change does not do it.

## Decisions

- **Decided 2026-12-23:** Add three new steps, `redesign-spec`, `redesign-conformance` and `redesign-plan`, to `jormungandr`, as the redesign graph proposal describes, and do not edit the existing steps or prompts
  The founder decided this fix in backlog item B-562 on 2026-12-23, with approach C (a full spec of the product as it will be) of the redesign graph proposal.
- **Decided 2026-12-23:** All three steps declare the input `resources`
  B-562 asks for it, after B-557, and `resources_test.go` requires it of every product step.
- **Decided 2026-12-23:** Write the failing tests first
  B-562 and the change's rules ask for it.

## Open questions

- **q1:** What are the exact inputs of each new step? For example: does `redesign-conformance` read the proposal in place of `design`, and does it also read `realm_rules`? Does `redesign-spec` read `brief`, `realm_rules`, `refusal` and `rejection` as `change-spec` does?
  (Who can answer: The founder, or the author of B-551 who builds the graph.)
- **q2:** Is `redesign-plan` a copy of `plan` that differs only in marked sections, pinned by a drift test as `change-plan` and `plan-bound` are? Or is it a prompt of its own?
  (Who can answer: The founder.)
- **q3:** What role, turn cap and timeout does each step get? `spec` and `plan` default to 40 turns and 30 minutes, and `conformance` to 15 turns and 20 minutes. Does `redesign-spec` need a higher cap for a whole product?
  (Who can answer: The founder.)
- **q4:** Should `docs/architecture.md` of `jormungandr`, which describes the change steps, also describe the three new steps? The backlog item names only the step folders and their tests.
  (Who can answer: The founder.)

## Notes

- B-557 appears done in the copy: every step under `steps/` already declares `resources`, and `resources_test.go` checks it.
- The copy holds the redesign graph proposal at docs/2-engineering/changes/2026-12-23-redesign-graph/proposal.md, with status draft. Its `init` part and the graph `voluspa/redesign` belong to other items (B-551 and Odin), not to this change.
- The leaf `jormungandr` has no `guardrails.yaml` of its own in the copy. The umbrella's `guardrails.yaml` guards no path under `engine/jormungandr/steps/`.
