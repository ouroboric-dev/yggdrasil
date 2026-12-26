---
title: "The beads adapter runs bd in a container and syncs tasks"
status: accepted
date: 2026-12-25
related: ["delta.md", "proposal.md"]
---

**Goal:** `ygg backlog` works on a tracker whose `bd` exists only in an image, and the tracker's remote learns of
every change, with one function that starts every `bd` container.

**Approach:** Gungnir carries the settings to the adapter and the news about the copy back. Odin passes both on.
Bifrost gains the settings, then one function with two shapes, then the sync of changes, then that of reads, then the
command line for scripts. The
company's script drops its own function last, so it works at every step.

**Spec:** [the proposal](proposal.md), [the delta](delta.md) (R1 to R21), and the
[tracker adapters design](../../../1-product/design/2026-12-22-tracker-adapters-design.md) §5.2 to §5.6.

**How it is built:** outside the factory, one pull request for each task, in the order below. Each task but the first
writes its named test first and sees it fail on the parent commit. The commands of a leaf are `go test ./...` and
`go vet ./...`; a script's test is the file named in its task.

## Constraints of every task

- No test uses a real engine, agent, key, `bd` or network. `podman`, `ssh-add` and `bd` are fakes in a folder that is
  the whole `PATH` of the program under test, and the clock is a variable that a test sets.
- An entry with no settings behaves as before, in version 1 of the protocol. The tests of today pass unchanged; a task
  that must touch one names it.
- No message, answer, log line or test output holds the contents or the path of a key file.
- A program is started as an argument list, with no shell.
- The container's arguments are the table of R11, in one place. A test compares the whole argument list, not parts.
- Every top-level test in Odin's `internal/cli` starts with `t.Parallel()` or carries `// serial: <why>`.
- A test sets `HOME` to a folder of its own, so none writes into the operator's state.
- The other two adapters, their tests and their conformance setups do not change.
- A behaviour change carries its lines of the leaf's architecture page in the same pull request.
- Never use the company's tracker, its key or its agent to try something out.

## Review focus

Inputs that the delta implies and that are most likely to bite. Each has its test in the task named.

1. A read with the agent stopped: it answers, and starts no container of the sync shape (T006).
2. A copy that was never pulled, a last pull in the future, and one that is exactly as old as the limit (T006).
3. `bd dolt pull` that exits 0 and says that there is no remote: not a pull (T005).
4. An update that is made and not sent, in a run: nothing is sent again, and the next read sends it (T003, T006).
5. A push that takes too long, and a removal that hangs: the adapter answers before `ygg` stops it (T005).
6. An agent that holds the right key and a second one (T005).
7. An old adapter and an entry with settings: refused, and only `describe` was sent (T003).
8. A socket that a link leads into the scope folder, and a scope folder that a link leads into a repository (T004).
9. A database whose remote is not the one of the settings: nothing is pushed (T005).
10. `sync: true` in the config, which is not text (T002).

## beads-adapter-container-T001: measure a tracker of a few hundred items

- **Acceptance criteria:**
  - [x] The proposal's part Measured has a second table for a tracker of at least 300 items: the operations of the
        first table, `create`, `update`, `comments add`, a push with one change, and the size of the database folder.
  - [x] It gives the sum for each operation of the protocol, by the commands that the adapter runs: an `add` is
        pull, `list`, `create`, `update`, `show`, push.
  - [x] The first table's checks are timed too: `podman image exists`, `ssh-add -l` and `bd dolt remote list`, together.
  - [x] It gives the longest of the five runs too, and the shares of R18 are confirmed or changed from it: each share
        is at least twice the median. When the shares do not fit into 55 seconds, the work stops and the founder
        decides.
  - [x] It says what `bd dolt remote list` prints, and that a push goes to that address and nowhere else, also when
        `sync.remote` in `.beads/config.yaml` names another one. When it does not, R13 needs another check first.
  - [x] It gives the text that is in `.beads/config.yaml` before a `bd bootstrap` beside what `bd dolt remote list`
        prints after it. When `bd` rewrites the address, R13 compares with the rewritten form, and the delta says
        which.
  - [x] It says whether the folder of a tracker that was made by hand (`bd init`) holds a `.git`, and whether one made
        by `bd bootstrap` does. When one does, R9 would refuse it: the work stops and the founder decides.
  - [x] It says what a container that is killed in the middle of a pull leaves behind, and that the next pull works.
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
  - [x] An entry with `settings: {run: container, sync: yes}` loads, and `f.Trackers[0].Settings` holds the two texts.
  - [x] `sync: true`, a number, an empty value, a nested map, and a name such as `Run` or `pull-after` are each refused
        with the file name in the message. `settings` in the `tracker` block of an `umbrella.yaml` is refused.
  - [x] A request of version 2 with `target.settings` validates; one of version 1 with it does not, and neither does a
        `describe` of version 2. A target without settings is written as before, with no `settings` key.
  - [x] In version 2, `not_sent` validates in every answer, one with an error too; `stale` and `as_of` in those to
        `get` and `list` without an error alone. In version 1 none of them does. An empty text and an `as_of` that is no
        time are refused.
  - [x] The suite sends version 2 and the settings when the seeded target holds some, and version 1 when it holds none.
        Against the sample adapter the four new cases pass; against a sample that breaks each rule they fail; the three
        that need a setup are `Skipped` with one that cannot provoke them.
- **Named test:** `schema/factory_trackers_test.go`: `TestFactoryTrackerSettings`, and new cases in
  `TestFactoryRefusesABadTracker`; `schema/tracker_protocol_test.go`: `TestValidateTrackerRequestVersions`,
  `TestValidateTrackerAnswerChecksTheNewsOfTheCopy`; `trackertest/trackertest_test.go`: `TestVersionRefused`,
  `TestSettingsRefused`, `TestNotSent`, `TestStaleRead`
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** beads-adapter-container-T001

### What the plan says

```go
// schema/factory.go, in FactoryTracker
Settings map[string]string `yaml:"settings"` // for the adapter, as text; optional and never a credential

// tracker_protocol.go; TrackerProtocolVersion stays 1
const TrackerProtocolVersionSettings = 2 // version 1 with settings in the target and the news about the copy

const (
	TrackerSettingRun   = "run"       // the one setting that ygg reads too
	TrackerRunContainer = "container" // the adapter starts containers, so ygg hands it the engine
)
// in TrackerTarget
Settings map[string]string `json:"settings,omitempty"` // version 2
// in TrackerAnswer, version 2
NotSent string `json:"not_sent,omitempty"` // every answer: a change is made here and not sent, and why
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

These tests of today change, and no other:

- `TestFactoryTrackers` compares two entries with `!=`, which a map forbids: `reflect.DeepEqual` in its place.
- `TestTrackerRequestWritesItsTarget` counts the fields of `TrackerTarget`: 3 in place of 2.
- `TestRunNamesSubtests` counts the cases of the suite: 25 in place of 21.
- `TestValidateTrackerRequestRefusesAMissingVersion` and `TestValidateTrackerAnswerRefusesABadVersion` want version 2
  refused: the version that they want refused becomes 3, and 2 stays refused for `describe`.

The sample adapter in `trackertest/testdata/adapter` learns version 2 and one setting. The architecture page names the
version, the settings, the two words, the three fields and the four cases, and the comment on `TrackerRequest` says that
version 2 is what its rule asks for. `docs_test.go` looks for them.

Added while building:

- The news and a setting's value hold no control character and are more than spaces (R1, R3). A bad name or value of a
  setting is refused by a check in Go that names `trackers[i].settings`, because the schema library reports a bad name
  at a place that has nothing to do with it.
- Two more tests of today changed, since the four cases cannot be added without it: `TestCheckSampleAdapterPasses`
  lists the case names, and `TestEveryRequestCarriesMappedStates` checks the request of an unknown version, which
  `version-refused` sends on purpose, with its version read as 2.
- With a setup that cannot inspect, `version-refused` and `settings-refused` compare a `get` before and after. Where a
  `get` cannot show the change, as with a comment, they are `Skipped` and say that only `invalid` was checked.

## beads-adapter-container-T003: Odin hands over the settings and the engine, and passes the news on

- **Acceptance criteria:**
  - [ ] For an entry with settings, `describe` goes out in version 1 without them, and every other request in version 2
        with them. An entry without settings gives the requests that it gave before, byte for byte.
  - [ ] An adapter whose `describe` answers `versions: [1]` is refused for an entry with settings, with the message of
        R5 and exit code 2, by `list`, `get`, `add`, `update`, `delete` and `run start --item`; it was asked for
        `describe` alone. A kept update of a run stays kept, with a warning.
  - [ ] With `run: container` the adapter's environment holds `CONTAINER_HOST` with the config's `sandbox.engine`,
        also when `ygg` has another `CONTAINER_HOST`. With `run: host`, or no settings, it holds none.
  - [ ] `run: container` in a config with no `sandbox.engine`, or with a `sandbox.mounts` entry, is refused with the
        messages of R6 and exit code 2, and the adapter did not run.
  - [ ] Every command of `ygg backlog` prints a warning for `not_sent`, beside an error too; `list` and `get` print
        one for `stale` and the age for `as_of`; standard output, with and without `--json`, and the exit code are as
        without them.
  - [ ] Every answer is checked with Gungnir's `ValidateTrackerAnswer` before any part of it is used, so an answer with
        news in version 1, with a control character in `not_sent` or `stale`, or with an `as_of` that is no time, is
        refused as an answer that does not parse. Added while building.
  - [ ] A line that `ygg` prints from the news is cut at 500 characters and holds no character that changes the
        direction of text (U+061C, U+200E, U+200F, U+202A to U+202E, U+2066 to U+2069). Added while building.
  - [ ] A run whose update is answered with `not_sent` goes on, saves the item's new state, warns, and leaves no
        `tracker-pending.json`. An update that is answered `unreachable` is kept as before.
- **Named test:** `internal/backlog/adapter_test.go`: `TestDoPassesTheSettings`,
  `TestDoRefusesAnAdapterWithoutVersion2`, `TestDoChecksTheAnswer`; `internal/backlog/config_test.go`:
  `TestResolveHandsTheEngineToAContainerEntry`; `internal/cli/backlog_test.go`: `TestBacklogPrintsTheNewsOfTheCopy`;
  `internal/cli/runitem_test.go`: `TestRunItemNotSentIsNotKept`; `internal/backlog/adapter_test.go`:
  `TestNewsIsCutAndHoldsNoDirectionMark`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** beads-adapter-container-T002 (and Odin's `go.mod` at the Gungnir that holds it, in this pull request)

### What the plan says

`Config.Do` is the one way to the adapter, so it holds the rule: for an entry with settings and an operation other
than `describe`, it asks for `describe` once, keeps the answer in the `Config`, refuses without version 2, and then
sends version 2 with `c.Entry.Settings`. It checks that the answer has the version of the request, and takes an error
of version 1 too. With an error it returns the answer beside it, so that `not_sent` is not lost. `backlog.Resolve`
adds `CONTAINER_HOST` after its loop over the environment, and refuses beside its other refusals, before it asks for
the token. One helper writes the lines:

```go
// internal/backlog/adapter.go
// News returns the lines a person should see about the tracker's copy, or nil. now is the time the age is counted to.
func News(ans gungnir.TrackerAnswer, now time.Time) []string
```

The callers that drop the answer today take it: the commands of `internal/cli/backlog.go`, and `readItem`, `send`,
`resendComment`, `warnChanged` and `sendPending` of `internal/cli/runitem.go`. A line passes through `spaced`, as other
text of a tracker does. Added while building: today `Config.Do` reads an answer as plain JSON, so none of the schema's rules holds for `ygg`.
`Do` checks the bytes of every answer with `schema.ValidateTrackerAnswer`, after it has removed the token from them,
and refuses one that fails as it refuses one that does not parse. `News` cuts each line and removes the characters that
change the direction of text, since the text is the adapter's and a terminal shows it. The adapters of these tests are the scripts that the tests write today; none is a real one.

## beads-adapter-container-T004: Bifrost runs bd in a container through one function

- **Acceptance criteria:**
  - [ ] Each setting of R8 is taken, defaulted and refused as R8 and R9 say, from one table of cases, and a refusal
        has run no program. No refusal prints a password that a `remote` holds.
  - [ ] A value of a setting that holds a control character (U+0000 to U+001F, U+007F to U+009F) is refused before it
        becomes an argument or a variable of any program, whatever `ygg` or a schema checked before. Added while
        building.
  - [ ] These places are refused, each given directly and through a link: a `socket` inside the scope folder; a scope
        folder that is `/`, the home folder or above it, or that holds the state folder; for an entry that syncs, a
        scope folder in a repository or in a linked work tree, whose `.git` is a file. A relative path is refused.
  - [ ] `describe` answers `versions: [1, 2]`. A request of version 1 behaves as before.
  - [ ] With `run: container` and `sync: no`, every operation gives the answers that it gives with `bd` on the host,
        with no `bd` on `PATH`.
  - [ ] The argument lists of the plain and the sync shape are those of R11, compared whole, and differ in the network,
        the socket and the SSH command alone.
  - [ ] A scope folder with no `.beads`, a missing image, an engine that does not answer and a missing `podman` are
        each refused with `unreachable` and the message of R18, and no container started.
  - [ ] A command that runs past its time is ended and its container removed by name, with `rm -f -t 0`.
  - [ ] The environment of `podman` holds no token and no `SSH_AUTH_SOCK`.
  - [ ] The conformance suite passes with `run: container` as well as with no settings.
  - [ ] Until T006, an entry that syncs is refused with `unsupported`, so none seems to sync that does not.
- **Named test:** `trackers/beads/settings_test.go`: `TestSettings`, `TestPlaces`; `trackers/beads/container_test.go`:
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
	remote, socket     string
	fingerprint        string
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
settings. The walk of the scope folder's path follows `resolve` and `outside` of Odin's `internal/credentials/place.go`,
written again here, since Bifrost cannot import a package of Odin.

These tests of today change, and no other: `TestDescribe` (the versions), and `TestHandleInvalid` and
`TestInvalidAnswers`, whose version that is not known becomes 3 and whose messages name both versions.

## beads-adapter-container-T005: Bifrost syncs a change

- **Acceptance criteria:**
  - [ ] A change runs the check of the remote, a pull, its commands and a push, in that order. Only the pull and the
        push have a network and the socket.
  - [ ] A change is refused with the message of R18, and no container started, with the agent stopped, with no key, with
        another key and with two keys. It is refused, and the database is unchanged, when the pull fails, when the lock
        is taken past its share, and when the database's remote is another one, or there are two or none.
  - [ ] A pull that exits 0 without `Pull complete.` failed. A pull that cannot merge gives the message that a person
        must decide.
  - [ ] A change whose push fails answers as a success with `not_sent`, which names `bifrost-beads sync`, and the mark
        stays; the next change pushes and removes it, also when it is itself answered `moved`. An `add` that is sent
        again after a failed push makes no second item and sends the first.
  - [ ] With a fake that waits in the lock, the pull, the work, the push and the removal, each alone and all together,
        the adapter answers within the whole limit. A change with too little time left has written nothing. One that is
        cut off in a write says that the change may have been made, and leaves the mark.
  - [ ] The state folder is the one of R14, with mode 0700, for a scope folder given directly and through a link, and
        the same with `XDG_STATE_HOME` set, not set and set to another folder. A link in place of a folder or of each
        file is not followed: the change is refused and the link's target is unchanged. No file is written into the
        scope folder.
  - [ ] A mark that is made while the push runs is there after it. A push that fails, and an adapter that is killed in
        its push, leave a mark that the next change sends. No sync removes `held`.
  - [ ] When the lock, the checks and the pull each use their whole share, the change still runs. With a second less it
        is refused before its first command.
  - [ ] A `bd` error reaches the answer without the key file that it names: `/home/x/.ssh/id_test`, `~/.ssh/id_test`,
        `.ssh/id_test`, `"/home/x/my keys/id test"`, and `Load key "id_test"`.
- **Named test:** `trackers/beads/sync_test.go`: `TestAChangeSyncs`, `TestAChangeNeedsAPull`,
  `TestTheRemoteIsTheOneNamed`, `TestAChangeThatIsNotSent`, `TestASyncEndsInTime`, `TestNoKeyPathInAnAnswer`;
  `trackers/beads/state_test.go`: `TestStateFolder`, `TestStateFollowsNoLink`, `TestNoMarkIsLost`;
  `trackers/beads/agent_test.go`: `TestCheckAgent`
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** beads-adapter-container-T004

### What the plan says

```go
// state.go
// openState makes and checks the state folder of a scope folder whose links are resolved. It follows no link below
// the state home.
func openState(scope string) (*state, error)

// sync.go
var now = time.Now // tests set it
// limits are the shares of R18; tests shorten them.
var limits = struct{ lock, checks, pull, work, push, remove, beforeWork, beforeWrite time.Duration }{
	lock: 13 * time.Second, checks: 3 * time.Second, pull: 9 * time.Second, work: 8 * time.Second,
	push: 19 * time.Second, remove: 3 * time.Second, beforeWork: 27 * time.Second, beforeWrite: 3 * time.Second,
}

// sync pulls, and pushes when push is set, under the lock that the caller holds.
func (r *runner) sync(ctx context.Context, push bool) error
// change takes the lock, pulls, calls do and pushes when the mark is there. do marks before it writes.
func (r *runner) change(ans gungnir.TrackerAnswer, do func() gungnir.TrackerAnswer) gungnir.TrackerAnswer

// agent.go
// checkAgent asks ssh-add -l at the socket and compares the one key with the fingerprint.
func checkAgent(ctx context.Context, s settings) error
```

The meaning of the mark, the line `complete.` and the reason is that of `sync_now` in `scripts/beads.sh`, and the
answers of the agent are those of `agent_state`: `ssh-add -l` exits 1 for an agent with no key and 2 for none. The files
are opened with `O_NOFOLLOW` and checked to be regular. An entry that syncs is still refused by `Handle`, so that none
has changes that sync and reads that do not; the tests of this task call the runner below that refusal.
`internal/fakebd` learns `dolt pull`, `dolt push` and `dolt remote list`: fields of its JSON file say what each prints,
its exit code, how long it waits and what a pull brings. A fake `ssh-add` is a script that prints the keys that a file
beside it names. The socket of a test is an empty file: the fake never opens it. Tests that set `limits` or `now` do not
run in parallel.

**As built:** done. Added by its review: the strict reading of the remote list and of each file that a sync reads. Left out: nothing of the criteria.

## beads-adapter-container-T006: Bifrost syncs a read when it must, and an entry may sync

- **Acceptance criteria:**
  - [ ] With a last pull two minutes old and nothing unsent, a read runs its command alone, holds `as_of`, and `ssh-add`
        did not run.
  - [ ] A read with the agent stopped and a last pull ten minutes old answers every item from the local copy, `stale`
        names the agent, and no container of the sync shape started. The same with no key, another key, two keys, a
        pull that fails, another remote, and a lock that is taken.
  - [ ] A read tries a pull with no `last-pull`, with one that is no time, with one an hour in the future, and with one
        a second older than the limit; it tries none at exactly the limit. With `pull_after: 0s` it always tries, two
        reads in one second included.
  - [ ] A read that finds the mark pulls and pushes first, however recent the copy is, and then holds none of the three
        texts. When it cannot, it answers, holds `not_sent`, and the mark stays. An answer with an error holds
        `not_sent` too.
  - [ ] A read that waited for the lock while another command pulled and pushed runs no sync of its own.
  - [ ] With `held` alone, a read with a recent copy does not sync and holds `not_sent`; one with an old copy pulls and
        pushes, holds none of the three texts, and `held` stays.
  - [ ] For each operation of the protocol, only the containers of a pull and a push have a network and the socket.
  - [ ] With `run: host` and `sync: yes`, `bd` gets `SSH_AUTH_SOCK` for the pull and the push alone, and only when
        `socket` is set; `ssh-add` never runs.
  - [ ] An entry that syncs is no longer refused, and the conformance suite passes with a container that syncs,
        `not-sent` and `stale-read` included. With no settings no state folder is made.
- **Named test:** `trackers/beads/read_test.go`: `TestAReadNeedsNoAgent`, `TestTheAgeOfTheCopy`,
  `TestAReadSendsWhatIsUnsent`, `TestAReadLooksAgain`, `TestAHeldMark`, `TestTheHostSyncs`;
  `trackers/beads/container_test.go`: `TestOnlyASyncHasANetwork`; `trackers/beads/conformance_test.go`:
  `TestConformanceWithSync`
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** beads-adapter-container-T005

### What the plan says

```go
// read.go
// tooOld says whether a read wants a pull: no record, no time, a time after now, or older than the limit.
func tooOld(last string, now time.Time, limit time.Duration) bool
// beforeRead syncs when the copy is too old or the mark is there, and returns what the answer says about the copy.
func (r *runner) beforeRead(ctx context.Context) (stale, asOf, notSent string)
```

`Handle` sets `not_sent` in one place, from the mark, after the operation. The fakes are those of T005. The architecture
page of Bifrost gains R13 to R18 as they are then built.

**As built:** done. Left out: nothing of the criteria.

## beads-adapter-container-T007: `bifrost-beads` serves a script

- **Acceptance criteria:**
  - [ ] With no argument the program answers the protocol, and its tests of today pass.
  - [ ] `bd` runs one container of the plain shape through `containerArgs`, passes output and exit code (0, 7, 126)
        through, and passes standard input only for an argument `-` or one that ends in `=-`.
  - [ ] `--changes` makes the mark before the container starts, and holds the lock shared while it runs. When a sync
        holds the lock past `--wait`, the command goes on, and the mark is there after both have ended, whichever ends
        last.
  - [ ] `sync` pulls and pushes, removes the mark and exits 0; on a failure of the pull or the push it prints one line
        that starts with `not synced:` and exits 1. It gives up the same way when a change still runs after `--wait`,
        and when a pull or a push hangs: the container is removed and the lock is free.
  - [ ] `bootstrap` runs `bd bootstrap --yes` once in the sync shape, on a new folder whose config holds the remote; a
        remote with a quote, a hash or a colon and a space in it reads back as it was. Then the scope folder holds
        `.beads`, and `status` shows the time. A scope folder that has a `.beads` is refused.
  - [ ] A `bootstrap` that fails, or that exits 0 without `metadata.json`, leaves the scope folder as it was, and a
        second one succeeds.
  - [ ] `status` prints its three lines and starts no program. `mark` makes the mark; `mark --release` leaves
        `not-sent`.
  - [ ] A bad command line, a bad setting, a missing image, an engine or an agent that is not there are one line that
        starts with `bifrost-beads:`, exit code 125 and no container. So is `run=container` without `CONTAINER_HOST`.
  - [ ] `bd -- dolt push`, `--json dolt push`, `--actor me dolt --json pull` are refused and name `sync`; `create "dolt
        push"`, `create dolt push` and `dolt remote list` are not.
  - [ ] The exact command lines that `scripts/beads.sh` will send (T009) are cases of the test.
- **Named test:** `trackers/beads/cmd/bifrost-beads/script_test.go`: `TestScriptBd`, `TestScriptSync`,
  `TestScriptBootstrap`, `TestScriptStatus`, `TestScriptRefusals`, `TestTheCompanysCommandLines`
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** beads-adapter-container-T006

### What the plan says

`main` calls `run` as today when there is no argument, and `beads.Script(args, stdin, stdout, stderr)` otherwise. The
flags are parsed with the standard `flag` package; `--set` goes into a map and through `parseSettings`, where a name
that is given twice is refused. The fakes are those of T004 and T005. The architecture page gains the table of R19.

**As built:** done. Added by its review: the limit of `bootstrap`, the checks on its copy, the end by a signal, and the refused flags and sync steps. `sync --first` and the `Notice:` lines came after it, in a pull request of their own. Left out: nothing of the criteria.

## beads-adapter-container-T008: the documents of yggdrasil

- **Acceptance criteria:**
  - [ ] The how-to page `use-beads-as-a-tracker.md` sets up either way from an empty machine, with one example entry
        for each, a table of the settings with their defaults, and a table of each refusal and warning with what to do.
  - [ ] The page says what R20 asks for: the socket, the repositories, `remote` and its reason, SELinux,
        `sandbox.mounts`, and the full line that sends an unsent change.
  - [ ] The design's §5.2, §5.4 and §5.6 and the list in `docs/3-using/README.md` agree with the delta.
  - [ ] The pointers of Gungnir, Odin and Bifrost are at the merged commits of T002 to T007.
  - [ ] No page names an operator, a home folder or a key.
- **Named test:** none of its own; `pre-commit run --all-files` passes. The two example entries are copies of cases that
  T002's `TestFactoryTrackerSettings` loads and T004's `TestSettings` accepts, so those tasks hold them from the start.
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** beads-adapter-container-T007

### What the plan says

The page has the style `procedure`, like `watch-your-runs.md`, and the parts: choose a way, set up the host way, set up
the container way, check it with `ygg backlog list`, what a message means, limits. It takes what the image must hold
from the company's `scripts/beads/Containerfile` and `ssh_config`, in words and not as a copy. After this task a person
tries the first three success criteria of the proposal once, on the throwaway tracker of T001, and writes the result
into Bifrost's architecture page beside the `bd` version.

**As built:** done, with a way to a new tracker that the page proves on a test Git server, the container way. Left out: the pointers of Gungnir, Odin and Bifrost are not moved, since they need the merged commits. The trial of the proposal's success criteria on the throwaway tracker of T001 was not run, and Bifrost's architecture page does not record it. The two example entries were not compared with the test cases.

## beads-adapter-container-T009: the company's script starts bd through the adapter

- **Acceptance criteria:**
  - [ ] `scripts/beads.sh` holds no `podman run` of `bd`: its one `run` is the dashboard's, and the test greps for it.
  - [ ] Each reading command calls `bifrost-beads bd` once, without `--changes`; each changing one calls it with
        `--changes`, then `bifrost-beads sync`; `setup` calls `bootstrap` on the data folder, and `status`
        then shows the time of the first copy. All go through
        `ygg-engine.sh run`.
  - [ ] Without the program the script exits 2 and prints the build command, and nothing has started. `agent` and a
        read-only `dashboard` work without it; `status` says that it is missing, beside what it can still tell.
  - [ ] `status` shows the last sync and an unsent change from `bifrost-beads status`, and `dashboard start --write`
        calls `mark --hold` first. `dashboard stop` calls `mark --release`, and so does the next `status`, `sync` or
        `dashboard` command after a dashboard that ended by itself. The script makes no `lock`, `not-sent` or
        `last-sync` in the data folder.
  - [ ] An old `not-sent` in the data folder leads to one `mark`, before the old files are removed; when `mark` fails
        they stay.
  - [ ] A `sync` that exits 1 and one that exits 125 each give one line `NOT SYNCED:`, and a command before it keeps its
        own exit code.
  - [ ] The cases of today on exit codes, `NOT SYNCED:`, `may not have run`, the agent gate, `TRACKER_NO_SYNC` and
        `TRACKER_LOCK_WAIT` pass, with the mark read from the program and not from the data folder; those on the
        arguments of a `bd` container have moved to Bifrost (T004, T007), and the pull request lists each one with its
        new place.
  - [ ] No case shows that the script gives a program the path of the private key, `ssh-keygen` and `ssh-add` apart.
- **Named test:** `scripts/tests/beads.test.sh`: "bd runs through bifrost-beads", "a missing bifrost-beads names the
  build command", "the script starts no bd container of its own"
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** beads-adapter-container-T008 (the umbrella's yggdrasil pointer at it)

### What the plan says

`bd_run`, `lock`, `unlock` and the body of `sync_now` go. One function builds the settings from the script's own:
`run=container`, `image`, `name=ouroboric-beads`, `actor`, `socket`, `remote` from the repository's name, and
`fingerprint` from `ssh-keygen -lf` on the `.pub` file, which `agent_state` computes today. `clone_database` goes too:
`bootstrap` makes the new folder, moves it into place and removes it. The build command is `go build -C
<yggdrasil>/integrations/bifrost -o "$(go env GOPATH)/bin/bifrost-beads" ./trackers/beads/cmd/bifrost-beads`, where
`<yggdrasil>` is the folder above `YGG_SCRIPTS`. The program's exit code 125 meets the script's branch for a container
that did not start, which asks the engine and the image what was wrong, as today. The script writes `NOT SYNCED:` from
the line `not synced:` or `bifrost-beads:` and adds its own advice. The test puts a fake `bifrost-beads` in
`BIFROST_BEADS_CMD`, which records its arguments and answers as the fake `podman` does for `bd` today.
`docs/2-engineering/task-tracker.md` gains the program among the requirements and the build among the steps, and the
row of `AGENTS.md` names it.

An older checkout of the script, in a worktree for example, keeps its own `lock`, `not-sent` and `last-sync` in the data
folder. Beside the adapter it has no lock in common with it, and neither sees the other's mark. So merging this task is
not enough: an entry of a `factory.yaml` names the company's database only when every checkout in use on that machine
holds the new script. `docs/2-engineering/task-tracker.md` says this, with the command that shows it
(`grep -l BIFROST_BEADS_CMD <checkout>/scripts/beads.sh`). A mark that an older script leaves is taken over by the next
command of the new one.

**As built:** built in the company umbrella, not merged. It waits for this repository's pointer at an adapter that answers `version`. Added by its review, on both sides: `version`, `bd --limit`, exit code 120 for a refusal; in the script, the check of the program before its first use, the old lock, the hold for an older dashboard and the advice that names the script's commands. The program's refusal has exit code 120, not the 125 of the plan above. A run on a test server built the image and showed the take-over of an older script's marks and dashboard, and the advice for an empty remote and for another tracker. Left out: nothing of the criteria.
