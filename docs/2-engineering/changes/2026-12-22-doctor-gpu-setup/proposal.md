---
title: "ygg doctor --gpu stands in for ygg-gpu.sh proposal"
status: superseded
date: 2026-12-22
related: []
---

> Superseded by the change `2026-12-22-undo-ygg-gpu` (B-534): the accepted proposal `2026-12-21-ygg-commands-from-scripts` rules out `ygg gpu` and `--fix`; `ygg doctor --gpu` checks and `ygg models setup` repairs.

## Why

B-520 named `ygg doctor --gpu` as the command that replaces the umbrella's `scripts/ygg-gpu.sh`, but the command does less than the script. Today `ygg doctor --gpu` stops with "cannot run: no models are configured" when the config has no `models:` entry, although the GPU check does not use the model list. It exits 1 for any problem it finds, so a caller cannot tell "not ready" from other errors. And it cannot write the CDI spec: only `ygg models setup` repairs it, as one step of setting up a model. Until `ygg` does what the script does, `ygg-gpu.sh` cannot become a wrapper (B-522) and `ygg-models.sh` still calls it.

## What changes

- `ygg doctor --gpu` runs on a config that has a sandbox engine and no `models:` entry. It no longer says "no models are configured" for the GPU section.
- `ygg doctor --gpu` names what is missing as `ygg-gpu.sh check` does: `missing: toolkit` with the NVIDIA install guide, `missing: spec`, or `missing: stale spec`.
- When the GPU is ready, `ygg doctor --gpu` prints the GPU's name and memory from the pinned CUDA image, as the script's `gpu: <name> <memory>` line does.
- `ygg doctor --gpu` exits with the script's codes: 3 when the toolkit, the spec or a fresh spec is missing, and 2 when the engine does not answer.
- A new way to write the CDI spec without setting up a model: `--fix` or `ygg gpu setup` (see q1). It runs the one `sudo nvidia-ctk cdi generate` that a missing or stale spec needs, names `sudo` on its output, and prints the command to run as root when sudo fails.
- The behaviour of `ygg doctor --gpu` matches every line and exit code that `scripts/tests/ygg-gpu.test.sh` pins, checked with a fake `nvidia-ctk` and a fake `sudo`.

## What does not change

- The GPU check itself: the engine answers, the toolkit is 1.20.1 or later, a CDI spec exists with no stale host path, and the CUDA image pinned by digest sees a GPU, in that order, stopping at the first problem.
- `ygg doctor` with no flag runs every section, and a section that cannot run is a `SKIP  <section>: skipped: <why>` line.
- The `--host`, `--models` and `--project` sections of `ygg doctor`, their output and their exit codes (0 no error, 1 an error found, 2 a named section cannot run).
- `ygg doctor --gpu` still says `cannot run` and exits 2 when the config names no sandbox engine.
- `ygg models setup` and its GPU step: it still prints the sudo command and asks for a yes (or takes `--yes`) before it runs it.
- The `ygg doctor --models` section still needs a `models:` entry.
- The umbrella's `scripts/` (including `ygg-gpu.sh`, `ygg-models.sh` and their tests), other leaves, the libraries and the realms. Only the leaf `engine/odin` changes.
- No guarded path of `engine/odin/guardrails.yaml` changes, and no module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- `ygg doctor --gpu` with a config that has a sandbox engine and no `models:` entry runs the GPU check and does not print "no models are configured".
- With a fake `nvidia-ctk` that is missing or older than 1.20.1, `ygg doctor --gpu` prints `missing: toolkit` with the install guide and exits 3.
- With no CDI spec, `ygg doctor --gpu` prints `missing: spec` and exits 3.
- With a CDI spec that names a host path that does not exist, `ygg doctor --gpu` prints `missing: stale spec` and exits 3.
- When the engine does not answer, `ygg doctor --gpu` exits 2.
- When the CUDA container answers, `ygg doctor --gpu` prints the GPU's name and memory and exits 0.
- With a missing or stale spec and a fake `sudo` that succeeds, the setup command runs `sudo nvidia-ctk cdi generate`, names `sudo` on its output, and the next `ygg doctor --gpu` exits 0.
- With a fake `sudo` that fails, the setup command prints the `nvidia-ctk cdi generate` command to run as root and exits non-zero.
- Each line and exit code that `scripts/tests/ygg-gpu.test.sh` pins has a test in `engine/odin` that passes, and that test was seen to fail before the change for the reason B-524 gives.
- The existing tests of `ygg doctor --host`, `--models`, `--project` and `ygg models setup` pass unchanged.

## Risks

- The test `TestDoctorGPUWithoutModelsCannotRun` pins the old "no models are configured" line and exit 2. It must change, and that change must be the one the item asks for, not a looser test.
- `ygg doctor --gpu` today prints `ERROR gpu toolkit: missing: toolkit` and `fix: ygg models setup`. The script's lines differ. If the pinned lines replace the doctor lines, people or scripts that read the old doctor output break.
- Exit 3 for "not ready" is new to `ygg doctor`, whose README says 0, 1 or 2. When `--gpu` runs with other sections, or with no flag, the codes can clash.
- The accepted change ygg-commands-from-scripts decided that `ygg doctor` is read-only. A `--fix` on `ygg doctor` would break that decision.
- Running `sudo` without asking, as the script does, differs from `ygg models setup`, which asks for a yes. Two ways to write the spec could drift.
- The script and its test are not in the project copy, so the exact lines to keep cannot be checked here. A run that cannot read them cannot write the test first.

## Decisions

- **Decided 2026-12-22:** Only the leaf `engine/odin` changes; the umbrella's `ygg-gpu.sh` stays as it is.
  The item says only `odin` changes; turning the script into a wrapper is B-522.
- **Decided 2026-12-22:** The GPU section of `ygg doctor` no longer needs a `models:` entry in the config.
  The item says the GPU check does not need a model list.
- **Decided 2026-12-22:** `ygg doctor --gpu` takes the script's exit codes: 3 when something is missing, 2 when the engine does not answer.
  The item asks for the script's exit codes so the script can become a wrapper.
- **Decided 2026-12-22:** The tests are written first from `scripts/tests/ygg-gpu.test.sh`, with a fake `nvidia-ctk` and a fake `sudo`, and keep every line it pins.
  The item and the change rules ask for it.

## Open questions

- **q1:** Which command writes the spec: `ygg doctor --gpu --fix` or a new `ygg gpu setup`? The accepted change ygg-commands-from-scripts decided that `ygg doctor` is read-only, so `--fix` would undo that decision, and a new top-level `ygg gpu` adds a name to the command tree that change regrouped.
  (Who can answer: The owner of Odin's command tree.)
- **q2:** Does the setup command run `sudo` without asking, as `ygg-gpu.sh setup` does, or print the command and wait for a yes (or `--yes`), as `ygg models setup` does? Question q1 of ygg-commands-from-scripts asked the same and is not answered in the copy.
  (Who can answer: The owner of Odin.)
- **q3:** Which lines does `ygg doctor --gpu` print: the script's pinned lines in place of today's `ERROR gpu ...: missing: ...` and `fix: ...` lines, or both? And should the `fix:` lines name the new setup command instead of `ygg models setup`?
  (Who can answer: The owner of Odin, with the text of `scripts/tests/ygg-gpu.test.sh`.)
- **q4:** What does `ygg doctor` exit with when `--gpu` runs with other sections, or with no flag, and the GPU is not ready: 3, 1, or the highest code? Does a missing `models:` entry still make the GPU section SKIP under plain `ygg doctor`, or does it now run?
  (Who can answer: The owner of Odin.)
- **q5:** The umbrella's `scripts/ygg-gpu.sh` and `scripts/tests/ygg-gpu.test.sh` are not in the project copy. Where does the run read them, so it can write the test first and keep each pinned line?
  (Who can answer: The person who keeps the umbrella's scripts.)

## Notes

- The umbrella's `scripts/` folder in the copy holds only `sync-submodules.sh`. `ygg-gpu.sh`, `ygg-models.sh` and `scripts/tests/ygg-gpu.test.sh` are not there, so what they print and pin is taken from the text of B-524 only.
- Today the GPU check and the spec repair exist in `engine/odin`: `ygg doctor --gpu` reports the problem, and the GPU step of `ygg models setup` writes the spec after a printed command and a yes.
- The README of `engine/odin` documents `ygg doctor`'s exit codes as 0, 1 and 2; it will need to name exit 3 for the GPU section.
