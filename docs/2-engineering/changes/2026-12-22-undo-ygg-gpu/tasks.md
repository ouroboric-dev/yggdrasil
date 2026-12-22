---
title: "Undo ygg gpu: ygg doctor --gpu checks, ygg models setup repairs tasks"
status: draft
date: 2026-12-22
related: ["delta.md", "proposal.md"]
---

## undo-ygg-gpu-T001: ygg doctor --gpu needs models, exits 0/1/2 and points to ygg models setup

- **Acceptance criteria:**
  - [ ] With a config that has `sandbox.engine` and no `models:`, `ygg doctor --gpu --config <file>` prints exactly `ERROR gpu: cannot run: no models are configured` and exits 2, with no engine call and no `nvidia-ctk` call. An unreadable config gives the same line. A config with `models:` and no `sandbox.engine` prints `ERROR gpu: cannot run: no sandbox engine is configured` and exits 2.
  - [ ] Plain `ygg doctor --config <file>` with no `models:` prints `SKIP  gpu: skipped: no models are configured`. This holds with a fake GPU device and a fake `nvidia-ctk` at 1.20.1 present. The fake `nvidia-ctk` and the engine's `run` are not called, and the exit code does not change.
  - [ ] With models configured, an old toolkit, a missing spec, a stale spec, an engine that does not answer and a failed CUDA container each exit 1 with `--gpu` alone and with `--gpu --host`. Their `fix:` lines name `ygg models setup`. A ready GPU prints `OK    gpu: NVIDIA RTX 4090 24564 MiB` and exits 0. No doctor output contains `ygg gpu` or `--fix`, and `ygg doctor` never exits 3.
  - [ ] With a missing spec and a fake `sudo` that logs its calls, `ygg doctor --gpu` does not call `sudo`.
  - [ ] The README `ygg doctor` paragraph reads as R4 gives it. The tests of `--host`, `--models`, `--project`, `TestDoctorOutputIsUnchanged` and `models_setup_gpu_test.go` pass unchanged.
- **Named test:** internal/cli/doctor_gpu_test.go: TestDoctorGPUWithoutModelsCannotRun, TestDoctorPlainGPUWithoutModelsSkips, TestDoctorGPUStopsAtTheFirstProblem
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Restore the GPU section of `ygg doctor` to what odin printed before B-524 (odin commit 4d8f078). If your leaf has that commit and its lines differ from the ones below, follow 4d8f078 and say so in your report.

Tests first, in `internal/cli/doctor_gpu_test.go`. Loosen no assertion.

- In `TestDoctorGPUStopsAtTheFirstProblem`, these cases now want `ExitFailed` (1): old toolkit, missing toolkit binary, no spec, stale spec, engine does not answer. They used `ExitStopped` (3) or `ExitRefused` (2). Change every `fix:` line that names `ygg gpu setup`:
  - toolkit: `fix: install the NVIDIA container toolkit 1.20.1 or later with your package manager (https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html), then run: ygg models setup`
  - spec and stale spec: `fix: ygg models setup`
  - container: `fix: after a driver update, run: ygg models setup`
  In the `no spec` case, set `g.cmd.host.sudo` to a fake script that appends its arguments to a log file. Assert that the log stays empty. In every case, assert that the output contains neither `ygg gpu` nor `--fix`. The `ready` case keeps `OK    gpu: NVIDIA RTX 4090 24564 MiB` and exit 0. The two `with --host` cases keep exit 1.
- Replace `TestDoctorGPUWithoutModelsRuns` with `TestDoctorGPUWithoutModelsCannotRun` (serial: it sets the environment). With config `sandbox:\n  engine: unix://<sock>\n` (no `models:`), `ygg doctor --gpu --config <file>` prints exactly `ERROR gpu: cannot run: no models are configured\n` and exits `ExitRefused`. The fake podman log has no `run` call and no `info` call made by the section. The fake `nvidia-ctk` is a logging script whose log stays empty. A config that does not exist gives the same line and exit 2. The config `models:\n  presets: x\nsandbox: {}\n` gives `ERROR gpu: cannot run: no sandbox engine is configured\n` and exit 2. Keep the existing checks that `--models` without models still gives `ERROR models: cannot run: no models are configured` and exit 2.
- Replace `TestDoctorPlainGPUWithoutModels` with `TestDoctorPlainGPUWithoutModelsSkips` (serial). Use config with `sandbox.engine` and no `models:`, `g.cmd.host.gpuDevices = []string{"/dev/null"}` (a character device), and a fake `nvidia-ctk` that prints `NVIDIA Container Toolkit CLI version 1.20.1` and logs its calls. A plain `ygg doctor --config <file>` must produce exactly `SKIP  gpu: skipped: no models are configured` as its only `gpu` line, with the same exit code as the run gives without the GPU section, no `run` call to podman, and an empty `nvidia-ctk` log. This fails today because the section runs. In the code commit, delete the `gpuDevices` line from this test and keep every assertion.

Code:

- `internal/cli/doctor.go`, `doctor`: drop `gpuOnly` and `gpuCode`. Drop the `all && !hasModels(cfg) && !c.gpuPresent(cfg)` branch. Always call `c.checkGPU(cfg, report)`. When it returns a reason, print `SKIP  gpu: skipped: <why>` when no section flag was given. Otherwise print `ERROR gpu: cannot run: <why>` and set `cannot`. The exit code is `ExitRefused` when `cannot`, else `exit(bad)`. Fix the function comment: drop the sentences on `ygg gpu check` and exit 3.
- `internal/cli/gpu.go`, `checkGPU`: take the work folder and engine from `sectionConfig(configPath)`, which says `no models are configured` first, including for an unreadable config, then `no sandbox engine is configured`. Return only `why string` (or ignore the code). An engine that does not answer, from `engineenv.Env` or from `gpuCheck`, reports `ERROR gpu: the engine <engine> does not answer: <error>` and nothing else. Change the three `fix:` lines to the ones above. Keep the `OK` line, the `ERROR gpu toolkit: missing: toolkit`, `ERROR gpu spec: missing: spec` / `missing: stale spec` and `ERROR gpu: the CUDA container failed: <line>` lines, and the printed container output, as they are. Delete `gpuConfig`, `hasModels` and `gpuPresent`, and update the comments that name `ygg gpu check`. Leave `gpuOutcome` and `specTarget`: later tasks remove them with `ygg gpu`.
- `internal/cli/doctor_host.go`: delete the `gpuDevices` field of `hostPaths` and `gpuDeviceFiles`. Doctor no longer looks for GPU device files. Do not change `checkHostGPUSpec` or its `host gpu spec` line.
- `README.md`: replace the `ygg doctor` paragraph (it starts with "`ygg doctor` checks the machine and the project") with this text, word for word: `ygg doctor` checks the machine and the project, and prints one line per finding. It has four sections, each with a flag: `ygg doctor --host` checks the engine, the devcontainer CLI, subuid and cgroups; `ygg doctor --gpu` checks the GPU toolkit, the CDI spec and a CUDA container; `ygg doctor --models` checks that the model server runs and a model is loaded; `--project <dir>` checks the project's config, tree, realms, graphs, budget, prices and grader, and the leftovers of runs, the project being the one the current folder is in by default. The flags combine. With no flag it runs all four, and a section that cannot run shows as `SKIP  <section>: skipped: <why>`; a section whose flag was named and cannot run is an `ERROR` and exit 2. Exit codes: 0 no error, 1 an error found, 2 the command or a named section cannot run. `ygg doctor --root <dir>` checks a tree without a project. The command is read-only: it reports the leftovers of a killed `ygg` (containers, empty pods, processes) and names `ygg run clean`, which removes them. Change no other README line in this task.

Do not change `models_setup.go`, `models_setup_gpu_test.go`, `gpuCheck`, `toolkitOK`, `specFresh` or `sectionConfig`. Doctor stays read-only: no `sudo`, no spec written.

## undo-ygg-gpu-T002: Remove ygg gpu setup, which ran sudo without asking

- **Acceptance criteria:**
  - [ ] `ygg gpu setup`, with a missing CDI spec and `YGG_SUDO` and `YGG_NVIDIA_CTK` set to fake scripts that log their calls, exits 2 and calls neither fake.
  - [ ] `gpuSetup`, `specTarget` and `internal/cli/gpu_setup_test.go` no longer exist. The `ygg gpu` usage line in `internal/cli/cli.go` and in the README usage block reads `ygg gpu        [--folder <dir>] [--config <factory.yaml>] check`.
  - [ ] The README has no paragraph on `ygg gpu setup`, and no other README line contains `ygg gpu setup`.
  - [ ] `GOWORK=off go test -race ./...`, `GOWORK=off go vet ./...` and `golangci-lint run` pass, with `models_setup_gpu_test.go` and `doctor_gpu_test.go` unchanged.
- **Named test:** internal/cli/gpu_gone_test.go: TestGPUSetupIsGone
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** undo-ygg-gpu-T001

### What the plan says

`ygg gpu setup` writes the GPU's CDI spec with `sudo` and asks nothing. Remove it. `ygg models setup` stays the repair, and it is not changed.

Test first, in the new file `internal/cli/gpu_gone_test.go`: `TestGPUSetupIsGone`. It is serial and says why with a `// serial: sets the environment.` line. Build the fixture with `newGPUFixture(t)` from `doctor_gpu_test.go`. Write a config that has only `sandbox:\n  engine: unix://<sock>\n`, and remove the spec file `g.spec`. Make a fake `sudo` script that appends `$*` to a log file. Make the fake `nvidia-ctk` (`g.ctk`) append its arguments to a second log and print `NVIDIA Container Toolkit CLI version 1.20.1`. Use `t.Setenv` for `YGG_SUDO` (the fake sudo), `YGG_NVIDIA_CTK` (`g.ctk`), `YGG_CDI_DIRS` (`g.cmd.host.cdi[0]`) and `YGG_FOLDER` (empty). Run `ygg gpu --config <file> setup` through `runYgg` (`groups_test.go`). Assert that it exits 2 and that the sudo log is empty or missing. Today the test fails because `ygg gpu setup` runs the check and calls the fake `sudo`.

Code:

- `internal/cli/gpu_cmd.go`: delete `gpuSetup` and the `if sub == "setup"` branch. The command takes only `check`, so `setup` is refused as `ygg gpu: unknown subcommand "setup"` with exit 2 by the existing `refuseUsage` path. Fix the comments.
- `internal/cli/gpu.go`: delete `specTarget`.
- Delete `internal/cli/gpu_setup_test.go`. Its tests pin `ygg gpu setup` and `specTarget`, which go.
- `internal/cli/cli.go` `usage`: change the `ygg gpu` line to end in `check` instead of `check | setup`. Make the README usage block line the same.
- `README.md`: delete the paragraph that starts with "`ygg gpu setup` writes the CDI spec".
- If an assertion in `internal/cli/gpu_cmd_test.go` names `setup` (for example the help text or a usage error), change only that part to the new usage line.

Do not change `models_setup.go`, `gpuCheck`, `hostPaths.sudo`, `sudoName`, `nvidiaCtkName` or `cdiFolders`. `ygg models setup` uses them.

## undo-ygg-gpu-T003: Remove the ygg gpu command: gpu is an unknown command

- **Acceptance criteria:**
  - [ ] `ygg gpu`, `ygg gpu check`, `ygg gpu setup` and `ygg gpu --help` each exit 2, print nothing on standard output, and print on standard error `ygg: unknown command "gpu"` followed by the usage text. With fake `sudo` and `nvidia-ctk` that log their calls (set through `YGG_SUDO` and `YGG_NVIDIA_CTK`), neither is called, and no engine call is made.
  - [ ] `ygg --help`, `ygg -h` and `ygg help` list the groups `init doctor project library run view graph dashboard models sandbox`, in that order, and their output does not contain `ygg gpu`.
  - [ ] `README.md` does not contain `ygg gpu`, `YGG_NVIDIA_CTK`, `YGG_SUDO` or `YGG_CDI_DIRS`. Every other usage line is unchanged, and `TestTheDocsNameEveryCommand` passes.
  - [ ] No non-test Go file of the leaf contains `YGG_NVIDIA_CTK`, `YGG_SUDO` or `YGG_CDI_DIRS`. `gpu_cmd.go` and `gpu_cmd_test.go` are deleted, and `GOWORK=off go test -race ./...`, `GOWORK=off go vet ./...` and `golangci-lint run` pass.
- **Named test:** internal/cli/gpu_gone_test.go: TestGPUIsAnUnknownCommand; internal/cli/groups_test.go: TestHelpShowsTheElevenGroups
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** undo-ygg-gpu-T002

### What the plan says

`ygg` has no `gpu` command. `ygg doctor --gpu` is the check, and `ygg models setup` is the repair.

Tests first:

- In `internal/cli/gpu_gone_test.go`, replace `TestGPUSetupIsGone` with `TestGPUIsAnUnknownCommand` (serial, with a `// serial: sets the environment.` line). Use the same fixture: `newGPUFixture`, a config with only `sandbox.engine`, the spec removed, a logging fake `sudo` and a logging fake `nvidia-ctk`, and `t.Setenv` for `YGG_SUDO`, `YGG_NVIDIA_CTK`, `YGG_CDI_DIRS` and `YGG_FOLDER`. Clear the podman log first. For each of `[gpu]`, `[gpu check]`, `[gpu setup]` and `[gpu --help]`, through `runYgg`: exit 2, empty standard output, and standard error starting with `ygg: unknown command "gpu"\n` and then equal to the `usage` text. Both fake logs stay empty, and the podman log stays empty. Also assert that the output of `runYgg("--help")` does not contain `ygg gpu`. Read `../../README.md` and assert that it contains none of `ygg gpu`, `YGG_NVIDIA_CTK`, `YGG_SUDO` and `YGG_CDI_DIRS`. Today the test fails because `ygg gpu check` runs the check, `ygg gpu --help` exits 0, and the README names `ygg gpu`.
- In `internal/cli/groups_test.go`, `TestHelpShowsTheElevenGroups`, set `want` to `init doctor project library run view graph dashboard models sandbox`.

Code:

- Delete `internal/cli/gpu_cmd.go` (the `gpu` method and its reads of `YGG_NVIDIA_CTK`, `YGG_SUDO` and `YGG_CDI_DIRS`) and `internal/cli/gpu_cmd_test.go`.
- `internal/cli/cli.go`: remove `"gpu": c.gpu` from the `cmds` map and the `ygg gpu ...` line from `usage`. `ygg gpu` then takes the existing unknown-command path (`ygg: unknown command %q` plus `usage`, exit 2).
- `internal/cli/gpu.go`: delete `gpuOutcome` and any comment that names `ygg gpu`. Keep `cudaImage`, `toolkitMin`, `gpuResult`, `gpuCheck`, `toolkitOK`, `specFresh`, `hostPathsExist`, `checkGPU` and `sectionConfig`: doctor and `ygg models setup` use them. Remove imports that become unused.
- `README.md`: delete the `ygg gpu` line of the usage block and the paragraph that starts with "`ygg gpu check` says whether the GPU is ready". Change no other line.

The test-only fields `hostPaths.nvidiaCtk`, `hostPaths.sudo` and `hostPaths.cdi` stay. Do not change `models_setup.go`, `models_setup_gpu_test.go`, `doctor_gpu_test.go`, `go.mod`, or any path that `guardrails.yaml` guards.
