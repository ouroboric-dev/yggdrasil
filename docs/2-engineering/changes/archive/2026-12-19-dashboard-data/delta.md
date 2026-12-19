---
title: Delta for the run view's usage and its two write routes
status: implemented
date: 2026-12-19
related: [proposal.md, tasks.md, ../../../specs/2026-12-09-graph-editor-watch.md]
style: spec
---

# Delta: the watch spec §3.5, §3.7, §3.8 and §5

**As built (2026-12-19).** Folded into [the watch spec](../../../specs/2026-12-09-graph-editor-watch.md). Two rules differ from
what was first written: a session replayed by a resume is not a case (the engine does not replay session lines), so a
line whose `seq` was already counted counts once; and a session the view places nowhere is counted in the total but has
no field, so the sum of the placed usage is at most `run.usage`. The server's section is §3.8 and §5 of the watch spec.

## §3.5 `ygg.run-view/v1`

**Added**, to `RunViewRun`, `RunViewNode`, `RunViewItem` and `RunViewTask`:

> Each MAY carry `usage`, the Gungnir `Usage` (tokens, `turns`, `compactions`, `cost_usd`, `cost_estimated`,
> `billed_usd`) with `sessions` and `local_sessions`. Odin MUST omit it when no session is placed there. A node's
> usage MUST be the sum of its runs', a task's the sum of its nodes' and items', and the sum of every placed usage
> plus the usage of `unplaced` MUST equal `run.usage`. A session whose ledger lines a resume replays MUST count once.

**Added**, to the nodes of a loop:

> A loop's view MUST give a node `<loop>-implementer` and a node `<loop>-checks`, each with `state`, `time`, `runs` and
> `last`, from the ledger's events for them, as it gives each reviewer.

## §5 The server

**Modified.** "The page changes nothing" becomes: the page changes nothing except through the two routes below.

**Added:**

> `POST api/approve?run=<id>` and `POST api/reject?run=<id>` MUST start `ygg approve` or `ygg reject` as a detached
> process and answer `202`. The body MUST name the gate; the server MUST refuse (`409`) a gate that is not the
> pending one, a run with no gate waiting, and a run whose lock another process holds. A reject with no reason MUST
> be refused (`422`). A request from another origin, or one that is not `application/json`, MUST be refused (`403`).
> Each answer MUST validate against its schema before it is sent.
