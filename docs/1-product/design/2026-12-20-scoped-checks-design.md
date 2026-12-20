---
title: Scoped checks design doc
status: proposed
date: 2026-12-20
related: [../roadmap.md, ../../2-engineering/backlog.md, ../../5-research/2026-12-20-change-graph-shapes-by-task-size.md]
style: direction
---

# Scoped checks design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Sonnet 5.5), from a conversation held 2026-12-20 |
| **Within** | the engine and the realms: Odin runs the loop, the realm holds the check scripts, Voluspa holds the graph |
| **Engineering specs** | none yet. A spec and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

## 1. Summary

A task's loop runs the whole test suite of the leaf after every attempt. On Odin that is 7 to 8 minutes, and it is
about half of a run's wall time, although nearly every attempt that runs it passes. This design runs the whole suite
once per run, as the last rung of the last task, and runs only the tests a change touches after every other attempt.
CI runs the whole suite again on the pull request as a second check.

The aim behind it is that a pull request the factory opens is safe to merge, pending only a reviewer's approval. That
holds only if the factory has run the whole suite on the head it opens. So the run records that result, and the
script that opens pull requests refuses a run without it.

## 2. Intent

- **Decided:** once a pull request is open, it is safe to merge, pending only a reviewer's approval. CI is a second
  check, not the first.
- **Decided:** the whole suite runs once before the last task finishes, not after every attempt. Once per task may be
  enough, and once per run is the extreme.
- **Decided:** the design includes the last-task whole-suite run.
- **Proposed:** once per run is the default, and once per task is a setting for a leaf where late failures turn out
  to be common (§5.3).
- **Proposed:** the scoped form runs the tests a change adds or changes, not the packages it touches. The data in §4
  shows why.

## 3. Goals, non-goals, anti-goals

### Goals

1. Cut the checks' share of a run's wall time on a leaf with a slow suite, without cutting what a pull request is
   known to have passed.
2. A pull request the factory opens holds a recorded whole-suite pass on its head.
3. A check that misses a break costs the run one attempt at the end, never a merged defect.
4. Measure how often the scoped form passes a change that the whole suite fails, so the choice of frequency rests
   on a number.

### Non-goals

- Making the suite itself faster. Sharing test fixtures was tried on the engine's tests and saved nothing.
- Changing `static`, `tdd`, `deps`, `security` or `docs`. They stay on every attempt.
- Any rule for which tests CI runs. CI keeps running everything.
- Choosing a graph shape per task size. That is the graph-shapes work.

### Anti-goals

- A pull request whose head the factory never ran the whole suite on.
- A check that passes because it ran nothing. A scoped run that finds no test to run must fail, not pass.
- A loosened check in a realm that does not opt in. Today's behaviour stays the default for every leaf.

## 4. What is there today

The loop runs the realm's ladder after every attempt: `static`, `unit`, `tdd`, `deps`, `security`, `docs`. The
merge gate and the pointer move already run no check again, because their nodes say `recheck: changed`, so the cost
is in the loop alone.

The `unit` rung is `go test -race -count=1 ./...` on the whole leaf. The log of one Odin run, with the machine
otherwise idle, shows where the time goes:

| Package | Wall time |
| --- | --- |
| `internal/engine` | 441 s |
| `internal/cli` | 325 s |
| `internal/graphserve` | 97 s |
| `internal/runview` | 85 s |
| every other package | under 80 s each |

Packages run side by side, so the run takes as long as the slowest one: 7 to 8 minutes. The consequences:

- **Scoping to the packages a task touches saves little.** A task that touches `internal/engine` or `internal/cli`
  pays 5 to 7 minutes anyway, and the medium item in the lab changed files in both. Most work on Odin lands in one
  of the two.
- **Compiling the whole leaf is cheap.** It took about 25 seconds in the measurements made for this design.
- **Most attempts pass.** Of 24 `unit` runs in an earlier set of lab runs, 2 failed. The other 22 spent their
  minutes passing.
- **Once per task saves little, too.** About four tasks in five land on the first attempt, so the big run of 6 tasks
  ran the suite 7 times and would run it 6 times with once per task. Only once per run changes the cost: the big
  run drops from about 50 minutes of `unit` to about 14, which is one full run plus a scoped run per attempt.
- **Some tests guard other packages.** `internal/testguard` reads the test files of three other packages and fails
  a new test that does not run in parallel. A local model tripped it in two runs. A scoped form that runs only the
  changed tests would not run it, so the scoped form must include such guard packages (§5.1).

## 5. The design

### 5.1 A check has a scoped form and a full form

A realm's check can name two commands: the full one, which is today's, and a scoped one. The scoped `unit` of a Go
realm does two things:

1. It compiles every test binary of the leaf without running them, which catches a change that breaks a package it
   does not touch.
2. It runs the tests the attempt added or changed, in their packages, with the race detector. It finds them from the
   diff against the task's base, the way `tdd` finds new tests.
3. It runs every package the leaf lists as a guard, whole. A guard is a package whose tests read other packages'
   files, such as `internal/testguard`. The list is part of the realm's pack or the leaf's own file.

A realm that names no scoped form runs its full form on every attempt, as today.

### 5.2 The graph says when the full form runs

The loop gets a rule for when each check runs in its full form:

- **Every attempt:** the scoped form. This is the default of a loop that opts in.
- **The last task of the run, once its scoped rungs pass:** the full form of every check that has one, as the final
  rung of that attempt. A failure goes back to the implementer like any other finding: the same loop, the same
  attempt count.
- **Per task, as a setting:** the full form as the final rung of the first passing attempt of every task, not only
  the last (§5.3).

"The last task" is the last task of a leaf in the run. A run that changes two leaves runs the full form once in
each.

### 5.3 The setting

One setting in the graph's loop, `full: last | task`, with `last` the default of a loop that opts in. A loop that
names nothing keeps running the full form on every attempt. The setting exists so a leaf can move to `task` if the
ledger shows late failures often.

### 5.4 The record and the pull request

The ledger records each full-form run with the commit it ran on. The script that opens pull requests refuses a run
that holds no passing full-form record for the head it would push, in each leaf. CI stays as it is, and runs the
whole suite again on the pull request.

### 5.5 What the run learns

When a scoped form passes and the full form then fails, the ledger says so, with the failing tests. A report over the
runs gives the count of attempts a scoped form let through that the full form refused. That number decides whether
`last` is enough.

### 5.6 What changes where

| Where | Change |
| --- | --- |
| Gungnir | the pack schema takes a scoped command beside a check's full one, and the loop's `full:` setting |
| Odin | the loop picks the form from the setting and the task's place in the run, and writes the ledger record |
| the Go realms | a scoped `unit` script and the pack line that names it |
| Voluspa | the change graphs' implement loop opts in |
| Ouroboric | the pull-request script reads the record |

Odin's land and loop code and the realms' packs are guarded paths, so the work stops at `guardrail-change`, and a
person approves each pull request.

## 6. Approaches considered, and the order of work

1. **Scope by package.** Run only the packages a task touches. Cheap to build, and it saves nothing on a task in the
   two packages that set the wall time (§4). Rejected.
2. **Scope by test, whole suite at the end.** This design. It saves about 70% of the `unit` time of a run. Its cost
   is that a break outside the changed tests shows up in the last task, and the last task's implementer must fix
   it. Chosen.
3. **Whole suite once per task.** The safest of the three that save time, and it saves about 15 to 20%. Kept as the
   `task` setting.
4. **Leave the suite to CI alone.** The saving is the same as approach 2, but a pull request would be open before
   anything has run the suite, which breaks the decision in §2. Rejected.

The work goes in four steps, each green on its own, in this order:

1. The ledger record and the report of what a scoped form let through, with the full form still on every attempt.
   This measures before anything changes.
2. The scoped `unit` script and the pack line, behind the new schema field. No loop uses it yet.
3. The loop's `full:` setting and its schedule, and the change graphs opting in.
4. The pull-request script's refusal.

## 7. Open questions

1. **A late failure in the last task.** The break may come from an earlier task, and the last task's implementer
   fixes code it did not write. The finding names the failing tests and the commit that last changed each, and the
   implementer has every earlier commit in its branch. Is that enough, or should the finding go back to the task
   that caused it? Proposed: start with the last task, and move to `task` if the report shows this is common.
2. **A scoped form that finds no test.** An attempt that changes no test file is already refused by `tdd`. Proposed:
   a scoped run with nothing to run fails, and the finding says so.
3. **Where the guard list lives.** In the realm's pack it serves every leaf of the realm, which is wrong for a
   guard that belongs to one leaf. Proposed: the leaf's own file names its guards, never the realm's pack.
4. **A runtime realm's checks.** An integration check that needs a service has a different cost curve. Proposed: it
   keeps its full form on every attempt until measured, and this design covers the Go realms only.

## 8. Success

- On the Odin runs of the lab, the `unit` minutes of a run fall by at least 70%, at the same landing rate.
- No pull request is opened whose head has no passing full-form record.
- Over the first ten runs, the report counts every attempt a scoped form passed that the full form refused. Zero or
  one confirms `last`. More than two moves the setting to `task`.
- A leaf that opts in never fails CI on the whole suite after the factory's own full run passed on the same head.
