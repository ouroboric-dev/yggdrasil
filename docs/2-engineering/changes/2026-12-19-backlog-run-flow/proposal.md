---
title: A backlog item to a merged change, with the founder only at the gates
status: draft
date: 2026-12-19
related: [tasks.md, ../2026-12-19-guardrail-stop/proposal.md, ../../../3-using/operations/first-change-on-yggdrasil.md, ../../../1-product/design/2026-12-11-change-graph-design.md]
style: direction
---

# Change proposal: a backlog item to a merged change

## Bottom line

The factory can now change its own code and stop when a change touches a guarded path. Three manual steps still sit
between a backlog item and a merged change:

1. **Writing the brief.** The change graph takes a change request. B-314's was written by hand, for a benchmark. About
   360 backlog items are open, and each already says where, what is wrong and how to fix it.
2. **Starting the run.** A run needs a fresh clone, a config and the right flags, every time.
3. **Turning the run into pull requests.** A finished run leaves its commits in a clone. Nothing pushes them.

This change closes the three with tested scripts in `ouroboric/scripts`, and changes no Odin code. The founder is
then needed at the approval points of the graph, at the guardrail stop and at the merge of each pull request.

## What changes

1. **`backlog-brief.sh B-nnn`** writes a brief from the item: the item's own text, and a fixed preamble that says
   what a run may do (one module, test first, no guarded path without the stop). It refuses an item that is done, or
   whose `Where` does not resolve to one leaf. `--list` prints the open items that pass, with their leaf.
2. **`ygg-backlog-run.sh B-nnn`** makes a fresh clone of `ouroboric` at the released pin, writes the brief, runs
   `ygg run --graph voluspa/change` on the clone's `products/yggdrasil`, and prints where it stopped. It never
   approves.
3. **`ygg-run-prs.sh RUN`** turns a finished run into pull requests as `ouroboric-pr-bot`, in two phases (below).

## The two phases of the pull requests

A run leaves, in the clone, the task's commits on the leaf's `main` and, in the umbrella, three documents commits and
a commit that moves the leaf's pointer. The founder merges by squash, so the leaf's commit ids do not exist on its
`main` after the merge. A pointer to them would point at nothing.

- **Phase 1, `ygg-run-prs.sh RUN`:** pushes the leaf's commits as a branch and opens one pull request on the leaf,
  with a body drawn from the run (the proposal, the checks, the findings of the reviewers, the cost, and each
  guarded path that the founder approved at a stop). Several pull requests in one repo are stacked (the founder's
  rule, 2026-12-19).
- **Phase 2, `ygg-run-prs.sh --after-merge RUN`:** once the leaf's pull request is merged, opens the umbrella's: the
  change folder's documents from the run, and the pointer set to the leaf's merged `origin/main`. It refuses while
  the leaf's pull request is open.

## Decisions

**Proposed**, with the reason; each stands for the founder's review with this proposal:

- **The brief is made by a script, not an agent.** An agent that rewrites the item adds a model call that can drift
  from the item. The `proposal` step of the change graph already turns a brief into a proposal, and its `design`
  approval point is where the founder reads whether the item became the right proposal.
- **One leaf per run.** A change that needs two modules is two runs (the change graph design's non-goal). The script
  resolves a `Where` to a leaf by looking each path in it up in the leaves' tracked files, and refuses a
  `Where` that matches none or more than one: split the item first.
- **Where the founder sits.** `mode: unattended` with `gates: { design: stop, plan: stop }`: the founder reads the
  proposal and the plan, and the hard stops (guardrail, budget, shrink) stop on their own. Every other soft point
  passes by itself. The merge of each pull request is the last gate.
- **Two phases, not a merge style.** The alternative is to merge pull requests with a merge commit, so the leaf's
  commit ids survive. It saves phase 2 and changes how the founder merges. This proposal does not ask for that.
- **The run does not build in place.** It works in a fresh clone, as spec §15.4 requires; the clone's
  `products/yggdrasil` is at the released pin, so the process that runs is the released one.
- **No operator in a script.** The founder's folders and accounts come from the environment or a gitignored
  `scripts/orgs/local/`, never from a committed file (the umbrella's rule 9).

## Goals, non-goals and anti-goals

**Goals.** `backlog-brief.sh --list` names the items a run can take. One command starts a run on an item. One command
turns the finished run into a pull request on the leaf, and a second, after the merge, into the umbrella's.

**Non-goals.** A queue or a scheduler of items. A run across two leaves. An agent that picks the item. Any change to
Odin, Gungnir or the graph. Merging: the founder merges, and the scripts never arm auto-merge on anything but the
default branch (`pr-open.sh` already does this).

**Anti-goals.** A script that approves a gate. A pull request that hides a guarded path the run changed. A pointer
pull request that points at a commit that is not on the leaf's `main`. A brief that carries more than the item.

## Risks

- **A `Where` with no usable path** (by a rough count, about 50 of the 360 name no leaf at all). They are refused, and listed, so
  they can be fixed in the backlog.
- **The first runs go wrong in ways the smoke did not show.** The pilot (BR-T06) runs on the local models, for no
  money, on the smallest item that passes, before a paid model is used on any.
- **A pull request body copies run text into a public repo.** It carries only text from the repo's own files and the
  run's documents. The scripts add no path, name or setting of the operator.
