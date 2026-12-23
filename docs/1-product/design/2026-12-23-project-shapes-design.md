---
title: Project shapes design doc
status: proposed
date: 2026-12-23
related: [../charter.md, 2026-12-21-multi-leaf-changes-design.md, ../../5-research/2026-12-23-operator-journey-audit.md, ../../3-using/explanation/what-the-factory-requires-of-a-project.md, ../../2-engineering/backlog.md]
style: direction
---

# Project shapes design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Fable 5.2), from a conversation held 2026-12-23 |
| **Within** | Odin makes the run's copy, finds the project and delivers the branches; Gleipnir's sandbox takes a copy in place of a mount; Gungnir holds the schema of the new project file |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

This design carries out decisions 3 and 7 of the
[operator journey audit](../../5-research/2026-12-23-operator-journey-audit.md). It builds on the
[multi-leaf changes design](2026-12-21-multi-leaf-changes-design.md), a draft, for work across repositories. It
answers backlog items B-581, B-583 and the open part of B-587.

## 1. Summary

The operator sits in their repository and runs `ygg` there. The repository may be a single one, or an umbrella of
several. Either may sit inside a company's tree. `ygg` never works in the operator's checkout: each run works in a
copy that `ygg` makes, and the result comes back as a branch.

```text
operator's checkout  ──►  the run's copy (ygg's storage)  ──►  sandbox (a copy, no mount)
        ▲                                                            │
        └──────────  a branch per changed repository  ◄──────────────┘
```

Three things are new:

1. **A single repository is a whole project.** It needs no umbrella. The run's documents land in its `docs/`.
2. **A run works in a copy of its own.** The operator's checkout need not be clean, or on `main`, and is not
   changed. The sandbox receives a copy of the code and no mount of a folder on the host.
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
- **Building a repository against a sibling's unmerged code.** The multi-leaf design rejected it. The founder
  accepts a chain or a parallel delivery; this design takes the chain.
- **Opening pull requests from `ygg`.** `ygg` delivers branches. A tool of the operator opens the pull requests,
  as the company umbrella's script does today.
- **The layers of rules.** They are the [layers design](https://github.com/ouroboric-dev/yggdrasil/pull/490),
  which already needs no umbrella.

### Anti-goals

- **A shape that the factory supports by a special case.** One mechanism serves every shape.
- **A path from an agent to the operator's git folder.**
- **A run that ends as done with part of its scope not delivered.**

## 4. What is there today

- **A project is a tree.** It needs an `umbrella.yaml`. Each repository that agents change (a leaf) is a git
  submodule that the file lists. The project itself cannot be a leaf: a child named `.` is refused by the schema.
- **A run works in place.** `--project` defaults to the current folder. The run branches in each leaf, needs the
  leaf on `main` with nothing uncommitted, and lands on the leaf's local `main`. Its records go to `.factory/` in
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
- **Work across leaves is a draft.** The multi-leaf design orders a plan by leaf, stops at a `leaf-done` gate for
  each leaf's pull request, and moves the next leaf's pin after a person merges. It is not built.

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

An umbrella keeps `umbrella.yaml`. A repository that has both is refused. For the engine, a single repository is a
tree of one node that is root and leaf at once; the rest of a run sees a leaf as it does today.

**Proposed.** In a single repository, one branch carries the documents and the code of a run, so one pull request
shows both. The guarded paths apply as in any repository: a task that changes `docs/` paths the repository guards,
or its `standards/`, stops at `guardrail-change`.

**Decided.** Either shape may sit inside a company's tree, as a submodule or not. It needs no special case,
because of §5.2.

### 5.2 A run works in a copy of its own

**Decided.** For every run, `ygg` makes a copy of the project in its own storage, at the commit the run starts
from. The operator's checkout is never changed, whatever its shape, and it does not need to be clean or on `main`.

**Decided.** The code reaches the sandbox as a copy and not as a mount. `ygg` copies the target branch into the
sandbox and takes the result out as commits. An agent then has no path to a git folder on the host.

**Proposed.** The mechanism has two parts, and they are built apart (§6):

- **The run's copy, on the host.** A clone that borrows the objects of the operator's repository, or a git
  worktree: the builder chooses, and the founder prefers worktrees where they fit. It is `ygg`'s own, in `ygg`'s
  storage. For an umbrella it holds the submodules too. The engine works in it as it works in a project today, so
  its records are in the copy's `.factory/`. This is what `ygg-backlog-run.sh` does by hand.
- **The sandbox's copy.** The task's container receives the leaf's files at the task's starting commit, and `ygg`
  reads the changed files back to make the commit outside. No folder of the host is mounted for the code.

**Proposed.** The run starts from the head of the project's default branch as the operator's repository has it,
or from the commit that a flag names. Uncommitted changes are not part of the run, and `ygg` says so when there
are any. The rule "each leaf has a branch `main`" goes: the run targets the repository's default branch.

**Proposed.** Copy-in lifts Gungnir's rule on the place of the git folder, since no git folder is mounted. That is
what lets a run start from the top of a tree with umbrellas inside umbrellas. With the run's copy alone, a nested
leaf's git folder is still not where the rule wants it.

**Proposed.** A spike comes before copy-in is planned. Today's sandbox, its check ladder, its service containers
and its grading all assume a mounted folder. The spike proves, on one realm with services: the checks run on a
copied tree, the result comes out whole (added, changed, deleted and renamed files, and file modes), and the time
for a large repository is acceptable.

### 5.3 The result is a branch

**Decided.** A run delivers a branch, and never lands on the operator's `main`.

**Proposed.** For each repository the run changed, `ygg` puts a branch `ygg/<run-id>` into the operator's
repository, fetched from the run's copy. Then:

- **With a remote,** `ygg run push <run-id>` pushes the branches and prints, for each, the repository and the
  branch. The operator or their tool opens the pull requests. `ygg` never pushes to the target branch.
- **With no remote,** the branch in the operator's repository is the delivery. The operator merges it.

**Proposed.** `ygg` writes a file in the run's records that lists each delivered repository, its branch, its base
commit and its landed commit. A tool that opens pull requests reads that file. `ygg-run-prs.sh` moves to it.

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

**Proposed.** The run uses the chain of the multi-leaf design: the plan is ordered by repository, each
repository's segment ends at the `leaf-done` gate with its branch delivered, and after a person merges it the
factory moves the next repository's pin and goes on. This design adds three rules to that draft:

- **Done means all of it.** A run with a segment not yet delivered, or a pin not yet moved, is not done. Its state
  names the repository it waits for.
- **Merged is read from git.** The run goes on when the repository's target branch, fetched from its remote or
  from the operator's repository, holds the delivered change. No forge is asked.
- **Pins move up to where the run started.** When a changed repository sits two levels down, the pin of each
  umbrella between it and the run's project moves too, each as a delivered branch with a pull request of its own,
  lowest first. Above the run's project nothing moves: that is the business of whoever owns the tree above.

**Proposed.** The multi-leaf design stays a document of its own and is accepted or changed on its own. Where the
two differ, this one's three rules are the later decision.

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
| **A copy of its own, copied into the sandbox** (chosen) | every shape works one way; the checkout stays the person's; no path from an agent to the host's git | the sandbox changes; a copy costs time |
| In place, and the sandbox learns each nested shape | the smallest change; the work is visible in the checkout | a clean checkout on `main`; one run at a time; a new rule for each shape |
| A worktree or a clone, mounted | cheap | the mount is a path to a git folder on the host |

For a single repository, the founder turned down a hidden umbrella in `ygg`'s storage (the run's documents would
leave the repository) and a command that wraps the repository in a visible umbrella (the requirement would stay).

**Proposed** order of work. The author told the founder "copy-in first"; this order differs, because step 1 is
what the maintainers' script already does and it helps at once. The spike of step 3 can start at any time.

1. **The run's copy and the branch.** `ygg run` makes its copy, the engine works in it as today, the result is
   `ygg/<run-id>` in the operator's repository, with the file of §5.3. A project that is a submodule of a company's
   tree then runs from its own folder, which closes the open part of B-587. `--disposable-clone` and
   `ygg-backlog-run.sh` lose their reason.
2. **The single repository,** with `.ygg/project.yaml`, the tree of one node, and `ygg project init` (B-581,
   B-583).
3. **Copy-in,** after its spike. A run can then start from the top of a nested tree.
4. **The chain across repositories,** by the multi-leaf design and §5.5.

## 7. Changes to other documents

- [What the factory requires of a project](../../3-using/explanation/what-the-factory-requires-of-a-project.md):
  rewritten step by step as the requirements fall.
- The engineering spec: the tree of one node, the run's copy, the branch, by change proposal.
- The multi-leaf changes design: the three rules of §5.5.
- Odin's `README.md` and the runbook "First change on Yggdrasil": how a run starts and what it leaves.

## 8. What comes after

- **The authoring path:** what a realm is for, and processes that a project carries.
- **Skills and tools for agents** that drive `ygg` for an operator.
- **A parallel delivery** of several repositories as linked pull requests, if the chain proves too slow.
- **An adapter for forges,** if operators want `ygg` to open pull requests.

## 9. Open questions

- **Large repositories.** How long a copy into the sandbox takes for a repository of several gigabytes, and
  whether a shallow copy is enough for the checks. The spike answers it.
- **Runs in flight when this lands.** Whether a run started in place can be continued after step 1, or must end
  first.

## 10. Left to the builder

- A clone or a worktree for the run's copy, within the rule that it is cheap and is `ygg`'s own.
- How the files come out of the sandbox.
- The names of the flags and of the new command, and the wording of the question `ygg project init` asks.
- The layout of the runs' copies in `ygg`'s storage.

## 11. Success

- In a repository with no `umbrella.yaml` and no submodule, `ygg project init` and then `ygg run` deliver a branch
  that holds the spec, the plan and the code.
- A run starts while the operator's checkout has uncommitted changes on another branch. After the run, `git status`
  in the checkout shows what it showed before, and a branch `ygg/<run-id>` exists.
- From the folder of a project that is a submodule of a company's umbrella, a run reaches its first task and lands
  it.
- After copy-in, a task's container has no bind mount of a host folder for the code, and a run started in the
  company's umbrella changes a repository two levels down.
- A request that needs two repositories ends as done only after both are merged and each pin between them and the
  run's project has moved.
