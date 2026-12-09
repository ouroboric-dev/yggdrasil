---
title: Tasks for the reviewers of one attempt side by side
status: proposed
date: 2026-12-10
related: [proposal.md, delta.md]
style: spec
---

# Tasks: the reviewers of one attempt side by side

The founder chose the direction on 2026-12-10. No task starts before the founder approves this proposal.

How every task works:

- It starts from its repository's `origin/main`.
- It writes its named test first and sees it fail.
- It runs the repository's whole suite (`GOWORK=off go test ./...`, with `-race` for the round and Odin's
  sessions) and pre-commit.
- It ends with one pull request opened with `ouroboric/scripts/pr-open.sh`.

A repository bumps its `go.mod` only after its dependency merged. While a dependency's pull request is open, the
dependent one stays a draft that pins the dependency's branch commit. Where a task changes a file that a
process-library task also changes (proposal, Coordination), the pull request opened second stacks on the first's
branch, and its author tells the other before opening it. Sizes: S is under 100 changed lines, M is 100 to 400. No
task needs a paid run but SB-T06.

```text
SB-T00 (fold)
SB-T01 ── SB-T02 ─┐
SB-T03 ───────────┴─ SB-T04 ── SB-T05 ── SB-T06 (the next paid build)
                                  └───── SB-T07 (after PL-T14)
```

SB-T00, SB-T01 and SB-T03 can start at once. SB-T04 needs SB-T02 and SB-T03.

- [ ] **SB-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's approval.
  - Accept: the v0 spec holds the delta (§6.1, §6.2, §7.4, §9.5 and the decision log).
  - Test: the repository's pre-commit passes on the changed files (documents only).
- [ ] **SB-T01 A sandbox spec can be read-only.** Layer `gungnir`. Size S. Depends on: nothing.
  - Accept: `SandboxSpec` gains `ReadOnly` ("the leaf is mounted read-only"). `Validate` refuses it on a scratch
    spec, whose folder is a workspace. The graph's schema and the loop part's schema are not touched.
  - Test: `ReadOnly` round-trips; a scratch spec with it is refused.
- [ ] **SB-T02 The driver mounts a read-only leaf.** Layer `gleipnir`. Size S. Depends on: SB-T01 merged.
  - Accept: for a read-only spec, the work container mounts the leaf `ro`, and `Validate` refuses a generated
    compose file that mounts it otherwise. Nothing else in the driver changes: HOME is still emptied before each
    command, and every process is still killed after it.
  - Test: the generated compose file of a read-only spec; `Validate` refusing one edited to mount the leaf
    read-write. The integration test that starts a real sandbox proves that a write to the leaf fails. It runs
    where the engine is free, not beside a paid run.
- [ ] **SB-T03 The loop asks its reviewers side by side.** Layer `jormungandr`. Size M. Depends on: nothing.
  - Accept: the round of the proposal, steps 1 to 6. `Steps.Review` may be called from several goroutines at once
    for different reviewers of one attempt, and no other step is called meanwhile. An optional method of the steps
    says before each round whether the reviewers may run together. Without it they do. `Outcome.Reviewer` names
    the reviewer of a `reviewer-unreadable` or `reviewer-blocked` escalation.
  - Test: scripted steps whose sessions end in reverse order: the reports are taken in the graph's order and the
    book and changes equal those of today's order. Also:
    - a resume in the middle of a round asks only the reviewers that have not answered;
    - an answer that can't be used is asked again, in order;
    - two in a row escalate and name the reviewer, with the others' answers taken;
    - a cap and a quota in the middle of a round, with the first in order deciding;
    - an error of the steps ends the round at once;
    - in order when the steps say so;
    - the existing tests unchanged;
    - `go test -race`.
- [ ] **SB-T04 Each reviewer works in a sandbox of its own.** Layer `odin`. Size M. Depends on: SB-T02 and SB-T03
  merged.
  - Accept: `Run.ReviewRunner(ctx, repo, reviewer)` starts a read-only sandbox, `review/<leaf>/<reviewer id>`, on the
    `ScratchRunner` pattern. It is recorded in `State.Sandboxes`, reused within a call of Advance and stopped with
    the others. A reviewer's session runs in it. The reviewers are still asked one after another. `go.mod` names the
    merged `gungnir`, `gleipnir` and `jormungandr`. The escalation's reviewer comes from `Outcome.Reviewer`, and
    `loopSteps.asked` goes. `run.go` and `state.go` are not touched.
  - Test: an engine test with a fake sandbox:
    - each reviewer's session runs in its own sandbox, started once over two attempts;
    - the sandbox is stopped when Advance returns and found again by doctor's label;
    - a run saved before this change resumes.
- [ ] **SB-T05 Odin runs the reviewers side by side.** Layer `odin`. Size M. Depends on: SB-T04 merged.
  - Accept:
    - one lock guards run.json, the ledger, the usage, the attempts and the input files, let go only for the wait
      for an agent, a retry's backoff and a sandbox's start;
    - an input folder per reviewer, its file names as the prompt code gives them (PL-T10);
    - a reviewer's read-only check leaves out exactly the paths Odin wrote or removed for the round's other
      reviewers;
    - side by side only while every cap is under 80%;
    - the turns shared by reservation.
  - Test: engine tests with scripted agents:
    - three reviewers run at once;
    - their finding lines are in the graph's order;
    - the ledger verifies as a chain;
    - one reviewer's input files do not stop another;
    - a reviewer that writes a file still stops the run at `policy-violation`;
    - past 80% of a cap they run in order;
    - the turns given never add up past what the caps allow;
    - `go test -race`.
- [ ] **SB-T06 Measure it.** Layer `yggdrasil`. Size S. Depends on: SB-T05 merged, and the next paid build, which
  needs its own yes and cap.
  - Accept: the run's retro gives each round's wall time against the sum of its sessions, each review sandbox's
    start time, and any cap passed by a round; the numbers go to this change.
- [ ] **SB-T07 A switch to keep the reviewers in order.** Layer `jormungandr`, then `odin`. Size S. Depends on:
  SB-T05 and PL-T14 (`jormungandr.Switches()`) on `main`, and Q1.
  - Accept: one engine switch, the constant `reviewers-in-order`, listed in `jormungandr.Switches()`. With it the
    round asks its reviewers one after another. No free-form field. Nothing is added to the graph's schema or to
    the loop part's.
  - Test: a loop with the switch asks its reviewers in order; without it, side by side.
