---
title: "Undo ygg gpu: ygg doctor --gpu checks, ygg models setup repairs proposal"
status: draft
date: 2026-12-22
related: []
---

## Why

The accepted change ygg-commands-from-scripts (2026-12-21) decided how the GPU work of `ygg-gpu.sh` moves into `ygg`: `ygg doctor --gpu` is the check and `ygg models setup` is the repair. It also says: "No `ygg gpu` command and no `--fix`", and `doctor` never repairs. B-524 did not follow that line. Its run built `ygg gpu check|setup`, and `ygg gpu setup` runs `sudo` without asking. It also made `ygg doctor --gpu` run with no `models:` entry and gave it exit code 3. The operator approved none of this: the agent that wrote B-524 answered the design gate itself (friction F34). This change brings odin back to the accepted design.

## What changes

- The `ygg gpu` command is gone: `ygg gpu check`, `ygg gpu setup` and `ygg gpu --help` no longer exist, and `ygg gpu` is an unknown command.
- `ygg --help` and the README usage block no longer list `ygg gpu`. The help lists the groups without `gpu`.
- The README no longer has its two `ygg gpu check` and `ygg gpu setup` paragraphs. The `ygg doctor` paragraph no longer says that `ygg gpu setup` writes the spec, or that `--gpu` alone exits as `ygg gpu check` does.
- `ygg doctor --gpu` exits as the other doctor sections do: 0 for no error, 1 for an error found, and 2 when the section cannot run. It no longer exits 3.
- `ygg doctor --gpu` with no `models:` entry in the config is an error, `ERROR gpu: cannot run: no models are configured`, and it exits 2.
- Plain `ygg doctor` with no `models:` entry shows the GPU section as `SKIP  gpu: skipped: no models are configured`. It no longer runs the GPU section because a GPU and a toolkit happen to be present.
- When `ygg doctor --gpu` finds a missing toolkit, a missing spec or a stale spec, it names it (`missing: toolkit`, `missing: spec`, `missing: stale spec`). The `fix:` line names `ygg models setup` and no longer names `ygg gpu setup`. The same holds for the `fix:` line after a failed CUDA container.
- The environment variables that only `ygg gpu` read (`YGG_NVIDIA_CTK`, `YGG_SUDO` and `YGG_CDI_DIRS`) are no longer documented or read for that command.
- The B-524 change folder `docs/2-engineering/changes/2026-12-22-doctor-gpu-setup/` is marked as superseded by this change (see q1).

## What does not change

- The GPU check itself, as `ygg doctor --gpu` and `ygg models setup` run it, in this order, stopping at the first problem: the engine answers, the NVIDIA container toolkit is 1.20.1 or later, a CDI spec exists, the spec has no stale `hostPath`, and the CUDA image (pinned by digest) sees a GPU.
- `ygg doctor` is read-only. It never runs `sudo` and never writes the CDI spec. It has no `--fix` flag.
- `ygg models setup` and its GPU step. It prints the `sudo nvidia-ctk cdi generate --output=<file>` command and asks `Run it? [y/N]`. `--yes` answers it. With no terminal and no `--yes`, it runs nothing and prints the command to run as root. It is safe to run again: with the spec in place it says `gpu: already in place`.
- The `--host`, `--models` and `--project` sections of `ygg doctor`, and `--root`: their lines, their SKIP and ERROR rules and their exit codes.
- `ygg doctor --gpu` still says `cannot run` and exits 2 when the config names no sandbox engine.
- The other `ygg` commands and groups, including every `ygg models` subcommand.
- The umbrella's scripts, the other leaves (gleipnir, gungnir, jormungandr), the libraries and the realms. No path that `engine/odin/guardrails.yaml` guards changes, and no module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- `ygg gpu check` exits as an unknown command does and runs no check.
- `ygg --help` and the README of `engine/odin` do not contain the text `ygg gpu`.
- With a config that has a sandbox engine and no `models:` entry, `ygg doctor --gpu` prints `ERROR gpu: cannot run: no models are configured` and exits 2.
- With the same config, plain `ygg doctor` prints `SKIP  gpu: skipped: no models are configured`, even with a GPU device and a toolkit present.
- With models configured and a fake `nvidia-ctk` older than 1.20.1, `ygg doctor --gpu` prints `missing: toolkit` and a `fix:` line that names `ygg models setup`, and exits 1.
- With models configured and no CDI spec, `ygg doctor --gpu` prints `missing: spec` and `fix: ygg models setup`, and exits 1.
- With models configured and a spec that names a host path that does not exist, `ygg doctor --gpu` prints `missing: stale spec` and `fix: ygg models setup`, and exits 1.
- No output of `ygg doctor` names `ygg gpu setup` or any `--fix`.
- `ygg doctor --gpu` with a missing spec runs no `sudo`; a test with a fake `sudo` shows it was not called.
- With a missing spec and no `--yes`, `ygg models setup` prints the `sudo` command and runs `sudo` only after the answer `y`; with the answer `n` or no terminal, it runs no `sudo`.
- With a missing spec and `--yes`, `ygg models setup` runs the printed `sudo` command without asking.
- Each test added by this change was seen to fail before the change for the reason B-534 gives.
- The existing tests of `ygg doctor --host`, `--models`, `--project` and of `ygg models setup` pass.
- The proposal of the B-524 change folder says that it is superseded by this change.

## Risks

- The start is a revert of odin #259. The copy holds no git history, so what that pull request touched cannot be checked here. Later commits may build on it, and the revert may then conflict or remove too much.
- Tests of B-524 pin the new behaviour: `gpu_cmd_test.go`, `gpu_setup_test.go`, parts of `doctor_gpu_test.go` and `models_setup_gpu_test.go`, the group list in `groups_test.go` (`... models gpu sandbox`), and the docs check that the README names every command. They must change back. Each change must restore what the accepted design says, not loosen a test.
- B-524 may have removed or changed a test that pinned the old behaviour, such as the one that `ygg doctor --gpu` with no models cannot run (`TestDoctorGPUWithoutModelsCannotRun`). That test must come back.
- `ygg models setup` and `ygg doctor` share the GPU check with `ygg gpu`. Removing the command must not remove the check or the spec-file logic that `ygg models setup` still uses.
- The B-524 proposal says `ygg doctor --gpu` prints the GPU's name and memory when the GPU is ready. It is not clear from the copy whether that line came before B-524. A full revert may change the ready line.
- Anything outside odin that already calls `ygg gpu` or expects exit 3 from `ygg doctor --gpu` breaks. The copy holds no such caller; `scripts/ygg-gpu.sh` is not in this copy.

## Decisions

- **Decided 2026-12-22:** Remove `ygg gpu` with its tests, README text and help line. `ygg doctor --gpu` is the check and `ygg models setup` the repair.
  The request asks for it. The accepted change ygg-commands-from-scripts says "No `ygg gpu` command and no `--fix`".
- **Decided 2026-12-22:** `ygg doctor --gpu` named with no `models:` entry is an error with exit 2, and plain `ygg doctor` skips the section with `skipped: <why>`. There is no exit 3.
  The accepted proposal says a check that cannot run where you are is skipped when all checks run, and is an error (exit 2) when you named it.
- **Decided 2026-12-22:** `ygg models setup` shows the `sudo` command and waits for a yes, and `--yes` skips the question. Only what is missing from that is added, test first.
  The request asks for it, and the accepted proposal leans to showing the command and waiting for a yes.
- **Decided 2026-12-22:** Only the leaf `engine/odin` changes in code. `scripts/ygg-gpu.sh` stays a script.
  The rules of the change and the item's "After" say so; folding the script into `ygg-models.sh` is B-522.

## Open questions

- **q1:** The rules of this change forbid editing the umbrella, but the item asks to mark the B-524 change folder `docs/2-engineering/changes/2026-12-22-doctor-gpu-setup/` (in the umbrella) as superseded. May this run edit that folder? If it may, how is it marked: a `status: superseded` line in the front matter of its `proposal.md`, a note that names this change, or both? If it may not, who marks it?
  (Who can answer: The operator who owns the backlog and the change folders.)
- **q2:** B-524 made `ygg doctor --gpu`, when the GPU is ready, print the GPU's name and memory as the script's `gpu: <name> <memory>` line does. Does that line stay if it came only with B-524? The item says to keep nothing that the `ygg-gpu.sh` row does not allow.
  (Who can answer: The owner of Odin.)
- **q3:** `ygg models setup` writes `/etc/cdi/nvidia.yaml` when no spec is found, and B-524 had `ygg gpu setup` write to the last CDI folder. Should that be aligned? This change does not touch it: it is outside the request.
  (Who can answer: The owner of Odin.)

## Notes

- The copy holds no git history, so odin #259 itself could not be read. The B-524 behaviour was taken from the code and README at odin commit e1127113 and from the B-524 change folder.
- `scripts/ygg-gpu.sh` and its test are not in this copy: the umbrella's `scripts/` holds only `sync-submodules.sh`.
- Found in the code: `ygg models setup` already prints the `sudo` command, asks `Run it? [y/N]`, and takes `--yes`. So the repair part may need only tests.
- Found in the code: the doctor's GPU `fix:` lines name `ygg gpu setup` today, and plain `ygg doctor` runs the GPU section with no `models:` entry when a GPU and a toolkit are present.
