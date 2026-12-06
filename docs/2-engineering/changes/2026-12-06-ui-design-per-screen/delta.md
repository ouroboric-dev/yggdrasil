---
title: Delta for the UI design one screen at a time
status: accepted
date: 2026-12-06
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../2026-12-05-screen-model/delta.md]
style: spec
---

# Delta: v0 spec §4.2, §7.1, §7.4 and §9.4

Written for option A of the proposal. The founder accepted it on 2026-12-06; UI-D00 folded it into the v0 spec.

## §4.2 The web realm graph

**Modified**, **ui-design**: the stage is no longer one agent. It is three nodes, and the name `ui-design` is the
node that joins them, so the nodes that read it (`ui-gate`, `ui-docs`, `plan`, the implementer and the reviewers)
keep their inputs.

- A graph with a UI design stage MUST NOT give one agent session the whole `ygg.ui/v1`. A graph that does MUST fail
  the check of `voluspa`'s tests, and the shipped `software` graph MUST NOT.
- **ui-outline** MUST be a scratch agent, with the condition `when: ui-realm`, that declares `spec`, `design_input`,
  `earlier_ui`, `decisions`, `rejection` and `date`, and answers with `ygg.ui-outline/v1`. The outline MUST hold: the
  title, the slug and the summary; for each screen its id, name, address, purpose, at most 2 failure states (each with
  id, name and the `requirement`) and the names of the product's own components it uses; the flows; the `shell` (the
  frame and navigation that every prototype repeats); and the names and purposes of the product's own components.
- Odin MUST check the outline before any later session of the stage: screen ids and addresses obey the rules of
  **Addresses** and are unique; every flow names screens of the outline or `#existing-<id>`; every component a screen
  names is in the list; each state has a requirement. A failed outline MUST go back to its session once with the
  reasons.
- **ui-recipes** MUST be a scratch agent that declares `spec`, `design_input`, `earlier_ui`, `ui-outline` and
  `rejection`, and answers with `ygg.ui-recipes/v1`: one recipe for each component of the outline, and no other. A
  component that the product has MUST keep its name and recipe unless the spec needs a change, which `notes` MUST
  say. Odin MUST refuse a recipe that is not made of the tokens of the design input, with the same check as for
  `ygg.ui/v1`.
- **ui-design** MUST be a node of the kind `fanout`: it runs the one scratch agent node of its body once for each
  screen of `ui-outline`, and Odin joins the answers. The body declares `design_input`, `ui-outline`, `ui-recipes`,
  `earlier_ui`, `rejection` and `date`, and answers with `ygg.ui-screen/v1`: the screen's id, layout, sections, base
  and product components, prototype, and the prototype of each state of the outline.
- A screen session MUST NOT add or change a recipe, a screen, an address or a state. It MAY answer `blocked`; the node
  MUST then stop for a person and name the screen. Its `earlier_ui` section MUST hold only the earlier screen of its
  id (with its prototype file) and the recipes of the outline's components.
- Odin MUST join the parts into `ygg.ui/v1` in the order of the outline: the outline's fields, the recipes, and for
  each screen the outline's id, name, address, purpose and states with the session's other fields. It MUST then run
  the checks that a one-session `ygg.ui/v1` meets, on the whole. A join that fails MUST name the screen and the
  rule, and the screen MUST be asked again alone, up to the node's `attempts`.
- The joined design MUST be the output of node `ui-design`. The same parts MUST give the same `ui.json`, `ui.md` and
  prototype pages, whatever order the sessions finish in.

**Added**, the node kind **fanout**:

- A `fanout` node MUST name `over` (the list `screens` of an earlier agent node's typed output), `assemble` (the
  contract it yields: `ygg.ui/v1`), and a body of one scratch agent node. It MAY set `parallel`, a whole number from 1;
  the default is 1.
- Odin MUST run the sessions inside the one node, at most `parallel` at a time, each in its own scratch workspace.
  `Position`, gates and `back_to` MUST keep their meaning.
- Odin MUST write each session's answer in the run folder when the session ends. A resume MUST run only the items
  that have no kept answer. A fresh run of the node MUST NOT use kept answers of another run of it.
- The run's state, ledger and usage MUST be written under a lock. Caps (§7.4) MUST be checked before each session
  starts. A session MUST NOT start when a cap is reached; sessions already running MAY finish, and their usage counts.
- A fanout with an empty list MUST fail the node and say so.

## §7.1 The approval points

**Modified**, **The UI gate**: nothing about the page, the choices or the files changes. The gate's `reruns` MUST name
`ui-outline`, so a rejection runs the three stages again with the reason as `rejection`.

## §7.4 Budget cap

**Added**: the nodes of the UI design stage MUST each set `max_tokens` and `max_turns`; the screen node's limits are
for one session. A session stopped by `max_tokens` fails that screen only, with the failure kind `token-limit`, and
is asked again alone within `attempts`. A graph MAY give the screen node its own role, so that its reasoning is set in
`factory.yaml` apart from the planner's.

## §9.4 Pack layout

**Modified**: the prompts of the stage are `ui-outline.md`, `ui-recipes.md` and `ui-screen.md`. `ui-screen.md` MUST say
that the session designs one screen and no other, that the shell and the recipes are given and fixed, and that it
writes no `style` attribute, script or link and uses only the classes and recipes it is given, as `ui-design.md`
says today. Every other rule of the prototypes in that prompt MUST be kept.

## Compatibility

- **Approval points, modes, sandbox:** none added, removed or loosened.
- **Operators:** nothing to set for the default (`parallel: 1`). A project run before this change behaves as before at
  the gate and in `ui.md`.
- **Version skew:** `gungnir` (contracts, node kind), then `odin` (join, engine), then `voluspa` (prompts, graph). An
  older Odin refuses a graph with `fanout`.
