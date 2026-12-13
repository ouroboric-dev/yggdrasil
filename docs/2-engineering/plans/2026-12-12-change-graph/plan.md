---
title: Change graph plan (self-hosting stage 1, part 1)
status: draft
date: 2026-12-12
related: [tasks.md, ../../specs/2026-12-12-change-graph.md, ../../../1-product/design/2026-12-11-change-graph-design.md]
style: spec
---

# Change graph plan (self-hosting stage 1, part 1)

**Goal:** the released factory runs `voluspa/change` on a fresh clone of itself, builds part 1 of B-314, and the
hidden suite grades it.

**Spec:** [2026-12-12-change-graph.md](../../specs/2026-12-12-change-graph.md), all of it, criteria 1 to 6.
**Design:** [2026-12-11-change-graph-design.md](../../../1-product/design/2026-12-11-change-graph-design.md).

Stage 1's second part (the guardrail stop, the pull requests, the release rule) gets its design after the paid run
(design §12).

## Order

```text
CG-T01 gungnir: ygg.proposal/v1 and ygg.delta/v1                         (no dependency)
CG-T02 gungnir: the source project and the publish layout                (no dependency)
CG-T03 gungnir/process: the unbound input                                (no dependency)
CG-T01 + the CS-T09 follow-up merged ─► CG-T04 gleipnir: the session tool knows the two contracts
CG-T05 founder: create nidavellir-go                                     (no dependency)
CG-T05 ────────────► CG-T06 nidavellir-go: the pack, the image and the ladder
CG-T06 ────────────► CG-T07 nidavellir-go: accept, and the baseline on the engine leaves
CG-T07 ────────────► CG-T08 yggdrasil: the realm's submodule
CG-T02, CG-T04, CS-T15 merged ─► CG-T09 odin: the input project
CG-T01, CG-T09 ────► CG-T10 odin: views, the change layout and the delta's leaves
CG-T03, CG-T09 ────► CG-T11 odin: unbound inputs in prompts
CG-T01, CG-T02 ────► CG-T12 jormungandr: the steps proposal and change-spec
CG-T02 ────────────► CG-T13 jormungandr: the step change-plan
CG-T03, CG-T12, CG-T13 ─► CG-T14 voluspa: the graph change
CG-T08, CG-T10, CG-T11, CG-T14 ─► CG-T15 the free smoke
CG-T15 ────────────► CG-T16 yggdrasil: fold, pointers, the spec implemented
CG-T17 mimir: the change request, for the founder's approval             (no dependency)
CG-T16, B-401 merged ─► CG-T18 founder: the release
CG-T17, CG-T18 ────► CG-T19 mimir: the task's files at the release's base
CG-T19 ────────────► CG-T20 founder: the hidden suite
CG-T20 + the founder's yes and cap ─► CG-T21 the paid run and its report
```

Gungnir's tasks merge first. A later repo moves its `gungnir` pin as its task's first step, after the Gungnir task it
needs has merged. Odin's pin waits for both Gleipnir (CG-T04) and the peer's CS-T15, because Odin's tests refuse a
Gungnir whose contracts Gleipnir does not know, and read every gate Gungnir lists.

## Global constraints

- Every task starts from its repo's `origin/main`, on a branch, test first. It ends with one pull request opened by
  `ouroboric/scripts/pr-open.sh`, pushed with `as-bot.sh`. No agent approves or merges.
- No new Go module dependency in any repo. `nidavellir-go` adds no tool that `helheim-go`'s image does not pin, except
  node and npm from `midgard-react`'s Node image (the founder, 2026-12-13, CG-T07).
- No guardrail loosened. A pull request that touches `gungnir/schema/**`, `gungnir/gate.go`, `gleipnir/sandbox/**` or
  `voluspa/**/graph.yaml` says, in its body, that it touches a guarded path and loosens nothing.
- These do not change, byte for byte: the graphs `software`, `software-checks-once` and `software-scenarios`; the
  steps `plan`, `conformance`, `reuse-review` and `retro`; the loop `implement` and its reviewers. Their prompt-hash
  and fingerprint tests are the guard.
- Names, exactly: the contracts `ygg.proposal/v1` and `ygg.delta/v1`; the source `project`; the publish field
  `layout` with `docs` and `change`; the node field `unbound`; the steps `proposal`, `change-spec`, `change-plan`; the
  graph `change`, version `0.1.0`; the realm `nidavellir-go`, version `0.1.0`.
- The project copy's cap: 64 MiB and 10,000 files.
- Never read, search or mount the hidden suite or `huldra`. No agent starts a real, paid `ygg run`; only CG-T21 does,
  with the founder's yes.
- Before a task in `gungnir/schema`, `odin/internal/engine` or `gleipnir/sandbox` starts, message the peer session
  (`contract-scenarios`) with the files it will change; the later of two overlapping pull requests stacks on the
  earlier.
- Fixtures use "Example Studio" and name no operator.

## Risks

| Risk | What happens | Answer |
| --- | --- | --- |
| `nidavellir-go`'s ladder fails on engine code the factory did not write (lint rules, a known vulnerability in a dependency) | every task's loop fails a rung it cannot fix | CG-T07's baseline runs the ladder on the four engine leaves; a rung that fails there is fixed in the realm, or in the leaf by its own pull request, before CG-T07 merges |
| The move's `accept` builds in module mode with no module cache in the snapshot sandbox | the move fails on a download | the acceptance stack opens the module proxy and the checksum database; the smoke (CG-T15) proves it on a real engine |
| The peer's stage 2 changes the same files (`schema/graph.go`, Odin's scratch inputs, `ygg-submit.mjs`) | conflicts, a pin that can't move | the constraint above; CG-T04 and CG-T09 start after the peer's tasks they follow have merged |
| B-401 cannot merge before 2026-12-23 | the release waits | only CG-T18 onwards waits; everything up to the smoke does not |
| The B-314 request reaches across modules (a `gungnir` change for `odin`) | the run cannot build it (design §3.2) | CG-T17's request keeps the change inside `odin`, and says so |
| Odin's pin commit in the clone's `umbrella.yaml` touches a guarded path | stage 1 has no guardrail stop yet | design §12 decides it in part 2; the first run is attended |

## Review focus

1. A run that crosses midnight between `proposal-docs` and `plan-docs`: the three documents share one folder, named
   for the run's start date (CG-T10, `TestTheChangeFolderUsesTheRunsStartDate`).
2. A change folder of that date and slug already in the project, holding a person's file: the publish is refused and
   names the file; a rerun of the same run publishes over its own files (CG-T10,
   `TestAChangeFolderThatIsNotThisRunsIsRefused`).
3. A delta that names `odin` where the project lists `engine/odin`, or `.`: the session is asked again, and the
   message lists the project's leaves (CG-T10, `TestADeltaLeafTheProjectLacksIsAskedAgain`).
4. A project over the cap, or with a committed link to `/etc/passwd` or `../..`: the node fails before the session,
   naming size and cap, or naming the link (CG-T09, `TestTheProjectCopyRefusesOverTheCap`,
   `TestTheProjectCopyRefusesLinks`).
5. Untracked and ignored files in a leaf (a stray `tests/` folder, an `.env`) and an unlisted submodule: none is in the
   copy (CG-T09, `TestTheProjectCopyHoldsOnlyCommittedFilesOfListedLeaves`).
