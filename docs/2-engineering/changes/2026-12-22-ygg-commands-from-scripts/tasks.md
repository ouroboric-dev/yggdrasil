---
title: "Build the ygg command tree and the commands ported from scripts tasks"
status: draft
date: 2026-12-22
related: ["delta.md", "proposal.md"]
---

## ygg-commands-from-scripts-T001: Odin's own container-engine environment

- **Acceptance criteria:**
  - [ ] `engineenv.Env` given an environment with `CONTAINER_HOST=unix:///run/podman/podman.sock`, `DOCKER_HOST`, `CONTAINER_CONNECTION` and a `DOCKER_CONFIG` returns `CONTAINER_HOST` set to the given engine, no `DOCKER_HOST` and no `CONTAINER_CONNECTION`.
  - [ ] It sets `DOCKER_CONFIG=<work>/empty-docker` whose `config.json` holds `{}`, and `REGISTRY_AUTH_FILE=<work>/empty-auth.json` holding `{}`, making each when missing.
  - [ ] `PATH` starts with `<work>/dc/node_modules/.bin`.
  - [ ] Every `sandbox.New` call in internal/cli, internal/run and internal/graphserve goes through `engineenv.NewDriver`, and `go test` of those packages passes.
- **Named test:** internal/engineenv/engineenv_test.go TestEnvSetsTheConfigsEngineAndEmptyAuth
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Build R9: Odin sets its own container-engine environment, so a run does not depend on the shell.

New package `internal/engineenv` (new files `internal/engineenv/engineenv.go` and `internal/engineenv/engineenv_test.go`):

- `WorkFolder(getenv func(string) string, home func() (string, error)) (string, error)`: the work folder that `config.yaml` names, read with `workspace.ConfigDir` (`$YGG_HOME`, else `~/.ygg`) and `workspace.ReadFolder` of `internal/workspace`. A missing `config.yaml` is an error that wraps `fs.ErrNotExist`.
- `Env(environ []string, engine, work string) ([]string, error)`: a copy of `environ` where `CONTAINER_HOST` is `engine` (whatever the shell set; an ambient root socket is replaced), `CONTAINER_CONNECTION` and `DOCKER_HOST` are removed, `DOCKER_CONFIG` is `<work>/empty-docker` (a folder, mode 0700, whose `config.json` is `{}`), `REGISTRY_AUTH_FILE` is `<work>/empty-auth.json` (content `{}`, mode 0600), and `PATH` is `<work>/dc/node_modules/.bin` followed by the old `PATH`. Each file and folder is made only when missing; an existing one is not rewritten. `engine` must start with `unix:///`, else an error. `work` must be absolute, else an error.
- `Command(ctx context.Context, env []string, name string, args ...string) *exec.Cmd`: `exec.CommandContext` with `cmd.Env = env`.
- `NewDriver(engine string, cfg sandbox.Config, scratch, work string) (*sandbox.Driver, error)`: calls gleipnir's `sandbox.New(engine, cfg, scratch)`; when `work` is not "" and `<work>/dc/node_modules/.bin/devcontainer` exists, it sets the driver's `Devcontainer` field to that absolute path, so the CLI that `ygg init` installed is the one found.

Use `NewDriver` at every place that calls `sandbox.New` today: `internal/cli/bump_report.go`, `internal/cli/deps.go`, `internal/cli/doctor.go` (`engine`), `internal/cli/models.go` (`modelsBuild`, `networkInternal`), `internal/cli/sandbox.go`, `internal/graphserve/engineprobe.go`, `internal/run/grade.go` and `internal/run/sandbox.go`. The work folder comes from `WorkFolder(os.Getenv, os.UserHomeDir)`; when there is no `config.yaml`, pass "" and the driver is as today. In `networkInternal`, the `podman network inspect` command runs with `Command` and the `Env` of the factory's engine and the work folder when there is one (else `d.Env()` as today).

Odin never starts, stops or restarts the engine. No code here writes outside `<work>` and the driver's scratch folder. Do not change `go.mod`. Tests use a temporary work folder and made-up values only.

## ygg-commands-from-scripts-T002: Doctor sections, skip lines and `ygg doctor --host`

- **Acceptance criteria:**
  - [ ] `ygg doctor --host` run from a folder outside every project, with a fake `podman` and test host files, prints `host engine`, `host devcontainer`, `host subuid` and `host cgroups` lines and no project line.
  - [ ] Each `ERROR` or `WARN` line of the host section is followed by a `fix:` line; with no `config.yaml` the fix is `fix: ygg init`, with no socket file `fix: systemctl --user start podman.socket`.
  - [ ] `ygg doctor` with no section flag, run outside a project, prints `SKIP  project: skipped: <folder> is in no project (no umbrella.yaml above it)` and goes on; `ygg doctor --project <dir>` on a folder that is in no project exits 2 with `ERROR project: cannot run: ...`.
  - [ ] The fake engine started by `ygg doctor --host` with `CONTAINER_HOST=unix:///run/podman/podman.sock` and a `DOCKER_CONFIG` with a credential helper in the test's environment sees the config's socket, no `DOCKER_HOST`, the two empty files and `<work>/dc/node_modules/.bin` first on `PATH`.
  - [ ] `TestDoctorOutputIsUnchanged` passes against the unchanged `testdata/golden/doctor-output.txt`.
- **Named test:** internal/cli/doctor_host_test.go TestDoctorHostRunsOutsideAProject
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-commands-from-scripts-T001

### What the plan says

Build R2, R3 and R4 for the host and project sections, and the end-to-end test of R9.

Change `doctor` in `internal/cli/doctor.go`. New flags: `--host`, `--gpu`, `--models` (bool; `--host` reuses the `host` field of `flags`). `--project <dir>` also selects the project section when given. `--config` and `--root` select no section. Flags combine: `ygg doctor --host --models` runs those two sections only. With no section flag it runs every section in this order: host, gpu, models, project (this task builds host and project; T003 and T004 add gpu and models). `ygg doctor --root <dir>` with no section flag keeps today's behaviour exactly (the tree at `<dir>`, the config only with `--config`).

The project section is today's checks, with the same findings, words and order: config, tree, realms, graphs, budget, prices, grader, models config, sandbox, runs, the ledger and unfinished bumps. With `--project <dir>` it runs on `<dir>` with `--config` (default `factory.yaml`) as today. With no section flag it runs on the project the current folder is in: the nearest folder at or above it that holds `umbrella.yaml`; when there is none it prints `SKIP  project: skipped: <folder> is in no project (no umbrella.yaml above it)` and the command goes on. Each finding stays one line `%-5s %s: %s`.

Skip and cannot-run: when a section cannot run and its flag was not given, print `SKIP  <section>: skipped: <why>` (level `SKIP`, same format) and go on. When its flag was given, print `ERROR <section>: cannot run: <why>` and exit 2 after the other selected sections ran. Exit codes: 0 no `ERROR` line; 1 a check found an `ERROR`; 2 bad usage or a named section that cannot run.

New file `internal/cli/doctor_host.go`, function `(c *command) checkHost(configFlag string, configGiven bool, report func(level, what, msg string))`. It needs no project. The work folder comes from `engineenv.WorkFolder`; the engine from `sandbox.engine` of `--config` when given, else of `<work folder>/factory.yaml`. Checks, one line each, in order:

- `host engine`: the socket file of the engine URL exists; `podman --url <engine> info --format {{.Host.Security.Rootless}}` answers within 20 seconds; the answer is `true`. Run it with `engineenv.Command` and `engineenv.Env(os.Environ(), engine, work)`. OK message: `<engine>, rootless`.
- `host devcontainer`: `<work>/dc/node_modules/.bin/devcontainer --version` prints exactly `sandbox.DevcontainerVersion` (0.89.0).
- `host subuid`: `/etc/subuid` and `/etc/subgid` each hold a line `<user>:...` for the current user (`os/user`).
- `host cgroups`: `/sys/fs/cgroup/user.slice/user-<uid>.slice/user@<uid>.service/cgroup.controllers` lists `memory` and `pids`.
- `host gpu spec`, only when the config has a `models:` entry: a non-empty `nvidia.yaml` in `/var/run/cdi` or `/etc/cdi`.
After each `ERROR` or `WARN` line of this section print one line starting `fix:`: no `config.yaml` or work folder: `fix: ygg init` (and the checks that need it are not run); socket file missing: `fix: systemctl --user start podman.socket`; engine silent for 20 s: `ERROR host engine: <engine> does not answer within 20s` and `fix: the engine may be busy; ask whoever runs it before restarting it (systemctl --user restart podman.socket)`; rootful: `fix: name a rootless socket in sandbox.engine (ygg init)`; devcontainer wrong or missing: `fix: ygg init`; no subuid/subgid line: `fix: sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 <user>`; a missing controller: `fix: add a systemd drop-in /etc/systemd/system/user@.service.d/delegate.conf with [Service] Delegate=memory pids, then log in again`; spec missing: `fix: ygg models setup`. The section never starts, stops or restarts the engine and writes no file outside what `engineenv.Env` makes.

The host file paths (`/etc/subuid`, `/etc/subgid`, the cgroup root `/sys/fs/cgroup`, the CDI folders `/var/run/cdi` and `/etc/cdi`) are fields of a new struct `hostPaths` held by `command`; its zero value means the real paths. Tests in package `cli` build a `command` with test paths; no flag or environment variable changes them.

Tests (new `internal/cli/doctor_host_test.go`): a fake `podman` script on `PATH` that records its environment; `YGG_HOME` pointing at a test config folder whose `config.yaml` names a test work folder. Test `TestDoctorEngineEnvironment` sets `CONTAINER_HOST=unix:///run/podman/podman.sock`, `DOCKER_HOST` and a `DOCKER_CONFIG` whose `config.json` has a `credHelpers` entry, runs `ygg doctor --host --config <file>`, and checks what the fake engine saw (R9). Tests that set the environment carry `// serial: sets the environment`. Existing tests that call `ygg doctor` without `--project` and test project findings get `--project` added.

## ygg-commands-from-scripts-T003: `ygg doctor --gpu`: the toolkit, the CDI spec and the CUDA container

- **Acceptance criteria:**
  - [ ] With a fake `nvidia-ctk` that prints version 1.19.0, `ygg doctor --gpu` prints `ERROR gpu toolkit: missing: toolkit` and a `fix:` line that names NVIDIA's install guide and `ygg models setup`, and the engine gets no `run` call.
  - [ ] With no non-empty `nvidia.yaml` in the CDI folders it prints `ERROR gpu spec: missing: spec`; with a `hostPath` that does not exist, `ERROR gpu spec: missing: stale spec`; each with `fix: ygg models setup`.
  - [ ] With everything in place it runs the pinned CUDA image with `--rm --device nvidia.com/gpu=all` and prints `OK    gpu: <name> <memory>`.
  - [ ] `ygg doctor --gpu` with a config that has no `models:` entry exits 2 with `ERROR gpu: cannot run: no models are configured`; with no section flag it prints `SKIP  gpu: skipped: no models are configured`.
  - [ ] No call to `sudo` is made and no file is written in any case.
- **Named test:** internal/cli/doctor_gpu_test.go TestDoctorGPUStopsAtTheFirstProblem
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-commands-from-scripts-T002

### What the plan says

Build R5, and the gpu part of R3.

New file `internal/cli/gpu.go` with `type gpuResult struct { Problem string; Line string; Output string }` and `(c *command) gpuCheck(env []string) gpuResult`. `Problem` is one of "" (ready), `engine`, `toolkit`, `spec`, `stale spec`, `container`. T008 and T011 reuse it for `ygg models start` and `ygg models setup`; keep it free of printing. In order, stopping at the first problem:
0. The engine answers: `podman info` with `env` (from `engineenv.Env`). When it does not, Problem `engine`, and nothing else runs.

1. `nvidia-ctk --version` prints a version 1.20.1 or later (compare numerically, the first `x.y.z` in the output); missing binary or older: Problem `toolkit`.
2. The CDI spec: the first non-empty `nvidia.yaml` in `/var/run/cdi`, then `/etc/cdi` (the `hostPaths` CDI folders of T002); none: Problem `spec`.
3. Every `hostPath:` value of that file (YAML, read with `go.yaml.in/yaml/v3` or line by line, quotes stripped) exists; else Problem `stale spec`.
4. `podman run --rm --device nvidia.com/gpu=all docker.io/nvidia/cuda@sha256:59436e8ac61921052d8f420be8b8cb8b117f1d7cc643397a289e37aaa0b83ea1 nvidia-smi --query-gpu=name,memory.total --format=csv,noheader`; a failure is Problem `container` with the last 20 lines of its output; success gives Line = the last output line with `,` replaced by a space.
The `nvidia-ctk` binary name is a field of `hostPaths` too (default `nvidia-ctk`), so tests use a fake.

In `doctor` (`internal/cli/doctor.go`), the gpu section prints:

- engine: `ERROR gpu: the engine <engine> does not answer: <err>`.
- toolkit: `ERROR gpu toolkit: missing: toolkit` then `fix: install the NVIDIA container toolkit 1.20.1 or later with your package manager (https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html), then run: ygg models setup`.
- spec: `ERROR gpu spec: missing: spec` then `fix: ygg models setup`.
- stale spec: `ERROR gpu spec: missing: stale spec` then `fix: ygg models setup`.
- container: `ERROR gpu: the CUDA container failed: <last line>`, the other output lines, then `fix: after a driver update, run: ygg models setup`.
- ready: `OK    gpu: <name> <memory>`.
The config is `--config` when given, else `<work folder>/factory.yaml`. When it has no `models:` entry (or cannot be read), the section cannot run: `SKIP  gpu: skipped: no models are configured` without a section flag, `ERROR gpu: cannot run: no models are configured` and exit 2 with `--gpu`. The engine is that config's `sandbox.engine`; a config without `sandbox:` cannot run the section (`no sandbox engine is configured`).

The section never runs `sudo`, writes no spec and installs nothing. Tests use fake `nvidia-ctk` and `podman` scripts on `PATH` and test CDI folders.

## ygg-commands-from-scripts-T004: `ygg doctor --models`: the model server answers and has a model loaded

- **Acceptance criteria:**
  - [ ] With a fake engine where the server container runs and a test HTTP server whose `GET /models` lists one model with status `loaded`, `ygg doctor --models` prints `OK    models: running on http://127.0.0.1:<host_port>, loaded: <name>` and exits 0.
  - [ ] With no container it prints `ERROR models: not running` and `fix: ygg models start`, and exits 1.
  - [ ] With the container running and no model loaded it prints an `ERROR models:` line and `fix: ygg models load <name>`.
  - [ ] With no `models:` entry and no section flag it prints `SKIP  models: skipped: no models are configured`; with `--models` it exits 2.
- **Named test:** internal/cli/doctor_models_section_test.go TestDoctorModelsSection
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** ygg-commands-from-scripts-T003

### What the plan says

Build R6, and the models part of R3.

New file `internal/cli/modelserver.go`, used here and by `ygg models status` (T008):

- `(c *command) containerState(env []string, name string) (string, error)`: `absent`, `running` or `stopped`. It lists `podman ps -a --format {{.Names}}` and matches the exact name (a line equal to it, never a prefix), then `podman inspect --format {{.State.Running}} <name>`. An engine that does not answer is an error.
- `(c *command) serverModels(url string) (entries []modelEntry, code int, err error)`: `GET <url>/models` with a 3-second timeout; the body is JSON `{"data":[{"id":"<name>","status":{"value":"loaded|loading|unloaded","failed":true,"exit_code":1}}]}`. `modelEntry` holds id, value, failed and exit code.
- `loadedModel(entries) string`: the first entry whose value is `loaded`, else `none`.

The models section in `doctor` (`internal/cli/doctor.go`): read the model list that the config's `models:` entry names (`f.Models.File`, parsed with `schema.ParseModels`); the server's name and `host_port` come from its `server`. Lines:

- running, answering, a model loaded: `OK    models: running on http://127.0.0.1:<host_port>, loaded: <name>`.
- absent or stopped: `ERROR models: not running` then `fix: ygg models start`.
- running, no model loaded: `ERROR models: running on http://127.0.0.1:<host_port>, loaded: none` then `fix: ygg models load <name>`, `<name>` being the first of `f.LocalModels()` in sorted order, else the first model of the list in sorted order.
- running, the server does not answer: `ERROR models: running on http://127.0.0.1:<host_port>, but the server does not answer yet` then `fix: wait for it to load, then run ygg doctor --models (its log: podman logs <container>)`.
The config and engine are as in the gpu section (T003). No `models:` entry: the section cannot run (`no models are configured`) with the skip and exit-2 rules of T002. Every engine call uses `engineenv.Env`. The section starts, stops and loads nothing.

The project section's existing `checkModels` stays as it is.

## ygg-commands-from-scripts-T005: `ygg doctor` becomes read-only and names `ygg run clean`

- **Acceptance criteria:**
  - [ ] A test runs `ygg doctor --project <dir> --config <file>` with a fake engine, a leftover process group of an ended run, a leftover container and an empty pod: afterwards the engine got no `stop`, `rm` or `pod rm` call, the process group still runs and the pod is still listed.
  - [ ] Doctor prints `WARN  run <id>: node <node> left process group <pgid> running; run: ygg run clean --project <dir>`, `WARN  pods: run <id> left the empty pod <pod> (<state>); run: ygg run clean --project <dir>`, `WARN  sandboxes: run <id> left the sandbox of <leaf> (<state>); run: ygg run clean --project <dir>` and, with a grader, `WARN  graders: run <id> left the grader container <id12> (<state>); run: ygg run clean --project <dir>`.
  - [ ] `ygg doctor --root <dir> --config <file>` with a `sandbox:` section reports the same leftovers and removes nothing.
  - [ ] The existing `ygg runs rm` tests pass unchanged: `runs rm` still stops and removes leftovers and prints today's `...; stopped it` and `...; removed it` lines.
  - [ ] `TestDoctorOutputIsUnchanged` passes, and the hint `Run: ygg doctor --project <dir>` of an unfinished bump keeps its words.
- **Named test:** internal/cli/doctor_readonly_test.go TestDoctorIsReadOnly
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-commands-from-scripts-T004

### What the plan says

Build R7 and R8 (owner decision: doctor is read-only with no exception and has no `--clean` flag).

In `internal/cli/doctor.go`, split today's sweep into finding and applying:

- New type `leftover` in a new file `internal/cli/leftovers.go`: kind (`process`, `sandbox`, `bump sandbox`, `pod`, `grader`), the run or bump id, the thing (leaf, pod name, container id, pgid and node), its state, the verb (`stop` or `remove`), and `apply func(ctx) error`.
- `(c *command) findLeftovers(d *sandbox.Driver, project string, f *schema.Factory, report func(level, what, msg string)) (left []leftover, settled bool)`: what `sweepSandboxes`, `checkPods` and `checkGraders` find today, with the same rules for live runs (`run.Locked`), bumps (`isBump`, `bumpRunning`) and other projects, but it calls no `StopLeftover`, `RemovePod` or grader removal. `settled` is true when no container of a bump is listed.
- Process groups: in `doctor` and `checkRunBeforeGraphs`, a leftover process group (`run.LeftoverProcess`) is reported and not stopped; `run.StopLeftoverProcess` is called only by the applier.

Doctor prints, for each leftover, a WARN line that names it and `run: ygg run clean --project <dir>` (`<dir>` the project folder as given):

- `WARN  run <id>: node <node> left process group <pgid> running; run: ygg run clean --project <dir>`
- `WARN  pods: run <id> left the empty pod <pod> (<state>); run: ygg run clean --project <dir>`
- `WARN  sandboxes: run <id> left the sandbox of <leaf> (<state>); run: ygg run clean --project <dir>`
- `WARN  sandboxes: bump <id> left the sandbox of <leaf> (<state>); run: ygg run clean --project <dir>`
- `WARN  graders: run <id> left the grader container <id12> (<state>); run: ygg run clean --project <dir>`
- a container or pod of another project: `... belongs to another project; ygg run clean in that project removes it`.
The `OK    sandboxes: <n> container(s) of ygg runs` and `OK    pods: ...` count lines stay. `ygg doctor --root <dir>` with a `sandbox:` section in `--config` reports leftovers the same way and removes nothing. Doctor has no flag that changes anything.

`stopLeftovers` (used by `ygg runs rm` before a run folder goes) finds and then applies, and prints today's WARN lines word for word (`...; stopped it`, `...; removed it`, `... stopped it. <next step>` for a bump), so `runs_test.go` and the dashboard's clean pass unchanged.

The unfinished-bump hint `The sandbox containers of the bump are not known to be stopped, so git is not safe in the product yet. Once the engine answers, run: ygg doctor --project <dir>` keeps its words.

Update the doctor tests that pin cleaning, and only those: `doctor_graphs_test.go` (process group line), `sandbox_test.go` (sandbox and pod lines), `grade_test.go` (grader line) and the doctor assertion in `bump_report_test.go`: each now checks the read-only line and that nothing was stopped. Do not change `internal/lock`, `internal/ledger` or any path that `guardrails.yaml` guards.

## ygg-commands-from-scripts-T006: `ygg run clean`: plan, then remove the leftovers of ended runs

- **Acceptance criteria:**
  - [ ] On a project with one ended run that left a container and an empty pod, and one live run with a container, `ygg run clean --project <dir> --config <file>` prints `would stop` / `would remove` lines and a summary, makes no stop or remove call, keeps both run folders and exits 3.
  - [ ] With `--apply` the ended run's container and pod are gone, the live run's container stays, both run folders stay, one `stopped` or `removed` line is printed per leftover, and it exits 0.
  - [ ] The live run is listed as `skipped: <project>: run <id> is live`.
  - [ ] `--project` with `--workspace` exits 2; when `/proc/locks` cannot be read it prints `cannot tell whether a run is live` and exits 2 before any engine call.
  - [ ] With `--workspace <name>`, a project with no config found is listed as `skipped: <project>: no config found`, and the other projects are cleaned.
- **Named test:** internal/cli/run_clean_test.go TestRunCleanPlansThenApplies
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-commands-from-scripts-T005

### What the plan says

Build R10 and R11: `ygg run clean [--project <dir> | --workspace <name>] [--config <factory.yaml>] [--apply]`.

Routing: in `(c *command) run` of `internal/cli/cli.go`, when the first argument is `clean`, call the new `(c *command) runClean(args []string) int` in a new file `internal/cli/run_clean.go`. Bare `ygg run --graph ...` is unchanged.

What it removes: the leftovers that `findLeftovers` (T005) finds for runs that no process holds: process groups an exec node left (from each run's `run.json`, read as `doctor` reads it: `run.BeforeGraphs` or `run.LoadStateToRead(dir).Exec`, with `run.LeftoverProcess`), containers of a run's sandbox or a bump's sandbox, empty pods, and grader containers. It keeps the runs.

Scope: `--project <dir>` (default the current folder) with `--config` (default `factory.yaml`). `--workspace <name>`: every project that the run index (`index()` of `internal/cli/runindex.go`, then `Runs(name)`; `unassigned` for the runs of none) holds for that workspace; each project's config is the `config_path` of its newest run's `run.json`, else `<project>/factory.yaml`; neither: `skipped: <project>: no config found`. `--project` with `--workspace`: bad usage, exit 2. A config without `sandbox:` has no containers; process groups are still found.

Live runs: before any engine call, read liveness with `lock.HeldOrUnknown` of `internal/lock` (read it; do not change that package). When it cannot tell (`/proc/locks` unreadable), print `ygg run clean: cannot tell whether a run is live` on standard error and exit 2. A run whose lock is held (`run.Locked`) is listed `skipped: <project>: run <id> is live` and nothing of it is touched. When the project's runs lock is held (`runclean.NewProbe().Busy(project)`), the whole project is listed `skipped: <project>: a run or bump is live (the runs lock is held)`.

Output: first the plan, one line per leftover: `would stop <thing> of run <id>` or `would remove <thing> of run <id>` (thing: `process group <pgid> of node <node>`, `the sandbox of <leaf>`, `the empty pod <pod>`, `the grader container <id12>`; a bump says `bump <id>`), then `plan: <n> to stop, <n> to remove`. Without `--apply` it changes nothing (no stop or remove call, no signal, no file deleted) and exits 3 when the plan holds a leftover, 0 when none. With `--apply` it applies each, printing `stopped <thing> of run <id>` or `removed <thing> of run <id>`; a failure prints `failed: <thing> of run <id>: <err>` on standard error and the command goes on, then exits 1.

It never deletes a run folder, a project, an image or a line of the run index, never touches a live run, and never starts, stops or restarts the engine. Every engine call uses the driver from `engineenv.NewDriver`.

Exit codes: 0 done, 1 a stop or removal failed, 2 refused or bad usage, 3 the plan needs `--apply`.

## ygg-commands-from-scripts-T007: `--apply` on `ygg runs rm`, with `--yes` as its one-release alias

- **Acceptance criteria:**
  - [ ] `ygg runs rm <id> --apply --project <dir>` removes exactly what `--yes` removed before, with the same standard output and exit code.
  - [ ] `ygg runs rm <id> --yes` removes the same, prints the same standard output, and prints `ygg: --yes is now --apply; --yes goes in the next release` on standard error.
  - [ ] Without `--apply` or `--yes` it still exits 3, changes nothing, and its hint names `--apply`.
  - [ ] The existing tests of `ygg runs rm --yes` pass unchanged.
- **Named test:** internal/cli/runs_apply_test.go TestRunsRmApplyMatchesYes
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** ygg-commands-from-scripts-T006

### What the plan says

Build R12 and R13 on today's `ygg runs rm` (the regrouping task T016 routes `ygg run rm` to it).

In `runsRm` of `internal/cli/runs.go`: add `fs.BoolVar(&o.apply, "apply", false, "clean: without it the command prints the plan and changes nothing")` to `rmOptions`. `--yes` stays as a flag; when given it sets `apply` and prints `ygg: --yes is now --apply; --yes goes in the next release` on standard error, once, before the plan. Everything that read `o.yes` now reads `o.apply`. `--dry-run` changes nothing, with `--apply` too, and exits 0 when the plan can go, 2 when a run is refused. Without `--apply` the command exits 3. The words that name the flag in the plan's hint, the flag's help and `runsUsage` say `--apply` (`3 needs --apply`). The levels and `--older-than`, `--state`, `--workspace`, `--project`, `--config`, `--skip-refused`, `--discard-unpushed` and `--no-containers` keep their behaviour.

The container sweep before a folder goes is `stopLeftovers` of T005, the one `ygg run clean --apply` uses (R14).

The run dashboard's clean (`internal/graphserve/clean.go`) keeps starting `ygg runs rm <run> --level <level> --yes [--discard-unpushed] --project <dir> [--config <file>]`; do not change it. Do not change existing `runs rm --yes` tests; a test that pins the no-flag hint's words is updated to `--apply` only where it checks those words.

## ygg-commands-from-scripts-T008: `ygg models start`, `stop` and `status`

- **Acceptance criteria:**
  - [ ] With a fake engine, `ygg models --models <list> --folder <dir> start` builds a missing image, creates the internal network, writes `preset.ini` into the state folder, runs the container with the exact arguments below, and exits 0 once `GET /models` answers.
  - [ ] `start` with a missing toolkit, a missing spec or a stale spec exits 1, names `ygg models setup`, and runs no `sudo` and no container; a weights folder that does not exist fails before any engine call.
  - [ ] An existing network that is not internal is refused and nothing runs; a server that already runs is left alone and the output says to stop it first to apply list changes.
  - [ ] `status` prints `running on http://127.0.0.1:<host_port>, loaded: <name|none>` and exits 0, prints `not running` and exits 3 when the container is absent or stopped, and exits 2 when the engine does not answer.
  - [ ] `stop` stops and removes the container and keeps network and image; with no container it says `not running` and exits 0.
- **Named test:** internal/cli/models_life_test.go TestModelsStartStopStatus
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-commands-from-scripts-T004

### What the plan says

Build R15 (the shared part), R16 and the `status` part of R17: the port of the umbrella's `ygg-models.sh start|stop|status`.

New file `internal/cli/models_life.go`. In `models` of `internal/cli/models.go`, the subcommands `setup`, `start`, `stop`, `status`, `load`, `template` and `clean` go to `(c *command) modelsLife(sub string, args []string) int` (this task: start, stop, status). Flags before or after the subcommand: `--models <file>` (default `$YGG_HOME/models.yaml`, else `~/.ygg/models.yaml`; `XDG_CONFIG_HOME` is not read) and `--folder <dir>` (default `YGG_FOLDER`, then the folder `config.yaml` names, via `engineenv.WorkFolder`). The config is `<folder>/factory.yaml`; its `sandbox.engine` is the engine. Every engine call runs with `engineenv.Command` and `engineenv.Env(os.Environ(), engine, folder)`.

Shared reading (`(c *command) modelsSetup(...)` or a struct `modelsCtx`): read the list with `schema.ParseModels`; the server's host paths are `server.weights` and `server.state`; the engine-side paths come from `c.enginePaths(config, ...)` as `ygg models server --config` prints them; the name and network must match `^[A-Za-z0-9][A-Za-z0-9_.-]*$`, and the network must not be `host`, `none`, `bridge`, `pasta`, `private` or `slirp4netns`. A bad name, flag or folder is refused (exit 2) before any engine call. The image tag is `sandbox.ModelsImageFor("")`. The URL is `list.HostURL()` (`http://127.0.0.1:<host_port>`). A container is found by its exact name (`containerState` of T004). An engine that does not answer: exit 2 with `ygg models: the engine does not answer`.

`start`:

1. The weights folder must exist, else exit 1: `ygg models: the weights folder <dir> does not exist (weights in <list>); put the model files there`, before any engine call.
2. `gpuCheck` of T003. Problem toolkit, spec or stale spec: print its lines and `ygg models: the GPU is not ready for the engine; run ygg models setup`, exit 1. Never runs sudo.
3. Running already: print `already running on <url> (stop first to apply list changes: ygg models stop)`, exit 0. Stopped: remove it first (`podman rm -f <name>`).
4. The image tag missing (`podman image exists <tag>` exit 1): print `ygg models: building the image <tag> (the first build takes a long time: CUDA)` and call `c.modelsBuild` with `--config <folder>/factory.yaml`. Any other exit of `image exists` is an engine error, reported, exit 2; not a build.
5. The network absent (`podman network exists`): `podman network create --internal <network>`. Present and `podman network inspect --format {{.Internal}}` not `true`: exit 1 with `ygg models: the network <network> exists but is not internal; remove it (podman network rm <network>) or name another in <list>`; nothing runs.
6. Write `list.Preset()` to `<state>/preset.ini.tmp`, then rename to `<state>/preset.ini`.
7. `podman run -d --name <name> --network <network> --device nvidia.com/gpu=all --cap-drop=ALL --security-opt=no-new-privileges -v <engine weights>:/models:ro,Z -v <engine state>:/etc/ygg-models:ro,Z -p 127.0.0.1:<host_port>:8080 -e YGG_MODELGATE_PORT=<port> <tag>`. Output with `unresolvable CDI devices`: exit 1 naming `ygg models setup`.
8. Wait for `GET <url>/models` to answer 200, up to 120 s (`YGG_MODELS_START_TIMEOUT`, seconds). The container exits while starting: print `ygg models: the container exited while starting; the end of its log:` and the last 40 lines of `podman logs`, exit 1. Timeout: same with `did not answer on <url> within <n>s`, exit 1. Ready: `ready on <url> (container <name>; log: podman logs <name>)`.

`stop`: `podman stop -t 30 <name>` then `podman rm -f <name>`, print `stopped <name>`; absent: `not running`, exit 0. The network and image stay.

`status`: running and answering: `running on <url>, loaded: <name|none>` exit 0; running, not answering: `running on <url>, loaded: unknown (the server does not answer yet)` exit 0; absent or stopped: `not running` exit 3.

Messages that the script wrote as `scripts/ygg-models.sh` say `ygg models`; `scripts/ygg-gpu.sh setup` says `ygg models setup`. Exit codes: 0 done, 1 failed, 2 bad usage or the engine does not answer, 3 (status only) not running. Tests use a fake `podman` that keeps state in a test folder and an `httptest` server on the list's host port (or a list whose host port is the test server's).

## ygg-commands-from-scripts-T009: `ygg models load` and `ygg models template`

- **Acceptance criteria:**
  - [ ] `load <name>` posts `{"model":"<name>"}` to `/models/load` and waits until `GET /models` lists it `loaded`; a model already loaded posts nothing; a 400 whose body holds `model is already running` is success.
  - [ ] `load` of a model the server does not list, another answer, or a server that is not running exits 1 with the words below.
  - [ ] `template <name>` saves the fixed template atomically as `<weights>/chat-template.jinja`, with the refusing line replaced by the system turn.
  - [ ] `template` refuses a template without the line or with it twice, and a model that is not loaded (naming `ygg models load <name>`); a template that has the fix already prints that it is in place, exits 0 and saves nothing.
- **Named test:** internal/cli/models_load_test.go TestModelsLoadAndTemplate
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-commands-from-scripts-T008

### What the plan says

Build the `load` and `template` parts of R17, in `internal/cli/models_life.go`, with the shared reading of T008.

`ygg models load <name>`: the container must run, else exit 1 `ygg models: the model server is not running; start it: ygg models start`. `GET <url>/models` (`serverModels` of T004) must answer 200, else exit 1 `ygg models: model <name>: GET /models answered <code> at <url> (start the server: ygg models start)`. The model absent from the list: `ygg models: model <name>: the model server does not list it`, exit 1. Already `loaded`: print `loaded <name>` and post nothing. Else `POST <url>/models/load` with body `{"model":"<name>"}`; 200 is fine; a 400 whose body contains `model is already running` is fine; another 400: `ygg models: model <name>: the load request answered 400: <body>`; any other: `... answered <code>: <body>`; exit 1. Then poll `GET /models` once a second until the model is `loaded`, up to 300 s (`YGG_MODELS_TIMEOUT`, seconds); status failed: `ygg models: model <name>: the load failed, exit_code <n>`; timeout: `ygg models: model <name>: not loaded within <n>s (status <value>, wanted loaded)`; exit 1. Success: `loaded <name>`.

`ygg models template <name>`: the name must match `^[A-Za-z0-9][A-Za-z0-9._-]*$`, else exit 2. The container must run (as load). The weights folder must exist. The model must be `loaded`, else exit 1 `ygg models: model <name> is not loaded (status <value>); load it first: ygg models load <name>`. `GET <url>/props?model=<name>` must answer 200; its JSON field `chat_template` is the template. The refusing line is exactly `{{- raise_exception('System message must be at the beginning.') }}`; the fix is `{{- '<|im_start|>system\n' + content + '<|im_end|>\n' }}` (the two characters backslash and n inside the Jinja string). When the template holds no refusing line and at least one fix line: print `model <name>: the fix is already in place (the server's template has the system turn); nothing saved`, exit 0. When it holds the refusing line not exactly once: exit 1 `ygg models: did not find the line that refuses later system messages in the chat template exactly once; check the template by hand`. Else write the replaced template to a temporary file in the weights folder and rename it to `<weights>/chat-template.jinja`, then print `saved <weights>/chat-template.jinja; the list's chat-template-file: /models/chat-template.jinja uses it from the next start:` and `ygg models stop && ygg models start`.

Tests use an `httptest` server for `/models`, `/models/load` and `/props`, and a fake `podman`.

## ygg-commands-from-scripts-T010: `ygg models clean`

- **Acceptance criteria:**
  - [ ] While a container other than the server is on the server's network, `clean` refuses, names those containers, and makes no stop or remove call.
  - [ ] Without flags it removes the container, the network and the image, each only when there, says what it did for each (`removed` or `not there`), and keeps the list, the state and the weights.
  - [ ] `--state` also removes `preset.ini`, `allowed` and their temporary files, never the state folder.
  - [ ] `--weights` deletes only the files the list's `download` names under the weights folder and `<weights>/.cache/huggingface`, and refuses (touching nothing) a download path that is not plain or leaves the folder, and a symlinked `<weights>/.cache` or `.cache/huggingface`.
- **Named test:** internal/cli/models_clean_test.go TestModelsCleanDecidesThenChanges
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** ygg-commands-from-scripts-T008

### What the plan says

Build R20's `ygg models clean [--state] [--weights]` in `internal/cli/models_life.go`, with the shared reading of T008. It decides first, then changes.

Decide: the network's users are `podman ps -a --filter network=<network> --format {{.Names}}`; any name other than the server's: exit 1 `ygg models: other containers are on the network <network>, so nothing was removed: <names> - let their runs end, then run this again (ygg run clean removes the leftover containers of runs that have ended)`. With `--weights`: each `download.files` path of the list (`ygg models sources` reads them the same way) must match `^[A-Za-z0-9][A-Za-z0-9._+-]*(/[A-Za-z0-9][A-Za-z0-9._+-]*)*$`, else exit 2; `<weights>/.cache` and `<weights>/.cache/huggingface` must not be symlinks, else exit 1 `ygg models: <path> is a symlink (it may be your own Hugging Face cache, with its token), so nothing was removed; remove the link yourself, then run clean again`.

Change, in order, each only when there: stop and remove the container (`container <name>: removed` / `container <name>: not there`), remove the network (`network <network>: removed` / `not there`), remove the image `sandbox.ModelsImageFor("")` (`image <tag>: removed` / `not there`). `--state`: remove `preset.ini`, `allowed`, `preset.ini.tmp` and `allowed.tmp` from the state folder, print `state: removed <n> files from <state> (the folder stays)`. `--weights`: for each download file, a regular file or symlink is deleted (`deleted <path>`), a folder is left (`weights: <path> is a folder; left as it is`), a missing one prints `weights: <file>: not there`; then `<weights>/.cache/huggingface` is removed when it is a folder (`deleted <path> (hf download's state)`). No download in the list: `weights: the list downloads no file; nothing deleted`. Nothing else is deleted, and the list stays. Every engine call uses `engineenv.Env`.

## ygg-commands-from-scripts-T011: `ygg models setup`: the list, downloads, image, start, load and template

- **Acceptance criteria:**
  - [ ] With no list, `setup --price 0.30:1.20:0.06 --weights <w> --state <s>` writes the list atomically from Odin's embedded example with those folders and `price: {input: 0.30, output: 1.20, cache_read: 0.06}`, makes both folders, and the rest of the file equals the example.
  - [ ] Each missing download file is fetched with `hf download <repo> <path> --revision <rev> --local-dir <weights>` (else `uvx --from huggingface_hub hf download ...`); a file that is there is never overwritten.
  - [ ] When the model's `chat-template-file` is `/models/chat-template.jinja` and the file is missing, setup starts without that line, loads, runs template, stops, starts and loads again, in that order.
  - [ ] Every refusal (no `--price` for a new list, a bad price, a folder with a space, an unknown `--model`, a bad download path, no `hf` and no `uvx`) exits 2 before the GPU step and changes nothing.
  - [ ] A second run with everything in place exits 0 and prints only `already in place` lines: no download, build, start or load.
- **Named test:** internal/cli/models_setup_test.go TestModelsSetupIsSafeToRunAgain
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-commands-from-scripts-T009, ygg-commands-from-scripts-T010

### What the plan says

Build R18's `ygg models setup [--weights <dir>] [--state <dir>] [--price <in:out[:cache_read]>] [--model <name>] [--yes]`, in `internal/cli/models_life.go`, with the shared reading of T008 and the start, load and template of T008 and T009. In this task the GPU step only checks (`gpuCheck` of T003): ready prints `gpu: already in place (<name> <memory>)`; any problem prints its lines and exits 1 (T012 adds the repair). `--yes` is parsed here and used by T012.

Refuse first, with exit 2, `ygg models: <why>; nothing was changed`, before the GPU step and with nothing created or called: a missing list and no `--price`; a price that is not `<number>:<number>[:<number>]` of plain decimals; a `--weights` or `--state` that is not an absolute path of letters, digits and `. _ / @ + -`; a list with no model; `--model` not in the list; a download repo not `^[A-Za-z0-9][A-Za-z0-9._-]*/[A-Za-z0-9][A-Za-z0-9._-]*$`, a revision not `^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$`, a file not a plain relative path; a file to download with neither `hf` nor `uvx` on `PATH` (`... install one (uv: https://docs.astral.sh/uv/; hf: pip install -U huggingface_hub)`); a `chat-template-file` under `/models` that is not plain, or one other than `/models/chat-template.jinja` that is missing; and, when the template must be made, a container other than the server on the network.

Steps, each printing one line that says done or already in place:

1. GPU (see above).
2. The list. Missing: write it atomically (temp file, rename) from the new embedded file `internal/cli/models.example.yaml` (`//go:embed`), with `server.weights` (default `<folder>/models/weights`), `server.state` (default `<folder>/models/state`) and the model's `price` set; the first line is `# Written by ygg models setup from Odin's example list.`; make both folders; print `model list: written <list> (weights <w>, state <s>)`. Existing: used as it is, print `model list: already in place (<list>)`, and when any of the three flags was given also `ygg models: <list> exists: --weights, --state and --price count only for a new list, so it is used as is`.
3. Downloads: for each `download` file missing under the weights folder: `hf download <repo> <path> --revision <rev> --local-dir <weights>`, else `uvx --from huggingface_hub hf download ...`; then the file must exist; print `download: <path>: done` or `download: <path>: already in place`; none: `download: none in the list`.
4. Image: `image: already in place (<tag>)` or build (`image: built <tag>`).
5. Start: `server: already running on <url>`, `server: started on <url>`, or `server: started on <url>, without the chat template for now`.
6. Load `<name>` (default the first model in sorted order): `load: <name>: loaded` or `load: <name>: already loaded`.
7. Template: when the model's `args.chat-template-file` is `/models/chat-template.jinja` and `<weights>/chat-template.jinja` is missing, step 5 starts with the preset without that line, then template (T009), stop, start with the full preset, load; print `template: saved <file>` and `server: started again on <url>, with the chat template`. In place: `template: already in place (<file>)`; none: `template: none in the list for <name>`.

`internal/cli/models.example.yaml` content (it must parse with `schema.ParseModels` after the three values are set): the first 8 lines are a header comment that says to run `ygg models setup`, or to comment out `chat-template-file` until `ygg models template` has run; `server:` with `name: ygg-models`, `network: ygg-models`, `port: 8089`, `host_port: 8088`, `weights: /abs/weights`, `state: /abs/state`; one model `qwen3.8-27b` with `file: Qwen3.8-27B-UD-Q4_K_M.gguf`, a `context` and `output`, `args` holding `cache-ram: "2048"`, `ctx-checkpoints: "4"`, `spec-type: draft-mtp`, `model-draft: /models/MTP/mtp-Qwen3.8-27B-Q4_0.gguf`, `n-gpu-layers-draft: all`, `cache-type-k-draft: q8_0`, `cache-type-v-draft: q8_0` and `chat-template-file: /models/chat-template.jinja` (each args key lower case with dashes, indented six spaces), `price: {input: 0.30, output: 1.20, cache_read: 0.06}  # example price: set your own`, and `download:` with `repo: unsloth/Qwen3.8-27B-GGUF` and `files: [Qwen3.8-27B-UD-Q4_K_M.gguf, MTP/mtp-Qwen3.8-27B-Q4_0.gguf]`. It names no local path (`/home/`, `/Users/`, `/mnt/`, `/root/`) and no operator. A test checks these points.

Tests use fake `podman`, `hf` and `nvidia-ctk` scripts that log their calls, and an `httptest` server.

## ygg-commands-from-scripts-T012: The GPU repair step of `ygg models setup`, after a printed command and a yes

- **Acceptance criteria:**
  - [ ] A missing or stale spec makes setup print `sudo nvidia-ctk cdi generate --output=<file>` (the spec it found, else `/etc/cdi/nvidia.yaml`) and wait for a yes; with `y` or `yes` it runs that command through a fake `sudo`, runs the check again and goes on.
  - [ ] With `--yes` it does not ask and runs the command; any other answer, or no terminal and no `--yes`, runs nothing, prints the command to run as root, and exits 1.
  - [ ] A fake `sudo` that fails, or no `sudo` on `PATH`, makes setup print `nvidia-ctk cdi generate --output=<file>` for the person to run as root and exit 1.
  - [ ] A missing toolkit prints the install guide and exits 3 with no sudo call; a spec in place means no sudo call; an engine that does not answer exits 2 before anything changes.
- **Named test:** internal/cli/models_setup_gpu_test.go TestModelsSetupRepairsTheSpecAfterAYes
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** ygg-commands-from-scripts-T011

### What the plan says

Build R19 (owner decision owner-q1): the GPU step of `ygg models setup`, in `internal/cli/models_life.go`, replacing the check-only step 1 of T011.

Run `gpuCheck` (T003) with the engine environment:

- Problem `engine`: exit 2, `ygg models: the engine does not answer`, before anything changes.
- Ready: `gpu: already in place (<name> <memory>)`; no sudo.
- Problem `toolkit`: print `gpu: missing: toolkit` and `fix: install the NVIDIA container toolkit 1.20.1 or later with your package manager (https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html), then run: ygg models setup`; exit 3. Install nothing, no sudo.
- Problem `spec` or `stale spec`: `<file>` is the spec the check found, else `/etc/cdi/nvidia.yaml`. Print `ygg models: the GPU's CDI spec is missing (<problem>); this runs, as root:` and `sudo nvidia-ctk cdi generate --output=<file>`. Then ask `Run it? [y/N]` the way `ygg init` asks (`init.go`: the same reading of `c.in`, the same terminal test, and `isYes`). `--yes` takes the yes without asking. Any answer but `y` or `yes`, or no terminal and no `--yes`: run nothing, print `ygg models: nothing was run; run this as root, then run ygg models setup again:` and `nvidia-ctk cdi generate --output=<file>`, exit 1. On yes: run `sudo nvidia-ctk cdi generate --output=<file>` (the `sudo` and `nvidia-ctk` names are fields of `hostPaths` of T002, so tests use fakes). `sudo` missing or failing: print `ygg models: could not generate the spec; run this as root, then run ygg models setup again:` and `nvidia-ctk cdi generate --output=<file>`, exit 1. After a repair run `gpuCheck` again; still not ready: print its lines and exit 1; ready: `gpu: set up (<name> <memory>)`.
- Problem `container`: print its lines and exit 1.

Setup never runs sudo without the printed command and a yes. Tests feed `c.in` with the answer and mark it as a terminal through the same seam `init_test.go` uses.

## ygg-commands-from-scripts-T013: `--redact` on the run report: evidence that is safe to paste

- **Acceptance criteria:**
  - [ ] A test plants `CLAUDE_CODE_OAUTH_TOKEN`'s value, `SOME_API_KEY`'s value, `sk-or-v1-abcdefghijklmnopqrstuvwx` and a bearer token in the ledger, the status and the captured output; `ygg report --redact --output <file> --project <dir>` prints none of them and prints `[REDACTED]`.
  - [ ] The output starts with `# ygg evidence: run <id>` and holds `## status`, `## ledger` (only the listed events, or `(no matching ledger lines)`), `## doctor` only with `--config`, and `## run output (last 80 lines)` only with `--output`.
  - [ ] Without a run id it reports the newest run; it writes no file.
  - [ ] A missing project, a project with no run, a run with no ledger, and `--redact` with `--commit` each exit 2.
- **Named test:** internal/cli/report_redact_test.go TestReportRedactHidesSecrets
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-commands-from-scripts-T005

### What the plan says

Build R22 on today's `ygg report` (the regrouping task T016 routes `ygg run report` to it): `ygg report [<run-id>] --redact [--config <factory.yaml>] [--output <file>] [--project <dir>]`.

In `report` of `internal/cli/report.go`: add `--redact`, `--output` and `--config` (only with `--redact`); parse with `c.parse("report", args, -1, ...)` and check: without `--redact` exactly one run id (today's behaviour unchanged); with `--redact` zero or one; `--redact` with `--commit` is bad usage (exit 2). `--redact` goes to a new `(c *command) reportRedact(...)` in a new file `internal/cli/report_redact.go`. It writes no file.

The run: `<run-id>`, else the newest run in `<project>/.factory/runs` (the valid run folder whose `run.json` was modified last). No project folder, no run, or no `ledger.jsonl`: exit 2.

It builds the whole text in memory, then redacts, then prints:

- `# ygg evidence: run <id>`
- `## status`: what `ygg status <id> --project <project>` prints (call `c.status` with a `command` whose `out` and `err` are a buffer).
- `## doctor`, only with `--config`: what `ygg doctor --project <project> --config <file>` prints (the same way; doctor is read-only).
- `## ledger`: the lines of `ledger.jsonl` whose `event` is one of `run_started`, `run_resumed`, `run_finished`, `run_failed`, `run_paused`, `node_finished`, `node_failed`, `loop_attempt`, `finding_raised`, `finding_closed`, `finding_reopened`, `retry`, `escalation`, `policy_violation`, `budget_warning`, `sandbox_up`, `sandbox_down`, `realm_loaded`, `repo_created`, `docs_published`, `tasks_ready`, `node_returned`, `task_started`, `task_done`, `task_blocked`, as they are in the file; none: `(no matching ledger lines)`.
- With `--output <file>`: `## run output (last 80 lines)` and the last 80 lines of that file.

Redaction, a pure function `redact(text string, environ []string) string` in the same file: first every value of an environment variable whose name contains `TOKEN`, `KEY`, `SECRET`, `PASSWORD` or `CREDENTIAL` (any case) and whose value is 8 characters or more, longest value first, becomes `[REDACTED]`; then every match of `sk-[A-Za-z0-9_-]{16,}`, `gh[pousr]_[A-Za-z0-9]{20,}`, `github_pat_[A-Za-z0-9_]{20,}` and `(?i)bearer\s+[A-Za-z0-9._~+/=-]{16,}` becomes `[REDACTED]`. No secret reaches standard output or standard error. Tests use made-up values only and set the environment with `t.Setenv` (serial).

## ygg-commands-from-scripts-T014: `ygg project sync`: fast-forward the project's leaves to origin's main

- **Acceptance criteria:**
  - [ ] In a test tree of local repositories, a clean leaf on `main` behind `origin/main` is fast-forwarded and printed as `updated <path> <old7>..<new7>`; a detached leaf on a commit of `origin/main` gets a local `main` at `origin/main`.
  - [ ] A leaf with uncommitted changes, on another branch, with local commits `origin/main` lacks, or detached off `origin/main` is printed as `SKIPPED <path>: <reason>`, left as it was, the others still synced, and the command exits 1.
  - [ ] `--depth 1` syncs only the direct leaves; `--depth 0` and a folder that is not a git repository exit 2.
  - [ ] `--dry-run` fetches, prints `would ...` lines and moves no checkout.
  - [ ] The summary is `sync: <n> updated, <n> already at origin/main, <n> skipped`, and nothing outside `<dir>` is read or changed.
- **Named test:** internal/cli/project_sync_test.go TestProjectSyncFastForwardsAndSkips
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-commands-from-scripts-T013

### What the plan says

Build R23: `ygg project sync [--project <dir>] [--depth <n>] [--dry-run]`.

New top-level command `project`: add `"project": c.project` to the map in `MainWithInput` of `internal/cli/cli.go`, and a new file `internal/cli/project.go` with `(c *command) project(args []string) int` that dispatches `sync` (T015 adds `guardrails`, T016 adds `init` and `deps bump`). New file `internal/cli/project_sync.go` with `(c *command) projectSync(args []string) int` and a helper `projectLeaves(ctx, dir string, depth int) ([]leafRef, error)` that T015 reuses: the submodules of `<dir>` (from `git -C <dir> config -f .gitmodules --get-regexp '^submodule\..*\.path$'`) and their submodules, depth first (a leaf, then its own leaves), stopping at `depth` levels (0 means no limit internally; the flag's absence means to the bottom).

`<dir>` defaults to the project the current folder is in (the nearest folder at or above it with `umbrella.yaml`); it must be a git repository, else exit 2. `--depth` below 1: exit 2.

For each leaf, with `git.Run` of `internal/git`:

- not checked out: initialise it (`git -C <parent> submodule update --init -- <path>`).
- `git fetch origin main` (the only network read); failure: `SKIPPED <path>: cannot fetch origin main`.
- no `origin/main`: `SKIPPED <path>: no origin/main`.
- uncommitted changes (`git status --porcelain` not empty): `SKIPPED <path>: uncommitted changes`.
- on a branch other than `main`: `SKIPPED <path>: on branch <b>`.
- on `main` with commits `origin/main` lacks: `SKIPPED <path>: local main has commits origin/main lacks`; else fast-forward (`git merge --ff-only origin/main`).
- detached at a commit not an ancestor of `origin/main`: `SKIPPED <path>: detached at <sha7>, not on origin/main`; else, when `main` is checked out in another worktree (`git worktree list --porcelain`): `SKIPPED <path>: main is checked out in another worktree`; else `git checkout -B main origin/main` only when local `main` is absent or an ancestor of `origin/main`, else skipped as above.
It never pushes, merges other than a fast-forward, resets, or switches a branch away from work. Lines: `updated <path> <old7>..<new7>`, `already <path> at origin/main (<sha7>)`, `SKIPPED <path>: <reason>`, with `--dry-run` `would update <path> <old7>..<new7>` / `would check out main at origin/main in <path>`. `--dry-run` fetches and moves no checkout. Then `sync: <n> updated, <n> already at origin/main, <n> skipped`.

It reads only the tree under `<dir>`: never the realms of `realms.dir` or the folders of the config's libraries (it reads no config). Its help (the flag set's usage) says: `acts on the tree --project names (default the project the current folder is in) and on nothing outside it`. Exit codes: 0 none skipped, 1 one or more skipped, 2 bad usage or not a git repository. Tests build origins as local bare repositories with `git` and `file://` URLs.

## ygg-commands-from-scripts-T015: `ygg project guardrails`: the guarded paths of one project

- **Acceptance criteria:**
  - [ ] On a test tree with a root and one leaf, each holding a `guardrails.yaml`, it prints `<dir>\t<pattern>\t<n> files\t<why>` for each pattern of each repository, root first, and exits 0.
  - [ ] A pattern that matches no tracked path ends with `\tUNMATCHED` and the command exits 1; an invalid `guardrails.yaml` exits 1.
  - [ ] A repository without `guardrails.yaml` prints `<dir>: guards nothing`; a tracked path with a space is counted and printed whole.
  - [ ] A missing project folder exits 2; the command writes nothing and needs no gungnir leaf in the tree.
- **Named test:** internal/cli/project_guardrails_test.go TestProjectGuardrailsListsGuardedPaths
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** ygg-commands-from-scripts-T014

### What the plan says

Build R24: `ygg project guardrails [--project <dir>]`, in a new file `internal/cli/project_guardrails.go`, dispatched from `project` in `internal/cli/project.go`.

`<dir>` defaults to the project the current folder is in (as in T014); a missing folder exits 2. It visits the root repository and then each checked-out leaf, depth first, with `projectLeaves` of T014 (no limit), skipping leaves that are not checked out. For each repository: `schema.LoadGuardrails(dir)` of gungnir (the module Odin already requires; add no requirement); a missing file (`errors.Is(err, fs.ErrNotExist)`) or no guarded path prints `<dir>: guards nothing`; an invalid file prints `<dir>: <err>` on standard error and makes the exit 1. The tracked paths are `git -C <dir> ls-files -z`, split on NUL, so a path with a space is whole. For each `Guarded` entry: count the paths where `schema.MatchGlob(e.Path, p)`, print `<dir>\t<e.Path>\t<n> files\t<e.Why>`, adding `\tUNMATCHED` when n is 0. For each `Suite` entry: `<dir>\tsuite <e.Path>\t<n> files\t<e.Tests>`, same rule. These are the lines gungnir's `guardrails check` prints.

It builds nothing, uses no network and writes nothing. Its help says it acts on the tree `--project` names and on nothing outside it. Exit codes: 0 every pattern matches, 1 a pattern matches nothing or a file is invalid, 2 bad usage or a missing project folder.

## ygg-commands-from-scripts-T016: Regroup the commands into the 10 groups of the command tree

- **Acceptance criteria:**
  - [ ] `ygg --help` prints the usage text of R1 and exits 0; its command lines show exactly the groups `init`, `doctor`, `project`, `library`, `run`, `view`, `graph`, `dashboard`, `models`, `sandbox`, in that order, and no `bridge`.
  - [ ] `ygg project --help` lists `init`, `sync`, `deps bump` and `guardrails`; `ygg run --help`, `ygg view --help`, `ygg library --help`, `ygg dashboard --help` and `ygg models --help` list their subcommands, the models ones marking `preset`, `server`, `sources`, `image` and `build` as advanced.
  - [ ] Each new form (`ygg run start`, `ygg run resume`, ..., `ygg run rm`, `ygg run report`, `ygg view status|metrics|board`, `ygg project init`, `ygg project deps bump`, `ygg library pin`, `ygg dashboard serve`, `ygg dashboard workspace ...`) does what its old name does, with the same output and exit code.
  - [ ] Bare `ygg run --graph ...` starts a run as `ygg run start --graph ...` does, and `ygg bridge` works as before.
  - [ ] The help of `ygg init` does not contain `starter`; `TestTheDocsNameEveryCommand` passes with the README's usage block replaced by R1's.
- **Named test:** internal/cli/groups_test.go TestHelpShowsTheTenGroups
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-commands-from-scripts-T007, ygg-commands-from-scripts-T012, ygg-commands-from-scripts-T015

### What the plan says

Build R1, R26 and R32 in `internal/cli/cli.go`, `internal/cli/project.go`, `internal/cli/dashboard.go`, `internal/cli/init.go`, `internal/cli/starter.go` and `README.md`.

The `usage` constant becomes `usage:` followed by exactly these command lines, each indented two spaces (keep today's `exit codes:` lines after them):

```text
ygg init       [--folder <dir>] [--engine <socket>] [--yes]
ygg doctor     [--host] [--gpu] [--models] [--project <dir>] [--config <factory.yaml>] [--root <dir>]
ygg project    init [--replace] [--dry-run] [--config <factory.yaml>] [<umbrella>]
ygg project    sync [--project <dir>] [--depth <n>] [--dry-run]
ygg project    deps bump <package> <version> --canary <leaf> [--rollout <leaf>]... [--host] [--project <dir>] [--config <factory.yaml>]
ygg project    guardrails [--project <dir>]
ygg library    pin <library> [<commit>] [--project <dir>] [--config <factory.yaml>]
ygg run        [start] --graph <name|dir> [--project <dir>] [--config <factory.yaml>] [--brief <file>] [--design <dir>] [--mode <mode>] [--workspace <name>] [--disposable-clone]
ygg run        resume  <run-id> [--project <dir>] [--mode <mode>]
ygg run        approve <run-id> <gate> [--decisions <file> | --note <text>] [--project <dir>] [--mode <mode>]
ygg run        reject  <run-id> <gate> (--decisions <file> | --reason <text> [--overrule <finding>[,<finding>]]) [--project <dir>] [--mode <mode>]
ygg run        retry   <run-id> <task> [--reason <text>] [--project <dir>] [--mode <mode>]
ygg run        review  <run-id> <gate> [--port <port> | --export <file>] [--project <dir>]
ygg run        grade   <run-id> [--task <id>] [--project <dir>]
ygg run        score   <run-id> --score <0-10> --well <text> --wrong <text> [--task <id>] [--project <dir>]
ygg run        record  <run-id> [--project <dir>]
ygg run        report  <run-id> [--commit] [--project <dir>]
ygg run        report  [<run-id>] --redact [--config <factory.yaml>] [--output <file>] [--project <dir>]
ygg run        rm [<run-id>...] [--level forget|run|clone] [--older-than <duration>] [--state <state>] [--workspace <name>] [--project <dir>] [--config <factory.yaml> | --no-containers] [--dry-run] [--apply] [--skip-refused] [--discard-unpushed]
ygg run        clean [--project <dir> | --workspace <name>] [--config <factory.yaml>] [--apply]
ygg view       status  <run-id> [--watch [--interval <duration>]] [--project <dir>]
ygg view       metrics <run-id|first..last> [--json] [--project <dir>]
ygg view       metrics --compare <run-id> <run-id> [--json] [--project <dir>]
ygg view       board   [--project <dir>] | --all [--projects <file>]
ygg graph      [--config <factory.yaml>] [--port <port>] [--project <dir>] [--run <run-id>] [<name|dir>]
ygg dashboard  serve [--port <port>] | url [--port <port>] | rotate-key [--port <port>]
ygg dashboard  workspace add <name> <dir> | list | remove <name> | reindex <name> [--root <dir>]
ygg models     [--models <file>] [--folder <dir>] setup [--weights <dir>] [--state <dir>] [--price <in:out[:cache_read]>] [--model <name>] [--yes]
ygg models     [--models <file>] [--folder <dir>] start | stop | status | load <name> | template <name> | clean [--state] [--weights]
ygg models     preset <models.yaml> | server <models.yaml> [--config <factory.yaml>] | sources <models.yaml> | image [--cuda-arch <list>] | build [--cuda-arch <list>] [--config <factory.yaml>]   (advanced)
ygg sandbox    build (--realm <name|dir>)... | --all [--config <factory.yaml>]
```

`ygg --help`, `ygg -h` and `ygg help` print it to standard output and exit 0; no arguments prints it to standard error and exits 2 as today.

Dispatch in `MainWithInput`: `run` takes `start` (or a first argument that starts with `-`: bare `ygg run --graph ...`, no notice), `resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score`, `record`, `report`, `rm` (to `runsRm`) and `clean` (T006), each calling today's function with the rest of the arguments. `view`: `status`, `metrics`, `board`. `project`: `init` (to `starter`), `sync`, `deps` (to `deps`, so `ygg project deps bump ...` works), `guardrails`. `library`: `pin`. `dashboard`: `serve` (today's serving), `url`, `rotate-key`, `workspace ...` (to `workspace`). `models`, `sandbox`, `graph`, `doctor`, `init` as today. `bridge` stays in the map with its arguments, protocol and exit codes, and is in no help. The old top-level names stay in the map unchanged in this task (T017 adds their notices). `ygg <group> --help` prints the usage lines of that group to standard output, exit 0; an unknown subcommand prints `ygg <group>: unknown subcommand "<x>"` and the group's lines, exit 2.

Help words (R26): `ygg init`'s help line and flag-set usage say it sets up this machine, once, and do not use the word `starter` (`init.go` also stops calling its `factory.yaml` a starter in what it prints). `ygg project init`'s help says it writes one product's root files (`compose.yaml`, `Makefile`, `.env.example`). Each `ygg project` subcommand's help says it acts on the tree that `--project` names (or the project the current folder is in) and on nothing outside it. `ygg dashboard workspace`'s help says a workspace is the operator's own slice of projects for the dashboard and is not the work folder. `ygg init --yes` keeps `--yes`.

README.md: replace the usage block of §Usage with the same lines, so `TestTheDocsNameEveryCommand` passes. Keep the paragraph on `ygg bridge` (the Harbor adapter starts it; people do not).

## ygg-commands-from-scripts-T017: Old names work for one release and print their new name

- **Acceptance criteria:**
  - [ ] Each of `starter`, `pin`, `runs rm`, `status`, `metrics`, `board`, `workspace`, `record`, `report`, `resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score` and `deps bump` does the same work with the same standard output and exit code as its new name, and prints `ygg: "ygg <old>" is now "ygg <new>"; the old name goes in the next release` on standard error.
  - [ ] Bare `ygg dashboard [--port <port>]` serves as `ygg dashboard serve` does and prints the notice naming `ygg dashboard serve`.
  - [ ] Bare `ygg run --graph ...` and `ygg bridge` print no notice.
  - [ ] The run dashboard's clean, which starts `ygg runs rm <run> --level <level> --yes ... --project <dir>`, still cleans the run.
- **Named test:** internal/cli/aliases_test.go TestOldNamesPrintTheNewName
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** ygg-commands-from-scripts-T016

### What the plan says

Build R30 and R31 in `internal/cli/cli.go` and `internal/cli/dashboard.go`.

For one release every old name is an alias: before it runs the same function as the new command, with the same arguments, it prints one line on standard error, `ygg: "ygg <old>" is now "ygg <new>"; the old name goes in the next release`. The aliases: `starter` → `project init`; `pin` → `library pin`; `deps bump` → `project deps bump`; `runs rm` → `run rm`; `resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score`, `record`, `report` → `run <same>`; `status`, `metrics`, `board` → `view <same>`; `workspace ...` → `dashboard workspace ...` (the notice names the subcommand, e.g. `"ygg workspace add" is now "ygg dashboard workspace add"`); bare `ygg dashboard [--port <port>]` → `dashboard serve`. Keep a single table of old name to new name in `cli.go`, so the next release removes them in one place. The standard output and the exit code stay those of the new command; `ygg runs rm --yes` prints both the alias line and the `--yes` line of T007.

No notice for: the new names; bare `ygg run --graph ...` (it is not an old name); `ygg bridge`; `ygg init --yes`. `ygg runs rename`, if present, keeps working as today.

The run dashboard's clean request (`internal/graphserve/clean.go`) is not changed: it still starts `ygg runs rm <run> --level <level> --yes [--discard-unpushed] --project <dir> [--config <file>]`, and its log gains the notice lines on standard error.

The test runs each of `starter`, `pin`, `runs`, `status`, `metrics`, `board`, `workspace`, `record`, `report`, `resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score` and `deps` with arguments that fail fast (a missing run, bad usage) and checks the new name on standard error and the same exit code and standard output as the new form.

## ygg-commands-from-scripts-T018: The README documents the new command tree

- **Acceptance criteria:**
  - [ ] README.md holds the usage block of R1 line for line, and `TestTheDocsNameEveryCommand` passes.
  - [ ] README.md has a paragraph for each of: the doctor sections, `skipped:` and the read-only rule; `ygg run clean`; `--apply` on `ygg run rm`; the `ygg models` lifecycle; `ygg run report --redact`; `ygg project sync`; `ygg project guardrails`; the engine environment.
  - [ ] The existing paragraphs use the new names (`ygg run report <run-id>`, `ygg project init [<umbrella>]`, `ygg library pin`, `ygg dashboard workspace`, `ygg dashboard serve`, `--apply`, `ygg run clean --apply`), and `ygg init` no longer calls its `factory.yaml` a starter.
  - [ ] README.md lists every old name with its new name and says the old names go in the next release.
- **Named test:** internal/cli/docs_test.go TestTheReadmeShowsTheCommandTree
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** ygg-commands-from-scripts-T017

### What the plan says

Build R33 and the README wording of R13, R14, R21, R25, R27, R28, R29 and R30, in `README.md` (§Usage) of the leaf. Write the new test `TestTheReadmeShowsTheCommandTree` in `internal/cli/docs_test.go` first: it checks that each command line of the `usage` constant (trimmed) appears in README.md, and that README.md contains `ygg doctor --host`, `ygg doctor --gpu`, `ygg doctor --models`, `skipped:`, `read-only`, `ygg run clean`, `--apply`, `ygg models setup`, `ygg models template`, `ygg run report --redact`, `[REDACTED]`, `ygg project sync`, `ygg project guardrails`, `CONTAINER_HOST`, `empty-auth.json`, and the alias line `the old name goes in the next release`; and that it does not contain `ygg doctor` followed by `stops` the leftovers.

README changes:

- The paragraph on `ygg doctor`: the four sections and what each checks, that flags combine, that with no flag it runs all four and shows a section that cannot run as `SKIP  <section>: skipped: <why>` (an error and exit 2 when the section was named), exit codes 0/1/2, and that it is read-only: it reports leftovers and names `ygg run clean`. Remove the sentence that `ygg doctor --root` stops containers and removes empty pods (R7).
- `ygg run clean`: what it removes, `--project`/`--workspace`, the plan, `--apply`, live runs skipped, exit codes 0/1/2/3.
- `ygg run rm`: `--apply` (R12, `3 needs --apply` per R13), `--yes` as a one-release alias, and the sweep sentence of R14: `as ygg run clean --apply stops them, before the folder goes, since the folder is what ties a container to its run. That sweep is the one ygg run clean uses:`.
- `ygg models`: setup (with the GPU step, the printed sudo command and the yes), start, stop, status, load, template, clean, `--models` and `--folder`, and the advanced subcommands.
- `ygg run report --redact`: the sections and what is redacted. `ygg run report <run-id>` writes `report.md` into the run's folder (R21).
- `ygg project sync` and `ygg project guardrails`: what they do and that they act only on the tree `--project` names.
- The engine environment (R9): `CONTAINER_HOST` from `sandbox.engine`, `CONTAINER_CONNECTION` and `DOCKER_HOST` unset, the empty `DOCKER_CONFIG` and `REGISTRY_AUTH_FILE`, the devcontainer CLI first on `PATH`.
- `ygg init`: `makes the work folder, and writes a factory.yaml that names the socket` (R25). `ygg project init [<umbrella>] writes a product's starter files:` (R27). `ygg library pin <library> [<commit>] moves the project's pin of a library,` (R28). `ygg dashboard workspace keeps the operator's list of workspaces of the run dashboard,` (R29). `ygg dashboard serve serves the run dashboard on 127.0.0.1, port 8787 by default` (R30).
- A list of old names: `starter` → `project init`, `pin` → `library pin`, `deps bump` → `project deps bump`, `runs rm` → `run rm`, `resume|approve|reject|retry|review|grade|score|record|report` → `run <same>`, `status|metrics|board` → `view <same>`, `workspace` → `dashboard workspace`, bare `dashboard` → `dashboard serve`; each prints its new name on standard error, and the old names go in the next release.
- Keep the `ygg bridge` paragraph (the Harbor adapter starts it; people do not). Keep `docs/architecture.md` as it is, so `TestTheDocsNameEveryCommand` keeps passing.
