---
title: Odin enforces the approval point guardrail-change
status: implemented
date: 2026-12-19
related: [delta.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../../1-product/design/2026-12-11-change-graph-design.md, https://github.com/ouroboric-dev/ouroboric/blob/main/docs/1-company/design/2026-12-11-tree-and-standards-design.md]
style: direction
---

# Change proposal: Odin enforces `guardrail-change`

## Bottom line

`guardrail-change` is a hard approval point on paper. Gungnir defines it, loads each repo's `guardrails.yaml` and
matches its globs. Odin never asks. A run can change a guarded path and land it with no stop.

The factory is about to change its own code, with a person only at the gates (self-hosting stage 1, part 2). Until
Odin enforces this point, the person is not at the gate that matters most. This change makes Odin stop when a
task's work would land a change to a guarded path, and names each path with its reason.

The rules are the tree design's §10. This proposal adds how Odin applies them, and settles the one question that
design left to stage 1: Odin's own pin commits.

## What changes

1. **A new package in Odin, `guardrail`.** It is pure: it reads a repo's list as it stood at the task's start
   commit, takes the changed paths between that commit and what would land (added, changed, deleted, both sides of
   a rename), and matches them with Gungnir's `MatchGlob`.
2. **Two call sites, inside the locks.** `merge.Land` calls it for a leaf, after the base is merged into the branch
   and before the checks; `pointer.Move` calls it for the parent, beside the shrink guard. A match is a
   `*guardrail.Error`, and the engine turns it into the hard stop `guardrail-change`.
3. **The stop names its paths.** The gate file lists each path with its `why`: "T003 changed
   `internal/engine/land.go` (what may land, and the hard stops)".
4. **`ygg approve` waives one land or move.** It is a waiver for the next land or move of that node, as the shrink
   guard has. It is a separate record: a shrink-guard waiver never excuses a guardrail stop, and the reverse.
5. **Odin's pins are not a stop, and nothing else is exempt.** See Decisions.

## Decisions

**Decided** (the founder, 2026-12-19):

- **Option A for the place:** the check lives in a new package called from inside `merge.Land` and `pointer.Move`.
  A pre-flight in the engine would run before the base merge and outside the lock, and a realm check would run
  beside code a task can change.
- **Odin's pin commits:** exempt only a commit whose whole change is Odin's own pin lines (the next rule).

**Proposed** (the author's call, with its reason; it stands for review with this proposal):

- **The pin rule.** Odin's pins (`pinGraph`, `ygg pin`) are single-purpose commits of `umbrella.yaml` made at run
  start, before any leaf branch starts. A task's range begins after them, so in the normal flow no stop fires on a
  pin. The exemption is a guarantee for a pin that ever falls inside a range: a commit passes only when it changes
  `umbrella.yaml` alone and only its graph, graph-version and library-pin keys. Odin parses the file before and
  after, and any other key, any other file, or a commit not made by Odin's pin function is a stop. A task cannot
  fake it by editing the same keys: the check is on the parsed difference and the commit's own shape, and the
  umbrella's list is read at the start commit, never the task's.
- **The first slice is rules 1 to 4, 6 and 7 of the tree design's §10:** when, which version, the stop, the list
  guards itself, no file, and a submodule path. It leaves out rule 5 (the merged `baseline.yaml` of the chain)
  and rule 8 (the security-suite count). Both need Odin to walk the chain of umbrellas and read a `suite:` count
  across versions. They are the next change, `guardrail-baseline`.
- **A stop at land, not earlier.** A task that touches a guarded path spends its whole loop before it stops. An
  early stop after the first attempt is cheaper, and the tree design says "before a task's work lands". It is a
  follow-up.
- **Approve only.** A hard stop takes `ygg approve` or a new run (spec §7.2), as the shrink guard does.
- **No config can loosen it.** It stops in every mode, as every hard point does. The approval point's name and
  its presence in `gungnir/gate.go`'s hard list are already guarded.

## Goals, non-goals and anti-goals

**Goals.** A run that would land a guarded path stops with the path and the reason. A run that touches none
does not stop. Odin's pins never stop a run.

**Non-goals.** The baseline chain and the suite count (above). The pull-request script, the release rule and the
backlog intake, which are the other stage 1 part 2 changes. Any change to a repo's `guardrails.yaml` lists beyond
GS-T07.

**Anti-goals.** A stop that fires on every run, which tells the founder nothing. A task that takes a path off the
list and lands in the same change. A rule a task can switch off by editing config. A waiver that carries over to
the next land or move.

## Risks

- **Two shared packages change** (`merge`, `pointer`), and so does the run state (a new waiver record). Each task
  writes its failing test first. The state field is optional, so a run saved before this change resumes.
- **A list that is wrong guards too much or too little.** `scripts/guardrails-map.sh` already reports a pattern
  that matches nothing; GS-T07 runs it on the lists it adds.
- **Guarding Odin's own files makes later changes to Odin stop.** That is the point. It also means the change that
  adds the lists (GS-T07) is itself a `guardrail-change`, approved by the founder in its pull request.
