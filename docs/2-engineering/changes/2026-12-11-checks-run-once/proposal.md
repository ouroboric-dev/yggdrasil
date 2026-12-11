---
title: A commit's checks run once
status: accepted
date: 2026-12-11
related: [delta.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../2026-12-10-reviewers-side-by-side/proposal.md]
style: direction
---

# Change proposal: a commit's checks run once

## Bottom line

After a task's loop passes, two steps run every check of the leaf again: land, which puts the work on the leaf's
`main`, and the move, which records the new commit in the project. In the last paid run they almost always checked the
exact commit the loop had just checked. That cost about 4.4 minutes a task and found no fault in the work.

With this change, Odin writes down which checks passed on which commit, and what else those checks read. Land skips
the checks only when it lands that same commit and nothing else they read has changed. Otherwise it runs them all, as
today. The move runs the leaf's checks only when it moves to a commit that land did not just check. It always runs the
acceptance check.

This changes a MUST of the v0 spec (§4.5, "re-run the checks"). The merge gate keeps its purpose: what lands on `main`
is a commit whose checks passed against the `main` it lands on. The founder approves or rejects this here (backlog
B-380).

## Decisions (the founder, 2026-12-11)

The founder approved the proposal with these answers to its questions:

- **Q1: a setting in the graph.** A `merge` node and a `pointer` node take a field `recheck`, with two values:
  - `always`: every check runs again, as before this change. A node without the field means `always`.
  - `changed`: the rule of this proposal. Land skips its checks on the commit the loop checked, and the move skips the
    leaf's checks on the commit land landed.

  The existing graphs do not change. A **new graph**, `voluspa/graphs/software-checks-once` (`name:
  software-checks-once`, `version: 0.1.0`), is a copy of the library graph `voluspa/software` whose `land` and `move`
  say `recheck: changed`. Its header comment records where it came from: `voluspa/software` at the Voluspa commit it
  was copied from, and why (B-380). `voluspa/software` and the legacy pack keep running every check, so the founder can
  run both graphs on the same brief and compare them, then keep the better one. The tree design (§10) says the same: a
  change adds a new graph, so the old one keeps working. The field is a Gungnir schema change, made first, with the
  process-library session told before it opens.
- **Q2: 24 hours.** A record older than that does not count.
- **Q3: a note.** The `node_finished` line's note says the checks were not run again, and on what they stood.
- **Q4: the field is the switch.** A graph that wants every check run again sets `recheck: always`, or leaves the field
  out. No engine switch is added.

The name `recheck` and the default `always` are the session's call: a node keeps today's behaviour unless its graph
asks for the new one.

## Why

- **The repeats cost time and found nothing.** In run `20261209-014714-8f75c8` (the B-338 deep dive), land merged the
  loop's last checked commit 33 times out of 33. The move moved the pointer to that same commit 27 times out of 27.
  Their checks took 64.7 and 54 minutes, about 4.4 minutes a task.
- **Their only failures were the sandbox's.** The repeats failed 4 times, each on a name lookup, and each sent a task
  back for a new attempt: T006, T011, and T012 twice. That cost 51 minutes and $2.09 (B-295, B-322).
- **Within one run, land is nearly always a fast-forward.** A run builds its tasks one after another on one branch per
  leaf (`LeafRecord.Branch`). Only a land of that branch moves `main`. So when the next task lands, `main` is still an
  ancestor of the branch. The merge step (`odin/internal/merge/merge.go`, `Land`) makes no new commit, and the checks
  run on the commit the loop checked.
- **Land and the move run a weaker copy of the checks.** The loop runs each check typed, gives the web contract check
  the API leaf's contract, and gives the capture check the task's screens (`odin/internal/engine/loop.go`, `Check`).
  Land and the move run the same list untyped, with neither input (`runChecks` in `odin/internal/engine/engine.go`).
  At the move, `main` already points at the commit being checked. The checks that compare with
  `git merge-base HEAD refs/heads/main` then see an empty change: the TDD rule, the protected files, the screen
  model's mark and the contract's list of changes (`midgard-react/devcontainer/checks/web-tdd.sh` and the others).
  Those rungs judge nothing there.
- **A check that a sandbox service fails is not retried at land.** Land's checks are untyped, so the `service` kind
  (§9.5) is never read there. A failure sends the work back as the implementer's fault. Running fewer of them avoids
  that; B-322 fixes the cause.

## What a record is

When a check of the loop's ladder passes, Odin writes a record of it in run.json, with the leaf's other run facts
(`LeafRecord`). A record holds:

| Part | Why it is in the record |
| --- | --- |
| the check's name | land needs a passed record for every check of its list |
| the leaf commit it ran on | the commit is what lands |
| the commit of the leaf's `main` when it ran | `tdd`, `boundaries`, `contract` and the protected-files step compare with `main` |
| the realm's pinned commit | the check's script and its sandbox image come from it |
| the design input's hash | `tokens` reads the design copy (`YGG_DESIGN_SHA256`) |
| the commit of the consumed API leaf, as the project records it | the web `contract` check compares with that leaf's contract |
| the time it ended | `deps` and `security` ask advisory services, whose answers change over time |

The record belongs to the run. A record of another run, or of a run saved before this change, does not exist, so
the checks run. Odin keeps only the records of the leaf's last checked commit, so the file stays small.

A check that failed has no passed record. A person may approve a loop whose check still fails, at its escalation.
Today the merge gate refuses that work (the operations guide says so). It still does: the failed check has no record,
so land runs every check.

## Land

Land runs as today: it locks the leaf, merges `main` into the branch, and reads the branch's head. Then Odin asks one
question: **do passed records cover every check of land's list on this head?** Each record must match on every part of
the table above, against what land would give the check now. The answer is yes only when all of these hold:

1. the merge made no new commit, so the head is the commit the loop checked;
2. the leaf's `main` is the commit it was when the checks ran;
3. the realm pin, the design hash and the consumed contract's commit are the same;
4. the oldest of the records ended less than 24 hours ago (Q2);
5. every check of the list has such a record.

If the answer is yes, land runs no check. If anything differs or is missing, land runs **every** check of its list, as
today. It never runs just the missing ones. Any doubt means the checks run.

The rest of the gate stays. Land still moves `main` only if the branch head is still the checked commit and `main` is
still the commit that was merged (`update-ref` with the old value). A head or a `main` that moved still refuses.

## The move

The move today runs the leaf's checks on the commit it moves to, then the acceptance check. With this change Odin
remembers the commit that land checked and landed (the leaf's `Landed`). The move skips the leaf's checks when the
commit it moves to is that commit. Otherwise it runs them, as today.

The move still does everything else, in the same order:

- it refuses a commit other than the one the pointer-contract gate judged (`State.Judged`);
- it builds the routing indexes (`REPOS.md`, `.ygg/impact.json`);
- it runs the acceptance check `accept` of every realm, in a snapshot of the project. That check reads every leaf, not
  just the one that moves, so it always runs;
- it checks the leaf's `.git` (`Leaf.Guard`), applies the shrink guard and commits the pointer.

The pointer-contract gate is a node of its own, before the move. It does not change.

## What it shows

- No `check_result` line is written for a check that did not run. The ledger stays a list of what ran.
- Land's and the move's `node_finished` lines say in their note that the checks were not run again, and on what they
  stood: the commit, the loop node and its attempt (Q3).
- `ygg status` shows the land's summary as today, with "checks passed in the loop" added when it skipped them.

## What does not change

- The checks themselves, their order and their scripts.
- The merge gate's lock, its merge of `main`, its pin on the checked commit, and its refusal when the head or `main`
  moves.
- Land when `main` moved: it runs every check, as today.
- The acceptance check at every move, the pointer-contract gate, the shrink guard and the `.git` guard.
- The approval points: `merge`, `pointer` and `pointer-contract` stop or pass by mode, as today.
- The existing graphs and the prompts. Land and move are Odin's own nodes (`kind: merge`, `kind: pointer`). They sit
  inline in both `software` graphs of Voluspa (`voluspa/software/graph.yaml` and `voluspa/graphs/software/graph.yaml`),
  which stay as they are. No step, loop or prompt of Jormungandr names them. The new graph `software-checks-once`
  differs from `voluspa/software` only in `recheck` on those two nodes (Q1).

## Open questions (answered: see Decisions)

- **Q1 A graph field, or Odin's rule?** Recommended: Odin's rule, with no graph field. The merge gate is Odin's
  (§4.5), every graph gets the same rule, and neither Voluspa nor Jormungandr changes. A field such as
  `recheck: always` on a merge or pointer node would need a Gungnir schema change and both Voluspa graphs in one PR
  set, with the process-library session told first. Jormungandr's byte mirror holds prompts only, so a field would not
  touch it.
- **Q2 How old may a record be?** Recommended: 24 hours. `deps` and `security` ask advisory services, so a pass can
  go stale. In the default mode, land follows its loop within minutes. A person who approves a merge the next day gets
  the checks run again. A shorter bound, such as one hour, is safer still and costs a re-run in step-by-step runs only.
- **Q3 What the ledger says.** Recommended: a note on the `node_finished` line, and no new event. The metrics and the
  retro read `check_result` lines as checks that ran. A new `checks_kept` event would need a Gungnir change and is not
  needed to read the run.
- **Q4 A switch to always re-run.** Recommended: not now. If a run shows the need, add an engine switch to
  `jormungandr.Switches()`, as for `reviewers-in-order`.

## How it is proved

Odin's tests, with scripted agents and real git, at no cost:

- **The two from the backlog, first:** a task whose land is a fast-forward runs no leaf check at land; one whose `main`
  moved runs them all.
- **Any doubt runs the checks:**
  - a check that failed and that a person approved at the escalation;
  - a commit a person added to the branch during a gate;
  - a different `main`, realm pin, design hash or consumed contract;
  - a record older than the bound;
  - a run saved before this change.
- **The gate holds:** a head or a `main` that moves after the skipped checks still refuses.
- **The move:** to the landed commit, it runs `accept` and no leaf check; to any other commit, it runs both.
- **The proof:** the next paid build gives land's and the move's minutes a task against this run's 4.4. It needs its
  own approval and cap (CO-T04).

## Size

Seven pull requests:

- this folder, and its amendment with the founder's answers;
- the spec fold, in `yggdrasil` (S);
- the `recheck` field, in `gungnir` (S);
- `odin` twice: the record (M), then land and the move, reading `recheck` (M);
- the new graph `software-checks-once`, in `voluspa` (S);
- the measure, in `yggdrasil` (S).

No change in `gleipnir`, `jormungandr` or a realm. Jormungandr's byte mirror holds prompts only.

## Coordination with the process library

The process-library session shares Odin's engine and run state.

- CO-T01 adds two fields to `LeafRecord` in `odin/internal/run/state.go`, both `omitempty`. That session hears of it
  before the pull request opens.
- CO-T01 changes the `Check` step of `odin/internal/engine/loop.go`. CO-T02 and CO-T03 change
  `odin/internal/engine/land.go`, `odin/internal/merge/merge.go` and `odin/internal/pointer/pointer.go`. Whoever opens
  second stacks on the first's branch and says so first.
- CO-T05 changes Gungnir's graph schema, and CO-T06 adds a Voluspa graph. That session hears of each before its pull
  request opens. Its change graph (yggdrasil#242) reuses `land` and `move` and will say `recheck: changed`.
