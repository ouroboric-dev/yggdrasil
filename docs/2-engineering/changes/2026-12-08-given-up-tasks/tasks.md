---
title: Tasks for a plan that agrees with its realms and a given-up task that can be taken up again
status: accepted
date: 2026-12-08
related: [proposal.md, delta.md]
style: spec
---

# Tasks: a plan that agrees with its realms, and a given-up task that can be taken up again

The founder accepted the proposal on 2026-12-08. Each task starts from its repository's `origin/main`,
writes its named test first and sees it fail, and ends with one pull request opened with
`ouroboric/scripts/pr-open.sh`. A repository bumps its `go.mod` only after its dependency merged. Test fixtures
name only "Example Studio". Sizes: S is under 100 changed lines, M is 100 to 400. No task needs a paid run.

```text
GU-T00 ─┬─ GU-T01 ── GU-T02 ── GU-T03 ─┐
        ├─ GU-T04a, GU-T04b ───────────┤
        ├─ GU-T05 ── GU-T07 ───────────┼─ GU-T08 (free proof on the real engine)
        ├─ GU-T06 ─────────────────────┤
        └─ GU-T09 ─────────────────────┘
```

Can start at once after GU-T00: GU-T01, GU-T04a, GU-T04b, GU-T05, GU-T06 and GU-T09.

- [x] **GU-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's acceptance.
  - Accept: the v0 spec holds the delta (§4.2, §7.2, §7.3, §9.4, §10.2 and the decisions table), with the
    founder's answers to Q1 to Q5; the proposal, the delta and these tasks say `accepted`; B-256, B-257 and B-258
    name this change.
  - Test: the repository's pre-commit passes on the changed files (documents only).
  - Done: [yggdrasil#185](https://github.com/ouroboric-dev/yggdrasil/pull/185): the delta is in the v0 spec, and B-256 to B-258 name the change.
- [x] **GU-T01 The source `realm_rules`.** Layer `gungnir`. Size S. Depends on: GU-T00.
  - Accept: `realm_rules` is a built-in source of input; only a scratch agent may declare it; a graph in which
    another node declares it is refused with a message that names the node.
  - Test: the graph type check's tests, with a scratch agent that declares it (accepted) and a loop that declares
    it (refused).
  - Done: [gungnir#55](https://github.com/ouroboric-dev/gungnir/pull/55): gungnir refuses the source on a loop, a reviewer and an agent
    that is not a scratch agent, when the graph loads.
- [x] **GU-T02 Odin fills `realm_rules`.** Layer `odin`. Size M. Depends on: GU-T01 merged.
  - Accept: a session that declares `realm_rules` gets, for each realm of the delta's rule (the realms folder
    before the spec, the spec's leaves after it), the realm's name, version and rules file under one heading, and
    the sentence that the text is data; a template with no rules file is named so; a rules file over 32 KB fails
    the node with the file's name.
  - Test: an engine test with two realms of "Example Studio" whose rules differ: the prompt of `spec` holds both,
    the prompt of `plan` holds only the realm of the one leaf the scripted spec names; the two refusals.
  - Done: [odin#104](https://github.com/ouroboric-dev/odin/pull/104): one section, with a heading for each realm
    and its rules file whole. The run keeps each file's hash, and a file that changes in a run fails the node.
- [x] **GU-T03 The graph and the prompts.** Layer `voluspa`. Size M. Depends on: GU-T02 merged.
  - Accept: `spec` and `plan` declare `realm_rules`; their prompts hold the rule of the delta (never otherwise,
    never repeated, `blocked` when the product needs otherwise); the spec-compliance reviewer's prompt holds the
    rule of the disagreement (judge by `AGENTS.md`, a note, not a finding). The realm facts copied into the two
    prompts by hand stay where the rules files do not hold them, and go where they do.
  - Test: the graph's test that both nodes declare the source; the prompt tests for the three rules.
  - Done: [voluspa#22](https://github.com/ouroboric-dev/voluspa/pull/22): the facts that a rules file holds
    left the two prompts (the web leaf's port and forwarding, the API's variables, the photo rule).
- [x] **GU-T04a The Go implementer's rule.** Layer `helheim-go`. Size S. Depends on: GU-T00.
  - Accept: the implementer prompt says: where the task and `AGENTS.md` disagree, follow `AGENTS.md` and name the
    disagreement in the answer.
  - Test: the realm's prompt test for that sentence.
  - Done: [helheim-go#18](https://github.com/ouroboric-dev/helheim-go/pull/18).
- [x] **GU-T04b The web implementer's rule.** Layer `midgard-react`. Size S. Depends on: GU-T00.
  - Accept and test: as GU-T04a, for the web realm.
  - Done: [midgard-react#51](https://github.com/ouroboric-dev/midgard-react/pull/51).
- [x] **GU-T05 `escalation: stop` in an unattended run.** Layer `odin`. Size S. Depends on: GU-T00.
  - Accept: with `gates: { escalation: stop }` an unattended run stops at a loop that gave up, with the gate file
    and the exit code of the other modes, and an approval or a rejection goes on as there; without the line the
    task is blocked and the run goes on, as today.
  - Test: an engine test with a scripted loop that runs out of attempts in a foreach, once with the override
    (stopped, exit 3, then approved) and once without (blocked, the next task runs).
  - Done: [odin#101](https://github.com/ouroboric-dev/odin/pull/101): with the override the ledger's `escalation` event says `stopped`.
- [x] **GU-T09 A ruling reaches the reviewers.** Layer `odin`, then `voluspa` (two pull requests). Size M.
  Depends on: GU-T00.
  - Accept: a rejection at a task's gate, and a rejection or an approval's note at a loop that gave up, is in the
    `rejection` input of each reviewer of that loop, under "The operator's ruling"; the three reviewer prompts say
    that a finding the ruling answers is not raised again.
  - Test: an engine test with a scripted loop: after a rejection at the feature gate, the prompt of the
    implementer and of each reviewer holds the reason; the prompt tests of the three reviewers.
  - Done: [odin#102](https://github.com/ouroboric-dev/odin/pull/102) and [voluspa#20](https://github.com/ouroboric-dev/voluspa/pull/20): the reviewers read the
    implementer's reason for as long as it stays, and an approval's note is kept as a ruling. A ruling cannot close
    a finding: that is step 10 of the [review loop](../2026-12-08-review-loop/proposal.md) (RL-T16a, RL-T16b).
- [x] **GU-T06 `ygg retry`.** Layer `odin`. Size M. Depends on: GU-T00.
  - Accept: the command of the delta: the task and the tasks blocked only because of it become `todo`; the
    reason reaches the implementer and the reviewers as `rejection`; the loop has its attempts again; the run
    builds the `todo` tasks in the plan's order and no done task again; `task_retried` is in the ledger and counts
    as an intervention; the four refusals; a run that ended with exit code 5 can be retried, and its earlier grade
    and retro are kept.
  - Test: an engine test on a scripted plan of four tasks in two leaves (the first task of one leaf given up, its
    two dependents blocked, the other leaf's task done): after the retry the three are built in order, the done
    task has no new session, and the implementer's prompt holds the reason; a CLI test for each refusal.
  - Done: [odin#103](https://github.com/ouroboric-dev/odin/pull/103): `ygg retry`. It also needed
    [gungnir#56](https://github.com/ouroboric-dev/gungnir/pull/56), the ledger event `task_retried`. A retry is
    counted among the rejections, with the kind `retry`, because the run record's schema takes no new counter.
- [x] **GU-T07 The operator's side.** Layer `yggdrasil` (the operations guide) and `ouroboric` (script). Size S.
  Depends on: GU-T05 and GU-T06 merged.
  - Accept: the operations guide says when to set `escalation: stop` (a paid run that a person watches), and how to
    take up a given-up task; `ygg-proof-run.sh` takes a flag that writes the line and its `--continue` takes
    `--retry TASK --reason TEXT`.
  - Test: the proof-run script's test for the flag and for the continue form (dry run).
  - Done: [yggdrasil#189](https://github.com/ouroboric-dev/yggdrasil/pull/189), the operations guide, and
    [ouroboric#102](https://github.com/ouroboric-dev/ouroboric/pull/102), the script: the flag is
    `--escalation-stop`. `--retry` may have no `--reason`, as `ygg retry` allows, and after exit code 5 the
    script's last line is the `--retry` command.
- [x] **GU-T08 The proof on the real engine.** Layer `ouroboric` (script). Size S. Depends on: GU-T03, GU-T04a,
  GU-T04b, GU-T07 and GU-T09 merged.
  - Accept: a free scripted run on the real engine, on the "Example Studio" fixture: a task whose loop gives up
    is given up, the run ends with exit code 5, `ygg retry` with a reason builds it and its dependents, and the run
    ends with exit code 0. The transcript of the `spec` and `plan` sessions shows the two realms' rules.
  - Test: the smoke script's own test on the fake engine.
  - Done: [ouroboric#105](https://github.com/ouroboric-dev/ouroboric/pull/105), `ygg-smoke-giveup.sh`. Run
    `20261208-220814-0bb24a`, with a `ygg` built from each component's `main`: the task whose implementer wrote
    a test and no code three times was given up with the web task that depends on it (exit code 5); the `spec`
    and `plan` sessions were given both realms' rules files; `ygg retry` with a reason built both tasks (exit
    code 0), and the implementer's fourth session read the reason. The retrospective ran a second time after
    the retry. The given-up task adds no route, because a fresh project's first contract change stops at its
    contract gate (B-177). The proof found B-293 (an outline with no flow) and B-294 (two older smokes).
