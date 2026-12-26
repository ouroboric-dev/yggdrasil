---
title: "A run works in its own copy, and one repository is a whole project tasks"
status: accepted
date: 2026-12-25
related: ["delta.md", "proposal.md", "proof-copy.md"]
---

**Goal:** a run starts from a project's folder, works in its own copy, and ends in a branch. This is step 1 of the
accepted proposal.

**Approach:** first two proofs by hand. The scripts then say that they work in place, Odin learns to find, show,
deliver and remove copies while nothing makes one, and one task switches `ygg run` over. The scripts move next, and the
flag goes last.

**Spec:** [the proposal](proposal.md), [the delta](delta.md) (R1 to R32), and the
[project shapes design](../../../1-product/design/2026-12-23-project-shapes-design.md) §5.1 to §5.6.

**How it is built:** outside the factory, one pull request for each task, or two where its size says so, in the order of
this file. T001 and T002 are done, and T003 to T014, T024 and T026 are merged. T024 and T026 have later
numbers and stand where they are built; T025 was dropped. Each task but the proofs and the documents writes its named
test first and sees it fail on the parent commit. The commands of a leaf are `go test ./...` and `go vet ./...`, and **Shown by** names the
shorter one. A script's test is the file named in its task.

**Step 2 is a later change.** One repository as a whole project is the change `single-repository`. Its delta and tasks
are written up from a first draft, which the author keeps, once T023 is merged and the result of T002 is known. No task
here waits for T002. Steps 3 and 4 of the proposal now come before step 2 (roadmap, 2026-12-25).

## Constraints of every task

- No test uses a real engine, a real credential, a real host or the network. A remote is a bare repository in the
  test's folder. The smokes use a real engine with scripted agents, and cost nothing.
- A test sets `YGG_HOME` and `HOME` to folders of its own, so that no copy, index or journal of the operator is touched.
- Every host git command of `ygg` goes through `internal/git`. Only the push of T015 uses the operator's settings.
- A hostile fixture is made of settings and programs that do one thing: create a marker file in the test's own folder.
- No guarded file changes unless its task says **Guarded**. Such a pull request says it in its first line.
- Every top-level test in Odin's `internal/cli`, `internal/run` and `internal/engine` starts with `t.Parallel()`
  or carries `// serial: <why>`; a test that uses `t.Setenv` is serial.
- A behaviour change carries its lines of the leaf's architecture page and of the usage text in the same pull request.
- An Odin task that needs a new Gungnir moves the version in Odin's `go.mod` in the same pull request.
- Never try something out on the company's own umbrella, or on the work folder of a run that goes on.

## Review focus

Inputs that the delta implies and that are most likely to bite. Each has its test in the task named.

1. A `.git` file in the run's copy that points at a planted git folder, while a push has credentials (T003, T015).
2. A pin that only a remote-tracking ref holds, as is usual in a submodule (T008).
3. An operator's repository that borrows objects, or is a linked worktree (T008).
4. An umbrella whose run mixed documents, pins and pointer moves: no pointer of an older repository is delivered (T012).
5. A delivered branch that someone moved, also back to an older commit, then a retry that lands more (T012).
6. A run that is done, with the work of a task that was given up only in the copy: `ygg run rm` refuses (T013).
7. A thawed copy of an experiment, whose `copy.json` names the operator's project: it must never deliver (T009, T012).
8. A project with no `origin`, whose tracker entry is matched by its folder (T011).
9. A kill between any two steps of a delivery, then `ygg run resume` (T012, T026).
10. A report that is committed, then a retry that lands more (T016).
11. A run in which no leaf is checked out, pushed by the bot: `ygg run rm` lets it go (T013, T017).
12. A submodule named `../../x`, and a folder of the operator named `a%20b` (T008).
13. A `%` in the project's address, in the work folder or in the operator's own folder (T008, T014, T024, T021).
14. A path of the operator in the git config or the logs of a copy, which a sandbox can read (T008).
15. An `origin` with a token as its user part, or one that the form of `delivery.json` refuses (T008, T012, T015, T017).
16. A `factory.yaml` in the project that is not what git has at `HEAD`, or that is committed on a run's branch alone,
    when `ygg run` starts beside it (T007, T022). One that changes while a run waits (T007).

## The proofs

## run-copy-T001: prove the copy by hand

- **Acceptance criteria:**
  - [x] A made-up company umbrella holds a project as a submodule, and the project holds one Go leaf of
        `nidavellir-go`. The project's copy is made by hand from the local repositories as R7 to R10 say.
  - [x] `voluspa/change` with the scripted agents of `odin/testdata/smoke-change` runs in the copy on a real engine, and
        its task lands. `podman inspect` of each container shows no mount from the made-up checkout.
  - [x] The landed commit is fetched into the made-up operator's leaf as `ygg/<run-id>`, and the umbrella's branch is
        made as R14 says. `git status --porcelain=v1 --branch` of the project is the same before and after, with an
        uncommitted file on another branch. `git diff --name-only` of the umbrella's branch lists no old pointer.
  - [x] The time and the disk of a copy are measured for Yggdrasil and for a repository of at least 3 GB, the median of
        three, with git's transport (`--no-local`), and with a warm and a cold file cache.
  - [x] One of the made-up folders has a space and a `%` in its name.
  - [x] It says which files outside git the run missed, if any.
- **What stops the work:** the sandbox refuses the copy, or the copy of the large repository takes more than five
  minutes or more than twice the size of the operator's checkout, its files included. The founder then decides again on
  q3 or on a limit.
- **Named test:** none; no code is kept. Its proof is a page `proof-copy.md` in this folder, with the date, the versions
  and every command.
- **Shown by:** the page.
- **Proves:** the ground of R7 to R14
- **Layer:** the yggdrasil umbrella
- **Size:** M
- **Depends on:** nothing
- **State:** done on 2026-12-25: [proof-copy.md](proof-copy.md). A copy of 3.2 GB of git data, all of it in the last
  commit, took 14 seconds and 6.4 GB: as much as the checkout with its files (6.4 GB), and twice its git data. One limit
  was met: the sandbox refused a copy in a folder with a `%`. R6 and R7 now rule that out, by a decision that the
  founder takes with the approval of the pull request of the page.

### What the plan says

The kit is in `odin/testdata/smoke-change`. Until T024 the copy needs `root: true` in its `umbrella.yaml`: write it as a
local commit, as `ygg-backlog-run.sh` does today, and say so. The commands that gave the right result in a trial without
an engine (git 2.56.1) are below. They need `protocol.file.allow=always`, else git refuses the submodule. Odin's git
passes it with every command already, as an argument, so nothing is widened and no config of the copy holds it.

```sh
git clone -q --no-local --no-checkout "$common_git_dir" "$copy"
git -C "$copy" fetch -q "$common_git_dir" "$start"     # a commit that no branch holds
git -C "$copy" checkout -q -B main "$start"
git -C "$copy" config "submodule.$name.url" "file://$(encode "$leaf_git_dir")"  # percent-encoded: git decodes it
git -C "$copy" -c protocol.file.allow=always submodule update -q --init -- "$path"   # file://: no hard link
```

## run-copy-T002: prove the layout of the single repository

- **Acceptance criteria:**
  - [x] A Go repository's working tree is at `<copy>/hello`, its git folder at `<copy>/.git/modules/hello`, and records
        at `<copy>/.factory`. Gungnir's `SandboxSpec.Validate`, unchanged, accepts `Parent: <copy>`, and the sandbox
        starts, for an implementer and for a reviewer. The mounts are listed: the working tree and the git folder alone,
        the second read-only.
  - [x] A table lists every host git command that a run of `voluspa/change` and of `voluspa/software` starts in a
        project's folder, with file, function and whether it finds the git folder by the working tree. It is made from
        the code and from a run on an umbrella with a `git` on `PATH` that logs its arguments, and the two agree.
  - [x] The table says for each node that makes a commit of Odin's own whether the run's branch can hold work that has
        not landed at that time. The later change puts documents and code on one branch, and rests on "never, or the
        node may fail".
  - [x] It says whether the documents that `voluspa/change` publishes pass the check `docs` of `nidavellir-go`, which
        now reads them as files of the leaf.
- **What stops the work:** nothing in this change. When the sandbox refuses the layout, or a graph of Voluspa publishes
  while unlanded work is on the branch in its normal course, the design of the later change is settled again before its
  delta is written. A failed `docs` check is a question for that delta: the document's form, or the check.
- **Named test:** none; its proof is a page `proof-single.md` in this folder, with the two tables.
- **Shown by:** the page.
- **Proves:** the ground of the later change `single-repository`; no requirement here
- **Layer:** the yggdrasil umbrella
- **Size:** M
- **Depends on:** nothing
- **State:** done on 2026-12-25; its page `proof-single.md` is yggdrasil#541, which is open. The sandbox takes the
  layout. In `change` and `software` the branch never holds unlanded work when Odin commits. In `software-scenarios` it
  can, after a person's ruling on a disputed contract. The documents of the scripted run pass the check `docs`, and
  ordinary Go code in a plan's text fails it. The last two are for the delta of the later change.

### What the plan says

The commands known from reading are in `internal/run/run.go` (`commitUmbrella`), `internal/engine/publish.go`,
`init.go`, `contract.go`, `earlierui.go`, `land.go` (`runPointer`), `internal/pointer/pointer.go`,
`internal/remote/local.go`, `internal/guardrail` (`Dir`), `internal/tree/tree.go`, `internal/runindex/chain.go`,
`internal/backlog/config.go`, `internal/starter/write.go` and `internal/cli/report.go`.

## The run's copy and the branch

## run-copy-T003: the company's script pushes from a repository no agent could write

- **Acceptance criteria:**
  - [x] The test puts a `.git` file into the leaf's working tree that points at a planted git folder. The config in it,
        and the one in the leaf's real git folder, name another push address, a credential helper, an SSH command and a
        hooks folder, each of which would create `$T/mark`. After phase 1 the right bare remote holds `LANDED` at
        `backlog/B-001-<run-id>`, the other remote has no ref, and `$T/mark` does not exist.
  - [x] The same holds for phase 2, with the hostile files in two leaves and a hostile config in the clone's umbrella.
        The umbrella's branch holds the documents and the merge commits as pointers, and no leaf was checked out.
  - [x] The call log of the fake `as-bot.sh` holds no `git` command whose folder lies in `$WORK/project`.
  - [x] No repository of a push is left in the work folder, after a success, after a push that the remote refuses, and
        after a signal.
  - [x] An address that is not `https`, `ssh` or a path, or that starts with `-`, is refused before the bot is asked.
  - [x] A program that the lint config of the commit names is not started, in either phase, and `pre-commit` is not
    called.
  - [x] Every case of today passes. The fixture's leaf now has its git folder in `.git/modules`, as a real clone does.
- **Named test:** `scripts/tests/ygg-run-prs.test.sh`: "a hostile .git file: the right remote gets the commit", "a
  hostile config: nothing planted ran", "phase 2 starts no git in the run's clone", "no repository of a push is left",
  "the script does not name pre-commit"
- **Shown by:** `scripts/tests/ygg-run-prs.test.sh`
- **Proves:** R26, its first two paragraphs and the third for today's folders
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** nothing
- **State:** merged on 2026-12-25 as ouroboric#280, a fix of its own in the company umbrella. T017 builds on it.

### What the plan says

As merged, these functions carry the rule. No git command of the script runs in the run's clone:

```sh
# leaf_of PATH: the leaf's git folder .git/modules/<name>, its address in .gitmodules, and its repo name. Refuses a name
# that is not plain, and a link on the way
# take GIT_DIR ID DEST: a new bare repository DEST that has fetched ID from the data of GIT_DIR. Borrowed objects do not
# come along, so a GIT_DIR that borrows is refused
# push_clean DIR COMMIT ADDRESS REPO: the one push, from DIR, a repository that take made
```

Git runs without the operator's settings and with hooks off. The bot's own settings still apply. The operator's settings
count for the author and the signature of phase 2's commit alone. Phase 2 makes the branch in the index of a repository
that `take` made, and checks no file out.

The fix also took the lint step out: the script starts no program that the change holds or names, and CI lints the
change. `--no-lint` is still taken, changes nothing, and says so. The lint inside the run's sandbox is the tracker item
`ou-0mo.13`, and not a task of this plan.

## run-copy-T004: Yggdrasil's scripts say that they work in place

- **Acceptance criteria:**
  - [x] Every `ygg run` that starts a run in a script of `scripts/` passes `--disposable-clone`. A run is still found at
        `<project>/.factory`, and each script's test passes.
  - [x] A test fails for a script that starts a run without the flag, and names the file and the line. `resume`,
        `approve`, `reject` and `retry` do not count.
  - [x] `ygg-smoke-change.sh --backlog` works with both forms of the company's `ygg-backlog-run.sh`. When the usage text
        of that script has `--from`, it passes `--yggdrasil` in place of `--source` and `--ref`, and finds the run by
        `run-id.txt` and the line `folder:` of `ygg view status`. Else it does what it does today.
- **Named test:** `scripts/tests/ygg-smoke-change.test.sh`: "the backlog mode reads both forms", with a fake of each;
  `scripts/tests/run-in-place.test.sh`: "every script that starts a run says it works in place"; seen to fail on the
  parent commit with the list of the 15 scripts
- **Shown by:** `scripts/tests/run-in-place.test.sh`, then `scripts/tests/ygg-smoke-change.test.sh`
- **Proves:** R29
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** nothing
- **State:** merged on 2026-12-25 as yggdrasil#534.

### What the plan says

Today the flag only marks the run in the index, so nothing else changes. The scripts are the thirteen
`ygg-smoke-*.sh` that start a run, `ygg-probe-services.sh` and `experiment-freeze-proof.sh`; the test finds them, so the
list is not written down.

## run-copy-T005: the company's scripts say that they work in place

- **Acceptance criteria:**
  - [x] As T004, for `experiment-frozen-task.sh`, `ygg-proof-run.sh`, `ygg-smoke-pi.sh` and `experiment-retro.py`.
        `ygg-backlog-run.sh` passes the flag already.
- **Named test:** `scripts/tests/run-in-place.test.sh`, the same test on this umbrella's `scripts/`
- **Shown by:** `scripts/tests/run-in-place.test.sh`
- **Proves:** R29
- **Layer:** the company umbrella
- **Size:** S
- **Depends on:** nothing
- **State:** merged on 2026-12-25 as ouroboric#281.

## run-copy-T006: Gungnir holds the form of the delivery

- **Acceptance criteria:**
  - [x] A file with an umbrella, a leaf and a created leaf, in the states `delivered`, `kept` and `pending`, loads, and
        writing it again gives the same bytes. So does one with an empty list, and a `pending` entry with no `reason`.
  - [x] Each of these is refused, with the file and the key in the message: `version: 2`; an unknown key; two entries
        for `engine/odin`; `kind: repo`; `state: done`; `state: kept` with no `reason`; a `previous` of 12 digits; a
        `landed` of 12 digits; a relative `git_dir`; a path `../x`; an `address` `https://user:word@host.example/r.git`,
        whose message does not hold `word`; `pushed` without `pushed_at`.
  - [x] So are: a `run` that the ledger's pattern refuses; a `branch` that is not `ygg/<run>`; an all-zero commit id; a
        key that stands twice in an object, at any depth; a control character in `git_dir` or in an `address`; an
        `address` with a scheme in capitals or one that is not known, with `ext::`, with a leading `-` in it, its user
        or its host; and one with a user part, `https://token@host.example/r.git`, unless it goes over ssh. No message
        holds the address.
  - [x] An entry of kind `single` or `umbrella` has the path `.`, and one of kind `leaf` has not.
  - [x] A run list whose entry has `undelivered` loads, and one without it gives the same bytes as before.
- **Named test:** `schema/delivery_test.go`: `TestDeliveryRoundTrip`, `TestDeliveryRefusals`,
  `TestDeliveryAddressUser`, `TestDeliveryAddressForm`, `TestDeliveryRefusesARepeatedKey`,
  `TestDeliveryRefusalsHideThePassword`, `TestRunListNamesAnUndeliveredRun`
- **Shown by:** `go test ./schema -run 'TestDelivery|TestRunListNames'`
- **Proves:** R1
- **Layer:** engine/gungnir. **Guarded:** `schema/**`
- **Size:** S
- **Depends on:** run-copy-T001
- **State:** open on 2026-12-25 as gungnir#142.

### What the plan says

```go
// schema/delivery.go
const DeliveryFile = "delivery.json"

type Delivery struct {
	Version      int                 `json:"version"` // 1
	Run          string              `json:"run"`
	Repositories []DeliveredRepo     `json:"repositories"`
}

type DeliveredRepo struct {
	Path     string `json:"path"`  // from the project; "." is the project
	Kind     string `json:"kind"`  // umbrella, leaf or single
	State    string `json:"state"` // pending, delivered or kept
	Reason   string `json:"reason,omitempty"`
	Created  bool   `json:"created,omitempty"`
	Branch   string `json:"branch"`
	Base     string `json:"base"`
	Landed   string `json:"landed"`             // the commit to deliver
	Previous string `json:"previous,omitempty"` // where an earlier delivery of this run left the branch
	GitDir   string `json:"git_dir"` // where the branch is, or for a kept one where the commit is
	Address  string `json:"address,omitempty"`
	Pushed   string `json:"pushed,omitempty"`
	PushedAt string `json:"pushed_at,omitempty"` // RFC 3339
}

func ParseDelivery(file string, data []byte) (*Delivery, error)
func (d *Delivery) Encode() ([]byte, error) // refuses what ParseDelivery would refuse
```

The check of an address is one function of `schema`, and Odin asks it through `Encode`; the rule is written down once.
The refusal of a repeated key holds for every JSON document that Gungnir reads with a schema.

For a repository that is created, `base` is its first commit from the template. The kind `single` is in the first
version, so that the change `single-repository` needs no second one.

## run-copy-T007: Odin finds the project and the config

- **Acceptance criteria:**
  - [x] From `<project>/engine/odin/internal`, `ygg run` takes `<project>`. From a product in a company's tree it takes
        the product, not the company. `--project engine/odin` is refused: it names a folder with no project file.
  - [x] From a folder in no project it exits 2, and the message holds that folder and `umbrella.yaml`.
  - [x] With no `factory.yaml` in the current folder it reads `<work>/factory.yaml` and prints `config: <path>`. With
        one that does not parse it exits 2, names it, and does not open the other. With neither, the message holds both
        paths. With `--config x.yaml` missing, only `x.yaml` is named. A run prints `project: <path>` first.
  - [x] **The guard, what lands:** a change that adds, edits, renames or deletes a `factory.yaml`, in any folder and any
        case, stops at `guardrail-change` with the path, in a repository with no `guardrails.yaml` and in one whose list
        names other paths. It does so at a land, a pointer move, a publication, and in what init puts into a
        repository. An approval is for that change alone. `my-factory.yaml` and `factory.yaml.md` do not stop.
  - [x] **The check, for a file that never lands:** with no `--config`, a `factory.yaml` inside a project, in the
        project's own repository and in a leaf's, is used when it is committed and unchanged. The same holds for a start
        in one project with `--project` of another. Each of these is refused with exit code 2, before anything starts,
        with the path and `--config` in the message: an untracked one, an ignored one, one that is only staged, a
        changed one, a changed one that `assume-unchanged` or `skip-worktree` hides, a symbolic link, also a committed
        one, one below `.factory/` of a project, also a committed one, one in a leaf that is not checked out, and a
        committed and unchanged one while the repository is on a branch `ygg/<run-id>`. For the last, a run in place
        stops at `guardrail-change` with the file in its leaf, and `ygg run` is then started there; the message also
        names the branch and says to switch back. A `.git` file in the leaf that points at another repository, where the
        file is committed, does not change the answer. No refusal checks a leaf out or starts the program that a fetch
        would use. `ygg run clean --workspace` takes a project's file under the same check. The same files are used when
        `--config` names them, and the file of a work folder outside every project is used as it is, also when that
        folder is the current one.
  - [x] **The config of a continued run:** a run's config lies inside a project, its own or another, and is changed
        while the run waits. Each command that continues the run (`resume`, `approve`, `reject`, `retry` and `grade`)
        exits with 2 before it decides anything: the run's records are the same bytes, and the run still waits. The
        message says to put the file back or to name it with `--config`. After each of the two the run goes on, and with
        `--config`, which each of these commands takes, the ledger holds `config_changed` and the next command needs no
        flag. A changed config outside every project is read as before this task.
  - [x] **The engine of a run with a changed config:** the config lies inside a project. While its change is not
        committed, `run rm` at the levels `run` and `clone` is refused, `run clean --workspace` skips the project, and
        no engine is asked, by `view status` neither. Each of these goes on when the change is committed, and when the
        file is as the run recorded it. `run rm` also goes on with `--config` and a copy of the recorded file, not with
        a changed copy.
  - [x] **What a report hides:** a run went on with a second config. `run report --redact` hides the values of both.
        With the current one in a project and changed, it exits with 2, also with `--config` and a changed copy; with an
        unchanged copy it writes the report. With the earlier one changed or gone, it writes the report and warns, with
        the name of that file, and an unchanged copy that `--config` names ends the warning.
  - [x] The export of `ygg bridge` with a changed config of a project is refused and writes no file.
  - [x] **The tracker of a run with a changed config:** `review`, `score`, `record` and `report` do not start the
        adapter. They leave a kept update kept, with a warning that names its file, and once the config is back the same
        command sends it. `rm`, where it is not refused, removes the run without starting the adapter, and its one
        warning gives the command that moves the item.
- **Named test:** `internal/project/project_test.go`: `TestFind`; `internal/cli/run_config_test.go`:
  `TestRunReadsTheConfigOfTheWorkFolder`, `TestRunFindsTheNearestProject`,
  `TestRunTakesOnlyACommittedConfigOfTheProject`; `internal/cli/run_continue_test.go`:
  `TestAContinuedRunKeepsTheConfigOfAProject`, `TestAChangedConfigOfAProjectStartsNoAdapter`,
  `TestAReportOfAChangedConfigOfAProjectIsNotWritten`, `TestAReportHidesTheValuesOfAnEarlierConfig`,
  `TestAChangedConfigOfAProjectNamesNoEngine`, `TestTheEngineOfARunWhoseConfigAPersonEdited`,
  `TestCleanOfAWorkspaceTakesOnlyACommittedConfigOfTheProject`,
  `TestTheBridgeExportsNothingWithAChangedConfigOfAProject`; `internal/tree/tree_test.go`: `TestLocateChecksOutNothing`;
  `internal/guardrail/builtin_test.go`: `TestAChangeOfAFactoryFileStopsWithNoList`;
  `internal/engine/guardrail_factory_test.go`: `TestALandThatAddsAFactoryFileStops`
- **Shown by:** `go test ./internal/project ./internal/cli ./internal/tree ./internal/guardrail ./internal/engine`
- **Proves:** R2 (the finding), R3, R32
- **Layer:** engine/odin. **Guarded:** `internal/guardrail/**`, `internal/engine/gates.go`, `internal/engine/land.go`
- **Size:** M
- **Depends on:** nothing
- **State:** built and in review on 2026-12-25, on the branch `run-copy-t007`.

### What the plan says

```go
// internal/project/project.go
// Find is the nearest folder at or above dir that holds a project file. A named folder is taken as it is (At).
func Find(dir string) (string, error)
func At(dir string) (string, error)
```

`projectAbove` in `internal/cli/doctor.go` goes, and doctor uses `Find`. The run is still in place, so a project below
another root is still refused by `tree.FindRoot`; T024 ends that. This task closes the part of B-580 on `ygg run`. The
rest, the other commands that take `--config` and the project's section of `ygg doctor`, is the tracker item
`ou-0mo.5.1`.

The check is `run.CommittedConfig`, in `internal/run/committed.go`. `ygg run` asks it after the file is found and before
it is loaded. It compares the bytes of the file with the blob at `HEAD`, by git's plumbing, and does not ask
`git status`, which believes the index. The git folder of a leaf comes from the project's, and not from the `.git` file
in the leaf. The branch is read from the same git folder. T022 takes the check out of the start of a run. It stays for
`run clean --workspace` and for the commands that only need the engine, and so does the rule for the config that a run
recorded.

## run-copy-T008: Odin makes a run's copy

- **Acceptance criteria:**
  - [x] **Start:** `origin/HEAD` naming `trunk` gives the head of local `trunk`, and with no local one that of
        `origin/trunk`; no remote gives `main`. Remotes without `origin`, an `origin` with no `HEAD`, and no `main` are
        each refused with a message that holds `--from`. `From: "v1.2"` gives the tag's commit; `From: "nope"` and
        `From: "--help"` are refused. An id that no branch and no tag holds is taken, and the copy is at it. A start
        commit with no `umbrella.yaml` is refused with the branch's name.
  - [x] **Shares nothing:** in the copy no regular file has more than one link, and there is no `alternates` file. This
        holds for four sources: a plain clone, one made with `git clone --shared`, a linked worktree, and a submodule of
        a company's umbrella. It holds for a source in a folder named `a%20b c` and in one named
        `Example Studio 100% real` too. A shallow project and a shallow leaf give a shallow copy.
  - [x] **The name:** it is the last part of `origin`'s address without `.git`, and that of the project's folder when
        there is no `origin`. An address that ends in `100%25 real.git`, `a%b.git` or `%.git`, and a folder `100% real`
        with no `origin`, give a name with `_` for each `%`. Copies of two projects whose names become the same stand
        beside each other, each with its own project in `copy.json`.
  - [x] **Only read:** a hash over every file of the operator's repositories, git folders included, is the same before
        and after. The test first gives a tracked file a new time, so a status that refreshes the index would show.
  - [x] **Hostile:** a submodule named `../../x`, `a/../b`, `.git` or `-x`, one name inside another, a child with the
        path `../x`, an `origin` that ends in `/..` or in `/copy.json`, and a symbolic link in place of `modules/engine`
        are each refused, with the name in the message and no folder made. A `.git` file and configs planted in the
        operator's leaf as in R17 leave no mark, while a plain `git status` there leaves one.
  - [x] **Refused at the start:** a partial clone, and a repository with a local branch `ygg`, each with the repository.
  - [x] **Leaves:** a leaf is at the pin, on `main`, clean, with its git folder at `.git/modules/<name>`, also when only
        `refs/remotes/origin/side` held the pin. A pin that the local repository lacks is refused with the leaf, the
        commit and `git fetch`. A leaf that is not checked out comes from its address; when that address is gone, the
        refusal holds `git submodule update --init`. A submodule that is no child is not there.
  - [x] **Root:** `tree.FindRoot` and `tree.Resolve` on the copy give the project as the root and each leaf below it,
        though its `umbrella.yaml` has no `root`, and `git status --porcelain` of the copy is empty. A folder with no
        `copy.json` beside it is judged as before.
  - [x] **Addresses:** an `origin` `https://user:word@host.example/p.git` or `https://word@host.example/p.git` is
        `https://host.example/p.git` in the copy, `ssh://git:word@host.example/p.git` is `ssh://git@host.example/p.git`,
        and `git@host.example:p.git` stays. No file and no output holds `word`. With `codecommit::eu-west-1://word@p`
        the copy has no `origin`, its folder has the name of the project's folder, and it is made. The same holds for a
        leaf's `origin` and for `submodule.<name>.url`. The operator's config is the same bytes. A leaf that is not
        checked out is cloned from its address with the user part, and the copy does not keep it. A refusal of
        `git.CheckURL` does not hold the address. A project and a leaf with no `origin` have none in the copy.
  - [x] **No path of the operator:** `submodule.<name>.url` in the copy is the address of `.gitmodules`, a relative one
        resolved against `origin`. No file under the copy's `.git` holds the path of the operator's project or work
        tree, plain or percent-encoded, in a project whose addresses are `https`. The logs, `FETCH_HEAD` and the git
        folders of the leaves are searched too, and a plain clone in the same test does hold it. A later commit in the
        copy is logged as usual.
  - [x] **Warnings:** each of the five cases of R5 gives its line with the right count, and a clean project gives none.
        A file that the operator's own ignore file names gives none either.
  - [x] `copy.json` has, for the project and each leaf, the start commit and each commit that a ref of the copy names
        once.
  - [x] A failure in the third leaf, and a context that ends, leave no folder. A folder that exists is not touched.
- **Named test:** `internal/runcopy/start_test.go`: `TestStart`; `internal/runcopy/make_test.go`:
  `TestMakeSharesNothing`, `TestMakeOnlyReads`, `TestMakeLeaves`, `TestMakeAddresses`, `TestTheNameOfACopy`,
  `TestMakeHoldsNoPathOfTheOperator`, `TestMakeLeavesNothingBehind`, `TestMakeRefusesAHostileName`,
  `TestMakeIgnoresAHostileLeaf`, `TestMakeRefusesAPartialClone`; `internal/runcopy/notes_test.go`: `TestNotes`;
  `internal/tree/copy_test.go`: `TestACopyIsTheRootOfItsTree`
- **Shown by:** `go test ./internal/runcopy ./internal/tree`
- **Proves:** R4, R5, R7, R8, R9, R10, the refusals of R6 on repositories, and R31 for the copy
- **Layer:** engine/odin
- **Size:** L, as two pull requests: the start commit and the warnings, then the copy
- **Depends on:** run-copy-T001, T006 (for the second pull request), T007

### What the plan says

```go
// internal/runcopy/runcopy.go
type Spec struct {
	Work, Run, Project, From string
}

// Copy is copy.json.
type Copy struct {
	Version int             `json:"version"`
	Run     string          `json:"run"`
	Project string          `json:"project"` // the operator's
	GitDir  string          `json:"git_dir"` // the operator's, chosen when the copy was made
	Start   string          `json:"start"`
	Tips    []string        `json:"tips"` // the commits that the refs of the copy named when it was made, each once
	Branch  string          `json:"branch"`
	Name    string          `json:"name"` // the folder beside copy.json
	Leaves  map[string]Leaf `json:"leaves"`
}

type Leaf struct {
	Name   string `json:"name"`    // the submodule's name
	Start  string `json:"start"`
	Tips   []string `json:"tips"`
	GitDir string `json:"git_dir"` // the operator's; "" when it is not checked out
}

func Start(ctx context.Context, project, from string) (branch, commit string, err error)
func Make(ctx context.Context, s Spec) (*Copy, []string, error) // the copy, and the warnings
func Root(work, run string) string                              // <work>/runs/<run>
```

`internal/tree` reads only whether `../copy.json` names the folder, through a small function of its own, so that it does
not import `runcopy`. `copy.json` is written last, so a folder without one is a copy that was never finished. Added in T024: `unfinished.json` stands there until then. Folders
are made 0755, since the sandbox's user goes through them. `git.CheckURL` judges an address before a clone. A clone of a
leaf's git folder uses `file://` with the path percent-encoded, which Odin builds itself. Until the copy is made, git
runs with `-c core.logAllRefUpdates=false`, and a fetch with `--no-write-fetch-head`, so no log and no `FETCH_HEAD`
names the source. `git submodule init -- <path>` gives the value of `submodule.<name>.url`; Odin keeps it, puts the
`file://` address there for the clone, and sets the value back. It then goes through the rule of R8, as each `origin`
does: one function takes the user part out, and asks the form of R1 whether the rest may stand in a `delivery.json`.
T012 and T015 use the same function. It needs T006's Gungnir: it encodes a delivery with one made-up entry that has the
address. The messages of `git.CheckURL` repeat the address today; this task takes it out of them, since the callers can
name the leaf. The setting `protocol.file.allow=always` is in `internal/git` already, for every command; T008 adds none,
and `git.Foreign` stays closed. The rule on names is one function that every later task uses:

```go
// internal/runcopy/names.go
// GitDirOf is <gitDir>/modules/<name>, and an error for a name that is not plain or that a link leads out of.
func GitDirOf(gitDir, name string) (string, error)
```

Every status here is `git --no-optional-locks status`. A partial clone shows in its config, as `remote.<name>.promisor`
or `extensions.partialClone`. The operator's ignore file is `core.excludesFile` of `~/.gitconfig`, read with
`git config --file`, or its default place.

## run-copy-T009: every command with a run id finds the run

- **Acceptance criteria:**
  - [x] With a run in `<work>/runs/<id>`, each of `resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score`,
        `record`, `report`, `view status`, `view metrics`, `runs rename` and `graph --run` finds it from an unrelated
        folder, with no `--project`.
  - [x] With `--project P`: a run in place in `P` wins over a copy of the same id; a copy whose project is `P` is found;
        a copy of `Q` is refused, with `Q` in the message. An unknown id is refused with both places in the message.
        With no `config.yaml`, a run in place is still found.
  - [x] A whole copy, `copy.json` included, that lies outside `<work>/runs` is a run in place: `Place.InCopy` is false.
  - [x] `ygg view status` prints a line `project:` and a line `folder:`, for a run in place too.
  - [x] Every test of today on runs in place passes unchanged.
- **Named test:** `internal/runcopy/find_test.go`: `TestFindRun`; `internal/cli/find_run_test.go`:
  `TestEveryCommandFindsARunInItsCopy`, a table with one row for each command above
- **Shown by:** `go test ./internal/runcopy ./internal/cli -run 'TestFindRun|TestEveryCommandFinds'`
- **Proves:** R20, R12 (the finding)
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-copy-T008

### What the plan says

```go
// internal/runcopy/find.go
type Place struct {
	Dir     string // the folder that holds .factory: what run.Dir and run.Open take as the project
	Project string // the operator's project; Dir for a run in place
	Copy    *Copy  // nil for a run in place
}
func (p Place) InCopy() bool
func FindRun(work, project string, named bool, id string) (Place, error)
```

The commands call one helper of `internal/cli` in place of `f.project`. No command makes a copy yet: the tests make them
with `runcopy.Make` and the scripted agents.

## run-copy-T010: the views of a project read all its runs

- **Acceptance criteria:**
  - [x] With one run in place and two copies of project `P`, and one copy of `Q`: `ygg view metrics <first>..<last>
        --project P` prints the three of `P` in the order of their ids. `ygg run rm --project P`, `ygg run clean
        --project P`, `ygg run report --redact` and `ygg graph --project P` see the same three.
  - [x] `ygg view board` shows the tasks of the newest run and of an older one that stopped, each with its run, and none
        of an older one that is done.
  - [x] A `copy.json` that does not parse gives one warning with its path, and the others are shown.
  - [x] `ygg doctor --host` prints `copies: 3, 41.2 MB` in its form, with `ygg run rm`; it names, with its `rm -r`, a
        folder in `runs/` with `unfinished.json` alone and no records, one with a `copy.json` and no `run.json`, and one in
        `push/`. One with records and no `copy.json` is named as damaged, without that command. All are there
        afterwards. Each was last changed two days ago; the same three, changed a minute ago, are not named. The
        project's section checks the ledgers of the three runs of `P`.
- **Named test:** `internal/runcopy/list_test.go`: `TestRunsOfAProject`; `internal/cli/project_runs_test.go`:
  `TestViewsReadRunsInCopies`, `TestBoardOfSeveralRuns`; `internal/cli/doctor_copies_test.go`: `TestDoctorCountsCopies`
- **Shown by:** `go test ./internal/runcopy ./internal/cli -run 'RunsOf|ViewsRead|BoardOf|DoctorCounts'`
- **Proves:** R21, R25
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-copy-T009

### What the plan says

`runcopy.RunsOf(work, project)` returns the places in the order of their ids. The readers that list
`<project>/.factory/runs` today take it: `runIDs` in `metrics.go`, `run_clean.go`, `leftovers.go`, `doctor.go`,
`report_redact.go`, `runs.go`, `graph.go` and `tracker.Local`. `bridge.go` keeps its own project and does not change.

## run-copy-T011: the index, the journal and the tracker name the operator's project

- **Acceptance criteria:**
  - [x] The start and end lines of a run in a copy hold `project`, the operator's folder, and the organisation and
        product of that folder. A line without the field folds as before. `reindex` of the work folder gives a line with
        the field. The dashboard's list shows the operator's project.
  - [x] Two runs in two copies of `P` count against one cap for a day: the second is refused at the cap with the message
        of today. Their journal lines hold `P`.
  - [x] For a project with no `origin`, whose `trackers` entry names its folder, the first update, the update at the end
        and one that was kept in `tracker-pending.json` and sent by a later command all reach that entry.
- **Named test:** `internal/runindex/project_test.go`: `TestALineNamesTheProject`; `internal/cli/runitem_copy_test.go`:
  `TestTheTrackerEntryIsTheOperatorsProject`; `internal/run/budget_copy_test.go`: `TestTheDayCapCountsAllCopies`
- **Shown by:** `go test ./internal/runindex ./internal/run ./internal/cli -run 'NamesTheProject|TrackerEntry|DayCap'`
- **Proves:** R22
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-copy-T009

### What the plan says

`runindex.Line` and `Ref` gain `Project string` (`json:"project,omitempty"`), and `Ref.OperatorProject()` returns it or
`ProjectOf(Dir)`. `ProjectOf` stays the folder that holds the records: `runclean`, the lock and the dashboard's file
reader need that one. `run.Options` gains `Operator string`, the project to name in the journal, `""` for the run's own.
`itemTracker.project` splits into the operator's project, for `backlog.Resolve`, and the run's folder.

## run-copy-T012: Odin delivers the branches

- **Acceptance criteria:**
  - [x] **Leaf:** after a run that landed in `engine/a`, the operator's git folder of `engine/a` has `ygg/<id>` at the
        landed commit and no other new ref. `git status --porcelain=v1 --branch`, the index and `FETCH_HEAD` of the
        project and the leaf are the same bytes as before, with an uncommitted file on another branch.
  - [x] **Umbrella:** a run that published a document, pinned a library, moved the pointer of `engine/a` twice and moved
        it last between two documents gives one commit on the start commit. `git diff --name-only` lists the documents
        and `umbrella.yaml` alone, and `git rev-parse ygg/<id>:engine/a` is the start commit's pin. A run that only
        moved pointers gives no branch and no entry. A tree in which an old pointer or its `.gitmodules` entry is gone
        or changed leaves the umbrella `pending` with the reason.
  - [x] **`umbrella.yaml`:** from a file with comments, blank lines and children in one line each, a run that pinned two
        libraries gives a diff of three added lines. A changed pin gives the lines of `libraries` alone. A created
        repository gives a new `children`, and the rest keeps its text. A file without a last newline works. One that
        cannot be put together, such as one with an anchor that a changed entry holds, is delivered as the run has it.
        In every case it reads as the run's file does.
  - [x] **Created:** `git status` of the umbrella does not change. After `git merge ygg/<id>`,
        `git submodule update --init -- repos/new` checks out the landed commit, with the address of the submodule
        pointing nowhere. One in which nothing landed has both branches at its first commit. With a `modules/repos/new`
        of someone else there before, it is unchanged, and both the created repository and the umbrella are `pending`.
  - [x] **Kept:** a leaf that is not checked out is `kept` with a reason, `git_dir` is in the copy, and nothing is
        `pending`.
  - [x] A person's commit at the branch of a `pending` entry never becomes `previous`: after two more tries the branch
        is still where the person put it.
  - [x] **Again:** `ygg/<id>` that a person made or moved stays where it is, in three cases: at a commit of their own,
        at an older commit of the same line, and at the start commit. Its entry is `pending` with the reason, and the
        other repository is delivered. When the person removes the branch, the next `Deliver` makes it. After a retry
        that lands more, the leaf's branch moved forward, and the umbrella's has a second commit on the first. A branch
        that is checked out in the operator's working tree is not moved.
  - [x] **A kill at each step:** a run with a created repository, a leaf and documents is delivered, and stopped after
        each of these: the commit of the umbrella; `delivery.json` with every entry `pending`; the created repository
        begun; made whole and not yet moved; moved; each fetch; each branch; each write of `delivery.json`. The next
        `Deliver` ends with everything `delivered`, and the refs of the operator are those of a delivery that was not
        stopped, by id. The same steps are stopped in a second delivery, after a retry.
  - [x] **Address:** with an operator's `origin` `https://word@host.example/r.git` the entry has
        `https://host.example/r.git`. With `codecommit::eu-west-1://word@r`, with `HTTPS://host.example/r.git` and with
        no `origin` it has no `address`, and everything is `delivered`. `word` is in no file of the copy and in no
        output. The operator's `origin` is unchanged.
  - [x] A link in place of `delivery.json` is refused, and what it points at is not read or changed.
  - [x] A `delivery.json` that cannot be written, first before any branch and then after one, gives an error. No branch
        is there in the first case, and the next `Deliver` ends well in both.
  - [x] **Hostile:** the plant of R31 in the copy, made before `Deliver`: the right commits arrive and there is no mark.
        A created repository whose name is `../x` is not delivered.
  - [x] A run that stopped or failed writes no `delivery.json` and no ref. A run in place writes none either, and nor
        does a copy outside `<work>/runs`.
- **Named test:** `internal/delivery/delivery_test.go`: `TestLeaf`, `TestUmbrellaMovesNoOldPointer`,
  `TestTheUmbrellaFileKeepsItsText`, `TestCreated`, `TestKept`, `TestAgain`, `TestAPersonsCommitStays`,
  `TestAKillAtEachStep`, `TestAnAddressNeverStopsADelivery`, `TestTheFileCannotBeWritten`,
  `TestDeliverIgnoresAHostileCopy`, `TestOnlyARunInACopy`
- **Shown by:** `go test ./internal/delivery`
- **Proves:** R13, R14, R15, R16 (the repeat), and R31 for the delivery
- **Layer:** engine/odin
- **Size:** L, as two pull requests: leaves and the umbrella with their kill cases, then created repositories with
  theirs
- **Depends on:** run-copy-T006, T008, T009

### What the plan says

```go
// internal/delivery/delivery.go
// Deliver puts the branches of a finished run into the operator's repositories and writes delivery.json in runDir. It can
// be called again after a stop at any point. The caller holds the run's lock.
func Deliver(ctx context.Context, p runcopy.Place, s *run.State, runDir string) (*schema.Delivery, error)
// Undelivered says whether a done run in a copy still has something to deliver, and why.
func Undelivered(p runcopy.Place, s *run.State, runDir string) (bool, []string)
```

The order is: the umbrella's commit in the copy, with its ref `refs/ygg/<id>/umbrella`; `delivery.json` with every entry
`pending`; then for each repository the fetch, the branch and `delivery.json` again. `delivery.json` is written beside
itself, synced and renamed. For an entry that an earlier try left `pending`, the branch is read first. Only when it
stands at the recorded commit does that commit become `previous`; else `previous` stays as it was. A `pending` commit
of the umbrella is delivered as recorded while its tree is the one that R14 makes now, so a report keeps its commit.

The fetch is `git --git-dir=<operator's> fetch --no-tags --no-write-fetch-head --no-recurse-submodules
--no-auto-maintenance <git folder in the copy> <landed>`, which names no branch. The branch is
`update-ref refs/heads/ygg/<id> <landed> <previous>`, with zeros as the old value when it must not exist. `update-ref`
also moves a branch that is checked out, so `git worktree list --porcelain` is asked first.

The umbrella's commit is made in the copy with `GIT_INDEX_FILE` set to a new file: `read-tree refs/heads/main`, then
`update-index --cacheinfo 160000,<start pin>,<path>` for each pointer that `ls-tree -r <start>` lists, then the report
and the addresses that R14 names, `write-tree`, and `commit-tree -p <start>`, or `-p` the last delivered commit. Both
dates are the committer's date of the copy's `main`, set through the environment.

`schema.Umbrella.Save` writes the whole file afresh, and it is guarded, so it stays. The delivery puts the file together
from the start commit's text: a `yaml.Node` gives the lines of each top-level entry, an entry whose value changed is
replaced by the run's lines, and a new one goes to the end. `schema.ParseUmbrella` of the result must equal that of the
run's file, else the run's file is taken. In a trial with two pins on Yggdrasil's own `umbrella.yaml`, the diff was 3
lines in place of 38.

A created repository is made with `git init --bare` in `<git folder>/ygg-<id>/`, its `core.bare` is set to false, and it
is moved with a rename that does not replace. Git sets `core.worktree` itself at the first checkout. The test stops a
delivery through a hook that `Deliver` calls after each step, which is nil outside tests. T026 is the first to call
`Deliver`.

## run-copy-T026: a done run that is not delivered can be finished, and is shown

- **Acceptance criteria:**
  - [x] A run in a copy that is done and has no `delivery.json`, or one with a `pending` entry, is delivered by
        `ygg run resume <id>`. It works with a graph, a realm, a skill and a config that changed or are gone, with no
        engine and with no credential: the test removes each, and a fake engine and a fake credential command count no
        call.
  - [x] The exit code is 0 when everything arrived, 5 when the run gave up tasks, and 1 while a repository is `pending`,
        also with tasks given up, whose list is printed. A run that is done and delivered is refused with 2 and today's
        text. So is a done run in place.
  - [x] `ygg view status` prints `done, not delivered (ygg run resume <id>)` and the reason of each entry. The data of
        the dashboard has `undelivered` with that command, its list shows the state, and `ygg doctor` names the run. A
        delivered run, a run with a `kept` leaf and a run in place show what they show today.
  - [x] A run that was killed after it was done and before its end line has one in the run index after the resume, and
        the dashboard's list shows it as ended. A run that had one gets no second.
  - [x] While another `ygg` holds the run's lock, the resume is refused and nothing moves.
- **Named test:** `internal/cli/resume_delivery_test.go`: `TestResumeDeliversADoneRun`, `TestResumeNeedsOnlyTheCopy`,
  `TestExitCodesOfADelivery`; `internal/cli/undelivered_test.go`: `TestStatusShowsAnUndeliveredRun`;
  `internal/runview/undelivered_test.go`: `TestTheListNamesAnUndeliveredRun`
- **Shown by:** `go test ./internal/cli ./internal/runview -run 'ResumeDelivers|ResumeNeeds|ExitCodes|Undelivered'`
- **Proves:** R16 (the resume and the exit codes), R20 and R25 for runs that are not delivered
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-copy-T010, T012

### What the plan says

`resume` looks at `run.LoadStateToRead` and `delivery.Undelivered` before it opens a credential holder, sends a tracker
update that waits or calls `run.Open`. When there is something to deliver, it takes the run's lock, calls `Deliver`
alone, and writes the end line when the index has none. One function gives the exit code of a delivery, and T024 uses
it. The tests make their runs with `runcopy.Make` and the scripted agents, as T009 does.

As built, `resumeDelivery` and `reportDone` are in `internal/cli/deliver.go`, and `reportDone` prints the text of R16. The
resume looks again once it holds the lock. A run of a newer `ygg` is refused. A run that the index does not hold gets its
end line with no workspace, since the config is not read. It names the command that sends a tracker update that is kept. `runview.Reader.Work` is the work folder in which the lists look
for copies. The first commit of the task changes the box of a discard in the dashboard, which says what a copy loses.

## run-copy-T013: `ygg run rm` removes a copy, and keeps undelivered work

- **Acceptance criteria:**
  - [x] A run in a copy whose branches are delivered goes with `--apply`: `<work>/runs/<id>` is gone, and so are its
        lines of the index and its containers. The operator's branches stay.
  - [x] Each of these is refused, also when the run is done and delivered, and nothing is removed. The message has the
        repository, and the commit, or the number and the ref:
    - a landed commit that was not delivered, and one whose branch the operator deleted and whose changes are not all in
      the default branch;
    - a created repository or an umbrella that is `pending`, and an operator's repository that is gone;
    - a run that is done with a task given up, whose work is at `refs/ygg/<id>/blocked/<task>`;
    - commits at `refs/ygg/<id>/discarded/1` alone, and a run that failed with two commits that never landed;
    - a run that was killed in its first task, with one changed and one new file and no commit;
    - a stopped run whose document is on the copy's `main` alone.
  - [x] Each of these goes without the flag, since the run added nothing that is nowhere else:
    - a run that changed `engine/a`, where `engine/b` with a long history is not checked out;
    - one whose topic branch the operator deleted after the copy was made;
    - one whose start commit the operator amended afterwards;
    - one whose changed leaf is `kept` and `pushed`, also when it was recorded and the operator's checkout is gone.
  - [x] **Squash merge:** a run whose branch the operator squash-merged and deleted goes without the flag, also with later
        commits beside it on `main` and when only `origin/main` has the merge, and the plan says how many commits go. It is
        refused after a revert, also when only the newer of `main` and `origin/main` has it, when the two have diverged and one
        lacks the change, after a squash of a part, when the run added and dropped a
        file whose content is nowhere at the end, and when the default branch cannot be told. A merge driver in the operator's
        config does not count.
  - [x] Named too: files that `skip-worktree` or `assume-unchanged` hides, files in the folder of a submodule that was not
        checked out, changes in a leaf of a leaf, linked working trees, and a rebase or a merge that has not ended.
  - [x] A tag that a session made in the copy, on a commit of its own, is refused and named.
  - [x] A run with four of the refused cases lists all four in one message. `--discard-unpushed` removes it, and each
        run above.
  - [x] A commit that is only in a remote-tracking ref or a tag of the operator is held. So is one that the operator
        merged and then built on. A `pushed` equal to the commit holds it, and an older one does not. A file that git
        ignores does not count.
  - [x] **Hostile:** with the plant of R31 in the copy before `ygg run rm`, there is no mark, refused or removed. A rest
        in `ygg-<id>/` of the operator's git folder goes, and nothing else there does.
  - [x] `--level forget` leaves the folder. `--level clone` on a copy does what `run` does. A symbolic link in place of
        `<work>/runs/<id>` is refused. The tests of today for runs in place and disposable clones pass unchanged.
- **Named test:** `internal/runclean/copy_test.go`: `TestACopyGoesWhole`, `TestACopyThatHoldsTheOnlyWorkStays`,
  `TestACopyWithUnlandedWork`, `TestEverythingFoundIsListed`, `TestWhatTheRunDidNotAddDoesNotCount`,
  `TestRemoveIgnoresAHostileCopy`; `internal/runclean/squash_test.go`: `TestASquashMergeHoldsTheWork`,
  `TestWhatNoSquashMergeHolds`, `TestNoMergeDriverSaysThatWorkIsHeld`, `TestWorkThatWasTakenBackStays`,
  `TestTheLooksOfACommandEndTogether`
- **Shown by:** `go test ./internal/runclean`
- **Proves:** R24, and R31 for the removal
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-copy-T012

### What the plan says

`Decision` gets the folder that goes, and `apply.go` keeps opening it with `os.Root` step by step, as it does for a
clone. What is held nowhere else is counted in the copy, with the operator's objects read beside its own:
`git --git-dir=<copy's> rev-list --stdin`. It gets every ref and `HEAD` of the copy. As `^<commit>` it gets the start
commit and the `tips` of `copy.json`, every branch, tag and remote-tracking ref of the operator's repository, and every
`pushed`. A created repository has no start commit, so its first commit counts too. `GIT_ALTERNATE_OBJECT_DIRECTORIES` names the operator's `objects`
folder for this one command, quoted, and nothing is written. When the operator's repository is gone or was never there,
the command runs without it. The umbrella's own commits are not counted in this way: its tree by R14 is compared with
that of the held commit. Files are `git --no-optional-locks status --porcelain -z --ignore-submodules=all`, by the
chosen git folder, with the filters of the copy's config off. The refusal of work that never landed is a decision of
the delta.

What is left is asked for a squash merge (`internal/runclean/squash.go`): `git merge-tree --write-tree` of the default
branch and the commit, in an empty repository that borrows the objects of both. What passes is then counted as held, and
the difference is the number in the plan's line. When a branch does not hold it as it stands, its earlier commits are asked
(R24, as decided on 2026-12-26). Commits that change nothing in the end go too, with a line of their own. The look is made in the plan and again under the locks, and has 2
minutes for one copy. The part of it that goes through the history of a branch has 10 seconds for all the copies of a plan.

## run-copy-T014: a run can be started in a copy

- **Acceptance criteria:**
  - [x] `run.Start` with an `ID` makes the run with that id, and without one it makes its own, as today. An id that is
        not valid, or whose folder has records, is refused.
  - [x] The function that begins a copy checks, makes the copy, and gives `run.Start` the copy as the project and the
        operator's folder beside it. A test starts a run of the toy graph through it, with scripted agents, and the run
        is done in `<work>/runs/<id>`.
  - [x] A work folder with a `%` in its path, `100% real` or `a%20b`, and one reached through a link to such a folder,
        is refused with exit code 2 and a message that holds the path and says why. No folder was made. A run in place
        in such a folder is not refused by this rule.
  - [x] No work folder, a work folder inside the project, a `sandbox.mounts` that lacks the copy, a partial clone and a
        local branch `ygg` each give a refusal before `runs/` has a new folder.
  - [x] A graph that does not exist, a refused tracker item and an interrupt while the copy is made each leave no folder
        and no line in the index.
  - [x] `ygg run` itself still works in place: every test of today passes unchanged.
- **Named test:** `internal/run/start_id_test.go`: `TestStartTakesAnID`; `internal/cli/begin_copy_test.go`:
  `TestARunStartsInACopy`, `TestRefusedBeforeACopy`, `TestNothingIsLeftOfARefusedStart`
- **Shown by:** `go test ./internal/run ./internal/cli -run 'StartTakes|StartsInACopy|RefusedBefore|NothingIsLeft'`
- **Proves:** R6, R10
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-copy-T008, T011

### What the plan says

```go
// internal/cli/begin_copy.go
// beginCopy checks what R6 names, makes the copy, and returns the options for run.Start and what removes the copy again.
func (c *command) beginCopy(o run.Options, from string) (_ run.Options, warnings []string, undo func(), err error)
```

The copy is made in `internal/cli`, before `run.Start`, so `ygg bridge` does not change. `run.Options` gains `ID`, since
the folder needs the id first; `Start` and `startProcess` take it in place of a new one. The tracker item is read with
the operator's project. The check of `sandbox.mounts` is `sandbox.Config.MapPath` on the copy's folder. Only the tests
call `beginCopy` before T024.

As built: the first branch of a run comes after its `run.json`, and a test holds that order. So a copy with no records and
nothing that a person made there is of a run that never began (R25).

## run-copy-T024: `ygg run` works in its own copy

- **Acceptance criteria:**
  - [x] From a project that is a submodule of a company's umbrella in a folder `Example Studio 100% real`, with no
        `root: true` in it, a run of the toy graph is done. The project's `git status` is as before, `ygg/<id>` is in
        the leaf, and the records are in `<work>/runs/<id>`. (B-587)
  - [x] The first lines say the project, the branch, the start commit and the config. `--from <commit>` starts there.
        The warnings of R5 come before the first session, on standard error.
  - [x] The sandbox driver of the test sees no path of the operator's project in `Parent`, `Leaf` or `GitDir` of any
        `Up`. The host's environment of an exec node holds none either.
  - [x] No `Leaf` and no `GitDir` of any `Up` is the folder of the run's records, that of `copy.json`, or one above
        them, in a run with a scratch session, a loop with a reviewer, a snapshot and a render. So no sandbox can write
        `delivery.json`.
  - [x] A session writes a `factory.yaml` that git ignores: the run goes on, and the operator's checkout has no such
        file at any time, also when `ygg` is killed in that session. One that git does not ignore still stops at the
        land (R32).
  - [x] A run that ends delivers. `ygg` exits with 0, with 5 when tasks were given up, and with 1 when the operator's
        `ygg/<id>` was made before the end; then `ygg run resume <id>` delivers after the branch is removed. The same
        holds when `approve` or `retry` ends the run.
  - [x] Two runs of one project that go on at once both end done, with two branches. A project whose default branch is
        `trunk` ends done, and `trunk` is where it was.
  - [x] After `ygg` is killed in a task, the file that the session wrote is in the copy, and `ygg run resume <id>` from
        another folder ends the run. In a run with a sandbox the resume says that the file was discarded and not saved,
        and a commit past the checkpoint is under `refs/ygg/<id>/discarded/`. In a run without one, the file is there
        too. The text after a failure says which holds.
  - [x] With `--disposable-clone` the run works in place, writes no `copy.json` and no branch outside, and gives today's
        output. A run that was started by the parent commit's `ygg` in place is approved and finished in place.
- **Named test:** `internal/cli/run_copy_test.go`: `TestARunFromASubmoduleOfACompany`, `TestARunLeavesTheCheckoutAlone`,
  `TestNoSandboxSeesTheCheckout`, `TestNoSandboxMountsTheRecords`, `TestAFactoryFileStaysInTheCopy`,
  `TestARunThatEndsDelivers`, `TestTwoRunsAtOnce`, `TestTheDefaultBranchDoesNotMove`,
  `TestAKilledRunGoesOnWithASandbox`, `TestAKilledRunGoesOnWithoutOne`, `TestDisposableCloneWorksInPlace`
- **Shown by:** `go test ./internal/cli -run 'ARun|NoSandbox|AFactoryFile|TwoRuns|DefaultBranch|Killed|Disposable'`
- **Proves:** R2, R11, R12, R16 (who can write `delivery.json`), R32 (in a copy), and the calls of R13
  to R16
- **Layer:** engine/odin
- **Size:** M, as two pull requests when the moved tests are many: first the tests of today get `--disposable-clone`
- **Depends on:** run-copy-T004, T005, T010, T013, T014, T026

### What the plan says

`runStart` calls `beginCopy` unless the flag is given, and `reportAdvance` calls `delivery.Deliver` when the outcome is
done, with the text and the exit code of T026 (`reportDone`). Until T015 the line of a `kept` leaf names the folder in
the copy, and T015 adds `ygg run push` to it. `resumeHint` takes whether the run has a sandbox. `TestDisposableCloneWorksInPlace` holds a
`run.json` written by the parent commit, as a fixture. The tests of today that read records in the project after
`ygg run` get `--disposable-clone`; the pull request lists them.

As built: `beginCopy` tells `runStart` the branch and the start commit before the copy is made, so the first lines come first.
A graph or a role that is not there is refused then too. A tracker item that is refused is found after the copy is made, and the
copy is removed (tracker item `ou-ey2`). `ygg bridge` calls `runStart` with an empty project of its own, so it works in place as the
proposal says.

From this task on a session writes in the copy, so a `factory.yaml` that never lands does not reach the operator's
checkout, also not after a kill, and it goes with the copy. The guard of R32 stays as it is, since the branch brings
what landed to the operator. The check of T007 stays too, until T022, since runs in place go on until then.

## run-copy-T015: `ygg run push`

- **Acceptance criteria:**
  - [x] After a run with a leaf and documents, `ygg run push <id>` prints one line for each, the leaf's first. Each
        remote has `refs/heads/ygg/<id>` at the delivered commit, and its default branch where it was. Run again, it
        prints `already pushed` and starts no push.
  - [x] The test sets a global git config of the operator with a credential helper that creates `asked`, and an address
        of a local HTTP remote that wants one: `asked` exists after the push, and the push arrives. The same config is
        in no environment of another git command of the run: a `git` on `PATH` that logs `GIT_CONFIG_GLOBAL` shows it.
  - [x] **Hostile:** the scenario of R17, for a leaf that is checked out and for one that is not. The right remote holds
        the landed commit, the other has no ref, and there is no mark. A plain push in the same folder leaves one. A
        hook `pre-push` in the operator's own repository did not run either.
  - [x] A leaf that is not checked out is pushed to the address that `.gitmodules` had at the start commit, also when
        the copy's `.gitmodules` and the operator's working tree name others; a relative address works. An address
        `ext::sh -c x`, one that starts with `-` and one with another scheme are refused before a git with the
        operator's settings starts. `<work>/push/` is empty after a success, a rejected push and an interrupt.
  - [x] Exit code 1, with the others pushed: a remote that has another commit at that branch, whose own text is printed
        with no control character; an entry that is `pending`, whose line names `ygg run resume`.
  - [ ] **Created:** with no address, the leaves are pushed, the created repository and the umbrella are not, their
        lines say why and name `--address`, and the exit code is 1. After
        `ygg run push <id> --address repos/new=<address>` both are pushed, and a clone of the umbrella's branch gets the
        repository with `git submodule update --init`. A retry that lands more keeps the address. When the remote
        refuses the created repository, the umbrella is not pushed. `--address` for `engine/a` is refused.
  - [ ] **Its `main`:** the line of a created repository with no address prints the `git push <address> main` before the
        command with `--address`. When a test types both, the remote has `main` at the first commit from the template
        and `ygg/<id>` at the result. No push of `ygg` names `main`: the log of a `git` on `PATH` shows it.
  - [ ] With `origin` set by hand in the created repository, the umbrella is not pushed, and its line names `--address`.
        `--address` with the same address then pushes it. With another one it is refused, and names both. An address
        `https://user:word@host.example/r.git`, `https://word@host.example/r.git` and `ext::word` are each refused, and
        no file, ref or output holds `word`. Nor does the message on an `origin` set by hand that holds it.
  - [x] **The file is compared:** a `delivery.json` whose `run` and `branch` are those of another run is refused with
        exit code 2. One whose `git_dir` names a planted repository with a commit at that branch is refused with the
        path, and no remote gets anything. One whose `address` names another remote does not change where the push goes.
  - [ ] `--record engine/a=<landed>` sets `pushed` and `pushed_at` and starts no push; another commit, an unknown path
        and a `pending` entry are refused. `ygg run push` then prints `already pushed`.
  - [x] Exit code 2, with no push: a run in place; a run with no `delivery.json`; a run whose ledger has sessions and no
        `sandbox_up`; a project with the records of such a run in place. The last two name the run and the `git push` to
        type. No git command but the push has the operator's settings, and none asks the remote for its branches. With
        `GIT_DIR` set to another repository, the push is still the right one.
- **Named test:** `internal/delivery/push_test.go`: `TestPush`, `TestPushUsesTheOperatorsSettings`,
  `TestPushIgnoresAHostileCopy`, `TestPushOfALeafThatIsNotCheckedOut`, `TestPushOfACreatedRepository`,
  `TestTheUmbrellaWaitsForTheAddress`, `TestPushComparesTheFile`, `TestRecordAPush`, `TestPushRefusals`;
  `internal/git/operator_test.go`: `TestOnlyPushUsesTheOperatorsSettings`; `internal/cli/run_push_test.go`:
  `TestRunPushOutput`
- **Shown by:** `go test ./internal/delivery ./internal/git ./internal/cli -run Push`
- **Proves:** R17, R18, R19, and R31 for the push
- **Layer:** engine/odin
- **Size:** L, as two pull requests: the push, then created repositories, `--address` and `--record`
- **Depends on:** run-copy-T024

### What the plan says

```go
// internal/git/operator.go
// PushAsOperator is the one host git that keeps the operator's settings. It pushes one branch of the repository at
// gitDir to remote (a remote's name or an address), with hooks off, no submodules and no force.
func PushAsOperator(ctx context.Context, gitDir, remote, branch string, stderr io.Writer) error
```

Its arguments are fixed:
`-c core.hooksPath=/dev/null push --no-verify --no-recurse-submodules --no-follow-tags <remote> refs/heads/<branch>:refs/heads/<branch>`.
Its environment is the process's without the variables that `git rev-parse --local-env-vars` lists, `GIT_CONFIG_COUNT`
among them, which the usage text says. `TestOnlyPushUsesTheOperatorsSettings` reads Odin's source and fails when another
function starts `git` without `env()`. The fetch from the copy names the path that `GitDirOf` of T008 gives. The tests
that push use the fake sandbox driver, so that the ledger has a `sandbox_up`. `--address` is written into the entry's
`address`; the next `Deliver` then makes the umbrella's commit with it.

As built, the first part is the push. It works for a run that waits too, for what is delivered of it. `PushAsOperator` takes
an `OperatorPush`, which has the folder that git runs in as well, since a remote can have a path from the top of the working
tree. It pushes the commit by its id and not the local branch, so a branch that moves while git asks for a password changes
nothing. `GIT_NAMESPACE` is taken out too, and the hooks that a config names are off. The hooks of a remote that is a
folder on the same machine are that repository's own. A folder in `push/` is `<run-id>-<digits>`, and `ygg doctor` prints
the `rm -r` for one that was left. A ledger that is gone or cannot be read counts as that of a run with no sandbox. Each
stretch of a ledger is judged for itself, from where the run started, went on or changed its config to the next: one with
a session needs a `sandbox_up`, or the line that says that the sandbox did not start, also because its config broke a
hardening rule.

Left, and why:

- `--address`, and the push of created repositories. A run that builds new software goes on creating repositories, on this
  machine only, so the option stays in the plan. It is built with the work on a single repository. It is refused until the
  run is done, since it changes the umbrella's branch, and a run that waits has not delivered the umbrella yet. Until then a
  created repository is not pushed, and nor is an umbrella whose branch points at one. Their lines have the commands to do
  it by hand.
- `--record`. It is built with T017, whose script is the one that uses it. A person who runs `ygg run push` needs no record:
  the push writes it.

## run-copy-T016: the report goes on the delivered branch

- **Acceptance criteria:**
  - [ ] `ygg run report <id> --commit` adds one commit to the umbrella's `ygg/<id>` with `docs/runs/<id>.md` alone, and
        the operator's working tree and index do not change. When the run changed no document, the branch is made at the
        start commit. `delivery.json` then holds the new commit, `ygg run push` pushes it, and `ygg run rm` lets the run
        go.
  - [ ] It is refused, with nothing written to the repository, for a run that is not done, one that still has a
        `pending` entry after the command tried to deliver it, a branch that is checked out in a worktree, and a branch
        that was moved or removed.
  - [ ] **Report, then retry:** after a report and a retry that lands more and publishes a document, the umbrella's
        branch has three commits in one line, and `docs/runs/<id>.md` is there with the same bytes. A second report
        changes it.
  - [ ] A kill after each step of the report's delivery, then the same command again: it exits with 0, and the branch
        has one commit with the report. `ygg run resume` in its place ends the same way.
  - [ ] **Hostile:** with the plant of R31 in the copy before the command, there is no mark.
  - [ ] For a run in place the tests of today pass.
- **Named test:** `internal/cli/report_copy_test.go`: `TestReportOnTheDeliveredBranch`, `TestARetryKeepsTheReport`,
  `TestReportAfterAKill`, `TestReportIgnoresAHostileCopy`, `TestReportRefusals`
- **Shown by:** `go test ./internal/cli -run TestReport`
- **Proves:** R23, R14 (the report), and R31 for the report
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-copy-T015

### What the plan says

The commit is made in the copy by the same function as the umbrella's in T012, with one more file, and `Deliver` puts it
on the branch. The command calls `Deliver` once before, for what is `pending`. So no commit of the branch is ever
missing in the copy.

## run-copy-T017: `ygg-run-prs.sh` reads the delivery

- **Acceptance criteria:**
  - [ ] Given a run id, phase 1 pushes `landed` of each entry of kind `leaf` to its `address`, as
        `backlog/<item>-<run-id>`, and opens the pull requests as today. A `kept` leaf works the same. A created
        repository with no address, and a run with a `pending` entry, are refused before any push.
  - [ ] Phase 2 takes the documents from the umbrella's delivered branch, and the pointers from the merge commits. Main
        that moved meanwhile stays, and a clash is refused: the cases of today, on the new fixture.
  - [ ] After each push that arrived the script calls `ygg run push <id> --record <path>=<landed>`, and after phase 2
        the same for `.`, when the umbrella has an entry. A push that the remote refused is not recorded. A record that
        fails is a warning with the command to type, since the push arrived.
  - [ ] **It checks for itself,** with no `ygg` that parses the file. Each of these ends with exit code 2 before any
        push: a version 2; the `run` or a `branch` of another run; a path or a key that stands twice; a `landed` that is
        short or all zeros; an address with `ext::`, with a leading `-`, with another scheme, or with a user part and no
        ssh. The message names the entry and not the address.
  - [ ] **No address:** a leaf that landed and has no `address` ends the script with exit code 2 before any push, also
        when the other leaves have one. The message names the leaf and `ygg run push <id>`. With no entry for the
        umbrella, phase 2 takes the `origin` of the umbrella's copy, and refuses when there is none.
  - [ ] An operator's repository that borrows objects does not stop the script, since every object is read from the
        copy. Nor does an operator's checkout that is gone.
  - [ ] The hostile cases of T003 pass on the new fixture, and so do its cases on a program that the lint config names.
        The script still lints nothing. A folder of the old form still works.
  - [ ] The row of the script in the company's `AGENTS.md` says the new form.
  - [ ] The script writes its own files (`prs.txt`, the bodies) beside the brief, and never into the copy.
- **Named test:** `scripts/tests/ygg-run-prs.test.sh`: "phase 1 reads delivery.json", "a kept leaf is pushed from the
  copy's git folder", "phase 2 takes the umbrella's delivered branch", "each push is recorded", "a delivery.json of
  another form is refused", "a leaf with no address is refused before any push"
- **Shown by:** `scripts/tests/ygg-run-prs.test.sh`
- **Proves:** R26
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** run-copy-T003 (merged), T015, T024

### What the plan says

A work folder of the new form holds `brief.md` and `run-id.txt`; the script asks `ygg view status` for the folder of the
records. The functions `take` and `push_clean` of T003 are used as they are. `take` gets the leaf's git folder in the
copy, `<folder>/.git/modules/<name>`, by the name that `leaf_of` reads, and not `git_dir`, since it refuses a folder
that borrows. For the umbrella it gets the copy's `.git` and the entry's `landed`, which `refs/ygg/<id>/umbrella` holds.
The script does not use `ygg run push` to push, since the bot pushes, not the operator.

`delivery.json` is read once, by `python3 -I` with a hook that refuses a key that stands twice, which `jq` would pass
over. It prints the fields that the script uses, each checked. `git_dir` is not one of them. An address that only the
operator's git understands is why a leaf can have none (R16), and the bot could not use it.

## run-copy-T018: `ygg-backlog-run.sh` stops cloning

- **Acceptance criteria:**
  - [ ] The script starts no `git clone` and no `git commit`. The fake `ygg` gets
        `run --project <checkout> --from <pin> --config <file> --graph voluspa/change --brief <file>`
        and no `--disposable-clone`. The pin is the one at the company umbrella's `origin/main`, as last fetched.
  - [ ] The checkout is that of `--yggdrasil`, else `products/yggdrasil` of the script's own umbrella. In a worktree
        where that folder is empty, the script exits with 2, prints `git submodule update --init products/yggdrasil`,
        and the main checkout has no new ref. With a pin that was not fetched it exits with 2 and prints the
        `git fetch`. After the printed command the same call starts the run, with no leaf checked out.
  - [ ] `scripts/tests/run-in-place.test.sh` no longer asks this script for the flag, and passes. The row of the script
        in the company's `AGENTS.md` says the new form.
  - [ ] The work folder holds `brief.md`, `run.txt` and `run-id.txt`. The brief is read from the pinned commit, and not
        from the working tree.
  - [ ] `--source`, `--ref` and `--ygg-ref` exit with 2 and name `--from`. The exit codes of `ygg` pass through as
        today. For exit code 1 the last line says that the run failed, or that it is done and not delivered, with
        `ygg run resume <id>`, as `ygg view status` has it.
- **Named test:** `scripts/tests/ygg-backlog-run.test.sh`: "nothing is cloned", "the run starts at the company's pin",
  "an empty checkout is refused, and the main one is left alone", "a flag that went names the one to use",
  "a run that is not delivered is not called failed"
- **Shown by:** `scripts/tests/ygg-backlog-run.test.sh`
- **Proves:** R27
- **Layer:** the company umbrella
- **Size:** S
- **Depends on:** run-copy-T004, T017

### What the plan says

`backlog-brief.py` takes a folder, so the script gives it a `git archive` of the pin in a folder of its own. The mode
`--backlog` of Yggdrasil's change smoke reads both forms since T004, so it works before and after this task.

## run-copy-T019: the company's other tools find the records

- **Acceptance criteria:**
  - [ ] `ygg-gate-send.sh`, `ygg-gate-pack.py`, `ygg-clean.sh`, `ygg-proof-run.sh`, `ygg-smoke-pi.sh` and
        `impeccable-judging.sh` work on a run in a copy, from its id, and on a run in place, as their tests show with a
        fake `ygg view status`. No one of them holds the text `.factory/runs`.
  - [ ] `ygg-proof-run.sh` and `ygg-smoke-pi.sh` start their runs without `--disposable-clone`, with `YGG_HOME` in their
        own folder, whose `config.yaml` names that folder as the work folder. The list of T005's test loses these two.
  - [ ] The rows of these scripts in the company's `AGENTS.md`, and the skill `ygg-gates`, name the run by its id and no
        folder of its records.
  - [ ] `ygg-clean.sh` cleans after a copy of a project under its folder, and still never touches a live run.
- **Named test:** a case "a run in its copy" in the test file of each script
- **Shown by:** `for t in ygg-gate-send ygg-gate-pack ygg-clean ygg-proof-run ygg-smoke-pi impeccable-judging; do
  scripts/tests/$t.test.sh; done`
- **Proves:** R28
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** run-copy-T024

### What the plan says

One helper, `run_folder ID [PROJECT]` in `scripts/ygg-run-folder.sh`, reads the line `folder:` of `ygg view status`. The
Python scripts call `ygg` themselves for the same line.

## run-copy-T020: the experiments work on copies

- **Acceptance criteria:**
  - [ ] `experiment-frozen-task.sh` freezes a source run that worked in a copy: `project/` of the frozen folder is the
        whole copy, `copy.json` included, and the folder of today's form still loads.
  - [ ] `experiment_thaw.py` gives a cell that `ygg run resume --project <cell> <id>` takes as a run in place. After the
        cell is done, the project named in its `copy.json` has no `ygg/<id>`. The test uses a real `ygg` with scripted
        agents when one is on `PATH`, and is skipped with a message when not.
  - [ ] `experiment-frozen-task.sh` and `experiment-retro.py` start their runs without `--disposable-clone`, with
        `YGG_HOME` in their own folder. The list of T005's test is then empty.
  - [ ] `experiment_advance.py`, `experiment_engine.py`, `experiment-freeze.py`, `experiment-retro.py` and
        `experiment-retro-copy.py` read the records of both forms.
- **Named test:** `scripts/tests/experiment-thaw.test.sh`: "a thawed copy never delivers"; a case "a source run in its
  copy" in `experiment-frozen-task.test.sh`, `experiment-advance.test.sh`, `experiment-engine.test.sh`,
  `experiment-freeze.test.sh`, `experiment-retro.test.sh` and `experiment-retro-copy.test.sh`
- **Shown by:** `for t in scripts/tests/experiment-*.test.sh; do "$t"; done`
- **Proves:** R28
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** run-copy-T019

## run-copy-T021: Yggdrasil's scripts work on copies, and the smoke of step 1

- **Acceptance criteria:**
  - [ ] No script of `scripts/` passes `--disposable-clone`. Each smoke sets `YGG_HOME` in its own folder and reads the
        records through `ygg view status`. The test of T004 is turned round: it fails when a script holds the flag or
        the text `.factory/runs`.
  - [ ] `ygg-smoke-change.sh --nested` runs a project that is a submodule of a made-up company in a folder
        `Example Studio 100% real`, whose `origin` ends in `studio 100% real.git`, with an uncommitted file on another
        branch, a default branch `trunk` and no `root: true`. It prints PASS for: the same `git status` before and
        after; `ygg/<id>` in the leaf and in the umbrella, the second with no old pointer; `trunk` not moved; no mount
        from the checkout in `podman inspect` of any container, each by its id, since a name can come twice; the push to
        two bare remotes.
  - [ ] `ygg-smoke-change.sh --kill` ends `ygg` and the container in the task, and `ygg run resume` from another folder
        ends the run.
  - [ ] `--backlog` passes with T017 and T018, and no longer knows the old form. Every other smoke that costs nothing is
        run once on a real engine, and the pull request lists its last line.
- **Named test:** `scripts/tests/run-in-place.test.sh`, turned round; a case for each new mode in
  `scripts/tests/ygg-smoke-change.test.sh`; `scripts/tests/ygg-evidence.test.sh`: "a run in its copy"
- **Shown by:** `scripts/ygg-smoke-change.sh --nested`, then `--kill`, each ending in `smoke-change: PASS`
- **Proves:** R28; the success criteria of the proposal that need an engine, for step 1
- **Layer:** the yggdrasil umbrella
- **Size:** L, as two pull requests: one for the helper and the change smoke, one for the other scripts
- **Depends on:** run-copy-T015, T018

## run-copy-T022: the flag `--disposable-clone` goes

- **Acceptance criteria:**
  - [ ] `ygg run --disposable-clone` exits with 2, and the usage text does not hold it.
  - [ ] A run in place that the parent commit's `ygg` started, and that waits at a gate, is approved and finished in
        place. Old index lines with `disposable` are read, and `ygg run rm --level clone` still removes such a clone.
  - [ ] `ygg run` no longer asks the check of T007: with no `--config`, an ignored and a changed `factory.yaml` in the
        project are used, and `config: <path>` names the file. `run rm`, `run clean --workspace` and `view status` still
        ask it, and their tests of T007 pass unchanged.
  - [ ] Started in a run's copy, in its project's folder or in a leaf's, with a `factory.yaml` there and no `--config`,
        `ygg run` exits with 2 and names the file and `--config`, also when the file is committed. The work folder's
        file is not read. With `--config` the file that it names is used.
  - [ ] No file of either umbrella's `scripts/` holds the flag: the pull request gives the output of the search.
- **Named test:** `internal/cli/run_copy_test.go`: `TestDisposableCloneIsGone`, `TestARunInPlaceIsFinishedInPlace`, in
  place of `TestDisposableCloneWorksInPlace`; `internal/cli/run_config_test.go`: `TestRunTakesNoConfigFromACopy`, in
  place of `TestRunTakesOnlyACommittedConfigOfTheProject`, whose cases of the check move to
  `internal/run/committed_test.go`: `TestCommittedConfig`
- **Shown by:** `go test ./internal/cli ./internal/run`
- **Proves:** R30, R11, R3 (from T022 on)
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** run-copy-T016, T019, T020, T021

### What the plan says

The tests of Odin that start a run in place through the command line move to copies, or call `run.Start`, which still
takes any project. The fixture `run.json` of T024 stays.

A folder lies in a run's copy when it is at or below a folder that the `copy.json` beside it names, as `internal/tree`
reads it since T008.

## run-copy-T023: the documents of step 1

- **Acceptance criteria:**
  - [ ] The pages of R30 say what R30 asks for, and none of them asks for `root: true`, a clean checkout or
        a branch `main`. The page on requirements has a list of what a copy leaves out.
  - [ ] The v0 spec's §3.1, §3.3 and §4 agree with R7 to R14. The pointers of Gungnir and Odin are at the merged
        commits.
  - [ ] They say how a run ends: the text and the exit codes of R16, `done, not delivered`, and `ygg run resume` for it.
  - [ ] They say that two runs of one project can go on at once, each in its own copy. The cap for a day can be passed
        by what the sessions that already run may still cost, and one run can have several open.
  - [ ] They say when a copy may go (R24): what keeps it, that squash-merged work does not, that its single commits then go
        with the copy, and the limits that R24 names.
  - [ ] B-587 is marked done in `docs/2-engineering/backlog.md`, and B-580 too when `ou-0mo.5.1` is merged; else its
        status says what is left.
  - [ ] A person follows the runbook once on a throwaway project, from `ygg init` to a merged branch, and the pull
        request says what they had to look up.
- **Named test:** none; `pre-commit run --all-files` passes.
- **Shown by:** `pre-commit run --all-files`
- **Proves:** R30, its part on documents
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** run-copy-T022
