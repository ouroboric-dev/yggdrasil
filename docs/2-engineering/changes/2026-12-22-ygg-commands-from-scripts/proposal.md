---
title: "Build the ygg command tree and the commands ported from scripts proposal"
status: draft
date: 2026-12-22
related: []
---

## Why

Today a person who has only Yggdrasil cannot check their machine, run the local model server, or clean up after runs. These jobs need scripts in the Ouroboric umbrella. The `ygg` commands have also grown into about 25 top-level names with no rule to remember them by. The accepted change "Which scripts become ygg commands" (2026-12-21) chose the command tree, the scripts that become commands, and the order of the work. Backlog item B-520 asks Odin to build that design in one run, in that order, and to decide nothing new.

## What changes

- `ygg doctor` gains the flags `--host`, `--gpu`, `--models` and `--project`. With no flag it runs every check. Flags combine, and each one runs only its own section.
- `ygg doctor --host` checks the machine without a project: the container engine's socket answers and is rootless, the devcontainer CLI is the pinned version, `subuid`/`subgid` are set, `memory` and `pids` are delegated, and the GPU spec is present when models are configured. Each problem has a `fix:` line.
- `ygg doctor --gpu` checks the GPU toolkit, the CDI spec and its `hostPath` entries, and runs the CUDA image. It does not repair. It names `ygg models setup` as the fix.
- `ygg doctor --models` checks that the model server answers and has a model loaded.
- If you run every check, a check that cannot run where you are shows as `skipped: <why>`. Examples are the project checks outside a project, and the GPU and model checks when no models are configured. If you named that check, it is an error and exits 2.
- `ygg doctor` becomes read-only. It no longer removes empty pods or leftover containers of ended runs. Instead it reports them and names `ygg run clean` (see q2 for the one-release window).
- A new `ygg run clean` removes the engine's leftovers of ended runs and keeps the runs. It works on one project (`--project`), or with `--workspace` on many projects. It prints its plan and changes nothing without `--apply`.
- `ygg run rm` (today `ygg runs rm`) takes `--apply` as the flag that makes it remove. For one release, `--yes` still works as an alias of `--apply` and prints the new name.
- `ygg models` gains the lifecycle subcommands `setup`, `start`, `stop`, `status`, `load`, `template` and `clean`, ported from the umbrella's `ygg-models.sh` and `ygg-gpu.sh`. `ygg models setup` includes the GPU repair step and is safe to run again. `preset`, `server`, `sources`, `image` and `build` stay as the advanced subcommands.
- `ygg run report --redact` writes a report that is safe to paste: the run's status, the doctor output and the ledger lines that matter, with secrets removed. It is ported from `ygg-evidence.sh`.
- A new `ygg project sync` brings the project's own leaves, depth first and all the way down, to the latest `main` of their origins. `--depth N` stops at N levels. It only fast-forwards. A leaf with changes, on another branch or with unmerged commits is skipped, with its reason. It acts on the tree `--project` names and on nothing outside it, so it never reaches the factory's realms and libraries.
- A new `ygg project guardrails` shows the guarded paths of one project, by default the current one. It is ported from `guardrails-map.sh` and needs no gungnir leaf.
- The top-level commands are regrouped into the 10 groups of the accepted design: `init`, `doctor`, `project` (`init`, `sync`, `deps bump`, `guardrails`), `library` (`pin`), `run` (`start`, `resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score`, `record`, `report`, `rm`, `clean`), `view` (`status`, `metrics`, `board`), `graph`, `dashboard` (`serve`, `url`, `rotate-key`, `workspace …`), `models` and `sandbox`.
- Every old name works for one release as an alias. It prints the new name and does the same work. Examples: `ygg starter`, `ygg pin`, `ygg runs rm`, `ygg status`, `ygg workspace`, and bare `ygg approve`.
- `ygg bridge` leaves the help text but keeps working, because the Harbor adapter starts it.
- Help texts follow the design's words. `ygg init` sets up the machine and `ygg project init` writes a product's root files. `ygg init` no longer calls its `factory.yaml` a starter. Each `ygg project` command says which tree it acts on. `ygg dashboard workspace` says that a workspace is not the work folder.
- Odin's README documents the new tree, the new commands and the aliases.

## What does not change

- Bare `ygg run --graph …` still starts a run, as it does today.
- During the alias release, every old command name and flag keeps doing exactly what it does today, with the same output and exit codes. The only addition is a line that names the new command.
- The exit codes of `ygg` keep their meaning: 0 done, 1 a node failed, 2 refused, 3 stopped at an approval point, 4 paused on quota, and 5 done with tasks given up. `ygg runs rm` without the flag that removes still exits 3 and changes nothing.
- `ygg runs rm` keeps its levels (`forget`, `run`, `clone`) and its filters and safety flags (`--older-than`, `--state`, `--workspace`, `--dry-run`, `--skip-refused`, `--discard-unpushed`, `--no-containers`). The run dashboard's clean request, which starts `ygg runs rm`, keeps working.
- `ygg doctor`'s existing project and config checks keep their findings and their output format: realms, graphs, budget, prices, grader, models config, sandbox, runs, the ledger and unfinished bumps. The golden doctor test pins this format. `--config` and `--root` keep working.
- `ygg init --yes` keeps `--yes` as its answer to a prompt.
- `ygg models preset|server|sources|image|build` and `ygg sandbox build` keep their arguments and behaviour.
- `ygg bridge` keeps its arguments and protocol for the Harbor adapter.
- Every behaviour that a test in the change's `reference/tests/` folder pins stays, unless the accepted design says otherwise.
- The guarded paths in Odin's `guardrails.yaml` stay untouched: the approval points, landing, the gate store, the ledger, locks, the guardrail check, merge and pointer, the leaf hardening, and the CI workflows.
- No other leaf, library, realm or umbrella file changes. The umbrella's scripts and wrappers, the `reference/` folder and the accepted proposal's status change later, not in this run.
- Odin adds no new module dependency.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- On a machine with only Yggdrasil, `ygg doctor --host` runs outside any project and reports the engine socket, rootless mode, devcontainer CLI version, subuid/subgid and cgroup delegation, with a `fix:` line for each problem.
- `ygg doctor` with no flag runs every section, and shows each section that cannot run as `skipped: <why>`.
- `ygg doctor --gpu` run where no models are configured exits 2.
- After `ygg doctor` with any flags, no container, pod or process has been removed or stopped, apart from any one-release notice behaviour that q2 settles.
- `ygg run clean` without `--apply` prints a plan, changes nothing, and keeps every run folder.
- `ygg run clean --apply` removes the leftovers of ended runs, and keeps live runs and the runs themselves.
- `ygg run rm --yes` removes the same runs as `ygg run rm --apply` and prints the new flag name.
- `ygg models setup`, `start`, `stop`, `status`, `load`, `template` and `clean` exist, and each keeps the behaviour that `ygg-models.sh.txt`'s test pins.
- `ygg run report --redact` output contains none of the secrets that `ygg-evidence.test.sh.txt` plants.
- `ygg project sync` skips a leaf with local changes and names the reason, and it fast-forwards a clean leaf to its origin's `main`.
- `ygg project guardrails` lists the guarded paths of the current project without a gungnir leaf in the tree.
- `ygg --help` shows 10 top-level groups and does not show `bridge`.
- Each old top-level name (`starter`, `pin`, `runs`, `status`, `metrics`, `board`, `workspace`, `record`, `report`, `resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score`, `deps`) still works and prints its new name.
- Each new command's Go tests were written and seen to fail before the command was built.
- Odin's tests pass, including the docs test that the README names every command.
- The change touches files only in `engine/odin`, and none of them is a path that Odin's `guardrails.yaml` guards.

## Risks

- The work is large: seven ported scripts with about 1,300 lines of shell and 1,500 lines of tests, plus a regrouping of every command. One run and one pull request may be too big to review well. The accepted design planned one pull request per step.
- `ygg doctor` changes from cleaning to read-only. Anyone who relies on `ygg doctor --project` to stop leftover containers or process groups, including the hint in the bump message ("run: ygg doctor --project …"), finds them still there.
- Tests pin the old behaviour: the golden doctor output test, the docs test that the README names every command, and the `ygg runs rm --yes` tests. They must keep passing through the aliases, not be rewritten to fit.
- The run dashboard starts `ygg runs rm` with fixed arguments. If the alias drifts from the new command, the dashboard's clean button breaks.
- The Harbor adapter starts `ygg bridge`. Hiding it from the help must not remove it.
- The reference tests need the umbrella's fixtures, which are not copied. A port may keep the assertions and miss a case that only the fixtures exercise.
- The devcontainer CLI version is pinned both in Odin and in `ygg-engine.sh`. The two can drift until the umbrella's script calls the command.
- `ygg models setup` needs `sudo` for the GPU step. The way it asks is not decided (q1), and the run stops if it reaches that point without an answer.

## Decisions

- **Decided 2026-12-22:** Build the accepted change "Which scripts become ygg commands" in the leaf `engine/odin` only, as one run and one pull request, in this order: `ygg doctor` sections; `ygg run clean` and `--apply` on `ygg run rm`; the `ygg models` lifecycle; `ygg run report --redact`; `ygg project sync`; `ygg project guardrails`; then the regrouping with aliases.
  Backlog item B-520 asks for exactly this scope and order, and makes the accepted proposal the design.
- **Decided 2026-12-22:** `ygg doctor` is read-only, and with no flag it runs every check.
  B-520 states both. The accepted design says a check must not surprise someone by changing things.
- **Decided 2026-12-22:** Old command names stay as aliases for one release. Each prints the new name.
  B-520 and the accepted design both require it, so scripts, docs, the dashboard and the Harbor adapter keep working.
- **Decided 2026-12-22:** Each command's tests come before the command, and each keeps the behaviour that a reference test pins.
  B-520 requires test first, and the reference folder exists so that the run can read what it must keep.
- **Decided 2026-12-22:** The umbrella's scripts and wrappers, the `reference/` folder and the accepted proposal's status stay as they are in this change.
  B-520 says they change afterwards and not by the run, and the run changes only `odin`.

## Open questions

- **q1:** May `ygg models setup` run `sudo nvidia-ctk cdi generate` itself, after it shows the command and the person confirms (as `ygg init` waits for a yes)? Or should it only print the command? The accepted design leaves this open and leans towards running it after confirmation. Today's `ygg-gpu.sh setup` runs sudo without asking. B-520 says a decision the run cannot take from the design is a stop.
  (Who can answer: The owner (founder) who accepted the change "Which scripts become ygg commands".)
- **q2:** Should `ygg doctor` become read-only in this change? Or should it keep removing leftover pods, containers and process groups for one release, with a notice, as the accepted design says ("For one release the old behaviour stays and prints a notice... decide it in the pull request that adds `--host`")? B-520 says only "read-only". The answer also covers stopping leftover process groups, which the design does not name.
  (Who can answer: The owner who accepted the design.)
- **q3:** Step 1 of the accepted design also includes "Odin setting its own engine environment", so that a run never depends on the shell's `CONTAINER_HOST`, registry helper or `PATH` (the port of `ygg-engine.sh env`). B-520 does not list it. Is it part of this change?
  (Who can answer: The owner who wrote B-520.)
- **q4:** The accepted design plans one pull request per step. B-520 asks for one run and one pull request. Is one pull request for the whole change confirmed?
  (Who can answer: The owner who wrote B-520.)
- **q5:** The command tree gives `ygg dashboard` the subcommands `serve`, `url` and `rotate-key`. Does bare `ygg dashboard [--port]` stay as the way to serve the page, or does it become an alias of `ygg dashboard serve` for one release? And does `ygg doctor --root` stay as it is? The design does not mention it.
  (Who can answer: The owner who accepted the design.)
- **q6:** The `ygg project` row of the command tree lists `init`, `sync` and `deps bump`, but not `guardrails`, which the "Port, later" table adds. Should `guardrails` be shown in `ygg project`'s help beside the others?
  (Who can answer: The owner who accepted the design.)

## Notes

- The accepted design is at `docs/2-engineering/changes/2026-12-21-ygg-commands-from-scripts/proposal.md`. Its reference scripts and tests are in its `reference/` folder. Neither is inside `engine/odin`.
- What Odin does today, from `internal/cli/cli.go`: 25 top-level commands in one flat list. `ygg doctor` takes `--project`, `--config` and `--root`. It also stops leftover process groups of runs, and through its sandbox check it stops leftover containers and pods. `ygg runs rm` removes only with `--yes`, and otherwise exits 3.
- Out of scope, because B-520 does not list them: `ygg doctor --host --deep` (the `ygg-smoke-pi.sh` port), the retirement of `ygg-cost.sh` and `ygg-repair-path.sh` (umbrella scripts, already covered by `ygg metrics`), and moving the maintainers' smoke scripts.
- No path in Odin's `guardrails.yaml` is expected to change: the command code lives under `internal/cli` and nearby packages, which are not guarded.
