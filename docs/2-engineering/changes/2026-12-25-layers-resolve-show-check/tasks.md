---
title: "ygg resolves, shows and checks the layers tasks"
status: proposed
date: 2026-12-25
related: ["delta.md", "proposal.md"]
---

**Goal:** one command shows what binds a repository, every repository's lint checks it against the layers above, and
the company's checker script is gone.

**Approach:** Gungnir gains the file, then the checks, then the fetch, then the chain, then the check from above, then
the command, and gets its first tag. Odin uses it. The hierarchy files land from the top of the tree down, each with
its hook. The daily check starts when every file is there. The script goes last.

**Spec:** [the proposal](proposal.md), [the delta](delta.md) (R1 to R25), and the
[layers design](../../../1-product/design/2026-12-23-layers-design.md) §5.2, §5.3 and §5.6 to §5.9.

**How it is built:** outside the factory, one pull request for each task and repository, in the order below. A task
with code writes its named test first and sees it fail on the parent commit. The commands of a leaf are
`go test ./...` and `go vet ./...`; a script's test is the file named in its task.

## Constraints of every task

- No test uses the network or the operator's git settings. A test sets `HOME`, `GIT_CONFIG_GLOBAL` and
  `GIT_CONFIG_NOSYSTEM`, and unsets `GITHUB_REPOSITORY` and `GITHUB_SERVER_URL`.
- The check's logic is tested against a tree in memory. Only the tests of the fetch run git, on bare repositories in a
  temporary folder.
- The script and its hook keep working at every step until T020.
- No edit of a list of guarded paths removes an entry.
- A task that says **guarded** touches a path that a `guardrails.yaml` or a baseline guards, or a guardrail itself.
  Its pull request says so in its first line, for the person who approves it.
- Every top-level test in Odin's `internal/cli` starts with `t.Parallel()` or carries `// serial: <why>`.
- A behaviour change carries its lines of the leaf's architecture page in the same pull request.

## Review focus

Inputs that the delta implies and that are most likely to bite. Each has its test in the task named.

1. An address that git would run as a program, or that holds a password (T002).
2. A key that is there twice, a date with quotes, and `14` beside `14.0` (T003, T004).
3. A hook's `GIT_DIR` and `GIT_INDEX_FILE` that point at the repository being committed (T005).
4. An operator's `insteadOf` that turns an `https` address into another transport (T005).
5. `--parent` with the same path on another host (T006).
6. A repository that lists itself, two that name each other, and one that two layers list (T006, T007).
7. A changed rule in the working tree of a layer, which only a repository two levels below breaks (T007).
8. `.ygg` replaced by a symbolic link, in a repository with no `guardrails.yaml` (T010).

## Cases of the script's test that end

`scripts/tests/check-standards.test.sh` has 59 cases. These have no Go test with the same verdict, and this is why:

| Case | Why it ends |
| --- | --- |
| cli: a leaf drops a level | The chain comes from `parent:`. T006 tests a dropped `parent:` instead. |
| cli: no `## Standards` section | The check does not read `AGENTS.md`. |
| cli: a chain link in the wrong form | The same. T002 tests the form of an address instead. |
| cli: a child with no AGENTS.md at its pin | The same. T007 tests a child with no `hierarchy.yaml` at its pin instead. |
| cli: a root without `root: true` | No root is named. The top is the repository with no `parent:`. |
| cli: a child path that is not a string | The check does not read `umbrella.yaml` (R4). |
| cli: a repo listed nowhere | With a `parent:` it is an error now (R5), and without one it is the top of its own tree. |

Three more change a part of their verdict: "an umbrella and its children" (a child that cannot be read is named, and
is no pass), "a submodule umbrella.yaml does not list" (it is checked from above now), and "scope typo" (an error with
`--children`, R8). T003 to T008 keep the other 49, under names that a reader finds from the script's.

## layers-resolve-show-check-T001: the spike of the hook in GitHub's lint

- **Acceptance criteria:**
  - [ ] A branch of Gungnir holds `cmd/layers`, which prints one fixed line, and a `.pre-commit-hooks.yaml`. A draft
        pull request in Gungnir runs the hook in `lint` at the pushed commit of that branch.
  - [ ] Written down: whether Go is on the runner and which version, whether another one was downloaded and from
        where, the time of the hook's build with an empty cache, and the time of the whole `lint` with and without the
        cache of hook environments.
  - [ ] The same with `language_version` set to Gungnir's Go version in the hook's file, and which of the two forms
        T008 uses.
  - [ ] The hook runs on a machine with Go and on one without, or in a container without it, and the difference is
        written down.
  - [ ] **What stops the work:** the hook cannot be built on GitHub's runner; its first build takes more than three
        minutes; or a cached run takes more than 20 seconds.
        The two limits are the author's. The script took 2.9 to 6.8 seconds on one machine. Then
        no other task starts, and the founder decides how the check reaches a repository's lint.
  - [ ] **The second proof:** the git commands of T005, typed by a person who has the access, fetch one file of a
        private repository over `https` through that person's credential helper, with no question at the terminal. When
        it fails, T005 does not start, and the founder decides again on the fetch.
- **Requirement:** R16, and R13 for the second proof
- **Named test:** none; this task writes no code that stays. Its proof is a part Measured in the proposal, with the
  date and the commands. The draft is closed and its branch removed.
- **Shown by:** the log of the two `lint` runs
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** a small private repository, which the founder makes or names, for the second proof alone

### What the plan says

`pre-commit` builds a Go hook with `go install ./...` in a clone of the hook's repository. With a `go` on the path it
uses that one, and Go may then fetch the version that `go.mod` asks for. With none, or with `language_version`,
`pre-commit` downloads Go itself. Gungnir asks for Go 1.26.0, and the runner's own version is not known here.

## layers-resolve-show-check-T002: Gungnir reads the hierarchy file

**Guarded:** `schema/**`.

- **Acceptance criteria:**
  - [ ] The three files `version: 1`; that with a `parent`; and that with a `parent` and two `children` load, and the
        fields hold the addresses.
  - [ ] `version: 2`, no version, an unknown key, `parent: ""`, `children` as a map and an address there twice (once
        with `.git`) are each refused, with the file and the key in the message.
  - [ ] Each address of the scenario of R2 is refused as `parent` and as an entry of `children`. So are
        `https://host`, `https://host/`, `https://host/a/../b`, `https://host/a?b`, `https://host/a#b`, one with a line
        break and `ssh://me:word@host/a`. No message holds `word`.
  - [ ] `https://GitHub.com/A/B.git`, `ssh://git@github.com/a/b/` and `https://github.com/a/b` are the same
        repository. `https://git.example/A/b` and `https://git.example/a/b` are not.
  - [ ] `ParseRemote` takes `git@github.com:a/b.git`. `../b.git` resolved against `https://github.com/o/a` is
        `https://github.com/o/b`.
  - [ ] A `hierarchy.yaml` that is a link, and one below a `.ygg` that is a link, is refused.
- **Requirement:** R1, R2
- **Named test:** `schema/hierarchy_test.go`: `TestHierarchyLoads`, `TestHierarchyRefuses`,
  `TestAddressRefuses`, `TestSameRepository`, `TestRemoteAddresses`, `TestHierarchyThroughALink`; `hierarchy` in
  `otherReaders` of `schema/contract_test.go`
- **Shown by:** `go test ./schema -run 'Hierarchy|Address|SameRepository|Remote'`
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** layers-resolve-show-check-T001

### What the plan says

```go
// schema/hierarchy.go
const (
	GuardrailsFolder = ".ygg/guardrails"
	HierarchyFile    = GuardrailsFolder + "/hierarchy.yaml"
)

type Hierarchy struct {
	Version  int       `yaml:"version"`
	Parent   *Address  `yaml:"parent,omitempty"`
	Children []Address `yaml:"children,omitempty"`
}

func ParseHierarchy(file string, data []byte) (*Hierarchy, error)
func LoadHierarchy(dir string) (*Hierarchy, error) // a missing file wraps fs.ErrNotExist

// Address is where a repository is. Same compares what names it, not how it is written.
type Address struct{ /* scheme, user, host, path */ }

func ParseAddress(s string) (Address, error)                // the forms of hierarchy.yaml
func ParseRemote(s string, base Address) (Address, error)   // those of .gitmodules and of origin too
func (a Address) Same(b Address) bool
func (a Address) Name() string                              // the last segment, as the messages use it
```

## layers-resolve-show-check-T003: Gungnir checks the rules and the data of a chain

- **Acceptance criteria:**
  - [ ] The script's eleven cases of `rules`, and its twelve of `data`, are cases of the two tables, with the same
        fixtures and verdicts. The three that read the real files read copies in `testdata`.
  - [ ] The messages name the file, the line or key, and the layer, as in: `guarded: drops standards/** from top`,
        `images.min_age_days: 7 loosens 14 (top)` and `duplicate rule ID OU-AA-01 (also in top:standards/a.md:1)`.
  - [ ] `14` and `14.0` are equal, `14` and `"14"` are not, and `true` is no number.
  - [ ] A file with a key twice, one that is not UTF-8, one of more than 1 MiB and one that is a link are each one
        problem that names the file, and the other files are still checked.
  - [ ] The merged data says, for each value and each entry of a list, which layer set it.
- **Requirement:** R6, R7
- **Named test:** `layers/rules_test.go`: `TestRules`; `layers/data_test.go`: `TestData`, `TestDataThreeLevels`,
  `TestDataNumbers`, `TestMergedNamesTheLayer`; `layers/read_test.go`: `TestAFileThatCannotBeRead`
- **Shown by:** `go test ./layers`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** layers-resolve-show-check-T002

### What the plan says

```go
// Level is one repository of a chain, as the check reads it: from a working tree, or from a fetched commit.
type Level struct {
	Name  string         // the repository's last segment, such as odin
	Addr  schema.Address // the zero value when it is not known
	Files Files          // the regular files the check reads, by path from the repository's top
	At    string         // the commit; empty for a working tree
}

type Problem struct {
	Level, Where, Message string
	Warning               bool
}

func checkRules(chain []Level) (map[string]Rule, []Problem)
func checkData(chain []Level) (Merged, []Problem)
```

The functions are ports of `check_rules`, `check_data`, `_compare` and `_merge`; keep their order, so that a reviewer
can lay the two side by side. The YAML goes through a `yaml.Node`, which keeps what a scalar is.

## layers-resolve-show-check-T004: Gungnir checks the exceptions of a chain

- **Acceptance criteria:**
  - [ ] The script's cases of `exceptions` are cases of the table, with the same verdicts, but for the scope.
  - [ ] `expires: 2026-12-22` and `expires: "2026-12-22"` cover the whole of that day in UTC, and not the next.
  - [ ] An expired record is an error when its holder is checked, a warning for `odin` in its scope, nothing for a
        repository outside it, and a warning when a layer above checks the holder.
  - [ ] With the tree below known, `scope: [odinn]` is an error, and so is a name that two repositories have. Without
        it, `[odinn]` in the checked repository's own record gives one warning that names `--children`, and in a record
        of a layer above it gives nothing.
- **Requirement:** R8
- **Named test:** `layers/exceptions_test.go`: `TestExceptions`, `TestExceptionDays`, `TestWhoAnExpiryStops`,
  `TestScope`
- **Shown by:** `go test ./layers -run 'Exception|Expiry|Scope'`
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** layers-resolve-show-check-T003

## layers-resolve-show-check-T005: Gungnir reads a layer with git

- **Acceptance criteria:**
  - [ ] From a bare repository, the head of a default branch named `trunk` and a commit given by its ID are read. The
        files are those of `standards/`, `.ygg/guardrails/`, `.gitmodules` and `.pre-commit-config.yaml`, and no
        object of another file is in the temporary folder.
  - [ ] With an `insteadOf` in the operator's settings that turns the address into `ext::`, or into `file://`, the
        fetch fails and nothing ran. A credential helper of those settings is asked.
  - [ ] A layer whose `.gitattributes` names a filter that the operator's settings define: the filter did not run. A
        hook of the operator's `init.templateDir` did not run.
  - [ ] With `GIT_DIR` and `GIT_INDEX_FILE` set to another repository, that repository's index and config are the
        same bytes afterwards.
  - [ ] The environment that git got has none of the three credential variables, nor what the answer to q2 of the
        delta adds, and has `HOME`.
  - [ ] A git that never ends is stopped at the limit with its child, and the refusal names the repository. A
        `ssh` that opens `/dev/tty` gets none.
  - [ ] A missing repository, a missing commit and a password in the address: one line, with the repository, git's
        reason and no password.
  - [ ] A link below `standards/`, 1,001 files, and 11 MiB are each a problem that names the repository. A submodule
        at `standards/x` is left out.
  - [ ] The temporary folder is gone after a success, a failure and a cancelled context.
- **Requirement:** R13
- **Named test:** `layers/git_test.go`: `TestReadAtHeadAndAtACommit`, `TestOnlyWhatIsRead`, `TestTransports`,
  `TestNothingOfALayerRuns`, `TestTheCallersRepositoryIsUntouched`, `TestTheEnvironment`, `TestTheLimit`,
  `TestAFailureNamesTheRepository`, `TestTooMuch`, `TestTheFolderGoes`
- **Shown by:** `go test ./layers -run 'Read|Transports|Runs|Untouched|Environment|Limit|Failure|TooMuch|Folder'`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** layers-resolve-show-check-T003, the second proof of T001, and the answer to q2

### What the plan says

```go
// Source reads one repository. The tests of the checks have one in memory; this task's reads with git.
type Source interface {
	Read(ctx context.Context, a schema.Address, commit string) (Level, error) // commit "" is the head
}
```

In a new bare repository: `fetch --depth 1 --filter=blob:none --no-tags origin HEAD` (or the commit), `ls-tree -r -z -l`,
then one `fetch` of the IDs of the wanted blobs that are missing, then `cat-file --batch` with `GIT_NO_LAZY_FETCH=1`.
Measured on 2026-12-25 on the public repositories `ouroboric`, `yggdrasil` and `odin`: about 0.6 and 0.4 seconds for the
two fetches. `GIT_ALLOW_PROTOCOL=https:ssh` wins over the operator's settings. `core.hooksPath` is `/dev/null`, and git
starts in a session of its own, so nothing below it has a terminal. The allowed transports are a field that the tests
set, because they fetch over `file`. The variables that tie git to a repository are those that
`git rev-parse --local-env-vars` prints, with the script's list as the least.

## layers-resolve-show-check-T006: Gungnir works out the chain and checks the link

- **Acceptance criteria:**
  - [ ] A tree in memory of three levels, started from the leaf's folder alone, gives the chain from the top down.
  - [ ] Two repositories that name each other, one that names itself, and a chain of 101 are refused with their names.
        A layer in the middle that cannot be read: exit code 2, its address, and no other problem.
  - [ ] A parent that lists the repository as a submodule, or under `children:`, or as both, passes. One that has it
        only at `standards/x` does not. One that does not list it is a problem that holds the line
        `- https://github.com/org/leaf`.
  - [ ] `--parent org/mid`: passes with that parent; a problem that names `org/mid` and `none` with no file and with
        no `parent:`; a problem that names both with another repository, and with the same path on another host.
        `org`, `org/mid/x`, `https://github.com/org/mid` and an empty value are bad usage.
  - [ ] With a parent: no code owners file, one with no line for the folder, and one whose last such line has no
        owner give one warning. `* @org/team`, `/.ygg/ @org/team` and `.ygg/guardrails/ @org/team` give none. A file in
        `docs/` is not read when `.github/` has one. With no parent, none of them warns.
  - [ ] The repository's address comes from the flag, then `GITHUB_REPOSITORY` with the host of `GITHUB_SERVER_URL`,
        then `origin`. With a parent and
        none of them: exit code 2. With no parent: no address is asked for.
  - [ ] The working tree of the checked repository is read, with a file that is not committed yet.
- **Requirement:** R3, R4, R5, R9, R10
- **Named test:** `layers/chain_test.go`: `TestChain`, `TestChainRefuses`, `TestAChildIsListed`, `TestParentFlag`,
  `TestIdentity`, `TestTheWorkingTree`; `layers/codeowners_test.go`: `TestCodeOwners`
- **Shown by:** `go test ./layers -run 'Chain|Listed|Parent|Identity|WorkingTree|CodeOwners'`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** layers-resolve-show-check-T004, layers-resolve-show-check-T005

### What the plan says

```go
type Options struct {
	Dir      string // any folder of the repository
	Repo     string // --repo
	Parent   string // --parent
	Children bool   // --children (T007)
	Source   Source
	Now      time.Time
}

type Result struct {
	Chain    []Level
	Rules    []Rule // in the order of the chain
	Data     Merged
	Problems []Problem
	Below    []Level // with Children
}

// Resolve reads the chain and checks it. The error is one that stops the check: exit code 2.
func Resolve(ctx context.Context, o Options) (*Result, error)
```

## layers-resolve-show-check-T007: Gungnir checks the tree below a layer

- **Acceptance criteria:**
  - [ ] From the top of a tree of three levels, each repository below is named once with `ok`, two levels down too.
  - [ ] A child with no `parent:`, with no file, or with another parent is a problem that names the child. The rest of
        its checks go on, with the chain by which it was found.
  - [ ] A list entry added to the top's working tree is a problem for the repository two levels down that lacks it,
        and is reported once.
  - [ ] An expired record of a child is a warning from above, and an error in the child's own check.
  - [ ] A submodule whose pinned commit loosens a rule is a problem that holds the commit, also when its head is
        sound. When the two commits are one, it is read once. A submodule with no commit in the index is a problem, and
        so is a child with no `hierarchy.yaml` at its pin.
  - [ ] A child that cannot be read is named, the others are checked, and the exit code is 2; with a problem beside
        it, 1.
  - [ ] A repository that two layers list, and a layer that lists one of those above it, are problems, and the walk
        ends.
  - [ ] A child whose `check-layers` hook has no `--parent`, or that of another layer, is a problem that holds the
        wanted argument. `--parent=org/mid` and the two words `--parent`, `org/mid` both pass. A layer that is not on
        `github.com` is left out.
  - [ ] A child with no such hook gives what the answer to q1 of the delta says.
- **Requirement:** R11, R12
- **Named test:** `layers/children_test.go`: `TestTheTreeBelow`, `TestALostLink`, `TestARuleTwoLevelsDown`,
  `TestAnExpiryBelow`, `TestThePins`, `TestAChildThatCannotBeRead`, `TestFoundTwice`, `TestTheHookOfAChild`
- **Shown by:** `go test ./layers -run 'Below|Link|Levels|Pins|Child|Twice'`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** layers-resolve-show-check-T006, and the answer to q1

## layers-resolve-show-check-T008: Gungnir's command, its hook and its first tag

- **Acceptance criteria:**
  - [ ] `layers check` prints the lines of R15, and exits 0, 1 and 2 as it says. No argument, an unknown word, an
        unknown flag and two folders are bad usage: exit 2, and the usage on standard error.
  - [ ] The last line holds the chain with 0 problems, with one, and for a repository with no parent (its own name).
  - [ ] A heading, a file name and an exception that hold an escape character, a line break or U+202E are printed as
        `\u....`.
  - [ ] The script's cases of `cli` that do not end (the table above) pass against the built command, on a tree of
        bare repositories.
  - [ ] Two repositories with names of their own, no umbrella and no submodule: the upper holds a baseline and lists
        the lower. The lower passes, and fails when it loosens the baseline.
  - [ ] `pre-commit try-repo <gungnir> check-layers` in a scratch repository shows the last line of a check that
        passed, and its warnings.
  - [ ] The architecture page has the part "Layers", and "Depends on" names git.
- **Requirement:** R14, R15, R16
- **Named test:** `cmd/layers/main_test.go`: `TestUsage`, `TestLinesAndExitCodes`, `TestTheScriptsCases`;
  `layers/print_test.go`: `TestPrintedText`; `docs_test.go`: `TestTheArchitecturePageNamesTheLayers`
- **Shown by:** `go test ./cmd/layers ./layers .`, then `git ls-remote --tags origin v0.1.0`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** layers-resolve-show-check-T007

### What the plan says

```yaml
# .pre-commit-hooks.yaml; language_version as T001 found
- id: check-layers
  name: Check the layers above this repository
  entry: layers check
  language: golang
  pass_filenames: false
  always_run: true
  verbose: true
```

`verbose` is there because `pre-commit` hides what a hook that passed has printed. After the merge the founder pushes
the tag `v0.1.0` on the merged commit. No later task starts before the tag is there, T010 apart.

## layers-resolve-show-check-T009: `ygg layers check` and `ygg layers show`

- **Acceptance criteria:**
  - [ ] `ygg layers check` in a folder below the top of a repository gives the lines and the exit code of Gungnir's
        command, with `ygg layers:` in front. `--children` and `--parent` are passed on; `--repo` is refused.
  - [ ] `ygg layers show` prints the four parts of R18 for a chain of three, as a golden file: a rule stands under its
        layer, `images.min_age_days: 14` names the layer that set it, and an exception whose scope does not cover the
        repository is left out.
  - [ ] It prints `none` for an empty part, exits 0 with a broken rule and names `ygg layers check` then, and exits 2
        with nothing on standard output when a layer cannot be read.
  - [ ] Both work with no `factory.yaml` and no `YGG_HOME`, and leave `git status` as it was.
  - [ ] `ygg layers`, `ygg layers nope` and `ygg layers --help` answer as the other groups do. `command-schema.txt`
        has `layers show` and `layers check`, so 56 lines.
- **Requirement:** R14, R17, R18
- **Named test:** `internal/cli/layers_test.go`: `TestLayersCheck`, `TestLayersShow`, `TestLayersShowRefuses`,
  `TestLayersReadNoConfig`; new cases in `groups_test.go`, and the count in `TestCommandSchemaMatchesHelp`
- **Shown by:** `go test ./internal/cli -run 'Layers|Group|CommandSchema'`. T013 shows it on the real tree.
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** layers-resolve-show-check-T008 (the pin of Gungnir at the tag)

### What the plan says

A new file `internal/cli/layers.go` with `layersGroup`, made like `libraryGroup`. The tests put a `Source` in memory in
a field of `command`. The printing of a check is Gungnir's; that of `show` is Odin's.

## layers-resolve-show-check-T010: a run stops at a change to the hierarchy file

**Guarded:** `internal/guardrail/**` and `internal/engine/gates.go`. It adds a stop and takes none away.

- **Acceptance criteria:**
  - [ ] In a repository with no `guardrails.yaml`, a task that adds, changes, deletes or renames
        `.ygg/guardrails/hierarchy.yaml`, or adds another file in that folder, stops with the reason of R19. So does one
        that makes `.ygg` or `.ygg/guardrails` a link.
  - [ ] The same with a list that does not name the folder. With an entry that names it, the entry's reason is shown.
  - [ ] `.ygg/factory.yaml` alone does not stop.
  - [ ] `CheckPaths` stops at the same paths, with a list and without one.
  - [ ] The approval point's text names both kinds of guard, as R19 says.
  - [ ] The tests of today in `guardrail_test.go` pass unchanged.
- **Requirement:** R19
- **Named test:** `internal/guardrail/guardrail_test.go`: `TestTheHierarchyIsGuardedWithNoList`,
  `TestTheHierarchyIsGuardedBesideAList`, `TestAFolderReplacedByALink`, `TestTheDefaultsAreNotGuarded`,
  `TestCheckPathsGuardsTheHierarchy`; `internal/engine`: `TestTheGateNamesOdinsOwnGuard`
- **Shown by:** `go test ./internal/guardrail ./internal/engine`
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** layers-resolve-show-check-T002 (a pin of Gungnir that holds it)

### What the plan says

`Check` and `CheckPaths` return early when there is no list. They go on with an empty one instead, and `whyGuarded` adds
the built-in reason, as it does for `guardrails.yaml`. The paths are `schema.GuardrailsFolder`, what is below it, and
`.ygg` itself, which git names only when it is no folder. This task may land before T009, and it MUST land before T012.

## layers-resolve-show-check-T011: the company's hierarchy file

- **Acceptance criteria:**
  - [ ] The file has no `parent:` and lists `.github`, `mimir` and `ouroboric-packages`.
  - [ ] `layers check` in the company umbrella ends with `chain: ouroboric`.
  - [ ] The script's check passes as before.
- **Requirement:** R20
- **Named test:** none; the file is data. `TestHierarchyLoads` of T002 holds its form.
- **Shown by:** `pre-commit run --all-files`, and `layers check` built from Gungnir's tag
- **Layer:** the company umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T008

## layers-resolve-show-check-T012: Yggdrasil's hierarchy file, baseline and hook

**Guarded:** `standards/**`. It adds one entry to the baseline.

- **Acceptance criteria:**
  - [ ] The file names `ouroboric` as `parent:`. The baseline holds `.ygg/guardrails/**` and every entry of today.
  - [ ] `lint` runs `check-layers` with `--parent ouroboric-dev/ouroboric` beside `check-standards`. Both pass, and the
        last line names the chain `ouroboric > yggdrasil`.
  - [ ] With the `parent:` line taken out in a local copy, the hook fails and names `ouroboric-dev/ouroboric` and
        `none`.
  - [ ] With `.github/workflows/**` taken out of the baseline in a local copy, `ygg layers check` exits 1 and names
        the file, the entry and `ouroboric`.
  - [ ] The pointers of Gungnir and Odin are at the merged commits of T008 to T010.
- **Requirement:** R20, R21, R22
- **Named test:** none of its own; the hook is the test, and the third point is its failing case.
- **Shown by:** `pre-commit run check-layers --all-files`
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T009, layers-resolve-show-check-T010, layers-resolve-show-check-T011

## layers-resolve-show-check-T013: the eleven submodules of Yggdrasil

- **Acceptance criteria:**
  - [ ] Eleven pull requests with the same change: a `hierarchy.yaml` that names `yggdrasil`, and the hook with
        `--parent ouroboric-dev/yggdrasil`. `bifrost` gains the new hook and not the script's.
  - [ ] In each, the last line of the hook names the chain `ouroboric > yggdrasil > <name>`.
  - [ ] In a clone of `odin` alone, `ygg layers show` prints that chain, `OU-HV-02` under `ouroboric` and `YG-HV-01`
        under `yggdrasil`. `ygg layers check --parent ouroboric-dev/yggdrasil` exits 0. With no `parent:` line, with
        no file and with another repository as `parent:` it exits 1, and names the layer it wanted and the one it found.
  - [ ] No other file changes. The tests of each leaf pass, also those that list the files of the repository.
- **Requirement:** R20, R22
- **Named test:** none; as T012
- **Shown by:** `pre-commit run check-layers --all-files` in each, and one table of the eleven last lines
- **Layer:** the eleven submodules
- **Size:** S
- **Depends on:** layers-resolve-show-check-T012

## layers-resolve-show-check-T014: the four other children of the company

- **Acceptance criteria:**
  - [ ] As T013, for `asgard`, `.github`, `mimir` and `ouroboric-packages`, with `ouroboric` as the layer. The last
        line names the chain `ouroboric > <name>`.
- **Requirement:** R20, R22
- **Named test:** none; as T012
- **Shown by:** as T013
- **Layer:** the four repositories
- **Size:** S
- **Depends on:** layers-resolve-show-check-T011

## layers-resolve-show-check-T015: Yggdrasil checks its tree, and the design is put right

- **Acceptance criteria:**
  - [ ] The eleven pointers are at the merged commits of T013, and the hook's `args` gain `--children`.
  - [ ] The hook names each of the eleven with `ok`, at the head and at the pin.
  - [ ] With one pointer moved back to a commit from before T013 in a local copy, the hook fails and names that
        submodule and the commit.
  - [ ] §5.9 of the layers design says what R25 asks for, with the date, and nothing else in it changes.
- **Requirement:** R11, R22, R25
- **Named test:** none of its own; the hook is the test, and the third point is its failing case.
- **Shown by:** `pre-commit run check-layers --all-files`
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T013

## layers-resolve-show-check-T016: the company checks the whole tree

**Guarded:** `standards/**` and `products/yggdrasil`, whose move is a release.

- **Acceptance criteria:**
  - [ ] The pointers of `yggdrasil` and `asgard` are at the merged commits of T015 and T014. The baseline gains
        `.ygg/guardrails/**` and keeps its entries.
  - [ ] `scripts/testdata/check-standards/yggdrasil-baseline.yaml` gains the entry too, so the script's test passes.
  - [ ] The hook with `--children` names all sixteen repositories below with `ok`, and `check-standards` passes beside
        it. The time of both is in the pull request.
- **Requirement:** R20, R21, R22
- **Named test:** `scripts/tests/check-standards.test.sh`: "data ok (the real baselines)" fails before the copy of the
  test data is changed
- **Shown by:** `pre-commit run check-layers --all-files` and the test
- **Layer:** the company umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T014, layers-resolve-show-check-T015

## layers-resolve-show-check-T017: the daily check

**Guarded:** `.github/workflows/**`. The operator pushes the branch, since the bot cannot.

- **Acceptance criteria:**
  - [ ] `make check-layers` runs the hook `check-layers` of `.pre-commit-config.yaml` on the whole repository, and
        nothing else. A workflow calls it once a day and on demand, with `contents: read` and no secret, and its `run:`
        steps are only `make`.
  - [ ] A run by hand is green and names the sixteen repositories.
- **Requirement:** R22
- **Named test:** none of its own; the run is the proof. `actionlint` in `lint` checks the workflow's form.
- **Shown by:** `make check-layers`, and `gh run list --workflow layers.yml` through `as-bot.sh`
- **Layer:** the company umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T016

### What the plan says

The target takes the command from `PRE_COMMIT`, by default `pre-commit`. The workflow calls
`make check-layers PRE_COMMIT="pipx run pre-commit==4.6.2"`, the version of `lint.yml`, when the runner has `pipx`; this
task looks first. The workflow uses only actions that `lint.yml` uses, at the same commits, since the organisation
allows only listed ones.

## layers-resolve-show-check-T018: the scripts that write the hook

- **Acceptance criteria:**
  - [ ] `add-ci.sh --add layers --parent org/top` appends the piece with `--parent, org/top` and no mark. `--parent`
        without `--add` adds the piece. The piece without `--parent`, `--parent org`, and a mark in another piece: exit
        2 and nothing written.
  - [ ] `new-repo.sh` with a parent makes a first commit with the `hierarchy.yaml` and the hook, and prints the line
        for the layer above. With the config's `parent` and `--private` it writes neither, and with `--private
        --parent org/top` both. With a config that has no `parent` it does what it does today.
- **Requirement:** R23
- **Named test:** `scripts/tests/add-ci.test.sh`: "the layers piece names its parent", "the layers piece without a
  parent is refused"; `scripts/tests/new-repo.test.sh`: "a new repo names its layer", "a private repo gets no parent
  from the config"; `scripts/tests/repo-config.test.sh`: "parent has the form OWNER/NAME"
- **Shown by:** the three tests
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** layers-resolve-show-check-T011

### What the plan says

`repo-config.sh` refuses a key it does not know, so it learns `parent` here. Only the founder runs `add-ci.sh` and
`new-repo.sh`; their tests use the fakes of today.

## layers-resolve-show-check-T019: the comparison with the script

- **Acceptance criteria:**
  - [ ] A table in the proposal's part Measured has one line for each of the seventeen repositories: the commit, the
        script's verdict, the check's verdict and the date, all on one day. `bifrost` is run by hand with the script.
  - [ ] It also has the verdicts of both on five broken copies. Four are of `yggdrasil`: a dropped entry of the
        baseline, a rule ID used twice, a `Tightens:` with a weaker word, and an exception that has expired. One is of
        `odin`, with a baseline of its own whose `min_age_days` is 7.
  - [ ] Each pair agrees as R24 says. **What stops the work:** a pair that does not. Then the script stays until the
        difference is mended or the founder accepts it.
  - [ ] The table has the link of a green run of the daily check that its schedule started, and that names all
        sixteen.
- **Requirement:** R24
- **Named test:** none; this task writes no code. Its proof is the table with the commands.
- **Shown by:** the table
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T017

## layers-resolve-show-check-T020: the script's hook leaves the repositories

- **Acceptance criteria:**
  - [ ] Fifteen pull requests that take the hook `check-standards` out of `.pre-commit-config.yaml`, and nothing else.
        The hook `check-brand`, where a repository has it, stays.
  - [ ] In each, `lint` passes with `check-layers`.
  - [ ] The founder has read the table of T019 before the first one merges.
- **Requirement:** R24
- **Named test:** none; as T012
- **Shown by:** `git grep -c check-standards -- .pre-commit-config.yaml` finds nothing in each repository
- **Layer:** the repositories that run the hook today
- **Size:** S
- **Depends on:** layers-resolve-show-check-T019

## layers-resolve-show-check-T021: the script goes

**Guarded:** `standards/**` and `products/yggdrasil`. It removes no rule and no entry of a list.

- **Acceptance criteria:**
  - [ ] `check_standards.py`, its test, its test data, its hook, the piece `standards` and its entries in
        `pyproject.toml` are gone. `brand-copy` still installs, and its test passes.
  - [ ] `git grep -n -e check_standards -e check-standards` in the company umbrella finds only dated records: design
        documents, plans, changes, the journal and the frozen baselines under `scripts/testdata/b463/`.
  - [ ] The comments in `images_scan.py` and `brand_copy.py`, the text of `qwen-loop-drive.sh` with its test, and
        `docs/1-company/repos.md` name the new check or nothing.
  - [ ] The company's documents of R25, `standards/one-way-in.md` among them, say what it asks for, and
        the row of `AGENTS.md` names `check-layers`.
  - [ ] A trial pull request in `odin` that takes out only `parent:` fails `lint`. It is closed and not merged.
  - [ ] B-402 to B-405 are closed in the tracker, or in the frozen backlog if they are still there.
- **Requirement:** R23, R24, R25
- **Named test:** `scripts/tests/add-ci.test.sh`: "no piece named standards"; `scripts/tests/brand-copy.test.sh`
  passes; `scripts/tests/qwen-loop-drive.test.sh`: the case on the environment fact
- **Shown by:** the `git grep` above, and the tests
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** layers-resolve-show-check-T018, layers-resolve-show-check-T020
