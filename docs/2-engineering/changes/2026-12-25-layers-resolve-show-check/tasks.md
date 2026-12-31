---
title: "ygg resolves, shows and checks the layers tasks"
status: implemented
date: 2026-12-25
related: ["delta.md", "proposal.md"]
---

**Goal:** one command shows what binds a repository, every repository's lint checks it against the layers above, and
the company's checker script is gone.

**Approach:** Gungnir gains the file, then the checks, then the fetch, then the chain, then the check from above, then
the command, and gets its first tag. Odin uses it. The hierarchy files land from the top of the tree down, each with
its hook. The daily check starts when every file is there. The script goes last.

**Spec:** [the proposal](proposal.md), [the delta](delta.md) (R1 to R28), and the
[layers design](../../../1-product/design/2026-12-23-layers-design.md) §5.2, §5.3 and §5.6 to §5.9.

**How it is built:** outside the factory, one pull request for each task and repository, in the order below. A task
with code writes its named test first and sees it fail on the parent commit. The commands of a leaf are
`go test ./...` and `go vet ./...`; a script's test is the file named in its task.

## Constraints of every task

- No test uses the network or the operator's git settings. A test sets `HOME`, `GIT_CONFIG_GLOBAL` and
  `GIT_CONFIG_NOSYSTEM`, and unsets `GITHUB_REPOSITORY` and `GITHUB_SERVER_URL`.
- The check's logic is tested against a tree in memory. Only the tests of the fetch, and one of the built command, run
  git. They read bare repositories in a temporary folder, through a server on `127.0.0.1` that the test starts.
- No option, variable or setting of a built program serves a test (R15).
- The script and its hook keep working at every step until T025.
- No edit of a list of guarded paths removes an entry.
- A task that says **guarded** touches a path that a `guardrails.yaml` or a baseline guards, or a guardrail itself.
  Its pull request says so in its first line, for the person who approves it.
- Every top-level test in Odin's `internal/cli` starts with `t.Parallel()` or carries `// serial: <why>`.
- A behaviour change carries its lines of the leaf's architecture page in the same pull request.

## Review focus

Inputs that the delta implies and that are most likely to bite. Each has its test in the task named.

1. An address that git would run as a program, or that holds a password (T002).
2. A key that is there twice, a second document, a `<<` that hides a lower number, a date with quotes, and `14` beside
   `14.0` (T003, T004).
3. A hook's `GIT_DIR` and `GIT_INDEX_FILE` that point at the repository being committed (T006),
   and the one call that needs that index (T009).
4. An operator's `insteadOf` that turns an `https` address into another transport (T006).
5. `--parent` with the same path on another host (T007).
6. A repository that lists itself, two that name each other, and one that two layers list (T007, T009).
7. A changed rule in the working tree of a layer, which only a repository two levels below breaks (T009).
8. `.ygg` or `standards` replaced by a symbolic link: in a run (T015), in a working tree (T003) and in a commit (T005).
9. A layer in the middle that lost both locks (T009), and a hook that is there and does nothing (T010).
10. A repository that joins a tree, or moves in it, with every `lint` required, and one that
    a middle layer tries to release from the top's rules, by an entry (T011) or by taking it off its list (T027).

## Cases of the script's test that end

`scripts/tests/check-standards.test.sh` has 59 cases. These have no Go test with the same verdict, and this is why:

| Case | Why it ends |
| --- | --- |
| cli: a leaf drops a level | The chain comes from `parent:`. T007 tests a dropped `parent:` instead. |
| cli: no `## Standards` section | The check does not read `AGENTS.md`. |
| cli: a chain link in the wrong form | The same. T002 tests the form of an address instead. |
| cli: a child with no AGENTS.md at its pin | The same. T009 tests a child with no `hierarchy.yaml` at its pin instead. |
| cli: a root without `root: true` | No root is named. The top is the repository with no `parent:`. |
| cli: a child path that is not a string | The check does not read `umbrella.yaml` (R4). |
| cli: a repo listed nowhere | With a `parent:` it is an error now (R5), and without one it is the top of its own tree. |
| cli: a repo the tree does not hold | It tests a hint for a fork. A fork has the `parent:` of its origin and is not listed, so R5 gives the line to add. |

Four more change a part of their verdict:

- "cli: an umbrella and its children": a child that cannot be read is named, and is no pass.
- "cli: a submodule umbrella.yaml does not list": it is checked from above now.
- "cli: a child's pinned commit": the pinned commit is checked for its `hierarchy.yaml`, and not for its `AGENTS.md`.
- "cli: the repo's identity": `--repo` takes `<owner>/<repository>` alone, and no address. The forms of an address are
  tested on `origin`. A folder that is in no repository is bad usage.

T003 to T012 keep the other 47 with their verdicts, under names that a reader finds from the script's.

## layers-resolve-show-check-T001: the spike of the hook in GitHub's lint

- **Acceptance criteria:**
  - [x] A branch of Gungnir holds `cmd/layers`, which prints one fixed line, and a `.pre-commit-hooks.yaml`. A draft
        pull request in Gungnir runs the hook in `lint` at the pushed commit of that branch.
  - [x] Written down: whether Go is on the runner and which version, whether another one was downloaded and from
        where, the time of the hook's build with an empty cache, and the time of the whole `lint` with and without the
        cache of hook environments.
  - [x] The same with `language_version` set to Gungnir's Go version in the hook's file, and which of the two forms
        T013 uses.
  - [x] The hook runs on a machine with Go and on one without, or in a container without it, and the difference is
        written down.
  - [x] **What stops the work:** the hook cannot be built on GitHub's runner; its first build takes more than three
        minutes; or a cached run takes more than 20 seconds. Then no other task starts, and the founder decides how the
        check reaches a repository's lint. The two limits are the author's. The script took 2.9 to 6.8 seconds on one
        machine. None was reached; the 20 seconds are read as the hook alone
        ([Measured](proposal.md#measured)).
  - [x] **The second proof:** the git commands of T005 with the settings of T006, typed by a person who has the access, fetch one file of a
        private repository over `https` through that person's credential helper, with no question at the terminal. When
        it fails, T006 does not start, and the founder decides again on the fetch.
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
  - [x] The three files `version: 1`; that with a `parent`; and that with a `parent` and two `children` load, and the
        fields hold the addresses.
  - [x] `version: 2`, no version, an unknown key, `parent: ""`, `children` as a map and an address there twice (once
        with `.git`) are each refused, with the file and the key in the message.
  - [x] Each address of the scenario of R2 is refused as `parent` and as an entry of `children`. So are
        `https://host`, `https://host/`, `https://host/a/../b`, `https://host/a?b`, `https://host/a#b`, one with a line
        break and `ssh://me:word@host/a`. No message holds `word`.
  - [x] `https://GitHub.com/A/B.git`, `ssh://git@github.com/a/b/` and `https://github.com/a/b` are the same
        repository. `https://git.example/A/b` and `https://git.example/a/b` are not.
  - [x] `ParseRemote` takes `git@github.com:a/b.git`. `../b.git` resolved against `https://github.com/o/a` is
        `https://github.com/o/b`.
  - [x] `ssh://-oX@host/a`, `ssh://git@-host/a`, `` ssh://`id`@host/a `` and `ssh://x$(id)/a` are refused, and
        `ssh://git@host:2222/a` is not.
  - [x] In a working tree, a `hierarchy.yaml` that is a link, one below a `.ygg` or a `.ygg/guardrails` that is a link,
        and a folder of that name are each refused, and the error is not `fs.ErrNotExist`.
  - [x] Strict YAML: a second document, an empty second document, a key twice, `1: a`, `!foo 1`, `!!str 1`, `&x`, `*x`,
        `<<: *x`, `.nan`, `.inf`, bytes that are not UTF-8, 1 MiB plus one byte and 10,001 values are each refused, by
        `DecodeStrictYAML` and in a `hierarchy.yaml`. The files that Gungnir reads with `decodeYAML` today are read as
        before.
  - [x] `joining` with a `repository` and an `until` loads. One without `until`, with `until: soon` and with a third key
        is refused.
  - [x] `hosts: [git.example, git.example:8443]` loads. `https://git.example`, `*.example`, `-x`, an empty name and a name
        there twice, once in capitals, are each refused.
  - [x] `DecodeLintConfig` takes an anchor with its alias, and gives the value in both places. It refuses each other input of
        the strict list, `repos:` twice among them, `&a [*a]`, and a file of aliases that grows past 10,000 values.
- **Requirement:** R1, R2, the strict YAML of R7, and the form of `joining` (R26) and of `hosts` (R11)
- **Named test:** `schema/hierarchy_test.go`: `TestHierarchyLoads`, `TestHierarchyRefuses`,
  `TestAddressRefuses`, `TestSameRepository`, `TestRemoteAddresses`, `TestHierarchyThroughALink`,
  `TestJoiningLoads`, `TestHostsLoad`; `schema/strict_test.go`: `TestStrictYAML`, `TestLintConfigYAML`; `hierarchy` in `otherReaders` of
  `schema/contract_test.go`
- **Shown by:** `go test ./schema -run 'Hierarchy|Address|SameRepository|Remote|Joining|Hosts|Strict|LintConfig'`
- **Layer:** engine/gungnir
- **Size:** M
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
	Joining  []Joining `yaml:"joining,omitempty"`
	Hosts    []string  `yaml:"hosts,omitempty"`
}

type Joining struct {
	Repository Address `yaml:"repository"`
	Until      string  `yaml:"until"` // YYYY-MM-DD
}

func ParseHierarchy(file string, data []byte) (*Hierarchy, error)
func LoadHierarchy(dir string) (*Hierarchy, error) // a missing file wraps fs.ErrNotExist

// Address is where a repository is. Same compares what names it, not how it is written.
type Address struct{ /* scheme, user, host, path */ }

func ParseAddress(s string) (Address, error)                // the forms of hierarchy.yaml
func ParseRemote(s string, base Address) (Address, error)   // those of .gitmodules and of origin too
func (a Address) Same(b Address) bool
func (a Address) Name() string                              // the last segment, as the messages use it

// schema/strict.go
// DecodeStrictYAML refuses what R7 names, then calls decodeYAML.
func DecodeStrictYAML(file string, data []byte) (any, error)

// DecodeLintConfig is the same for .pre-commit-config.yaml, and resolves aliases.
func DecodeLintConfig(file string, data []byte) (any, error)
```

`decodeYAML` already refuses a second document, a key twice and a number that is not finite. Tried on 2026-12-25: it lets
a tag, an alias, `<<` and a key such as `1` pass. So the new function first walks the `yaml.Node` of the document and
refuses those, and then calls it. `decodeYAML` itself does not change, because `factory.yaml` and the other files may hold
an alias today. `pre-commit` was tried the same day with `repos:` there twice: it ran the hooks of the last, and said
nothing.

## layers-resolve-show-check-T003: Gungnir checks the rules and the data of a chain

- **Acceptance criteria:**
  - [x] The script's eleven cases of `rules`, and its twelve of `data`, are cases of the two tables, with the same
        fixtures and verdicts. The three that read the real files read copies in `testdata`.
  - [x] The messages name the file, the line or key, and the layer, as in: `guarded: drops standards/** from top`,
        `images.min_age_days: 7 loosens 14 (top)` and `duplicate rule ID OU-AA-01 (also in top:standards/a.md:1)`.
  - [x] `14` and `14.0` are equal, `14` and `"14"` are not, and `true` is no number.
  - [x] Each input of `TestStrictYAML`, as a data file, is one problem that names the file, and the other files are still
        checked. One case is `images: {<<: *x}` with a lower `min_age_days` in `x`: it does not pass.
  - [x] A Markdown file that is not UTF-8, one that cannot be opened and one of 1 MiB plus one byte are each a problem. One
        of 1 MiB is read.
  - [x] A heading that a reader takes for a rule and that is not in the form is a problem: with a space before it,
        underlined, in a list, a quote and HTML, with markup or a Cyrillic letter in its ID, and with `(MUST)`, `(SHOULD)` or `(MAY)` and no right ID. `## ou-aa-01 x`
        is one when a rule of the chain has the prefix `OU`, and none when no rule has it. `## One-way in`,
        a heading in a fenced block and one that its indentation makes code are none.
  - [x] A fenced block with no end is a problem at the line that opens it. So are 101 quotes in one another.
  - [x] A `Tightens:` line of a rule that is indented, bold, in a list, after a text or there twice is a problem at its line.
  - [x] `standards/hvergelmir/baseline.yml`, `standards/urd/Exceptions.yaml`, `standards/a.markdown`,
        `.ygg/guardrails/hierarchy.yml`, `.ygg/hierarchy.yaml`, `Standards/`, `.YGG/`, `.GitModules` and
        `.pre-commit-config.yml` are each a problem that gives the right name. `standards/a.txt` is none.
  - [x] A character that does not print, in a path, a key or a heading, is written as its number, and a problem is one line.
  - [x] In a working tree, a link at `standards`, at `standards/hvergelmir`, at a file below it, at `.gitmodules` and at
        `.pre-commit-config.yaml` is each a problem that names the path, with a loosened baseline behind it. So is a
        plain file at `standards`.
  - [x] A submodule at `standards/vendored` is left out. One at `standards`, at `standards/urd`, and at
        `standards/hvergelmir` when a layer above has `hvergelmir/baseline.yaml`, is a problem. The same holds for an
        empty folder with no `.git`, as a submodule that is not checked out leaves one.
  - [x] A folder that is not empty is a problem at `.gitmodules`, at `.pre-commit-config.yaml`, at
        `standards/urd/exceptions.yaml`, and at `standards/hvergelmir/baseline.yaml` when a layer above has that file.
  - [x] The merged data says, for each value and each entry of a list, which layer set it.
- **Requirement:** R6, R7
- **Named test:** `layers/rules_test.go`: `TestRules`, `TestAHeadingThatOnlyLooksLikeARule`,
  `TestATightensLineOutOfItsPlace`, `TestAProblemIsOneLine`; `layers/data_test.go`: `TestData`, `TestDataThreeLevels`,
  `TestDataNumbers`, `TestMergedNamesTheLayer`; `layers/read_test.go`: `TestAFileThatCannotBeRead`,
  `TestALinkIsNoFolder`, `TestASubmoduleInStandards`, `TestANearName`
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
	Odd   []Odd          // every link, submodule or file where a file or folder is expected, by path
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
can lay the two side by side. The YAML comes from `schema.DecodeStrictYAML`, which keeps `14` and `"14"` apart. The reader
of a working tree asks `Lstat` for each folder on the way, and follows no link. A `Level` is filled by the two readers,
and one function judges `Odd` for both, so that they cannot come to differ.

## layers-resolve-show-check-T004: Gungnir checks the exceptions of a chain

- **Acceptance criteria:**
  - [x] The script's cases of `exceptions` are cases of the table, with the same verdicts.
  - [x] `expires: 2026-12-22` and `expires: "2026-12-22"` cover the whole of that day in UTC, and not the next. The
        message prints `2026-12-22` for both. `2026-12-22T00:00:00Z`, with quotes and without, is refused as no day.
  - [x] In a data file, a day without quotes that differs from the one above is printed as in
        `a: 2026-12-26 differs from 2026-12-25 (top)`. A day without quotes against the same day with quotes is a problem
        that shows `2026-12-25T00:00:00Z` and `2026-12-25`.
  - [x] `2026-13-01`, with quotes and without, is refused as no day. So is an ID with a line end at its end, as no ID.
  - [x] `what`, `why` and `approved_by`: `5` and a list are `is not text`, and `""`, a space and a zero-width space are
        `says nothing`. A record with `expire` or `Rule` is a problem that holds `unknown field`.
  - [x] In a chain of two layers with one name, a record of the lower one that names a rule of the upper one is a problem.
  - [x] An expired record is an error when its holder is checked, a warning for `odin` in its scope, nothing for a
        repository outside it, and a warning when a layer above checks the holder.
  - [x] `scope: [odinn]` is an error for a record of the checked repository and for one of a layer above it. The names
        below a layer come from a function; it is not called when every scope is `*`.
  - [x] When that function says that a repository could not be read: a name that it found passes, and one that it did not
        find is no problem and no pass, but an error that says so. The problems of the other records come with the error.
- **Requirement:** R8
- **Named test:** `layers/exceptions_test.go`: `TestExceptions`, `TestExceptionDays`, `TestWhoAnExpiryStops`,
  `TestScope`, `TestTwoLayersWithOneName`; `layers/data_test.go`: `TestDataDays`
- **Shown by:** `go test ./layers -run 'Exception|Expiry|Scope|OneName|Days'`
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** layers-resolve-show-check-T003

### What the plan says

`schema.DecodeStrictYAML` gives a day without quotes as `2026-12-22T00:00:00Z`. So, once it has passed the file, read `date`
and `expires` a second time as text, as `ParseHierarchy` reads `until`: a YAML node or a string holds the day as it was
written. The merged data keeps the form of the strict reader, and only its printing (`Value.String`) turns a day at
midnight UTC into the day. An entry of a list that is a list or a mapping keeps the strict reader's form. A `Rule` holds the name of its layer and not its place, so the check of `rule` needs the place too.

## layers-resolve-show-check-T005: Gungnir reads a layer with git

- **Acceptance criteria:**
  - [x] The head of a default branch named `trunk`, and a commit given by its ID, are read. The files are those of
        `standards/`, `.ygg/guardrails/`, `.gitmodules` and `.pre-commit-config.yaml`. No object of another file is in
        the temporary folder, which `cat-file` shows with `GIT_NO_LAZY_FETCH=1`.
  - [x] A commit in which `standards` is a link, one in which `.ygg` is, one in which `.ygg/guardrails` is, and one with a
        submodule at each: each is a problem that names the path, and never an empty level. The table is that of
        `TestALinkIsNoFolder`.
  - [x] A commit with a file below `.gitmodules/`: a problem that names `.gitmodules`. `ls-tree -r` lists no folder, so the
        reader finds it from the path of the file. The near names of R6 are
        problems in a commit too, such as `standards/new.yml`, and `Standards/` and `.pre-commit-config.yml` at the top.
  - [x] 1,001 files: refused, and the server saw no second fetch.
  - [x] A file of 12 MiB that does not compress: refused, and no file in the temporary folder was ever larger than
        10 MiB.
  - [x] A pack of 12 MiB that the system let through, because the test set the limit of the shell higher, is refused by its
        size.
  - [x] A file of 300 MB of zeros, which is small on the wire: refused by its size, and its contents were never asked for.
        So is one of 1 MiB plus one byte, and eleven of 1 MiB each.
  - [x] Folders that hold one another and name more than 10 MiB of files, and a path of more than 4,096 bytes, are each
        refused with the words of R13.
  - [x] A commit whose top folder holds a name with `/`, a name twice, or `standards` after `zz`, is refused with
        the words of R13. So is one that holds `standards/a.md` twice. Another wrong order below the top is no problem. A folder `standards` after a file `standards.x` is in git's order, and is read.
  - [x] A small pack with an object that needs more than 64 MiB of memory at once, such as a commit with a very long message, is
        refused.
  - [x] A git that never ends is stopped with its child, since each git call starts in a session of its own. The limit is a
        field, which the test sets to one second.
  - [x] A missing repository and a missing commit: one line, with the repository and the reason.
  - [x] The temporary folder is gone after a success, a failure and a cancelled context.
- **Requirement:** R13, and R6 for a commit
- **Named test:** `layers/git_test.go`: `TestReadAtHeadAndAtACommit`, `TestOnlyWhatIsRead`, `TestALinkInACommit`,
  `TestTooManyFiles`, `TestATreeOutOfOrder`, `TestAListOfFilesTooLarge`, `TestAFetchTooLarge`, `TestAFileThatUnpacksTooLarge`,
  `TestAMessageThatUnpacksTooLarge`, `TestTheTimeLimit`,
  `TestAFailureNamesTheRepository`, `TestTheFolderGoes`
- **Shown by:** `go test ./layers -run 'Read|Commit|Large|TooMany|OutOfOrder|Limit|Failure|Folder'`
- **Layer:** engine/gungnir
- **Size:** M
- **Systems:** the tests run on Linux, in the image of Gungnir's CI. The pull request says which `sh` it has and the
  size at which it stopped. macOS is not tested; there the limit of the shell may be 10 or 20 MiB, and the pack's size
  decides. Windows is not supported, since the limit needs `sh`.
- **Depends on:** layers-resolve-show-check-T003

### What the plan says

```go
// Source reads one repository. The tests of the checks have one in memory; this task's reads with git.
type Source interface {
	Read(ctx context.Context, a schema.Address, commit string) (Level, error) // commit "" is the head
}
```

In a new bare repository, in this order. `lim` stands for `sh -c 'ulimit -f "$1" || exit 125; shift; exec git "$@"' sh 20480`,
which stops any file that git writes at 10 MiB:

1. `lim -c fetch.unpackLimit=1 -c transfer.unpackLimit=1 fetch --depth 1 --filter=blob:none --no-tags <address> HEAD`, or
   the commit in place of `HEAD`.
2. `ls-tree -r -z <commit> -- standards .ygg .gitmodules .pre-commit-config.yaml`, without `-l`. A mode of `120000` or
   `160000` is an `Odd`. Count the files here. `ls-tree -z <commit>`, without `-r`, lists the top for the near names there.
3. `lim` with the same settings: `fetch --depth 1 --no-tags --filter=blob:none <address> <IDs of the wanted files>`.
4. The size of each pack in the folder, after each fetch: more than 10 MiB is refused. Then `cat-file --batch-check` on
   those IDs. Refuse by size here.
5. `cat-file --batch`.

Every git call runs under `lim`, in a session of its own, with `GIT_ALLOC_LIMIT=64m`. Steps 2, 4 and 5 run with `GIT_NO_LAZY_FETCH=1`, with none of the
operator's settings and with `GIT_ALLOW_PROTOCOL=none`, because a git that is older than the first variable would fetch.
The new repository is made with SHA-1 object names, so one with SHA-256 names cannot be read. T006 gives the
refusal its words. `unpackLimit=1` makes git keep a fetch as one pack, so the limit on one
file is a limit on the fetch. The unit of `ulimit -f` is 512 bytes for `sh` here and 1,024 for `bash` by its own name, both
tried on one machine; that is why step 4 looks at the packs too. `ls-tree -l` is not used, because it fetches every file to learn its size.

Tried on 2026-12-25 with git 2.56.1, against throwaway repositories behind git's own `git-http-backend`. A small layer
came through with its three files, and a 3 MB file elsewhere in it was not fetched. With a file of 12 MB, step 3 failed,
and its pack stood at 10,485,760 bytes. A file of 300 MB of zeros came as a pack of 0.3 MB, and step 4 said its size. In a
commit with `standards` and `.ygg` as links, step 2 listed both with mode `120000`. Step 1 passes on the public
repositories `yggdrasil` and `odin` with the limit set.

## layers-resolve-show-check-T006: the fetch gives nothing away and runs nothing

- **Acceptance criteria:**
  - [x] With an `insteadOf` of the operator that turns the address into `ext::sh -c 'touch <marker>'`, or into `file://`,
        the fetch fails, and the marker file does not exist.
  - [x] A layer whose `.gitattributes` names a filter of the operator's settings, a hook in the operator's
        `init.templateDir`, and a `core.fsmonitor` in the checked repository's config: each would write a marker, and none
        exists.
  - [x] Against a server that wants a password: a `credential.helper` of the operator is asked, and the fetch passes. With
        no helper it fails, and an askpass program set by `GIT_ASKPASS`, by `SSH_ASKPASS` and by `core.askPass`, one at a
        time, wrote no marker.
  - [x] A stand-in `ssh` on the path finds `BatchMode=yes` among its arguments, no `SSH_ASKPASS` in its environment,
        `SSH_ASKPASS_REQUIRE=never`, and no `/dev/tty` that it can open. An operator's `core.sshCommand` keeps its own
        arguments. With `GIT_SSH` set to a path with a space in it, that program is the one that runs, with
        `BatchMode=yes`; with `GIT_SSH` set to a `plink`, it runs with no such argument.
  - [x] The server sees no `http.extraHeader` and no cookie that were set for every host, and sees the header that was set
        for its own address.
  - [x] A host with a header of its own gets that one and the common one: the test holds what R13 says, so that a git that
        behaves otherwise is noticed.
  - [x] A redirect to another path, and one to another host, each fail with the message of R13, and the second host saw no
        request. Codes 301, 302, 307 and 308 are cases.
  - [x] With `GIT_TEST_ASSUME_DIFFERENT_OWNER=1`, which makes git treat each folder as another's, the index and `origin` of
        the checked repository are read.
  - [x] With `GIT_DIR` and `GIT_INDEX_FILE` set to another repository, that repository's index and config are the same
        bytes afterwards.
  - [x] The environment that git got has none of the three credential variables, has a variable of
        another name that the test set, and has `HOME`.
  - [x] A password in an address that an `insteadOf` made is in no message.
  - [x] A repository whose object names are SHA-256, at its head and at a commit given by its name, is refused with the
        words of R13, and with none of git's.
  - [x] Added while building: an `insteadOf` with no `/` at the end of a side, for a host that the address then chooses, is
        refused and the second host saw no request. So is one that leads to `https::` or `ssh::`.
  - [x] Added while building: no word that a host sent stands in a message, and each known failure has its sentence of R13.
- **Requirement:** R13
- **Named test:** `layers/git_closed_test.go`: `TestTransports`, `TestNothingOfALayerRuns`, `TestNobodyIsAsked`,
  `TestTheSshCommand`, `TestHeadersAndCookies`, `TestNoRedirect`, `TestTheCallersRepositoryIsUntouched`,
  `TestAFolderOfAnotherOwner`, `TestTheEnvironment`, `TestNoPasswordInAMessage`, `TestObjectNamesOfSHA256`,
  `TestWhoChoosesTheHost`, `TestARewriteThatNamesAProgram`, `TestNoWordOfAHostInAMessage`, `TestWhatAFailedFetchSays`
- **Shown by:** `go test ./layers -run 'Transports|Runs|Asked|Ssh|Headers|Redirect|Untouched|Owner|Environment|Password|SHA256|WhoChooses|Rewrite|NoWord|FailedFetch'`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** layers-resolve-show-check-T005 and the second proof of T001

### What the plan says

T005 already gives each git call a session of its own, `GIT_TERMINAL_PROMPT=0` and `-c core.hooksPath=/dev/null`. What is
left is the variables and the transports. The two fetches of T005 gain `GIT_ALLOW_PROTOCOL=https:ssh`; its other calls keep
`none`. As built, two more calls use the operator's settings and `https:ssh`: `config --get-regexp`, and
`ls-remote --get-url` for the address after `insteadOf`. The setting against redirects is also written for that whole
address, since one of the operator for the host would weigh more. Each call gains `SSH_ASKPASS_REQUIRE=never`, loses `GIT_ASKPASS` and `SSH_ASKPASS`, the variables that tie git to a
repository and the three credential variables, as R13 says, and gains `-c core.askPass= -c credential.interactive=false
-c http.extraHeader= -c http.cookieFile= -c http.followRedirects=false`. The ssh
command is that of `GIT_SSH_COMMAND`, else `core.sshCommand`, else `GIT_SSH`, else `ssh`, which is git's own order. It is
passed on as `GIT_SSH_COMMAND` with `-o BatchMode=yes` after it; `GIT_SSH` is a path and is quoted for the shell. When
`GIT_SSH_VARIANT`, `ssh.variant` or the program's name says that it is not OpenSSH, nothing is added. The variables that tie git to a repository are those that
`git rev-parse --local-env-vars` prints, with the script's list as the least.

Tried on 2026-12-25, as in T005. An empty `core.askPass` alone is not enough: git then still asks `GIT_ASKPASS`. The empty
`http.extraHeader` clears the header for every host. A host that has a header of its own also gets the common one, which
R13 says. Git's words for a redirect are `The requested URL returned error: 301`, read with `LC_ALL=C`; tried on GitLab,
where the address with `.git` answers and the one without redirects, and on GitHub, where both answer. With
`-c safe.directory=<folder>` git reads a folder of another owner, and refuses it without. Not tried: a real ssh server, and an OpenSSH before 10.6.

## layers-resolve-show-check-T007: Gungnir works out the chain and checks the link

- **Acceptance criteria:**
  - [x] A tree in memory of three levels, started from the leaf's folder alone, gives the chain from the top down.
  - [x] Two repositories that name each other, one that names itself, and a chain of 101 end with exit code 2.
        The first two messages hold `a > b > a` and `a > a`, and the third the first and the last repository.
        A chain with `acme/standards` above `acme-shop/standards` is no ring, and is checked.
        Its messages name both by address: a prefix that the lower one takes from the upper one gives a problem that
        holds `github.com/acme/standards` and `github.com/acme-shop/standards`. A layer in the middle that cannot be read: exit code 2, its address, and no other problem.
  - [x] A parent that lists the repository as a submodule, or under `children:`, or as both, passes. One that has it
        only at `standards/x` does not. One that does not list it is a problem that holds the line
        `- https://github.com/org/leaf.git`, also when `origin` has no `.git`.
  - [x] `--parent org/mid`: passes with that parent; a problem that names `org/mid` and `none` with no file and with
        no `parent:`; a problem that names both with another repository, and with the same path on another host.
        `org`, `org/mid/x`, `https://github.com/org/mid` and an empty value are bad usage.
  - [x] The repository's address comes from the flag, then `GITHUB_REPOSITORY` with the host of `GITHUB_SERVER_URL`,
        then `origin`. With a parent and none of them: exit code 2. With no parent: no address is asked for.
  - [x] The working tree of the checked repository is read, with a file that is not committed yet.
  - [x] Added while building: `https://host:443/a/b` and `https://host/a/b` are one repository, as `ssh` with port 22 is.
        With two addresses of `origin`, or with `GITHUB_REPOSITORY` and `origin` that differ, a check of a
        repository with a parent ends with exit code 2, and one with none passes. With `--parent` and no parent it is the
        problem that names `none`, with an address or without. A user and a password in `origin` are in no message.
  - [x] Added while building: exit code 2 for a link, a submodule and a folder at `hierarchy.yaml`, for a tracked
        `standards/a.md` that is not in the working tree, and for a folder in a submodule that is not checked out. With the
        removal staged, it passes. A picture that is tracked and missing stops nothing.
  - [x] `LoadHierarchy` gives `fs.ErrNotExist` for a missing folder too. So the check first shows that the folder is the
        top of a repository, and only then takes a missing file for the top of a tree. A folder that is not there, and one
        in no repository, are bad usage and never a pass.
  - [x] For each address that R2 refuses as `parent:`, the `Source` was never called.
  - [x] An invalid `hierarchy.yaml` in the checked repository, and in a layer, ends with exit code 2 and its name.
  - [x] A scope that cannot be checked (T004) is named, and the exit code is 2; with a problem beside
        it, both are printed, and the exit code is 1.
  - [x] In a layer's `.gitmodules`: a file that does not parse, a submodule with no address, one with no path and one with
        `ext::x` are each a problem that names the submodule or the file. Added while building: so are the submodules that git
        would not take (R4).
- **Requirement:** R3, R4, R5, R9
- **Named test:** `layers/chain_test.go`: `TestChain`, `TestChainRefuses`, `TestChainWithOneName`, `TestAChildIsListed`, `TestParentFlag`,
  `TestIdentity`, `TestTheWorkingTree`, `TestRefusedBeforeARead`, `TestABadGitmodules`,
  `TestChainWithAScopeThatCannotBeChecked`, `TestASubmoduleThatIsNotCheckedOut`, `TestAFileThatIsOnlyInTheIndex`,
  `TestTheIndexOfAHook`
- **Shown by:** `go test ./layers -run 'Chain|Listed|Parent|Identity|WorkingTree|Before|Gitmodules|Submodule|Index'`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** layers-resolve-show-check-T004, layers-resolve-show-check-T006

### What the plan says

```go
type Options struct {
	Dir      string  // any folder of the repository
	Repo     *string // --repo; a pointer, so that an empty value is refused
	Parent   *string // --parent
	Children bool    // --children; T009 added it
	Source   Source
	Now      time.Time
	Flags    Flags // the names of the options in messages; empty is --repo, --parent and --children
}

type Result struct {
	Chain    []Level
	Rules    []Rule // in the order of the chain
	Data     Merged
	Problems []Problem
	Below    []Level // with Children, those that could be read, without their files; T009 added it
}

// Resolve reads the chain and checks it. With a scope that could not be checked, both are there: the
// error is printed beside the problems, and the exit code is 1 with a problem, else 2. With any other error the Result
// is nil and the exit code 2.
func Resolve(ctx context.Context, o Options) (*Result, error)
```

## layers-resolve-show-check-T008: the walk for a scope, and the code owners

- **Acceptance criteria:**
  - [x] A scope that names a repository two levels below its holder passes, from the holder and from a leaf. A name that
        is nowhere below is a problem in both. The walk stops when each name is found, and with `*` there is none.
  - [x] A name that is not found is named with the record's ID and the layer that holds it. A repository that leaves the
        tree while a record names it gives this message in the holder and in a leaf below it.
  - [x] The walk calls the `Source` for the holder's own host, for a host of a child that the holder lists, and for one in
        its `hosts:`. For any other it reports the host and the line to add, and the `Source` was never called. A host in
        the `hosts:` of a layer below the holder changes nothing.
  - [x] With a parent: no code owners file, one with no line for the folder, and one whose last such line has no
        owner give one warning. `* @org/team`, `/.ygg/ @org/team` and `.ygg/guardrails/ @org/team` give none. A file in
        `docs/` is not read when `.github/` has one. With no parent, none of them warns.
  - [x] Added while building: a layer with 1,001 repositories is refused. A walk stops after 1,000 repositories and after
        10 minutes, with an error. The time is a field, which the test sets lower.
  - [x] Added while building: a list in an error shows ten and a count. A walk keeps no files of a repository outside
        the chain.
  - [x] Added while building: each doubt of R10 gives the warning.
- **Requirement:** R8 for the walk, R10, R11 for the hosts
- **Named test:** `layers/walk_test.go`: `TestScopeWalk`, `TestScopeOfARepositoryThatLeft`, `TestHostsOfAWalk`,
  `TestAWalkThatCannotReadAll`, `TestAWalkIsGivenUp`, `TestALayerThatListsTooMany`, `TestTheLimitsOfAWalk`,
  `TestTheTimeOfTwoWalks`, `TestAWalkKeepsNoFiles`, `TestALongList`, `TestFew`, `TestKey`,
  `TestTwoRelativeSubmodulesOfNoAddress`; `layers/codeowners_test.go`: `TestCodeOwners`, `TestCodeOwnersInDoubt`,
  `TestCodeOwnersBesideManyFiles`
- **Shown by:** `go test ./layers`
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** layers-resolve-show-check-T007

### What the plan says

The walk is one function, which takes the layer to start from. T009 uses it for `--children`.

## layers-resolve-show-check-T009: Gungnir checks the tree below a layer

- **Acceptance criteria:**
  - [x] From the top of a tree of three levels, each repository below is named once with `ok`, two levels down too.
  - [x] A child with no `parent:`, with no file, or with another parent gives the exact message of R11. The rest of
        its checks go on, with the chain by which it was found.
  - [x] A list entry added to the top's working tree is a problem for the repository two levels down that lacks it,
        and is reported once.
  - [x] An expired record of a child is a warning from above, and an error in the child's own check.
  - [x] A submodule whose pinned commit loosens a rule is a problem that holds the commit, also when its head is
        sound. When the two commits are one, it is read once. A submodule with no commit in the index is a problem, and
        so is a child with no `hierarchy.yaml` at its pin.
  - [x] A child that cannot be read is named, the others are checked, and the exit code is 2; with a problem beside
        it, 1.
  - [x] The reading of one layer ends after 2 minutes in all, and the layer counts as one that cannot be read. The limit is a
        field, which the test sets lower, with a host that answers each call just within the limit of a call.
  - [x] With a cancelled context the walk ends: the git calls that run are stopped with their children, no other
        repository is asked for, and no temporary folder is left.
  - [x] With an index of its own in `GIT_INDEX_FILE`, as `git commit <path>` makes, the pin of that index is checked.
  - [x] **A layer in the middle that lost both locks:** `mid` has no `parent:` and no `--parent`. The check of `leaf` with
        `--parent org/mid` passes, and its last line is `chain: mid > leaf`. The check of `top` with `--children` fails and
        names `mid`.
  - [x] With `Options.Children` and no address of the checked repository: exit code 2, as with a parent (R5).
  - [x] Added while building: a repository below with a link at `.ygg`, or with an invalid `hierarchy.yaml`, is named as
        one that could not be checked, as R11 does for a child that cannot be read. The others are checked.
  - [x] A child whose `.gitmodules` does not parse is a problem, and so is a submodule in it with no address.
  - [x] `https://evil.example/x` in the `children:` of a repository two levels down is a problem that names that host, and
        the `Source` was never called with it. With `hosts: [evil.example]` in the top's file it is read. With that line
        in the middle layer alone, the middle's check reads it and the top's does not. Hosts are compared without regard
        to capitals: `hosts: [Evil.Example]` opens `evil.example`.
  - [x] The limit of R2 holds here too: `ssh://alice@h/~/x` and `ssh://bob@h/~/x` count as the same repository, so a tree
        that holds both reports one that is listed twice. A case of `TestFoundTwice` shows it.
  - [x] A repository that two layers list, and a layer that lists one of those above it, are problems, and the walk
        ends.
  - [x] Added while building: the limits of R11, each at its edge. Time that ends in the last check is an error too.
  - [x] Added while building: the rules and data that are kept count for the limit, and hold no text of a file.
  - [x] Added while building: a name in a scope that two repositories below have is a problem.
- **Requirement:** R11, and R4 for a child's `.gitmodules`
- **Named test:** `layers/children_test.go`: `TestTheTreeBelow`, `TestALostLink`, `TestARuleTwoLevelsDown`,
  `TestAnExpiryBelow`, `TestThePins`, `TestThePinOfACommitInTheMaking`, `TestAMiddleLayerThatLeft`,
  `TestAChildThatCannotBeRead`, `TestABadChildList`, `TestHostsFromAbove`, `TestFoundTwice`, `TestTheLimitOfOneLayer`,
  `TestACancelledWalk`, `TestANameThatTwoHave`, `TestTheLimitsOfTheTree`, `TestTheEdgeOfEachLimit`,
  `TestTheTimeOfTheChecks`, `TestWhatIsKept`, `TestScopesOfTheTree`, `TestMoreOnPins`, `TestAClosedOneIsNotBelow`,
  `TestLongNamesFromBelow`, `TestAReadThatIsCancelledIsNotLate`
- **Shown by:** `go test ./layers`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** layers-resolve-show-check-T008

### What the plan says

This task adds what T007 left out: `Options.Children`, `Result.Below`, and the name of the option `--children` in `Flags`.
The word `ok`, the line `chain:` and the exit codes are printed by T012. This task shows `Result.Below`, `Result.Chain`
and the error that they come from. From a clone of the company umbrella the check took 15.9 and 15.8 seconds
([Measured](proposal.md#measured)).

A hook of an umbrella that runs the check on the folder of a submodule must unset `GIT_INDEX_FILE` first. The variable
names the umbrella's index there, and the check would stop with exit code 2 (R3). The architecture page says so. This was
inferred from made-up indexes; no such hook was run.

## layers-resolve-show-check-T010: the hook of a child

- **Acceptance criteria:**
  - [x] The entry of R12 passes, with `--parent` and its value as one word and as two, and with `--children`.
  - [x] Each of these is a problem that names the child and the key: another `repo`, `repo: local`, `rev: main`, a commit as
        `rev`, `entry: "true"`, `stages: [manual]`, `alias: x`, a second hook with the same ID, no `--parent`, two of them,
        that of another layer, `--repo org/x`, and a folder in `args`.
  - [x] An older release tag than in the checked repository's entry is a warning. An entry that comes through a YAML
        alias is read as `pre-commit` reads it. A lint config that does not parse is a problem.
  - [x] A lint config with `repos:` there twice, the good hook in the first and none in the second, is a problem. So is one
        with a second document, and one that brings the entry in by `<<`.
  - [x] A lint config without the hook, and no lint config, are each a problem, with the exact message of R12.
  - [x] Added while building: a missing hook says what to write, also under a layer that is not on `github.com`.
  - [x] Added while building: a byte order mark inside the lint config is a problem. Go's reader and `pre-commit` read such a file
        in two ways, and the hook could be off unseen. The rule holds for every strict file, so the change is in `schema/**`.
- **Requirement:** R12, and R7 for the byte order mark
- **Named test:** `layers/hook_test.go`: `TestTheHookOfAChild`, `TestAChildWithNoHook`,
  `TestALintConfigThatHidesTheHook`, `TestAHookUnderAnotherLayer`, `TestTheHookUnderAnotherHost`, `TestAnOldHookOfAChild`,
  `TestAnOldHookFurtherDown`, `TestAHookThatIsLong`
- **Shown by:** `go test ./layers -run 'Hook'`
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** layers-resolve-show-check-T009

### What was left out

The hook at a pinned commit and the hook of the checked repository are not judged.

## layers-resolve-show-check-T011: a child that joins, moves or leaves

- **Acceptance criteria:**
  - [x] **To add,** in a tree `top`, `mid`, `leaf`, for a child in `children:` and for a submodule. Each check runs with
        its own arguments. After `mid` lists `leaf` with an entry, `mid` exits 0 with warnings and `top` exits 1. After
        `leaf` names `mid` and has its hook, `leaf` exits 0, and `mid` and `top` exit 1 because the entry is to go. After
        `mid` takes the entry out and moves the pointer, all three exit 0. For a submodule, that last step without the
        pointer fails in `mid`.
  - [x] **To move,** played for A and B side by side, for A above B and for B above A, each with `top` above them,
        for a child in `children:` and for a submodule. The repository that moves has a child of its own. Each step is checked from the working tree of the repository that it changes, and that check exits 0. At the end every
        check exits 0. With A above B, A's step before B's last one fails, and with B above A, B's before A's.
  - [x] **To take out:** each of the first three steps passes in the repository that it changes. T027 plays the fourth.
  - [x] **The release that takes two approvals:** `leaf` is linked. It drops `parent:` and `--parent`: its own check exits 0,
        those of `mid` and `top` 1. Then `mid` adds an entry: `mid` exits 0 with warnings, and `top` still exits 1. It does
        so on each day until the last, and after a renewal too.
  - [x] The first step of "to add" and of "to move" fails without the entry, in the layer that takes it.
  - [x] A layer with two children that have both joined fails when it takes out one entry, and passes when it takes out both.
  - [x] In the window, the child has no `parent:`, a loosened baseline, a rule ID used twice and no hook, and a repository
        below it drops a list entry. The check of `mid` exits 0, with a warning for each of the five that names the file
        and the rule or key, and one for the entry with its last day. The check of `top` exits 1, with the five as
        errors. The one for the link has the exact message of R26, and each other ends in the words of R26 that name
        `mid`, `leaf` and the day. There is no `listed twice` among them in a move.
  - [x] An entry on its last day is valid. On the next day it is a problem, and the five are problems too. 30 days ahead is
        valid, and 31 is a problem with no effect. So is an entry for a repository that is no child. The problem of the
        entry itself is found in the layer's own check without `--children` too.
  - [x] Each of these entries in a layer in the middle is a problem in the check of the top. One at the commit that the
        top pins, and no longer at the head, is none.
  - [x] An entry for a child that names the layer is a problem in the layer's check and in the top's, and a rule that this
        child loosens is a problem beside it.
  - [x] An invalid `hierarchy.yaml`, a repository that cannot be read and a host that is not named are no warnings in the
        window.
- **Requirement:** R26, R11
- **Named test:** `layers/joining_test.go`: `TestAddingARepository`, `TestMovingARepository`,
  `TestTakingARepositoryOut`, `TestAReleaseStaysRedAbove`, `TestTwoAtOnce`, `TestTheWindow`,
  `TestBadEntries`, `TestEntriesFromAbove`, `TestAJoinedChildIsChecked`, and nine more for what building it added
- **Shown by:** `go test ./layers -run 'Adding|Moving|Taking|Release|TwoAtOnce|Window|Entries|Joined'`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** layers-resolve-show-check-T010

### What the plan says

The three orders of a move, the two of an addition, the release and two joinings at once were played on 2026-12-25 with a
small model of the links alone, with pins and without. The order "A takes it off, then the repository changes" fails when
A is above B, which is why A comes last.

## layers-resolve-show-check-T027: a repository that disappeared from a lower layer's list

It was added after the numbers were given, and it comes between T011 and T012, so that the first tag holds it.

**Guarded:** `schema/**`.

- **Acceptance criteria:** in a tree `top`, `mid`, `leaf` of submodules, where `top` pins a commit of `mid` that lists
  `leaf`:
  - [x] `mid` takes `leaf` off its list: `mid` exits 0, and `top` exits 1 with the exact message of R27.
  - [x] **Both releases by two approvals stay red at the top.** By the list, in either order of the two steps: `top` exits 1
        until it confirms. By an entry in `joining`: `top` exits 1 with the message of R26, and a `left:` for `leaf` does not
        change that and is a problem of its own.
  - [x] **The pin does not silence it.** A working tree of `top` that only moves the pin of `mid` past the removal exits 1.
        With `left: [leaf]` it exits 0, with the pin moved and without. When the default branch holds the new pin, `left:`
        gives a warning, and taking it out exits 0. Taking it out before that exits 1.
  - [x] `left:` for a repository that is still below, and for one that came back, is a problem.
  - [x] With one layer more between, both layers above fail, and the `left:` of the lower one does not help the upper one.
  - [x] When `mid` itself goes and had two children, there is one error, with the three names, and one entry confirms it.
  - [x] Each move of T011 inside `top` gives no such error, before and after `top` moves its pins. A move out of a layer
        that is above A and not above B fails in that layer until it confirms.
  - [x] A repository that joined after the last move of the pin gives a warning; when it leaves again, there is no error. So
        does a joining that was given up.
  - [x] A layer under `children:` that has children gives the warning of R27, and one that has none gives nothing.
  - [x] A pinned commit that cannot be read: exit code 2, also with the pin moved. After `top` takes `mid` off its list, and
        after it lists it again, `top` exits 0.
  - [x] A `left:` with an address there twice, and one with a refused address, are refused as in T002.
  - [x] Added while building: a list of the default branch or of a pinned commit that is wrong, and a submodule there with no
        commit, are warnings that name the list.
  - [x] Added while building: a submodule that becomes an entry under `children:` does not hide a removal.
  - [x] Added while building: the limit of 1,000 pinned commits, at its edge, and the end of the time.
  - [x] Added after the review, in a change of its own: a pin of a commit with a shorter list than the one of the default branch is a warning,
        also when the repository is still below, which it says then. It is none under `left:`, when the repository is reported as
        gone, nor when another pin of the same child lists it.
- **Requirement:** R27
- **Named test:** `schema/hierarchy_test.go`: `TestLeftLoads`; `layers/gone_test.go`: `TestARepositoryIsGone`,
  `TestBothReleasesStayRed`, `TestThePinDoesNotSilence`, `TestLeftBeforeAndAfter`, `TestEachLayerConfirms`,
  `TestALayerIsGone`, `TestMovesAreNotGone`, `TestNotApprovedYet`, `TestALayerWithNoPin`, `TestAPinThatCannotBeRead`,
  `TestAnApprovedListThatIsWrong`, `TestASubmoduleThatBecomesAnEntry`, `TestASubmoduleWithNoCommit`,
  `TestTheLimitsOfPinnedCommits`, `TestTheTimeOfTheApprovedTree`, `TestAPinThatMovesToAShorterList`, `TestAPinThatLosesSeveral`,
  `TestAPinOfABranchThatIsBehind`, `TestAChildWithTwoPins`,
  `TestAPinThatMovesAndCannotBeCompared`;
  `layers/git_test.go`: `TestThePinsOfACommit`
- **Shown by:** `go test ./schema ./layers -run 'Left|Gone|Red|Silence|Confirms|Approved|Pin'`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** layers-resolve-show-check-T011

### What the plan says

The pin of the default branch is read by the `Source`, from the head of the checked repository's own address (R5), as any
layer is. A `Level` gains `Pins`, the commit of each submodule: `ls-tree -z <commit> -- <paths of .gitmodules>` in the
folder of T005, which needs no further fetch, since the first one brings every folder's list. A commit that is the head too
is read once.

Every criterion above on links and pins, but the warning for a layer with no pin and the commit that cannot be read, was
played on 2026-12-25 with a small model, which knows no rules and no git. The way out for a pin that cannot be read was
played as two steps.

### What was left out

The warning of a shorter list compares the checked repository's own submodules only, not a pin further down.

## layers-resolve-show-check-T012: Gungnir's command

- **Acceptance criteria:**
  - [x] `layers check` prints the lines of R15, and exits 0, 1 and 2 as it says. No argument, an unknown word, an
        unknown flag, a flag given twice, two folders, a `<dir>` that is no folder, one in no repository, and
        `--repo https://github.com/a/b` are bad usage: exit 2, and the usage on standard error.
  - [x] The last line holds the chain with 0 problems, with one, and for a repository with no parent (its own name).
  - [x] A heading, a file name and an exception that hold an escape character, a line break or U+202E are printed as
        `\u....`.
  - [x] The script's cases of `cli` that do not end (the table above) pass through `run`, on a tree in memory and a day
        that the test gives.
  - [x] Two repositories with names of their own, no umbrella and no submodule: the upper holds a baseline and lists
        the lower. The lower passes, and fails when it loosens the baseline.
  - [x] The built command, once from end to end: a leaf and its layer on `127.0.0.1`, reached because the test's own git
        settings turn `https://github.com/` into the address of that server and trust its certificate. It passes, and
        fails when the leaf drops a rule.
  - [x] The built command with a `parent:` of `file://`, and with an `insteadOf` to `file://`, exits 2. Its usage names
        the options of R15 and no other.
  - [x] The built command, stopped with an interrupt while a fetch hangs, leaves no git running and no temporary folder. A
        Ctrl-C does not reach git by itself, since each call has a session of its own.
  - [x] The architecture page has the part "Layers", and "Depends on" names git and `sh`.
  - [x] Timed by hand, outside the tests: a run of the built command that fetches a real layer over the network. The time
        is added to [Measured](proposal.md#measured), beside the limit of 20 seconds of T001, which timed a hook that
        fetched nothing. Over the limit, T013 does not start, and the founder decides.
  - [x] Added while building: SIGTERM, SIGHUP and SIGQUIT end the command as an interrupt does. A result that cannot be printed is
        no pass.
  - [x] Added after the timing, in a change of its own: `--children` reads up to eight repositories side by side, with the output,
        the exit code and, until a limit ends it, the repositories asked for of reading one by one. No read is left behind.
- **Requirement:** R14, R15, and R11 for reading side by side
- **Named test:** `cmd/layers/main_test.go`: `TestUsage`, `TestLinesAndExitCodes`, `TestTheScriptsCases`,
  `TestAnotherCompany`, `TestTheBuiltCommand`, `TestTheBuiltCommandHasNoOtherWayIn`, `TestAnInterrupt`; `layers/print_test.go`:
  `TestPrintedText`, `TestPrint`, `TestAResultThatIsNotPrinted`, `TestWhichRepositoryAnErrorIsAbout`; `layers/ahead_test.go`:
  `TestReadsSideBySide`, `TestPinsSideBySide`, `TestTheSameSideBySide`, `TestNoReadIsLeftBehind`,
  `TestTheTimeOfReadsSideBySide`; `docs_test.go`: `TestTheArchitecturePageNamesTheLayers`
- **Shown by:** `go test ./cmd/layers ./layers .`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** layers-resolve-show-check-T027

### What the plan says

```go
// main gives run a context that an interrupt cancels.
func main() { os.Exit(run(ctx, os.Args[1:], layers.GitSource(), time.Now, os.Stdout, os.Stderr)) }

func run(ctx context.Context, args []string, src layers.Source, now func() time.Time, stdout, stderr io.Writer) int
```

The seam is an argument of a function, so no operator and no repository can reach it. An operator can point an address
elsewhere with their own `insteadOf`, over `https` or `ssh`: that is their own machine, as the design says, and a
repository cannot set it.

One by one the command was over the limit of 20 seconds ([Measured](proposal.md#measured)). The founder decided on reading
side by side, and T013 started after that.

### What was left out

A walk for a scope that starts above the checked repository is not read side by side.

## layers-resolve-show-check-T013: Gungnir's hook and its first tag

- **Acceptance criteria:**
  - [x] `pre-commit try-repo <gungnir> check-layers` in a scratch repository shows the last line of a check that
        passed, and its warnings.
  - [x] With `default_stages: [manual]`, `exclude: .*` and `files: ^$` at the top of the scratch repository's lint config,
        the hook still runs.
  - [x] Added while building: the hook file is guarded in `guardrails.yaml`, and the page names what the hook does not see (R16).
  - [x] After the merge, the founder pushes the tag `v0.1.0` on the merged commit.
        Note (2026-12-31): the tag is on `3af2dd6` (gungnir #166), two commits after the merge of #163, which it holds.
- **Requirement:** R16
- **Named test:** `docs_test.go`: `TestTheHookFile`, which compares the whole file below, and asserts its entry in `guardrails.yaml`
- **Shown by:** the two runs of `pre-commit`, then `git ls-remote --tags origin v0.1.0`
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** layers-resolve-show-check-T012

### What the plan says

```yaml
# .pre-commit-hooks.yaml; no language_version, as T001 found
- id: check-layers
  name: Check the layers above this repository
  entry: layers check
  language: golang
  stages: [pre-commit]
  pass_filenames: false
  always_run: true
  verbose: true
  minimum_pre_commit_version: 3.2.0
```

`verbose` is there because `pre-commit` hides what a hook that passed has printed. `stages` is there because of R16. Tried
on 2026-12-25: with `default_stages: [manual]` a hook without `stages` did not run and `pre-commit` exited 0; with
`stages: [pre-commit]` it ran. `try-repo` writes a config of its own, so the second criterion was shown with a real config
that names the repository and its commit. Both ran on 2026-12-26 with `pre-commit` 4.7.0, and not on GitHub's runner.
`minimum_pre_commit_version` is there because an older `pre-commit` does not know the stage. No later task starts before
the tag is there, T015 apart.

## layers-resolve-show-check-T014: `ygg layers check` and `ygg layers show`

- **Acceptance criteria:**
  - [x] `ygg layers check` in a folder below the top of a repository gives the lines and the exit code of Gungnir's
        command, with `ygg layers:` in front. `--children` and `--parent` are passed on; `--repo` is refused,
        and no message names it.
  - [x] `ygg layers show` prints the four parts of R18 for a chain of three, as a golden file: a rule stands under its
        layer, `images.min_age_days: 14` names the layer that set it, and an exception whose scope does not cover the
        repository is left out. So is one whose `date` is after today; one whose `date` is today is there.
  - [x] `14` and `"14"`, `true` and `"true"`, a day without quotes and the same day with quotes, the list `["a"]` and
        a text that is written the same, and U+202E and the text `\u202e` are each printed in two ways.
  - [x] A last day, and a day without quotes in a data file, are printed as `2026-12-25`.
  - [x] It prints `none` for an empty part, exits 0 with a broken rule and names `ygg layers check` then, and exits 2
        with nothing on standard output when a layer cannot be read.
  - [x] A heading, a data value and an exception that hold an escape character or U+202E are printed by `show` as
        `\u....`.
  - [x] `check` and `show`, stopped with an interrupt while a fetch hangs, leave no git running and no temporary folder.
  - [x] Both work with no `factory.yaml` and no `YGG_HOME`, and leave `git status` as it was.
  - [x] `ygg layers`, `ygg layers nope` and `ygg layers --help` answer as the other groups do. `command-schema.txt`
        has `layers show` and `layers check`, so 57 lines.
        Note (2026-12-31): 57 lines at odin #361; 58 on `main` since #376 added a command.
  - [x] Added after the review: `show` leaves out an exception for a rule that its own layer does not hold, and one that
        does not say what it is, why, or who approved it.
- **Requirement:** R14, R17, R18
- **Named test:** `internal/cli/layers_test.go`: `TestLayersCheck`, `TestLayersShow`, `TestLayersShowRefuses`,
  `TestLayersShowNoFaultyException`, `TestLayersShowEscapes`, `TestLayersReadNoConfig`, `TestLayersInterrupted`; new cases in `groups_test.go`, and the count in `TestCommandSchemaMatchesHelp`
- **Shown by:** `go test ./internal/cli -run 'Layers|Group|CommandSchema'`. T018 shows it on the real tree.
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** layers-resolve-show-check-T013 (the pin of Gungnir at the tag)

### What the plan says

A new file `internal/cli/layers.go` with `layersGroup`, made like `libraryGroup`. The tests put a `Source` in memory in
a field of `command`, which no flag or variable sets. The names of the options stand in one place, `Options.Flags`: with an
empty `Repo` there, no message asks for `--repo`. The printing of a check is Gungnir's; that of `show` is Odin's.

## layers-resolve-show-check-T015: a run stops at a change to the hierarchy file

**Guarded:** `internal/guardrail/**`, `internal/pointer/**` and `internal/engine/land.go`. It adds stops and takes none away.

- **Acceptance criteria:**
  - [x] In a repository with no `guardrails.yaml`, a task that adds, changes, deletes or renames
        `.ygg/guardrails/hierarchy.yaml`, or adds another file in that folder, stops with the reason of R19. So does one
        that makes `.ygg` or `.ygg/guardrails` a link.
  - [x] The same with a list that does not name the folder. With an entry that names it, the entry's reason is shown
        beside the built-in one.
  - [x] Another file in `.ygg`, such as `.ygg/other.yaml`, does not stop. `.ygg/factory.yaml` does, by the rule for every
        `factory.yaml`.
  - [x] `.pre-commit-config.yaml` stops in a repository that holds a `hierarchy.yaml` before the change, with the reason of
        R19, and does not in one that holds none. A task that deletes both files stops at both.
  - [x] `CheckPaths` stops at the same paths, with a list and without one.
  - [x] The approval point's text names both kinds of guard, as R19 says.
  - [x] The tests of today in `guardrail_test.go` pass unchanged.
  - [x] Added while building: upper and lower case do not count, a doubt about the hierarchy file is no pass, and the rule
        holds for a publication, a starter file and the template of a new repository.
  - [x] Added after the review: a pointer move is judged by the paths that its commit changes, and a name under `generated:`
        is a literal path. An entry of a repository's own `guardrails.yaml` holds there too.
  - [x] Added after the review: a task that is taken back moves `main` only from where its own landings put it. Each
        landing is recorded before `main` moves, so one that was stopped is known too. Else the run stops for a person and
        lists the task's commits and the others, and it goes on when the task's commits are off `main`. A commit of the
        task that a person rebased is known by its change; one whose content was changed too is not.
        The leaf's record of its last land goes back with it.
  - [x] Added after the review: the approval of a pointer move is compared with the very tree that is committed, and
        the shrink guard counts the rows of that tree.
  - [x] Added after the review: R28, with `creates: true` on the `init` node of a graph that builds new software.
- **Requirement:** R19, R28
- **Named test:** `internal/guardrail/hierarchy_test.go`: `TestTheHierarchyIsGuardedWithNoList`,
  `TestTheHierarchyIsGuardedBesideAList`, `TestAFolderReplacedByALink`, `TestTheDefaultsAreNotGuarded`,
  `TestCheckPathsGuardsTheHierarchy`, `TestTheLintConfigIsGuarded`, `TestAHierarchyThatCannotBeLookedForIsNoPass`;
  `internal/engine/guardrail_hierarchy_test.go`: `TestTheGateNamesOdinsOwnGuard`, `TestALandThatChangesTheLintConfig`,
  `TestAMoveThatCommitsAHierarchyStops`, `TestAStarterHierarchyStops`, `TestAFileForTheProjectThatIsItsLintConfig`,
  `TestACreatedRepositoryWithAHierarchyStops`; `internal/engine`: `TestAMoveIsJudgedByThePathsItCommits`,
  `TestAPublicationCommitsItsOwnPathsAlone`, `TestATaskGivenUpNeverDropsAnothersCommit`,
  `TestLandedGoesBackWithTheTask`, `TestWhereMainGoesWhenATaskIsTakenBack`, `TestALandThatWasStoppedAfterMainMoved`, `TestALandIsSavedBeforeMainMoves`,
  `TestATaskTakenBackIsNoPersonsDesign`,
  `TestAnInitNodeThatDoesNotCreateRefusesANewRepository`, `TestARunThatCanHaveNoRepositoryDoesNotStart`,
  `TestASpecThatNamesANewRepositoryGoesBackOnceThenStopsTheRun`, `TestASpecIsToldOnceOfEachReason`,
  `TestTheGateSaysThatASpecWentBackForADecisionOnlyWhenItDid`, `TestTheSpecOfAnOlderYggsRunIsNotSentBack`,
  `TestAnOlderYggsRunWithAnAcceptedSpecStopsBeforeThePlan`, `TestAGraphThatCreatesRepositoriesNeedsASpecStage`,
  `TestOneInitNodeOfTwoMayCreate`,
  `TestInitCreatesNoRepositoryThatTheSpecDoesNotName`, `TestARunOfAnOlderYggThatIsBeforeItsNewRepositoriesIsNotTakenUp`,
  `TestARunOfAnOlderYggThatIsHalfwayMakesNoMoreRepositories`; `internal/run`: `TestAGraphThatCreatesNothingNeedsARepository`,
  `TestTheRefusalOfALibraryGraphNamesTheGraphAndItsLibrary`, `TestAResumedLibraryRunStillNamesItsGraph`,
  `TestAResumedRunOfALocalLibraryNamesNoPin`;
  `internal/pointer`: `TestAGeneratedNameIsALiteralPath`, `TestTheGuardIsAskedAboutEachPathOfTheCommit`,
  `TestTheTreeThatTheGuardPassedIsCommitted`, `TestTheShrinkGuardReadsTheTreeThatIsCommitted`; in Gungnir `TestTheKeyCreatesReachesTheFlatGraph`; in Voluspa
  `TestAChangeCreatesNoRepository`, `TestOnlyTheGraphsOfNewSoftwareCreateRepositories`
- **Shown by:** `go test ./internal/guardrail ./internal/pointer ./internal/remote ./internal/run ./internal/engine`, and `go test .` in Voluspa
- **Layer:** engine/odin, engine/gungnir for the key `creates`, and libraries/voluspa for the graphs
- **Size:** S
- **Depends on:** layers-resolve-show-check-T002 (a pin of Gungnir that holds it)

### What the plan says

`Check` and `CheckPaths` returned early when there was no list. They go on with an empty one instead, and `whyGuarded` adds
the built-in reason, as it does for `guardrails.yaml`. The paths are `schema.GuardrailsFolder`, what is below it, and
`.ygg` itself, which git names only when it is no folder. This task may land before T014, and it MUST land before T016,
the first hierarchy file.

## layers-resolve-show-check-T016: the company's hierarchy file

- **Acceptance criteria:**
  - [x] Before the merge, the `ygg` that the operator runs is built from an Odin with T015. The pull request names its
        commit. From here on, no hierarchy file lies in a repository unguarded.
  - [x] The file has no `parent:` and lists `.github`, `mimir` and `ouroboric-packages`.
  - [x] A copy of `mimir` whose file names `ouroboric` passes `ygg layers check --parent ouroboric-dev/ouroboric`; before
        the merge the check says that `ouroboric` does not list it.
  - [x] `layers check` in the company umbrella ends with `chain: ouroboric`.
  - [x] The script's check passes as before.
- **Requirement:** R20
- **Named test:** none; the file is data. `TestHierarchyLoads` of T002 holds its form.
- **Shown by:** `pre-commit run --all-files`, and `layers check` built from Gungnir's tag
- **Layer:** the company umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T013, and layers-resolve-show-check-T015 in the operator's own `ygg`

## layers-resolve-show-check-T017: Yggdrasil's hierarchy file, baseline and hook

**Guarded:** `standards/**`. It adds two entries to the baseline.

- **Acceptance criteria:**
  - [x] The file names `ouroboric` as `parent:`. The baseline holds `.ygg/guardrails/**`, `.pre-commit-config.yaml` and
        every entry of today.
  - [x] `lint` runs `check-layers` with `--parent ouroboric-dev/ouroboric` beside `check-standards`. Both pass, and the
        last line names the chain `ouroboric > yggdrasil`.
  - [x] With the `parent:` line taken out in a local copy, the hook fails and names `ouroboric-dev/ouroboric` and
        `none`.
  - [x] With `.github/workflows/**` taken out of the baseline in a local copy, `ygg layers check` exits 1 and names
        the file, the entry and `ouroboric`.
  - [x] The pointers of Gungnir and Odin are at the merged commits of T013 to T015.
- **Requirement:** R20, R21, R22
- **Named test:** none of its own; the hook is the test, and the third point is its failing case.
- **Shown by:** `pre-commit run check-layers --all-files`
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T014, layers-resolve-show-check-T015, layers-resolve-show-check-T016

## layers-resolve-show-check-T018: the eleven submodules of Yggdrasil

- **Acceptance criteria:**
  - [x] Eleven pull requests with the same change: a `hierarchy.yaml` that names `yggdrasil`, and the hook with
        `--parent ouroboric-dev/yggdrasil`. `bifrost` gains the new hook and not the script's.
  - [x] In each, the last line of the hook names the chain `ouroboric > yggdrasil > <name>`.
  - [x] In a clone of `odin` alone, `ygg layers show` prints that chain, `OU-HV-02` under `ouroboric` and `YG-HV-01`
        under `yggdrasil`. `ygg layers check --parent ouroboric-dev/yggdrasil` exits 0. With no `parent:` line, with
        no file and with another repository as `parent:` it exits 1, and names the layer it wanted and the one it found.
        Note (2026-12-31): with no file the exit code is 1 once the removal is staged; a file deleted and not staged
        ends with 2 and says so.
  - [x] No other file changes. The tests of each leaf pass, also those that list the files of the repository.
- **Requirement:** R20, R22
- **Named test:** none; as T017
- **Shown by:** `pre-commit run check-layers --all-files` in each, and one table of the eleven last lines
- **Layer:** the eleven submodules
- **Size:** S for each repository; three sessions: the four of `engine/`, the four of `realms/`, then `libraries/` and
  `bifrost`. Each repository is judged alone.
- **Depends on:** layers-resolve-show-check-T017

## layers-resolve-show-check-T019: the four other children of the company

- **Acceptance criteria:**
  - [x] As T018, for `asgard`, `.github`, `mimir` and `ouroboric-packages`, with `ouroboric` as the layer. The last
        line names the chain `ouroboric > <name>`.
- **Requirement:** R20, R22
- **Named test:** none; as T017
- **Shown by:** as T018
- **Layer:** the four repositories
- **Size:** S
- **Depends on:** layers-resolve-show-check-T016

## layers-resolve-show-check-T020: Yggdrasil checks its tree, and the design is put right

- **Acceptance criteria:**
  - [x] The eleven pointers are at the merged commits of T018, and the hook's `args` gain `--children`.
  - [x] The hook names each of the eleven with `ok`, at the head and at the pin.
  - [x] With one pointer moved back to a commit from before T018 in a local copy, the hook fails and names that
        submodule and the commit.
  - [x] §5.9 of the layers design says what R25 asks for, with the date, and nothing else in it changes.
- **Requirement:** R11, R22, R25
- **Named test:** none of its own; the hook is the test, and the third point is its failing case.
- **Shown by:** `pre-commit run check-layers --all-files`
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T018

## layers-resolve-show-check-T021: the company checks the whole tree

**Guarded:** `standards/**` and `products/yggdrasil`, whose move is a release.

- **Acceptance criteria:**
  - [x] The pointers of `yggdrasil` and `asgard` are at the merged commits of T020 and T019. The baseline gains
        `.ygg/guardrails/**` and `.pre-commit-config.yaml`, and keeps its entries.
  - [x] `scripts/testdata/check-standards/yggdrasil-baseline.yaml` gains the two entries too, so the script's test passes.
  - [x] The hook with `--children` names all sixteen repositories below with `ok`, and `check-standards` passes beside
        it. The time of both is in the pull request.
- **Requirement:** R20, R21, R22
- **Named test:** `scripts/tests/check-standards.test.sh`: "data ok (the real baselines)" fails before the copy of the
  test data is changed
- **Shown by:** `pre-commit run check-layers --all-files` and the test
- **Layer:** the company umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T019, layers-resolve-show-check-T020

## layers-resolve-show-check-T022: the daily check

**Guarded:** `.github/workflows/**`. The operator pushes the branch, since the bot cannot.

- **Acceptance criteria:**
  - [x] `make check-layers` runs the hook `check-layers` of `.pre-commit-config.yaml` on the whole repository, and
        nothing else. A workflow calls it once a day and on demand, with `contents: read` and no secret, and its `run:`
        steps are only `make`.
  - [x] A run by hand is green and names the sixteen repositories.
        Note (2026-12-31): no run was started by hand. Two runs that the schedule started are green and name the
        sixteen: [2026-12-30](https://github.com/ouroboric-dev/ouroboric/actions/runs/52725082546) and
        [2026-12-31](https://github.com/ouroboric-dev/ouroboric/actions/runs/52942772764).
- **Requirement:** R22
- **Named test:** none of its own; the run is the proof. `actionlint` in `lint` checks the workflow's form.
- **Shown by:** `make check-layers`, and `gh run list --workflow layers.yml` through `as-bot.sh`
- **Layer:** the company umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T021

### What the plan says

The target takes the command from `PRE_COMMIT`, by default `pre-commit`. The workflow sets it to
`pipx run pre-commit==4.6.2`, the version of `lint.yml`, in the `env:` of the step, because OU-WI-03 allows no value with
spaces in a `run:`. The workflow uses only actions that `lint.yml` uses, at the same commits, since the organisation
allows only listed ones.

GitHub tells one person of a failed scheduled run: whoever added the workflow, last changed its schedule or last turned
it on again. So the founder merges this pull request, with no auto-merge by the bot, turns the workflow off and on once,
and turns on the messages for failed workflows.

## layers-resolve-show-check-T023: the scripts that write the hook

- **Acceptance criteria:**
  - [x] `add-ci.sh --add layers --parent org/top` appends the piece with `--parent, org/top` and no mark. `--parent`
        without `--add` adds the piece. The piece without `--parent`, `--parent org`, and a mark in another piece: exit
        2 and nothing written.
  - [x] `new-repo.sh` with a parent makes a first commit with the `hierarchy.yaml` and the hook, and prints the line
        for the layer above, with `.git` at the end as in R5. With the config's `parent` and `--private` it writes neither, and with `--private
        --parent org/top` both. With a config that has no `parent` it does what it does today.
        In each case without a layer it prints the line of R23 that says that no rule from above binds the repository.
- **Requirement:** R23
- **Named test:** `scripts/tests/add-ci.test.sh`: "the layers piece names its parent", "the layers piece without a
  parent is refused"; `scripts/tests/new-repo.test.sh`: "a new repo names its layer", "a private repo gets no parent
  from the config"; `scripts/tests/repo-config.test.sh`: "parent has the form OWNER/NAME"
- **Shown by:** the three tests
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** layers-resolve-show-check-T016

### What the plan says

`repo-config.sh` refuses a key it does not know, so it learns `parent` here. Only the founder runs `add-ci.sh` and
`new-repo.sh`; their tests use the fakes of today.

## layers-resolve-show-check-T024: the comparison with the script

- **Acceptance criteria:**
  - [x] A table in the proposal's part Measured has one line for each of the seventeen repositories: the commit, the
        script's verdict, the check's verdict and the date, all on one day. `bifrost` is run by hand with the script.
  - [x] It also has the verdicts of both on six broken copies. Five are of `yggdrasil`: a dropped entry of the
        baseline, a rule ID used twice, a `Tightens:` with a weaker word, an exception that has expired, and a scope that
        names no repository. One is of `odin`, with a baseline of its own whose `min_age_days` is 7.
  - [x] Each pair agrees as R24 says. A pair that differs by a known difference has the line of R24 beside it, with the file
        that holds it. **What stops the work:** a pair that differs in any other way. Then the script stays until the
        difference is mended or the founder accepts it.
  - [x] The table has the link of a green run of the daily check that its schedule started, and that names all
        sixteen.
- **Requirement:** R24
- **Named test:** none; this task writes no code. Its proof is the table with the commands.
- **Shown by:** the table
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** layers-resolve-show-check-T022

## layers-resolve-show-check-T025: the script's hook leaves the repositories

- **Acceptance criteria:**
  - [x] Fifteen pull requests that take the hook `check-standards` out of `.pre-commit-config.yaml`, and nothing else.
        The hook `check-brand`, where a repository has it, stays.
        Note (2026-12-31): fifteen merged. In `midgard-react`, #84 was closed and #86 merged in its place.
  - [x] In each, `lint` passes with `check-layers`.
        Note (2026-12-31): `lint` passed in all fifteen; the `test` check of havamal #21 failed.
  - [x] The founder has read the table of T024 before the first one merges.
- **Requirement:** R24
- **Named test:** none; as T017
- **Shown by:** `git grep -c check-standards -- .pre-commit-config.yaml` finds nothing in each repository
- **Layer:** the repositories that run the hook today
- **Size:** S for each repository; four sessions: the three groups of T018 without `bifrost`, then `yggdrasil` and the
  four of T019
- **Depends on:** layers-resolve-show-check-T024

## layers-resolve-show-check-T026: the script goes

**Guarded:** `standards/**` and `products/yggdrasil`. It removes no rule and no entry of a list.

- **Acceptance criteria:**
  - [x] `check_standards.py`, its test, its test data, its hook, the piece `standards` and its entries in
        `pyproject.toml` are gone. `brand-copy` still installs, and its test passes.
  - [x] `git grep -n -e check_standards -e check-standards` in the company umbrella finds only dated records: design
        documents, plans, changes, the journal and the frozen baselines under `scripts/testdata/b463/`.
  - [x] The comments in `images_scan.py` and `brand_copy.py`, the text of `qwen-loop-drive.sh` with its test, and
        `docs/1-company/repos.md` no longer hold the words `check_standards` and `check-standards`. The line of
        `qwen-loop-drive.sh` and that of `repos.md` name `check-layers` in their place.
  - [x] The company's documents of R25, `standards/one-way-in.md` among them, say what it asks for, and
        the row of `AGENTS.md` names `check-layers`. `standards/docs.md` shows `new-repo.sh` with `--parent`, and says what
        it does.
        Note (2026-12-31): `standards/one-way-in.md` does not speak of the chain. It says "a check in the product's own
        `lint`, beside `check-layers`", since nothing yet plans that `check-layers` checks OU-WI-02.
  - [x] A trial pull request in `odin` that takes out only `parent:` fails `lint`. It is closed and not merged.
  - [x] B-402 to B-405 are closed in the tracker, or in the frozen backlog if they are still there.
- **Requirement:** R23, R24, R25
- **Named test:** `scripts/tests/add-ci.test.sh`: "no piece named standards"; `scripts/tests/brand-copy.test.sh`
  passes; `scripts/tests/qwen-loop-drive.test.sh`: the case on the environment fact
- **Shown by:** the `git grep` above, and the tests
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** layers-resolve-show-check-T023, layers-resolve-show-check-T025
