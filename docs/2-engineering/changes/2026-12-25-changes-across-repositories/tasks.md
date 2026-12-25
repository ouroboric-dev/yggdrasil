---
title: "One request changes several repositories tasks"
status: draft
date: 2026-12-25
related: ["delta.md", "proposal.md", "../2026-12-25-run-copy-and-single-repository/tasks.md"]
---

**Goal:** one request changes several repositories, in one project or in several of a company, and a person only approves the plan and merges.

**Spec:** [the proposal](proposal.md), [the delta](delta.md) (R1 to R23) and the [design](../../../1-product/design/2026-12-21-multi-leaf-changes-design.md).

**How it is built:** outside the factory, one pull request for each task, in the order of this file. Stage A gives a run from the top of a tree that changes one repository below it, and is useful alone. Stage B gives the plan its parts. Stage C walks them. Stage D gives a later part what it needs and closes the tree. Until T010 is merged, a plan with more than one part is refused at the tasks node, so no half-built walk can be started.

## What must be there first

**RC** is the [run copy change](../2026-12-25-run-copy-and-single-repository/tasks.md). On 2026-12-25 its T001 to T005 are done, T006 is on Gungnir's `main`, T007 and T008 are on Odin's `main`, and T009 is built and not merged. Nothing here makes a second copy, a second delivery or a second push: each task below extends the function that RC builds, and the table names it.

| RC task | What it gives | Needed by |
| --- | --- | --- |
| T006 | `schema.Delivery` | T003 |
| T008 | `runcopy.Make`, `GitDirOf`, the rule on addresses | T001, T004 |
| T009 | `runcopy.FindRun`, the finding of a run from any folder | T011 |
| T012 | `delivery.Deliver`, the umbrella's commit | T009 |
| T013 | the refusals of `ygg run rm` | T016 |
| T014, T024 | `ygg run` in its copy | T004 |
| T015 | `git.PushAsOperator`, the empty repository of `push/` | T011 |
| T026 | the resume of a delivery | T009 |
| T017, T018 | the company's scripts on `delivery.json` | T018, T019 |
| T021 | the smoke of a nested project | T020 |

T002, T003, T008 and T017 need no more than RC-T006, so they can go beside the rest of RC. RC-T016, T019, T020, T022 and T023 are not needed here. RC-T022 and T023 touch the same pages and tests, so they land before T021.

## Constraints of every task

- The constraints of RC hold: no real host, credential or network in a test, a `YGG_HOME` and a `HOME` of its own, all host git through `internal/git`, `t.Parallel()` or a reason, and the lines of the architecture page and the usage text in the same pull request.
- Each task writes its named test first and sees it fail on the parent commit.
- The trees of the tests come from one fixture, `internal/umbrellatest`: a company with `products/one` (`repos/api` and `repos/web`, which `consumes` it) and `products/two` (`repos/site`, and `repos/lib`, a Go module that `repos/tool` requires). T004 adds it.
- A plan of one part, and a graph that asks for no parts, behave as before. The tests of today pass unchanged, and a pull request that has to change one says why.
- No guarded file changes unless its task says **Guarded**. Such a pull request says it in its first line.
- An Odin task that needs a new Gungnir or Jormungandr moves the version in `go.mod` in the same pull request.

## Review focus

1. A check, a service or a realm of one product used for the other (T005, T006).
2. The `.git` folder of an umbrella in the copy: only there, and never for a leaf (T004).
3. A fetch with the operator's settings that a run could steer (T011).
4. A merge that is taken for the change when it is not: an unrelated commit, a revert, a change that review altered (T011).
5. A walk that builds a part twice, skips one, or starts one whose need is not met, after a retry, a kill or a drop (T010, T012).
6. A run of one part, and the graphs `software` and `redesign`: no new stop (T008, T010).
7. A pointer of a part that was dropped or never merged, in a delivered umbrella (T014).
8. A public document or report with the login name (T012).

## Stage A: a run from the top of a tree

## cross-repo-T001: prove the nested copy by hand

- **Acceptance criteria:**
  - [ ] A made-up company holds a project with one Go leaf. Its copy is made by hand as R1 says, with a real `.git` in the project's folder. Gungnir's `SandboxSpec.Validate`, unchanged, accepts the leaf, and the scripted `voluspa/change` lands a task in it on a real engine.
  - [ ] `podman inspect` shows no mount of an umbrella's git folder and none of the made-up checkout.
  - [ ] In the sandbox of a Go leaf, `go get <module>@<commit>` of a public module at a commit with no tag, and `go mod tidy`, work through the hosts that the realm opens. The time is noted.
  - [ ] The size and the number of files that a planner would get are measured for this company's own tree and for Yggdrasil alone.
- **What stops the work:** the sandbox refuses the layout. Then Gungnir's guarded rule has to change, and the founder decides on that first. A `go get` that fails brings q4 back.
- **Named test:** none; its proof is a page `proof-nested.md` in this folder.
- **Shown by:** the page
- **Proves:** the ground of R1, R5 and R16
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** RC-T008

## cross-repo-T004: the copy holds the projects below

- **Acceptance criteria:**
  - [ ] The copy of the company has each project and each leaf at its pin, on `main`, clean, two and three levels deep. The operator's repositories are the same bytes. No file is shared, and no path of the operator stands in a git folder.
  - [ ] `copy.json` lists every repository with its kind, its umbrella and its start commit. `tree.Resolve` finds each, and gives `<umbrella>/.git/modules/<name>` for a leaf.
  - [ ] A `.git` folder that replaces the file of a leaf in the copy is not taken for its git folder. One in the operator's checkout is not either.
  - [ ] The hostile names of RC-T008, set one level down, are refused before a folder is made. So is a project below whose pin has no `umbrella.yaml`.
  - [ ] `--only products/one` copies that project with both leaves, and no other child. `--only products/nine` exits with 2 and lists the children.
  - [ ] From the company's folder, a scripted run that changes `products/one/repos/api` begins, and its records are in its copy.
- **Named test:** `internal/runcopy/nested_test.go`: `TestMakeNested`, `TestMakeNestedRefusesAHostileName`, `TestMakeOnly`; `internal/tree/copy_test.go`: `TestTheGitFolderOfANestedUmbrella`; `internal/cli/run_nested_test.go`: `TestOnlyNamesAChild`
- **Shown by:** `go test ./internal/runcopy ./internal/tree ./internal/cli -run 'Nested|Only'`
- **Proves:** R1, R2
- **Layer:** engine/odin
- **Size:** L, as two pull requests: the copy, then `--only`
- **Depends on:** T001, RC-T008, RC-T014, RC-T024

### What the plan says

`openSource` calls itself for a child of the kind `umbrella`, in place of the refusal that names the folder to start in. `Make` clones an umbrella with its git folder inside its working tree, as it clones the project, and a leaf as today. `Copy.Leaves` becomes `Copy.Repositories`, by path. `tree.child` asks for the real `.git` only for the kind `umbrella`, and only below a root that `isCopy` accepts.

## cross-repo-T005: a leaf is judged by its own umbrella

- **Acceptance criteria:**
  - [ ] In the company, the realm, the consumers, the services and the runtime realm of `products/two/repos/site` are those of `products/two`, while `products/one` has another runtime realm and a leaf of the same name.
  - [ ] The planner's list of leaves, the spec's and the plan's layers are all repositories of the copy. A layer `repos/api` is refused, and `products/one/repos/api` is taken.
  - [ ] `products/one/repos/web` gets the contract of `products/one/repos/api` as landed.
  - [ ] One realm at two versions is refused before a session, with both umbrellas and both versions.
  - [ ] A search in the test finds no use of the project's `Children` outside the one helper and the places that make a new project.
- **Named test:** `internal/run/umbrella_of_test.go`: `TestALeafHasItsOwnUmbrella`, `TestTwoVersionsOfARealm`, `TestNobodyReadsTheProjectsChildren`; `internal/engine/nested_test.go`: `TestLayersOfATree`, `TestTheContractOfASibling`
- **Shown by:** `go test ./internal/run ./internal/engine -run 'Umbrella|Realm|Children|Layers|Sibling'`
- **Proves:** R3
- **Layer:** engine/odin
- **Size:** L, as two pull requests: the helper and `internal/run`, then `internal/engine`
- **Depends on:** T004

### What the plan says

```go
// internal/run/umbrella.go
// UmbrellaOf is the umbrella that lists repo, repo's path from it, and its entry there.
func (s *Setup) UmbrellaOf(repo string) (u tree.Node, child string, c schema.Child, ok bool)
// RuntimeOf is the runtime realm of that umbrella; nil when it pins none.
func (s *Setup) RuntimeOf(repo string) *realm.Realm
```

About fifteen places read `Setup.Project.Umbrella` today: `internal/run` in `run.go`, `prepare.go` and `realmrules.go`, and `internal/engine` in `stages.go`, `contractinput.go`, `binding.go`, `readyviews.go`, `realmrules.go`, `scenarios.go` and `init.go`. Those of `init.go` make leaves in the project itself and stay.

## cross-repo-T006: landing in a project below

- **Acceptance criteria:**
  - [ ] A scripted run from the company lands a task in `products/one/repos/api`. The pointer moved in `products/one` and not in the company. The run is done, and the branch is in the operator's leaf.
  - [ ] The snapshot of the acceptance holds `products/one` with its leaves at its top, and nothing of `products/two`. Its realms and services are those of `products/one`.
  - [ ] A check that fails in `products/one` sends the work back, as today. A leaf directly below the project behaves as today.
  - [ ] A change to a path that is guarded in `products/one` stops there, and the message names that repository.
- **Named test:** `internal/engine/land_nested_test.go`: `TestLandInAProjectBelow`, `TestAcceptanceOfOneProduct`; `internal/run/snapshot_nested_test.go`: `TestSnapshotOfAnUmbrella`
- **Shown by:** `go test ./internal/engine ./internal/run -run 'ProjectBelow|OneProduct|SnapshotOfAnUmbrella'`
- **Proves:** R4
- **Layer:** engine/odin. **Guarded:** `internal/engine/land.go`
- **Size:** M
- **Depends on:** T005

### What the plan says

`SnapshotRunner`, `snapshotSources`, `AcceptanceRealms` and `SnapshotSandbox` take the umbrella. In `land.go` the refusal for a parent that is not the project goes, and the call gets `parentRepo`. `pointer.Move` takes the parent already.

## cross-repo-T007: what is said before a run from a company starts

- **Acceptance criteria:**
  - [ ] A tree over the cap, with `voluspa/change`, exits with 2 before a session and leaves no copy. The message has the size, the cap, the three largest children and `--only`. With `--only` of a small child the run starts.
  - [ ] In a folder with submodules `products/one` and `products/two` that hold an `umbrella.yaml`, `docs/site` that holds none, and no `umbrella.yaml` of its own, `ygg run` exits with 2. The printed text parses with `schema.ParseUmbrella`, lists the two, and does not list `docs/site`, which is named below.
  - [ ] The test commits the printed text as `umbrella.yaml`, and the same command then starts.
  - [ ] Children of two owners give a placeholder, which the message names. A `.gitmodules` with hostile names prints no text. The folder has no new file.
- **Named test:** `internal/cli/run_company_test.go`: `TestATreeTooLargeForThePlanner`, `TestTheMissingUmbrellaFileIsPrinted`
- **Shown by:** `go test ./internal/cli -run 'TooLarge|IsPrinted'`
- **Proves:** R5, R6
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T004

### What the plan says

What a person sees in such a folder:

```text
ygg: no umbrella.yaml in <folder> or above it, so there is no project to run in.
This repository has 2 projects as submodules: products/one, products/two.
To change one of them, start there:  cd products/one
To change both in one run, commit this as umbrella.yaml on main, then start again:

owner: example-studio
visibility: private
children:
  products/one: {kind: umbrella, owner: example-studio, visibility: private}
  products/two: {kind: umbrella, owner: example-studio, visibility: private}

docs/site has no project file, so a run cannot change it yet.
```

The files of the children are read from the operator's git folders at the pins, through `runcopy`, and a child that is not checked out is listed with the owner of the others. The size is `snapshot.Size` on the finished copy, which is removed again.

## Stage B: the plan has parts

## cross-repo-T002: Gungnir holds the parts of a plan

- **Acceptance criteria:**
  - [ ] A plan with three parts, one need with `files` and one with `live`, loads, and encodes to the same bytes. A plan without `parts` is as before.
  - [ ] Each refusal of R7 has a case, with the part in the message. The one for a ring holds "two requests".
  - [ ] A path in `files` that is absolute, has `..`, or starts with `.git` is refused, and so are 21 files.
  - [ ] `parts: true` loads on a node of the kind `tasks` and is refused on any other.
- **Named test:** `schema/plan_parts_test.go`: `TestPlanParts`, `TestPlanPartsRefusals`; `schema/graph_parts_flag_test.go`: `TestTasksNodeAsksForParts`
- **Shown by:** `go test ./schema -run 'PlanParts|AsksForParts'`
- **Proves:** R7, R8 (the form)
- **Layer:** engine/gungnir. **Guarded:** `schema/**`
- **Size:** M
- **Depends on:** nothing

### What the plan says

```go
// schema/plan_parts.go
type Part struct {
	Repository string `json:"repository"`
	Alone      string `json:"alone"`
	Needs      []Need `json:"needs"`
}
type Need struct {
	Repository string   `json:"repository"`
	Reason     string   `json:"reason"`
	Files      []string `json:"files,omitzero"`
	Live       string   `json:"live,omitempty"`
}
// CheckParts refuses what R7 names. PartOrder is the plan's parts, each after all that it needs.
func CheckParts(p Plan) error
func PartOrder(p Plan) ([]Part, error)
```

## cross-repo-T003: Gungnir holds the gate, the states and the input

- **Acceptance criteria:**
  - [ ] `part-done` is known and hard. A config with `gates: {part-done: auto}` is refused.
  - [ ] A delivery with `after`, `merged` with `merged_at`, `dropped`, and an umbrella at `products/one` loads and encodes to the same bytes. `merged` without `merged_at`, an `after` with no entry of that path, and an entry that is merged and dropped are refused.
  - [ ] The run list, the run view and the run record take the state `delivered-in-part`, and the run view takes the parts.
  - [ ] The input name `merged_files` is known for a loop and its reviewers. The ledger knows `part_delivered`, `part_merged`, `part_live`, `part_dropped` and `pin_moved`.
- **Named test:** `gate_test.go`: `TestPartDoneAlwaysStops`; `schema/delivery_parts_test.go`: `TestDeliveryOfParts`; `schema/run_view_test.go`: `TestARunDeliveredInPart`; `schema/graph_types_test.go`: `TestMergedFilesIsAnInput`
- **Shown by:** `go test ./... -run 'PartDone|DeliveryOfParts|InPart|MergedFiles'`
- **Proves:** R12, R13 (the form), and the forms of R15, R16 and R19
- **Layer:** engine/gungnir. **Guarded:** `gate.go`, `schema/**`
- **Size:** M
- **Depends on:** RC-T006

## cross-repo-T008: Odin checks the parts and stops at the plan

- **Acceptance criteria:**
  - [ ] `repos/web` needing `repos/api` in `products/one` is met by the landed commit. `products/two/repos/site` needing it is met by the merge. `repos/tool` needing `repos/lib` is a pin, met by the merge. With `live` each waits for the merge and a word.
  - [ ] A need with no `files` that is no pin and waits for a merge goes back to the planner, with the need named.
  - [ ] The tasks come out in the order of the parts, also when the plan mixes them. Two repositories that a pin joins with no need give a line in the gate file and no refusal.
  - [ ] A plan of two parts stops at the plan gate in `key-points` and `unattended`, also with `gates: {plan: auto}`. A plan of one part passes as today. The gate file has every part, need and `live`.
  - [ ] A graph without the flag: today's plans of `software` and `redesign` with two leaves go on with no stop, and a plan with layers in two umbrellas is refused.
  - [ ] A run with no sandbox refuses a plan of two parts. Until T010 so does every run.
- **Named test:** `internal/engine/parts_plan_test.go`: `TestWhatMeetsANeed`, `TestPartsComeInOrder`, `TestPartsOnlyWhereTheGraphAsks`; `internal/gate/decide_test.go`: `TestAPlanWithPartsStops`; `internal/engine/gates_parts_test.go`: `TestTheGateFileListsTheParts`
- **Shown by:** `go test ./internal/engine ./internal/gate -run 'Need|Parts'`
- **Proves:** R8, R9, R10
- **Layer:** engine/odin. **Guarded:** `internal/engine/gates.go`, `internal/gate/**`
- **Size:** M
- **Depends on:** T002, T003, T005

### What the plan says

`gate.Facts` gains `Parts`, read beside `Uncited`. The module paths are read from the two `go.mod` files at the start commits, with the reader of `internal/deps`. Features are ordered once, in `readPlan`, so `plan.Expand` does not change.

## Stage C: the walk by part

## cross-repo-T009: a part is delivered when it ends

- **Acceptance criteria:**
  - [ ] After the last task of a part, the operator's leaf has `ygg/<id>` at the landed commit while the run goes on. `delivery.json` has that entry alone, and `spec.md` has the bytes of the published delta. A graph with no delta gives the proposal.
  - [ ] `repos/web`, built on the landed `repos/api`, has `after` with its path.
  - [ ] A branch that a person made keeps the entry `pending`, the run goes on, and the next command tries again.
  - [ ] A kill at each step of RC-T012, in the delivery of a second part, ends in the same refs after the next command.
  - [ ] A run of one part delivers as before, byte for byte.
- **Named test:** `internal/delivery/part_test.go`: `TestDeliverAPart`, `TestAPartKnowsWhatComesFirst`, `TestAKillInTheSecondPart`; `internal/engine/parts_deliver_test.go`: `TestARunGoesOnAfterADelivery`
- **Shown by:** `go test ./internal/delivery ./internal/engine -run 'Part|GoesOn'`
- **Proves:** R13
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T003, T006, RC-T012, RC-T026

### What the plan says

`Deliver` gets the paths to deliver, and all of them at the end of a run of one part. The engine calls it through a hook of `run.Run`, so that `internal/engine` does not import `internal/delivery`.

## cross-repo-T010: the walk goes by part and waits

- **Acceptance criteria:**
  - [ ] Parts `api`, `site` (needs `api`, merged) and `lib` (needs nothing): the walk builds `api`, then `lib`, then stops at `part-done`. Both are delivered. The gate file names `site`, and the merge of `api`.
  - [ ] `api` and `web` in one product are built with no stop between them.
  - [ ] No task is built twice and none is skipped: a table over every order of four parts with random needs compares the walk with the plan.
  - [ ] A kill between the choice of the next part and its first task, then a resume, gives the same order. `ygg run resume` at the gate changes nothing and exits with 3.
  - [ ] A task given up in `api`, in `unattended`: `lib` is built, and `site` waits with the task named.
  - [ ] While it waits, the fake driver has no sandbox up, and a second process can take the run's lock.
- **Named test:** `internal/engine/parts_walk_test.go`: `TestTheWalkGoesByPart`, `TestAnyOrderOfParts`, `TestAKillBetweenParts`, `TestAGivenUpTaskMeetsNoNeed`, `TestAWaitHoldsNothing`
- **Shown by:** `go test ./internal/engine -run 'Walk|Parts|GivenUp|Wait'`
- **Proves:** R11
- **Layer:** engine/odin. **Guarded:** `internal/engine/gates.go`
- **Size:** L, as two pull requests: the order and its table test on the state alone, then the gate and the walk
- **Depends on:** T008, T009

### What the plan says

```go
// internal/run/state.go
type PartRecord struct {
	schema.Part
	State string `json:"state"` // todo, building, delivered, merged or dropped
	Live  string `json:"live_at,omitempty"`
}
// internal/engine/parts.go
// nextPart moves the tasks of the first part that can start to the walk's position, or says what each part left waits for.
func nextPart(r *run.Run, nodes []schema.Node) (waits []Wait, err error)
```

The nodes of a run are made from `State.Features` each time, so moving the tasks of a waiting part behind the others moves its nodes too. The position only ever grows, and no node that was walked moves. At the gate, `Pending` is the node at the position and `PendingGate` is `part-done`, as at an exhausted loop. The command takes the gate's name in place of the node's.

## cross-repo-T011: `ygg` finds the merge

- **Acceptance criteria:**
  - [ ] A merge commit, a fast-forward, a squash, and a squash that came after other work are each found, with the right commit. The remotes are bare repositories.
  - [ ] Not found: nothing merged; a squash that review altered; a rebase of two commits; a commit with the same message and another change.
  - [ ] After the fetch, the refs, the config, the index and `FETCH_HEAD` of the operator's repository are the same, but for `refs/ygg/<id>/target`. Two runs of one project do not touch each other's.
  - [ ] The credential helper of RC-T015 is asked by the fetch. A `git` on `PATH` shows that only the push and the fetch have the operator's settings.
  - [ ] **Hostile:** the plants of RC-R17 and RC-R31, a hook `reference-transaction` in the operator's repository, and a `delivery.json` with another address leave no mark, and the fetch goes to the right remote.
  - [ ] A leaf that is not checked out is fetched into `<work>/push/`, which is empty afterwards, also after an interrupt.
- **Named test:** `internal/delivery/merged_test.go`: `TestFindTheMerge`, `TestWhatIsNoMerge`, `TestTheFetchChangesOneRef`, `TestTheFetchIgnoresAHostileCopy`; `internal/git/operator_test.go`: `TestOnlyPushAndFetchUseTheOperatorsSettings`
- **Shown by:** `go test ./internal/delivery ./internal/git -run 'Merge|Fetch'`
- **Proves:** R14 (the fetch and the merge)
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T003, RC-T009, RC-T015

### What the plan says

```go
// internal/git/operator.go
// FetchAsOperator fetches the default branch of remote into ref of the repository at gitDir, and nothing else.
func FetchAsOperator(ctx context.Context, gitDir, remote, ref string, stderr io.Writer) error
```

Its arguments are `-c core.hooksPath=/dev/null fetch --no-tags --no-write-fetch-head --no-recurse-submodules --no-auto-maintenance --refmap= <remote> +HEAD:<ref>`. `HEAD` of a remote is its default branch, so no name has to be known. The search runs with Odin's own git: `rev-list --first-parent`, at most 1,000 commits after the base, and `diff-tree --no-ext-diff --no-textconv` into `patch-id --stable`.

## cross-repo-T012: a person answers at `part-done`

- **Acceptance criteria:**
  - [ ] After the merge of `api`, `ygg run approve <id> part-done` builds `site`. Before it, the same command prints the missing merge and exits with 3, and the ledger has no `gate_approved`.
  - [ ] With `live`, the merge alone does not start `site`. `--live` before the merge is refused, and after it starts `site`. The ledger has the time and the login name. `ygg run report`, the record and the documents do not have the name.
  - [ ] An altered squash with `--merged api=<commit>` prints the difference and stays at the gate. Adding `--plan-holds` goes on. `--plan-holds` first, and a commit that is not on the fetched branch, are refused. When `web` was built on the landed `api`, the message names it.
  - [ ] `--drop api --reason ...` drops `site` too and builds the rest. The run ends as `delivered-in-part` with exit code 5, in the list, the status, the record and the report. With no `--reason`, and for a merged part, it is refused.
  - [ ] `reject` at the gate is refused and names `--drop`. The options are refused at every other gate.
  - [ ] A retry in a delivered part lands more on the same branch. In a merged or a dropped part it is refused.
- **Named test:** `internal/engine/parts_answer_test.go`: `TestAMergeStartsTheNextPart`, `TestLiveNeedsAPerson`, `TestAChangedMerge`, `TestDropAPart`, `TestRetryInAPart`; `internal/cli/approve_part_test.go`: `TestApprovePartDone`, `TestTheLoginNameStaysInTheLedger`
- **Shown by:** `go test ./internal/engine ./internal/cli -run 'NextPart|LiveNeeds|ChangedMerge|Drop|InAPart|PartDone|LoginName'`
- **Proves:** R14, R15
- **Layer:** engine/odin. **Guarded:** `internal/engine/gates.go`
- **Size:** L, as two pull requests: merged and live, then changed and dropped
- **Depends on:** T010, T011

## Stage D: what a later part gets, and the end

## cross-repo-T013: a later part starts from what was merged

- **Acceptance criteria:**
  - [ ] `site` waited while its remote got a commit: its first task starts from that commit, and its branch is a child of it. A part that never waited starts at its pin.
  - [ ] The implementer and each reviewer of `site` get the files of the need, at the merged commit of `api`, also when `api` has moved on since. After the session they are gone, and no commit has them.
  - [ ] A file that is missing, is a link or a folder, or makes the input larger than 4 MiB stops at `part-done` with its path, before a session.
  - [ ] A step that does not declare `merged_files` gets nothing. A part with no such need gets the word that there is none.
- **Named test:** `internal/engine/parts_start_test.go`: `TestAPartStartsFromTheDefaultBranch`, `TestMergedFiles`, `TestMergedFilesRefusals`
- **Shown by:** `go test ./internal/engine -run 'StartsFrom|MergedFiles'`
- **Proves:** R16 (the start and the files)
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T012

### What the plan says

The commit goes from the operator's repository into the copy by the fetch of RC-T012, turned round, with Odin's git. The files use `RecordedFile` and `writeFolder`, as `api_contract` does.

## cross-repo-T014: the factory moves a Go pin

- **Acceptance criteria:**
  - [ ] After the merge of `lib`, the first commit of `tool` is `ygg`'s own, and changes `go.mod` and `go.sum` alone. The fake driver saw the two commands of R16 in `tool`'s sandbox, with no credential in the environment.
  - [ ] With the pin moved by hand on `tool`'s default branch, to the merged commit or a later one, nothing runs.
  - [ ] A `go get` that fails, and a check that fails after it, stop at `part-done` with the output and the way on. After the pin was merged by hand, the next approval goes on.
  - [ ] A guarded `go.mod` stops at `guardrail-change`, and a change of any other file by the commands is refused.
- **Named test:** `internal/engine/parts_pin_test.go`: `TestMoveAPin`, `TestAPinMovedByHand`, `TestAPinThatCannotMove`, `TestAGuardedPin`
- **Shown by:** `go test ./internal/engine -run Pin`
- **Proves:** R16 (the pin)
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T013

## cross-repo-T015: the pointers, up to the project

- **Acceptance criteria:**
  - [ ] After the merges in both products, `products/one` and `products/two` each get a branch with the pointers at the merged commits, and nothing else. The run waits at `part-done` for their merges.
  - [ ] After these, the company gets one branch with the documents, the pins and the pointers of the two products at their merged commits, and the run is done.
  - [ ] A dropped part leaves its pointer at the start commit. An umbrella with no merged part gets no branch. An umbrella that is dropped at the gate leaves the pointer above it alone.
  - [ ] The retrospective ran once, before the last wait. After a retry it runs again, as today.
  - [ ] A kill after each step of the last deliveries, then the same command, ends with the same refs.
  - [ ] With all repositories directly below the project, there is one wait and one last branch.
- **Named test:** `internal/engine/parts_end_test.go`: `TestThePointersGoUpTheTree`, `TestADroppedPartMovesNoPointer`, `TestTheRetroRunsBeforeTheLastWait`; `internal/delivery/pointers_test.go`: `TestAnUmbrellaWithMergedPointers`
- **Shown by:** `go test ./internal/engine ./internal/delivery -run 'Pointer|Retro'`
- **Proves:** R17
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T012

### What the plan says

The umbrella's commit is made by the function of RC-T012, which already puts a chosen commit at each pointer: the merged one in place of the start one. The last wait has no node after it, so `State.check` learns to take a pending `part-done` at the end of the nodes.

## cross-repo-T016: a run that waits is shown, pushed and kept

- **Acceptance criteria:**
  - [ ] `ygg view status` and the data of the dashboard have the parts of R19 for a run that builds, one that waits for a merge, one that waits for `live`, and one delivered in part. The next command stands there, whole.
  - [ ] `ygg run push` on a waiting run pushes what is delivered, `api` before `web`, and the line of `web` names `api`'s branch. A dropped part is not pushed.
  - [ ] `ygg run rm` refuses a waiting run with the parts that would not be built. It lets a finished run go whose parts were all squashed. The ref `target` is gone afterwards from every operator's repository.
- **Named test:** `internal/cli/parts_status_test.go`: `TestStatusOfParts`; `internal/runview/parts_test.go`: `TestTheViewHasTheParts`; `internal/delivery/push_parts_test.go`: `TestPushWhileARunWaits`; `internal/runclean/parts_test.go`: `TestRemoveARunWithParts`
- **Shown by:** `go test ./internal/cli ./internal/runview ./internal/delivery ./internal/runclean -run Part`
- **Proves:** R19
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T015, RC-T013

## cross-repo-T022: a run keeps its realms and skills

- **Acceptance criteria:**
  - [ ] A run in a copy waits at a gate. The folder of its realm gets another version, or is removed, and the binary has another skill of that name. `approve` goes on, and the next session has the old prompt and the old skill.
  - [ ] The hash of a kept realm is that of the realm it was made from. A kept realm that was changed in the records is refused, as today.
  - [ ] A run in place compares and refuses as today.
- **Named test:** `internal/run/kept_test.go`: `TestARunKeepsItsRealms`, `TestARunKeepsItsSkills`, `TestAChangedKeptRealmIsRefused`
- **Shown by:** `go test ./internal/run -run 'Keeps|Kept'`
- **Proves:** R18
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** RC-T024

### What the plan says

The records get `realms/<name>/` and `skills/` beside `process/`, which already holds the graph like this. A realm is hashed from its commit when it lies in a git work tree and from its folder otherwise. The records lie in the project's copy, so the task sees to it that the copy is hashed as a plain folder and that the two hashes agree.

## cross-repo-T017: the steps know parts, and the graph asks for them

Two pull requests, the second when every task above is in the `ygg` that runs.

- **Acceptance criteria:**
  - [ ] Jormungandr: the prompts say what R20 asks. The example of a plan in the prompt passes `schema.CheckParts`. The tests that compare a step with the one it was copied from pass, with the new marked sections.
  - [ ] `loops/implement` and its three reviewers declare `merged_files`, and `loops/implement-scenarios` does not.
  - [ ] Voluspa: the node `ready` of `graphs/change` has `parts: true`, and no other graph has it. The fingerprint of `software` moved only as far as the shared `conformance` and `implement` move it, and the pull request says so.
- **Named test:** `parts_prompt_test.go` in Jormungandr: `TestThePlanPromptTeachesParts`, `TestTheLoopReadsMergedFiles`; `change_graph_test.go` in Voluspa: `TestOnlyChangeAsksForParts`
- **Shown by:** `go test ./...` in each
- **Proves:** R20, R8 (the graph)
- **Layer:** engine/jormungandr, then libraries/voluspa. **Guarded:** `graphs/change/graph.yaml`
- **Size:** M
- **Depends on:** T002 and T003 for the first; T012 to T016 for the second

## The scripts, the smoke and the documents

## cross-repo-T018: the brief takes several repositories

- **Acceptance criteria:**
  - [ ] An item whose Where names Gungnir and Odin gives a brief with both leaves, and the rule "change these repositories and no other". An item with one leaf gives today's text.
  - [ ] No leaf, and a path outside every leaf, are refused as today. `--list` prints the leaves with a comma between them.
  - [ ] `ygg-backlog-run.sh` starts a run on such an item. The rows of both scripts in the company's `AGENTS.md` say so.
- **Named test:** `scripts/tests/backlog-brief.test.sh`: "an item with two leaves"; `scripts/tests/ygg-backlog-run.test.sh`: "an item with two leaves is run"
- **Shown by:** both files
- **Proves:** R21
- **Layer:** the company umbrella
- **Size:** S
- **Depends on:** T017, RC-T018

## cross-repo-T019: a pull request for each part, at each wait

- **Acceptance criteria:**
  - [ ] On a run that waits, the script opens a pull request for `api` and `web`. The text of each has the spec and the reason to stand alone. That of `web` has the address of `api`'s, and is opened without auto-merge.
  - [ ] A second call opens nothing. After the next wait, it opens the new part alone, and at the end the umbrellas'.
  - [ ] A `delivery.json` with the new fields is checked as RC-T017 checks the old ones, and a `spec.md` that is a link or holds a home path is refused before a push.
  - [ ] `--after-merge` on a run of several parts is refused with the reason. A run of one part behaves as before.
- **Named test:** `scripts/tests/ygg-run-prs.test.sh`: "a waiting run", "a second call opens nothing", "the first to merge is named", "after-merge is refused for parts"
- **Shown by:** `scripts/tests/ygg-run-prs.test.sh`
- **Proves:** R22
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** T015, RC-T017

## cross-repo-T020: the smoke on two products

- **Acceptance criteria:**
  - [ ] `ygg-smoke-change.sh --parts` makes the company of the fixture with bare remotes, starts a scripted run in its folder, and merges as a person would: one by a merge commit, one by a squash, one with a change in review. It prints PASS for each success criterion of the proposal but the last.
  - [ ] `podman ps` has no container of the run at each wait, and no container mounted a git folder of an umbrella or anything of the checkout.
  - [ ] The pin is moved from a local module proxy, so the smoke needs no public module.
- **Named test:** a case for the mode in `scripts/tests/ygg-smoke-change.test.sh`
- **Shown by:** `scripts/ygg-smoke-change.sh --parts`, ending in `smoke-change: PASS`
- **Proves:** R23
- **Layer:** the yggdrasil umbrella
- **Size:** M
- **Depends on:** T014, T016, T017, T022, RC-T021

## cross-repo-T021: the documents

- **Acceptance criteria:**
  - [ ] "What the factory requires of a project" and a how-to on a change across projects say how a company's folder starts, what a person does at each wait, and what a run cannot do. The v0 spec's §3.1, §3.4, §4.1, §4.3 and §7 agree with the delta.
  - [ ] The design's §5.7 agrees with the rulings of the delta, and the pointers of the leaves are at their merged commits.
- **Named test:** none
- **Shown by:** `pre-commit run --all-files`
- **Proves:** R23, its part on documents
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** T020, RC-T023

## cross-repo-T023: one real change across two products

- **Acceptance criteria:**
  - [ ] With the cap of q5, one request changes the API of one product and the website of another, with paid sessions. Its pull requests are merged by a person.
  - [ ] A page in the journal has the time of each wait, the cost, what the person had to look up, and each stop that was not planned.
- **Named test:** none
- **Shown by:** the journal's page
- **Proves:** the last success criterion
- **Layer:** the yggdrasil umbrella (the page)
- **Size:** S
- **Depends on:** T021, and the founder's word on q5

## Size

An estimate from reading, with tests, and nothing measured. For comparison, the two pull requests that make a run's copy (Odin #295 and #296) added 2,700 lines with their tests.

| Stage | Tasks | Lines |
| --- | --- | --- |
| A: the tree | T001, T004 to T007 | 3,200 |
| B: the plan | T002, T003, T008 | 1,500 |
| C: the walk | T009 to T012 | 3,600 |
| D: the next part and the end | T013 to T017, T022 | 2,900 |
| Scripts, smoke, documents | T018 to T021, T023 | 1,300 |
| **Together** | 23 tasks, 28 pull requests | about 12,500, two thirds of it tests |
