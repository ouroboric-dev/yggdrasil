---
title: "A credential comes from a command tasks"
status: implemented
date: 2026-12-24
related: ["delta.md", "proposal.md"]
---

**Goal:** the operator's config names a command as the source of a credential, and `ygg` holds the answer in memory.

**Approach:** Gungnir accepts the new keys. Odin gets one package, `internal/credentials`, whose holder every reader
of a credential goes through. The real `ygg` program takes the credential variables out of its own environment once
the holder has read them, so that no program it starts inherits one.

**Spec:** [the proposal](proposal.md), [the delta](delta.md) (R1 to R11), and the
[credential gateway design](../../../1-product/design/2026-12-24-credential-gateway-design.md) §5.1 and §5.2.

**How it is built:** outside the factory, one pull request for each task, in the order below. Each task writes its
named test first and sees it fail on the parent commit. The commands of a leaf are `go test ./...` and
`go vet ./...`; a script's test is the file named in its task.

## Constraints of every task

- No message, log line, ledger event or test output holds a credential or the output of a credential's command.
- A command is an argument list, run with no shell.
- The names are fixed: the credentials `claude` and `openrouter`; the variables `CLAUDE_CODE_OAUTH_TOKEN` and
  `OPENROUTER_API_KEY`; the tracker's hand-over variable `YGG_TRACKER_TOKEN`.
- A config that names no command behaves as before, and its tests stay as they are.
- Every top-level test in Odin's `internal/cli`, `internal/run` and `internal/engine` starts with `t.Parallel()`
  or carries `// serial: <why>`; a test that uses `t.Setenv` is serial.
- A behaviour change carries its lines of the architecture page in the same pull request.
- No file under `engine/gleipnir/sandbox/` changes.

## Review focus

Inputs that the delta implies and that are most likely to bite. Each has its test in the task named.

1. A command whose output holds the secret and which then fails: the error must not print it (T002).
2. A command that prints `\r\n`, several lines or nothing (T002).
3. Two sessions that need the same credential at the same moment: the command runs once (T002).
4. A config reached through a link that points into a repository, and a config in a linked work tree, whose
   `.git` is a file (T003).
5. A run that was started with the environment as the source and is resumed after the config gained a command, and
   the reverse (T004).

## credential-source-T001: Gungnir accepts `credentials` and a tracker's `token`

- **Acceptance criteria:**
  - [ ] `credentials: {claude: {command: [op, read, x]}}` loads, and `f.Credentials["claude"].Command` is those
        three strings.
  - [ ] A key other than `claude` or `openrouter`, an empty `command`, an empty string in it, and a key beside
        `command` are each refused, with the file name in the message.
  - [ ] A tracker with `token: {command: [...]}` loads; one with both `token` and `token_env` is refused with
        `trackers: project "<name>" names both token_env and token`.
  - [ ] `token: x` under a tracker is still refused (the existing case "unknown token").
  - [ ] `NamesCredentialCommand` is true for either form and false for a config with neither.
- **Named test:** `schema/factory_credentials_test.go`: `TestFactoryCredentials`,
  `TestFactoryRefusesABadCredential`, `TestFactoryNamesCredentialCommand`; and a new case in
  `schema/factory_trackers_test.go`: `TestFactoryRefusesABadTracker/"both tokens"`
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

In `schema/factory.go`:

```go
// CredentialSource says where a credential comes from: a program and its arguments, run with no shell.
type CredentialSource struct {
	Command []string `yaml:"command"`
}

const (
	CredentialClaude     = "claude"
	CredentialOpenRouter = "openrouter"
)

// in Factory
Credentials map[string]CredentialSource `yaml:"credentials"`
// in FactoryTracker
Token *CredentialSource `yaml:"token"`

// NamesCredentialCommand says whether the config names a command for any credential or tracker token.
func (f *Factory) NamesCredentialCommand() bool
```

In `schema/factory.schema.json`: `credentials` is an object with `additionalProperties: false` and the two
properties; a source is an object with `additionalProperties: false`, `required: ["command"]`, and `command` an
array with `minItems: 1` of strings with `minLength: 1`. The tracker item gains `token` of the same form. The
"both" refusal is in `checkTrackers`, since the schema's own message would not name the project.

The architecture page of Gungnir gains the two keys where it lists the tracker block. Follow the layout of
`factory_trackers_test.go`: YAML constants, subtests for what loads, a table for refusals that checks the file
name and a fragment of the message.

## credential-source-T002: Odin's holder runs a source's command once

- **Acceptance criteria:**
  - [ ] `Get` of a credential with a command returns the command's standard output less one trailing `\n` or
        `\r\n`, and runs the command once however often and from however many goroutines it is called.
  - [ ] `Get` of a credential with no command returns the value of its variable in the environment the holder was
        given, and `ErrNotSet` when it is absent or empty.
  - [ ] A command that exits with a failure, prints nothing, prints more than 64 KiB or runs past `Timeout`
        returns an error that begins `credentials.<name>: the command <program>` and holds neither the output nor
        the arguments.
  - [ ] The error adds `; with no terminal, unlock the secret tool first` when the holder was told there is none.
  - [ ] The command's standard error reaches the writer the holder was given; its standard output reaches nothing
        but the holder.
  - [ ] The command's environment is the holder's, less `CLAUDE_CODE_OAUTH_TOKEN`, `OPENROUTER_API_KEY` and each
        tracker's `token_env` variable: a secret tool is never handed another credential.
  - [ ] `Tracker` does the same for a tracker entry: `token.command`, else `token_env`, else no token.
- **Named test:** `internal/credentials/holder_test.go`: `TestGetRunsTheCommandOnce`, `TestGetFromTheEnvironment`,
  `TestGetTrimsOneLineEnd`, `TestAFailedCommandNeverPrintsItsOutput`, `TestTheCommandIsLimited`,
  `TestTracker`, `TestACommandIsGivenNoCredentialVariable`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** credential-source-T001 (and Odin's `go.mod` at the Gungnir that holds it, in this pull request)

### What the plan says

New package `internal/credentials`, file `holder.go`:

```go
var ErrNotSet = errors.New("is not set")

// Timeout is how long a credential's command may take: a person may have to unlock the tool. Tests shorten it.
var Timeout = 5 * time.Minute

const maxOutput = 64 << 10

type Holder struct{ /* config, environ, stderr, terminal; one sync.Once and result for each name */ }

// New makes the holder of one ygg process. environ is the environment as "NAME=value" lines.
func New(f *schema.Factory, environ []string, stderr io.Writer, terminal bool) *Holder

// Get returns the credential name: schema.CredentialClaude or schema.CredentialOpenRouter.
func (h *Holder) Get(ctx context.Context, name string) (string, error)

// Tracker returns the token of a tracker entry; ok is false when the entry names none.
func (h *Holder) Tracker(ctx context.Context, t schema.FactoryTracker) (token string, ok bool, err error)

// EnvVar is the variable a credential is read from when the config names no command.
func EnvVar(name string) string // claude -> CLAUDE_CODE_OAUTH_TOKEN, openrouter -> OPENROUTER_API_KEY
```

The command runs with `exec.CommandContext`, the holder's `environ` less the credential variables as its
environment (`TestACommandIsGivenNoCredentialVariable`: a config with `claude` by a command and `openrouter` and a
tracker by variables, a script that writes the names of its environment to a file, and none of the three names in
it), `Stdin` nil, `Stdout` a
writer that stops at `maxOutput` and reports the overflow, `Stderr` the holder's writer, `WaitDelay` two seconds.
A failure is cached like a success: a second `Get` returns the same error and runs nothing.

The tests use a shell script written into `t.TempDir()` as the program. `TestAFailedCommandNeverPrintsItsOutput`
has it print `s3cret-value` and exit 1, and asserts that the error's text does not contain that word.
`TestGetRunsTheCommandOnce` has it append a line to a file, calls `Get` from eight goroutines, and counts one
line. `TestTheCommandIsLimited` sets `Timeout` to 200 ms against `sleep 5` (serial: it changes a package
variable).

The architecture page of Odin gains the part "Credentials" with the text of R3 and R4.

## credential-source-T003: a credential's command is refused in a config inside a repository

- **Acceptance criteria:**
  - [ ] `CheckPlace` returns nil for a config that names no command, wherever it lies.
  - [ ] It returns `<file>: a credential's command may only be named in a config outside every repository` when
        the file, after its links are resolved, has a `.git` entry (a folder or a file) in its folder or in any
        folder above it.
  - [ ] `ygg run`, `ygg doctor` and `ygg backlog list` with such a config exit with the refusal's code and print
        that line, and no credential's command has run.
- **Named test:** `internal/credentials/place_test.go`: `TestCheckPlace` (subtests: outside, inside a repository,
  inside a linked work tree, through a link, no command); `internal/cli/credentials_test.go`:
  `TestACredentialCommandInsideARepositoryIsRefused`
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** credential-source-T002

### What the plan says

`internal/credentials/place.go`:

```go
// CheckPlace refuses a config that names a credential's command and lies inside a git work tree.
func CheckPlace(configPath string, f *schema.Factory) error
```

It walks up from `filepath.EvalSymlinks(configPath)` with `os.Lstat` on `.git` and starts no git. Call it in
`internal/cli/loadfactory.go` after `schema.LoadFactory`, and after each direct call of `schema.LoadFactory`
outside tests: `internal/run/run.go`, `internal/run/process.go`, `internal/cli/graph.go`,
`internal/graphserve/clean.go`, `internal/runclean/held.go`. The CLI test puts a factory.yaml with
`credentials.claude.command` naming a script that writes a marker file into a `git init` folder, runs the three
commands with the `ygg(t, ...)` helper, and asserts the line and that the marker does not exist.

The architecture page gains R5.

## credential-source-T004: sessions take their credential from the holder

- **Acceptance criteria:**
  - [ ] A run whose roles use `claude-code` and whose config names `credentials.claude.command` gets, in the
        session command's environment, `CLAUDE_CODE_OAUTH_TOKEN` equal to the command's output; the same for
        `opencode` and `pi` on an OpenRouter model with `openrouter`.
  - [ ] The credentials that a run's roles need are asked for when the run starts or is taken up again, before its
        first session; a failure ends `ygg` with the holder's message and starts no session.
  - [ ] A run with only scripted roles or local models asks for none.
  - [ ] A run started with the environment as the source and taken up again after the config gained a command
        uses the command; the reverse uses the environment.
- **Named test:** `internal/agents/agents_test.go`: `TestNewGivesTheAdapterTheHoldersCredential`;
  `internal/run/credentials_test.go`: `TestStartAsksForTheCredentialsItsRolesNeed`,
  `TestAScriptedRunAsksForNone`, `TestResumeUsesTheSourceOfTheConfigAsItIs`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** credential-source-T003

### What the plan says

```go
// internal/agents/agents.go
type Options struct {
	Privacy string
	Models  *schema.ModelList
	Getenv  func(string) string // nil reads nothing: a credential comes from the holder
}
// EnvFor copies o.Getenv into agent.Env.Getenv.

// internal/credentials/holder.go
// Getenv serves an adapter: for the variable of a credential it returns the value Get gave, and "" otherwise.
func (h *Holder) Getenv(name string) string
// Need asks for every credential the roles of f use, and returns the first failure.
func (h *Holder) Need(ctx context.Context, f *schema.Factory, roles []string) error
// For returns the credential a role needs, or "": claude-code -> claude; opencode and pi on a model that is
// not local/<name> -> openrouter.
func For(role schema.Role) string

// internal/run/run.go, in Options
Credentials *credentials.Holder // nil in a test: New(config, nil, io.Discard, false)
```

`run.Prepare` calls `Need` with the roles of the graph's nodes, after the config and the graph are loaded and
before it returns; the two `agents.New` calls pass `Getenv: o.Credentials.Getenv`. `internal/cli` builds one
holder for each `command` from the loaded config, `c.environ` (else `os.Environ`), `c.err` and `isTerminal(c.in)`,
and gives it to `run.Start` and to the calls that take a run up again. The adapters are not changed: they already
read through `agent.Env.Getenv`.

## credential-source-T005: the tracker and the report take their values from the holder

- **Acceptance criteria:**
  - [ ] `ygg backlog list` with a tracker entry that names `token.command` gives the adapter
        `YGG_TRACKER_TOKEN` equal to the command's output; with `token_env` it behaves as before, with the same
        message when the variable is not set.
  - [ ] `ygg run report --redact` replaces, in its output, the value of every credential the config names by a
        command, and still replaces what it finds in the environment and by its patterns.
- **Named test:** `internal/backlog/config_test.go`: `TestResolveTakesTheTokenFromACommand`;
  `internal/cli/report_redact_test.go`: `TestRedactHidesACredentialFromACommand`
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** credential-source-T004

### What the plan says

`backlog.Resolve` gains a last parameter `token func(context.Context, schema.FactoryTracker) (string, bool, error)`
in place of its own lookup of `token_env`; `internal/cli` passes `holder.Tracker`. `redact(text, environ)` gains
a third parameter `values []string`, which it adds to the values it hides; the report passes
`holder.Values(ctx)`:

```go
// Values returns every credential the config names by a command, asking for each. An error is the first failure.
func (h *Holder) Values(ctx context.Context) ([]string, error)
```

A failure of `Values` fails the report: a report that could not learn what to hide is not written.

## credential-source-T006: what `ygg` starts inherits no credential

- **Acceptance criteria:**
  - [ ] After the holder has read a credential from the environment, the `ygg` program's own environment no
        longer holds that variable, nor a tracker's `token_env` variable.
  - [ ] A `git` that Odin starts afterwards has neither in its environment.
  - [ ] A `ygg` that the dashboard starts for an approval gets the variables again, so that it works with the
        environment as the source.
  - [ ] In-process tests are not affected: with no `Unsetenv` hook the holder changes no environment.
- **Named test:** `internal/credentials/holder_test.go`: `TestTheHolderTakesWhatItReadOutOfTheEnvironment`;
  `internal/graphserve/write_test.go`: `TestAStartedYggGetsTheCredentialVariables`;
  `cmd/ygg/main_test.go`: `TestAChildOfYggInheritsNoCredential` (it builds the program and runs it against a
  fake `git` on `PATH` that writes its environment's names to a file)
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** credential-source-T005

### What the plan says

```go
// in Holder
// Unsetenv, when set, is called for each credential variable once the holder has read it. Only the real program
// sets it, to os.Unsetenv.
Unsetenv func(string) error
// Environ returns the environment the holder was given, credential variables included.
func (h *Holder) Environ() []string
```

`cmd/ygg/main.go` passes `os.Unsetenv` to `internal/cli` through a new package variable
`cli.Unsetenv func(string) error` (nil in tests), which `internal/cli` copies into each holder it makes. The
holder reads every credential variable of its config from `environ` when it is made, then calls the hook for
each. `internal/graphserve/write.go` sets `cmd.Env` of the `ygg` it starts to the holder's `Environ()`; the
server gets the holder from `internal/cli` as a new field of its options.

The architecture page gains R7, and says why the environment is the weakest source: the system still shows the
first environment of `ygg` for as long as it lives.

## credential-source-T007: `ygg doctor` names each credential's source

- **Acceptance criteria:**
  - [ ] For each credential that a role or the project's tracker needs, doctor prints
        `credentials.<name>: from the command <program>` or
        `credentials.<name>: from the environment (<VARIABLE>), the weakest source`.
  - [ ] It warns `credentials.<name>: <VARIABLE> is not set` when the source is the environment and the variable
        is absent.
  - [ ] It runs no credential's command.
- **Named test:** `internal/cli/doctor_credentials_test.go`: `TestDoctorNamesEachSource`,
  `TestDoctorRunsNoCommand`; the golden `testdata/golden/doctor-output.txt`, rewritten with
  `-update-doctor-golden`
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** credential-source-T004

### What the plan says

```go
type Source struct {
	Name    string // claude, openrouter, or trackers.<project>
	Program string // the command's program, or ""
	EnvVar  string // the variable, when Program is ""
	Set     bool   // with EnvVar: whether the holder's environment holds it
}
// Sources lists the credentials the roles and the tracker entries of f need, in the order claude, openrouter,
// then the trackers by project. It asks for nothing.
func (h *Holder) Sources(f *schema.Factory) []Source
```

A new doctor check `checkCredentials`, beside `checkEnv` in `internal/cli/doctor.go`, reports each source at the
level `ok` and each missing variable at the level `warn`. `TestDoctorRunsNoCommand` names a script that writes a
marker file, and asserts that it does not exist.

## credential-source-T008: the credentials file is optional in yggdrasil's scripts

- **Acceptance criteria:**
  - [ ] `ygg-smoke-real.sh`, `ygg-smoke-realms.sh` and `ygg-smoke-loop.sh` run their `ygg` with no credentials
        file: they load nothing and do not refuse.
  - [ ] With a file they behave as today: it is sourced in the subshell of the command and never printed.
- **Named test:** `scripts/tests/ygg-smoke-grade.test.sh` (its count of source lines in `ygg-smoke-real.sh`
  stays two) and a new case in each of `scripts/tests/ygg-smoke-real.test.sh`,
  `ygg-smoke-realms.test.sh` and `ygg-smoke-loop.test.sh`: "runs with no credentials file"
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** credential-source-T004

### What the plan says

One snippet, `scripts/lib/load-env.sh`, sourced as `YGG_LOAD_ENV_FILE="$envfile" . "$HERE/lib/load-env.sh"`: it
sources the file under `set -a` when it is a regular file, at the level of the caller (a function would lose a
`declare` line of the file), and returns 0 when it loaded or there is no file, 1 when the file did not load, 2 when
the variable is not set. It is sourced inside the subshell that runs `ygg`, where each script sourced the file. The checks that refuse a missing file or a missing name go. `docs/3-using/operations/proof-runs.md`
says the file is the fallback and points to the host guide. If a test file named above does not exist, the case
goes into the test that covers the script today.

## credential-source-T009: the same in the company's scripts, and the host guide

- **Acceptance criteria:**
  - [ ] `ygg-proof-run.sh`, `ygg-gate-send.sh` and `experiment-frozen-task.sh` run with no credentials file.
  - [ ] `ygg-proof-run.sh` still filters its output for the values it loaded, when it loaded a file.
  - [ ] The host guide shows `credentials` with a command for `pass`, `op` and `secret-tool`, says the config
        then lies outside every repository, and names the file as the fallback and the weakest source.
- **Named test:** `scripts/tests/ygg-proof-run.test.sh`, `scripts/tests/ygg-gate-send.test.sh` and
  `scripts/tests/experiment-frozen-task.test.sh`: a new case in each, "runs with no credentials file"
- **Layer:** the company umbrella
- **Size:** M
- **Depends on:** credential-source-T008 (it sources `lib/load-env.sh` from the pinned yggdrasil)

### What the plan says

The three scripts source `lib/load-env.sh` where they sourced the file. `ygg-proof-run.sh` drops its check of the
names in the file. `docs/2-engineering/host-setup.md` gains the section and loses the sentence that the file is
the place of the tokens; the `AGENTS.md` row of the proof run and `docs/1-company/budget.md` are checked for the
same sentence. The example config `scripts/testdata/proof/factory.proof.example.yaml` gains a commented
`credentials` block.

## credential-source-T010: a run refuses at the start when a credential it needs has no source

- **Acceptance criteria:**
  - [ ] `ygg run` with a role whose credential has no command and no variable refuses before any session, with
        the message of R11, and starts nothing.
  - [ ] `resume`, `retry`, `approve` and `reject` refuse the same way, and leave the run as it was: the approval
        or rejection is not recorded, and the same command succeeds once the credential has a source.
  - [ ] A role on a local model, a credential that no role of the graph uses, and the tracker's token of a run
        with no item are not asked for.
  - [ ] Every variable is looked at before any command runs; a command runs once at the start, as today.
  - [ ] A refused command has written nothing to the run's files and sent no kept tracker update.
- **Named test:** `internal/credentials/need_test.go`: `TestNeedRefusesACredentialWithNoSource`,
  `TestNeedAsksOnlyForTheRolesGiven`; `internal/cli`: `TestRunRefusesAtTheStartWithNoSource`,
  `TestApproveRefusedForNoSourceIsNotRecorded`
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** credential-source-T007

### What the plan says

`Holder.Need` returns the failure for a variable that is not set too, in the words of R11; it is called before the
command records an answer, sends a kept tracker update or starts a session. For a run of a tracker item, the
token of the run's project is asked for through `Holder.Tracker` at the same place. `ygg doctor` keeps its warning (R8):
it runs no command and refuses nothing.
