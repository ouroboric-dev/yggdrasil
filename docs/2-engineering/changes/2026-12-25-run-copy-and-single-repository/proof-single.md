---
title: "A run works in its own copy: the proof of the single repository's layout"
status: proposed
date: 2026-12-25
related: ["proposal.md", "delta.md", "tasks.md", "proof-copy.md"]
---

# The proof of the single repository's layout

This page is the result of run-copy-T002. The projects in it are made up, and every agent was a scripted one, so no
model was asked and nothing was paid. "Seen" is what a run or a test showed. "Read" is what the code says and no run
showed. "Inferred" is a conclusion from the two.

## Result

| Question | Answer |
| --- | --- |
| Does the sandbox take the layout? | **Yes**, for an implementer and for a reviewer, with Gungnir's `SandboxSpec.Validate` unchanged (seen) |
| Which host git commands find the git folder by the working tree? | Every one on the umbrella but the reads of a snapshot. None on a leaf, but for the three that make a new leaf (seen and read; [the table](#the-host-git-commands)) |
| Can the branch hold work that has not landed when Odin makes a commit of its own? | **Never in `change` and `software`** (seen in their normal course, read in the code for the rest). **Yes in `software-scenarios`**, after a person's ruling on a disputed contract (seen in a test) |
| Do the documents of `change` pass the check `docs` of `nidavellir-go`? | The scripted run's documents **pass** (seen). Ordinary Go code in a plan's text makes them **fail** (seen) |

Two points are for the later change's delta: [the ruling](#the-exception-a-ruling-on-a-disputed-contract) and
[the check `docs`](#the-check-docs).

## Versions

git 2.56.1, Podman 6.2.1 (rootless), go 1.27.5, Linux. Each repository was at its `origin/main`: odin `3a2ab473aca9`,
gungnir `45ad45ccdb78`, gleipnir `e97551d57365`, jormungandr `11668bcad7f0`, voluspa `71659c40748d`, nidavellir-go
`9904351ddf12`, helheim-go `b326c2585adf`, niflheim-local `abcedc3dccc4`. Yggdrasil's own pins were older for some.

## The layout and the sandbox

```text
<copy>/hello                a Go repository's working tree, its .git a file that names the folder below
<copy>/.git/modules/hello   its git folder; <copy>/.git holds nothing else, so <copy> is no repository
<copy>/.factory             the records
```

A small program called Gungnir's `Validate` and Gleipnir's driver with `Parent: <copy>`, `Leaf: <copy>/hello` and
`GitDir: <copy>/.git/modules/hello`. `Validate` accepted it. It refused a git folder at `<copy>/hello/.git` and one at
`<copy>/hello.git`, as neither is inside `<copy>/.git/modules`.

The sandbox started for both roles. These are all the mounts of the work container:

| Mount | Implementer | Reviewer |
| --- | --- | --- |
| `<copy>/hello` at `/u/hello` | read and write | read only |
| `<copy>/.git/modules/hello` at `/u/.git/modules/hello` | read only | read only |

Inside both, `git status`, `git log` and `go test ./...` worked. A write in the git folder and `git commit` failed with
"Read-only file system". `/u/.factory` did not exist.

## The host git commands

### How the table was made

1. From the code: every call of Odin's `internal/git`, the one package that starts git in a run. `git.Run`,
   `git.Output` and `git.OutputEnv` start git in a folder, and git finds the git folder **by the working tree**.
   `git.Repo` passes `--git-dir` and `--work-tree`: the git folder is the **chosen** one.
2. From two runs that ended done on an umbrella, with a `git` first on `PATH` that logs its arguments and folder, never
   the environment: `voluspa/change` (kit `smoke-change`) and `voluspa/software` (kit `smoke-content-go`, a product with
   an API and no web app). For the runs, Odin was built with one addition: each command carries the extra setting
   `-c ygg.caller=<file:line>`, which git ignores, so the log names the function that asked.
3. From Odin's own tests of the packages `engine`, `run`, `starter`, `backlog` and `tree`, with the same log, for the
   places that the two runs did not reach.

Paths are under `odin/internal/`. "Test" means that only a test reached the place.

### Commands in the project's folder that find the git folder by the working tree

These are the ones that do not work in the new layout as they are.

| File and function | Commands | Seen in |
| --- | --- | --- |
| `run/run.go` `commitUmbrella` (the pins of a graph and of libraries) | `status`, `add`, `commit` | change, software |
| `engine/publish.go` `runPublish` | `diff --cached`, `add`, `commit`, `rev-parse` | change, software |
| `engine/publish.go` `claimChangeFolder`, `ownedByRun` | `ls-files`, `log` | change |
| `engine/publish.go` `staleScenarios` | `ls-files` | test |
| `engine/init.go` `pinRuntime` | `status`, `commit` | software (`commit`: test) |
| `engine/init.go` `ignoreLine`, `writeProductStart`, `writeStarter` | `status`, `add`, `commit` | software |
| `engine/contract.go` `contractJudgement` | `rev-parse`, `cat-file`, `show` | software (`show`: test) |
| `engine/earlierui.go` `readEarlierUI`, `lsTree`, `lastCommit` | `rev-list`, `cat-file`, `ls-tree`, `log` | test |
| `engine/land.go` `runPointer` | `rev-parse`, `update-ref` | change, software (`update-ref`: test) |
| `engine/land.go` `moveTree` | `cat-file`, `read-tree`, `update-index`, `add`, `write-tree` | test |
| `pointer/pointer.go` `Move`, `nothingStaged` | `rev-parse`, `diff --cached`, `update-index`, `write-tree`, `commit-tree`, `update-ref`; with generated files `show`, `add` | change, software (`show`, `add`: software) |
| `guardrail/guardrail.go` `Dir` (the umbrella's guard) | `cat-file` and, for a file of guardrails, further reads | change, software |
| `remote/local.go` `Create` | `submodule add`, `submodule absorbgitdirs`, `add`, `commit` | software |
| `tree/tree.go` `rootNode` | `rev-parse --absolute-git-dir` | change, software |
| `tree/tree.go` `submodule` | `config -f .gitmodules` | change, software |
| `tree/tree.go` `child` | `submodule update --init` | test |
| `runindex/chain.go` `originName` | `config --get remote.origin.url` | change, software |
| `backlog/config.go` `MatchKey` (only with a tracker in `factory.yaml`) | `config --get remote.origin.url` | test |

`remote/local.go` `firstCommit` also finds it by the working tree, in the folder of a **new leaf**: `init`, `add`,
`commit` (software).

### Commands that name the git folder

| File and function | Where | Commands | Seen in |
| --- | --- | --- | --- |
| `run/project.go` `ExportProject`, `run/sandbox.go` `recordedCommit`, `run/release.go` `releaseSpecOf` | project | `rev-parse`, `ls-tree` | change; `release.go`: test |
| `snapshot/snapshot.go` `Size`, `exportOne` | project and leaf | `ls-tree`, `cat-file` | change, software |
| `run/sandbox.go` `leafAt`, `RecordedFile` | leaf | `cat-file`, `ls-tree` | change, software; `RecordedFile`: test |
| `leaf/leaf.go` `StartBranch`, `Checkpoint`, `Pending`, `Tidy`, `Reset`, `Rev` | leaf | `status`, `switch`, `add`, `diff`, `commit`, `ls-files`, `reset`, `clean`, `rev-parse` | change, software; `Reset`: test |
| `merge/merge.go` `Land` | leaf | `switch`, `merge`, `update-ref` | change, software |
| `engine/engine.go` `snapshot`; `engine/change.go`; `engine/land.go` `leafGit`; `metrics/size.go` | leaf | `status`, `diff`, `cat-file` | change, software |
| `engine/init.go` `initLeaf`, `mainToTemplate`; `engine/contract.go` | leaf | `rev-list`, `merge-base`, `update-ref`, `diff`, `show` | software |
| `engine/stages.go` `putTaskBack`, `mainBack`; `engine/design.go` `commitCopy` | leaf | `update-ref`, `merge-base`, `add`, `log` | test |
| `engine/laterlook.go`, `engine/taskretry.go`, `engine/captures.go` | leaf | `diff`, `for-each-ref`, `rev-parse` | test |
| `run/run.go`, a run that is opened again | leaf | `status`, `rev-parse`, `for-each-ref` | software; `for-each-ref`: test |

The project's git folder in the first two rows is the one that `tree/tree.go` `rootNode` found by the working tree. So
these commands depend on it too.

`library/library.go` and `realm/realm.go` run git in the folder of a library and of a realm. They find that folder's
repository by its working tree, and then name its git folder. They do not touch the project.

### Where the two tables disagreed

My first table from the code lacked the reads of a snapshot, which the log of `change` showed; they were added. After
that, every command that a run started in the project's folder was in the table, and a run or a test reached every place
in it. Against the list in `tasks.md`, which was the start:

- **Missing in the list:** `engine/land.go` `moveTree`, which runs only when a pointer move meets a guarded path, and
  the reads of the project that name its git folder (`run/project.go`, `run/sandbox.go`, `run/release.go`, `snapshot`).
- **In the list, and no command of a run:** `starter/write.go`, which asks git only when it may replace a file, and a run
  never lets it (only a command of the operator does); and `cli/report.go`, which is `ygg run report --commit`, a command
  after the run.
- **In the list, and not reached by the two runs:** `engine/earlierui.go`, as the product had no screens, and
  `backlog/config.go`, as no tracker was set. A test reached both.

### What git does at the top of the new layout

`<copy>/.git` holds only `modules`, so git does not take `<copy>` for a repository and looks in the folders above. Seen:

- With no repository above, each command fails with "not a git repository".
- With a repository above, git **uses that one**. In `<copy>` of a test, `rev-parse --absolute-git-dir` gave the outer
  repository's folder, and `config --get remote.origin.url` gave its address.

`originName` and `MatchKey` first ask whether `.git` exists. In the new layout it does, so that check does not protect
them. The later change must hand each command of the first table the repository's own folder; none may be left to fail
by itself.

## Commits of Odin's own, and work that has not landed

| Node | Commit | Can the branch hold work that has not landed? |
| --- | --- | --- |
| Run start | the pins | **Never.** No session has run |
| `proposal-docs`, `spec-docs`, `plan-docs` of `change` | the documents | **Never.** They stand before the first task, and no gate or `back_to` of a task leads back to them |
| `design-docs`, `spec-docs`, `ui-docs`, `plan-docs`, `reuse-docs` of `software` | the documents | **Never**, for the same reason |
| `leaves` of `software` | `.gitignore`, the starter files, the new leaf, its template, the design's and the contract's copy | **No task's work.** The template and the copies are commits on the leaf's branch, and `recordOnMain` moves `main` to each at once |
| `implement` | the task's work itself | It is that work |
| `move` | the pointer; in `software` also `REPOS.md` and `.ygg/impact.json` | **Never.** `land` has moved `main` to the head of the branch |

In both runs, the order of the logged commands was this: pins, documents, (`software`: the leaf and its template), the
task's commit, the move of the leaf's `main`, the pointer's commit. No commit of Odin's own stood between the task's
commit and the move of `main`. For what the runs did not do, the code says:

- Tasks run one after the other. A task that is given up is taken off the branch, and its work is kept on
  `refs/ygg/<run>/blocked/<task>` before the next one starts.
- A failed `land` or `move` leads back to `implement`, never to a node before the tasks.
- `ygg run retry` starts the given-up tasks again and publishes nothing.

### The exception: a ruling on a disputed contract

`software-scenarios` has a step that writes the API's contract. When an implementer says that this contract is wrong, a
person can rule on it. Odin then runs the contract step, the scenarios step and **their publish nodes** again, in the
middle of the task (`engine/contractdispute.go`).

Seen in Odin's test `TestADisputedContractStopsForARulingThatWritesTheContractAgain`, with one change: the session that
disputes writes a file first. The logged order was:

1. the task's commit on the leaf's branch;
2. two publish commits, the contract and the scenarios, in the umbrella;
3. the task's work kept on `refs/ygg/<run>/disputed/<task>`, and the leaf's branch put back to where the task started.

Inferred: with one branch for documents and code, step 2 would put the documents on top of work that has not landed,
and step 3 would take them off again. `change` and `software` have no contract step, so they cannot come here. It is not
the normal course of `software-scenarios` either: it needs a dispute and a person's ruling. But "never" does not hold
for that graph. The later change must refuse the graph for a single repository, or let the node fail, or put the task
back before it publishes.

### What follows for a branch that holds both

Inferred, from `putTaskBack` and `StartBranch`: a leaf goes back to `main` when a task is given up. So the commits of the
documents must move `main` too, as `recordOnMain` does for the template. If they do not, the first task that is given up
takes the documents off the branch.

## The check `docs`

The six files that the run of `change` published were put in the leaf's own `docs/2-engineering/changes/<date>-hello-name/`,
and the realm's `go-docs.sh` ran on them in the realm's image, with no network: `docs: ok`, exit 0.

The check reads each `](...)` in a Markdown file as a link, inside code too. The text of a plan's task comes from a model
and goes into `tasks.md` as it is. Odin's own view was rendered with four texts:

| Text of the task | Result |
| --- | --- |
| a link to `proposal.md`, which is there | pass |
| the code span `` `handlers[name](w, r)` `` | **fail**: "the link w, r points at nothing" |
| the same line in a fenced block | **fail**, the same message |
| a link to a file that does not exist | **fail** |

Inferred: a failure would come in the task's loop, on a file that the implementer did not write. The question for the
later delta is the one that T002 names: the document's form, or the check. The check would have to skip code, and the
view would have to keep a model's link from being one.

## Limits

- `software` ran for a product with an API and no web app, so its UI stage was skipped. A run with a web leaf was not made.
- No run in the new layout was made: Odin cannot do one yet. Only the sandbox was tried in it.
- No task was given up, and no pointer move was refused, in the two runs. Those lines are read from the code.
- Of Odin's tests with the log, one in `engine` failed: its scripted session starts `git` without the variable that names
  the log, so the logging `git` stopped. The same test passes without it.
- Each work container had 1 CPU and 1 GB from about a second after its start.
