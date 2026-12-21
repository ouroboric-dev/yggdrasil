---
title: Multi-leaf changes design doc
status: draft
date: 2026-12-21
related: [../roadmap.md, ../../2-engineering/backlog.md, ../../5-research/2026-12-20-change-graph-shapes-by-task-size.md]
style: direction
---

# Multi-leaf changes design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Sonnet 5.5), from a conversation held 2026-12-21 |
| **Within** | the engine and the realms: Odin plans and runs, Gleipnir holds the sandbox, the realm holds the check scripts |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

## 1. Summary

A run of the change graph works on one leaf. The backlog's brief says "change one module" and refuses an item whose
Where names two. A large change often needs several leaves, and the factory cannot do it: on 2026-12-20 the fourth task
of B-494 needed a field in Gungnir's record schema, and the run in Odin could not add it.

This design lets one request name several leaves, and runs them as an ordered chain. Each leaf is built and checked on
its own, as today. The chain runs the leaf the others depend on first and stops with its pull request. After a person
merges it, the factory moves the next leaf's pin to the merged commit as a change of its own, and carries on with that
leaf. A person decides at the start (the request) and at the end of each leaf (the pull request).

## 2. Intent

**Decided.** The factory should run big tasks through its graphs, and changes are sometimes needed in several places. A
rule of one leaf per run does not serve that. A person asks for the work at the start, and a person reviews each pull
request before it merges: those two are the human in the loop.

## 3. Goals, non-goals, anti-goals

### Goals

- One request, one proposal and one plan can name more than one leaf, and the factory carries them out in order.
- Each leaf's work ends in a pull request that a person reviews and merges, as now.
- The step between two leaves, the pin move, is done by the factory, not by hand.
- The backlog runner accepts an item whose Where names several leaves.

### Non-goals

- Building a leaf against a sibling's code that is not merged. That is the next section's constraint, and this design
  keeps it.
- Merging or approving a pull request. A person does both.
- Changing the graph's other stages, the checks or the models.

### Anti-goals

- A run that edits the checks, prompts or graphs that judge it without a person's request for exactly that change.
- A chain that passes a leaf's pull request on, unreviewed, because the next leaf is waiting.

## 4. What is there today

- **Each leaf is a Go module of its own.** The Go realm builds and checks it with `GOWORK=off`, and its siblings are
  pinned by version in `go.mod`, with no `go.work` and no `replace`. The realm's implementer prompt says: a change that
  needs a sibling's new code cannot be built here; the sibling changes and is released first, then this leaf moves its
  pin in a change of its own.
- **The graph already allows several leaves.** The change graph's design says a change touches the leaves the project has,
  the plan's tasks each name a leaf layer, and the land and pointer-move steps run per task in that task's leaf. The
  script that opens pull requests already opens one per leaf in a run.
- **The brief forbids it.** `scripts/backlog-brief.py` writes "change one module, do not edit another leaf, a library, a
  realm or the umbrella" into every brief, and refuses an item that does not resolve to one leaf. The proposal then
  stops with `external-input` for an item that needs a second leaf.
- **A pin is moved by hand.** Pull requests such as "go.mod: gungnir at the merge commit" are made by a person after the
  sibling merges.
- **A realm or a library is pinned for a run.** Odin refuses to resume a run when the realm changed since it started,
  because the run's prompts and checks are then not the ones it began with. Changes to a realm or Voluspa have been made
  by hand (B-495, B-500, B-506), because they are not leaves of the project.
- **Evidence.** B-494's task 4 stopped for a field in Gungnir's schema. B-499 (a run's name) spans Odin and Gungnir.

## 5. The design

### 5.1 A request names its leaves

**Proposed.** The brief's rule becomes: the item names the leaves it touches, in the order of their dependencies, and the
proposal confirms them. The runner no longer refuses an item with several leaves; it refuses one whose leaves it cannot
order, or that names a path outside every leaf, a library or a realm (5.5).

### 5.2 The plan is grouped by leaf and ordered

**Proposed.** The plan's tasks already carry their leaf. The plan gains an order of leaves, derived from the leaves' pins
(a leaf comes after the siblings it requires), and the plan check refuses a task that needs a sibling's new code before
that sibling's tasks. The tasks of one leaf are a segment of the plan.

### 5.3 A segment ends with a pull request, and the chain waits

**Proposed.** When a segment's last task has landed, the run stops at a gate called `leaf-done`, naming the leaf and
what landed. The pull request script opens that leaf's pull request, as it does today. The run goes on when a person has
merged it and says so (`ygg resume`, or the dashboard's Resume). The gate is a person's decision and is never passed
automatically.

### 5.4 The pin move

**Proposed.** Before the next segment, the factory brings the next leaf's `go.mod` to the merged commit of the leaf it
required: `go get` of that commit and `go mod tidy`, committed as a change of its own with the leaf's checks run on it.
It is a step the engine makes, not a task an implementer writes, so the implementer's rule against `replace` and
`go.work` stays as it is. A pin move that does not build stops the run for a person.

The squash merge gives the sibling's `main` a new commit id, so the move reads the merge commit from the leaf's remote,
as the umbrella's pointer move does today.

### 5.5 Realms and libraries

**Decided.** The guard against changing a realm or a library is not wanted: a person asks for the change and reviews the
pull request.

**Proposed.** A realm or a library becomes something the project can name as a leaf, so the plan can target it. Odin's
refusal to resume a run whose realm changed stays, because it protects the run's own consistency: a run that changes its
own realm is split in two runs by this design's own rule, the realm's segment first, as for any dependency.

### 5.6 What changes where

| Where | Change |
| --- | --- |
| `ouroboric/scripts/backlog-brief.py` | accept several leaves, in order; new rules text |
| `odin` | the plan's leaf order and its check; the `leaf-done` gate; the pin move step; the project's leaf listing for realms and libraries |
| `voluspa` | the change graph's `leaf-done` node |
| `ouroboric/scripts/ygg-run-prs.sh` | open a segment's pull request at its gate; refuse a pin move without a merged sibling |
| `gleipnir` | none expected |

## 6. Approaches considered, and the order of work

1. **One run, one pull request per leaf, with the pin move done by the factory (this design).** It keeps each leaf
   isolated and reviewed. It needs engine work and a gate that waits for a person's merge.
2. **A chain of runs, one per leaf, started by a person.** It needs no engine change and works today. It leaves the
   ordering and the pin move to a person, which is what makes big tasks slow.
3. **One run that builds the dependent leaf against the sibling's unmerged commit** (a `go.work` or `replace` in the
   sandbox). It is the fastest, and it breaks the realm's rule that a leaf is checked as a module of its own: the pull
   request would hold a pin that never existed. Rejected.

**Order.** Step 1, by hand and now: B-499 is run as two runs (Gungnir's field, then Odin). Step 2: the brief rule and
the plan's leaf order. Step 3: the `leaf-done` gate and the pin move. Step 4: realms and libraries as leaves. Each step
is its own backlog item and its own run, and each is tested on a real two-leaf change.

## 7. Open questions

- **What does `ygg resume` do after a merge?** The run's clone holds the segment's commit, and the leaf's remote now has a
  squash commit with another id. The run has to bring the leaf to the remote's `main` before it goes on, as the
  umbrella step of the pull request script does.
- **How are two leaves that depend on each other handled?** A cycle between two leaves has no order. Refuse it.
- **Does a chain share one budget and one ledger?** Proposed: one run, so one ledger and the existing caps.
- **What does a run that changes its own realm do?** The resume refusal stays, so the realm's segment is a run of its own and
  the next segment starts as a new run after the realm merges. Say so in the proposal.

## 8. Success

- A request that names Gungnir and Odin runs as one plan: Gungnir's segment ends in a pull request, a person merges it,
  Odin's pin moves to the merge commit, and Odin's segment ends in its own pull request.
- B-499 is done that way with no hand-made pin move.
- No leaf is ever built against a sibling's code that is not merged, and no pull request is merged by the factory.
