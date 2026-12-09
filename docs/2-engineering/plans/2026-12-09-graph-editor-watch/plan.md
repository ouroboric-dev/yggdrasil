---
title: Graph editor plan, slice 4 (watch)
status: implemented
date: 2026-12-09
related: [tasks.md, ../../specs/2026-12-09-graph-editor-watch.md, ../../../1-product/design/2026-12-09-graph-editor-watch-design.md, ../2026-12-08-graph-editor-see/plan.md]
style: spec
---

# Graph editor plan, slice 4 (watch)

**Goal:** `ygg graph`, started in a project, lists its runs and shows a picked run on the map of the pack it
pinned: each node's state and time, each loop's attempt, each gate's rejections, the tasks, the items and the
sessions that run now. The page asks again while the run is live, and changes nothing.

**Spec:** [2026-12-09-graph-editor-watch.md](../../specs/2026-12-09-graph-editor-watch.md). **Design:**
[2026-12-09-graph-editor-watch-design.md](../../../1-product/design/2026-12-09-graph-editor-watch-design.md).

## Order

```text
GW-T01 gungnir: the run view and run list documents                      (no dependency)
GW-T03 odin: the fixture runs                                             (no dependency)
GW-T01 ─────────────────► GW-T02 gleipnir: the session tool knows the two contracts
GW-T03 ─────────────────► GW-T04 odin: the place of a name
GW-T01, GW-T02, GW-T04 ─► GW-T05 odin: the run view
GW-T05 ─────────────────► GW-T06 odin: the live read and the run list
GW-T06 ─────────────────► GW-T07 odin: the routes and the flags
GW-T07, GE-T23 ─────────► GW-T08 odin: the list of runs, the top line and the refresh
GW-T08 ─────────────────► GW-T09 odin: the run on the map
GW-T09 ─────────────────► GW-T10 odin: the tables, the waiting gate and what runs now
GW-T10 ─────────────────► GW-T11 founder: the check by hand, the how-to and the pointers
```

**The pins.** Odin pins Gungnir's commit, and Odin's guard
`TestTheSessionToolOfThePinnedGleipnirKnowsTheContractsOfThePinnedGungnir` holds the session tool's table of
Gleipnir to Gungnir's `Contracts()`. So the pins move as in slice 1 (GE-T03, GE-T03b): GW-T02 moves Gleipnir's pin
of Gungnir to GW-T01's merged commit, and GW-T05 moves Odin's pins of Gungnir and Gleipnir together, to GW-T01's
and GW-T02's merged commits. GW-T03 and GW-T04 need no new type, and do not move a pin. GW-T11 moves the umbrella's
submodule pointers of `gungnir`, `gleipnir` and `odin`.

**Odin's pull requests.** Each Odin task is one pull request, opened in the order above. When the one before is not
merged yet, the next one is stacked on its branch, and says so; the founder allowed stacked pull requests on
2026-12-09. A pin that must name a commit that is not merged yet names the pushed commit of the branch, and moves to
the merged commit before its pull request is merged. GW-T03 to GW-T07 touch no file of the page, so they can start
while the stages of slice 1 are built.

**The page tasks start after the stages.** GE-T22 (Fit) and GE-T23 (stages) are built on the Odin branch
`ge-stages` and are not merged yet. GW-T08 to GW-T10 draw on the stages, so they depend on GE-T23. GW-T08 starts
from `ge-stages`, or from `main` once GE-T23 is merged, and its pull request is stacked on the pull request of
GE-T23 until that one is merged. GW-T09 and GW-T10 stack on GW-T08 in the same way.

## Global constraints

From the spec, word for word:

- Every task starts from its leaf's `origin/main`, on a branch, test first, and ends with a pull request opened by
  `scripts/pr-open.sh`. No agent merges. (A stacked pull request, as above, starts from the branch it stacks on.)
- No new Go dependency. No build step for the page. (spec §2)
- The server only reads. It takes no lock of a run, and it writes no file in the project. (spec §5)
- In a run folder, the model opens `run.json`, `ledger.jsonl` and the one file of `gates/` that the last
  `gate_pending` of the waiting node names, when the run waits. It stats `lock`. It opens no other file and lists no
  other folder. (spec §3.7)
- The model reads `graph_dir` only through slice 1's reader: `graphmap.GraphText` and `schema.ParseGraph` for the
  graph, and `graphmap.Build` for the map. It reads no other path that a file of the run names. (spec §3.7)
- The rules read the run's own state and the graph. They do not guess a task from a prefix alone, as
  `metrics.taskOf` does. (spec §3.3)
- Nothing writes to the run, and the page holds no rule of a run. (spec §1)
- The page writes every name, note, reason and gate text with `textContent`. (spec §3.10)
- `ygg metrics` calls it, and gives what it gives today. (spec §3.4, of `metrics.Clock`; `ygg status` and
  `ygg metrics` print what they print today)
- Docs, plans and fixtures name no operator and no real company.

## Risks

| Risk | What happens | Answer |
| --- | --- | --- |
| The fanout fixture needs a UI realm, a design input and valid outline, recipe and screen documents | GW-T03 takes long, or its fanout run fails for a reason of the setup | GW-T03 copies the documents of the engine's fanout tests (`joinParts`) into `runviewtest/testdata`, and a test of the helper validates them before the run. If the setup still fails, the task stops and asks the founder; it does not hand-write a ledger |
| The rules of spec §3.4 miss a path of the engine the fixtures do not hold (a retry, a resume, an `Unexpand`) | A node shows a wrong state or time | A name with no place is listed, never dropped. The `Resumed` and `Cut` fixtures hold the commonest paths. The founder's check on a real run (GW-T11) finds the rest, each a task or a backlog line |
| The page tasks build on `ge-stages`, which may change before it is merged | GW-T08 is rebased, or redone in part | GW-T08 starts only once GE-T23's pull request is approved. GW-T03 to GW-T07 go first |
| Exporting `metrics.Clock` changes a figure of `ygg metrics` | Records of runs differ from those before | The move changes no code but the name. The time tests of `internal/metrics` are the guard, and GW-T05 changes none of them |
| A long ledger, asked every 3 s | The server reads megabytes each time | The incremental read of spec §3.7, held by GW-T06's test that counts the bytes read |
| GW-T05 is the largest task | Its review takes long | Its rules are a function of the state and the lines, with no file, tested on hand-made ledgers; the fixtures test the whole |

## Review focus

Inputs a person may meet that the criteria of the spec do not cover yet. Each has a test in its task.

1. **A run whose pack was edited after it started, with a node renamed.** The page says the pack changed, draws the
   map of today, and lists the old node's lines under what has no place. Test: GW-T05,
   `TestAChangedPackIsSaidAndItsLostNamesAreListed`.
2. **A run killed in a session and resumed.** The killed session's run ends `stopped`, the time stopped counts the
   gap, and no session from before the kill shows as running. Test: GW-T05, `TestAResumedRunHasNoGhostSession`.
3. **Text an agent wrote that looks like markup or holds control characters** (`<script>`, a right-to-left mark, a
   terminal escape) in a summary, a reason or a gate file. The view cleans each one-line text and keeps the gate's
   text whole; the page writes both as text. Test: GW-T05, `TestTextFromTheRunIsCleanedOrKept`; GW-T10,
   `TestRowsKeepTextAsText`.
4. **Two tasks whose slugs extend each other** (`t1` and `t1-a`). Each name is placed on its own task, where
   `metrics.taskOf` takes the longest slug. `plan.Expand` refuses tasks whose names would meet, so every name it
   makes has one place. Test: GW-T04, `TestASlugThatExtendsAnotherIsPlacedOnItsOwnTask`.
5. **A tab left open overnight.** The run ends: the page stops asking. The server is stopped: the page shows the
   error, keeps the last view, and asks again at the same pace. Test: GW-T08, `TestTheRefreshStopsAndSurvives`.
