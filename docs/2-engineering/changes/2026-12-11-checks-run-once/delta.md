---
title: Delta for a commit's checks running once
status: accepted
date: 2026-12-11
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: v0 spec §4.5, §13 and §18

The founder approved the proposal on 2026-12-11, with the answers in its Decisions. The v0 spec holds this delta since
CO-T00 folded it, with the new graph `software-checks-once` of the Decisions (Q1) named in §4.5 and the decision log.

## §4.5 The merge gate

**Modified**, step 3 (quoted without its list number).

Was:

> **Re-run the checks** on the result. For a leaf merge, run ladder rungs 1–5. For a pointer move,
> run rungs 1–5 and the umbrella's acceptance tests.

Becomes:

> **Re-run the checks** on the result. For a leaf merge, run ladder rungs 1–5. For a pointer move,
> run rungs 1–5 and the umbrella's acceptance tests. Since 2026-12-11, a node may say that a check that passed on a
> commit is not run again on that same commit. A `merge` or `pointer` node's `recheck` is `always` (the default, the
> rule above) or `changed` (the rules below). The graph `software-checks-once` says `changed` on its `land` and
> `move`; every other graph keeps `always`:
>
> - A leaf merge whose node says `recheck: changed` MUST NOT run its rungs again when all of these hold: the merge made no new commit; every rung of
>   its list has a passed record of this run on that commit; and each record was made with the same leaf `main`,
>   realm pin, design input and consumed contract as now, less than 24 hours ago. Otherwise it MUST run every
>   rung, not only the ones without a record.
> - A pointer move whose node says `recheck: changed` MUST NOT run rungs 1–5 when it moves to the commit that this run's leaf merge checked and
>   landed. Otherwise it MUST run them. It MUST always run the umbrella's acceptance tests.
> - A record is Odin's, in the run's state, and is written only for a rung that passed. A rung that failed, a
>   record of another run, and a run saved before this rule have none.

**Added**, after the list:

> When the gate does not run a rung again, it MUST still pin the merge to the checked commit (step 4), and the
> ledger's `node_finished` line MUST name the commit, the loop node and the attempt the checks passed in. No
> `check_result` line is written for a rung that did not run.

## §13 Testing the factory

**Added**, to the unit tests' list, after "the merge gate: a head that moved after review MUST abort":

> - the merge gate: a node with `recheck: always`, or with no `recheck`, runs every rung;
> - the merge gate with `recheck: changed`: a land that makes no new commit, with a passed record of every rung, runs no rung; a land
>   whose `main` moved runs every rung; a missing, failed, stale or mismatched record runs every rung;
> - the pointer move with `recheck: changed`: a move to the commit the merge gate landed runs the acceptance tests and no rung; a move to
>   any other commit runs both.

## §18 Decision log

**Added**, a row:

| Decision | Chosen | Main alternatives |
| --- | --- | --- |
| A commit's checks run once (2026-12-11, the founder; checks-run-once Q1 to Q4; backlog B-380) | a node's `recheck: changed` keeps the loop's passed checks for the same commit, `main` and inputs, for 24 hours; otherwise it runs them all; the pointer move always runs the acceptance tests; `always` is the default; a new graph, `software-checks-once`, says `changed`, so it can be run beside `software`, which keeps `always`; the `node_finished` line's note says the checks were not run again; no engine switch | every gate runs every check again; Odin's rule for every graph; only the missing checks run; `changed` in the existing graphs; a new ledger event; an engine switch |
