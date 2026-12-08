---
title: Delta for a task's review loop that ends by itself
status: accepted
date: 2026-12-08
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../2026-12-08-given-up-tasks/delta.md]
style: spec
---

# Delta: v0 spec §3.4, §4.6, §7.1, §7.2, §7.3, §9.4 and §9.5

Every requirement here follows the recommendation of its question in the proposal (Q1 to Q8). The founder accepted
every recommendation on 2026-12-08, and the v0 spec holds this delta since then (RL-T00), beside the delta of the
[given-up tasks](../2026-12-08-given-up-tasks/delta.md).

## §9.5 The check ladder

**Modified**, **rung 6, the reviewers** (Q1):

- In an attempt whose checks all pass, every reviewer of the loop MUST look, in the graph's order: spec
  compliance, then simplicity, then code quality. A reviewer MUST look whatever a reviewer before it found.
- The loop passes when no blocking finding is open after the last reviewer has looked.
- A reviewer whose answer cannot be used, or that answers `blocked`, twice in a row, ends the round as today
  (§4.6, §7.3).

**Added**, **check results: a service that does not answer** (Q5):

- A failure of a check's result MAY have the kind `service`: a service that the sandbox gives the check did not
  answer.
- A check of a realm that declares `needs` MUST ask each service it uses before it runs a test, and again when a
  test failed. When a service does not answer at either time, the check MUST fail with one failure of the kind
  `service`, which names the service, and MUST NOT report the tests' failures of that run.
- A failed check whose failures are all of the kind `service` MUST NOT raise a finding and MUST NOT use an attempt.
  Odin MUST run it once more in the same attempt. When it fails that way again, the loop MUST escalate with the
  reason `check-unavailable` (§7.3).

## §4.6 Typed findings

**Added**, **a reviewer's later look** (Q2):

- A reviewer's look at a task after its first is a later look. Odin MUST keep, for each reviewer of a loop, the
  commit it last looked at.
- On a later look the reviewer's `change` input MUST also hold, under its own heading, the change between the
  commit it last looked at and the attempt's commit.
- A finding that a reviewer raises for the first time on a later look keeps its severity only when:
  - its severity is `blocker`; or
  - its location is in a line that changed between the commit the reviewer last looked at and the attempt's commit,
    or within three lines of one.
- Any other such finding MUST be kept with the severity `minor`. Its `finding_raised` ledger event MUST carry the
  severity the reviewer gave, in its note.
- A finding raised on a first look, and a finding that was open before, are not changed by this rule.

**Added**, **a person overrules a finding** (Q8):

- `ygg reject <run> <gate> --reason TEXT --overrule ID[,ID]` MUST close each named finding of the loop as
  `overruled`, with the reason as its proof, before the loop goes on. It applies to a rejection at a gate inside a
  task and at a loop that gave up. `--overrule` MUST NOT be taken without `--reason`.
- Odin MUST refuse the command, and change nothing, when an id is not an open finding of that loop, or is a
  finding of a check.
- Each such finding MUST get a `finding_overruled` ledger event whose note says that a person overruled it. The
  finding MUST NOT reach the implementer's `open_findings`.
- A reviewer's repeat of the claim MUST NOT reopen it unless the report gives another location, as for a dispute
  that held. The rule on a check that failed since does not apply: no check overruled it.
- The run's report and `ygg status` MUST list the findings a person overruled, apart from those a check overruled.

## §3.4 Pointer moves, and §7.1 The approval points

**Added**, **"the change was in the approved spec"** (Q4):

- A pointer move's contract change is in the approved spec when all of these hold:
  - the move lands the work of one task, and that task has contract text (§4.2);
  - every operation, a path with a method, that the move adds to a contract file is an operation of that text;
  - the move removes no operation from a contract file;
  - `oasdiff` reports no breaking change (§9.5).
- Odin MUST decide it from the files, with no session. A contract file or a contract text that it cannot read as
  OpenAPI means the change is not in the approved spec.
- The gate file of a `pointer-contract` gate that passed by itself for this reason MUST list the operations added
  and the task whose text holds them. The `pointer_contract_checked` ledger event MUST say so.
- The folder rule is not changed: its escalation stops the gate in every mode, and an approved spec that holds the
  change does not open it.

## §7.2 Mechanics

**Modified**, **Decide** (Q6):

- The `rejection` input of a loop's implementer and reviewers MUST name the attempt before which the person gave
  the reason.
- In the first attempt after it, the input MUST read as a rejection of the last attempt.
- In a later attempt it MUST be headed as an earlier ruling, and MUST say that the open findings are what the
  attempt has to repair.
- The reason MUST stay in the input until the loop passes.

## §7.3 Exhausted loops

**Added**, **the reason `check-unavailable`** (Q5):

- A loop escalates with `check-unavailable` when a check failed twice in one attempt with only failures of the
  kind `service` (§9.5). Its record MUST name the check and the service.
- step-by-step and key-points: stop and ask. A rejection MUST run the checks and the reviewers again on the same
  work, and MUST NOT run the implementer. An approval MUST NOT be offered: a check that did not run has passed
  nothing.
- unattended: the task is blocked, as for the other reasons.
- The escalation counts as one. It MUST NOT count as an attempt in the metrics (§10.2).

**Modified**, **the gate file of a loop that gave up**:

- Each open finding MUST be listed with the attempt in which its source last looked.
- The findings whose source has not looked at the last attempt MUST be under their own heading, which says that
  the last attempt may have repaired them.
- The file MUST name each reviewer that has not looked at the last attempt. Where an approval is offered, it MUST
  say that the work then goes on without that reviewer.

## §9.4 Pack layout: the prompts

**Added**:

- **The reviewers' later look** (Q2). The three reviewer prompts MUST say: on a later look, decide your open
  findings first, then read what changed since your last look; a new finding outside it is reported only when it
  is a blocker.
- **Dead code** (Q3). The simplicity reviewer's prompt MUST say: code that is never run or never read, whose
  removal changes no behaviour, is `minor`.
- **The order of a task's texts** (Q7).
  - A realm's implementer prompt MUST say: where the task's contract text and its words disagree, follow the
    contract text and name the disagreement in the answer.
  - The spec-compliance reviewer's prompt MUST say: where they disagree, judge the work by the contract text, and
    write the disagreement in `notes`. It MUST NOT be a finding.
  - The plan prompt MUST say: a body that two operations share is written once in the contract text and
    referenced, and a task's words MUST NOT repeat the fields that its contract text gives.
  - The reuse review's prompt MUST say: compare each task's words with its contract text; a contradiction is a
    finding of the plan.
- **Tests behind the `integration` tag.** The Go realm's implementer prompt MUST say that a task about data comes
  with a test behind the tag, and how to prove it before the session ends: by running it, when the session reaches
  the services (RL-T09), and otherwise by compiling it with `go vet -tags integration ./...`. It MUST NOT say
  that no database is needed.
