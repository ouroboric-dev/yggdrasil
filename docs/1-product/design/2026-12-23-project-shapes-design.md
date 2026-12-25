---
title: Project shapes design doc
status: accepted
date: 2026-12-23
related: [../charter.md, 2026-12-23-layers-design.md, 2026-12-21-multi-leaf-changes-design.md, ../../5-research/2026-12-23-operator-journey-audit.md, ../../3-using/explanation/what-the-factory-requires-of-a-project.md, ../../2-engineering/backlog.md]
style: direction
---

# Project shapes design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Fable 5.2), from a conversation held 2026-12-23 |
| **Within** | Odin makes the run's copy, finds the project and delivers the branches; Gungnir holds the schema of the new project file |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

This design carries out decisions 3 and 7 of the
[operator journey audit](../../5-research/2026-12-23-operator-journey-audit.md). It builds on the
[changes across repositories design](2026-12-21-multi-leaf-changes-design.md) for work across repositories. It
answers backlog items B-581, B-583 and the open part of B-587.

## 1. Summary

The operator sits in their repository and runs `ygg` there. The repository may be a single one, or an umbrella of
several. Either may sit inside a company's tree. `ygg` never works in the operator's checkout: each run works in a
copy that `ygg` makes, and the result comes back as a branch.

```text
operator's checkout  ──►  the run's copy (ygg's storage)  ──►  sandbox (mounts the copy)
        ▲                                                            │
        └──────────  a branch per changed repository  ◄──────────────┘
```

Three things are new:

1. **A single repository is a whole project.** It needs no umbrella. The run's documents land in its `docs/`.
2. **A run works in a copy of its own.** The operator's checkout need not be clean, or on `main`, and is not
   changed. The sandbox mounts the run's copy, and never a folder of the operator's.
3. **One run delivers its full scope across repositories,** as an ordered chain, from wherever the operator sits
   in a tree.

## 2. Intent

**Decided.** An umbrella is recommended and never required. What the factory needs is the context and the
standards of the work, and an umbrella is one way to give them. The shape of a project is the operator's choice.

**Decided.** The factory supports both a regular repository and an umbrella. In a domain of many services, where
a change to one needs a change to another, the operator may sit in the umbrella while the factory delivers tasks
across the repositories below, almost as if they were one repository. This is supported, not required.

**Decided.** `ygg` alone is always enough. Agents with skills are expected to be the main way operators use it;
those skills are not part of this design.

## 3. Goals, non-goals, anti-goals

### Goals

- A person with one repository runs the factory in it, with no umbrella and no submodule.
- A run never changes the operator's working tree, and does not need it clean.
- A project inside a company's tree runs where it is.
- One request can change several repositories, and the run is done only when all of them are delivered.
- One command starts a project of either shape.

### Non-goals

- **What a realm is, and whether a single repository needs one.** That is the design of the authoring path. Until
  then a project of either shape names a realm, as today.
- **Building a repository against another project's unmerged code.** The changes across repositories design
  rejects it, and says what holds inside one umbrella. The founder accepts a chain or a parallel delivery; this
  design takes the chain.
- **Opening pull requests from `ygg`.** `ygg` delivers branches. A tool of the operator opens the pull requests,
  as the company umbrella's script does today.
- **The layers of rules.** They are the [layers design](2026-12-23-layers-design.md),
  which already needs no umbrella.

### Anti-goals

- **A shape that the factory supports by a special case.** One mechanism serves every shape.
- **A path from an agent to the operator's git folder.**
- **A run that ends as done with part of its scope not delivered.**

## 4. What is there today

- **A project is a tree.** It needs an `umbrella.yaml`. Each repository that agents change (a leaf) is a git
  submodule that the file lists. The project itself cannot be a leaf: a child named `.` is refused by the schema.
- **A run works in place.** `--project` defaults to the current folder. The run branches in each leaf from its
  branch `main`, needs the leaf's working tree clean, and lands on the leaf's local `main`. Its records go to `.factory/` in
  the project.
- **The sandbox mounts the host.** A task's container gets the leaf's folder read-write and the leaf's git folder
  read-only, both as bind mounts. Gungnir requires the leaf's git folder to be inside `<parent>/.git/modules`,
  where the parent is the leaf's own umbrella. A project that is a submodule of a company's umbrella does not have
  that, and the run fails at the first task (B-587).
- **The maintainers work around it.** `ygg-backlog-run.sh`, in the company umbrella, makes a fresh clone of the
  project for each run, marks it the root of its own tree, and passes `--disposable-clone`. `ygg-run-prs.sh` then
  pushes branches and opens the pull requests.
- **Documents have fixed homes.** A graph's publish step writes the design, the spec and the plan under folders of
  the project, such as `1-product/design` and `2-engineering/specs` below the folder the graph names.
- **No command starts a project.** `ygg project init` needs an `umbrella.yaml` that no command writes (B-581).
- **Work across repositories is designed, not built.** The changes across repositories design groups a plan in parts,
  one for each repository, and stops at a `part-done` gate when every part left waits for another.

## 5. The design

### 5.1 Two shapes

**Decided.** A project has one of two shapes:

| Shape | What it is | Where the run's documents go |
| --- | --- | --- |
| A single repository | the repository is the whole project, and the one thing agents change | its own `docs/`, beside the code |
| An umbrella | several repositories under one, as today | the umbrella's `docs/`, as today |

**Decided.** A single repository may hold its own standards and guardrails, protected by code owners or by other
means its owner chooses. It is less protected than a layered setup, because the same people own the rules and the
code. That is the project owner's decision, and the documents for operators say so.

**Proposed.** A single repository is marked by a file `.ygg/project.yaml`, whose schema Gungnir holds:

```yaml
# .ygg/project.yaml
version: 1
realm: nidavellir-go
realm_version: 0.1.0
```

The example shows what is new. The file holds everything `umbrella.yaml` holds for a project (`owner`,
`visibility`, the runtime, the tracker, and the pins of the graph and the libraries that a run writes) and what a
child's record holds for a leaf (`realm`, `realm_version`). It has no `children`.

An umbrella keeps `umbrella.yaml`. A repository that has both is refused. For the engine, a single repository is a
tree of one node that is root and leaf at once; the rest of a run sees a leaf as it does today. When an umbrella
lists such a repository as a child and a run starts from the umbrella, the umbrella's record names the realm, and
`ygg doctor` warns when the two differ.

**Proposed.** In a single repository, one branch carries the documents and the code of a run, so one pull request
shows both.

**Proposed.** A single repository guards `.ygg/project.yaml` always, as `guardrails.yaml` guards itself: the file
names the realm, and so the checks. Nothing else is guarded unless the repository lists it, as today: a run reads
only the repository's own list. `ygg project init` writes a first list that holds `standards/**`. The layers
design adds the baseline of the layers above.

**Proposed.** A pointer step in a tree of one node runs its acceptance checks and moves nothing, because there is
no umbrella above to hold a pointer. The graphs stay the same for both shapes.

**Proposed.** The graph that builds new software works on a single repository that is empty: the realm's template
is laid down in the repository itself. On a repository that already has code, the change graphs are the ones to
run.

**Decided.** Either shape may sit inside a company's tree, as a submodule or not. It needs no special case,
because of §5.2.

### 5.2 A run works in a copy of its own

**Decided.** For every run, `ygg` makes a copy of the project in its own storage, at the commit the run starts
from. The operator's checkout is never changed, whatever its shape, and it does not need to be clean or on `main`.

**Decided.** The run's copy is in a workspace on the host, and the sandbox mounts it. The founder first chose to
copy the code into the container with no mount, then turned that down: when a container fails or the machine
shuts down, the work inside it would be lost. On the host the work of a task outlives its container.

**Proposed.** The copy stands alone: a full clone, or a git worktree where the builder shows it fits, which the
founder prefers. It is `ygg`'s own, in `ygg`'s storage. For an umbrella it holds the submodules too. The engine
works in it as it works in a project today, so its records are in the copy's `.factory/`. This is what
`ygg-backlog-run.sh` does by hand. A clone that borrows the objects of the operator's repository does not stand
alone: the git folder mounted in the sandbox would point at objects outside the mount.

**Proposed.** What an agent can reach is then the working tree of the copy, read-write, and the git folder of the
copy, read-only, as today. No folder of the operator's checkout is mounted, so the agent has no path to the
operator's git folder.

**Proposed.** A single repository's copy is laid out so that today's sandbox holds: its
working tree is a folder of the copy, and its git folder and the run's records are beside that folder, not in it.
The task then gets the working tree read-write and the git folder read-only, as a leaf does today, and it cannot
reach the records. This is a layout in `ygg`'s storage and no shape of the project. It needs no change to
Gungnir's guarded sandbox rule.

**Proposed.** The run starts from the head of the project's default branch as the operator's local repository has
it, or from the commit that a flag names. That one commit decides everything below it: each repository of an
umbrella starts at the commit the umbrella pins. Uncommitted changes are not part of the run, and `ygg` says so
when there are any. It also says so when the local branch holds commits its remote lacks, because they will be in
the delivered branch, and when a pin is behind its repository's default branch. The rule "each leaf has a branch
`main`" goes: the run targets each repository's default branch.

**Proposed.** Gungnir's rule on the place of the git folder changes, for a run to start from the top of a tree
with umbrellas inside umbrellas. Today the git folder of a leaf must be inside `<parent>/.git/modules`, where the
parent is the leaf's own umbrella; in a clone of a nested tree it is inside the git folder of the top. The rule
becomes: inside the run's copy. It still keeps every mount within what `ygg` made, and it is a change to guarded
code, so a person approves it in the change proposal of step 3.

### 5.3 The result is a branch

**Decided.** A run delivers a branch, and never lands on the operator's `main`.

**Proposed.** For each repository the run changed, `ygg` puts a branch into the operator's repository, made from
the commit the run landed in its copy. `ygg/<run-id>` is already the name of the run's working branch in each
leaf, so the builder picks a name that does not clash. Then:

- **With a remote,** `ygg run push <run-id>` pushes the branches and prints, for each, the repository and the
  branch. The operator or their tool opens the pull requests. `ygg` never pushes to the target branch.
- **With no remote,** the branch in the operator's repository is the delivery. The operator merges it.

**Proposed.** `ygg` writes a file in the run's records that lists each delivered repository, its branch, its base
commit and its landed commit. A tool that opens pull requests reads that file. `ygg-run-prs.sh` moves to it.

**Proposed.** A repository that the run created is delivered by the same rule. Today the graph that builds new
software creates each new leaf as a submodule inside the project. In the run's copy it is a repository on the
host from the moment it exists. `ygg` adds it to the git folder of the operator's umbrella as the repository of
the new submodule, and the umbrella's delivered branch lists it; the operator's working tree is not touched, and
the new repository appears when that branch is merged. With a hosted remote, the repository is created there at
the `repo-admin` approval point, as today. `ygg run rm` refuses to remove a run's copy that holds a repository
not yet delivered, as it refuses work that is not pushed.

**Proposed.** A pointer moves only to a merged commit. Inside the run's copy the run still moves the leaf's
pointer to the commit it landed, as today, so that acceptance runs against the whole project. That pointer is not
delivered: a squash merge gives the leaf's default branch another commit. The umbrella's branch is therefore made
after the leaf's merge, with the run's documents and each pointer at its merged commit. Until step 4 of §6 exists,
the second phase of `ygg-run-prs.sh` goes on making that branch, from the file above.

### 5.4 Where the operator sits

**Decided.** The operator sits in the repository, a single one or an umbrella.

**Proposed.** `ygg` finds the project from the current folder: the nearest folder, at or above it, that holds
`.ygg/project.yaml` or `umbrella.yaml`. `--project` names another. `ygg` prints the project it chose. In a tree
with umbrellas inside umbrellas, the nearest one is the project: an operator in the company's umbrella runs on the
whole tree, and one in a product's folder runs on the product.

**Proposed.** The scope of a run is the tree below its project. A request may name any repository of that tree,
at any depth.

**Decided** in the audit: the workspace is `ygg`'s storage. **Proposed:** the runs' copies live there, under the
work folder that `~/.ygg/config.yaml` names, one folder per run. `ygg run rm` removes a run's copy, as it removes
a disposable clone today.

### 5.5 One run, several repositories

**Decided.** One run delivers the full changed scope across many repositories. A chain or a parallel delivery are
both acceptable.

**Proposed.** The run follows the changes across repositories design: each part ends with its branch delivered,
and the run stops at `part-done` only when nothing else can go on. After a person merges, the factory moves the
next repository's pin and goes on. This design adds three rules:

- **Done means all of it (later).** In the [first version](../../2-engineering/changes/2026-12-25-changes-across-repositories/proposal.md)
  a run is done when its last part is delivered, a run of one part waits for no merge, and a person moves the pointers.
  After that, a run is done when every branch of its scope is delivered, the project's own last. A
  run that still waits for a merge, or has a pointer not yet moved, is not done, and its state names the
  repository it waits for. This holds for a run that changes one leaf of an umbrella too: it waits for the leaf's
  merge, then delivers the umbrella's branch. Today the script's second phase does that after the run has ended. A run
  with a dropped part ends as delivered in part, which is not done.
- **A person says it merged, and git checks it.** The run goes on only when a person approves the gate, which is
  never passed alone. The person fetches first; `ygg` fetches nothing, and looks in the default branch for a merge
  that brought exactly the delivered change. When it finds none, as after a review that changed something, it shows
  how to see the difference, and asks the person to name the merge commit with a flag, and records that. No forge is asked.
- **Pointers move up to where the run started (later).** When a changed repository sits two levels down, the pointer of
  each umbrella between it and the run's project moves too, each as a delivered branch of its own, lowest first.
  Above the run's project nothing moves: that is the business of whoever owns the tree above.

**Proposed.** Two things are called a pin, and both are moved, after the first version. That design's pin is a version in the next
repository's `go.mod`; this design's pointer is the commit an umbrella records for a submodule. After a
repository merges, the factory moves the `go.mod` pin of the next part first, and the pointers up the tree when
the parts below an umbrella are merged.

**Proposed.** When a run starts above the umbrella that holds a changed repository: the pins of the graph and the
libraries are those of the run's project; the realm of a repository is the one its own umbrella records; and the
run's documents go to the `docs/` of the run's project. `root: true` is no longer needed to run, since the nearest
project file decides; the field stays valid.

**Proposed.** The changes across repositories design stays a document of its own and is accepted or changed on
its own, with its open questions. It was widened on 2026-12-25. On dependencies, waiting and dropped parts it is
the later decision; on the merge check and the pointers this design is.

### 5.6 Starting a project

**Proposed.** `ygg project init` asks one question when no project file exists: one repository, or several. It
writes `.ygg/project.yaml` or a first `umbrella.yaml` (`root`, `owner`, `visibility`), and prints the next step.
With flags it asks nothing. The refusal that B-581 reports names this command. Gungnir's comment that Odin is the
only writer of `umbrella.yaml` stays true.

**Proposed.** The how-to on processes (B-583) links the page that this command gets.

## 6. Approaches considered, and the order of work

For where a run works:

| Approach | For | Against |
| --- | --- | --- |
| **A copy of its own on the host, mounted** (chosen) | every shape works one way; the checkout stays the person's; work outlives a container; the sandbox stays as it is | a copy costs time and disk |
| A copy of its own, copied into the sandbox with no mount | no mount of the host at all | a failed container or a shutdown loses the task's work; the sandbox, its checks and its services all change |
| In place, and the sandbox learns each nested shape | the smallest change; the work is visible in the checkout | a clean checkout on `main`; one run at a time; a new rule for each shape |

For a single repository, the founder turned down a hidden umbrella in `ygg`'s storage (the run's documents would
leave the repository) and a command that wraps the repository in a visible umbrella (the requirement would stay).

**Proposed** order of work:

1. **The run's copy and the branch.** `ygg run` makes its copy, the engine works in it as today, the result is
   `ygg/<run-id>` in the operator's repository, with the file of §5.3. A project that is a submodule of a company's
   tree then runs from its own folder, which closes the open part of B-587. `--disposable-clone` and
   `ygg-backlog-run.sh` lose their reason.
2. **The single repository,** with `.ygg/project.yaml`, the tree of one node, the layout of §5.2, and
   `ygg project init` (B-581, B-583).
3. **A run from the top of a nested tree,** with the changed rule of §5.2.
4. **The chain across repositories,** by the changes across repositories design and §5.5.

**Decided** (2026-12-25): steps 3 and 4 come right after step 1, before the single repository.

## 7. Changes to other documents

- [What the factory requires of a project](../../3-using/explanation/what-the-factory-requires-of-a-project.md):
  rewritten step by step as the requirements fall.
- The engineering spec: the tree of one node, the run's copy, the branch, by change proposal.
- The changes across repositories design: the three rules of §5.5.
- Odin's `README.md` and the runbook "First change on Yggdrasil": how a run starts and what it leaves.

## 8. What comes after

- **The authoring path:** what a realm is for, and processes that a project carries.
- **Skills and tools for agents** that drive `ygg` for an operator.
- **A parallel delivery** of several repositories as linked pull requests, if the chain proves too slow.
- **An adapter for forges,** if operators want `ygg` to open pull requests.

## 9. Open questions

- **Large repositories.** How long the run's copy takes for a repository of several gigabytes, and what it costs
  in disk when several runs are kept.
- **Runs in flight when this lands.** Whether a run started in place can be continued after step 1, or must end
  first.

## 10. Left to the builder

- A clone or a worktree for the run's copy, within the rule that it stands alone and is `ygg`'s own.
- The names of the flags and of the new command, and the wording of the question `ygg project init` asks.
- The layout of the runs' copies in `ygg`'s storage.

## 11. Success

- In a repository with no `umbrella.yaml` and no submodule, `ygg project init` and then `ygg run` deliver a branch
  that holds the spec, the plan and the code.
- A run starts while the operator's checkout has uncommitted changes on another branch. After the run, `git status`
  in the checkout shows what it showed before, and a branch `ygg/<run-id>` exists.
- From the folder of a project that is a submodule of a company's umbrella, a run reaches its first task and lands
  it.
- No container of a run mounts a folder of the operator's checkout. A machine that restarts in the middle of a
  task still has the task's files in the run's copy.
- A run started in the company's umbrella changes a repository two levels down.
- A run that creates a repository in an umbrella leaves the operator's working tree as it was, and the repository
  is there after the umbrella's branch is merged.
- A request that needs two repositories ends as done only after both are merged and each pin between them and the
  run's project has moved.
