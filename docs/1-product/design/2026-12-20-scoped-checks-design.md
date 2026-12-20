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
once per run, in a wrap-up step after the last task, and runs only the tests a change touches after every attempt.
If the whole suite fails, a short fix loop tries to repair it, and a person is asked when that gives up. CI runs the
whole suite again on the pull request as a second check.

The aim behind it is that a pull request the factory opens is safe to merge, pending only a reviewer's approval. That
holds only if the factory has run the whole suite on the head it opens. So the run records that result, and the
script that opens pull requests refuses a run without it.

## 2. Intent

- **Decided:** once a pull request is open, it is safe to merge, pending only a reviewer's approval. CI is a second
  check, not the first.
- **Decided:** the whole suite runs once before the run finishes, not after every attempt. Once per task may be
  enough, and once per run is the extreme.
- **Decided:** a wrap-up step after the last task runs the whole suite. If it fails, the step tries to fix it, and a
  person is asked at a gate when it cannot. The wrap-up has the failing tests and the run's diff as its context,
  which a task in the middle of the run does not have.
- **Decided:** the scoped form runs the guard packages of the leaf, and the leaf's own file lists them, never the
  realm's pack. Nothing org- or product-specific goes into a realm.
- **Proposed:** once per run is the default, and once per task is a setting for a leaf where late failures turn out
  to be common (§5.4).
- **Proposed:** the scoped form runs the tests a change adds or changes, not the packages it touches. The data in §4
  shows why.
- **Proposed:** the design covers the Go realms only. A check that needs a service keeps its full form on every
  attempt until it is measured.

## 3. Goals, non-goals, anti-goals

### Goals

1. Cut the checks' share of a run's wall time on a leaf with a slow suite, without cutting what a pull request is
   known to have passed.
2. A pull request the factory opens holds a recorded whole-suite pass on its head.
3. A check that misses a break costs the run a fix attempt at the end, or a person's decision, never a merged
   defect.
4. Measure how often the scoped form passes a change that the whole suite fails, so the choice of frequency rests
   on a number.

### Non-goals

- Making the suite itself faster. Sharing test fixtures was tried on the engine's tests and saved nothing.
- Changing `static`, `tdd`, `deps`, `security` or `docs`. They stay on every attempt.
- Any rule for which tests CI runs. CI keeps running everything.
- Choosing a graph shape per task size. That is the graph-shapes work.

### Anti-goals

- A pull request whose head the factory never ran the whole suite on.
- A check that passes because it ran nothing. The scoped form always compiles every test binary, and `tdd` already
  refuses a change to Go code with no new or changed test, so a scoped run never passes on nothing for a change that
  needs a test.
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
realm does three things:

1. It compiles every test binary of the leaf without running them, which catches a change that breaks a package it
   does not touch.
2. It runs the tests the attempt added or changed, in their packages, with the race detector. It finds them from the
   diff against the task's base, the way `tdd` finds new tests.
3. It runs every package the leaf lists as a guard, whole. A guard is a package whose tests read other packages'
   files, such as `internal/testguard`. The list is the leaf's own file, never the realm's pack, because a guard
   belongs to one leaf. The file is a guarded path, so a run cannot drop a guard from its own list.

A change with no Go code, such as one to the docs or the usage text, has no test to run. Its scoped `unit` passes on
the compile and the guards. A change to Go code with no changed test never reaches that case, because `tdd` refuses
it.

A realm that names no scoped form runs its full form on every attempt, as today.

### 5.2 The graph says when the full form runs

The loop gets a rule for when each check runs in its full form:

- **Every attempt of a task:** the scoped form. This is the default of a loop that opts in.
- **After the last task of a leaf in the run, in a wrap-up step:** the full form of every check that has one, on the
  leaf's branch as the pull request would carry it. A run that changes two leaves runs the wrap-up once in each.
- **Per task, as a setting:** the full form as the final rung of the first passing attempt of every task (§5.4).

### 5.3 The wrap-up step

The wrap-up is a node after the tasks, with no agent while the suite is green.

1. It runs the full forms. It runs no suite when a passing full-form record already exists for the head, the way a
   land with `recheck: changed` runs no check it already has. With the `task` setting, the last task's own full run is
   that record.
2. If they pass, the node ends, and the run goes on to the grade and the retrospective.
3. If a check fails, a fix loop starts with at most 2 attempts. Its implementer's brief is the failing tests, the
   commit that last changed each, the task that made that commit, and the whole diff of the run. Its checks are the
   full forms. The three reviewers run as in any loop.
4. If the loop gives up, the run stops at the escalation gate. The gate file holds the same brief and each attempt's
   findings. A person fixes it, sends it back with a note, or accepts the run as it is.

The fix loop may change a test that an earlier task left stale, and an agent that is told to make tests pass can
weaken one. So each existing test the wrap-up changes is listed by name in the pull request body, and the reviewers
see the diff of those tests.

### 5.4 The setting

One setting in the graph's loop, `full: last | task`, with `last` the default of a loop that opts in. A loop that
names nothing keeps running the full form on every attempt. The setting exists so a leaf can move to `task`, where a
late failure goes to the task that caused it, if the ledger shows late failures often.

### 5.5 The record and the pull request

The ledger records each full-form run with the commit it ran on. The script that opens pull requests refuses a run
that holds no passing full-form record for the head it would push, in each leaf. CI stays as it is, and runs the
whole suite again on the pull request.

### 5.6 What the run learns

When a scoped form passes and the full form then fails, the ledger says so, with the failing tests, and records how
the wrap-up ended: no fix needed, fixed in attempt 1 or 2, or escalated. A report over the runs gives the count of
attempts a scoped form let through that the full form refused, and what the fix loop did with them. That number
decides whether `last` is enough.

### 5.7 What changes where

| Where | Change |
| --- | --- |
| Gungnir | the pack schema takes a scoped command beside a check's full one, the guard list's file, and the loop's `full:` setting |
| Odin | the loop picks the form from the setting, the wrap-up node and its fix loop, the escalation brief, and the ledger record |
| the Go realms | a scoped `unit` script and the pack line that names it |
| the leaf | its own file of guard packages, as a guarded path |
| Voluspa | the change graphs opt in and gain the wrap-up node |
| Ouroboric | the pull-request script reads the record and lists the existing tests the wrap-up changed |

Odin's land and loop code and the realms' packs are guarded paths, so the work stops at `guardrail-change`, and a
person approves each pull request.

## 6. Approaches considered, and the order of work

1. **Scope by package.** Run only the packages a task touches. Cheap to build, and it saves nothing on a task in the
   two packages that set the wall time (§4). Rejected.
2. **Scope by test, whole suite at the end.** This design. It saves about 70% of the `unit` time of a run. Its cost
   is that a break outside the changed tests shows up at the end, after the tasks. Chosen.
3. **Whole suite once per task.** The safest of the three that save time, and it saves about 15 to 20%. Kept as the
   `task` setting.
4. **Leave the suite to CI alone.** The saving is the same as approach 2, but a pull request would be open before
   anything has run the suite, which breaks the decision in §2. Rejected.

Who fixes a late failure was also weighed:

- **The last task's implementer.** No new node, but the task's reviewers judge it against its own criteria, so fixes
  to other code look out of scope, and its attempts go to a break it did not cause. Rejected.
- **A wrap-up step with a fix loop, then a person.** The brief is only the failure and the run's diff, so
  attribution is clean. Chosen.
- **A person on every failure.** No context is lost, but every red suite interrupts one. Kept as the end of the
  wrap-up, when its fix loop gives up.

The work goes in four steps, each green on its own, in this order:

1. The ledger record and the report of what a scoped form let through, with the full form still on every attempt.
   This measures before anything changes.
2. The scoped `unit` script, the guard list and the pack line, behind the new schema fields. No loop uses them yet.
3. The loop's `full:` setting and its schedule, the wrap-up node with its fix loop and escalation brief, and the
   change graphs opting in.
4. The pull-request script's refusal and its list of changed tests.

## 7. Open questions

1. **Can the graph run a loop only when a check fails?** The `merge` node's `back_to` is close, but the spec has to
   confirm it. If it cannot, the fallback is to always run the wrap-up loop's implementer, at a cost of about 5
   minutes and one round of reviewers per run.
2. **Does the wrap-up know which task made a commit?** The ledger holds each landed commit and its task. The spec
   confirms that the brief can name the task of a failing test's last commit.

## 8. Success

- On the Odin runs of the lab, the `unit` minutes of a run fall by at least 70%, at the same landing rate.
- No pull request is opened whose head has no passing full-form record.
- Over the first ten runs, the report counts every attempt a scoped form passed that the full form refused, and how
  each wrap-up ended. Zero or one confirms `last`. More than two moves the setting to `task`.
- No wrap-up fix loop weakens an existing test without the pull request body naming it.
- A leaf that opts in never fails CI on the whole suite after the factory's own full run passed on the same head.
