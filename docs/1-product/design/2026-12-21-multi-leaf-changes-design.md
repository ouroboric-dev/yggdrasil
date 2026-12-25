---
title: Changes across repositories design doc
status: accepted
date: 2026-12-21
related: [../roadmap.md, 2026-12-23-project-shapes-design.md, 2026-12-23-layers-design.md, ../../2-engineering/backlog.md, ../../5-research/2026-12-20-change-graph-shapes-by-task-size.md]
style: direction
---

# Changes across repositories design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Sonnet 5.5), from a conversation held 2026-12-21; widened 2026-12-25 with Claude Code (Opus 5.6) |
| **Within** | the engine and the realms: Odin plans and runs, Gleipnir holds the sandbox, the realm holds the check scripts |
| **Engineering specs** | the [first version](../../2-engineering/changes/2026-12-25-changes-across-repositories/proposal.md), in two steps |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversations of 2026-12-21 and 2026-12-25. **Proposed** is the author's call,
with its reason.

**Widened on 2026-12-25.** The draft spoke of the leaves of one umbrella, joined by versions in `go.mod`. The founder's
need is one change that spans several projects of a company, some of which depend on each other. A **repository** below
is a leaf of an umbrella, a project of its own, or a repository of a project further down the tree.

## 1. Summary

A large change often needs several repositories. The change graph can carry several leaves of one umbrella, but the
backlog's brief says "change one module" and refuses an item whose Where names two, and no run reaches across projects.
On 2026-12-20 the fourth task of B-494 needed a field in Gungnir's record schema, and the run in Odin could not add it.

This design lets one request name several repositories, in one project or in several projects of a company, and runs
them as one plan. Each repository is built and checked on its own, by its own rules, as today. Its part of the plan ends
with a pull request. A part that depends on another project's part starts after that one is merged; a part that depends
on nothing does not wait. A person decides at the start (the request and the plan) and at the end of each part (the
pull request).

## 2. Intent

**Decided.** The factory should run big tasks through its graphs, and changes are sometimes needed in several places. A
rule of one leaf per run does not serve that. A person asks for the work at the start, and a person reviews each pull
request before it merges: those two are the human in the loop.

**Decided** (2026-12-25). One change may span several projects. Sometimes one depends on another, and then the changes are
coordinated. An operator who builds a company's products runs `ygg` from the company, the project or the repository.

**Decided** (2026-12-25). A dependency is satisfied when the first part is **merged**. A plan can mark a dependency as one
that must be **live** first, and the founder, or whoever approves the plan, confirms it there.

**Decided** (2026-12-25). Inside one umbrella, where one repository `consumes` the other, a part may start from the landed
commit that is not merged yet, as today. A plan visits a repository once; a later cleanup there is a second request.

**Decided** (2026-12-26). The first version is smaller and comes in two steps (section 6). In it the factory does not test
the parts together after the merges: each repository's own CI checks its part. What is marked **later** below is not in it,
and a person does it by hand meanwhile.

## 3. Goals, non-goals, anti-goals

### Goals

- One request, one proposal and one plan can name more than one repository, of one project or of several, and the
  factory carries them out in the order that their dependencies ask for.
- A part that waits for no merge is built before any that does. In the first version, a second part that waits does wait
  for the first one.
- Each part ends in a pull request that a person reviews and merges, as now.
- The step between two parts is done by the factory: the files of the merged part and, later, the pin move.
- Later, the backlog runner accepts an item whose Where names several repositories.

### Non-goals

- Building a part against code of another project, or behind a pin, that is not merged.
- Merging or approving a pull request. A person does both.
- Deploying anything, or finding out by itself whether something is live.
- Building two parts at the same moment. One run works on one part at a time (section 5.3).
- Changing the graph's other stages, the checks or the models.

### Anti-goals

- A run that edits the checks, prompts or graphs that judge it without a person's request for exactly that change.
- A project that is judged by another project's rules, or by none, because the run started above it.
- A run that passes a part's pull request on, unreviewed, because the next part is waiting.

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
- **Inside one umbrella, a consumer does not wait.** A leaf that `consumes` another one gets that leaf's contract at the
  commit the project records, which in a run is the landed one, not yet merged.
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
[project shapes design](2026-12-23-project-shapes-design.md) says (section 5.4 there). The backlog runner refuses only an
item that names a path outside every repository of the tree.

**Proposed.** A change across two products of a company starts in the company's folder, which needs an `umbrella.yaml`
that lists its products. Until `ygg project init` exists, it is written by hand. A product that is itself one repository
waits for the single repository (order of work in section 6).

### 5.2 The plan says what depends on what

**Proposed.** The plan is grouped by repository. The tasks of one repository are a **part** of the plan, and a repository
comes once, also when it sits at two places in the tree. A change that must return to a repository, such as adding to an
API, moving its website and then removing the old field, is two requests, and the plan check says so.

**Proposed.** The plan lists each dependency between two parts, from two sources:

- **Found:** a task needs something new of another repository that its own requires in a way `ygg` can read: a pin in
  `go.mod`, a submodule, or `consumes` in `umbrella.yaml`.
- **Declared:** the plan's author writes it, with the reason in a sentence. This is for what no file shows, such as an API
  that another product's website calls, or a brand's colours that two products use.

A declared dependency may say `live`, with what has to be live and why. Without it, merged is enough. The plan also says
for each part why it is safe to merge alone, because nothing undoes a merge when a later part fails or is turned down.

**Proposed.** A plan with more than one part, or with a `live`, stops at the plan gate in every mode. One person approves
it, and sees every dependency with its reason, and each `live` as a question to confirm. Each repository's code owners
approve its pull request.

**Proposed.** The plan check refuses a cycle, and two changed repositories that `consumes` or a pin joins, with no
dependency between them in the plan. It cannot find a dependency that nobody declared. The spec's reviewer is asked
for those.

### 5.3 A part ends with a pull request, and only what depends on it waits

**Proposed.** The run works on one part at a time, in an order that respects the dependencies. A part starts from its
repository's default branch at that moment. When its last task has landed, `ygg` delivers its branch while the run goes
on, with the approved spec in a file beside it, and a person reviews and merges its pull request, whose text holds that
spec. `ygg` opens none: that is the operator's, or a script's.

**Proposed.** The parts have one fixed order, those that need no merge first. Before a part whose dependencies are not
satisfied, the run stops at a gate called `part-done`, and names what it waits for: a merge, or something live. The gate is
never passed alone, in any mode. A run that waits holds no container and no session.

**Proposed.** A part that starts from a landed commit inside one umbrella does not wait (section 2). Its pull request
then names the one to merge first. When that one changes in review, the run stops and shows the difference for both.
Between projects, and for a pin, a part waits for the merge.

- **Merged:** a person fetches, and approves the gate. `ygg` fetches nothing: it reads the default branch as the person
  fetched it, and git confirms that the merge brought exactly the delivered change.
- **Live:** a person says so when they approve, and the run records who said it and when. `ygg` asks no server.
- **Changed in review:** the part that follows is built on what was merged, not on what the run delivered. When the merged
  change is not the delivered one, by the same check, the run stops and shows the difference, and the person says whether
  the plan still holds.
- **Turned down (later):** a person can drop a part. What depends on it is dropped too, and the rest goes on. The run then ends as
  **delivered in part**, which is a state of its own and not done, and names what was dropped.

**Proposed.** Side by side building is left out: it multiplies the cost at one moment and the ways to fail, and most of
the waiting is for a person's merge, which this section already avoids.

### 5.4 What the next part gets

**Proposed.** Where the dependency is declared, no file moves: the sessions of the next part get the files that the plan
names from the first repository at its merged commit, such as the description of an API,
to read and not to change.

**Proposed, later.** Where the dependency is a pin in `go.mod`, the factory moves it before the next part starts: `go get` of the
merged commit and `go mod tidy`, committed as a change of its own with the repository's checks run on it. The engine makes
this step, not an implementer, so the implementer's rule against `replace` and `go.work` stays as it is. A pin move that
does not build stops the run for a person. The first version moves Go pins only; a pin of another kind is a declared
dependency and a task.

**Proposed.** A squash merge gives the default branch a new commit id, so the move reads the merge commit from the
repository's remote, as the second phase of `ygg-run-prs.sh` does today.

**Proposed, later.** Pointers up the tree move as the project shapes design says: each umbrella between a changed repository and
the place where the run started, lowest first, and nothing above that place. A repository that sits at two places has its
pointer moved at both.

### 5.5 Each repository keeps its own rules

**Proposed.** A part is bound by the layers of its own repository: the company's floor, then its product's, then its own,
as the [layers design](2026-12-23-layers-design.md) resolves them. Its checks, its guardrails and its code owners are its
own. The run's graph, libraries and limits are those of the project where the run started, and they can loosen nothing
below it. A stop for a change of a guardrail names the repository.

**Proposed.** Until the layers are in a run (L3 and L4 of that design), a repository's own `guardrails.yaml` binds its
part, as today. After that, the config is checked against the floor of every named repository when the plan is known.

### 5.6 Realms and libraries

**Decided.** The guard against changing a realm or a library is not wanted: a person asks for the change and reviews the
pull request.

**Proposed.** A realm or a library becomes something the project can name as a repository, so the plan can target it.
Odin's refusal to resume a run whose realm changed stays, because it protects the run's own consistency: a change to a
realm and to what uses it is two runs, the realm's first, because a run cannot change its own realm.

Realms are retired by the [environment and process design](2026-12-23-environment-and-process-design.md). Until then this
section holds as it is, and it is built last or not at all.

### 5.7 What changes where

| Where | Change |
| --- | --- |
| `ouroboric/scripts/backlog-brief.py` | later: accept several repositories; new rules text |
| `odin`, the tree | a run from the top of a nested tree: the list of repositories, their realms, the copy, what the planner reads and its cap, and acceptance in the nearest umbrella |
| `odin`, the plan | the parts, the dependencies and their check; the stop at the plan gate |
| `odin`, the walk | by part, in a fixed order; `part-done`, with merged, live and changed. Later: turned down, and a run delivered in part |
| `odin`, between parts | the files of a merged part; the start from the default branch. Later: the pin move, with where `go get` runs and what it may reach |
| `gungnir` | the part and the dependency in the plan's schema, with its reason and `live`; `part-done` in the list of gates that always stop. The rule on the place of a repository's git folder stays: in the run's copy an umbrella has a real `.git` |
| `voluspa` | the change graph serves APIs and websites too, and asks for parts with a flag; it gets no new node |
| `jormungandr` | what the planner and the spec's reviewer are asked about dependencies |
| the [run copy change](../../2-engineering/changes/2026-12-25-run-copy-and-single-repository/proposal.md) | amended: a part is delivered when it ends, not only when the run is done; the copy holds the repositories below the project's own leaves. The push stays the only command with the operator's git settings |
| `ouroboric/scripts/ygg-run-prs.sh` | later: open a part's pull request when it is delivered, not only at the run's end, with the approved spec in its text and the pull request to merge first |
| `gleipnir` | to be checked in step 1 |

## 6. Approaches considered, and the order of work

1. **One run, one pull request per repository, with the pin move done by the factory (this design).** It keeps each
   repository isolated and reviewed. It needs engine work and a gate that waits for a person's merge.
2. **A chain of runs, one per repository, started by a person.** It needs no engine change and works today. It leaves the
   ordering and the pin move to a person, which is what makes big tasks slow.
3. **One run that builds behind a pin against the unmerged commit** (a `go.work` or `replace` in the sandbox). It is the
   fastest, and it breaks the realm's rule that a repository is checked as a module of its own: the pull request would
   hold a pin that never existed. Rejected.
4. **A run for each project, started by an agent with a skill above `ygg`.** It needs no change to the engine, and each run
   stays small. The plan as a whole then lives nowhere that a person approves, and nothing holds a run back when the merged
   change is not the one it was planned on. It stays possible for whoever wants it.

**Decided** (2026-12-25). This comes right after the run's own copy, before the single repository. It is steps 3 and 4 of
the project shapes design.

**Decided** (2026-12-26), the order of work:

1. **A company whose repositories are direct leaves:** the change graph on an API and on a website, the parts and their
   dependencies, the delivery of each part, and `part-done` with merged, live and changed.
2. **Straight after, products with repositories of their own:** a run from the top of a nested tree.
3. **Later:** first the realms and skills that a waiting run keeps; then the pin move, the pointers up the tree, dropping
   a part, and the company's scripts.

Each step is tested on scripted agents first. The last proof is a real change in a company of which one repository
depends on another.

## 7. Open questions

- **How long does a run wait?** A merge can take days, and other work reaches the same repositories. Proposed: no limit on
  the wait. The next part starts from the merged commit or a later one of the default branch, and its checks decide.
- **What may change while a run waits?** Today a resume refuses when the graph, the skills, the realm or a config inside a
  project changed. Proposed: a run that waits keeps those it began with, from its own copy, so an update of the operator's
  does not end it. This comes after the first version. Until then such an update ends the run.
- **Does a run across projects share one budget and one ledger?** Proposed: one run, so one ledger and the existing caps.

## 8. Success

- From a company's folder, one request changes the API of one product and the website of another that calls it. The API's
  part ends in a pull request. The website's part starts after the merge, reads the API's merged description, and ends in a
  pull request of its own, by the website's own checks.
- In the same request a third repository that depends on neither is delivered with no wait.
- With the dependency marked `live`, the website's part does not start on the merge alone.
- Later, with the pin move: a request that names Gungnir and Odin runs as one plan: Gungnir's part ends in a pull request, a person merges it,
  Odin's pin moves to the merge commit, and Odin's part ends in its own pull request.
- Later: B-499 is done that way with no hand-made pin move.
- No part is built against code of another project, or behind a pin, that is not merged, and the factory merges no pull
  request.
