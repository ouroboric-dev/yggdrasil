---
title: A step's turn cap is a parameter
status: implemented
date: 2026-12-10
related: [delta.md, tasks.md, ../../specs/2026-12-09-process-library.md]
style: direction
---

# Change proposal: a step's turn cap is a parameter

## Bottom line

Every step's turn cap is written in its manifest today, and nothing at run time can change it. One reviewer
session in ten reached its cap of 20 turns in the rebuild run. This change makes the cap a parameter that an
operator sets per run or per project:

1. **Each step of Jormungandr and its loop `implement` expose a parameter `turns`** that sets `max_turns`, in place
   of the written field. Its default is today's cap, except for the three reviewers, which go from 20 to 30.
2. **A graph parameter's path may reach a reviewer of a loop**, as it reaches a parameter of a used part today:
   `tasks.implement.quality.turns`. The resolver gave reviewers their defaults only.
3. **The graph part `voluspa/software` (`graphs/software/` in voluspa) exposes one graph parameter per step**,
   `<step>-turns`, so `ygg run --set quality-turns=50` and `factory.yaml`'s `params:` change it with no file of a
   library edited.
4. **The legacy pack (the folder `software/` in voluspa) keeps written caps**, equal to the new defaults: its three
   reviewers go to 30.

The founder chose this on 2026-12-10, over two others (below). No approval point, sandbox rule, input or output
changes. A run's process record lists each cap with the layer that gave it, and its fingerprint changes with the
value, as for any parameter.

## Why

The facts are from the rebuild run `20261209-014714-8f75c8` (25 of 27 tasks), as the other session counted them from
its ledger lines "reached its turn cap (20 turns) before handing back its output":

- 17 reviewer sessions reached the cap and were refused: quality 8, simplicity 5, spec-compliance 4. Three more
  ended at exactly 20 turns. About 180 ended under the cap. The 90th percentile of those that ended is 15 to 17.
- A refused session is billed (about $0.2) and asked again, so a higher cap costs less than the retries.
- The implementer's longest session took 23 turns (cap 60) and never reached it.
- How long a reviewer would have needed is unknown: the cap cut it. The founder expects some steps to need up to
  100 turns. A parameter lets a run try that without a new version of a library.

## The design

### The parameter of a step and of the loop

Each of the 12 steps and the loop `implement` drops its written `max_turns` and declares:

```yaml
params:
  turns: { kind: count, default: 20, min: 1, max: 200, sets: max_turns }
```

`default` is the step's cap today (design 30, spec 40, conformance 15, plan 40, reuse-review 15, ui-outline 25,
ui-recipes 25, ui-screen 30, retro 40, implement 60), and 30 for spec-compliance, simplicity and quality. A field a
parameter sets is not also written in its part (spec §3.5), so the written field goes.

### A graph parameter reaches a reviewer

Spec §3.5 lets a `sets` path end at a parameter of the part a use names (`tasks.implement.attempts`). A reviewer of a
loop is no use: the loop lists its steps, and the resolver resolved each with its defaults only. The change adds one
form of path: the path of a use of a loop, a reviewer's id, then a parameter of that reviewer's step
(`tasks.implement.quality.turns`). The process record already files a reviewer's values under that path.

A loop's reviewers can be a parameter's value (`reviewers`, kind `steps`), so a path may name a reviewer that the run
does not hold. A path to an id that is none of the loop's own reviewers is a typo, and is refused. A path to one of
them that the run's `reviewers` value removed is skipped when its value is the graph's (a default), and refused when
the operator gave it (`--set` or `factory.yaml`): "--set simplicity-turns: the loop tasks.implement has no reviewer
simplicity in this run (its reviewers: quality, spec-compliance)". Without the skip, a graph that exposes a
reviewer's cap could not run with that reviewer removed. A `with` of a use still names only the used part's own
parameters.

### The graph's parameters

`voluspa/software` declares 13 graph parameters, `kind: count`, `min: 1`, `max: 200`, each default the step's:
`design-turns`, `spec-turns`, `conformance-turns`, `plan-turns`, `reuse-review-turns`, `ui-outline-turns`,
`ui-recipes-turns`, `ui-screen-turns`, `retro-turns`, `implementer-turns` (the loop's own `turns`),
`spec-compliance-turns`, `simplicity-turns`, `quality-turns`. The UI steps are reached through the include of
`voluspa/ui-design`, which has no id, as spec §3.5 allows.

### What stays

- The ledger line of a session at its cap keeps naming the cap and the turns used ("reached its turn cap (N
  turns)"), with N the value the run used. The other session counts cap hits from those lines.
- The legacy pack has no parameters. A run of `--graph software` uses its written caps.
- The parts still resolve to the legacy graph field for field (spec §3.12, criterion 1), defaults against the
  written caps.

## Options the founder did not take

- **Defaults only.** Each step exposes `turns`, no graph does. A change of a cap means a new version of
  Jormungandr or a run with `--library`. No resolver change, and no cap set per run.
- **`--set` reaches any part's parameter by path** (`--set tasks.implement.quality.turns=50`), with nothing
  declared in the graph. The most open, but a graph no longer says what an operator may tune, which spec §3.5 rests
  on, and the change of the spec is larger.

## Coordination

The other session's SB-T07 (reviewers in order, through `jormungandr.Switches()`) touches the loop's reviewers in the
legacy pack's `software/graph.yaml` in voluspa, and Odin's loop. It has not started. Whichever pull request opens
second stacks on the first, and its author tells the other first. The other session drops its items "reviewer
max_turns 20→30, mirrored" and "a per-role max_turns in factory.yaml" from its backlog: this change covers both.
