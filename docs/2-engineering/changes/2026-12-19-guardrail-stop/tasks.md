---
title: Tasks for guardrail-change in Odin
status: implemented
date: 2026-12-19
related: [proposal.md, delta.md]
style: spec
---

# Tasks: Odin enforces `guardrail-change`

**As built (2026-12-19).** GS-T01 to GS-T07 are done. In odin: pull request 211 (the package), 212 (the land), 213
(the move), 214 (the guards on the guard; the first lists already existed in `odin`, `gungnir` and `gleipnir`) and 215
(the gate file's text). In ouroboric: pull request 212 (the smoke with `--guard`, passing on a real engine).

What the build settled:

- **The list at the base, not at a start commit.** A land compares `base..head`, with the list read at `base`, the
  commit `main` points at before the work lands. A move reads the parent's `HEAD`. Neither is ever the task's own
  commit, so no state records a start commit.
- **GS-T04 and GS-T05 had no pull request of their own.** The tests of #212 and #213 cover the waiver, the three
  modes and the run that touches nothing. The one gap the real engine showed, the gate file's fallback text from the
  shrink guard, is #215.
- **The pin exemption is in the package and no caller passes pins.** Odin pins before any leaf branch starts, so a
  pin is in no task's range. `guardrail.Check` takes the SHAs Odin made, and `merge` and `pointer` give none: a
  commit that looks like a pin and is not Odin's stops. Recording Odin's pin commits is for the day one falls inside
  a range.
- **The stop fires at land.** An early stop after the first attempt is still a follow-up.
- **`gungnir`'s `schema/**` entry guards 555 files.** It stops every task that changes a contract. A narrower entry,
  or none, is the founder's call.

How every task works:

- It starts from its repository's `origin/main`, on a branch, in a worktree.
- It writes its named test first and sees it fail.
- It runs the repository's whole suite and pre-commit.
- It ends with one pull request opened with `ouroboric/scripts/pr-open.sh`.

Sizes: S is under 100 changed lines, M is 100 to 400. The change is in `odin`, except GS-T07 and GS-T08.

```text
GS-T01 ─┬─ GS-T02 ─┐
        └─ GS-T03 ─┼─ GS-T04 ── GS-T05 ── GS-T06 ── GS-T08
                   │
GS-T07 (founder) ──┘
```

## Task GS-T01: the package `guardrail`

Layer `odin`. Size M. Depends on: nothing.

**Files:** Create `internal/guardrail/guardrail.go` and `guardrail_test.go`.

**Interfaces, produces:** `Check(ctx, git, start, to string, pins) error`: the list at `start`, the paths changed
between `start` and `to`, and a `*Error` with each path and its `why`, or nil. the pin rule inside it: a commit that touches `umbrella.yaml` is exempt only when it is one of `pins`, the SHAs
Odin made. Matching is Gungnir's `MatchGlob`.

- [ ] **Test first**, each seen failing: no file guards nothing; a change to a guarded path stops with its `why`; a
  rename out of a guarded path stops; a delete stops; the list at `start` is read, so a task that removes its own
  entry still stops; `guardrails.yaml` stops when absent from its own list; emptying it stops; a path under no
  entry passes; a path two entries match is named once with both reasons.
- [ ] **Test first, the pin rule:** a commit of `umbrella.yaml` that changes only `graph`, `graph_version` or a
  library pin passes; the same commit that also changes another key, or another file, stops; a task's own edit of
  the same keys in a commit that is not a pin stops.
- [ ] Commit: `odin: the guardrail package (GS-T01)`.

## Task GS-T02: `merge.Land` stops at a guarded path

Layer `odin`. Size M. Depends on: GS-T01.

**Files:** Modify `internal/merge/merge.go` (a `Guard` hook in `Spec`, run after the base merge and before the
checks), `internal/engine/land.go` (the hook, and the hard stop `GateGuardrailChange`), `internal/run/state.go` (the
waiver record, optional), and their tests.

- [ ] **Test first:** a branch that changes a guarded path is refused with the paths, the checks do not run, and
  `main` does not move; the engine raises `guardrail-change`; a branch that changes none lands as before.
- [ ] **Test first:** a state file written before this change loads and resumes.
- [ ] Commit: `odin: land stops at guardrail-change (GS-T02)`.

## Task GS-T03: `pointer.Move` stops at a guarded path

Layer `odin`. Size S. Depends on: GS-T01.

**Files:** Modify `internal/pointer/pointer.go` (the same hook, beside the shrink guard), `internal/engine/land.go`,
and their tests.

- [ ] **Test first:** moving a pointer that the parent's list guards stops, and the parent's `HEAD` does not move; a
  generated file on the list stops; a move of an unguarded pointer commits as before.
- [ ] Commit: `odin: the pointer move stops at guardrail-change (GS-T03)`.

## Task GS-T04: the waiver, and what the person sees

Layer `odin`. Size M. Depends on: GS-T02, GS-T03.

**Files:** Modify `internal/engine/gates.go` (approve sets the waiver, a separate one from shrink's), the gate file's
writer, the ledger line, and their tests.

- [ ] **Test first:** `ygg approve` at `guardrail-change` lets the next land or move through, and the one after it
  stops again; a shrink waiver does not pass a guardrail stop and the reverse; a rejection is refused as for any
  hard stop; the gate file lists each path with its `why`.
- [ ] Commit: `odin: approving guardrail-change (GS-T04)`.

## Task GS-T05: the stop in every mode, and a run that did not touch the list

Layer `odin`. Size S. Depends on: GS-T04.

**Files:** Modify `internal/engine/gates_test.go` and `internal/engine/land_test.go`.

- [ ] **Test first:** the stop fires in step-by-step, key-points and unattended modes, and no config passes it; a
  run that touches no guarded path raises no `guardrail-change`, so the stop does not fire on every run.
- [ ] Commit: `odin: guardrail-change in every mode (GS-T05)`.

## Task GS-T06: the free smoke

Layer `ouroboric`. Size M. Depends on: GS-T05.

**Files:** Modify `scripts/ygg-smoke-change.sh`, and Odin's `testdata/smoke-change` kit (a `guardrails.yaml` in the
fixture project and a second script whose task edits a guarded path).

- [ ] **Test first:** the smoke fails, for lack of the stop.
- [ ] A run whose task edits a guarded path stops at `guardrail-change` (exit code for a hard stop) and lands
  nothing; `ygg approve` lets it land; the run's own pin commits raise no stop; the original smoke still passes.
- [ ] Commit: `the change smoke covers guardrail-change (GS-T06)`.

## Task GS-T07 (founder): the first lists

Layer `odin`, `gungnir`. Size S. Depends on: nothing. It is itself a `guardrail-change`, and the pull request says so.

**Files:** Create `engine/odin/guardrails.yaml` and `engine/gungnir/guardrails.yaml`, each guarding what the
tree design's §10 example names: the approval points and their modes, what may land and the hard stops, the gate
store, the ledger, the locks, the shrink guard and the workflows.

- [ ] **Author:** propose the entries, each with a `why`. Run `scripts/guardrails-map.sh` on both repos and fix
  every `UNMATCHED`.
- [ ] **founder:** approve the lists. A list that is too wide stops every run; one that is too narrow guards nothing.

## Task GS-T08: fold, and the pins

Layer `yggdrasil`. Size S. Depends on: GS-T06, GS-T07.

**Files:** Modify `docs/2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md` (§7.1, §7.2, §15.4, from the delta),
this change's status, and the gitlinks of `odin` and `gungnir` at their `main`.

- [ ] **Test:** pre-commit and `check-standards` pass; each moved pointer is at its repo's `origin/main`.
- [ ] Commit: `guardrail-change folded, pointers moved (GS-T08)`.
