---
title: A first look on the last attempt gets one attempt more
status: accepted
date: 2026-12-09
related: [delta.md, tasks.md, ../../backlog.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../2026-12-08-review-loop/proposal.md]
style: direction
---

# Change proposal: a first look on the last attempt gets one attempt more

## Bottom line

When the reviewers first look at a task's work on the last attempt of its loop, and they raise a blocking finding,
the loop gets one attempt more, once. Today such a loop stops for a person with `attempts-exhausted`, and the
implementer never sees the finding. This is backlog item B-310.

**The founder chose this rule on 2026-12-09.** The other way, counting the attempts that failed a check on their own
cap, was rejected. No approval point, cap or sandbox rule changes. The extra attempt is bounded: one, once per loop.

## Why

The facts are from the ledger of the paid rebuild `20261209-014714-8f75c8` (the client gallery, 16 tasks, the
review-loop change's RL-T13) and from `jormungandr` `loop.go` at `d071ce9`.

- **A reviewer looks only at an attempt whose checks pass** (`ladder`). When the first attempts fail a check, the
  reviewers' first look comes late. When it comes on the last attempt, any blocker or major they raise ends the loop
  with `attempts-exhausted`: the implementer had no attempt to answer a reviewer.
- **The run stopped that way two or three times.** It had 5 `attempts-exhausted` gates in 16 tasks. In T004 and
  T016, and likely T007, the checks failed attempts 1 and 2 (or 1 to 3), the reviewers first looked at attempt 3,
  raised a major, and the loop stopped for a person. In T004 the major was real and small: three helpers copied from
  another package.
- **The implementer answers such findings in one attempt.** In T016, once a person sent the findings back, the
  implementer fixed all five in one attempt. The person's stop added nothing but the wait.
- **The change of 2026-12-08 does not reach this case.** It bounds a reviewer's later look. A first look that comes
  on the last attempt has no later look.

## The rule

- When an attempt's checks all pass, the attempt is the last within the loop's bound, the reviewers' look at it is
  their first look at the loop's work, and a blocking finding is open after the last reviewer, the loop MUST get one
  attempt more instead of escalating.
- "The reviewers' first look" means that no reviewer's report was taken for an earlier attempt of the loop. The
  earlier attempts failed a check, or were lost (a session that failed as an agent, or a blocked answer that a
  person sent back). The rule does not ask why no reviewer looked; it asks only whether one did.
- The loop's state keeps the attempt of the reviewers' first look (`FirstLook`) and the attempt given beyond the
  bound (`Extra`), so a resume repeats nothing and gives nothing twice.
- When the extra attempt still ends with a blocking finding, the loop escalates with `attempts-exhausted`, as
  today. The escalation's detail says that its last attempt was one more than the bound, and why.

## Its bounds

- **Once per loop.** A loop that had its extra attempt never gets another, whatever happens to it after.
- **Only on a first look.** A loop whose reviewers looked at an earlier attempt gets no extra attempt: they had a look
  that the implementer could answer.
- **Only when the reviewers block.** A last attempt that fails a check gets no extra attempt: no reviewer looked at
  it. A first look with no blocking finding passes, as today.
- **Not for the other escalations.** `reviewer-unreadable`, `reviewer-blocked`, `implementer-blocked`,
  `check-unavailable` and `finding-disputed` are unchanged. The extra attempt is checked before the loop's next
  attempt starts, so a `finding-disputed` escalation at the end of the attempts still comes after it.

## Reopen, a person's rejection and a retry

A gate rejection, a refusal downstream (such as the merge gate) and a pointer move give a loop a fresh set of
attempts (`Extend`, `Reopen`). **The choice: they keep the first look and the extra attempt as they were.**

- A loop whose reviewers looked before gets no extra attempt in the new set: its reviewers' look at the new set's
  last attempt is not a first look.
- A loop that had its extra attempt keeps it used.
- A loop that no reviewer ever saw, because every attempt failed a check, may still get the extra attempt once in
  the new set, when the reviewers first look at its last attempt. That is the same case as before, after a person.

Why: the rule is about the first look, and a fresh set of attempts is not a fresh look. Resetting the record on a
reopening would give one extra attempt per person's decision, which the founder's "once" does not allow.

A retry of a given-up task (`ygg retry`, §7.3) is not a reopening. Odin gives the loop a new state, with no finding
and no reviewer's look, and its work starts again from the leaf's `main`. The retried loop is a new loop, so it may get
the extra attempt once. A person decided the retry, so the bound still holds: at most one extra attempt per loop that
a person started.

## What it shows

- The loop's state in `run.json`: `first_look` and `extra`.
- The escalation's detail, which goes to the ledger's `escalation` line and to the gate file, after an extra attempt
  that did not pass: "4 attempts ended with N blocking finding(s) open; attempt 4 was one more than the bound of 3
  attempts, given once because the reviewers first looked at attempt 3, the last within the bound".
- Odin's line that starts an attempt ("attempt 4 of 4 starts with N finding(s) open") will say when the attempt is
  the extra one (task FL-T02).

## What does not change

- The bound of three attempts, and the count of attempts in the metrics: an extra attempt counts as an attempt.
- What blocks (a blocker or a major), what closes a finding, the three reviewers and their order.
- The rule of a later look, the modes, the hard approval points, the caps and the sandbox. An extra attempt still
  asks the budget before each session, and stops at a cap as any attempt does.

## How it is proved

- The loop's tests with scripted steps, for free (FL-T01): a loop whose first two attempts fail a check and whose
  third gets one major finding goes on to a fourth attempt and passes; and the bounds above.
- An engine test in Odin with a scripted loop (FL-T02).
- The next paid build counts the loops that took the extra attempt, and how each ended. It needs its own yes and cap.

## Size

Three pull requests: this folder, `jormungandr` (small) and `odin` (small, after `jormungandr` merges).
