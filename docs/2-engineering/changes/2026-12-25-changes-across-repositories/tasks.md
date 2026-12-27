---
title: "One request changes several repositories tasks"
status: accepted
date: 2026-12-26
related: ["delta.md", "proposal.md", "../2026-12-25-run-copy-and-single-repository/tasks.md"]
---

**Goal:** one request changes several repositories, and a person only approves the plan and merges.

**Spec:** [the proposal](proposal.md), [the delta](delta.md) (R1 to R21) and the [design](../../../1-product/design/2026-12-21-multi-leaf-changes-design.md).

**How it is built:** outside the factory, one pull request for each task unless it says two, in the order of this file. On 2026-12-27 T001 to T004, T008 to T013, T024 and T025 are merged. So Odin builds a plan with more than one part, when the graph asks for parts, and no graph does before the second pull request of T017. T005 and T006, the last tasks of step 2, are merged in Odin too, so `ygg run` takes a project that lists another project.

## What must be there first

**RC** is the [run copy change](../2026-12-25-run-copy-and-single-repository/tasks.md). On 2026-12-27 its T001 to T014, T024 and T026 are merged, and so is the first pull request of T015, the push. Of T015, the created repositories, `--address` and `--record` are open, and nothing here needs them. Nothing here makes a second copy, delivery or push.

| RC task | What it gives | Needed by |
| --- | --- | --- |
| T008 | `runcopy.Make`, `GitDirOf`, the rule on the default branch | T011, T004 |
| T012, T026 | `delivery.Deliver`, and a delivery that goes on after a kill | T009 |
| T014, T024 | `ygg run` in its copy | T009, T004 |
| T015 | `ygg run push` | T016 |
| T021 | the smoke of a run in its copy | T020 |
| T023 | the documents of a run in its copy | T021 |

T001, T002, T003, T008, T011 and T025 need nothing of RC that is still open.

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
5. A website that no check opens, or that is checked in the wrong shape (T024), or against a `design/` that a session changed (T025).
6. Step 2: a check, a service or a realm of one product used for another (T005, T006).
7. The login name in anything but the ledger (T012).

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

## cross-repo-T024: each website is checked in its own folder and shape

Two pull requests: the realm, then Odin.

- **Acceptance criteria:**
  - [ ] Realm: `accept standalone` checks a website as standalone, also beside a `repos/api`. **`accept` without the word fails when the API's folder is missing.** An unknown word is refused. `pack.yaml` has the command in `leaf.standalone.commands`.
  - [ ] Realm: the scenarios check, which shares `lib/product.sh`, behaves as before.
  - [ ] Odin: a website at `products/site` that consumes nothing gets the word, and `YGG_WEB_DIR=products/site`.
  - [ ] Odin: an umbrella has an API at `services/api`, a website at `apps/shop` that consumes it, and a standalone one at `apps/site`. A landing in any of them runs the check twice, each with its own command, folders and snapshot. The first failure stops the move, names the website and says how many websites were not checked yet.
  - [ ] Odin: the check of any other realm runs once, with no variable. An umbrella with `repos/api` and `repos/web` gets the same result as today.
  - [ ] An old realm with a new Odin: a run is refused at its start when the project has a standalone website whose realm has no `accept` command for one, and a leaf at `repos/api`, whatever its realm. The old check looks there and nowhere else, so a project with its API at another path is not refused. The refusal says which version to pin where.
  - [ ] A website that consumes leaves of which none names an API's contract, or several do, is refused at the start of a run, with the line of `umbrella.yaml` to change. An API at `repos/api` goes on as before. With an old realm, several are refused too.
  - [ ] In a new product, whose leaves the spec names, `init` asks the same of them before it makes any.
  - [ ] With several websites, the snapshot of one is removed when it passed and its sandbox stopped. After a failure it stays. A sandbox that does not stop fails the move.
  - [ ] A new realm with an old Odin, which names no folder: the check fails and says to update `ygg` when `repos/web` is not there, and when it gets the word beside a `repos/api`.
  - [ ] On a real engine, `ygg-smoke-change.sh --leaf standalone --at apps/site` passes beside an API. Today `--leaf standalone` makes a project with no API, so this task adds one beside it.
- **Named test:** in the realm `standalone_checks_test.go`: `TestAcceptTakesItsShapeFromTheCommand`, `TestAcceptFailsWithoutTheAPI`; in Odin `internal/engine/acceptance_folders_test.go`: `TestAWebsiteAtAnotherPath`, `TestTwoWebsitesInOneUmbrella`, `TestOtherRealmsGetNoFolder`
- **Shown by:** `go test ./...` in the realm, `go test ./internal/engine -run 'Website|NoFolder'`, then the smoke
- **Proves:** R20
- **Layer:** realms/midgard-react, then engine/odin. **Guarded:** `devcontainer/checks/**` there, `internal/engine/land.go` here
- **Size:** M
- **Depends on:** T001

### What the plan says

`runAcceptance` goes over the leaves of a realm with `contract_copy`, in place of the realm alone, takes the realm in each leaf's shape (`RealmOf`), and gives the folders with `envRunner`. The API is the one that `apiContractOf` finds. Every website is checked at every move, as the one of today is, so a move never checks less. A run with no sandbox stays as it is. A project gets the realm's part when it pins the new version of the realm.

With one website, its snapshot, its log and its line in the ledger keep the names they have. With several, each has its own, and a website's sandbox stops before the next one starts, since each holds the services of the whole product.

**Two gaps stay with an old Odin, and only a newer `ygg` closes them.** It runs the check once for the realm, on `repos/web`, with the command of the first of its websites, and the realm cannot see the rest:

- In a project with `repos/api`, `repos/web` and a second website later in the alphabet, it checks `repos/web` and says nothing of the other.
- In a project where `apps/site` consumes nothing and `repos/web` consumes `services/api`, `repos/web` gets the word of `apps/site`. It then passes against a mock of its API.

**One gap stays with an old realm, and only a newer realm closes it:** a website consumes one API at another path than `repos/api`, and the realm of that API names no contract. The check then passes against a mock. Odin cannot tell such an API from a leaf that is none, and goes on as before.

## cross-repo-T025: each website is checked against its own design

Two pull requests: Odin, then the words of the realm.

- **Acceptance criteria:**
  - [ ] Two websites with a different `design/`, in one run with no `--design`: each check gets the hash of its own.
  - [ ] A session changes `design/`, and a second task follows in the same website. The first attempt fails, and every check gets the hash of the commit that the website's branch starts from.
  - [ ] A `design/` with a link, with a git file, over the limits, not whole, or missing gives no hash, and the run goes on to the check, which fails.
  - [ ] With `--design`, every website gets the hash of that folder.
  - [ ] A resumed run gives the recorded hash, also when `design/` has changed on `main`.
  - [ ] A check with another hash than its website's is not used again at the landing.
  - [ ] A website that git cannot read stops the run at its start, at a resume and where it joins later, and leaves no branch. Once it can be read, the same run goes on.
  - [ ] The commit holds the same design: an attempt that breaks this fails with a finding, and a landing that breaks it is refused, with `--design` too, and when the landing keeps the checks of the loop.
  - [ ] The task passes, and a person commits another `design/` to `main`: the landing stops for a person, no session runs after it, and `main` keeps the person's design. A resume says the same again. When the person takes the change back, the resume lands. A person's change outside `design/` lands as before.
  - [ ] `main` gets another `design/` before a second task: the task does not start, and no session runs. Once the change is taken back, it starts and is given the recorded hash.
  - [ ] With `--design`, a person takes back the copy that `init` made: the landing stops, and no session runs after it. The message says to start a new run with that design as `--design`.
  - [ ] After a stop at a pointer move, the message has the whole id of the landed commit. With `main` put back to it, the resume moves the pointer.
  - [ ] With `--design`, a website whose `.gitattributes` changes what git stores of the folder stops the run at the copy, before any attempt, with the file named.
  - [ ] A kill after a website got the run's branch, and before `run.json` has its record: the resume takes the branch when it stands at `main`. A branch anywhere else is refused.
  - [ ] The start of a run with no `--design` says that it cannot change the `design/` of a website. It names each website with no sound `design/`, with the file and the reason, and each one that cannot be read or is not checked out. None of them stops the start. The websites that are not checked out share one line, and so do those with no `design/`. With `--design`, the start names each website that cannot be read.
  - [ ] Realm: with no hash, the check says what to do: commit a whole design input at `design/` to `main`, then start a new run. It names `--design` only for a graph that copies that folder into the website, and it says that an older `ygg` gives no hash.
  - [ ] Realm: with another hash, the check says to put `design/` back, and to change nothing and say so when `main` has another one than the task started from. It does not call the website's own design the run's design input.
- **Named test:** in Odin `internal/engine/leafdesign_test.go`: `TestEachWebsiteIsGivenTheHashOfItsOwnDesign`, `TestASessionThatChangesTheDesignChangesNoHash`, `TestAnUnsoundDesignGivesNoHash`, `TestTheRunsDesignInputWins`, `TestAResumedRunKeepsTheHash`, `TestACheckWithTheWebsitesHashIsUsedAgain`, `TestAStartThatCannotReadADesignGoesOnOnceItCan`, `TestAWebsiteThatJoinsAndCannotBeReadJoinsOnceItCan`, `TestAStartSaysWhatItCannotDoWithTheDesigns`, `TestALandingHoldsTheSameDesign`, `TestALandingStopsForAPersonWhoChangedTheDesignOnMain`, `TestAPointerMoveStopsForAPersonWhoChangedTheDesignOnMain`, `TestATaskDoesNotStartOnAPersonsDesign`, `TestALandingStopsForAPersonWhoTookTheCopyBack`, `TestAPointerMovesOnceMainIsPutBack`, `TestInitStopsWhenGitStoresAnotherDesign`, `TestAStartTakesTheBranchOfAKilledOne`; `internal/engine/landkept_test.go`: a case; `internal/run/design_test.go`: `TestTheHashOfALeafsOwnDesign`, `TestTheCommitHoldsTheSameDesign`, `TestAPersonsChangeOfTheDesignOnMain`; in the realm `tokens_test.go`: cases
- **Shown by:** `go test ./internal/run ./internal/engine -run 'Design|Hash|Kept|Website|Condition'`, and `go test ./...` in the realm
- **Proves:** R21
- **Layer:** engine/odin, then realms/midgard-react. **Guarded:** `internal/engine/land.go`, `devcontainer/checks/**`
- **Size:** S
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
  - [ ] A plan that changes `repos/api` and `repos/web` with no need between them goes back with the pair named. So does one with two Go repositories of which one's `go.mod` requires the other.
  - [ ] A repository that is not checked out, and a default branch that lacks the pin, stop the run before the plan gate, with the command. After it, `ygg run resume` goes on. A pin that is three commits behind gives "starts 3 commits later" in the gate file.
  - [ ] The plan `report` (needs the merge of `api`), `api`, `web`, `lib` (needs nothing) comes out as `api`, `web`, `lib`, `report`, with its tasks in that order.
  - [ ] A plan of two parts stops at the plan gate in `unattended`, also with `gates: {plan: auto}`. The gate file has every part, need and `live`. A plan of one part passes as today.
  - [ ] Plans of `software` and `redesign` with two leaves go on with no stop.
  - [ ] A path from `files` is quoted wherever it is printed, so a control character in it does nothing to a terminal.
  - [ ] A run with no sandbox refuses a plan of two parts. Until T012 and T013 so does every run. The refusal that T011 put in for any plan with `parts`, in a graph that asks for them, goes.
  - [ ] A graph with `parts: true` and no plan gate between that node and the tasks is refused when it is loaded, before anything is paid for. So is a graph where one `tasks` node has `parts: true` and another has not. A plan that cannot be read at the plan gate fails the gate, which never passes.
  - [ ] What the planner wrote stands in the gate file on one line, after words of Odin's own, so it cannot look like a line of Odin's.
- **Named test:** `internal/engine/parts_plan_test.go`: `TestWhatMeetsANeed`, `TestTheOrderOfParts`, `TestPartsOnlyWhereTheGraphAsks`, `TestAJoinedPairNeedsANeed`, `TestAPartThatCannotBegin`; `internal/gate/decide_test.go`: `TestAPlanWithPartsStops`; `internal/engine/gates_parts_test.go`: `TestTheGateFileListsTheParts`, `TestPartsThatCannotBeReadStopAtTheGate`; `internal/run/graphchecks_test.go`: `TestAGraphWithPartsNeedsAPlanGate`
- **Shown by:** `go test ./internal/engine ./internal/gate ./internal/run -run 'Need|Part'`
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
  - [ ] A branch that a person made keeps the entry `pending` with its reason, and the run goes on. The delivery is tried again after the next task.
  - [ ] A delivery that Odin cannot write down fails the run at that point, and `ygg run resume` delivers.
  - [ ] A kill at each write in the delivery of a second part ends in the same refs.
  - [ ] A run of one part delivers as before, byte for byte.
- **Named test:** `internal/delivery/part_test.go`: `TestDeliverAPart`, `TestAKillInTheSecondPart`; `internal/engine/parts_deliver_test.go`: `TestARunGoesOnAfterADelivery`, `TestAGivenUpTaskHoldsThePart`, `TestTheSpecOfAPart`
- **Shown by:** `go test ./internal/delivery ./internal/engine -run 'Part|GoesOn'`
- **Proves:** R6
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T008, RC-T012, RC-T014, RC-T024, RC-T026

### What the plan says

The end of a run delivers all that landed, as it did, and does not ask whether a part is held. Until T010 stops the run before the part that needs it, only that keeps a held part back. No run gets here before T013, so the tests take the step past the tasks node themselves.

## cross-repo-T010: the run stops at `part-done`

- **Acceptance criteria:**
  - [ ] With the order `api`, `web`, `lib`, `report`: three parts are built and delivered with no stop, then the run stops at `part-done`. The gate file has one line for `api`, with the whole command, and it works when it is pasted.
  - [ ] A task given up in `api`, in `unattended`: the run stops before `web`, and the line names the task and `ygg run retry`. The tasks of `web` are not marked blocked. The retry builds the task and then goes on.
  - [ ] A path from `files`, the words of `live` and the reason of a delivery are quoted in the lines of the gate, as in T008.
  - [ ] The line says which branch to push or to merge, and from which folder. No line comes twice. A repository that is not checked out any more and a branch that was deleted have a line before it, with the command.
  - [ ] `ygg view status` prints the name that `approve` takes. What cannot be read before a part fails the run.
  - [ ] A `go.mod` that requires the module of the first part gives the line on the pin.
  - [ ] While it waits, the fake driver has no sandbox up, and a second process can take the lock of the run. `ygg run resume` changes nothing and exits with 3. When the merge was fetched meanwhile, it says so, also before the first approval, and exits with 3.
  - [ ] No task is built twice and none is skipped: a table over plans of up to four parts, with a kill at each edge between two parts.
  - [ ] No run ends with a part that is held back. For each part of the four with its task given up, the run is taken to its end: where another part needs it, the run stops before that one, and neither is delivered until the retry. At the end no part is delivered that should be held.
  - [ ] Until T012 and T013 no run gets here: a plan of several parts still fails the tasks node, also after a resume. T013 lifts this, and takes out its test, `TestNoRealRunHasPartsYet`.
- **Named test:** `internal/engine/parts_walk_test.go`: `TestStopBeforeAPartThatWaits`, `TestAGivenUpTaskMeetsNoNeed`, `TestAKillBetweenParts`, `TestAWaitHoldsNothing`, `TestTheLinesOfTheGate`, `TestOneLineForWhatTwoNeedsAskFor`, `TestNoRunEndsWithAHeldPart`, `TestWhatCannotBeReadStartsNoPart`; `internal/engine/parts_answer_test.go`: `TestAnApprovalLooksAgain`, `TestAnApprovalTriesAFailedDeliveryAgain`
- **Shown by:** `go test ./internal/engine -run 'Part|Waits|GivenUp|Wait|Lines|Approval'`
- **Proves:** R8, R11
- **Layer:** engine/odin. **Guarded:** `internal/engine/gates.go`
- **Size:** M
- **Depends on:** T009

### What the plan says

```go
// internal/run/state.go, in run.json: the one record of what is merged (R11)
type PartRecord struct {
	schema.Part
	Start  string    `json:"start,omitempty"`   // the commit it started from; empty before it began
	Merged string    `json:"merged,omitempty"`  // the merged commit, found or named
	Words  []LiveWord `json:"live_words,omitempty"` // T012: a person's word on each need that asks for something live, with its text
	Tries  []PartTry  `json:"tries,omitempty"`      // T012: the approvals that left the run at the stop, with the person's note
}
// internal/engine/parts_wait.go: what the part of the next task waits for; empty when it can start
func waitsFor(ctx context.Context, r *run.Run, nodes []schema.Node) ([]Wait, error)
```

`advance` asks it after `nextTodo` and before `skipBlocked`, which would else mark the tasks of the waiting part as blocked. `Pending` is the node at the position and `PendingGate` is `part-done`, as at an exhausted loop. The commands take the gate's name. `Retry` clears a pending `part-done`, and no other gate.

The gate file is `gates/part-done-<n>.md`, with the place of the part in the order, so a second look writes the same file. In this task `ygg run approve` already looks again, tries a failed delivery again, and stays with exit code 3 and no `gate_approved` while something is missing. T012 adds the search for the merge, `--live` and `--merged`. The lines print `--live` from here on. A part in which nothing landed has nothing to merge.

## cross-repo-T011: find a merge in what the person fetched

- **Acceptance criteria:**
  - [ ] Found: a merge commit, a squash, a rebase of three commits, a fast-forward; a merge and a squash after "Update branch"; a squash and a rebase two lines from other work; a part of one commit, squashed, merged, and squashed after "Update branch".
  - [ ] Not found: **a merge with a further commit**; a squash with one file more, with another indentation, with another file mode, with another binary file, and with **the same line in another function**; a rebase with one commit edited, and with a file added to its first commit, also in a part whose commits undo each other; a rebase with two of its commits joined after that, and with a commit in it that does less than its own, and with a step that went in with a merge commit of its own; a squash with one file more and then an empty commit, or as many as the part has; a squash after other work on a file that several commits of the part have changed; a conflict solved by taking one side whole, in a merge and in a squash; other work alone.
  - [ ] Found, and asks: a rebase and a part of one commit, each with a later commit on its files; a rebase and a fast-forward with a commit elsewhere, while `origin` still has the branch; a branch that the host rebased and moved the default branch to, with a further commit.
  - [ ] Found, and warns: a revert after a squash, on the same files; a rebase with a commit elsewhere, the branch gone.
  - [ ] What is not found gives the commits that touch the files, and the `git diff` command. Run as printed, it shows the difference.
  - [ ] No object, ref, config, index or `FETCH_HEAD` of the operator's repository changes, no command goes to the network, and a merge driver in the operator's config does not run.
  - [ ] With a `git` on `PATH` that says 2.37, `ygg doctor` fails, and `ygg run` refuses `voluspa/change` with exit code 2 before a session. Both name 2.38.
  - [ ] A plan with `parts` goes back to the planner in a graph that does not ask for them. In a graph that does, it fails the node until T008, since nothing waits for a merge yet.
- **Named test:** `internal/delivery/merged_test.go`: `TestFindTheMerge`, `TestAnAlteredChangeIsNoMerge`, `TestWhatAsks`, `TestLaterCommitsOnTheSameFiles`, `TestFindingAMergeChangesNothing`; `internal/cli/git_version_test.go`: `TestAnOldGitIsRefused`, `TestARunWithPartsNeedsAGitThatFindsTheirMerges`; `internal/engine/tasks_test.go`: `TestAPlanWithPartsIsRefused`
- **Shown by:** `go test ./internal/delivery ./internal/cli ./internal/engine -run 'Merge|Altered|LaterCommits|OldGit|Parts|Undo|Empty|DoesLess'`
- **Proves:** R10, R3 (a plan with parts where the graph asks for none)
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** RC-T008

### What the plan says

```go
// internal/delivery/merged.go
type Merge struct {
	Commit  string   // "" when it was not found
	Altered []string // not found: the commits that may be the merge
	Ask     []string // found, and one of these may be the reviewer's
	Warn    []string // found, and one of these may be a revert
}
func FindMerge(ctx context.Context, gitDir string, base, landed, branch string) (Merge, error)
```

For each commit `C` of `git rev-list --first-parent --reverse <base>..<default branch>`, at most 1,000, the first rule that holds decides:

1. `C` is the landed commit: a fast-forward.
2. The last *n* commits up to `C` have one parent each, *n* being the commits of the part. With `P` before the first of them, the tree of each is that of `git merge-tree --write-tree P <commit of the part>`: a rebase.
3. The tree of `C` is that of `git merge-tree --write-tree C^1 <landed>`: a squash or a merge.

Rules 2 for one commit and 3 also compare `git diff-tree -r --numstat --summary --no-renames` of `C` with that of the delivered change. Without it, the last commit of a rebase whose first commit was altered passes as a squash.

When commits of the part undo each other, the numbers do not tell a squash from a step of a rebase, and what a reviewer changed on the way would pass unseen. So rule 3 takes no `C` with one parent after a commit of the line on a file that several commits of the part have changed, nor when the part has an empty commit. A `C` with two parents counts there only when the landed commit is in its history. The price is one question on a clean squash after other work on such a file. Rule 2 also wants each of the *n* commits to change as many lines as its own commit of the part.

`Altered` has the commits on the part's own files first, then those on files that only its steps changed.

The commands run in a new bare repository in a temporary folder, whose `objects/info/alternates` names the operator's objects. So the trees that git writes, and the operator's settings and attributes, stay out of it. The cases of the first four lines above were tried on 2026-12-26 with git 2.56.1 and 2.39.5, with the same results.

## cross-repo-T012: a person answers at `part-done`

- **Acceptance criteria:**
  - [ ] After the merge and a `git fetch`, `ygg run approve <id> part-done` goes on. Before it, the command prints the missing merge and exits with 3. The ledger has no `gate_approved` then.
  - [ ] A word on `live` is kept with the need, and with the text that was confirmed. Two parts that need different things live from one part, `lib` and `report` from `api`, each ask for their own: the word at the stop of `lib` does not answer `report`. Another text is asked again. `--live` takes the repositories of which the waiting part asks it, and a refusal names them.
  - [ ] A note given with an approval that stays is kept with that attempt, and the output says so. A refused answer records nothing.
  - [ ] With `live`, the merge alone is not enough. `--live api` before the merge is refused. A merge that was found stays recorded while the word on `live` is missing.
  - [ ] The parts are read again through the check of the plan's hash, since a plan that changed after the stop does not block `approve` at the plan gate. A changed plan stops here.
  - [ ] The ledger has the login name. The gate file, the report, the record and the documents do not.
  - [ ] Decisions and answers are refused, with the reason.
  - [ ] An altered squash stays at the gate and prints the command. `--merged api=<commit>` then goes on, once and with no second question. A commit that is not on the line, or not after the base, is refused.
  - [ ] After a rebase with a later commit on a file of the part, the first approval stays at the gate and lists it. `--merged api=<commit>` goes on, and it is not asked again.
  - [ ] When `web` was built on the landed `api`, the gate of an altered `api` names `web`.
  - [ ] The text of a merge that was not found always names `--merged <path>=<commit>`, also when it lists no commit: a new file that went into a renamed folder lists none. When the list is cut, it says how many commits are left out.
  - [ ] A merge that was taken back counts as none, also when it was recorded before, and the word on `live` goes with it. When the work is there again, the run goes on. Once the waiting part has begun, a revert changes nothing for it.
  - [ ] A squash, a merge commit and a fast-forward count. A merge into another branch, one in the local branch alone, and one that was not fetched do not, and the lines say "as last fetched". After the merge the branch of the run may be deleted.
  - [ ] A later change of a file of the part gives a warning at each approval until the waiting part begins, and the run goes on. So it does for a merge that is recorded or named, and for a later part with the same need.
  - [ ] `--merged` with a commit that has nothing of the work: one before the merge, the revert, one after it, and an unrelated one when nothing was merged are refused. When the merge was altered in review, an unrelated one is taken with a warning. One that has only some files of the part is taken with a warning that names the others.
  - [ ] Another `--merged` replaces a wrong one until the waiting part begins, and what was live is asked again.
  - [ ] A file that was renamed after the merge, and an older commit that was reverted, stop the run. `--merged` with the newest commit goes on.
  - [ ] Each word that is taken is said back. The printed command with `--live` names the waiting part, and is refused at the stop of a later part.
  - [ ] A refused answer after a delivery that went through writes the gate file again.
  - [ ] A line says that a `replace` of the merged module is not checked.
  - [ ] A `go.mod` that requires the merged module must name a commit with the work, in the default branch as last fetched. A tag that was not fetched, and a commit without the work, keep the run at the stop with the reason. The merge, a later tag and the landed commit itself go on.
  - [ ] `reject` is refused: nothing can be rejected here, what the run waits for, how the run ends for good with what is delivered kept, and the folder of the work that was not delivered. The two options are refused at every other gate.
  - [ ] **A kill** after the line in the ledger and before the state is written, and after both: the same command ends in the same state. A `delivery.json` or a ledger that says something else about the merge changes nothing.
- **Named test:** `internal/engine/parts_answer_test.go`: `TestAMergeMeetsTheNeed`, `TestLiveNeedsAPerson`, `TestAnAlteredMergeIsNamedOnce`, `TestAKillWhileAnswering`, `TestTheStateIsTheRecordOfMerges`; `TestALaterChangeAfterTheMergeIsAWarning`, `TestARevertedMergeIsNone`, `TestWhereAMergeCounts`, `TestThePinOfAMergedModule`, `TestPartDoneTakesNoDecisions`, `TestALaterCommitAfterARebaseAsksOnce`, `TestALongListOfCommitsIsCut`, `TestANoteStaysWithTheAttempt`, `TestAChangedPlanTakesNoAnswer`, `TestAMergeThatCannotBeLookedFor`, `TestANamedCommitWithoutTheWork`, `TestALaterChangeIsAWarningEachTime`, `TestAWrongMergeIsCorrected`, `TestAMergeInAnotherForm`, `TestLiveIsForThePartThatWaits`, `TestARefusedAnswerWritesTheGateFileAgain`; `internal/engine/parts_reject_test.go`: `TestRejectPartDone`; `internal/delivery/merged_test.go`: `TestNamedMerge`; `internal/runclean/haswork_test.go`: `TestHasWork`, `TestHasWorkOnAnotherLine`, `TestHasWorkOfACommitWithoutIt`; `internal/cli/approve_part_test.go`: `TestApprovePartDone`, `TestRejectPartDone`
- **Shown by:** `go test ./internal/engine ./internal/cli ./internal/delivery ./internal/runclean -run 'Merge|Live|Answer|PartDone|Named|Later|Rebase|LongList|Attempt|Plan|HasWork'`
- **Proves:** R9, R11
- **Layer:** engine/odin. **Guarded:** `internal/engine/gates.go`
- **Size:** M
- **Depends on:** T010, T011

### What the plan says

A merge is recorded with the needed part, for all that need it, and counts while the default branch has the work. The gate looks for it only after a person approved, since other commits on the same files before that say nothing. From then on it can have a second line for the same repository, with `--merged`. The ledger has no line for an approval that stays: `gate_pending` a second time would count as a second wait.

## cross-repo-T013: the next part starts from what was merged

- **Acceptance criteria:**
  - [ ] Every part of a run of several starts from its default branch as last fetched, also the first one, whose pin is behind. Its branch is a child of that commit. A run of one part starts at the pin.
  - [ ] What the part waits for is looked at once more in the step that writes `Start`, so that nothing comes between the look and the start. The pin of the `go.mod` that is checked, and `Start`, come from the same fetched commit.
  - [ ] The start says which commit it takes, of which branch, and that this is "as last fetched": in the output, and in the ledger at the first task of the part.
  - [ ] Two runs at once on the same repositories: the merged work of the one is not taken for that of the other, and a part that starts after the other's merge takes that merge along.
  - [ ] A part whose own repository is not checked out, or whose default branch lacks the pin or was renamed, waits with the command. A repository with only a part of its history (a shallow one) gives a copy that git can read.
  - [ ] A run in the project itself refuses a plan of several parts.
  - [ ] The implementer and each reviewer of `report` get the files of the need at the merged commit, also when `api` has moved on. After the session they are gone, and no commit has them.
  - [ ] A file that is missing, is a link or a folder, or makes the input larger than 4 MiB stops at `part-done` with its path, before a session. `--merged` with a later commit that has it goes on.
  - [ ] Two needs of a part on one repository may name the same file. Their lists are merged, and the file is written once: `writeFolder` refuses a file that is there.
  - [ ] The hash of a website's own `design/` (R21) is taken from the commit that its part starts from, and written with `Start`.
  - [ ] `merged_files` has its provider: until this task a graph that declares it passes the check of the graph and fails at the session.
  - [ ] A step that does not declare `merged_files` gets nothing. A part with no such need gets the word that there is none.
  - [ ] **A kill** at each step of the start (the commit is in the copy, `main` moved, the state is written) ends in the same start, and no work of the part is lost by the second try.
- **Named test:** `internal/engine/parts_start_test.go`: `TestAPartStartsFromTheDefaultBranch`, `TestAPartStartsFromTheDefaultBranchWithTheWorkOfAnotherRun`, `TestAPartStartsFromTheDefaultBranchWithItsDesign`, `TestAPartStartsFromAShallowRepository`, `TestOnePartStartsFromThePin`, `TestMergedFiles`, `TestAPartThatCannotStart`, `TestAStartWhoseDefaultBranchIsGone`, `TestAPartThatCannotStartOnceItsNeedIsGone`, `TestAKillWhileAPartStarts`, `TestAPartStartsFromTheCommitWhosePinWasChecked`, `TestAStartLosesNothing`, `TestTheFirstPartOfARealRunStarts`
- **Shown by:** `go test ./internal/engine -run 'StartsFrom|MergedFiles|CannotStart|PartStarts|StartLoses|RealRunStarts'`
- **Proves:** R12, R13
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T010, T012. T010 lands first: without its stop the end of a run would deliver a part that is held back

### What the plan says

Odin's git fetches the commit from the operator's git folder into the copy, by path. `Start` is written last, and a start is made again as long as it is empty. `Reads` is written with it: the commit at which the part reads the files of each need. They are read there in the operator's repository for each session, and written with `writeFolder`, as `api_contract` is. The pointer in the copy follows at the first landing, as today. The pointer of the first part stays at its landed commit there.

## cross-repo-T016: a run that waits is shown and pushed

- **Acceptance criteria:**
  - [ ] `ygg view status` and the data of the run view have the parts, for a run that builds, one that waits for a merge and one that waits for `live`. The lines of the gate stand there, whole.
  - [ ] The status shows the shortest form of a line first, what to merge and the command, and the rest after it. A person reads it who does not know the plan.
  - [ ] The state of a part and its lines come from one source, and a part always has a line. A part without one fails the check of the view, which hides the whole page.
  - [ ] `ygg run push` on a waiting run pushes what is delivered, and a second call says `already pushed`. The line of `web`, built on the landed `api`, says to merge `api` first there. The lines of the gate name the command. Where it cannot push, it says what to do, and the lines say so.
  - [ ] The status says of `web`, built on the landed `api`, to merge `api` first.
- **Named test:** `internal/cli/parts_status_test.go`: `TestStatusOfParts`; `internal/runview/parts_test.go`: `TestTheViewHasTheParts`; `internal/delivery/push_test.go`: `TestPushOfARunThatWaits`
- **Shown by:** `go test ./internal/cli ./internal/runview ./internal/delivery -run Part`
- **Proves:** R14
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** T012; the push on RC-T015

## cross-repo-T017: the steps know parts, and the graph asks for them

Two pull requests. The second is the switch: from then on a run can have several parts. It waits for all that a person needs at a wait: T013, T016, the first pull request, the smoke (T020), the documents (T021), and T022. A run that waits days for a merge is what this change is for, so an update of `ygg` or of a library must not strand it.

- **Acceptance criteria:**
  - [ ] Jormungandr: the prompts say what R15 asks. The example of a plan in the prompt passes `schema.CheckParts`. The implementer and its three reviewers declare `merged_files`.
  - [ ] Voluspa: the node `ready` of `graphs/change` has `parts: true`, and no other graph has it. The pull request says which other graphs get a new fingerprint from the shared steps.
- **Named test:** in Jormungandr `parts_prompt_test.go`: `TestThePlanPromptTeachesParts`, `TestTheLoopReadsMergedFiles`; in Voluspa `change_graph_test.go`: `TestOnlyChangeAsksForParts`
- **Shown by:** `go test ./...` in each
- **Proves:** R15, R3 (the graph)
- **Layer:** engine/jormungandr, then libraries/voluspa. **Guarded:** `graphs/change/graph.yaml`
- **Size:** M
- **Depends on:** T002, T003; the second on the first, T001, T013, T016, T020, T021, T022

## cross-repo-T022: a waiting run keeps what it started with

Every run keeps, in `<run>/kept/`, the realms, the skills that its graph names and a graph that was given as a plain folder. A library graph is kept already, in `<run>/process/`. The copies are made at the start, and the run reads them from its first session on. It never reads the source again but to compare.

- **Acceptance criteria:**
  - [ ] A run that waits goes on after the graph's library, a realm or a skill changed, with what it started with. The person changes nothing for it.
  - [ ] `approve`, `retry` and `resume` say which realm, skill or plain graph the run goes on with although it moved on, and that a new run takes the new one. So does `ygg view status` while the run waits.
  - [ ] **What guards is compared with what a new run would take now.** That is the realm store, the graphs folder and the libraries that the config names now, and the pins of the project now. When the config names a realm or a plain graph no more, the folder that the run took it from is compared, and the run says so. So it does for a run of an older `ygg`, which did not record whether its graph was named.
  - [ ] **What guards is never kept old.** What may differ from a new run is a closed list, the same for a realm, a plain graph and a library graph. Everything else stops the run, a field or a file that nobody thought of too, and the run says what changed. A source that cannot be read stops it as well. These may differ, and the run says that it goes on with its own:
    - versions;
    - words for an agent: prompts and skills, and nothing else;
    - the limits of turns, tokens and time;
    - fewer hosts than a new run would open;
    - a stage or an approval point that a new run would no longer have.
  - [ ] **So a run goes on with the prompts and skills that it began with, those of a reviewer too.** A reviewer's prompt that became stricter reaches only new runs. A person who wants it for the work that waits starts a new run.
  - [ ] **A realm's own files that no run reads may differ, and the run says nothing**: those at the top of the realm, in `docs/` and in `.github/`. A test shows that all that a run takes from a realm is the same with them, with other bytes in them and without them. It is none of them, and stops the run: `pack.yaml`; `.gitattributes`, by which git writes the files that an image is made from; a file or folder that `pack.yaml` or the graph names, the name of a check too; one beside something that a run reads, whatever the folder of an image or a template is called; one that such a file leads to, as a `COPY`, an `include` or an `extends` does; and any other folder. A symlink stops the run too. A check that passed before the realm's `README.md` changed still counts when the task lands.
  - [ ] These files stay in the realm's hash. A run that has no copy still stops at any changed byte. In the metrics such a run and a new one count as two setups.
  - [ ] Guardrails, the hierarchy, the config with its caps and gates, and `ygg`'s own rules are read as they are today.
  - [ ] The files that a stage writes from a realm are templates: those of a leaf, the runtime realm's `templates/starter/`, and the folder of `product.start`. Every file of them counts, prose too, since a check can look for it. `settings` and `services.*.local` of a realm count as a template does, since they reach the project's `compose.yaml`, and nothing else in a run reads them. They are not compared when it is sure that the run writes none any more: its graph has no `init` stage, it is past the first stage, and every leaf is there.
  - [ ] **The project's pins are compared too**, for a run in a copy: `umbrella.yaml` as it was at the start, with that of the last commit of the run's branch now. Another realm for a leaf, another graph pack or another library stops the run. A run that was started with `--from <commit>` has no branch, so its pins cannot move. A version, one more repository, and a pin that the run has too do not stop it. A repository that came after the start is compared once the run and the branch both have it. What the run itself landed and a person merged never stops it, at whichever part. When the branch is gone, `HEAD` is read, and the refusal says so.
  - [ ] A run that nobody updated never stops: changes in a library that are not committed, touched files, relative paths, a project below the top of its repository, `--from`.
  - [ ] A realm with changes that are not committed gets one line: it has them, and a new run refuses it.
  - [ ] `ygg view status` of a run that is done and gave up a task says when `ygg run retry` would be refused, and why.
  - [ ] Between two parts, a run that a changed guard stops says so before what the next part waits for, whose commands would be refused. A refused `resume` there writes nothing to `run.json`.
  - [ ] `ygg run report --redact` says that a run is stuck, without the reason, and cuts the folders of the config, the realms, the graphs and the libraries out of all that it prints.
  - [ ] Else a run that is done, or that is opened only to be read, compares nothing. No refusal of it says "until the run is done".
  - [ ] A library graph is made again as a new run would take it. A stage that is new, changed or in another place stops the run, and so does a library that a new run would not take, or that is not there.
  - [ ] Each refusal gives the way out: a command that puts back the version that the run began with, and then the answer to the stop again; or a new run. For a realm that is a git repository, such as a submodule, the command is `git -C <realm> checkout --detach <commit>`. For a realm that is a folder in a repository it is `git -C <realm> restore --source <commit> -- .`, so the rest of the repository stays. With changes that are not committed there is no command, since it would take them away. For a plain folder, it sets the newer folder aside as `<realm>.after-<run>` and copies the one that the run kept. When the run is done, the person puts the newer version back: `git -C <realm> checkout -`, `git -C <realm> restore .`, or the folder that was set aside. For a library that the project pins, it is `ygg library pin`. A run that is done and is graded is not told to start a new one.
  - [ ] When the pin in `umbrella.yaml` moved too, the run says which version it keeps, which one the project pins now, and the way out.
  - [ ] What a run keeps is checked at each open, by the hashes that `run.json` has. A changed file, a link and an extra file are refused.
  - [ ] No session can reach `kept/`. It has the mode of the run's folder.
  - [ ] Nothing of `kept/` goes out: it is in no export, report, page, delivery or fixture. It can hold skills of the operator's private folder.
  - [ ] `ygg run rm` removes it with the run, and does not call it work of a person.
  - [ ] A copy that a kill cut off is made again when the source still matches the recorded hash, and is refused otherwise.
  - [ ] A run from before this task: its first `approve`, `retry` or `resume` makes the copies, only when everything matches. Else it is refused as today, with what to put back.
- **Named test:** `internal/run/kept_test.go`: `TestARunGoesOnWithWhatItKept`, `TestWhatGuardsIsNeverKeptOld`, `TestAChangedCopyIsRefused`, `TestARunFromBeforeKeepsWhenAllMatches`, `TestARealmThatJoinsIsKept`, `TestTheCopiesHaveTheModeOfTheRunsFolder`, `TestARealmIsPutBackWithThePrintedCommand`; `internal/run/newrun_test.go`: `TestTheStagesOfALibraryGraph`, `TestALibraryIsPutBackWithThePrintedCommand`, `TestALibraryThatIsNotTheOne`, `TestARealmIsComparedWhereTheConfigNamesItNow`, `TestAPinThatMovedToo`; `internal/run/keptguards_test.go`: `TestOnlyWhatIsListedMayDiffer`, `TestWhatIsNewOrGone`, `TestWhichFilesMayDiffer`, `TestTheTemplatesOfARunThatWritesNone`, `TestWhatTheProjectPinsNow`, `TestARunThatNobodyUpdatedGoesOn`, `TestNothingIsComparedForARunWithNoStageLeft`, `TestARealmInARepositoryIsPutBackAlone`, `TestAGraphWhoseNameIsNotRecorded`, `TestARepositoryThatCameAfterTheStart`, `TestAPinThatTheRunAloneMoved`, `TestWhyARetryIsRefused`; `internal/run/unread_test.go`: `TestARunSaysNothingOfWhatNoRunReads`, `TestWhatNoRunReadsBesideSomethingElse`, `TestWhatARunUsesOfAPack`, `TestWhereAFileLeads`, `TestTheAttributesOfARealmInGit`; `internal/engine/parts_start_test.go`: `TestARunGoesOnAfterItsOwnMerges`; `internal/engine/unread_test.go`: `TestARunTakesNothingFromARealmsOwnFiles`, `TestACheckCountsAfterTheRealmsOwnFilesChanged`; `internal/cli/kept_test.go`: `TestARunThatWaitsSaysWhatItKept`, `TestARunInACopyReadsThePinsWhereANewOneWouldStart`, `TestTheStatusSaysThatARetryIsRefused`, `TestTheEvidenceCutsTheFoldersOfTheRealms`, `TestRunRmTakesTheCopiesAlong`; `internal/cli/sandbox_test.go`: `TestSandboxBuildGivesTheEngineNothingOfTheRealmBesideItsBuildFolder`; `internal/engine/sandbox_test.go`: `TestNoSandboxReachesWhatTheRunKept`; `internal/fixture/capture_test.go`: `TestCaptureLeavesOutWhatTheRunKept`; `internal/realm/realm_test.go`: `TestCopyIsTheFilesThatTheHashReads`
- **Shown by:** `go test ./internal/run ./internal/engine ./internal/cli ./internal/fixture ./internal/realm`
- **Proves:** R8 (a run can wait for days)
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T013, T016

The order of what is left in this step: T013, T016, T022, T020 with T021, the second pull request of T017, T023.

## cross-repo-T020: the smoke

- **Acceptance criteria:**
  - [ ] `ygg-smoke-change.sh --parts` makes a company with bare remotes and the direct leaves `repos/api`, `repos/web`, which `consumes` it, and `tools/report`, a Go tool that reads the API and needs its merge. It merges as a person would, and pastes the commands that the gate prints.
  - [ ] It runs once with a squash, once with a change made in review, and once with `live`. It prints PASS for each success criterion of step 1.
  - [ ] Two runs at once on the same repositories, with scripted agents: the merge of the one does not end the wait of the other, and the part that starts last has the work of both.
  - [ ] Until the switch, the smoke runs a library of its own whose graph has `parts: true`.
  - [ ] At each wait `podman ps` has no container of the run. No container mounted a folder of the checkout.
  - [ ] `--parts --nested` makes the company of the proposal's example. Until T006 it passes when the run is refused; T006 has it expect the whole run.
- **Named test:** `scripts/tests/ygg-smoke-change.test.sh`: "parts" and "parts, nested"
- **Shown by:** `scripts/ygg-smoke-change.sh --parts`, ending in `smoke-change: PASS`
- **Proves:** R16
- **Layer:** the yggdrasil umbrella
- **Size:** M
- **Depends on:** T016, the first pull request of T017, T022, T024, T025, RC-T021

## cross-repo-T021: the documents

- **Acceptance criteria:**
  - [ ] A how-to says how a company's folder is set up, with a whole `umbrella.yaml` to copy; what a person does at each wait; and each row of the proposal's table of what is done by hand.
  - [ ] A person can read it who does not know this plan. It says the limit of T022: a run keeps its realms, skills and graph, but not `ygg` itself. A newer `ygg` goes on with its own code, and when it cannot read the run any more, the run is finished with the `ygg` from before the update, or a new one is started. It also says that a change of a realm's image, checks or templates, or a new approval point in the graph's library, stops a waiting run, and what the person does then. And it says that prompts and skills, those of a reviewer too, stay as they were when the run began, also when they carry a security rule.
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
- **Depends on:** T021, the switch (T017), and the founder's word on q5

## Step 2: products with repositories of their own

## cross-repo-T004: the copy holds the projects below

- **Acceptance criteria:**
  - [ ] The copy of the example has the shop, its two leaves and the site, each at its pin, on `main` and clean. The operator's repositories are the same bytes, and no path of the operator stands in a git folder of the copy.
  - [ ] `copy.json` lists every repository with its kind and its umbrella. A direct leaf has neither field, so a copy of one level has the note that it had. `tree.Resolve` finds each, with `<umbrella>/.git/modules/<name>` for a leaf.
  - [ ] A `.git` folder in place of a leaf's `.git` file is not taken for its git folder, in the copy or in the checkout.
  - [ ] The hostile names of RC-T008, one level down, are refused before a folder is made. So is an umbrella that is not checked out, with the command.
  - [ ] A file or a link in place of the `.git` of an umbrella in the copy, or of a folder on the way to it, is an error. Nothing that a copy lacks is fetched, a leaf neither.
  - [ ] A folder is a copy only in `runs/<run>`, with the run and the name that its `copy.json` gives.
  - [ ] What a person did in a repository below keeps the copy, and a copy of the example that a kill cut off at any git command may be deleted.
  - [ ] `ygg run` still refuses the example, now before it makes a copy. T006 lifts that.
- **Named test:** `internal/runcopy/nested_test.go`: `TestMakeNested`, `TestMakeNestedRefusesAHostileName`, `TestNotesOfANestedProject`, `TestWorkInANestedCopy`; `internal/runcopy/killed_test.go`: `TestAKilledNestedCopyMayBeDeleted`; `internal/tree/copy_test.go`: `TestTheGitFolderOfANestedUmbrella`; `internal/cli/run_nested_test.go`: `TestANestedRunIsStillRefused`
- **Shown by:** `go test ./internal/runcopy ./internal/tree ./internal/cli -run Nested`
- **Proves:** R17
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** T001, RC-T008, RC-T014, RC-T024

### What the plan says

`runcopy.Spec.Nested` asks for such a copy, and only the tests set it. T006 has `ygg run` do so, and the field goes. The delivery, `ygg run rm` and the pin of a part still look for each repository in the project's own git folder: T006 has them ask `Copy.GitDirIn`.

## cross-repo-T005: a leaf is judged by its own umbrella

Two pull requests: `internal/run`, then `internal/engine`.

- **Acceptance criteria:**
  - [ ] The realm, the consumers, the services and the runtime realm of `products/shop/repos/web` are those of the shop. Those of `products/site` are the company's.
  - [ ] The planner gets the whole tree. A plan may name `products/shop/repos/api`, and not `repos/api`, which the company does not have.
  - [ ] The shop's web repository gets the contract of the shop's API as landed. The site gets none, and is standalone.
  - [ ] One realm at two versions is refused before a session, with both umbrellas and both versions.
  - [ ] The test searches the code: outside one helper, and the code that makes a new project, nothing reads the project's `Children`.
  - [ ] A part of the shop needs a part of the company, and in another plan a part of the company needs one of the shop. Each waits for the merge, or until it is live where the plan says so. Neither counts as `consumes`.
  - [ ] A run without a copy refuses a project that lists another project, as `ygg run` does: `--disposable-clone` and `ygg bridge`. T006 lifts that.
  - [ ] A run is refused when a listed project is not checked out, with the command that checks it out, and when two entries of the tree are one repository, with both paths and no address.
  - [ ] What a run began with is compared with what a new run would take below every listed project, also one that came after the start.
  - [ ] The indexes of a public umbrella add no name of anything private. They say how many repositories they leave out. A contract that one of these may read goes to a person at the `pointer-contract` gate, unless the approved spec holds the change.
  - [ ] A contract that the index lacks is found by its name in the leaf, whoever can read the leaf now or could then, also in a leaf that was listed later.
  - [ ] The plan gate says which files of a private repository the session of a public one reads, its contract too.
  - [ ] In a public project the gates say which documents of the run name a private repository. The status, the report and the ledger say it of a run that nobody watched. A name that the project's own files show already gets one short line. Nothing is refused, and a project with nothing private sees none of it.
  - [ ] The gate says what a rejection can still do. A document that is committed in the run's copy is in no public repository before the person pushes, but a rejection adds a commit, and the push takes the earlier one along.
  - [ ] `ygg project guardrails` warns of a pattern for a path inside a listed repository: it guards nothing there.
  - [ ] A session in a leaf of the shop reaches its provider through the run's gateway, as one in a leaf of the company does. The check before the start asks the services of each umbrella by itself: none may have the gateway's name, and one name with two configurations in two umbrellas is no conflict.
- **Named test:** `internal/run/umbrella_of_test.go`: `TestALeafHasItsOwnUmbrella`, `TestTwoVersionsOfARealm`, `TestNobodyReadsTheProjectsChildren`; `internal/engine/nested_test.go`: `TestLayersOfATree`, `TestTheContractOfASibling`, `TestANeedAcrossUmbrellas`
- **Shown by:** `go test ./internal/run ./internal/engine -run 'Umbrella|Realm|Children|Layers|Sibling|Across'`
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

Since then, the parts of a plan read it too. The second pull request changes:

- `internal/engine/parts.go`, `parts_start.go`, `parts_wait.go`, `parts_deliver.go` and `parts_answer.go`: which need waits for a merge, and the order of the parts. `consumes` is asked of the umbrella that lists both repositories. The pins that `parts.go` and `parts_wait.go` read from the project's git folder are T006's.
- `internal/engine/ownercheck.go`: which repositories a plan may name, and the list of them in the refusal.
- `internal/engine/stages.go`, `contractinput.go`, `binding.go`, `readyviews.go`, `realmrules.go` and `scenarios.go`: the layers, the contract of a sibling and the rules of a leaf's shape.
- `internal/routing/wiring.go`: the edges between the leaves of the whole tree. A service of a leaf comes from the runtime realm of its own umbrella.
- `internal/cli/runitem.go`: a run from an item counts as private when any repository of the tree is private, and not only a direct one.

## cross-repo-T006: landing in a project below, on an engine

- **Acceptance criteria:**
  - [ ] A task lands in `products/shop/repos/api`. The pointer moved in the shop, and not in the company. The run delivers the leaf's branch.
  - [ ] The snapshot of the acceptance has the shop with its leaves at its top, and nothing of the company. That of the site has the company's direct leaves alone.
  - [ ] The network of that acceptance has the services of the same umbrella and its direct leaves, and no other. A service of one name that the shop and the company configure differently is no conflict.
  - [ ] A check that fails in the shop sends the work back. A guarded path of the shop stops there, and the message names the repository.
  - [ ] The delivery, the check of the copy after it, `ygg run rm` and the pin of a part find a repository of the shop, by `Copy.GitDirIn` in the copy and by the shop's own git folder in the checkout.
  - [ ] The submodule `repos/api` of the company and the one of the shop have one name. Each is delivered, checked, pushed and removed as its own repository.
  - [ ] A leaf of the shop that is not checked out gets its address from the shop's `.gitmodules`, at the commit that the company pinned at the start. A relative one is resolved against the shop's origin.
  - [ ] `ygg run rm` removes the copy when the shop's `main` holds only the run's own pointer moves besides what is elsewhere. It keeps the copy for a pin that a person moved, for a commit with a file in it, when no record of the run names the commit, for an annotated tag on such a move, and, when the ledger has no line of the move, for a commit message that is not the one that ygg writes.
  - [ ] A plan with a task below stops before its first task when the graph has a `pointer-contract` gate or a `generated` list for it. The message has the reason. When the graph has one for every task, the start of the run says so in one line, before the first session.
  - [ ] A nested `.git` is as protected from a sandbox as the project's own.
  - [ ] The refusal of a project that lists another project is gone, and so are `runcopy.Spec.Nested` and `runcopy.InPlace`. If a run without a copy still cannot land there, it keeps a refusal of its own, with the reason.
  - [ ] **On a real engine**, `ygg-smoke-change.sh --parts --nested` passes: the example of the proposal, with the site at `products/site`, from the plan to the last delivery.
- **Named test:** `internal/engine/land_nested_test.go`: `TestLandInAProjectBelow`, `TestAcceptanceOfOneProduct`, `TestWhatNoTaskOfAProjectBelowCanHave`; `internal/run/snapshot_nested_test.go`: `TestSnapshotOfAnUmbrella`; `internal/delivery/nested_test.go`: `TestDeliverFromAProjectBelow`, `TestOneNameInTwoUmbrellas`; `internal/runcopy/nested_test.go`: `TestTheAddressOfALeafOfAProjectBelow`; `internal/runclean/nested_test.go`: `TestThePointerMovesOfARunInAProjectBelow`
- **Shown by:** `go test ./internal/engine ./internal/run ./internal/runcopy ./internal/delivery ./internal/runclean -run 'ProjectBelow|OneProduct|SnapshotOfAnUmbrella|TwoUmbrellas'`, then the smoke
- **Proves:** R19, and the last part of R17
- **Layer:** engine/odin. **Guarded:** `internal/engine/land.go`
- **Size:** L, in two pull requests
- **Depends on:** T005, T020, the switch (T017)

### What the plan says

**What the snapshot narrows.** `snapshotSources` makes one list for each use of a snapshot: the project, then every leaf of its tree. The list gets the umbrella as an argument. Only the first use here is narrowed:

| Use | Holds |
| --- | --- |
| The acceptance check at a pointer move (`MoveRunner`) | the umbrella that lists the leaf, at the top, and its direct leaves. The moved leaf is at its landed commit, the others at the umbrella's pins. The umbrella itself is at its `HEAD` in the copy |
| The scenarios check in a loop (`SnapshotRunner`) | the whole tree, as today, with those files too |
| The input of a session that gets the project (`ExportProject`) | the whole tree (R18), with the files of each umbrella below, which today's list leaves out |
| The grade and its release (`ExportApp`, and the build of the release) | the whole tree, in the same way |

For the site at `products/site` that means the company's own files, the site and any other direct leaf. A project that the company lists is an empty folder there, as an unlisted submodule is today.

What goes with the narrower snapshot:

- **Paths.** In it a leaf stands at its path from its umbrella. So `YGG_WEB_DIR` is `repos/web` for `products/shop/repos/web`, and `YGG_API_DIR` follows. The gate, the ledger and the messages keep the path from the project.
- **Which checks run.** `MoveRuns` takes the realms and the websites of that umbrella alone. An umbrella in which no realm has the check is a failure, as for the project today. The tasks node says so for each repository of the plan, before the first task (`CheckMove`). In a project that lists another project, a repository that a run makes is asked the same (`CheckNewLeaves`).
- **The network.** The sandbox of a move takes the services and the registries of the same leaves. For the scenarios and the release it keeps those of the whole tree. So two umbrellas that configure one service differently never meet in an acceptance.
- **What cannot run there.** The scenarios stand in the project's documents, which the snapshot of a shop does not have. A node that asks for them at a move below is refused, with the reason. `voluspa/change` asks for `accept` alone.

**The pointer.** `runPointer` already moves it in the leaf's own umbrella, one level, under that umbrella's lock and its `guardrails.yaml`. What stops it today is the refusal in `runAcceptance` of an umbrella other than the project. The other thing is `generated`: `shipRouting` makes the indexes in the project alone, so a move below that lists them fails on a missing file, or commits an old one. `voluspa/change` lists none. The graphs of the `software` family do, and there a task below is refused before the first one starts, with the reason.

**At the start.** The refusal comes after a paid plan. So a run says at its start, in one line, that its graph takes no task in a project below, and why (`NoTaskBelow`): for generated indexes, a `pointer-contract` gate, the scenarios at a move, or an acceptance check that no realm there has.

**The contract gate.** `contractJudgement` reads the index of the leaf's own umbrella alone. When the shop has an index of its own, a consumer in the company that reads a contract of the shop is not seen, and the gate would let the move pass. So the same check before the first task refuses a `pointer-contract` gate for a task below, with the reason. `voluspa/change` has no such gate. A gate outside the tasks refuses such a leaf where it runs. The full rule is for later: judge the move by the index of each umbrella above the leaf, and take the strictest answer.

**The delivery.** It puts the start pins back in the project's branch, so a moved pointer is not delivered, and the person moves it after the merge. The shop's pointer is the same: its commit stays in the copy, and the shop gets no entry in `delivery.json`. Today the delivery goes through every repository of the copy, so it would give the shop one. A person sees the shop's leaf alone, by its path from the project.

**The address of a leaf that is not checked out.** `LeafAddress`, which a push uses, reads the `.gitmodules` of the project at its start commit, and resolves a relative address against the project's origin. For a leaf of the shop it reads the shop's `.gitmodules` at the commit that the company pinned at the start, in the operator's repository of the shop, and resolves against the origin of that one. `SubmoduleAddress`, which `delivery.json` uses, asks the shop's copy in the same way. So both give one address.

**One name in two umbrellas.** A submodule's name is unique in its own umbrella only, and `repos/api` can stand in the company and in the shop. The delivery, the check of the copy, the push and `ygg run rm` go by the name in the company's git folder today, and would take one repository for the other. Each of them goes by the path from the project instead, through `Copy.GitDirIn`.

**The push.** It refuses when a run in place had a session with no sandbox. It asks that of the project and of each project below, whose git folders it now trusts too.

**`ygg run rm`.** It keeps a copy that holds a commit which is nowhere else, and the shop's moved pointer is such a commit. Without a rule for it no copy of such a run could be removed without `--discard-unpushed`. A commit in the shop's `main` is the run's own when all of this is so:

1. It has one parent.
2. Its raw diff to that parent has only changes from `160000` to `160000`, each at the path of a leaf that the run has in that umbrella.
3. The run's records name it: a `pointer_moved` event has the commit, or it is one move to the commit that `run.json` has as landed for the leaf, with the message that `ygg` writes.

Each commit is judged by itself, never the final tree: a file that one commit adds and the next one removes is work too. An annotated tag on a move keeps the copy. A commit that does not match counts as work, and the copy is kept. The same goes when a record cannot be read. The tests have a pin that a person moved, a pin with a file beside it, a file that came and went, a merge, and a lost line of the ledger, with the landed commit in `run.json` and without it.

**What reads the project's direct children only, and stays so.**

| Where | Why that is right |
| --- | --- |
| `internal/starter/starter.go`, `Product.Model` | the starter files are those of one product, for its own root. The shop's come from `ygg project init` in the shop |
| `internal/engine/init.go`, the check of the leaves file and `initLeaf` | a run makes repositories in the project alone. A path inside a project that is listed is refused there already, since no child lies inside another |
| `internal/cli/deps.go`, `depsProduct` | a bump names one product with `--canary` or `--rollout`, and a path in it. For a leaf of the shop a person names the shop |

The files:

| File | What changes |
| --- | --- |
| `internal/run/sandbox.go`, `project.go`, `grade.go`, `release.go` | the umbrella as an argument of the list, and the files of the umbrellas below for the whole tree |
| `internal/run/prepare.go`, `umbrella.go` | `MoveRuns` and `CheckMove`, in place of `AcceptanceRuns` and `WebsiteRunner`; `CheckAcceptance` for one umbrella |
| `internal/snapshot/snapshot.go` | `Umbrella` in `Source`: the repository is no leaf, so `project.go` and `release.go` can tell the leaves of a snapshot from its umbrellas |
| `internal/engine/land.go` (**guarded**, a commit of its own) | `runAcceptance` with that umbrella; its refusal goes; the message of a guarded path names the repository |
| `internal/engine/stages.go`, `routing.go` | the check before the first task; the refusal of `generated` and of a `pointer-contract` gate below |
| `internal/engine/parts.go`, `parts_wait.go`, `parts_start.go` | the pin of a part, from its umbrella in the copy. Each printed `git submodule update` names the umbrella with `-C` |
| `internal/runcopy/pin.go`, `make.go`, `source.go` | `PinOf` through the umbrella; `Spec.Nested`, `InPlace` and the refusal go |
| `internal/runcopy/address.go`, `export.go` | `LeafAddress` and `SubmoduleAddress` through the umbrella |
| `internal/delivery/delivery.go`, `part.go`, `push.go` | `Copy.GitDirIn` for a source, and no entry for a project below. `umbrella.go` has nothing to change: a run makes repositories in the project alone |
| `internal/runclean/only.go` | each repository of the copy by `Copy.GitDirIn`, the folder `modules` of each umbrella, and the run's own pointer moves |
| `internal/cli/cli.go`, `begin_copy.go`, `internal/cli/run_nested_test.go` | the run of the example starts. A run without a copy keeps a refusal, since it delivers nothing |
| `docs/architecture.md`, `README.md` | the same words |

`internal/pointer`, `internal/merge` and `init.go` do not change. A nested `.git` needs a test and no code: the mounts of a sandbox come from the leaf's own parent.

In the yggdrasil umbrella `ygg-smoke-change.sh --parts --nested` passes until T006 when the run is refused. Then it is the case of a squash in that company, with a shop, a script and a brief of its own, and expects the whole run. It goes up when the umbrella pins the second pull request.

The table was made from reading, on 2026-12-27, and put right after the build. The run on a real engine passed on 2026-12-27: `smoke-change: PASS; cases nested, 22 checks`, with Odin `57532e3`, which adds only tests to its main `14b588a`. About 40 files change, so it is no longer an M, and goes up as two pull requests. The first has the copy, the pins, the addresses, the delivery and `ygg run rm`, with the refusal still there. The second has the snapshot, the landing, the check before the first task and the smoke, and takes the refusal away.

## Later

These keep their numbers. The proposal's [table](proposal.md#later-and-what-a-person-does-meanwhile) says what a person does meanwhile. In no order yet: T007 (what is said before a run from a company starts), T014 (pins), T015 (pointers), T018 and T019 (the company's scripts), dropping a part, and `--only`.

## Size

An estimate from reading, with tests, and nothing measured.

| Step | Tasks | Pull requests | Lines |
| --- | --- | --- | --- |
| 1 | T001, T024, T025, T002, T003, T008 to T013, T016, T017, T022, T020, T021, T023 | 21 | 6,900 |
| 2 | T004, T005, T006 | 5 | 2,400 |
| **Together** | 20 | 26 | about 9,300, two thirds of it tests |
