---
title: Agent adapters tasks
status: draft
date: 2026-12-20
related: [plan.md, ../../specs/2026-12-20-agent-adapters.md]
style: spec
---

# Agent adapters tasks

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** the session runner, the registry and `options:`. **Spec:**
[2026-12-20-agent-adapters.md](../../specs/2026-12-20-agent-adapters.md). Constraints, order and review focus:
[plan.md](plan.md). Every task starts from the branch of the one it is stacked on, test first, and ends with a pull
request opened by `scripts/pr-open.sh` (not repeated below). A call site that gains the `ad` argument of AA-T05 is the
only edit an existing test may take; no assertion changes.

## Tasks

### Task AA-T01: golden tests of both adapters (gleipnir)

**Files:** Create `opencode/golden_test.go`, `claudecode/golden_test.go`, `opencode/testdata/golden/*.json`,
`claudecode/testdata/golden/*.json`.

**Interfaces, produces:** `golden(t *testing.T, name string, got any)` in each package's tests: marshals `got` with
indent, compares it with `testdata/golden/<name>.json`, and writes the file when the environment variable
`GOLDEN_RECORD=1` is set. Nothing else changes.

- [ ] **Step 1: write the tests** `TestGoldenOpencode` and `TestGoldenClaudeCode`, each a table over the cases of spec
  §5 (success, submit, token cap, turn cap, quota, transient crash, infra error, truncated output, compaction; local
  model for opencode only), using the fake sandbox the package's tests already use. Each case records the result, its
  usage, the error text and kind (when it fails) and the transcript file's bytes.
- [ ] **Step 2: run** `GOLDEN_RECORD=1 go test ./opencode ./claudecode -run TestGolden` on the unchanged code; read each
  recorded file once.
- [ ] **Step 3: run** `go test ./...` without the variable; every golden test passes.

### Task AA-T02: the session runner (gleipnir)

**Files:** Create `session/session.go`, `session/guard.go`, `session/session_test.go`.

**Interfaces, produces:** `Driver`, `Command`, `Signal`, `Options` and `Run` exactly as spec §3.1.

- [ ] **Step 1: tests**, with a fake driver and a fake `gungnir.Runner` that writes scripted lines with delays set by
  a fake clock: `TestGuardFiresAfterLimit`, `TestAnOutputLineResetsTheGuard`, `TestAToolInFlightHoldsTheGuard`,
  `TestTheGuardRestartsFromTheFullLimitWhenTheToolEnds`, `TestTokenCapStopsOnce`, `TestTurnCapStopsOnce`,
  `TestFailureOrder` (a table: token cap, idle, turn cap, sandbox error with a live and a done context, truncated
  output, `Finish` error), `TestTheTranscriptHoldsTheStream`, `TestRunsAreIndependent` (two `Run` at once, each with
  its own guard).
- [ ] **Step 2: run, see them fail** (the package does not exist).
- [ ] **Step 3: implement** `session.Run` as spec §3.2, in two files: the guard (a timer plus an in-flight counter,
  `func newGuard(limit time.Duration, stop func()) *guard` with `Line()`, `ToolStart()`, `ToolEnd()`, `Idle() bool`
  and `Stop()`) and the rest. Take the bounded buffers and writers from `gleipnir/bounded`, and the failure
  classification from `gleipnir/failure`.
- [ ] **Step 4: run** `go test -race ./session`, then `go test ./...`.

### Task AA-T03: opencode on the runner (gleipnir)

**Files:** Modify `opencode/opencode.go`; Create `opencode/driver.go`.

**Interfaces, consumes:** `session.Driver`, `session.Run`. **Produces:** `opencode.Agent.Run` calls `session.Run` with a
`*driver`; the exported names of the package do not change.

- [ ] **Step 1: read, then write one test.** Read the events that `opencode run --format json` prints for one tool
  call (a recorded transcript under `testdata`, or the transcripts of a lab run) and say in a comment in `driver.go`
  whether a tool call is named before it ends. If it is, write `TestObserveSignalsAToolStartAndEnd` with a recorded
  pair of lines. If it is not, write `TestObserveNeverSignalsAToolStart` and the guard keeps its event-silence
  behaviour for opencode; the stall fix stays the role's `inactivity`.
- [ ] **Step 2: run the golden tests and the whole package first**, see them pass, then move the code: the command,
  environment and config build into `driver.Command`; `stepTokens`, `turnCap` and the event classification into
  `driver.Observe`; `a.parse` into `driver.Finish` and `driver.Usage`; delete what the runner now owns
  (`openTranscript`, `transcriptPath`, `pulseWriter`, the watcher and the failure order in `Run`).
- [ ] **Step 3: run** `go test ./...` and `golangci-lint run`; every golden file is unchanged (`git status` shows no
  change under `testdata/golden`).

### Task AA-T04: claude-code on the runner (gleipnir)

**Files:** Modify `claudecode/claudecode.go`; Create `claudecode/driver.go`.

**Interfaces, produces:** `claudecode.Agent` gains the field `Inactivity *time.Duration` (nil: no guard).

- [ ] **Step 1: tests.** `TestClaudeCodeHasNoGuardByDefault`: a session that is silent for ten times a short limit
  completes. `TestClaudeCodeGuardEndsASilentSession`: with `Inactivity` set, it ends with the text
  `claude-code: no output for <limit>: the session was ended as stalled` and kind `FailureAgent`. Claude Code's
  `tool_use` and `tool_result` events give `ToolStart` and `ToolEnd`: `TestClaudeCodeObserveSignalsTools`.
- [ ] **Step 2: run, see them fail. Step 3: move the code** as in AA-T03 (`Args`, `firstMessage` and the stream
  `parse` stay in the package; the process, transcript and caps go).
- [ ] **Step 4: run** `go test ./...`; every golden file is unchanged.

### Task AA-T05: the registry types and the loader (gungnir)

**Files:** Create `agent/spec.go`, `agent/local.go`, `agent/spec_test.go`, `schema/adapters.go`,
`schema/schematest/schematest.go`; Modify `schema/factory.go`, `schema/factory.schema.json`, and the call sites in
`schema/*_test.go`.

**Interfaces, produces:** `agent.Spec`, `agent.Env`, `agent.Registry` with `Find`, `agent.Hosts`, `agent.ResolveLocal`
and `schema.Adapters`, `schema.LoadFactory(path, ad)`, `schema.ParseFactory(file, data, ad)` as spec §3.3 and §3.4.
`schematest.Adapters` is a stub with the table of spec §4.1.

- [ ] **Step 1: tests.** `TestHostsOfALocalModelIsEmpty`, `TestResolveLocalGivesWhatFillLocalGives` (the same model list
  as odin's `fillLocal` test), `TestFindUnknown`; in `schema`: `TestLoadFactoryRefusesAnUnknownAgent`,
  `TestLoadFactoryRefusesAPaidAgentWithoutAUsdCap`, `TestLoadFactoryRefusesALocalModelOnAnAdapterThatCannotRunIt`,
  `TestLoadFactoryRefusesAnAdapterOutsideASandbox`, each with the stub and the message the loader gives today.
- [ ] **Step 2: run, see them fail. Step 3: implement.** `KnownAgent`, `PaidAPI`, `PaidModel`, `checkLocal` and the
  sandbox check ask `Adapters`; remove the `agents` list and the `enum` and the `script` rule from
  `factory.schema.json`; update the call sites of the existing tests with the stub (no assertion changes).
- [ ] **Step 4: run** `go test ./...` in gungnir.

### Task AA-T06: the specs and the list (gleipnir)

**Files:** Create `claudecode/spec.go`, `opencode/spec.go`, `scripted/spec.go`, `adapters/adapters.go`,
`adapters/adapters_test.go`.

**Interfaces, consumes:** `agent.Spec`. **Produces:** `adapters.All agent.Registry`, in the order of spec §3.3.

- [ ] **Step 1: tests.** `TestCapabilityTable` asserts every cell of spec §4.1 for each role shape (opencode with and
  without `images`); `TestHostsOfEachAdapter`; `TestNewBuildsEachAdapter` (the agent's `Name()` equals the spec's).
- [ ] **Step 2: run, see them fail. Step 3: implement** each spec from the code that is today in odin's `agents.New`
  (the `opencode.Config` build and `fillLocal` become `opencode.Spec().New`, using `agent.ResolveLocal`).
- [ ] **Step 4: run** `go test ./...`.

### Task AA-T07: Odin asks the registry (odin)

**Files:** Modify `internal/agents/agents.go`, `internal/engine/screens.go`, `internal/cli/doctor.go`, the ten
`schema.LoadFactory` callers in `internal/cli`, `go.mod`; Create `internal/cli/loadfactory.go`.

**Interfaces, consumes:** `adapters.All`, `agent.Hosts`, `schema.LoadFactory(path, ad)`. **Produces:** `agents.New` and
`agents.Hosts` with no switch on a name; `cli.loadFactory(path string) (*schema.Factory, error)`.

- [ ] **Step 1: tests, before any edit.** `TestDoctorOutputIsUnchanged`: `ygg doctor` on one config with a
  claude-code, an opencode and a scripted role, and with `ANTHROPIC_API_KEY` set, matches a golden file recorded from
  the unchanged code. `TestReadsImagesTable` asserts spec §4.1 through `engine.ReadsImages`. Both pass first.
- [ ] **Step 2: bump** the gungnir and gleipnir `require` lines to their merge commits.
- [ ] **Step 3: change** the callers, `agents.New`, `agents.Hosts`, `ReadsImages` and the doctor price and
  `ANTHROPIC_API_KEY` rules to the registry and each spec's `Doctor`. Pass `role.Inactivity` to
  `claudecode.Agent.Inactivity`; update the schema description of `inactivity` to say claude-code reads it.
- [ ] **Step 4: run** `go test ./...`; `rg '"opencode"|"claude-code"' internal` shows no switch (a test fixture may
  name them).

### Task AA-T08: `options:` in the role (gungnir)

**Files:** Modify `schema/factory.go`, `schema/factory.schema.json`, `schema/adapters.go`, `schematest`, tests.

**Interfaces, produces:** `Role.Options map[string]any` (`yaml:"options"`); `Adapters.CheckOptions(Role) error`
is called for every role after the other checks.

- [ ] **Step 1: tests.** `TestOptionsAreOpaqueToTheLoader`, `TestAnOptionsKeyTheAdapterDoesNotKnowIsRefused` (names the
  role and the key), `TestOptionsOnAnAdapterThatTakesNoneAreRefused`, `TestScriptIsNoLongerACommonField`.
- [ ] **Step 2: run, see them fail. Step 3: implement** and drop `Role.Script`. **Step 4: run** `go test ./...`.

### Task AA-T09: `options:` in the scripted adapter, Odin and the views (gleipnir, then odin)

**Files:** gleipnir first, its own PR: Modify `scripted/spec.go` (reads `script` from `role.Options["script"]`; its
`Options` schema is `{script: string, required}`) and its test. Then odin: Modify `internal/agents/agents.go`,
`internal/graphserve`, the fixtures and docs that write `script:`.

- [ ] **Step 1: tests.** `TestAScriptedRoleTakesItsScriptFromOptions`; `TestTheEditorShowsOptionsAsAMap`; every fixture
  that had `script:` now has `options: { script: ... }`.
- [ ] **Step 2: run, see them fail. Step 3: implement**; the scripted spec's `Options` schema is
  `{script: string, required}`; update `docs/3-using` and the README example config. **Step 4: run** `go test ./...`.
