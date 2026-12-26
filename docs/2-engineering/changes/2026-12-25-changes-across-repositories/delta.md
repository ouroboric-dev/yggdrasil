---
title: "One request changes several repositories delta"
status: accepted
date: 2026-12-26
related: ["proposal.md", "tasks.md", "../../../1-product/design/2026-12-21-multi-leaf-changes-design.md", "../2026-12-25-run-copy-and-single-repository/delta.md"]
---

## Requirements

**RC-R** is a rule of the [run copy delta](../2026-12-25-run-copy-and-single-repository/delta.md). A **part** is the tasks of one repository in a plan. When a part needs another one, that other is its **first** part. The **landed** commit is the last one of a part in the run's copy, and its **base** is where the part started. The **delivered change** is the difference between the two.

### Step 1: the plan

- **R1** (modified), in Voluspa `graphs/change/graph.yaml`
  - Will read: `voluspa/change` serves `nidavellir-go`, `helheim-go` and `midgard-react`. It says so only after a scripted run of it landed a task in a leaf of each.
- **R20** (modified), in the realm `midgard-react` and in Odin, the acceptance checks
  - Will read: in the realm, `accept` takes the word `standalone`, as its other checks do, through `leaf.standalone.commands`. Without the word the website has an API, and the check fails when the API's folder is missing. The layout of the project no longer decides.
  - Will read: in Odin, the acceptance check of a realm whose leaves keep a copy of an API's description (`contract_copy` in `pack.yaml`) runs once for each such leaf of the umbrella, with the command of that leaf's shape and a snapshot of its own. `YGG_WEB_DIR` names the leaf's folder, and `YGG_API_DIR` that of the API it consumes. The check of any other realm runs once, as today.
  - Will read: a website consumes one API of the project, or none. One that consumes several, or only leaves that are no API, is refused at the start of a run, and at `init` for a new product. An API at `repos/api` goes on as before.
  - Will read: the cost of that rule is the relation to a leaf that is no API, such as a library of components. A website built on one leaves it out of `consumes` when it has no API beside it. Then Odin does not know the relation when it orders the parts, and the plan has to say it in `needs`.
  - Reads now: the check runs once for the realm, on `repos/web`. It takes the website for one with an API as soon as `repos/api` exists.
- **R21** (added), in Odin, the part on a run's design input
  - Will read: in a run with no `--design`, of a graph that does not ask for a design input, each website is checked against its own `design/`. Odin takes its hash once, from the commit that the website's branch starts from. In `change` that is after the plan's approval, and in a run of several parts it is the start of the part (R12). It records the hash in `run.json` and never works it out again. So a session that changes `design/` fails the check, and so does a later task on that change.
  - Will read: the hash is taken only when Odin's own reader of a design input accepts the folder: no link, no git file, within its limits, and whole. Else there is no hash, and the check fails, as today.
  - Will read: with `--design`, the hash of that folder counts for every website, as today.
  - Will read: the commit holds the same design. Odin compares `design/` of the commit with the hash that the website is judged by, with `--design` too, before each check of an attempt and at the landing. The implementer is told.
  - Will read: the run never undoes a person's change of `design/` on `main`. When `design/` of `main` changed since the run took the website, since it copied its design input there, or since its last landing there, the landing stops for a person. It does not go back to the task, and `main` keeps the person's design. The same holds for a pointer move that failed, and a task does not start there. A new run takes the new design, as its `--design` when the run has a design input. When the person takes the change back, a resume goes on. After a stop at a pointer move the person puts `main` back to the landed commit, which the message names.
  - Will read: with `--design`, the run stops at the step that copies the folder in when git does not store it as it is, and names `.gitattributes`.
  - Will read: a website whose `design/` git cannot read stops the run where the website joins it, before its branch is made. The run goes on once the website can be read.
  - Will read: a run with no `--design` says at its start that it cannot change the `design/` of a website: a person changes it on `main` first. It also names each website of the project whose `design/` is not sound, with the file and the reason, or cannot be read. It stops for none of them there, as a task may never touch them. With `--design` it names each website that git cannot read, which stops the run at its first check.
  - Will read: a check that passed before is used again only when the hash of its website is the same.
  - Reads now: without `--design` no website gets a hash, and the check fails.
- **R2** (added), in Gungnir `schema/plan.schema.json` and `schema.Plan`
  - Will read: a plan MAY have `parts`. A part has `repository`, `alone` (why it is safe to merge when no other part follows) and `needs`. A need has `repository`, `reason`, and MAY have `files` (paths in the first repository, at most 20) and `live` (what has to be live, and why).
  - Will read: these are refused, with the part: a repository that comes twice; a part with no task, and a repository of a task with no part; a need of the part itself or of no part; a ring; a task that depends on a task of another part with no need between the two. The message on a ring says that such a change is two requests.
- **R3** (added), in Gungnir `schema/graph.schema.json` and in Voluspa
  - Will read: a node of the kind `tasks` MAY have `parts: true`. A plan for it with more than one repository must have `parts`. In any other graph a plan with `parts` is refused. A graph with `parts: true` has a plan gate between that node and the tasks, or it is refused when it is loaded. In such a graph every node of the kind `tasks` has `parts: true`, or it is refused too. Only `voluspa/change` sets it.
- **R4** (added), in Odin, the Definition of Ready
  - Will read: Odin works out what meets a need. The landed commit does when both repositories are in one umbrella, the second `consumes` the first, and the need has no `live`. In every other case the merge does.
  - Will read: a part may need any other part of the plan, also one of another umbrella: a product's repository one of the company, and the other way round. `consumes` counts inside one umbrella only, since an umbrella lists only its own repositories. A plan still visits a repository once, and its needs go in no circle.
  - Will read: a need that waits for a merge has `files` or `live`. With neither it goes back to the planner, since nothing would reach the next part. So does a plan that changes two repositories joined by `consumes`, or by a pin in `go.mod`, with no need between them. The refusal names the pair.
  - Will read: a pin in `go.mod` is a direct requirement in the `go.mod` at the top of the repository. A need between two repositories is one of either on the other, and an order that goes through a third does not count.
  - Will read: a repository of the plan that is not checked out, or whose default branch does not hold the pin, stops the run here, before the plan gate. The message has the command to run, and `ygg run resume`. Not checked out means that the operator has no git folder for the repository, and a leaf after `git submodule deinit` still has one.
  - Will read: the order of the parts is fixed here. Each comes after all that it needs. Among those that may come next, one that waits for no merge, itself or through what it needs, comes first, and then the plan's own order decides. The tasks follow the parts.
- **R5** (modified), in Odin, the plan gate
  - Will read: a plan with more than one part stops at the plan gate in every mode, whatever the config says. The gate lists the parts in their order, why each is safe alone, each need with its reason, and each `live` as a question that the approval confirms. For a pin that is behind it says "planned at X, starts N commits later".
  - Will read: such a plan is refused in a run with no sandbox, since RC-R19 pushes nothing of such a run.

### Step 1: a part is delivered, and the run waits

- **R6** (modified), in Odin, the part on delivery (RC-R13)
  - Will read: in a run of several parts, a part is delivered when its last task is over, by RC-R13 to RC-R16. A task is over when it is done or given up. The run then goes on. A part that cannot be delivered stays `pending` with its reason, and is tried again after the next task and at the end. The last part and the project's own branch are delivered at the end, as today.
  - Will read: a part with a task that was given up is not delivered while another part needs it. When none does, it is delivered with what landed.
  - Will read: beside `delivery.json` stands `spec.md`, the approved delta, or the proposal when the graph has no delta. It is there from the first part that is over, and a run of one part has none. The form of `delivery.json` does not change. The ledger has `part_delivered` for each part that is delivered while the run goes on, and after a kill perhaps twice.
  - Reads now: a run that stopped delivers nothing.
- **R7** (added), in Gungnir `gate.go`
  - Will read: `part-done` stops in every mode, and no config overrides it.
- **R8** (added), in Odin `docs/architecture.md`, a new part on parts
  - Will read: before the first task of a part whose needs are not met, or that cannot start (R13), the run stops at `part-done`. No later part goes ahead of it. While it waits, it has no session and no sandbox, and it holds no lock.
  - Will read: the gate says what the person does, for each part that it waits for: push the branch from this folder, open a pull request there and merge it, or merge the branch into the default one when there is no `origin`; then run this command. The words of the plan, and the reason of a delivery that failed, are between quote marks. The command is whole: `git -C <folder> fetch origin`, then `ygg run approve <run-id> part-done`, with `--live <path>` when the plan asks for it. With no remote the fetch is left out.
  - Will read: a line of its own comes first when the repository is not checked out any more (`git submodule update --init`), and when the branch of the run was deleted, with the command that puts it back at the landed commit.
  - Will read: what the gate needs to know and cannot read fails the run, and no part starts.
  - Will read: other cases have their own line. A delivery that failed gives its reason, and the same `approve` tries it again. A task that was given up names `ygg run retry`, which takes the task up and goes on with the run. So no run ends with a part that is held back: it stops before the first part that needs it. A part whose work stays in the copy, since its repository was not checked out at the start, says that this run cannot go on. When the `go.mod` of the waiting repository requires the module of the first one, the line says that the pin is to be moved there first, by a pull request of its own. After the merge, `ygg` reads that `go.mod` in the default branch as last fetched, not at the pin of the project. The version must name a commit that has the work, by the rule of R9, else the run stays. A module that a `replace` puts elsewhere is not judged.
- **R9** (modified), in Odin, the part on `ygg run approve`
  - Will read: `ygg run approve <run-id> part-done` looks for each merge that the waiting part needs (R10). When all needs are met the run goes on. Else it prints what is missing, stays at the gate, and exits with 3. It takes a note, and refuses decisions and answers, which no stage would read.
  - Will read: a merge counts while the work is in the default branch **now**, as last fetched, by the rule with which `ygg run rm` tells that work was merged, a squash included. A merge that was taken back counts as none, and so does one into another branch. This is asked again each time until the waiting part begins, also of a merge that is recorded. After that it changes nothing for this part. The messages say "as last fetched".
  - Will read: `--live <path>` is the person's word that what the plan names is live. It is kept with the need of the part that waits, together with the text that was confirmed. So it answers nothing that a later part asks, and another text is asked again. When the merge was taken back, the word goes with it. It is refused before the merge, and for a repository of which the waiting part asks nothing: the message has the names that it takes. The command that the gate prints has `--part <path>` with the part that waits. So the same command given again is refused at the stop of a later part. The ledger has the time and the login name. No report, record or published document has the name.
  - Will read: `--merged <path>=<commit>` is the person's word that this commit is the merge, and that the plan still holds. It is given once, as long as the work is in the default branch. Until the waiting part begins, another name replaces it, and what was live goes with it. The person names the last commit of the change, since the next part reads its files there. The commit must be on the first-parent line of the default branch, after the base. It is named by its id, whole or its first 7 characters or more.
  - Will read: the word does not go against what git can say. A named commit is refused when the default branch does not have the work now, and when the merge was found and the commit is before it. When the commit has no change in the files of the part since the base, and the default branch can have the work in another form, a warning says so, and the run goes on. A new file that went into a renamed folder is such a case. When only some files of the part are at that commit as they were at the base, the warning names them.
  - Will read: the rule on a merge that was taken back is strict. A file that was renamed after the merge, or an older commit that was reverted, looks the same. So the gate and the refusal say both ways out: merge it again, or name the newest commit that has the work.
  - Will read: a refused answer records nothing of the answer. When a delivery went through meanwhile, the gate file is written again. Each word that is taken is said back in the output. When the run stays at the gate, what was found is kept, and so is the note of the person, with its time, in `run.json` and in the gate file.
  - Will read: `ygg run reject` at this gate is refused. The message says that nothing can be rejected here, what the run waits for, and how a person ends the run for good: what was delivered stays on its branch, `ygg run rm <run-id>` removes the run, and a new request does the rest. It names the folder in the run's copy that holds the work of each part that was not delivered.
- **R10** (added), in Odin, the part on parts
  - Will read: `ygg` fetches nothing. It reads the default branch of `origin` as last fetched in the operator's repository, or the local `main` when there is no remote. It works in an empty repository of its own that borrows the operator's objects, and changes nothing in the operator's.
  - Will read: a **merge or a squash** is found when a commit on the first-parent line after the base has exactly the files that git gets by merging the landed commit into that commit's first parent. It must also change as many lines of each file as the delivered change, else it is only the rest of one.
  - Will read: when commits of a part undo each other, that does not tell a squash from a step of an altered rebase. So a squash that comes after a commit on a file that several commits of the part have changed is not taken for the merge. The gate asks about it once, also when it is a clean one. So it does for any squash of a part with an empty commit. A merge commit after such a commit counts only when the landed commit is in its history.
  - Will read: the history cannot tell an alteration from other people's work when a reviewer commits something more by itself before the squash, or renames the file of a step that is undone. Nothing is asked then.
  - Will read: one wrong yes is accepted. It takes all of this together: the default branch renamed a folder meanwhile, a step that is undone adds a file in it, and somebody rebased the part by hand and altered it.
  - Will read: a **rebase** is found when the last commits of the line, one for each commit of the part, each have the files that git gets for that commit in the same way, and change as many lines as it does. A **fast-forward** is found when the landed commit itself is on the line. A part of one commit that was merged with one parent can be either, and counts as a rebase.
  - Will read: after a rebase or a fast-forward, a commit that a reviewer added looks like later work. So the run stays at the gate once when later commits touch files of the part, or when `ygg/<run-id>` of `origin` has a commit of its own. After a rebase, a merge commit there and what the default branch has do not count, so "Update branch" on the forge asks nothing. Some hosts rebase the branch itself, and then move the default branch to it. The reviewer's commit is then the same one on both, so a later commit that the run's branch has too also counts. The gate lists the commits, with the `git diff` and the `--merged` option.
  - Will read: when no merge is found, and commits after the base touch the delivered files or hold the landed commit, the gate lists them. It says that the change may have been altered, or a conflict solved by hand, with the same command and option. It names each delivered part that was built on the landed commit.
  - Will read: when later commits touch the same files after a squash or a merge commit, and the work is still there by the rule of R9, the run goes on, and the output warns of them, since one can take back a part of it that the rule does not see. The warning comes at each approval until the waiting part begins, also for a merge that is recorded or named, and for a later part that needs the same merge.
  - Will read: this needs `git merge-tree --write-tree`, which came with git 2.38. `ygg doctor` fails with the version found and the one needed when the host's git is older. `ygg run` refuses a graph that asks for parts then, before the first session.
- **R11** (added), in Odin, the part on parts
  - Will read: the `parts` of the run's `run.json` are the one record of what is merged and live, and of where a part started. The walk, the gate, the status and the views read it there. The ledger tells the history, and `delivery.json` tells what was delivered. Neither is asked whether a part is merged. The record of a merge says which commit it was. Whether the default branch still has it is read in the repository (R9). The record of what is live has the need, the text and the time.

### Step 1: the next part

- **R12** (added), in Odin, the part on parts
  - Will read: in a run of several parts, each part starts from the default branch of its repository, by the rule of R10, and not from the pin. Its `main`, its base and its checkpoint in the copy move there before its first task.
  - Will read: what the part waits for is looked at once more in the step that writes the start, with the `go.mod` of the very commit that the part takes. So nothing that is fetched meanwhile comes between the look and the start.
  - Will read: the output and the ledger name the commit and the branch that it is the head of, "as last fetched". The first part has no stop before it that asks for a fetch. When `origin` renamed its default branch and the old one is gone from the last fetch, the run waits at `part-done` with the command `git -C <folder> remote set-head origin --auto`.
  - Will read: a part is delivered on top of its start, and one that has not started delivers nothing. A start that would lose something that the run did in the repository is refused, with the folder of the copy.
  - Will read: one case is a dead end, and is accepted. `ygg` is killed twice while it starts the same part, and somebody force pushes the default branch after each kill. The next start is then refused, because it takes the old commit in the copy for work of the run. A new run does the rest.
  - Will read: each run has a copy and a branch of its own. The merged work of one is never found as that of another. A part that starts after the merge of another run takes that merge along.
  - Will read: a run that works in the project itself (`--disposable-clone`) delivers nothing, so it refuses a plan of several parts.
- **R13** (added), in Gungnir and in Odin, a new built-in input
  - Will read: the `files` of a need that waited for a merge are read at the merged commit. Each session of the part that declares `merged_files` gets them in its input folder, with their repository and commit. They are at most 4 MiB together. They are never committed, and are gone after the session. A path that is not a regular file there stops the run at `part-done`, with the path. A person mends it with a change of its own, and names that merge with `--merged`. `run.json` keeps the commit at which each file is read, so what becomes of the merge later changes nothing for the part.
- **R14** (modified), in Odin, `ygg view status`, the run view and `ygg run push`
  - Will read: the status and the view list the parts in their order: to do, waiting, building, delivered or merged. For a run that waits they show the lines of the gate: first the shortest form, which is what to merge and the command, and the rest after it. `ygg run push` works while the run waits. For a part that was built on the landed commit of another, both say which pull request to merge first.
- **R15** (modified), in Jormungandr
  - Will read: the spec says which changed repository relies on something new of another. The planner writes the parts, and `live` only when the spec or a decision asks for it. A change that must return to a repository is `blocked`, with the cut into two requests. The conformance reviewer reports a reliance that the spec does not name. The implementer and its reviewers get `merged_files`. For a website that keeps a copy of the API's description, the implementer updates the copy from them.
- **R16** (added), in the yggdrasil umbrella
  - Will read: a smoke on a real engine shows the success criteria. The documents say how a company's folder is set up, what a person does at each wait, and what is done by hand.

### Step 2: products with repositories of their own

- **R17** (modified), in Odin, the run's copy (RC-R9)
  - Will read: a child of the kind `umbrella` is in the copy at its pin, with its own children, at any depth. RC-R7 to RC-R10 and RC-R31 hold for each. In the copy, the git folder of an umbrella is a real folder `.git`, and that of a leaf is `modules/<name>` in it. Odin takes such a `.git` only for an umbrella, and only in a run's copy. `copy.json` lists each repository by its path from the project, with `kind: umbrella` for an umbrella, and with its own umbrella when that is not the project. So the `copy.json` of a project of one level has the form that it had.
  - Will read: a child of the kind `umbrella` that is not checked out is refused, with the command. A leaf is cloned in that case (RC-R9). An umbrella is not, because what it lists is checked before a folder is made (RC-R31), and only its repository says what that is.
  - Reads now: a project that lists another project is refused. This stays so until R18 and R19 hold.
- **R18** (modified), in Odin, wherever a run reads the project's `umbrella.yaml` for a leaf
  - Will read: the realm of a repository, what it `consumes`, its services and its runtime realm come from its own umbrella. The graph, the libraries, the config and the caps come from the project. A session that gets the project gets the whole tree. A repository is named by its path from the project.
  - Will read: one realm at two versions in the tree is refused before the first session, with both umbrellas and both versions.
- **R19** (modified), in Odin, the pointer move
  - Will read: a task that lands moves the pointer in the repository's own umbrella, in the copy. The acceptance checks run on a snapshot of that umbrella and its direct leaves. No pointer above it moves.

## What `consumes` means for the example

The shop's web repository `consumes` the API. It is built on the API's landed commit, and its checks compare its copy of the API's description with the API's own.

The site consumes nothing, so its realm treats it as **standalone**. Its pages are written when it is built. Its checks run against a mock, made from the site's own copy of the description. Nothing compares that copy with the shop's API, and its server passes on only reads. So the need of the site is declared, waits for the merge, and names the API's `openapi.yaml` in `files`.

The site is one repository with no `repos/` in it. Read in the realm's code on 2026-12-26:

- **As a leaf of the company, the realm can check it.** The ladder runs in the leaf's own folder and never looks for `repos/`. Only the acceptance check has these two defaults, and R20 lifts them.
- **It must have the shape of the realm's standalone template.** The baked build reads `src/router` and `src/routes/pages.ts`. A website of another make fails there.
- **As a project of its own, not yet.** The realm's script takes the project's top folder too: its tests set `YGG_WEB_DIR=.`. But Odin needs an `umbrella.yaml` to start, until the single repository.

## Rulings

Taken on 2026-12-26 from the accepted documents: `ygg` fetches nothing; a part starts from its default branch; no delivery of a part with a given-up task that another needs; the warning on later commits; one record of what is merged; one realm version in a run.

By the author, where this differs from the design, which is amended:

- **The rule of Gungnir's sandbox stays.** The copy is `ygg`'s own, so an umbrella in it can have a real `.git`.
- **The graph gets a flag and no new node.** Odin stops before a part as it does at an exhausted loop.
- **The gate is answered with `approve`,** as every other gate, and not with `resume`.

## Open questions

q5 of the [proposal](proposal.md#open-questions). It changes no requirement.
