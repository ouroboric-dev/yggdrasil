---
title: pi adapter tasks
status: draft
date: 2026-12-20
related: [plan.md, ../../specs/2026-12-20-pi-adapter.md]
style: spec
---

# pi adapter tasks

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** the pi adapter. **Spec:** [2026-12-20-pi-adapter.md](../../specs/2026-12-20-pi-adapter.md). Constraints, order
and review focus: [plan.md](plan.md). Every task starts from the branch of the one it is stacked on, test first, and
ends with a pull request opened by `scripts/pr-open.sh` (not repeated below).

## Tasks

### Task PI-T01: the pack schema, the stand-in and the schema text (gungnir; guarded `schema/**`)

**Files:** Modify `schema/pack.schema.json:39`, `schema/schematest/schematest.go`, `schema/factory.schema.json:121`,
`schema/factory.go:97` (the comment); Test `schema/pack_test.go`, `schema/schematest/schematest_test.go`.

**Interfaces, produces:** `schematest.Adapters.Names()` returns `claude-code, opencode, pi, scripted`; `Paid` is true
for `pi` and false only for `claude-code` and `scripted`; `RunsLocal` is true for `opencode` and `pi`; `SandboxOnly`
is false only for `scripted`; `CheckOptions` refuses any key for `pi`.

- [ ] **Step 1: tests.** `TestAPackNamesPi` (a pack whose role is `agent: pi` loads), `TestAPackRoleNameIsAPattern`
  (`agent: Not_A_Name` is refused), `TestStandInKnowsPi`, `TestStandInPiRunsLocalAndIsPaid`,
  `TestStandInPiTakesNoOptions`.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement.** The enum becomes `{ "type": "string", "pattern": "^[a-z][a-z0-9-]*$" }`; the stand-in and
  the `inactivity` description (`absent means 5m for opencode and pi, no limit for claude-code`) follow the spec.
- [ ] **Step 4: run** `go test ./...`; the first line of the PR says it edits a guarded path with the approved design.

### Task PI-T02: doctor's `Env` (odin)

**Files:** Modify `internal/cli/doctor.go` (`adapterWarnings`); Test `internal/cli/doctor_test.go`.

**Interfaces, consumes:** `agent.Env{Privacy, Models, Getenv, ConfigDir}`. **Produces:** `adapterWarnings` passes
`Models` and `ConfigDir` the way `internal/agents` fills them.

- [ ] **Step 1: test** `TestDoctorGivesAdaptersTheModelList`: a registry of one fake spec whose `Doctor` records the
  `Env` it got; the doctor of a factory with `models: file:` gives it a non-nil `Models` and the folder of
  `factory.yaml` as `ConfigDir`. Run, see it fail.
- [ ] **Step 2: implement** by lifting the code that loads the list and finds the config folder in `internal/agents` into
  one function both call, and call it from `adapterWarnings`. A factory with no list leaves `Models` nil.
- [ ] **Step 3: run** `go test ./...`; odin's doctor golden is unchanged.

### Task PI-T03: the pi package for a local model (gleipnir)

**Files:** Create `pi/spec.go`, `pi/pi.go`, `pi/driver.go`, `pi/config.go`, `pi/script.go`, `pi/pi_test.go`,
`pi/driver_test.go`, `pi/golden_test.go`, `pi/testdata/stream-*.jsonl`, `pi/testdata/golden/*.json`; Modify
`adapters/adapters.go`, `adapters/adapters_test.go`, `go.mod` (gungnir pin of PI-T01).

**Interfaces, consumes:** `session.Driver`, `session.Starter`, `session.Signal`, `session.Options`,
`session.ParseInactivity`, `submit.NewTracker`, `submit.Document`, `agent.Spec`, `agent.ResolveLocal`,
`failure.Classify`, `failure.TurnLimit`. **Produces:**

```go
package pi
func Spec() agent.Spec
func New(model string, cfg Config) (*Agent, error)   // Name() "pi", Submits() true, ReadsImages() cfg.Images
type Config struct { Privacy, Reasoning string; Images bool; Price *Price; Local *Local; Getenv func(string) string; Inactivity *time.Duration }
type Price struct{ Input, Output, CacheRead, CacheWrite float64 }
type Local struct { BaseURL string; Context, Output int }
const KeyVar = "OPENROUTER_API_KEY"; const DefaultInactivity = 5 * time.Minute
func (a *Agent) Run(ctx context.Context, t gungnir.Task) (gungnir.Result, error)
```

- [ ] **Step 1: record one stream.** In a scratch folder, install `@earendil-works/pi-coding-agent@1.10.0` and run it
  against a stand-in OpenAI-compatible server (Python, `-I`) for: a text answer, a tool call then an answer, a
  failing server, and a `ygg_submit`-shaped call. Keep the four streams as `testdata/stream-*.jsonl`, with the
  reasoning-tokens question of spec §3.4 answered in a comment of `driver.go`. Never the real model server.
- [ ] **Step 2: tests, then run and see them fail.** `TestNewRefuses` (a table of spec §3.1's refusals, text with
  the `pi:` prefix), `TestCommandForALocalModel` (argv, `Env` names, `models.json` and `settings.json` bytes),
  `TestPromptIsOnStdinAndStdinCloses`, `TestObserveSignals` (the table of spec §3.4),
  `TestFinishFailureOrder` (a table: no `agent_settled`, `error`, `aborted`, `length`, `auto_retry_end` failed,
  exit non-zero with no event, quota text), `TestFinishSubmitted` (an accepted call, a refused then fixed one, none),
  `TestToolInFlightHoldsTheGuard` (through `session.Run` with a fake sandbox), `TestTurnCapRule`,
  `TestGolden*` for each case of spec §4, `TestRegistryHoldsPi`, `TestStandInMatchesTheRegistry` (spec §3.9.3).
- [ ] **Step 3: implement** in this order: `config.go` (the two JSON files, as data), `script.go` (the constant script),
  `driver.go` (`Command`, `Observe`, `Usage`, `Finish`, `Start` for `pi --version`), `pi.go` and `spec.go`; add
  `pi.Spec()` to `adapters.All` after `opencode`.
- [ ] **Step 4: run** `go test -race ./...`; `opencode` and `claudecode` goldens unchanged. Open as a draft until
  PI-T01 has merged and the pin is its merge commit.

### Task PI-T04: OpenRouter models (gleipnir)

**Files:** Modify `pi/config.go`, `pi/driver.go`, `pi/pi.go`, `pi/spec.go`; Test `pi/openrouter_test.go`.

**Interfaces, produces:** `Config.Privacy` and `Config.Reasoning` apply to an OpenRouter model; `Spec().Hosts` returns
`["openrouter.ai"]` for it; `Doctor` returns the price warning of opencode with `pi` in its place.

- [ ] **Step 1: tests, see them fail.** `TestOpenRouterCommand` (`--model openrouter/<id>`, `--thinking high` by default,
  `off` when the role says off), `TestStrictPrivacyRouting` (the `openRouterRouting` object is exactly
  `{"data_collection":"deny","zdr":true,"allow_fallbacks":false}`), `TestKeyIsInTheEnvironmentOnly` (the key is in `Env`
  and in no file), `TestMissingKeyIsRefused`, `TestEstimatedCostFromThePrice`, `TestCostWithoutAPriceIsPiTotal`,
  `TestDoctorWarnsOfAClaudeModelWithoutAPrice` (the text equals opencode's with `{role}`), `TestHostsForAnOpenRouterRole`,
  `TestAnOpenRouterRoleSetsNoLocal`.
- [ ] **Step 2: implement** per spec §3.2 and §3.3. **Step 3: run** `go test -race ./...`.

### Task PI-T05: read-only roles and images (gleipnir)

**Files:** Modify `pi/driver.go`, `pi/config.go`; Test `pi/readonly_test.go`, `pi/images_test.go`.

**Interfaces, produces:** `--tools` per spec §3.2; `@path` per image; `input: ["text","image"]` in `models.json` when
the role's `images` is true.

- [ ] **Step 1: tests, see them fail.** `TestReadOnlyToolList` (exactly `read,grep,find,ls,ygg_submit,ygg_check` with
  an output, `read,grep,find,ls` without), `TestWritableToolList`, `TestNoBridgeWithoutAnOutput` (no `-e`, no
  `YGG_OUTPUT_CONTRACT`), `TestImagesAreAtArguments` (order kept), `TestImagesRefusedWithoutTheRoleFlag` (opencode's
  message with `pi:`), `TestImageInputIsListedOnlyWhenTheRoleSaysSo`, `TestTaskImagesAreChecked`.
- [ ] **Step 2: implement. Step 3: run** `go test -race ./...`.

### Task PI-T06: the bridge extension (gleipnir `sandbox/assets`; guarded)

**Files:** Create `sandbox/assets/pi-bridge.js`, `sandbox/pibridge_test.go`, `sandbox/testdata/pi-stub/*.mjs`.

**Interfaces, produces:** a pi extension with an async default export that registers `ygg_submit` and `ygg_check`
(spec §3.6), `terminate: true` on an accepted submit.

- [ ] **Step 1: tests under `node`, in the layout of the work image, see them fail.** `TestBridgeRegistersTheServersTools`
  (names, descriptions and schemas equal the real `ygg-submit`'s `tools/list`), `TestAnAcceptedSubmitTerminates`,
  `TestARefusedSubmitDoesNot`, `TestErrorsAreKept` (`isError`), `TestChildDeathGivesErrorResults`,
  `TestShutdownKillsTheChild`, `TestAsyncFactoryIsAwaitedByTheStub`.
- [ ] **Step 2: implement** in plain JavaScript with Node's standard library only (a small JSON-RPC client over the
  child's stdio, newline-framed). **Step 3: run** `go test ./sandbox -run PiBridge`. First line of the PR: guarded path.

### Task PI-T07: pi in the work image (gleipnir `sandbox`; guarded)

**Files:** Modify `sandbox/assets/Containerfile`, `sandbox/images.go`, `sandbox/images_test.go`.

**Interfaces, produces:** `sandbox.Pi = "1.10.0"`; the tools stage installs
`@earendil-works/pi-coding-agent@${PI_VERSION}` with `--ignore-scripts`, and copies `pi-bridge.js` to
`/opt/ygg/lib/pi/pi-bridge.js`; `Pi` and the bridge's bytes are inputs of the image tag.

- [ ] **Step 1: tests, see them fail.** `TestPiVersionIsPinnedExactly` (a full `x.y.z`), `TestPiMovesTheImageTag`,
  `TestBridgeMovesTheImageTag`, `TestContainerfileInstallsPiWithoutScripts`.
- [ ] **Step 2: implement. Step 3: run** `go test ./sandbox`. **Step 4:** on a real engine, with
  `scripts/ygg-engine.sh` and its own `--folder`, build the image and check `pi --version` and `node --version`
  (at least 22.19.0) in it; if the Node image is older, stop and tell the founder: bumping it moves every image tag.

### Task PI-T08: the pins and the smoke script (odin, yggdrasil, ouroboric)

**Files:** odin `go.mod`; yggdrasil `engine/*` pointers; ouroboric `products/yggdrasil` pointer,
`scripts/ygg-smoke-pi.sh`, `scripts/testdata/pi/standin.py`, `scripts/tests/ygg-smoke-pi.test.sh`, and the
`AGENTS.md` Scripts table row.

**Interfaces, produces:** `scripts/ygg-smoke-pi.sh [--build] [--folder DIR] [--yggdrasil DIR] [--any-ygg]`: one run on a
real engine with a role `agent: pi` against a stand-in OpenAI-compatible server on the sandbox's model network (no
GPU, no model server, no money); it prints PASS or FAIL per check: the run is done, an accepted `ygg_submit` is in the
ledger, `terminate` ended the session with no further request to the stand-in, and the transcript and exit are
clean; then `smoke-pi: PASS` or `smoke-pi: FAIL (<first reason>)`.

- [ ] **Step 1: the test of the script** (a fake `ygg` and a fake engine), see it fail; **Step 2: write the script**.
- [ ] **Step 3: after PI-T01 to PI-T07 merge:** odin bumps its `go.mod` pins to their merge commits (check each leaf's
  main has not moved); one yggdrasil pull request moves the `engine/*` pins together; one ouroboric pull request moves
  `products/yggdrasil` and adds the script. Rebuild `ygg` with `scripts/ygg-build.sh` and run the smoke once.

### Task PI-T09: the check against the real `llama-server` (research; blocked)

**Waits** for the message of the session that owns the model server's slot. Then, with at most a few tiny requests:
run `pi` against the server for one prompt and one tool call; answer spec §7's last open point (`reasoning_content`
on replay, `max_tokens`, an assistant message with `content: null`) in a short addendum to
`docs/5-research/research-pi-headless-agent.md`. Costs no money, and never loads a model or changes the server.

### Task PI-T10: user docs and "adding an adapter" (gleipnir, yggdrasil)

**Files:** gleipnir `docs/architecture.md`; yggdrasil `docs/3-using/*` (where roles and `inactivity` are described).

- [ ] **Step 1:** gleipnir gains "Adding an adapter": the spec and driver, the one line in `adapters.All`, what to put in
  the stand-in, the goldens, and what pi found hard (the submit bridge, the config script, JSON mode's exit code 0,
  stdin end of file), and what should move into shared code when a second adapter needs it.
- [ ] **Step 2:** the user docs name `pi` wherever they name the other two, with the default `inactivity` and the
  tool-in-flight guard. **Step 3:** markdownlint on both repos.
