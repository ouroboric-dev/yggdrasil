---
title: A plan agrees with its realms, and a given-up task is not the end of a run
status: accepted
date: 2026-12-08
related: [delta.md, tasks.md, ../../backlog.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../2026-12-07-ui-design-quality/tasks.md]
style: direction
---

# Change proposal: a plan agrees with its realms, and a given-up task is not the end of a run

## Bottom line

On 2026-12-08 two paid runs of the same approved design each gave up their first API task. Each time the eleven
tasks behind it were blocked with it: 12 of 27 tasks, the whole API. Neither time was the product's code at fault.
This proposal recommends three steps for the backlog items B-256, B-257 and B-258:

1. **The realms' rules reach the authors.** The sessions that write the spec and the plan read the rules of the
   realms they build in. When a task and the leaf's rules still disagree, the leaf's rules win, and the reviewer
   says so in a note, not in a finding.
2. **An operator can make an unattended run stop at a loop that gave up.** `gates: { escalation: stop }` is in
   the config language today, and an unattended run ignores it at a loop. It becomes true. The default stays.
3. **A given-up task can be taken up again.** `ygg retry <run> <task>` puts the task, and the tasks blocked only
   because of it, back to "to do", with a reason for the implementer and the reviewers. The run then builds them.

Five questions for the founder are at the end, each with a recommendation. Nothing here changes a guardrail: the
refusal of a realm that changed under a run stays as it is (Q5).

**The founder accepted every recommendation of Q1 to Q5 on 2026-12-08**, with the approval of the pull request
that held this proposal. The delta is folded into the v0 spec (GU-T00).

## Why

The facts are from the ledgers of runs `20261207-233144-8fdffa` and `20261208-070124-7f8dff`, the plan they share and
the Go realm.

- **First run.** The `deps` check found GO-2026-6859 in the standard library of the realm's pinned Go image. No
  product code can repair a toolchain. The first API task was given up after three attempts. That cause is B-259,
  and [helheim-go#17](https://github.com/ouroboric-dev/helheim-go/pull/17) repaired this instance of it.
- **Second run, on the repaired image.** All eight checks passed on every attempt. The task was given up on words:
  - The spec says the API "checks that the bucket exists".
  - The plan's first API task makes of it: "the bucket is provisioned by the runtime; the API creates nothing".
  - The Go realm's rule, in the leaf's `AGENTS.md`, says: "At start the API makes the bucket `S3_BUCKET` when it is
    missing, with versioning on when the store supports it." The runtime realm's start script makes no bucket.
  - The implementer followed the realm and wrote that a person must decide. The spec-compliance reviewer held the
    task's words as a major finding for three attempts.
- **Neither author had seen the rule.** The inputs of `spec` and `plan` name no realm. Their prompts hold a few
  realm facts copied in by hand (the ports, `start.sh`, the forwarding), and not this one. Nothing compares a plan
  with the rules of the realms its tasks are built in.
- **The reviewer has no rule for the case.** Its prompt says to read the task and `AGENTS.md`, and not which wins.
- **The third run** (`20261208-072415-eecfb4`, key-points mode) shows the cost of the other outcome. The implementer
  this time obeyed the task and took the bucket's creation out, and the reviewer closed its finding. That API
  stops at its start when the bucket is missing, and nothing else makes the bucket.
- **A ruling does not reach the reviewer.** In that third run the operator rejected the task's feature gate with
  the reason: the realm's rule on the bucket wins. The implementer then made the bucket. The spec-compliance
  reviewer raised the same finding on each of the next three attempts, and the loop gave up. A rejection at a
  task's gate goes to the implementer; a reviewer's `rejection` input holds only the answer to a block of its own.
  The dispute took seven implementer sessions and seven reviews of one task.
- **What unattended mode did.** A loop that runs out of attempts blocks its task and the tasks that depend on it,
  and the run goes on (spec §7.3). The first task of a leaf is the base of the others. The run then built the web
  leaf against no API and paid reviewers for it, until the operator stopped it.
- **Nothing takes a given-up task up again.** `setTask` keeps a blocked task blocked. The work is kept on
  `refs/ygg/<run>/blocked/<task>` and the position moves past the task. Once the cause was repaired, the only way
  on was a new run: the design and the plan paid again ($3.61 the first time), or a replay made by hand (B-260).
- **The config cannot ask for a stop.** `gates: { escalation: stop }` passes the config's check. At a loop, an
  unattended run does not read it (`blocksTasks` looks at the mode only). The operator changed the whole mode to
  key-points to get that one stop.

## What is proposed

### 1. The realms' rules reach the authors (B-256)

- **A new input, `realm_rules`.** Odin fills it from the realms' own files, so no prompt holds a copy that can
  grow old. For each realm it gives the realm's name and version and the rules its leaves' agents follow: the
  `AGENTS.md` of the realm's template. Today that is 5.7 KB for `helheim-go` and 7.3 KB for `midgard-react`: about
  3,300 tokens of input in two sessions of a run.
  - `spec` reads the rules of every build realm in the operator's realms folder, because it chooses the leaves.
  - `plan` reads the rules of the realms of the spec's leaves.
- **The prompts say what to do with them.** A requirement or a task never says otherwise than a rule of its realm,
  and does not repeat the rules: the builder has them in its leaf. Where the product needs otherwise, the author
  answers `blocked` with the rule and the need, and a person decides.
- **A rule for the disagreement that still happens.** The leaf's `AGENTS.md` wins over the words of a task.
  - The implementer follows `AGENTS.md` and names the disagreement in its answer.
  - The spec-compliance reviewer judges the work by `AGENTS.md` where the two disagree, and writes the disagreement
    in its `notes`. It is not a finding, so it does not hold the task.
  - A person's reason at a task's gate, or at its loop that gave up, reaches the loop's reviewers as well as the
    implementer, under a heading that says it is the operator's ruling. A reviewer does not raise again a finding
    that the ruling answers.
  - Why this way round: people review a realm's rules in pull requests, and the checks of the realm are built on
    them. A plan's task is a model's text that no gate reads in full.

### 2. An unattended run can be told to stop at a loop that gave up (B-257)

- `gates: { escalation: stop }` MUST stop an unattended run at a loop that gave up, as the other modes stop. The
  gate file and the two decisions are the ones that exist: approve (the work goes on as it is) or reject with a
  reason (three more attempts).
- **The default stays**: with no such line an unattended run blocks the task and goes on. A benchmark run needs a
  run that never waits for a person.
- The operations guide says when to set it: a paid run that a person watches. The proof-run script takes a flag
  for it.
- No rule is proposed that stops by itself ("when the given-up task is the first of a leaf", "when more than a
  third of the plan is blocked"). Each such rule guesses what the operator wants. With step 3 a run that went on
  has lost nothing but the reviews of the tasks it could still build.

### 3. A given-up task can be taken up again (B-258)

- **`ygg retry <run> <task> [--reason TEXT]`.** It works on a run that is not running and has the task blocked
  because its loop gave up, or because a contract gate blocked it.
  - The task becomes "to do". Each task that is blocked only because it depends on it becomes "to do" as well,
    and so on down the chain.
  - The reason is the `rejection` input of the implementer's next attempt and of the reviewers, as a rejection at
    an escalation gate is today. The loop gets its attempts again.
  - The run goes on: it builds the tasks that are "to do", in the plan's order, and skips the tasks that are done.
  - The work of the given-up attempt stays on its ref. The new attempt starts from the leaf's `main` as it is now.
  - The ledger gets `task_retried`, with the reason and the tasks that became "to do". It counts as an
    intervention in the metrics, as a rejection does.
- **Not in this change:** to go on with the given-up work as it is (the approval of an escalation gate). The work
  was taken off `main`, and later tasks of the leaf may have landed since. A reason that says "the work was right,
  the reviewer's finding is overruled, because ..." reaches the same end through one more attempt.

## What does not change

- The modes, and which gates stop in each. The hard approval points.
- A resume refuses a realm that changed since the run started (Q5).
- The plan gate still passes by itself in key-points and unattended mode.
- B-259 (the realm's toolchain is scanned before a run) and B-260 (the replay of a run's accepted answers as a
  command) are their own changes. B-260 is what serves a run whose realm had to be repaired.

## Questions for the founder

The founder accepted the recommendation of each question on 2026-12-08.

- **Q1. When a task and the leaf's rules disagree, which wins?** Recommended: the leaf's rules, reported as a
  note. The other way is to stop for a person each time, which is what happened, at the price of a task.
- **Q2. How do the authors learn the rules?** Recommended: the input `realm_rules`, filled by Odin. The cheaper
  way is a check after the plan only (a reviewer reads the plan beside the rules): it finds a contradiction and
  cannot prevent one, and the plan is then written twice.
- **Q3. Does an unattended run ever stop by itself at a given-up task?** Recommended: no. It stops when the config
  says `escalation: stop`, and not otherwise.
- **Q4. The command.** Recommended: a new verb, `ygg retry`. The other way is `ygg reject <run> <loop>` on a
  blocked task, with the words of the escalation gate; it reads oddly on a run that is done.
- **Q5. A realm that changed.** Recommended: the refusal stays, as the guardrail it is: a run's prompts and checks
  are the ones it began with. A repaired realm needs a new run, and B-260 makes that run cheap.

## Size

Eleven tasks in six repositories (`tasks.md`): seven small and four medium. Six can start at once after the fold.
No paid run is needed: every task proves itself with scripted sessions.
