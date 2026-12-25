---
title: "One request changes several repositories delta"
status: draft
date: 2026-12-25
related: ["proposal.md", "tasks.md", "../../../1-product/design/2026-12-21-multi-leaf-changes-design.md", "../2026-12-25-run-copy-and-single-repository/delta.md"]
---

## Requirements

Words used below, beside those of the [run copy delta](../2026-12-25-run-copy-and-single-repository/delta.md), whose rules are cited as **RC-R**. The **project** is the one where the run starts. A **repository** is a leaf of the project, or of an umbrella below it, named by its path from the project. Its **umbrella** is the one that lists it. A **part** is the tasks of one repository in a plan. When a part **needs** another one, that other is its **first** part. The **merged commit** of a part is the commit on the default branch of its remote that brought the change in.

### A run from the top of a tree

- **R1** (modified), in Odin `docs/architecture.md`, the part on the run's copy (RC-R9)
  - Will read: a child of the kind `umbrella` is in the copy at the commit that its umbrella pins, and so are its own children, at any depth. Every rule of RC-R7 to RC-R10 and RC-R31 holds for each of them. The operator's git folder of a child is looked for below the git folder of its own umbrella.
  - Will read: in the copy, the git folder of an umbrella is a real folder `.git` in its working tree, and that of a leaf is `modules/<name>` in the git folder of its umbrella. So Gungnir's rule on the place of a git folder holds unchanged. No sandbox mounts an umbrella's git folder. Odin takes a `.git` folder in a working tree for an umbrella of a run's copy alone, and never for a leaf.
  - Reads now: a project that lists another project is refused, with the folder to start in.
- **R2** (added), in Odin, the part on `ygg run`
  - Will read: `--only <path>`, which may be given more than once, names children of the project. Only these are in the copy, a project with all its leaves. The others are no layer of a plan, and are shown to no session. A path that is no child is refused with the list of the children. Without the option every child is copied.
- **R3** (modified), in Odin, wherever a run reads the project's `umbrella.yaml` for a leaf
  - Will read: the realm of a repository, what it `consumes`, its services and the runtime realm that provides them come from its own umbrella. The graph, the libraries, the config and the caps come from the project. The leaves that a planner, a spec and a plan may name are all repositories of the copy, by their path from the project.
  - Will read: a realm that two umbrellas pin at two versions refuses the run before the first session, with both umbrellas and both versions. Two umbrellas may have different runtime realms.
- **R4** (modified), in Odin, the pointer move and the acceptance checks
  - Will read: a task that lands moves the pointer in the repository's umbrella, in the copy. The acceptance checks run on a snapshot of that umbrella, with the realms, the services and the leaves of that umbrella alone. The pointers above it do not move before R17.
  - Reads now: with a sandbox, a leaf whose parent is not the project fails at the move.
- **R5** (added), in Odin, the part on `ygg run`
  - Will read: when a graph gives a session the copy of the project, its size is measured when the run's copy is made. One over the cap is refused with exit code 2 before the first session. The message has the size, the cap, the largest children, and `--only`.
- **R6** (modified), in Odin, the refusal of RC-R2 when there is no project file
  - Will read: when the folder is the top of a repository whose default branch has submodules that hold an `umbrella.yaml`, the refusal also prints the text of an `umbrella.yaml` that lists these as `kind: umbrella`, with the owner and the visibility that each has in its own file. The owner of the new file is that of the children when they agree, and else a placeholder. Its visibility is `private`. Submodules with no project file are named below the text, with the words that a run cannot change them yet. It says to commit the file on the default branch, and that a change of one project alone can start in that project's folder. `ygg` writes nothing.

### The plan

- **R7** (added), in Gungnir `schema/plan.schema.json` and `schema.Plan`
  - Will read: a plan MAY have `parts`, a list. A part has `repository` (a layer), `alone` (why it is safe to merge when no other part follows), and `needs`, which may be empty. A need has `repository` (the first part), `reason`, and MAY have `files` (paths in that repository, at most 20) and `live` (what has to be live, and why).
  - Will read: these are refused, with the part: two parts of one repository; a part with no task and a layer with no part; a need of a repository that has no part, or of the part itself; needs that form a ring; a task that depends on a task of another part with no need between the two, in that direction. The message on a ring says that a plan visits a repository once, and that a change which must return to one is two requests.
- **R8** (added), in Gungnir `schema/graph.schema.json`, and in Voluspa `graphs/change/graph.yaml`
  - Will read: a node of the kind `tasks` MAY have `parts: true`. The plan that it reads must then have `parts` when its tasks name more than one repository. `voluspa/change` sets it. In a graph that does not set it, a plan with `parts`, and one whose tasks lie in more than one umbrella, are refused, and everything else is as today.
- **R9** (added), in Odin, the Definition of Ready
  - Will read: Odin works out what meets each need, and a planner cannot choose it. In one umbrella where the second repository `consumes` the first, the **landed** commit does. In every other case the **merged** commit does. A need with `live` always waits for the merge and for a person's word.
  - Will read: a need is a **pin** when the `go.mod` of the second repository requires the module of the first one, each read at its start commit. A need that is no pin and is met by the merge has at least one of `files`, else the plan goes back to the planner: nothing else would reach the session.
  - Will read: the tasks are put in the order of the parts, a part after all that it needs, and inside a part as today. When two changed repositories are joined by a pin or by `consumes` and no need stands between them, the plan is not refused. The gate file says so.
- **R10** (modified), in Odin, the plan gate
  - Will read: a plan with more than one part stops at the plan gate in every mode, and `gates:` of the config cannot change that. The gate file lists each part with its reason to stand alone, each need with its reason and what meets it, and each `live` as a question. The approval of the gate confirms them.
  - Will read: a plan with more than one part is refused in a run with no sandbox, since RC-R19 pushes nothing of such a run.

### The walk by part

- **R11** (added), in Odin `docs/architecture.md`, a new part on parts
  - Will read: the run builds one part at a time. When the last task of a part is over, the next part is the first one, in the order of the plan, whose needs are met. A part that waits is moved behind it, and the parts that were walked keep their place. When parts are left and none can start, the run stops at `part-done`. Its gate file names each part that waits, and for each need what is missing: the merge of which repository, or what has to be live.
  - Will read: while the run waits, no session, no sandbox and no lock of it is left.
  - Will read: a part in which a task was given up is delivered with what landed, as RC-R13 says. It does not meet a need. What needs it waits until a person takes the task up again, or drops the part.
- **R12** (added), in Gungnir `gate.go`
  - Will read: `part-done` is an approval point that stops in every mode. No config overrides it.
- **R13** (modified), in Odin, the part on delivery (RC-R13, RC-R16), and in Gungnir `schema/delivery.schema.json`
  - Will read: in a run of several parts, a part's branch is delivered as soon as the part is over, by the rules of RC-R13 to RC-R16. A run that then stops, waits or fails keeps what it delivered. A delivery that fails leaves the entry `pending`, and the run goes on. The next command that continues the run tries it again.
  - Will read: beside `delivery.json` stands `spec.md`, the approved delta as it was published, or the proposal when the graph has no delta. It is there before the first branch is.
  - Will read: an entry of `delivery.json` MAY have `after` (the paths whose branch must be merged first, because this part was built on their landed commit), `merged` with `merged_at` (the merged commit, and when it was found or named), and `dropped` (the reason). An entry of the kind `umbrella` may have any path.
  - Reads now: a run delivers only when it is done, and an umbrella's entry has the path `.`.
- **R14** (added), in Odin, the parts on `ygg run approve` and on host git (RC-R17)
  - Will read: `ygg run approve <run-id> part-done` first looks for the merge of every delivered part that has none. It fetches the default branch of the repository's remote into the ref `refs/ygg/<run-id>/target` of the operator's repository. No other ref, no config, no index and no `FETCH_HEAD` changes. For a repository that is not checked out it uses a new, empty repository, as RC-R18 does. The fetch and the push are the only commands with the operator's git settings, and the fetch obeys every rule of the push: hooks off, no submodules, the address never from the copy, the same refusals of a run with no sandbox. A fetch that fails is told with git's words, and the part counts as not merged.
  - Will read: the merged commit is the first one on the line of first parents that holds the landed commit. When there is none, it is the first one after the base whose own change is the same as the delivered one, by `git patch-id`. This finds a merge commit, a fast-forward and a squash.
  - Will read: when neither is found, the part is not merged. A person who knows better gives `--merged <path>=<commit>`, a commit of the fetched branch. `ygg` then writes the difference between the delivered change and the merged one to a file of the records, prints where it is with a summary, names the parts that were built on the landed commit, and stays at the gate. The same command with `--plan-holds` goes on.
  - Will read: `--live <path>` says that what the plan asks to be live of that repository is live. It is refused while the part is not merged. The ledger has the time, and the login name of the person on that machine. No report and no document that can be published has the name.
  - Will read: when a need was met, the run goes on. When none was, `ygg` prints what is still missing and exits with 3, and the ledger has no approval. `reject` is refused at this gate, with the words that name `--drop`.
- **R15** (added), in Odin, the part on `ygg run approve`
  - Will read: `--drop <path> --reason <text>` drops a part, and every part that needs it and is not built. The others go on. A merged part cannot be dropped. A part that was built on the landed commit of a dropped one is named, and the person drops it too, or goes on without. The branch stays where it was delivered. `ygg run push` pushes a dropped part no more.
  - Will read: a run with a dropped part ends as `delivered-in-part`. It is a state of its own and not `done`: the run list, the status, the record and the report have it, with each dropped part and its reason. The exit code is 5.
  - Will read: `ygg run retry` takes up a task of a part that is not merged and not dropped, and what lands then is delivered on the same branch. For a merged part it is refused: a later change there is a second request.
- **R16** (added), in Odin, how a part starts
  - Will read: before its first task, a part that was waiting starts from the default branch of its repository as fetched at that approval. Its branch, its base and the pointer in the copy move there. Nothing of the run is in it yet. A repository that cannot be fetched keeps the part waiting. A part that never waited starts at the pin, as RC-R9 says.
  - Will read: a **pin** is moved before the first task: in the repository's sandbox `go get <module>@<merged commit>` and `go mod tidy` run with `GOWORK=off`, over the hosts that the realm opens already and with no credential. The result is a commit of `ygg`'s own, which passes the realm's checks and the guard on paths as every landing does. When the `go.mod` already requires that commit or a later one of its default branch, nothing moves. When a command or a check fails, the run stops at `part-done` with the output and the way on: merge the pin by hand, then approve again.
  - Will read: the `files` of a need are read from the first part's merged commit, and put into the input folder of each session of the part, with the repository and the commit named. They are the input `merged_files`, which a step declares as it does `api_contract`. The whole input is at most 4 MiB. A path that the commit does not hold as a regular file stops the run at `part-done`, with the path. A session reads the files and cannot change them in the first repository. They are never committed.
- **R17** (added), in Odin, the end of a run of several parts
  - Will read: the graph's last nodes, such as the grade and the retrospective, run when the last part was built, before the last wait. They judge what landed. A dropped part that was built is named to them.
  - Will read: when every part below an umbrella is merged or dropped, the umbrella's branch is delivered. It has the tree of its start commit, with the pointer of each merged part at its merged commit, and nothing of a dropped one. An umbrella below the project goes first, and waits at `part-done` for its own merge like a part. Its merged commit is the pointer in the umbrella above. The project's own branch comes last, with the documents and the pins of RC-R14 too. The run ends when it is delivered, and does not wait for its merge.
  - Will read: no check runs again on the merged commits. The checks of each umbrella's pull request judge the pointers together.
- **R18** (modified), in Odin, what a resume compares
  - Will read: a run in a copy keeps the realms and the skills that it began with in its records, and every later command reads them there. So an update of `ygg`, of a realm or of a skill does not end a run that waits. The graph is kept like this already. The brief, the design input and the resource files are read from the copy or compared as today.
  - Reads now: a realm or a skill that changed since the start refuses the resume.

### Showing and removing

- **R19** (modified), in Odin, `ygg view status`, the run view, `ygg run push`, `ygg run rm` and `ygg doctor`
  - Will read: the status and the dashboard list the parts in their order, each as waiting, building, delivered, merged or dropped, with the branch and what it waits for, and the command to give next. `ygg run push` works while the run waits, and pushes the parts in the order in which they are to be merged. Each line names the branches to merge first.
  - Will read: `ygg run rm` also refuses a run that waits at `part-done`, with the parts that would never be built. `--discard-unpushed` lets it go. A merged part holds its commits, also when a squash made another one. The ref `refs/ygg/<run-id>/target` goes with the run.

### The steps and the scripts

- **R20** (modified), in Jormungandr `steps/change-spec`, `steps/change-plan`, `steps/conformance`, `loops/implement` and its reviewers
  - Will read: the spec says which changed repository relies on something new of another one. The planner writes the parts, with the smallest list of `files`, and marks `live` only when the spec or a decision asks for it. A change that must return to a repository is `blocked`, with the cut into two requests. The conformance reviewer reports a deviation when a changed repository relies on another one and the spec does not say so. The implementer and its reviewers get `merged_files`.
- **R21** (modified), in the company umbrella `scripts/backlog-brief.py`
  - Will read: an item whose Where names several leaves is taken. The brief lists them, and its first rule says to change these repositories and no other. An item that names no leaf, or a path outside every repository, is refused as today.
- **R22** (modified), in the company umbrella `scripts/ygg-run-prs.sh` (RC-R26)
  - Will read: given a run that waits at `part-done`, the script opens a pull request for each delivered entry that has none, leaves and umbrellas alike, and can be called again at each wait. The text of each has the approved spec from `spec.md`, why the part is safe alone, and the pull requests to merge first, by their addresses. A pull request with one to merge first is opened without auto-merge.
  - Will read: the second phase stays for a run of one part, and is refused for a run of several.
- **R23** (added), in both umbrellas
  - Will read: a smoke with scripted agents on a real engine shows the success criteria of the proposal on a made-up company of two products. The documents say how a run starts above several projects, what the person does at each wait, and what a run cannot do.

## Leaves

- engine/gungnir: R7, R8 (the form), R12, R13 (the form)
- engine/odin: R1 to R6, R9 to R11, R13 to R19
- engine/jormungandr: R20
- libraries/voluspa: R8 (the graph)
- the yggdrasil umbrella: R23
- the company umbrella: R21, R22

## Rulings of the author

Settled from the design or the code. The founder may overrule each.

Where this change is simpler than the design's §5.7, which its last task amends:

- **Gungnir's rule on the git folder stays (R1).** The copy is `ygg`'s own, so each umbrella in it can have a real `.git`. That needs no change to a guarded file of the sandbox. T001 proves it on an engine before anything is built on it.
- **The graph gets a flag and no new node (R8, R11).** Odin stops between two parts as it does at an exhausted loop. The views and the graph editor need nothing new, and the graphs that build a product are left alone.
- **The run is continued with `approve`, not `resume` (R14).** Every other gate is answered so, and `resume` on a run that waits at a gate only says where it waits.

What the design leaves open:

- **The merged commit is the one that brought the change in (R14),** and not the newest one of the branch. A pin and a pointer then name what a person reviewed. A part starts from the newest one, since its own pull request goes there.
- **A person is asked twice when review altered a change (R14):** once to name the commit, once to say that the plan holds. The second command cannot be typed before the difference was printed.
- **The grade and the retrospective run before the last wait (R17),** so that no paid session is left when only merges are missing.
- **Nothing is checked again after a merge (R17).** The umbrella's own pull request has checks, and a second run of the acceptance would need the sandbox days later.
- **The company's `umbrella.yaml` is printed and not written (R6).** `ygg project init` comes with the single repository. The person pastes one file, commits it, and starts again.
- **The login name stands in the ledger alone (R14).** The design wants to know who said that something is live, and a report can be published.
- **A run waits with no limit, and has one ledger and one set of caps.** Both are the design's own proposals. A wait spends nothing.

## Open questions

The five of the [proposal](proposal.md#open-questions). The delta is written for the recommended answers. Another answer to q1 changes R11 and R17, to q2 R17, to q3 R3, and to q4 R16. q5 changes no requirement.
