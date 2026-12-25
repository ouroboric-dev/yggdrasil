---
title: Multi-leaf changes design doc
status: accepted
date: 2026-12-21
related: [../roadmap.md, 2026-12-23-project-shapes-design.md, 2026-12-23-layers-design.md, ../../2-engineering/backlog.md, ../../5-research/2026-12-20-change-graph-shapes-by-task-size.md]
style: direction
---

# Multi-leaf changes design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Sonnet 5.5), from a conversation held 2026-12-21; widened 2026-12-25 with Claude Code (Opus 5.6) |
| **Within** | the engine and the realms: Odin plans and runs, Gleipnir holds the sandbox, the realm holds the check scripts |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

**Widened on 2026-12-25.** The draft spoke of the leaves of one umbrella, joined by versions in `go.mod`. The founder's
need is one change that spans several projects of a company, some of which depend on each other. A **repository** below
is a leaf of an umbrella, a project of its own, or a repository of a project further down the tree. Sections 4 and 5.4
keep the draft's words where they speak of Go modules.

## 1. Summary

A run of the change graph works on one leaf. The backlog's brief says "change one module" and refuses an item whose
Where names two. A large change often needs several leaves, and the factory cannot do it: on 2026-12-20 the fourth task
of B-494 needed a field in Gungnir's record schema, and the run in Odin could not add it.

This design lets one request name several repositories, in one project or in several projects of a company, and runs
them as one plan. Each repository is built and checked on its own, by its own rules, as today. Its part of the plan ends
with a pull request. A part that depends on another one starts after that one is merged; a part that depends on nothing
does not wait. A person decides at the start (the request and the plan) and at the end of each part (the pull request).

## 2. Intent

**Decided.** The factory should run big tasks through its graphs, and changes are sometimes needed in several places. A
rule of one leaf per run does not serve that. A person asks for the work at the start, and a person reviews each pull
request before it merges: those two are the human in the loop.

**Decided** (2026-12-25). One change may span several projects. Sometimes one depends on another, and then the changes are
coordinated. An operator who builds a company's products runs `ygg` from the company, the project or the repository.

**Decided** (2026-12-25). A dependency is satisfied when the first part is **merged**. A plan can mark a dependency as one
that must be **live** first, and the founder, or whoever approves the plan, confirms it there.

## 3. Goals, non-goals, anti-goals

### Goals

- One request, one proposal and one plan can name more than one repository, of one project or of several, and the
  factory carries them out in the order that their dependencies ask for.
- Parts that do not depend on each other do not wait for each other's merge.
- Each leaf's work ends in a pull request that a person reviews and merges, as now.
- The step between two leaves, the pin move, is done by the factory, not by hand.
- The backlog runner accepts an item whose Where names several leaves.

### Non-goals

- Building a leaf against a sibling's code that is not merged. That is the next section's constraint, and this design
  keeps it.
- Merging or approving a pull request. A person does both.
- Deploying anything, or finding out by itself whether something is live.
- Building two parts at the same moment. One run works on one part at a time (section 5.3).
- Changing the graph's other stages, the checks or the models.

### Anti-goals

- A run that edits the checks, prompts or graphs that judge it without a person's request for exactly that change.
- A project that is judged by another project's rules, or by none, because the run started above it.
- A chain that passes a leaf's pull request on, unreviewed, because the next leaf is waiting.

## 4. What is there today

- **Each leaf is a Go module of its own.** The Go realm builds and checks it with `GOWORK=off`, and its siblings are
  pinned by version in `go.mod`, with no `go.work` and no `replace`. The realm's implementer prompt says: a change that
  needs a sibling's new code cannot be built here; the sibling changes and is released first, then this leaf moves its
  pin in a change of its own.
- **The graph already allows several leaves.** The change graph's design says a change touches the leaves the project has,
  the plan's tasks each name a leaf layer, and the land and pointer-move steps run per task in that task's leaf. The
  script that opens pull requests already opens one per leaf in a run.
- **The brief forbids it.** `scripts/backlog-brief.py` writes "change one module, do not edit another leaf, a library, a
  realm or the umbrella" into every brief, and refuses an item that does not resolve to one leaf. The proposal then
  stops with `external-input` for an item that needs a second leaf.
- **A pin is moved by hand.** Pull requests such as "go.mod: gungnir at the merge commit" are made by a person after the
  sibling merges.
- **A realm or a library is pinned for a run.** Odin refuses to resume a run when the realm changed since it started,
  because the run's prompts and checks are then not the ones it began with. Changes to a realm or Voluspa have been made
  by hand (B-495, B-500, B-506), because they are not leaves of the project.
- **Evidence.** B-494's task 4 stopped for a field in Gungnir's schema. B-499 (a run's name) spans Odin and Gungnir.

## 5. The design

### 5.1 A request names its repositories

**Proposed.** The brief's rule becomes: the request names the repositories it touches, and the proposal confirms them or
corrects the list. Any repository of the tree below the folder where the run starts can be named, as the
[project shapes design](2026-12-23-project-shapes-design.md) says (section 5.4 there). So a change across two products of a
company starts in the company's folder. The backlog runner no longer refuses an item with several repositories; it
refuses one that names a path outside every repository of the tree.

### 5.2 The plan says what depends on what

**Proposed.** The plan is grouped by repository. The tasks of one repository are a **part** of the plan. The plan lists
each dependency between two parts, from two sources:

- **Found:** a repository requires another one by a version or a pointer that `ygg` can read, such as a pin in `go.mod` or
  a submodule.
- **Declared:** the plan's author writes it, with the reason in a sentence. This is for what no file shows, such as an API
  that a website calls, or a brand's colours that two products use.

A declared dependency may say `live`, with what has to be live and why. Without it, merged is enough. The person who
approves the plan sees every dependency and its reason, and each `live` as a question to confirm.

The plan check refuses a cycle, and a task that needs something new of another repository with no dependency between
them, as far as a file shows it. It cannot find a dependency that nobody declared. The spec's reviewer is asked for those.

### 5.3 A part ends with a pull request, and only what depends on it waits

**Proposed.** The run works on one part at a time, in an order that respects the dependencies. When a part's last task has
landed, its branch is delivered as for any run, and a person opens or approves its pull request. The run then goes on with
the next part whose dependencies are satisfied. When there is none, it stops at a gate called `leaf-done`, and names each
part that it waits for and what it needs: a merge, or something live. A run that waits holds no container and no session.

- **Merged:** a person resumes the run, and git confirms the merge, as the project shapes design says (section 5.5 there).
- **Live:** a person says so when they resume, and the run records who said it and when. `ygg` asks no server.
- **Changed in review:** the part that follows is built on what was merged, not on what the run delivered. When the merged
  commit is not the delivered one, the run stops and shows the difference, and the person says whether the plan still holds.
- **Turned down:** a person can drop a part. What depends on it is dropped too, and the rest goes on. The run then ends as
  delivered in part, and names what was dropped.

**Proposed.** Side by side building is left out: it multiplies the cost at one moment and the ways to fail, and most of
the waiting is for a person's merge, which this section already avoids.

### 5.4 What the next part gets

**Proposed.** Where the dependency is a pin, the factory moves it, as below. Where it is declared, no file moves: the run's
copy takes the first repository at its merged commit, and the sessions of the next part get the files that the plan names
from it, such as the description of an API, to read and not to change.

**Proposed.** Before the next segment, the factory brings the next leaf's `go.mod` to the merged commit of the leaf it
required: `go get` of that commit and `go mod tidy`, committed as a change of its own with the leaf's checks run on it.
It is a step the engine makes, not a task an implementer writes, so the implementer's rule against `replace` and
`go.work` stays as it is. A pin move that does not build stops the run for a person.

The squash merge gives the sibling's `main` a new commit id, so the move reads the merge commit from the leaf's remote,
as the umbrella's pointer move does today.

**Proposed.** Pointers up the tree move as the project shapes design says: each umbrella between a changed repository and
the place where the run started, lowest first, and nothing above that place.

### 5.5 Each repository keeps its own rules

**Proposed.** A part is bound by the layers of its own repository: the company's floor, then its product's, then its own,
as the [layers design](2026-12-23-layers-design.md) resolves them. Its checks, its guardrails and its code owners are its
own. The run's graph, libraries and limits are those of the project where the run started, and they can loosen nothing
below it. A stop for a change of a guardrail names the repository.

### 5.6 Realms and libraries

**Decided.** The guard against changing a realm or a library is not wanted: a person asks for the change and reviews the
pull request.

**Proposed.** A realm or a library becomes something the project can name as a leaf, so the plan can target it. Odin's
refusal to resume a run whose realm changed stays, because it protects the run's own consistency: a run that changes its
own realm is split in two runs by this design's own rule, the realm's segment first, as for any dependency.

Realms are retired by the [environment and process design](2026-12-23-environment-and-process-design.md). Until then this
section holds as it is, and it is built last or not at all.

### 5.7 What changes where

| Where | Change |
| --- | --- |
| `ouroboric/scripts/backlog-brief.py` | accept several repositories; new rules text |
| `odin` | a run from the top of a nested tree; the plan's parts, dependencies and their check; the `leaf-done` gate, with merged, live, changed and turned down; the pin move; the files of a merged part; a run delivered in part |
| `gungnir` | the dependency in the plan's schema; the rule on the place of a repository's git folder (guarded) |
| `voluspa` | the change graph's `leaf-done` node; what the planner and the spec's reviewer are asked about dependencies |
| `ouroboric/scripts/ygg-run-prs.sh` | open a part's pull request when it is delivered, not only at the run's end |
| `gleipnir` | none expected |

## 6. Approaches considered, and the order of work

1. **One run, one pull request per repository, with the pin move done by the factory (this design).** It keeps each leaf
   isolated and reviewed. It needs engine work and a gate that waits for a person's merge.
2. **A chain of runs, one per leaf, started by a person.** It needs no engine change and works today. It leaves the
   ordering and the pin move to a person, which is what makes big tasks slow.
3. **One run that builds the dependent leaf against the sibling's unmerged commit** (a `go.work` or `replace` in the
   sandbox). It is the fastest, and it breaks the realm's rule that a leaf is checked as a module of its own: the pull
   request would hold a pin that never existed. Rejected.

4. **A run for each project, started by an agent with a skill above `ygg`.** It needs no change to the engine, and each run
   stays small. The plan as a whole then lives nowhere that a person approves, and nothing holds a run back when the merged
   change is not the one it was planned on. It stays possible for whoever wants it.

**Order.** This is steps 3 and 4 of the project shapes design, right after the run's own copy:

1. A run starts at the top of a nested tree and changes one repository below it.
2. The parts, their dependencies and the check of the plan.
3. The gate, with merged, live, changed and turned down, and the delivery of each part.
4. The pin move, the files of a merged part, and the pointers up the tree.

Each step is tested on scripted agents first. The last proof is a real change across two products of a company, one of
which depends on the other.

## 7. Open questions

- **How long does a run wait?** A merge can take days, and other work reaches the same repositories. Proposed: no limit on
  the wait. The next part starts from the merged commit or a later one of the default branch, and its checks decide.
- **What does `ygg resume` do after a merge?** The run's clone holds the segment's commit, and the leaf's remote now has a
  squash commit with another id. The run has to bring the leaf to the remote's `main` before it goes on, as the
  umbrella step of the pull request script does.
- **Does a run across projects share one budget and one ledger?** Proposed: one run, so one ledger and the existing caps.
- **What does a run that changes its own realm do?** The resume refusal stays, so the realm's segment is a run of its own and
  the next segment starts as a new run after the realm merges. Say so in the proposal.

## 8. Success

- From a company's folder, one request changes the API of one product and the website of another that calls it. The API's
  part ends in a pull request. The website's part starts after the merge, reads the API's merged description, and ends in a
  pull request of its own, by the website's own checks.
- In the same request a third repository that depends on neither is delivered with no wait.
- With the dependency marked `live`, the website's part does not start on the merge alone.
- A request that names Gungnir and Odin runs as one plan: Gungnir's segment ends in a pull request, a person merges it,
  Odin's pin moves to the merge commit, and Odin's segment ends in its own pull request.
- B-499 is done that way with no hand-made pin move.
- No leaf is ever built against a sibling's code that is not merged, and no pull request is merged by the factory.
