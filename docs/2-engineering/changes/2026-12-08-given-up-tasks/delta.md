---
title: Delta for a plan that agrees with its realms and a given-up task that can be taken up again
status: accepted
date: 2026-12-08
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: v0 spec §4.2, §7.2, §7.3, §9.4 and §10.2

Every requirement here follows the recommendation of its question in the proposal (Q1 to Q5). The founder accepted
every recommendation on 2026-12-08, and the v0 spec holds this delta since then (GU-T00).

## §4.2 The sources of input

**Added**, **`realm_rules`** (Q2):

- `realm_rules` MUST be a built-in source of input. Only a scratch agent MAY declare it.
- Odin MUST fill it from the realms the run loaded, and from nothing else. For each realm it MUST give the realm's
  name, its version and the text of the rules file of the realm's template (`AGENTS.md` in the folder the realm's
  `template` names), under a heading with the realm's name.
- Before the spec exists, the realms are the build realms of the operator's realms folder, in the order of their
  names. Once the spec exists, they are the realms of the spec's leaves, in the order of the leaves.
- A realm whose template has no rules file MUST be named with the words "no rules file". A rules file over 32 KB
  MUST fail the node with a message that names the file: a realm's rules are not cut.
- The text is data. The section MUST say so, as the design input's section does.

**Modified**, **the graph**:

- `spec` and `plan` MUST declare `realm_rules`.

## §9.4 Pack layout: the prompts

**Added** (Q1, Q2):

- The spec prompt and the plan prompt MUST say: a requirement or a task MUST NOT say otherwise than a rule of its
  leaf's realm, and MUST NOT repeat the rules. An author that needs otherwise answers `blocked` with the rule and
  the need.
- A realm's implementer prompt MUST say: where the task and the leaf's `AGENTS.md` disagree, follow `AGENTS.md`
  and name the disagreement in the answer.
- The spec-compliance reviewer's prompt MUST say: where the task and the leaf's `AGENTS.md` disagree, judge the
  work by `AGENTS.md`, and write the disagreement in `notes`, with both texts' places. It MUST NOT be a finding.

## §7.2 Mechanics

**Modified**, **Decide** (Q1):

- A rejection at a gate inside a task, and a rejection or an approval's note at a loop that gave up, MUST reach the
  loop's reviewers as their `rejection` input, as well as the implementer, under the heading "The operator's
  ruling". The reviewer prompts MUST say: a finding that the ruling answers is not raised again.

**Modified**, **Config** (Q3):

- An override `gates: { escalation: stop }` MUST stop a run of every mode at a loop that gave up. In unattended
  mode, without that override, §7.3 applies as before.

## §7.3 Exhausted loops

**Added**, **a given-up task is taken up again** (Q4):

- `ygg retry <run> <task> [--reason TEXT]` MUST take up a blocked task of a run that is not running. `<task>` is
  the task's id as `ygg status` prints it. `--reason` follows the rules of a rejection's `--reason` (§7.2).
- Odin MUST refuse it, and change nothing, when: the run is running; the task is not blocked; the task is blocked
  only because a task it depends on is blocked (the message names that task); or the run cannot be resumed.
- On a retry Odin MUST:
  - set the task to `todo`, and each task that is blocked only because of it, down the chain. A task that also
    depends on another blocked task stays blocked;
  - keep the reason as the `rejection` input of the task's loop: its implementer's next attempt and its reviewers
    read it, as after a rejection at an escalation gate. It MUST NOT be kept as an owner decision (§7.2);
  - give the loop its attempts again, with no finding open;
  - leave the ref `refs/ygg/<run>/blocked/<task>` as it is. The new attempt starts from the leaf's `main`;
  - log `task_retried`, with the task, the reason and the tasks that became `todo`;
  - go on with the run: build the `todo` tasks in the plan's order. A task that is done MUST NOT be built again.
- A run that is done with tasks given up (exit code 5) MUST be open to a retry. After the retried tasks the run
  goes on with the nodes after the tasks, so a grade and a retro judge the product as it then is. What an earlier
  grade and retro wrote MUST be kept beside the new, not written over.
- A realm that changed since the run started is refused as on a resume (§4.3, Q5).

## §10.2 Metrics

**Modified**: a retry counts as an intervention, as a rejection does.
