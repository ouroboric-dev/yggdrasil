---
title: "The beads adapter runs bd in a container and syncs tasks"
status: accepted
date: 2026-12-25
related: ["delta.md", "proposal.md"]
---

**Goal:** `ygg backlog` works on a tracker whose `bd` exists only in an image, and the tracker's remote learns of
every change, with one function that starts every `bd` container.

**Approach:** Gungnir carries the settings to the adapter and the news about the copy back. Odin passes both on.
Bifrost gains the settings, then one function with two shapes, then the sync, then the command line for scripts. The
company's script drops its own function last, so it works at every step.

**Spec:** [the proposal](proposal.md), [the delta](delta.md) (R1 to R21), and the
[tracker adapters design](../../../1-product/design/2026-12-22-tracker-adapters-design.md) §5.2 to §5.6.

**How it is built:** outside the factory, one pull request for each task, in the order below. Each task but the first
writes its named test first and sees it fail on the parent commit. The commands of a leaf are `go test ./...` and
`go vet ./...`; a script's test is the file named in its task.

## Constraints of every task

- No test uses a real engine, agent, key, `bd` or network. `podman`, `ssh-add` and `bd` are fakes in a folder that is
  the whole `PATH` of the program under test, and the clock is a variable that a test sets.
- An entry with no settings behaves as before. The adapter's tests of today pass unchanged; a task that must touch one
  says so.
- No message, answer, log line or test output holds the contents or the path of a key file.
- A program is started as an argument list, with no shell.
- The container's arguments are the table of R11, in one place. A test compares the whole argument list, not parts.
- The other two adapters, their tests and their conformance setups do not change.
- A behaviour change carries its lines of the leaf's architecture page in the same pull request.
- Never use the company's tracker, its key or its agent to try something out.

## Review focus

Inputs that the delta implies and that are most likely to bite. Each has its test in the task named.

1. A read with the agent stopped: it answers, and starts no container of the sync shape (T005).
2. A copy that was never pulled, a last pull in the future, and one that is exactly as old as the limit (T005).
3. `bd dolt pull` that exits 0 and says that there is no remote: not a pull (T005).
4. An update that is made and not sent, in a run: nothing is sent again, and the next update sends it (T003, T005).
5. A push that takes too long: the adapter answers before `ygg` stops it, and no container is left (T005).
6. An agent that holds the right key and a second one (T005).
7. `sync: true` in the config, which is not text (T002).

## beads-adapter-container-T001: measure a tracker of a few hundred items

- **Acceptance criteria:**
  - [ ] The proposal's part Measured has a second table for a tracker of at least 300 items: the operations of the
        first table, `create`, `update`, `comments add`, a push with one change, and the size of the database folder.
  - [ ] It gives the sum for each operation of the protocol, by the commands that the adapter runs: an `add` is
        pull, `list`, `create`, `update`, `show`, push.
  - [ ] If a sum is above 30 seconds, or a pull or a push above 15, the work stops here and the founder decides: the
        limits of R18 would not hold.
- **Named test:** none; this task writes no code. Its proof is the table, with the date, the `bd` version and the
  commands.
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** a throwaway private repository and a deploy key for it, which the founder makes

### What the plan says

Work on a throwaway tracker, never the company's. Point the company's script at it with `TRACKER_REPO`,
`TRACKER_KEY`, `TRACKER_SOCKET` and `TRACKER_DATA`, all in a new folder. The script clones a tracker and does not start
one, so the first database is made by hand in a container of the script's image and pushed once. Fill it with
`TRACKER_NO_SYNC=1` and made-up items of about 1 KB, a third with a comment. Take the median of five runs of each
line. The plain lines need no repository and can be measured first.

## beads-adapter-container-T002: Gungnir carries an adapter's settings and the news about its copy

- **Acceptance criteria:**
  - [ ] An entry with `settings: {run: container, sync: yes}` loads, and `f.Trackers[0].Settings` holds the two texts.
  - [ ] `sync: true`, a number, an empty value, a nested map, and a name such as `Run` or `pull-after` are each refused
        with the file name in the message. `settings` in the `tracker` block of an `umbrella.yaml` is refused.
  - [ ] A request with `target.settings` validates; one with a value that is not text does not. A target without
        settings is written as before, with no `settings` key.
  - [ ] `not_sent` validates in the answers to `add`, `update` and `delete` alone; `stale` and `as_of` in those to
        `get` and `list` alone; none in an answer with an error. An empty text and an `as_of` that is no time are
        refused.
  - [ ] The suite passes the settings of the seeded target on every request. Against the sample adapter,
        `settings-refused`, `not-sent` and `stale-read` pass; against a sample that breaks each rule they fail; with a
        setup that cannot provoke them they are `Skipped`.
- **Named test:** `schema/factory_trackers_test.go`: `TestFactoryTrackerSettings`, and new cases in
  `TestFactoryRefusesABadTracker`; `schema/tracker_protocol_test.go`: `TestValidateTrackerRequestAcceptsSettings`,
  `TestValidateTrackerAnswerChecksTheNewsOfTheCopy`; `trackertest/trackertest_test.go`: `TestSettingsRefused`,
  `TestNotSent`, `TestStaleRead`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** beads-adapter-container-T001

### What the plan says

```go
// schema/factory.go, in FactoryTracker
Settings map[string]string `yaml:"settings"` // for the adapter, as text; optional and never a credential

// tracker_protocol.go
const (
	TrackerSettingRun   = "run"       // the one setting that ygg reads too
	TrackerRunContainer = "container" // the adapter starts containers, so ygg hands it the engine
)
// in TrackerTarget
Settings map[string]string `json:"settings,omitempty"`
// in TrackerAnswer
NotSent string `json:"not_sent,omitempty"` // add, update, delete: made here, not sent, and why
Stale   string `json:"stale,omitempty"`    // get, list: a wanted pull did not happen, and why
AsOf    string `json:"as_of,omitempty"`    // get, list: the last pull, when the answer is from the copy

// trackertest/types.go
FaultNotSent FaultKind = "not_sent"
FaultStale   FaultKind = "stale"
// SettingsSetup is a Setup whose adapter takes settings. A Setup may implement it.
type SettingsSetup interface {
	// BadSettings returns settings that the adapter must refuse.
	BadSettings(ctx context.Context) (map[string]string, error)
}
```

A map makes `FactoryTracker` a type that `==` does not take. `TestFactoryTrackers` compares two entries with `!=`, so
those two comparisons become `reflect.DeepEqual`. `TestTrackerRequestWritesItsTarget` counts the fields of
`TrackerTarget`; its count becomes 3. No other test of today changes. The JSON schema's `target` refuses names that it
does not know, so it gains `settings`. The sample adapter in `trackertest/testdata/adapter` takes one setting for the
new cases. The architecture page names the settings, the two words, the three fields and the three cases, and
`docs_test.go` looks for them.

## beads-adapter-container-T003: Odin hands over the settings and the engine, and passes the news on

- **Acceptance criteria:**
  - [ ] Every request, `describe` included, holds the entry's settings in its target; an entry without settings gives
        the request that it gave before, byte for byte.
  - [ ] With `run: container` the adapter's environment holds `CONTAINER_HOST` with the config's `sandbox.engine`,
        also when `ygg` has another `CONTAINER_HOST`. With `run: host`, or no settings, it holds none.
  - [ ] `run: container` in a config with no `sandbox.engine`, or with a `sandbox.mounts` entry, is refused with the
        messages of R6 and exit code 2, and the adapter did not run.
  - [ ] `ygg backlog add`, `update` and `delete` print a warning for `not_sent`; `list` and `get` print one for `stale`
        and the age for `as_of`; standard output, with and without `--json`, and the exit code are as without them.
  - [ ] A run whose update is answered with `not_sent` goes on, saves the item's new state, warns, and leaves no
        `tracker-pending.json`. An update that is answered `unreachable` is kept as before.
- **Named test:** `internal/backlog/adapter_test.go`: `TestDoPassesTheSettings`; `internal/backlog/config_test.go`:
  `TestResolveHandsTheEngineToAContainerEntry`; `internal/cli/backlog_test.go`: `TestBacklogPrintsTheNewsOfTheCopy`;
  `internal/cli/runitem_test.go`: `TestRunItemNotSentIsNotKept`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** beads-adapter-container-T002 (and Odin's `go.mod` at the Gungnir that holds it, in this pull request)

### What the plan says

`Config.Do` puts `c.Entry.Settings` into the target. `backlog.Resolve` adds `CONTAINER_HOST` after its loop over the
environment, and refuses beside its other refusals, before it asks for the token. One helper writes the lines:

```go
// internal/backlog/adapter.go
// News returns the lines a person should see about the tracker's copy, or nil. now is the time the age is counted to.
func News(ans gungnir.TrackerAnswer, now time.Time) []string
```

The callers that drop the answer today take it: the commands of `internal/cli/backlog.go`, and `readItem`, `send`,
`resendComment`, `warnChanged` and `sendPending` of `internal/cli/runitem.go`. A line passes through `spaced`, as other
text of a tracker does. The adapters of these tests are the scripts that the tests write today; none is a real one.

## beads-adapter-container-T004: Bifrost runs bd in a container through one function

- **Acceptance criteria:**
  - [ ] Each setting of R8 is taken, defaulted and refused as R8 and R9 say, from one table of cases, and a refusal
        has run no program. `describe` refuses the same.
  - [ ] With `run: container` and `sync: no`, every operation gives the answers that it gives with `bd` on the host,
        with no `bd` on `PATH`.
  - [ ] The argument lists of the plain and the sync shape are those of R11, compared whole, and differ in the network
        and the socket alone.
  - [ ] A scope folder with no `.beads`, a missing image, an engine that does not answer and a missing `podman` are
        each refused with `unreachable` and the message of R18, and no container started.
  - [ ] A command that runs past its time is ended and its container removed by name.
  - [ ] The environment of `podman` holds no token and no `SSH_AUTH_SOCK`.
  - [ ] The conformance suite passes with `run: container` as well as with no settings.
  - [ ] Until T005, an entry that syncs is refused with `unsupported`, so none seems to sync that does not.
- **Named test:** `trackers/beads/settings_test.go`: `TestSettings`; `trackers/beads/container_test.go`:
  `TestContainerArguments`, `TestContainerRefusals`, `TestALateContainerIsRemoved`, `TestPodmanGetsNoSecret`;
  `trackers/beads/conformance_test.go`: `TestConformanceInAContainer`
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** beads-adapter-container-T002 (and Bifrost's `go.mod` at the Gungnir that holds it), T003

### What the plan says

```go
// settings.go
type settings struct {
	container          bool
	image, name, actor string
	sync               bool
	pullAfter          time.Duration
	socket, print      string // print is the fingerprint
}
func parseSettings(scope string, in map[string]string) (settings, error)

// container.go
type shape int
const ( plain shape = iota; syncing )
// containerArgs is the one place that writes the arguments of podman run for bd.
func containerArgs(s settings, scope string, sh shape, name string, stdin bool, bd []string) []string

// bd.go: runBD becomes a method of a runner that holds the scope and the settings; get, list, add, update and
// remove take the runner in place of the scope.
```

The fake engine is `internal/fakepodman`, built as `podman` like `internal/fakebd` is built as `bd`. It writes its
arguments and the names in its environment to a file beside its own program, since the adapter gives it no variable of
the test. `image exists` answers by a file there. For `run` it maps `/data` back to the mounted folder and starts the
fake `bd` that lies beside it, under another name than `bd`, so a call that skips the container finds none. `rm -f` is
recorded. The setup of the suite gives `Target.Settings` and implements `SettingsSetup`; its unreachable fault keeps the
settings.

## beads-adapter-container-T005: Bifrost pulls and pushes

- **Acceptance criteria:**
  - [ ] For each operation, with a last pull two minutes old: a change runs pull, its commands, push; a read runs its
        command alone. Only the pull and the push have a network and the socket.
  - [ ] A read with the agent stopped answers every item: with a last pull of two minutes it holds `as_of`, and
        `ssh-add` did not run; with one of ten minutes it holds `stale`, which names the agent, and no container of the
        sync shape started. The same with no key, another key, two keys, a pull that fails, and a lock that is taken.
  - [ ] A read tries a pull with no `last-pull`, with one that is no time, with one an hour in the future, and with one
        a second older than the limit; it tries none at exactly the limit. With `pull_after: 0s` it always tries.
  - [ ] A change with the agent stopped, with no key, with another key or with two keys is refused with the message of
        R18, and no container started. A change whose pull fails is refused, and the database is unchanged.
  - [ ] A pull that exits 0 without `Pull complete.` failed. A pull that cannot merge gives the message that a person
        must decide.
  - [ ] A change whose push fails answers as a success with `not_sent`, and the mark stays; the next change pushes and
        removes it. An `add` that is sent again after a failed push makes no second item and sends the first.
  - [ ] A command that writes and is cut off answers `unreachable`, says that the change may have been made, and leaves
        the mark.
  - [ ] A push that hangs ends within the limit of R18 and is a push that failed. An update that is `moved` pushes
        only when the mark was there before.
  - [ ] With `run: host` and `sync: yes`, `bd` gets `SSH_AUTH_SOCK` for the pull and the push alone, and only when
        `socket` is set. With no settings no file is written into the scope folder.
  - [ ] A `bd` error that names `/home/x/.ssh/id_test` reaches the answer without that path.
  - [ ] The conformance suite passes with a container that syncs, `not-sent` and `stale-read` included.
- **Named test:** `trackers/beads/sync_test.go`: `TestOnlyASyncHasANetwork`, `TestAReadNeedsNoAgent`,
  `TestTheAgeOfTheCopy`, `TestAChangeNeedsAPull`, `TestAChangeThatIsNotSent`, `TestASyncEndsInTime`,
  `TestTheHostSyncs`, `TestNoKeyPathInAnAnswer`; `trackers/beads/conformance_test.go`: `TestConformanceWithSync`
- **Layer:** integrations/bifrost
- **Size:** L
- **Depends on:** beads-adapter-container-T004

### What the plan says

```go
// sync.go
var now = time.Now            // tests set it
var limits = struct{ whole, lock, pull, command time.Duration }{50 * time.Second, 20 * time.Second, 20 * time.Second, 30 * time.Second}

// beforeRead pulls when the copy is too old, and returns what the answer says about the copy.
func (r *runner) beforeRead() (stale, asOf string)
// change takes the lock, pulls, calls do and pushes when the mark is there. do marks before it writes.
func (r *runner) change(ans gungnir.TrackerAnswer, do func() gungnir.TrackerAnswer) gungnir.TrackerAnswer
// agent.go
// checkAgent asks ssh-add -l at the socket and compares the one key with the fingerprint.
func checkAgent(ctx context.Context, s settings) error
```

The logic of the lock, the mark, the line `complete.` and the reason is that of `sync_now` in `scripts/beads.sh`, and
the answers of the agent are those of `agent_state`: `ssh-add -l` exits 1 for an agent with no key and 2 for none.
`internal/fakebd` learns `dolt pull` and `dolt push`: fields of its JSON file say what each prints, its exit code, how
long it waits and what a pull brings. A fake `ssh-add` is a script that prints the keys that a file beside it names.
The socket of a test is an empty file: the fake never opens it. The tests that set `limits` or `now` do not run in
parallel. The refusal of T004 for an entry that syncs goes.

## beads-adapter-container-T006: `bifrost-beads` serves a script

- **Acceptance criteria:**
  - [ ] With no argument the program answers the protocol, and its tests of today pass.
  - [ ] `bd` runs one container of the plain shape through `containerArgs`, passes output and exit code (0, 7, 126)
        through, and passes standard input only for an argument `-` or one that ends in `=-`.
  - [ ] `--changes` makes the mark before the container starts, and holds the lock shared while it runs.
  - [ ] `sync` pulls and pushes, removes the mark and exits 0; on each failure of T005 it prints one line that starts
        with `not synced:` and exits 1. It gives up after `--wait` when a change still runs.
  - [ ] `bootstrap` runs `bd bootstrap --yes` once in the sync shape.
  - [ ] A bad command line, a bad setting, a missing image, an engine or an agent that is not there are one line that
        starts with `bifrost-beads:`, exit code 125 and no container. `bd -- dolt push` is refused and names `sync`.
  - [ ] The exact command lines that `scripts/beads.sh` will send (T008) are cases of the test.
- **Named test:** `trackers/beads/cmd/bifrost-beads/script_test.go`: `TestScriptBd`, `TestScriptSync`,
  `TestScriptBootstrap`, `TestScriptRefusals`, `TestTheCompanysCommandLines`
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** beads-adapter-container-T005

### What the plan says

`main` calls `run` as today when there is no argument, and `beads.Script(args, stdin, stdout, stderr)` otherwise. The
flags are parsed with the standard `flag` package; `--set` goes into a map and through `parseSettings`, where a name
that is given twice is refused. The fakes are those of T004 and T005. The architecture page gains the table of R19.

## beads-adapter-container-T007: the documents of yggdrasil

- **Acceptance criteria:**
  - [ ] The how-to page `use-beads-as-a-tracker.md` sets up either way from an empty machine, with one example entry
        for each, a table of the settings with their defaults, and a table of each refusal and warning with what to do.
  - [ ] The page says what R20 asks for, and warns of the socket.
  - [ ] The design's §5.4 and §5.6 and the list in `docs/3-using/README.md` agree with the delta.
  - [ ] The pointers of Gungnir, Odin and Bifrost are at the merged commits of T002 to T006.
  - [ ] No page names an operator, a home folder or a key.
- **Named test:** none of its own; `pre-commit run --all-files` passes. The two example entries are copies of cases that
  T002's `TestFactoryTrackerSettings` loads and T004's `TestSettings` accepts, so those tasks hold them from the start.
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** beads-adapter-container-T006

### What the plan says

The page has the style `procedure`, like `watch-your-runs.md`, and the parts: choose a way, set up the host way, set up
the container way, check it with `ygg backlog list`, what a message means, limits. It takes what the image must hold
from the company's `scripts/beads/Containerfile` and `ssh_config`, in words and not as a copy. After this task a person
tries the first three success criteria of the proposal once, on the throwaway tracker of T001, and writes the result
into Bifrost's architecture page beside the `bd` version.

## beads-adapter-container-T008: the company's script starts bd through the adapter

- **Acceptance criteria:**
  - [ ] `scripts/beads.sh` holds no `podman run` of `bd`: its one `run` is the dashboard's, and the test greps for it.
  - [ ] Each reading command calls `bifrost-beads bd` once, without `--changes`; each changing one calls it with
        `--changes`, then `bifrost-beads sync`; `setup` calls `bootstrap` on the new folder. All go through
        `ygg-engine.sh run`.
  - [ ] Without the program the script exits 2 and prints the build command, and nothing has started. `status`,
        `agent` and `dashboard` work without it.
  - [ ] The cases of today on exit codes, `NOT SYNCED:`, `may not have run`, the agent gate, `TRACKER_NO_SYNC` and
        `TRACKER_LOCK_WAIT` pass; those on the arguments of a `bd` container have moved to Bifrost (T004, T006), and
        the pull request lists each one with its new place.
  - [ ] No case shows that the script gives a program the path of the private key, `ssh-keygen` and `ssh-add` apart.
- **Named test:** `scripts/tests/beads.test.sh`: "bd runs through bifrost-beads", "a missing bifrost-beads names the
  build command", "the script starts no bd container of its own"
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** beads-adapter-container-T007 (the umbrella's yggdrasil pointer at it)

### What the plan says

`bd_run`, `lock`, `unlock` and the body of `sync_now` go. One function builds the settings from the script's own:
`run=container`, `image`, `name=ouroboric-beads`, `actor`, `socket`, and `fingerprint` from `ssh-keygen -lf` on the
`.pub` file, which `agent_state` computes today. The build command is
`go build -C <yggdrasil>/integrations/bifrost -o "$(go env GOPATH)/bin/bifrost-beads" ./trackers/beads/cmd/bifrost-beads`,
where `<yggdrasil>` is the folder above `YGG_SCRIPTS`. The program's exit code 125 meets the script's branch for a
container that did not start, which asks the engine and the image what was wrong, as today. The script writes
`NOT SYNCED:` from the line `not synced:` and adds its own advice. The test puts a fake `bifrost-beads` in
`BIFROST_BEADS_CMD`, which records its arguments and answers as the fake `podman` does for `bd` today.
`docs/2-engineering/task-tracker.md` gains the program among the requirements and the build among the steps, and the
row of `AGENTS.md` names it.
