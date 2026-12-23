---
title: "Redesign graph: rebuild the screens of an existing product proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

A person has a product that already runs: a web app, an API, a data model. They want to rebuild most of the web app
against a new design system, keep what works behind it, and have the factory do it with the screens approved before
anything is planned. No graph does this today. `change` and `change-small` serve `nidavellir-go` only and design no
screens. `software` designs screens, but its sessions never see the existing code, so they would specify and plan a
new product.

## What changes

- A new library graph, `voluspa/redesign`. It serves `midgard-react`, `helheim-go` and `nidavellir-go`, and needs a
  design input, as `software` does.
- Its stages, in order: proposal (from the brief and the project), design gate, publication of the proposal
  (`layout: change`, the only form that publishes one), full spec (`ygg.spec/v1`), conformance against the proposal, spec gate, publication, `voluspa/ui-design` with its `ui` gate, plan, reuse
  review, tasks check, init, plan gate, the task loop of `software`, grade and retrospective.
- A new step, `jormungandr/redesign-spec`. It reads the approved proposal and a copy of the project, and writes a
  complete spec and the leaves file of the product as it will be:
  - the data model, the routes and the client calls that stay, stated as they are in the code;
  - every screen the product has today, each marked redesigned or removed, with what it shows, what a user does on
    it and which calls it makes. None is marked unchanged: a new design system reaches every screen that stays;
  - each existing leaf at its own path, realm and realm version, as the project's `umbrella.yaml` records them.
- A new step, `jormungandr/redesign-conformance`. The existing `conformance` counts whatever the design does not ask
  for as a deviation, and a full spec restates routes, data and screens that a proposal never names. This one does
  not count a statement of what the project already does, and it checks that statement against the copy.
- A new step, `jormungandr/redesign-plan`. It reads the spec, the proposal, a copy of the project and the approved UI
  design, and plans tasks that change the existing code.
- The three steps declare `resources`, as every product step does after B-557.
- Where a leaf's own `AGENTS.md` in the project copy differs from the realm's rules, the new prompts follow the leaf's
  file: the implementer works by it.
- The existing `init` node does what a run on an existing product needs: it leaves the existing leaves as they are and
  copies the run's design input into the web leaf, so the new stylesheets arrive before the first task.

## What does not change

- `change`, `change-small`, `software` and its copies, and `ui-design` are not edited.
- The steps `spec`, `conformance`, `plan` and `change-plan` and their prompts are not edited, so no fingerprint of an existing graph
  moves.
- Gungnir, Odin and Gleipnir are not edited. The proposal rests on this: see Risks.

## Leaves

- `engine/jormungandr` (B-562): the three steps.
- `libraries/voluspa` (B-551): the graph, after B-562 is merged and pinned.

## Success criteria

- `ygg run --graph voluspa/redesign` on an existing project with a web leaf and an API leaf stops, in order, at the
  design, spec, UI and plan approval points.
- The spec lists every screen of the existing web app, each marked redesigned or removed. No existing screen is
  missing, and the UI design holds every redesigned one.
- The spec's leaves name the existing paths, realms and versions, and `init` creates no leaf.
- After `init`, the web leaf's `design/` holds the run's design input, in a commit of its own.
- The plan receives the approved screens, and a task of the web leaf lists the views it builds.
- A redesign that names no web leaf skips the UI design and its approval point. The run still needs `--design`, as
  `ui-design` declares it, and as `software` does.
- A run without `--design` on a product with a web leaf is refused before any leaf changes.
- `software`, `change` and `change-small` resolve to the same graphs as before.

## Risks

- **Not proved by a run.** The reading that Odin and Gungnir need no change is from the code: a full spec is what
  `when: ui-realm`, the publication and `init` take, and `init` keeps a leaf the project has. A scripted-agent run on
  an existing product must show it before B-551 is called done. If it fails, the missing part is its own item.
- **Which projects can run it.** A project whose `umbrella.yaml` pins a graph pack (`graph:`) refuses every library
  graph. A project that pins library commits must move them to one that holds `redesign`. A leaf pinned at an older
  realm version than the realm store holds stops the run at start. Moving such a project is not part of this change.
- **`init` writes the factory's files.** With a runtime realm it replaces a `start.sh` that differs from the realm's,
  and adds missing starter files, in commits of their own. An edit of `start.sh` by hand is lost from the tip.
- **Earlier UI designs.** A product the factory built has published designs, and the UI steps read them. Their recipes
  can pull the new design back towards the old one.
- **The screen sessions do not read the spec.** The inventory reaches them through the outline's briefs.
- **Early tasks meet old screens.** The new design is in the web leaf before any screen is rebuilt. A check that
  compares the leaf with its design, or an old scenario or test of the old screens, can fail a task that did not
  cause the failure. The plan prompt says to put the shared shell and components first and to change an old test in
  the task that replaces its screen.
- **The designer does not see the old screens' pictures.** The spec describes them in words. A person who wants
  pictures gives them with `--resources`.
- **A large spec.** A spec of a whole product is long to approve, and the step's turn cap may be too low for it.
  The caps are parameters.
- **Paths.** The acceptance run looks for `repos/web` and `repos/api`. A product laid out otherwise is out of scope.
- **A new `graph.yaml` is guarded** (`**/graph.yaml`), so the voluspa run stops for a person.

## Approaches

| | How | Trade-off |
| --- | --- | --- |
| A | `change` gains the UI design, fed by the delta | The person approves only differences. Needs Gungnir and Odin to take a delta where they take a spec, and a way to install the new design. For a rebuild of most screens the delta is long and hard to read as a whole. |
| B | A copy of `change` with the design | As A, with a second graph to keep in step. |
| **C** (chosen 2026-12-23) | A run writes a full spec of the product as it will be | The person approves a whole spec. The design steps, publication and `init` are used as they are. |

C keeps `change` for small changes and puts the rebuild in a graph of its own. A new graph is also what the leaf's
guardrail asks for.

## Decisions

- **Decided 2026-12-23:** C, a full spec (the founder).
- **Proposed:** the graph is named `redesign`.
- **Proposed:** the screen inventory is part of the spec, not a new input of the UI steps. A person approves it at the
  spec gate, and the UI steps stay as they are.
- **Proposed:** the first stage is the `proposal` step, not `design`: it already reads the project.

## Order

B-556, B-557, B-558 and B-559 first: they carry the person's specs and design resources to the sessions, and
B-550 carries further stylesheets. Then B-562, then B-551. Each starts after the one before is merged and its pin
has moved.

## Notes

- A smoke of this graph in the umbrella's `scripts/` is made by hand, in its own pull request.
- B-560, a fidelity check of further components, is not needed for this to run. Until then nothing compares an extra
  component with the company's reference.
