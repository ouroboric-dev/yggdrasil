---
title: "ygg gpu check and setup, and ygg doctor --gpu without a model list tasks"
status: draft
date: 2026-12-22
related: ["delta.md", "proposal.md"]
---

## doctor-gpu-setup-T001: ygg gpu check: the GPU check as a command, with the script's lines and exit codes

- **Acceptance criteria:**
  - [ ] `ygg --help` lists 11 groups, `init doctor project library run view graph dashboard models gpu sandbox`, and holds the line `ygg gpu        [--folder <dir>] [--config <factory.yaml>] check | setup` right after the three `ygg models` lines. `ygg gpu --help` prints that line and exits 0. The README usage block holds the same line in the same place.
  - [ ] With a fake engine, a fake `nvidia-ctk` (set by `YGG_NVIDIA_CTK`) and temporary CDI folders (set by `YGG_CDI_DIRS`), `ygg gpu --config <file> check` gives exactly: `gpu: NVIDIA RTX 4090 24564 MiB` and exit 0; `missing: toolkit` and the install fix line, and exit 3, for a toolkit at 1.20.0; `missing: spec` and `fix: ygg gpu setup`, and exit 3; `missing: stale spec` and `fix: ygg gpu setup`, and exit 3. A toolkit at 1.20.1 passes step 2.
  - [ ] An engine that does not answer gives the one standard error line `ygg gpu: the engine <engine> does not answer: <error>` and exit 2, and `nvidia-ctk` is not called. A failed CUDA container gives its last output lines, then `ygg gpu: the CUDA container failed: <last line>` and `fix: after a driver update, run: ygg gpu setup` on standard error, and exit 1.
  - [ ] No subcommand, an unknown subcommand, an unknown flag, an extra argument, no work folder, an unreadable config, a config with no `sandbox.engine`, and a relative `YGG_CDI_DIRS` entry each exit 2 with one line that starts `ygg gpu:`, and the fake engine logs no call.
  - [ ] `check` runs on a config with no `models:` entry, runs no `sudo`, and writes no file in the CDI folders.
- **Named test:** internal/cli/gpu_cmd_test.go: TestGPUCheckLinesAndExitCodes (with TestGPUCheckUsageErrors, and TestHelpShowsTheElevenGroups in internal/cli/groups_test.go)
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Add the top-level command `ygg gpu` with its subcommand `check`. Write the tests first. They fail today because `ygg gpu` is an unknown command.

Files:

- `internal/cli/cli.go`: in the `usage` constant, add this line right after the three `ygg models` lines and before `ygg sandbox`:
  `ygg gpu        [--folder <dir>] [--config <factory.yaml>] check | setup`
  Change no other line. In `MainWithInput`, register `"gpu": c.gpu` in `cmds`.
- `README.md`: in the usage block, add the same line (without the two leading spaces, as the other lines of the block are) right after the three `ygg models` lines. Change no other line of the block. In §Usage, after the `ygg models` paragraph, add a paragraph on `ygg gpu check`. Say how it finds the work folder, the config and the engine. Name the three variables. List the five steps, the lines and the exit codes 0 ready, 1 the CUDA container failed, 2 the engine does not answer, no work folder or bad usage, 3 not ready. Say it never starts, stops or re-creates the engine, never installs the toolkit, and never starts the model server. `TestTheDocsNameEveryCommand` in `internal/cli/docs_test.go` then finds `ygg gpu` in the README.
- New file `internal/cli/gpu_cmd.go`: `func (c *command) gpu(args []string) int`.
- `internal/cli/gpu.go`: add the shared printer `func (c *command) gpuOutcome(engine string, res gpuResult) int` (used here, and later by setup). It prints `res` as below and returns the exit code. Keep `gpuCheck`, `toolkitOK`, `specFresh` and `cudaImage` as they are.
- `internal/cli/groups_test.go`: rename `TestHelpShowsTheTenGroups` to `TestHelpShowsTheElevenGroups`. Its wanted groups become `init doctor project library run view graph dashboard models gpu sandbox`. Fix its comment.

Behaviour of `ygg gpu`:

- A help word (`--help`, `-h`, `help`) as the first argument prints `groupHelp("gpu")` to standard output and exits 0.
- Flags: `--folder <dir>` and `--config <file>`, before or after the subcommand. Use a `flag.FlagSet` whose own output is discarded. Each of these errors prints one line to standard error, then the usage line of `groupLines("gpu")`, and exits 2 (`ExitRefused`): no subcommand (`ygg gpu: no subcommand`); an unknown subcommand (`ygg gpu: unknown subcommand "<word>"`); an unknown flag (`ygg gpu: <the flag package's error>`); an extra argument (`ygg gpu: unexpected argument "<word>"`). The subcommands are `check` and `setup`. Until T003 builds `setup`, the word `setup` is an unknown subcommand.
- Work folder: `--folder`, else `YGG_FOLDER`, else `engineenv.WorkFolder(os.Getenv, os.UserHomeDir)`, which is the folder named by `config.yaml` in the config folder. Make it absolute with `filepath.Abs`. When `engineenv.WorkFolder` fails, print `ygg gpu: no work folder: <err>; pass --folder or set YGG_FOLDER` and exit 2.
- Config: `--config`, else `<work folder>/factory.yaml`. Read it and unmarshal it into the existing `hostConfig` type. The config needs no `models:` entry. A file that cannot be read or parsed gives `ygg gpu: cannot read <file>: <err>`, exit 2. An empty `sandbox.engine` gives `ygg gpu: no sandbox engine is configured in <file>`, exit 2.
- Host paths: start from `c.host` and override a field when its variable is non-empty. An empty variable means the default. `YGG_NVIDIA_CTK` goes to `nvidiaCtk`, `YGG_SUDO` goes to `sudo`, and `YGG_CDI_DIRS` is split on `:` into `cdi`. A `YGG_CDI_DIRS` entry that is not absolute (including an empty entry) gives `ygg gpu: YGG_CDI_DIRS: <entry> is not an absolute path`, exit 2. Make every check above before any engine call.
- Engine environment: `engineenv.Env(os.Environ(), engine, work)`, as `checkGPU` does. When it fails, print the engine line below and exit 2.
- `check`: run `c.gpuCheck(env)` and return `c.gpuOutcome(engine, res)`. It writes nothing and runs no `sudo`.

`gpuOutcome`, by `res.Problem`:

- `""`: standard output `gpu: <res.Line>` (for example `gpu: NVIDIA RTX 4090 24564 MiB`), return 0.
- `toolkit`: standard output `missing: toolkit`, then `fix: install the NVIDIA container toolkit 1.20.1 or later with your package manager (https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html), then run: ygg gpu setup`, return 3.
- `spec`: standard output `missing: spec`, then `fix: ygg gpu setup`, return 3.
- `stale spec`: standard output `missing: stale spec`, then `fix: ygg gpu setup`, return 3.
- `engine`: standard error `ygg gpu: the engine <engine> does not answer: <res.Line>`, return 2.
- `container`: standard error `res.Output` (the last 20 lines), then `ygg gpu: the CUDA container failed: <res.Line>`, then `fix: after a driver update, run: ygg gpu setup`, return 1.

The command never starts, stops or re-creates the engine, never installs the toolkit, and never starts the model server.

Tests, in new file `internal/cli/gpu_cmd_test.go`, through `runYgg` (the helper in `groups_test.go`): build a fixture like `newGPUFixture` in `doctor_gpu_test.go`. It has a fake `podman` on `PATH` that logs its calls, `YGG_HOME` with `config.yaml`, a config holding only `sandbox:` with `engine: unix://<socket>`, a fake `nvidia-ctk` script and a temporary CDI folder. Set `YGG_NVIDIA_CTK` and `YGG_CDI_DIRS` with `t.Setenv`. Such tests set the environment, so each has a `// serial: sets the environment.` line. Pin, for each of the six cases, the exact standard output, the exact standard error and the exit code. The engine-down case uses a `podman` whose `info` exits 1, and the log shows no `run` call and no `nvidia-ctk` call. The failed container prints `first` and then `Failed to initialize NVML` and exits 1. Add a table test for the exit-2 usage and input errors: each line, exit 2, and no `podman` call logged.

## doctor-gpu-setup-T002: ygg doctor --gpu runs without a model list, names the fix ygg gpu setup, and uses the script's exit codes

- **Acceptance criteria:**
  - [ ] `ygg doctor --gpu --config <file>`, where the file holds only `sandbox:` with `engine: unix://<socket>`, with a CUDA container printing `NVIDIA RTX 4090, 24564 MiB`, a toolkit at 1.20.1 and a fresh spec, prints exactly `OK    gpu: NVIDIA RTX 4090 24564 MiB\n` and exits 0. It never prints `no models are configured`.
  - [ ] With `--gpu` as the only section flag: a missing toolkit prints `ERROR gpu toolkit: missing: toolkit` and the fix naming `ygg gpu setup`, exit 3; a missing spec prints `ERROR gpu spec: missing: spec` and `fix: ygg gpu setup`, exit 3; a stale spec prints `ERROR gpu spec: missing: stale spec` and `fix: ygg gpu setup`, exit 3; an engine that does not answer exits 2; a failed CUDA container exits 1, with `fix: after a driver update, run: ygg gpu setup`.
  - [ ] A config with no `sandbox.engine` gives `ERROR gpu: cannot run: no sandbox engine is configured` and exit 2. An unreadable config gives `ERROR gpu: cannot run: cannot read <file>` and exit 2.
  - [ ] `ygg doctor --gpu --host` with a GPU that is not ready, or an engine that does not answer, exits 1. A plain `ygg doctor` on a config with no `models:` entry still prints `SKIP  gpu: skipped: no models are configured`, and makes no `run` call. `ygg doctor --models` with no `models:` entry still prints `ERROR models: cannot run: no models are configured` and exits 2.
  - [ ] The tests of `--host`, `--models` and `--project`, `TestDoctorOutputIsUnchanged`, and the tests of `ygg models setup` (`models_setup_gpu_test.go` included) pass with no change. The `host gpu spec` line of `--host` keeps `fix: ygg models setup`.
- **Named test:** internal/cli/doctor_gpu_test.go: TestDoctorGPUWithoutModelsRuns (replacing TestDoctorGPUWithoutModelsCannotRun), with the updated TestDoctorGPUStopsAtTheFirstProblem
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** doctor-gpu-setup-T001

### What the plan says

Make the GPU section of `ygg doctor` need a sandbox engine and no model list. Give it the script's lines and exit codes when `--gpu` is the only section flag. Write the tests first. They fail today because `ygg doctor --gpu` prints `ERROR gpu: cannot run: no models are configured` and exits 2, and because a missing spec exits 1, not 3, and its fix line names `ygg models setup`.

Files:

- `internal/cli/gpu.go`:
  - Add `gpuConfig(configPath string) (work, engine, why string)`. It finds the work folder as `sectionConfig` does (`engineenv.WorkFolder`) and defaults the config to `<work>/factory.yaml`. It returns why = `cannot read <file>` when the file cannot be read or parsed, and `no sandbox engine is configured` when `sandbox.engine` is empty. It does not look at `models:`.
  - Change `checkGPU` to use `gpuConfig` and to return `(why string, code int)`. `code` is the script's code for what it found: 0 ready; 3 for `toolkit`, `spec` or `stale spec`; 2 for `engine` (and for an `engineenv.Env` error, reported as the engine line); 1 for `container`.
  - Keep the lines in today's form `%-5s %s: %s`, and change only the fix texts. The toolkit fix ends `then run: ygg gpu setup`. The spec and stale-spec fix is `fix: ygg gpu setup`. The container fix is `fix: after a driver update, run: ygg gpu setup`. The lines are `ERROR gpu toolkit: missing: toolkit`, `ERROR gpu spec: missing: spec`, `ERROR gpu spec: missing: stale spec`, `ERROR gpu: the engine <engine> does not answer: <error>`, `ERROR gpu: the CUDA container failed: <last line>` followed by the container's other output lines, and `OK    gpu: <name> <memory>`.
  - Keep `sectionConfig` as it is for the models section: `ygg doctor --models` still needs `models:`.
- `internal/cli/doctor.go`, `func (c *command) doctor`:
  - `gpuOnly` is true when `f.gpu` is set and none of `f.host`, `f.models` or `f.set["project"]` is set. `--config` and `--root` are not section flags.
  - With no section flag (`all`), keep today's behaviour: when the config has no `models:` entry, print `SKIP  gpu: skipped: no models are configured` and do not call `checkGPU`. Read the `models:` entry with a small helper on `hostConfig`; T004 changes this gate. When `checkGPU` returns a `why`, it is a SKIP line as today.
  - With `--gpu` named and a `why`: `ERROR gpu: cannot run: <why>`, exit 2, as today.
  - When `gpuOnly` and the section ran, `doctor` returns the section's `code`.
  - Otherwise the exit codes stay today's 0, 1 and 2: any GPU `ERROR` (an engine that does not answer included) gives exit 1, never 3.
  - Update the doc comment of `doctor`.
- `README.md`, §Usage, the `ygg doctor` paragraph: add after `exit 2.` the sentence `With`--gpu`the GPU section needs a sandbox engine and no model list.`. After the exit-code sentence, add: `With`--gpu` as the only section flag, `ygg doctor` exits as `ygg gpu check`does: 0 ready, 1 the CUDA container failed, 2 the engine does not answer or the section cannot run, 3 not ready (a missing toolkit, a missing spec or a stale spec).`. At the end, add: ``ygg gpu setup` writes the GPU's CDI spec; `ygg doctor`never does.`. Change no other sentence.
- `internal/cli/doctor_gpu_test.go`: replace `TestDoctorGPUWithoutModelsCannotRun` with `TestDoctorGPUWithoutModelsRuns`. With a config of only `sandbox:` and `engine: unix://<socket>`, it pins the output `OK    gpu: NVIDIA RTX 4090 24564 MiB\n` exactly, and exit 0. It also pins: the no-engine line and exit 2; the cannot-read line and exit 2 (for a config path that does not exist); a plain `ygg doctor` on that config still has the SKIP line and makes no `run` call; `ygg doctor --models` still has `ERROR models: cannot run: no models are configured` and exit 2. In `TestDoctorGPUStopsAtTheFirstProblem`, change the asserted exit codes to 3 (toolkit, spec, stale spec), 2 (engine down) and 1 (container). Change the asserted fix lines to the new exact lines naming `ygg gpu setup`, with exact strings, not looser checks. Add a case: `--gpu --host` with a missing spec exits 1. Keep `// serial: sets the environment.` on these tests.

Do not change `checkHostGPUSpec` in `doctor_host.go`, the `--host`, `--models` or `--project` sections, or any test of them. `ygg doctor` stays read-only and reads no environment variable for its host paths.

## doctor-gpu-setup-T003: ygg gpu setup: write a missing or stale CDI spec with one printed sudo command, then check

- **Acceptance criteria:**
  - [ ] With a missing spec, and again with a stale spec, a fake `sudo` (set by `YGG_SUDO`) that logs its arguments and runs them gets `<nvidia-ctk> cdi generate --output=<file>` exactly once. Standard output holds `ygg gpu: the CDI spec is missing (spec|stale spec); running as root:` and `<sudo> <nvidia-ctk> cdi generate --output=<file>`, and ends with `gpu: <name> <memory>`. Setup exits 0, and the next `ygg doctor --gpu` exits 0.
  - [ ] The file is the stale spec when the check found one, else `nvidia.yaml` in the last CDI folder. `ygg models setup` uses the same choice.
  - [ ] A fake `sudo` that exits 1, and a `YGG_SUDO` that names no program, each give on standard error `ygg gpu: could not generate the spec; run this as root, then run ygg gpu check:` followed by `<nvidia-ctk> cdi generate --output=<file>`, and exit 1.
  - [ ] With the spec in place, an engine that does not answer, or a missing toolkit, the fake `sudo` gets no call. The exits are 0, 2 and 3, with the lines of `ygg gpu check`.
  - [ ] `ygg models setup` still prints `sudo nvidia-ctk cdi generate --output=<file>`, waits for a yes (`--yes` takes it), and its tests, `models_setup_gpu_test.go` included, pass with no change.
- **Named test:** internal/cli/gpu_setup_test.go: TestGPUSetupWritesTheSpec (with TestGPUSetupWhenSudoFails and TestGPUSetupRunsNoSudo)
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** doctor-gpu-setup-T001, doctor-gpu-setup-T002

### What the plan says

Add `ygg gpu setup`. Write the tests first. They fail today because `setup` is an unknown subcommand of `ygg gpu` (exit 2).

Files:

- `internal/cli/gpu_cmd.go`: add `setup` to the subcommands of `func (c *command) gpu`. It finds the work folder, the config, the engine, the host paths and the engine environment exactly as `check` does, with the same exit-2 errors.
- `internal/cli/gpu.go`: add `func specTarget(res gpuResult, cdi []string) string`. It returns `res.Spec` when it is set (the stale spec), else `filepath.Join(<last folder of cdi>, "nvidia.yaml")`. With the default folders that is `/etc/cdi/nvidia.yaml`.
- `internal/cli/models_setup.go`, `setupGPU`: replace the hard-coded `/etc/cdi/nvidia.yaml` choice with `specTarget(res, c.host.cdiFolders())`. Change nothing else there: its lines, its prompt and `--yes` stay. Before you change it, check that `models_setup_gpu_test.go` passes with the new choice. If it pins `/etc/cdi/nvidia.yaml` with its own CDI folders, stop and report it. Do not change that test.

Behaviour of `setup`. It asks nothing and reads no answer. In order:

1. Run `c.gpuCheck(env)`. When `res.Problem` is `engine`, return `c.gpuOutcome(engine, res)`: the engine line on standard error, exit 2, no `sudo`. `gpuCheck` asks the engine first, before anything changes.
2. When it is `toolkit`, return `c.gpuOutcome`: the two lines of `check`, exit 3. Run no `sudo` and install nothing.
3. When it is `""` or `container`, the spec is in place and fresh: run no `sudo`, and go to step 5 with this result.
4. When it is `spec` or `stale spec`:
   - `file := specTarget(res, c.host.cdiFolders())`. `sudo := c.host.sudoName()`. `ctk := c.host.nvidiaCtkName()`.
   - Print on standard output `ygg gpu: the CDI spec is missing (<res.Problem>); running as root:`, then `<sudo> <ctk> cdi generate --output=<file>`. The default is `sudo nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml`.
   - Find `sudo` with `exec.LookPath`. Run exactly `<sudo> <ctk> cdi generate --output=<file>` with `exec.CommandContext(c.ctx, ...)`, with `Stdin` set to `c.in` (so sudo may ask for a password) and `Stdout` and `Stderr` set to `c.err`.
   - When `LookPath` fails or the command exits non-zero, print on standard error `ygg gpu: could not generate the spec; run this as root, then run ygg gpu check:`, then `<ctk> cdi generate --output=<file>`, and return 1.
   - On success, run `c.gpuCheck(env)` again.
5. Return `c.gpuOutcome(engine, res)` for the latest result: `gpu: <name> <memory>` and exit 0 when ready, else the lines and the code of `check`.

Setup never starts, stops or re-creates the engine, never installs the toolkit, and never starts the model server.

`README.md`, §Usage: extend the `ygg gpu` paragraph with `setup`. It writes the spec when it is missing or stale, with the one printed command and no prompt. The file is the spec found, else `nvidia.yaml` in the last CDI folder. It names what happens when sudo fails or is absent, and it ends with the check.

Tests, in new file `internal/cli/gpu_setup_test.go`, through `runYgg`, with the fixture of `gpu_cmd_test.go` (serial: they set the environment):

- a fake `nvidia-ctk` script that answers `--version` with `NVIDIA Container Toolkit CLI version 1.20.1`. For `cdi generate --output=<file>`, it writes a fresh spec whose `hostPath` exists.
- a fake `sudo` script that appends its arguments to a log and then runs them (`exec "$@"`). A second fake `sudo` exits 1.
Pin each case with the exact lines and the exit code: a missing spec (no file in the CDI folders, so the file is `nvidia.yaml` in the last folder of `YGG_CDI_DIRS`); a stale spec (the file is the stale one); after each of these, `ygg doctor --gpu --config <file>` exits 0; a failing `sudo`; `YGG_SUDO` naming a path that does not exist; the spec in place (an empty sudo log, exit 0); the engine down (an empty sudo log, exit 2); the toolkit at 1.20.0 (an empty sudo log, exit 3).

## doctor-gpu-setup-T004: A plain ygg doctor runs the GPU section without a model list only when a GPU and the toolkit are there

- **Acceptance criteria:**
  - [ ] With no section flag and no `models:` entry, a config with a sandbox engine and no GPU device prints `SKIP  gpu: skipped: no models are configured`, makes no engine call for the section, and with every other section fine exits 0.
  - [ ] With no section flag and no `models:` entry, a GPU device and no `nvidia-ctk` program, the output is the same SKIP line, and the exit is 0.
  - [ ] With no section flag and no `models:` entry, a GPU device, a toolkit at 1.20.1, a fresh spec and a CUDA container that answers, the section runs and prints `OK    gpu: NVIDIA RTX 4090 24564 MiB`.
  - [ ] With no section flag, a GPU `ERROR` (for example a missing spec when the gate holds) gives exit 1, never 3. With a `models:` entry, the GPU section runs as before.
- **Named test:** internal/cli/doctor_gpu_test.go: TestDoctorPlainGPUWithoutModels
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** doctor-gpu-setup-T002

### What the plan says

Gate the GPU section of a plain `ygg doctor` (none of `--host`, `--gpu`, `--models` or `--project`) when the config has no `models:` entry. Write the test first. It fails today on the third case, because the section prints the SKIP line instead of `OK    gpu: ...`.

Files:

- `internal/cli/doctor_host.go`, `hostPaths`: add a field `gpuDevices []string` with the comment `// /dev/nvidia0, /dev/dxg`, and a method `gpuDeviceFiles() []string` that returns `[]string{"/dev/nvidia0", "/dev/dxg"}` when the field is nil. Like the other fields, only tests set it. No flag or environment variable changes it.
- `internal/cli/doctor.go`, `func (c *command) doctor`, the `all` branch of the GPU section that T002 left: when the config has a `models:` entry, run the section as before. When it has none, run the section only when all three hold:
  1. The config names a `sandbox.engine`.
  2. A GPU is present: one of `c.host.gpuDeviceFiles()` exists and is a character device (`os.Stat` and `fi.Mode()&os.ModeCharDevice != 0`).
  3. `<c.host.nvidiaCtkName()> --version`, run with a timeout of `hostAnswerWait`, prints a version that `toolkitOK` accepts (1.20.1 or later).
  Otherwise print today's line `SKIP  gpu: skipped: no models are configured`, make no engine call for the section, and add no `ERROR`. Put the gate in a small function in `internal/cli/gpu.go`, for example `func (c *command) gpuPresent(configPath string) bool`.
- With no section flag the exit codes stay 0, 1 and 2: a GPU `ERROR` gives 1 (T002 already keeps 3 for `--gpu` alone).
- `README.md`, §Usage, the `ygg doctor` paragraph: after the sentence `With`--gpu`the GPU section needs a sandbox engine and no model list.`, add `With no flag and no`models:`entry, the GPU section runs only when the config names a sandbox engine, a GPU is present and the toolkit is 1.20.1 or later; otherwise it is skipped.`.

Test `TestDoctorPlainGPUWithoutModels` in `internal/cli/doctor_gpu_test.go` (`// serial: sets the environment.`). Use `newGPUFixture`, with the config rewritten to only `sandbox:` and `engine: unix://<socket>`. Use `t.Chdir(t.TempDir())`, so the project section skips, and call `g.cmd.doctor([]string{"--config", g.config})`. Set `g.cmd.host.gpuDevices`: a path that does not exist means no GPU, and `/dev/null` (a character device) means a GPU is present. Cases: (a) no device: the SKIP line, no `run` call in the podman log, exit 0; (b) `/dev/null` and `nvidia-ctk` set to a path that does not exist: the SKIP line, exit 0; (c) `/dev/null`, the toolkit at 1.20.1, the fresh spec and the answering container: `OK    gpu: NVIDIA RTX 4090 24564 MiB` in the output; (d) like (c) with the spec removed: `ERROR gpu spec: missing: spec` and exit 1. In each case, assert the exit code and the exact GPU lines.
