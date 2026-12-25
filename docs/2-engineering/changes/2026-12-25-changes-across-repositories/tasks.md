---
title: "One request changes several repositories tasks"
status: draft
date: 2026-12-26
related: ["delta.md", "proposal.md", "../2026-12-25-run-copy-and-single-repository/tasks.md"]
---

**Goal:** one request changes several repositories, and a person only approves the plan and merges.

**Spec:** [the proposal](proposal.md), [the delta](delta.md) (R1 to R20) and the [design](../../../1-product/design/2026-12-21-multi-leaf-changes-design.md).

**How it is built:** outside the factory, one pull request for each task unless it says two, in the order of this file. Until T012 and T013 are merged, a plan with more than one part is refused at the tasks node. Until T006, the last task of step 2, is merged, a project that lists another project is refused.

## What must be there first

**RC** is the [run copy change](../2026-12-25-run-copy-and-single-repository/tasks.md). On 2026-12-26 its T001 to T008 are merged, and T009 is built and not merged. Nothing here makes a second copy, delivery or push.

| RC task | What it gives | Needed by |
| --- | --- | --- |
| T008 | `runcopy.Make`, `GitDirOf`, the rule on the default branch | T011, T004 |
| T012, T026 | `delivery.Deliver`, and a delivery that goes on after a kill | T009 |
| T014, T024 | `ygg run` in its copy | T009, T004 |
| T015 | `ygg run push` | T016 |
| T021 | the smoke of a run in its copy | T020 |
| T023 | the documents of a run in its copy | T021 |

T001, T002, T003, T008 and T011 need nothing of RC that is still open.

## Constraints of every task

- The constraints of RC hold. Each task writes its named test first and sees it fail on the parent commit.
- A plan of one part, and a graph that asks for no parts, behave as before. The tests of today pass unchanged.
- A task that touches a guarded path says **Guarded**, and so does the first line of its pull request.
- An Odin task that needs a new Gungnir or Jormungandr moves the version in `go.mod` in the same pull request.
- A test of a kill stops the process at each write of the step, runs the same command again, and compares the state, the refs and the ledger with a run that was not killed. A line of the ledger may come twice.

## Review focus

1. A change that review altered and that passes as merged (T011).
2. A part that starts with a need not met, is built twice, or is skipped, after a retry or a kill (T010, T012, T013).
3. A second place that says "merged" (T010, T012, T016).
4. A run of one part, and the graphs `software` and `redesign`: no new stop (T008, T010).
5. The login name in anything but the ledger (T012).
6. Step 2: a check, a service or a realm of one product used for another (T005, T006), and a website that no check opens (T024).

## Step 1: a company whose repositories are direct leaves

## cross-repo-T001: the change graph on an API and on a website

Two pull requests: the trial, then `serves`.

- **Acceptance criteria:**
  - [ ] `ygg-smoke-change.sh --leaf api` and `--leaf web` run `voluspa/change` with scripted agents on a real engine. The project has `repos/api` and `repos/web`, which `consumes` it. A task lands in the leaf, and the acceptance check passes.
  - [ ] `--leaf standalone` does the same for a website at `repos/web` that consumes nothing, in a project with no API. `--at <path>` puts it elsewhere, for T024.
  - [ ] What does not work is fixed in the realm or the graph, in a pull request of its own, or this change stops here. The loop leaves `ui-design` unbound, so the checks of the screens are the ones to watch.
  - [ ] By hand, for step 2: Gungnir's `SandboxSpec.Validate`, unchanged, accepts a leaf in a copy laid out as R17 says. A container with its mounts starts, and `podman inspect` shows no git folder of an umbrella. **No landing is claimed:** Odin cannot land there before T006.
  - [ ] By hand, for later: `go get <module>@<commit>` and `go mod tidy` in the sandbox of a Go leaf. And the size of what a planner gets, for this company's own tree and for Yggdrasil alone.
  - [ ] Then `voluspa/change` serves the three realms, and the comment "the tool realm only" goes.
- **Named test:** `scripts/tests/ygg-smoke-change.test.sh`: a case for `--leaf`; in Voluspa `graphs_test.go`: `TestTheChangeGraphServesEveryBuildRealm`
- **Shown by:** the three smokes, each ending in `smoke-change: PASS`, and the results by hand in `proof-realms.md` of this folder
- **Proves:** R1
- **Layer:** the yggdrasil umbrella, then libraries/voluspa. **Guarded:** `graphs/change/graph.yaml`
- **Size:** M
- **Depends on:** nothing

## cross-repo-T002: Gungnir holds the parts of a plan

- **Acceptance criteria:**
  - [ ] A plan with three parts, a need with `files` and one with `live`, loads and encodes to the same bytes. A plan without `parts` is as before.
  - [ ] Each refusal of R2 has a case, with the part in the message. The one for a ring holds "two requests".
  - [ ] A path in `files` that is absolute, has `..` or starts with `.git` is refused, and so are 21 files.
  - [ ] `parts: true` loads on a node of the kind `tasks` and is refused on any other.
- **Named test:** `schema/plan_parts_test.go`: `TestPlanParts`, `TestPlanPartsRefusals`; `schema/graph_parts_flag_test.go`: `TestTasksNodeAsksForParts`
- **Shown by:** `go test ./schema -run 'PlanParts|AsksForParts'`
- **Proves:** R2, R3 (the form)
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
// CheckParts refuses what R2 names.
func CheckParts(p Plan) error
```

## cross-repo-T003: Gungnir holds the gate and the input

- **Acceptance criteria:**
  - [ ] `part-done` is a hard gate. A config with `gates: {part-done: auto}` is refused.
  - [ ] The input name `merged_files` is known for a loop and its reviewers.
  - [ ] The run view takes the parts of R14. The ledger knows `part_delivered`, `part_merged` and `part_live`.
- **Named test:** `gate_test.go`: `TestPartDoneAlwaysStops`; `schema/graph_types_test.go`: `TestMergedFilesIsAnInput`; `schema/run_view_test.go`: `TestTheViewTakesParts`
- **Shown by:** `go test ./... -run 'PartDone|MergedFiles|TakesParts'`
- **Proves:** R7, and the forms of R13 and R14
- **Layer:** engine/gungnir. **Guarded:** `gate.go`, `schema/**`
- **Size:** S
- **Depends on:** nothing

## cross-repo-T008: Odin checks and orders the parts, and stops at the plan

- **Acceptance criteria:**
  - [ ] `repos/web`, which `consumes` `repos/api`, is met by the landed commit. `tools/report`, which does not, waits for the merge. With `live`, each waits.
  - [ ] A need that waits and has neither `files` nor `live` goes back to the planner, with the need named. One with `live` alone passes.
  - [ ] The plan `report` (needs the merge of `api`), `api`, `web`, `lib` (needs nothing) comes out as `api`, `web`, `lib`, `report`, with its tasks in that order.
  - [ ] A plan of two parts stops at the plan gate in `unattended`, also with `gates: {plan: auto}`. The gate file has every part, need and `live`. A plan of one part passes as today.
  - [ ] Plans of `software` and `redesign` with two leaves go on with no stop.
  - [ ] A run with no sandbox refuses a plan of two parts. Until T012 and T013 so does every run.
- **Named test:** `internal/engine/parts_plan_test.go`: `TestWhatMeetsANeed`, `TestTheOrderOfParts`, `TestPartsOnlyWhereTheGraphAsks`; `internal/gate/decide_test.go`: `TestAPlanWithPartsStops`; `internal/engine/gates_parts_test.go`: `TestTheGateFileListsTheParts`
- **Shown by:** `go test ./internal/engine ./internal/gate -run 'Need|Parts'`
- **Proves:** R4, R5
- **Layer:** engine/odin. **Guarded:** `internal/engine/gates.go`, `internal/gate/**`
- **Size:** M
- **Depends on:** T002, T003

### What the plan says

The features are ordered once, in `readPlan`, so `plan.Expand` does not change, and nothing moves during a run. `gate.Facts` gains `Parts`.

## cross-repo-T009: a part is delivered when it ends

- **Acceptance criteria:**
  - [ ] After the last task of a part, the operator's leaf has `ygg/<id>` at the landed commit while the run goes on. `delivery.json` has that entry alone, and `spec.md` has the bytes of the published delta.
  - [ ] A part with a given-up task that another part needs is not delivered. After `ygg run retry` lands the task, it is. One that nobody needs is delivered with what landed.
  - [ ] A branch that a person made keeps the entry `pending` with its reason, and the run goes on.
  - [ ] A kill at each write in the delivery of a second part ends in the same refs.
  - [ ] A run of one part delivers as before, byte for byte.
- **Named test:** `internal/delivery/part_test.go`: `TestDeliverAPart`, `TestAKillInTheSecondPart`; `internal/engine/parts_deliver_test.go`: `TestARunGoesOnAfterADelivery`, `TestAGivenUpTaskHoldsThePart`
- **Shown by:** `go test ./internal/delivery ./internal/engine -run 'Part|GoesOn'`
- **Proves:** R6
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T008, RC-T012, RC-T014, RC-T024, RC-T026

## cross-repo-T010: the run stops at `part-done`

- **Acceptance criteria:**
  - [ ] With the order `api`, `web`, `lib`, `report`: three parts are built and delivered with no stop, then the run stops at `part-done`. The gate file has one line for `api`, with the whole command, and it works when it is pasted.
  - [ ] A task given up in `api`, in `unattended`: the run stops before `web`, and the line names the task and `ygg run retry`. The tasks of `web` are not marked blocked. The retry builds the task and then goes on.
  - [ ] A `go.mod` that requires the module of the first part gives the line on the pin.
  - [ ] While it waits, the fake driver has no sandbox up, and a second process can take the lock of the run. `ygg run resume` changes nothing and exits with 3.
  - [ ] No task is built twice and none is skipped: a table over plans of up to four parts, with a kill at each edge between two parts.
- **Named test:** `internal/engine/parts_walk_test.go`: `TestStopBeforeAPartThatWaits`, `TestAGivenUpTaskMeetsNoNeed`, `TestAKillBetweenParts`, `TestAWaitHoldsNothing`, `TestTheLinesOfTheGate`
- **Shown by:** `go test ./internal/engine -run 'Parts|Waits|GivenUp|Wait|Lines'`
- **Proves:** R8, R11
- **Layer:** engine/odin. **Guarded:** `internal/engine/gates.go`
- **Size:** M
- **Depends on:** T009

### What the plan says

```go
// internal/run/state.go: the one record of what is merged (R11)
type PartRecord struct {
	schema.Part
	Start  string    `json:"start,omitempty"`   // the commit it started from; empty before it began
	Merged string    `json:"merged,omitempty"`  // the merged commit, found or named
	LiveAt time.Time `json:"live_at,omitzero"`  // when a person said it is live
}
// internal/engine/parts.go: what the part of the next task waits for; empty when it can start
func waitsFor(ctx context.Context, r *run.Run, nodes []schema.Node) ([]Wait, error)
```

`advance` asks it after `nextTodo` and before `skipBlocked`, which would else mark the tasks of the waiting part as blocked. `Pending` is the node at the position and `PendingGate` is `part-done`, as at an exhausted loop. The commands take the gate's name. `Retry` clears a pending `part-done`, and no other gate.

## cross-repo-T011: find a merge in what the person fetched

- **Acceptance criteria:**
  - [ ] Found, with the right commit: a merge commit, a merge commit after the branch was brought up to date with the default branch, a squash, a squash after other work in the same file, a rebase of three commits, a fast-forward.
  - [ ] Altered, and not found as merged: **a merge commit that holds a further commit of the reviewer**; a squash with one file more; **an indentation that changed**; a file mode; a binary file; a rebase of three commits of which one was edited; a rebase and a fast-forward with a commit added to the branch, which `origin` still has.
  - [ ] Not merged: nothing new; other work in other files; a commit with the same message.
  - [ ] An altered change gives the commits that touch the files, and the `git diff` command. Run as printed, it shows the difference.
  - [ ] After a squash, a revert gives the warning with its subject, and the merge is found.
  - [ ] After a rebase and after a fast-forward, with the branch gone, a later commit on a file of the part is in `Ask`, and one on another file is in `Later`.
  - [ ] With a `git` on `PATH` that knows no `--verbatim`, `ygg doctor` fails and `ygg run` refuses `voluspa/change` with exit code 2, before a session. Both name the version found and 2.39.
  - [ ] No ref, config, index or `FETCH_HEAD` of the operator's repository changes, and no command goes to the network.
- **Named test:** `internal/delivery/merged_test.go`: `TestFindTheMerge`, `TestAnAlteredChangeIsNoMerge`, `TestNotMerged`, `TestLaterCommitsOnTheSameFiles`, `TestFindingAMergeChangesNothing`; `internal/cli/git_version_test.go`: `TestAnOldGitIsRefused`
- **Shown by:** `go test ./internal/delivery ./internal/cli -run 'Merge|Altered|LaterCommits|OldGit'`
- **Proves:** R10
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** RC-T008

### What the plan says

```go
// internal/delivery/merged.go
type Merge struct {
	Commit  string   // "" when it was not found
	Altered []string // the commits that may be the merge of a change that review altered
	Ask     []string // after a rebase or a fast-forward: later commits on the same files, which may be the reviewer's
	Later   []string // later commits to warn about
}
func FindMerge(ctx context.Context, gitDir string, base, landed, branch string) (Merge, error)
```

The change of a range is `git diff-tree -r -p --full-index --no-ext-diff --no-textconv <from> <to>`, given to `git patch-id --verbatim`. Not `--text`: with it two different binary files gave one id in a trial with git 2.56. At most 1,000 commits after the base are read. *n* is the number of commits from the base to the landed one without merges.

`--verbatim` is in the manual of git 2.39.0 and not in that of 2.38. Debian 12 has 2.39.5, and so have the sandbox images of the two Go realms, but the merge is looked for on the host. Odin states no lowest git so far. The test is `git patch-id --verbatim` with no input, which an older git refuses, and not a comparison of versions.

The landed files alone are not compared, as a rule of its own. A squash with one file more has the same landed files, and a merge after other work in one of them has not.

## cross-repo-T012: a person answers at `part-done`

- **Acceptance criteria:**
  - [ ] After the merge and a `git fetch`, `ygg run approve <id> part-done` goes on. Before it, the command prints the missing merge and exits with 3. The ledger has no `gate_approved` then.
  - [ ] With `live`, the merge alone is not enough. `--live api` before the merge is refused. A merge that was found stays recorded while the word on `live` is missing.
  - [ ] The ledger has the login name. The gate file, the report, the record and the documents do not.
  - [ ] An altered squash stays at the gate and prints the command. `--merged api=<commit>` then goes on, once and with no second question. A commit that is not on the line, or not after the base, is refused.
  - [ ] After a rebase with a later commit on a file of the part, the first approval stays at the gate and lists it. `--merged api=<commit>` goes on, and it is not asked again.
  - [ ] When `web` was built on the landed `api`, the gate of an altered `api` names `web`.
  - [ ] `reject` is refused, with what to do instead. The two options are refused at every other gate.
  - [ ] **A kill** after the line in the ledger and before the state is written, and after both: the same command ends in the same state. A `delivery.json` or a ledger that says something else about the merge changes nothing.
- **Named test:** `internal/engine/parts_answer_test.go`: `TestAMergeMeetsTheNeed`, `TestLiveNeedsAPerson`, `TestAnAlteredMergeIsNamedOnce`, `TestAKillWhileAnswering`, `TestTheStateIsTheRecordOfMerges`; `internal/cli/approve_part_test.go`: `TestApprovePartDone`, `TestRejectPartDone`, `TestTheLoginNameStaysInTheLedger`
- **Shown by:** `go test ./internal/engine ./internal/cli -run 'Merge|Live|Answering|PartDone|LoginName'`
- **Proves:** R9, R11
- **Layer:** engine/odin. **Guarded:** `internal/engine/gates.go`
- **Size:** M
- **Depends on:** T010, T011

## cross-repo-T013: the next part starts from what was merged

- **Acceptance criteria:**
  - [ ] Every part of a run of several starts from its default branch as last fetched, also the first one, whose pin is behind. Its branch is a child of that commit. A run of one part starts at the pin.
  - [ ] The implementer and each reviewer of `report` get the files of the need at the merged commit, also when `api` has moved on. After the session they are gone, and no commit has them.
  - [ ] A file that is missing, is a link or a folder, or makes the input larger than 4 MiB stops at `part-done` with its path, before a session. So does a repository that is not checked out, and a default branch that lacks the pin.
  - [ ] A step that does not declare `merged_files` gets nothing. A part with no such need gets the word that there is none.
  - [ ] **A kill** at each step of the start (the commit is in the copy, `main` moved, the state is written) ends in the same start, and no work of the part is lost by the second try.
- **Named test:** `internal/engine/parts_start_test.go`: `TestAPartStartsFromTheDefaultBranch`, `TestMergedFiles`, `TestAPartThatCannotStart`, `TestAKillWhileAPartStarts`
- **Shown by:** `go test ./internal/engine -run 'StartsFrom|MergedFiles|CannotStart|PartStarts'`
- **Proves:** R12, R13
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T012

### What the plan says

Odin's git fetches the commit from the operator's git folder into the copy, by path. `Start` is written last, and a start is made again as long as it is empty. The files use `RecordedFile` and `writeFolder`, as `api_contract` does. The pointer in the copy follows at the first landing, as today. The pointer of the first part stays at its landed commit there.

## cross-repo-T016: a run that waits is shown and pushed

- **Acceptance criteria:**
  - [ ] `ygg view status` and the data of the run view have the parts, for a run that builds, one that waits for a merge and one that waits for `live`. The lines of the gate stand there, whole.
  - [ ] `ygg run push` on a waiting run pushes what is delivered, and a second call says `already pushed`.
- **Named test:** `internal/cli/parts_status_test.go`: `TestStatusOfParts`; `internal/runview/parts_test.go`: `TestTheViewHasTheParts`; `internal/delivery/push_parts_test.go`: `TestPushWhileARunWaits`
- **Shown by:** `go test ./internal/cli ./internal/runview ./internal/delivery -run Part`
- **Proves:** R14
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** T012, RC-T015

## cross-repo-T017: the steps know parts, and the graph asks for them

Two pull requests, the second when T013 is in the `ygg` that runs.

- **Acceptance criteria:**
  - [ ] Jormungandr: the prompts say what R15 asks. The example of a plan in the prompt passes `schema.CheckParts`. The implementer and its three reviewers declare `merged_files`.
  - [ ] Voluspa: the node `ready` of `graphs/change` has `parts: true`, and no other graph has it. The pull request says which other graphs get a new fingerprint from the shared steps.
- **Named test:** in Jormungandr `parts_prompt_test.go`: `TestThePlanPromptTeachesParts`, `TestTheLoopReadsMergedFiles`; in Voluspa `change_graph_test.go`: `TestOnlyChangeAsksForParts`
- **Shown by:** `go test ./...` in each
- **Proves:** R15, R3 (the graph)
- **Layer:** engine/jormungandr, then libraries/voluspa. **Guarded:** `graphs/change/graph.yaml`
- **Size:** M
- **Depends on:** T002, T003; the second on T001, T013

## cross-repo-T020: the smoke

- **Acceptance criteria:**
  - [ ] `ygg-smoke-change.sh --parts` makes a company with bare remotes and the direct leaves `repos/api`, `repos/web`, which `consumes` it, and `tools/report`, a Go tool that reads the API and needs its merge. It merges as a person would, and pastes the commands that the gate prints.
  - [ ] It runs once with a squash, once with a change made in review, and once with `live`. It prints PASS for each success criterion of step 1.
  - [ ] At each wait `podman ps` has no container of the run. No container mounted a folder of the checkout.
  - [ ] `--parts --nested` makes the company of the proposal's example. Until T006 it passes when the run is refused.
- **Named test:** `scripts/tests/ygg-smoke-change.test.sh`: "parts" and "parts, nested"
- **Shown by:** `scripts/ygg-smoke-change.sh --parts`, ending in `smoke-change: PASS`
- **Proves:** R16
- **Layer:** the yggdrasil umbrella
- **Size:** M
- **Depends on:** T016, T017, RC-T021

## cross-repo-T021: the documents

- **Acceptance criteria:**
  - [ ] A how-to says how a company's folder is set up, with a whole `umbrella.yaml` to copy; what a person does at each wait; and each row of the proposal's table of what is done by hand.
  - [ ] "What the factory requires of a project" and the v0 spec's §3.1, §3.4, §4.1, §4.3 and §7 agree with the delta.
- **Named test:** none
- **Shown by:** `pre-commit run --all-files`
- **Proves:** R16, its part on documents
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** T020, RC-T023

## cross-repo-T023: one real change

- **Acceptance criteria:**
  - [ ] In the company and with the cap that q5 settles, one request with paid sessions ends in pull requests that a person merges. For a company with a product of its own, this waits for step 2.
  - [ ] A page of the journal has the time of each wait, the cost, what the person had to look up, and each stop that was not planned.
- **Named test:** none
- **Shown by:** the journal's page
- **Proves:** the last success criterion
- **Layer:** the yggdrasil umbrella (the page)
- **Size:** S
- **Depends on:** T021, and the founder's word on q5

## Step 2: products with repositories of their own

## cross-repo-T004: the copy holds the projects below

- **Acceptance criteria:**
  - [ ] The copy of the example has the shop, its two leaves and the site, each at its pin, on `main` and clean. The operator's repositories are the same bytes, and no path of the operator stands in a git folder of the copy.
  - [ ] `copy.json` lists every repository with its kind and its umbrella. `tree.Resolve` finds each, with `<umbrella>/.git/modules/<name>` for a leaf.
  - [ ] A `.git` folder in place of a leaf's `.git` file is not taken for its git folder, in the copy or in the checkout.
  - [ ] The hostile names of RC-T008, one level down, are refused before a folder is made.
  - [ ] `ygg run` still refuses the example, now before it makes a copy. T006 lifts that.
- **Named test:** `internal/runcopy/nested_test.go`: `TestMakeNested`, `TestMakeNestedRefusesAHostileName`; `internal/tree/copy_test.go`: `TestTheGitFolderOfANestedUmbrella`; `internal/cli/run_nested_test.go`: `TestANestedRunIsStillRefused`
- **Shown by:** `go test ./internal/runcopy ./internal/tree ./internal/cli -run Nested`
- **Proves:** R17
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T001, RC-T008, RC-T014, RC-T024

## cross-repo-T005: a leaf is judged by its own umbrella

Two pull requests: `internal/run`, then `internal/engine`.

- **Acceptance criteria:**
  - [ ] The realm, the consumers, the services and the runtime realm of `products/shop/repos/web` are those of the shop. Those of `products/site` are the company's.
  - [ ] The planner gets the whole tree. A plan may name `products/shop/repos/api`, and not `repos/api`, which the company does not have.
  - [ ] The shop's web repository gets the contract of the shop's API as landed. The site gets none, and is standalone.
  - [ ] One realm at two versions is refused before a session, with both umbrellas and both versions.
  - [ ] The test searches the code: outside one helper, and the code that makes a new project, nothing reads the project's `Children`.
- **Named test:** `internal/run/umbrella_of_test.go`: `TestALeafHasItsOwnUmbrella`, `TestTwoVersionsOfARealm`, `TestNobodyReadsTheProjectsChildren`; `internal/engine/nested_test.go`: `TestLayersOfATree`, `TestTheContractOfASibling`
- **Shown by:** `go test ./internal/run ./internal/engine -run 'Umbrella|Realm|Children|Layers|Sibling'`
- **Proves:** R18
- **Layer:** engine/odin
- **Size:** L
- **Depends on:** T004

### What the plan says

```go
// internal/run/umbrella.go
// UmbrellaOf is the umbrella that lists repo, repo's path from it, and its entry there.
func (s *Setup) UmbrellaOf(repo string) (u tree.Node, child string, c schema.Child, ok bool)
```

About fifteen places read `Setup.Project.Umbrella` today: in `internal/run` `run.go`, `prepare.go` and `realmrules.go`, and in `internal/engine` `stages.go`, `contractinput.go`, `binding.go`, `readyviews.go`, `realmrules.go`, `scenarios.go` and `init.go`. Those of `init.go` stay.

## cross-repo-T024: the acceptance check gets the folders

- **Acceptance criteria:**
  - [ ] A website at `products/site` that consumes nothing, in an umbrella with no API: its check gets `YGG_WEB_DIR=products/site` and a `YGG_API_DIR` that the snapshot does not have.
  - [ ] An umbrella with an API at `services/api`, a website at `apps/shop` that consumes it, and a standalone one at `apps/site`: a landing in any of them runs the website's check twice, each with its own folders and in a snapshot of its own. The first failure stops the move, and its message names the website.
  - [ ] The folder for "no API" is one that Odin has seen to be missing. A project that has a folder of that name gets another one.
  - [ ] The check of the API's realm and the one of the tools' realm run once, with neither variable. An umbrella with `repos/api` and `repos/web` gets the same result as today.
  - [ ] On a real engine, `ygg-smoke-change.sh --leaf standalone --at products/site` passes.
- **Named test:** `internal/engine/acceptance_folders_test.go`: `TestAWebsiteAtAnotherPath`, `TestTwoWebsitesInOneUmbrella`, `TestTheFolderOfNoAPI`, `TestOtherRealmsGetNoFolder`
- **Shown by:** `go test ./internal/engine -run 'Website|NoAPI|NoFolder'`, then the smoke
- **Proves:** R20
- **Layer:** engine/odin. **Guarded:** `internal/engine/land.go`
- **Size:** M
- **Depends on:** T001, T005

### What the plan says

`runAcceptance` goes over the leaves of a realm with `contract_copy`, in place of the realm alone, and gives each run its variables with `envRunner`. The API is the one that `apiContractOf` finds. The realm's scripts read both variables already, so no realm changes. Every website is checked at every move, as the one of today is, so a move never checks less. A run with no sandbox gives a command no variables, and stays as it is. The scenarios check is no part of `voluspa/change`, and stays too.

## cross-repo-T006: landing in a project below, on an engine

- **Acceptance criteria:**
  - [ ] A task lands in `products/shop/repos/api`. The pointer moved in the shop, and not in the company. The run delivers the leaf's branch.
  - [ ] The snapshot of the acceptance has the shop with its leaves at its top, and nothing of the company. That of the site has the company's direct leaves alone.
  - [ ] A check that fails in the shop sends the work back. A guarded path of the shop stops there, and the message names the repository.
  - [ ] The refusal of a project that lists another project is gone.
  - [ ] **On a real engine**, `ygg-smoke-change.sh --parts --nested` passes: the example of the proposal, with the site at `products/site`, from the plan to the last delivery.
- **Named test:** `internal/engine/land_nested_test.go`: `TestLandInAProjectBelow`, `TestAcceptanceOfOneProduct`; `internal/run/snapshot_nested_test.go`: `TestSnapshotOfAnUmbrella`
- **Shown by:** `go test ./internal/engine ./internal/run -run 'ProjectBelow|OneProduct|SnapshotOfAnUmbrella'`, then the smoke
- **Proves:** R19, and the last part of R17
- **Layer:** engine/odin. **Guarded:** `internal/engine/land.go`
- **Size:** M
- **Depends on:** T005, T020, T024

## Later

These keep their numbers. The proposal's [table](proposal.md#later-and-what-a-person-does-meanwhile) says what a person does meanwhile. T022, the realms and skills that a waiting run keeps, comes back first. Then, in no order yet: T007 (what is said before a run from a company starts), T014 (pins), T015 (pointers), T018 and T019 (the company's scripts), dropping a part, and `--only`.

## Size

An estimate from reading, with tests, and nothing measured.

| Step | Tasks | Pull requests | Lines |
| --- | --- | --- | --- |
| 1 | T001, T002, T003, T008 to T013, T016, T017, T020, T021, T023 | 16 | 5,600 |
| 2 | T004, T005, T024, T006 | 5 | 2,650 |
| **Together** | 18 | 21 | about 8,250, two thirds of it tests |
