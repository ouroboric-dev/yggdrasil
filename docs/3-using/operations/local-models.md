---
title: Local models
status: draft
date: 2026-10-26
related: [README.md, endpoints.md, proof-runs.md, ../../2-engineering/specs/2026-10-25-local-models.md, ../../2-engineering/changes/2026-10-26-local-models-setup/proposal.md]
style: procedure
---

# Local models

> **From the switch to endpoints on.** What this page says of runs holds for a `ygg` that has `endpoints`. To move to it, see
> [At the switch](endpoints.md#at-the-switch). `ygg-models.sh` is one way to start a server of your own.
> [Endpoints](endpoints.md) has the others.
>
> **Work folder and WSL.** `$WORK` is your work folder: the `folder:` of `~/.ygg/config.yaml`, which `ygg init` writes. The umbrella's scripts now target a native Linux host with rootless Podman: they need no bind mount and no Podman machine. The sections of this page about WSL2, the bind mount `/mnt/wsl/ygg-bind` and the Podman machine describe the old setup and are kept until this runbook is rewritten; the current host requirements are in the umbrella's `docs/2-engineering/host-setup.md`.

This page is for the operator who runs a model on their own GPU and uses it from the factory. It gives the setup,
the daily commands, how runs and the interactive tools use the server, and what to do when something fails.

## What this is

One container, the model server, runs `llama-server` with one model loaded. Runs, OpenCode and Claude Code all use
this one server. A role on a local model bills nothing. The `price` of a model in the list is that of the same model at
OpenRouter, so that a local run can be compared with a paid one.

Every command on this page is for zsh. Run each one from your `ouroboric` clone, unless a step says otherwise. The
scripts are in `scripts/`. A command that begins with `../yggdrasil/scripts/` uses a script of your `yggdrasil` clone.
The comment block at the top of each script is its full reference.

The defaults that this page uses:

| What | Default | Flag that changes it |
| --- | --- | --- |
| The factory folder, which holds `factory.yaml` | `$WORK` | `--folder DIR` |
| The model list | `~/.ygg/models.yaml` | `--models FILE` |
| The weights (the model files) | `$WORK/models/weights` | `setup --weights DIR`, for a new list only |
| The state (the preset and the allow file) | `$WORK/models/state` | `setup --state DIR`, for a new list only |
| The server on the host | `http://127.0.0.1:8088` | `server.host_port` in the list |

`--models` and `--folder` go before the command, such as `scripts/ygg-models.sh --folder DIR status`.

The placeholders on this page:

| Placeholder | What to write |
| --- | --- |
| `<user>` | your user name, in a path such as `$WORK` |
| `NAME` | a model's name in the list, such as `qwen3.8-27b`; for a proof run, the run's name |
| `PROJECT` | the project folder of a run, such as `$WORK/proof-NAME-TIME/project` |
| `FACTORY_YAML` | the run's `factory.yaml`, such as `$WORK/proof-NAME-TIME/factory.yaml` |
| `proof-NAME-TIME` | the folder that `ygg-proof-run.sh` made for a proof run, such as `proof-r1-20261024-101500` |
| `RUN` | the run id, such as `20261024-101500-a1b2c3`: the proof script prints it, and it is the folder name under `PROJECT/.factory/runs/` |

## Before you start

You need:

- Windows with WSL2, and an NVIDIA GPU with a Windows driver that gives CUDA to WSL. `nvidia-smi` must show the GPU.
  The example model uses about 19 GB of GPU memory.
- The factory's engine: a rootless Podman machine on WSL2, the bind mount and the devcontainer CLI. There is no
  install runbook for these yet. [Proof runs, before the first run](proof-runs.md#before-the-first-run) gives the
  checks and the steps after a restart.
- A `factory.yaml` in the factory folder with `sandbox.engine` and `sandbox.mounts`. The engine sees your files only
  through `sandbox.mounts`, so the weights and the state must be under a mounted folder. The default folders are under
  `$WORK`, which this mount covers:

  ```yaml
  sandbox:
    engine: unix:///mnt/wsl/podman-sockets/<machine>/podman-user.sock
    mounts:
      - { host: $WORK, engine: /mnt/wsl/ygg-bind }
  ```

- Your `yggdrasil` clone beside your `ouroboric` clone, as `../yggdrasil`. For another place, change
  that path in the commands of this page.
- The helpers of the company's scripts. They are in `products/yggdrasil/scripts` of your `ouroboric` clone. If that folder
  is not there, because you did not check out the submodule, name the folder of your `yggdrasil` clone. Do this in each new
  terminal, from your `ouroboric` clone:

  ```zsh
  export YGG_SCRIPTS="$(cd ../yggdrasil/scripts && pwd)"
  ```

- `go`, `git`, `sha256sum`, `python3` and `curl` on `PATH`.
- `$(go env GOPATH)/bin` first on `PATH`, so that the `ygg` you build is the one that runs. For another place, add
  `--out FILE` to `ygg-build.sh`.
- `uv` (for `uvx`) or `hf` on `PATH`, to download the weights.
- `opencode` on `PATH`. The setup's last check uses it.
- For Claude Code: `claude` on `PATH`.
- About 20 GB of free disk under the mounted folder. The example model's two files are 18 GB.

`ygg-build.sh` refuses a module that has changes or that is behind its `origin/main`. Each module of
`../yggdrasil/go.work` must be on `main`.

Build `ygg`, so that the `ygg` on your `PATH` has `ygg models`:

1. Look at the `use` block of `../yggdrasil/go.work`. Each module is on its own line, as a tab and `./<module>`.
2. Update each module:

   ```zsh
   for m in $(sed -n 's#^\t\./##p' ../yggdrasil/go.work); do git -C ../yggdrasil/$m fetch -q origin main && git -C ../yggdrasil/$m checkout -q origin/main; done
   ```

3. Build `ygg`:

   ```zsh
   ../yggdrasil/scripts/ygg-build.sh
   ```

4. Check the engine:

   ```zsh
   ../yggdrasil/scripts/ygg-engine.sh check
   ```

If the check refuses with `XDG_RUNTIME_DIR is /run/user/<uid>, but that folder does not exist`, do one of these
fixes, then run the check again:

- For this shell only:

  ```zsh
  export XDG_RUNTIME_DIR=/tmp/ygg-xdg-$(id -u)
  mkdir -p -m 700 "$XDG_RUNTIME_DIR"
  ```

- For every shell, until WSL restarts, in a terminal where `sudo` can ask for your password:

  ```zsh
  sudo mkdir -p "/run/user/$(id -u)" && sudo chown "$(id -u):$(id -g)" "/run/user/$(id -u)" && sudo chmod 700 "/run/user/$(id -u)"
  ```

## First-time setup

`scripts/ygg-models.sh setup` does the whole setup. It is safe to run again: each step that is in place is skipped.

Read the model's price first:

1. Open the model's page on OpenRouter, such as `https://openrouter.ai/qwen/qwen3.8-27b`.
2. Write down the input price and the output price, in dollars per million tokens.
3. If the page shows a cache read price, write it down too.

**Caution:** the first setup downloads 18 GB and builds the server image with CUDA. Both take a long time.

Then run the setup:

1. Run the setup with the price, as `IN:OUT` or `IN:OUT:CACHE_READ`:

   ```zsh
   scripts/ygg-models.sh setup --price IN:OUT
   ```

2. Compare the lines that it prints with the table below.
3. Check the server:

   ```zsh
   scripts/ygg-models.sh status
   ```

   Expect `running on http://127.0.0.1:8088, loaded: qwen3.8-27b`.

4. Check that a client gets an answer:

   ```zsh
   scripts/qwen-opencode.sh run "Say OK."
   ```

   Expect `OK`.

What `setup` prints, from the script (each step prints one line that says what it did, or that it was already in
place):

| Line | Step |
| --- | --- |
| `gpu: already in place (NVIDIA ...)`, or `gpu: set up` | the GPU check; when a step is missing, `ygg-gpu.sh setup` runs |
| `model list: written ~/.ygg/models.yaml (weights ..., state ...)` | the list, made from the example with your folders and price |
| `download: Qwen3.8-27B-UD-Q4_K_M.gguf: done` and `download: MTP/mtp-Qwen3.8-27B-Q4_0.gguf: done` | the weights, with `hf download` |
| `ygg-models: building the image ... (the first build takes a long time: CUDA)` | the image build starts |
| `image: built ...` | the image build is done |
| `server: started on http://127.0.0.1:8088, without the chat template for now` | the first start |
| `load: qwen3.8-27b: loaded` | the model is loaded |
| `template: saved .../chat-template.jinja` | the chat template that Claude Code needs |
| `server: started again on http://127.0.0.1:8088, with the chat template` | the start with the whole preset; the next `load:` line follows |

What the setup made:

- The model list, `~/.ygg/models.yaml`. It is your file. Never commit it.
- The weights, in `$WORK/models/weights`: the two model files, `chat-template.jinja`, and `.cache/huggingface`
  (the download's own state).
- The state, in `$WORK/models/state`: `preset.ini`, and the allow file `allowed` of a run from before the switch.
- The image (`ygg models image` prints its tag), the container `ygg-models` and the internal network `ygg-models`.

`--price`, `--weights` and `--state` count for a new list only. When the list exists, `setup` uses it as it is.

When `setup` must make the chat template, it restarts the server. In that case only, it first checks the model
network: while another container is on it, `setup` refuses before any step. If a run joins the network during the setup, the setup stops before the restart
and says that the server runs without the template.

## Start, stop and status

**Caution:** `stop` and `load` do not check for runs. A `stop` or a `load` of another model under a run breaks the
run's sessions. Stop the server or load another model only when no run uses it.

To see whether a run uses the server:

1. Look at the status of each run that can use it: `ygg view status RUN --project PROJECT`.
2. If the run works or waits, look at `SERVED AT` in the table that it printed at its start.

The network `ygg-models` does not show this: a run reaches the server at its port on this machine.

| Task | Command | What it prints |
| --- | --- | --- |
| Start | `scripts/ygg-models.sh start` | `ready on http://127.0.0.1:8088 (container ygg-models; ...)`, or `already running on ...` |
| Load a model | `scripts/ygg-models.sh load NAME` | `loaded NAME` |
| Status | `scripts/ygg-models.sh status` | `running on http://127.0.0.1:8088, loaded: <name or none>`; `not running` and exit 3 |
| Stop | `scripts/ygg-models.sh stop` | `stopped ygg-models`; the network and the image stay |
| Read the server's log | `../yggdrasil/scripts/ygg-engine.sh run -- podman logs --tail 50 ygg-models` | the end of the log |

`start` runs `ygg-gpu.sh check` first. It starts with no model loaded. Run `load` after `start`.

A change to the list's `args` or `context` applies at the next start: stop, then start the server.

## Use the server

The server holds one model and serves one request at a time.

**Caution:** do not use OpenCode or Claude Code on the server while a run uses it. A request for another model
swaps the model under the run. A request for the same model makes the run wait.

### In a run

A run reaches the server as an endpoint, as it reaches any other one. The rules are in [Endpoints](endpoints.md).

1. Load the model: `scripts/ygg-models.sh load NAME`.
2. Print the entry of the server:

   ```zsh
   scripts/ygg-models.sh endpoint
   ```

   Expect a block `endpoints:` with the endpoint `home`: its `url`, `paid: false`, `private: true`, and each model of the
   list with its sizes and price.
3. Copy `home` below `endpoints` in your `factory.yaml`.
4. If the model takes an effort, add `efforts` to its entry. If the model reads pictures, add `images: true`. The command
   does not know these two.
5. Name the model in a role, with no place in its name:

   ```yaml
   roles:
     reviewer: { agent: opencode, model: qwen3.8-27b }
   ```

6. Do the steps of [Check the config](endpoints.md#check-the-config). Expect `home` below `SERVED AT`.
7. Start the run, and name the endpoint: `ygg run --serve home,claude` with your other flags.

What the run does and what it counts:

- The run does not start the server and does not write the allow file. Its small request before the first session may
  make the server load the model, but no test shows this. So load the model before.
- The server holds one model. When two roles use two models of it, the server loads the other model each time.
- With `parallel` above 1 in the list, `ygg-models.sh endpoint` prints the part of the context that each request has.
- A session at this endpoint counts toward the caps for tokens and turns. It never counts toward the caps in dollars.
- A config with no paid endpoint needs no `usd` line in `budget`.

### The `designer` role

The UI design of the `software` graph runs its screen sessions in the role `designer`, so that their reasoning is set
apart from the planner's. `factory.yaml` must name this role besides `planner`, `implementer`, `reviewer` and
`retrospective`. A model that thinks at length can use all of a session's `max_tokens` on reasoning and answer
nothing, so cap it here: `reasoning` takes one of the `efforts` in the entry of the model. Without `reasoning`, `ygg`
sends the highest one of them.

```yaml
roles:
  planner: { agent: opencode, model: <model> }
  designer: { agent: opencode, model: <model>, reasoning: low }
```

- Start the `designer` on the planner's model with `reasoning: low`. Raise it only when a screen comes back plain.
- For a model whose entry has no `efforts`, `ygg` sends none, and the server decides. The table of the run says so.

### In the proof and smoke scripts

The scripts take the model by its name, such as `opencode:qwen3.8-27b`. `--serve` says which of your endpoints serve the
run. The scripts then copy the `endpoints` of the `factory.yaml` in the factory folder into the config of the run.

> **Caution:** The folder of the run keeps this copy, with your addresses and commands. Do not share it.

For a proof run with a local reviewer:

1. Make sure that `endpoints` in `factory.yaml` has `home` and `claude`.
2. Do a dry run:

   ```zsh
   scripts/ygg-proof-run.sh --name NAME --design DIR --reviewer opencode:qwen3.8-27b \
     --serve home,claude --dry-run
   ```

3. In the table, find `home` below `SERVED AT` for each step of the reviewer. `BILLED BY USE` must be `no` there.
4. Run the same command without `--dry-run`.

`--reviewer-reasoning` is `medium` when you do not set it. It must be one of the `efforts` in the entry of the model.

For the real-agent smoke with a local implementer:

1. Do a dry run:

   ```zsh
   ../yggdrasil/scripts/ygg-smoke-real.sh --dry-run --implementer opencode:qwen3.8-27b --serve home,claude
   ```

2. Find `smoke-real: the implementer: { agent: opencode, model: qwen3.8-27b }`.
3. In the table, find `home` below `SERVED AT` for the implementer.
4. Run the same command without `--dry-run`.

The reviewer of the smoke uses the same model name, so it is at `home` too. To keep it at OpenRouter, give `--serve` a
[run file](endpoints.md#say-where-a-run-gets-its-models). Both scripts always write caps in dollars.

### Move a stopped run to the local model

A run keeps the endpoint of each step. `ygg run resume --serve` moves the steps that are left. The run then has two places
in its record. A run that an older `ygg` started has other steps: see [At the switch](endpoints.md#at-the-switch).

Build `ygg` with `../yggdrasil/scripts/ygg-build.sh` only. A `ygg` built by hand has no build facts: the proof script refuses it,
and the run records the factory version as `odin unknown`.
To build a second `ygg` beside the one on `PATH`, run `../yggdrasil/scripts/ygg-build.sh --out FILE --beside-path`. It prints the
`YGG_CMD=FILE` line to use.

1. Make sure that the run is stopped or paused (exit 3 or 4), not running.
2. Load the model: `scripts/ygg-models.sh load NAME`.
3. Make a copy of the run's config:

   ```zsh
   cp -p FACTORY_YAML FACTORY_YAML.before-local
   ```

4. Copy the endpoint `home` below `endpoints` in `FACTORY_YAML`. `scripts/ygg-models.sh endpoint` prints it. The name of
   the model must be the one that the role has.
5. If you rebuilt `ygg` since the run started, build the sandbox images again:

   ```zsh
   ../yggdrasil/scripts/ygg-engine.sh run -- ygg sandbox build --all --config FACTORY_YAML
   ```

6. Make sure that `ygg` can get the credentials of the other endpoints, from a command in the config or from your shell.
7. Resume the run:

   ```zsh
   ../yggdrasil/scripts/ygg-engine.sh run -- ygg run resume RUN --project PROJECT --config FACTORY_YAML --serve home,claude
   ```

8. Find a line `The step ... from now on. It was ...` for each step that moved. A step that is done stays where it was.
9. Write the move down with the run's evidence.

To go back, stop the run, and resume it with the earlier endpoints: `--serve openrouter,claude`.

### In OpenCode and Claude Code

`qwen-claude.sh init` uses a personal Claude Code config folder, `QWEN_PERSONAL_DIR` (default `~/.claude-personal`),
when there is one.
`init` links `QWEN_PERSONAL_DIR/skills` and wires the hook `hooks/merge-requires-green.sh` only when the folder has
them. It says what it left out, and drops a stale skills link when you run it again.

For OpenCode:

1. Make sure that no run uses the server.
2. Load the model:

   ```zsh
   scripts/ygg-models.sh load qwen3.8-27b
   ```

3. Start a session:

   ```zsh
   scripts/qwen-opencode.sh
   ```

For Claude Code:

1. Make sure that no run uses the server.
2. Load the model:

   ```zsh
   scripts/ygg-models.sh load qwen3.8-27b
   ```

3. Set up the config folder, once:

   ```zsh
   scripts/qwen-claude.sh init
   ```

4. Start a session:

   ```zsh
   scripts/qwen-claude.sh
   ```

For one prompt, use `scripts/qwen-opencode.sh run "..."` or `scripts/qwen-claude.sh -p "..."`.

What `qwen-claude.sh init` does:

- It writes the config folder `~/.claude-qwen` (`QWEN_CLAUDE_DIR`).
- It installs the plugins `superpowers`, `gopls-lsp` and `skill-creator` from the `claude-plugins-official`
  marketplace. This uses `claude` and the network.
- It links `skills` to `QWEN_PERSONAL_DIR/skills` when that folder exists, and says so when it does not.
- It writes a `PreToolUse` hook that runs `QWEN_PERSONAL_DIR/hooks/merge-requires-green.sh` when that file exists, and
  says so when it does not.
- It reads no plugins from the personal folder, and never writes to it.

Both scripts find the server through `ygg-models.sh status`, and remove the cloud credentials from the session. Set
these variables when your setup is not the default:

| Variable | When | Value |
| --- | --- | --- |
| `QWEN_MODELS` | the list is not `~/.ygg/models.yaml` | the list's path |
| `QWEN_FOLDER` | the factory folder is not `$WORK` | the factory folder |
| `QWEN_ALIAS` | the model is not `qwen3.8-27b` | the model's name in the list |
| `QWEN_CTX` | the model's `context` is not 102400 | the model's `context` |
| `QWEN_PERSONAL_DIR` | the personal Claude Code folder is not `~/.claude-personal` | that folder |

## Change or add a model

A model in the list has these keys:

| Key | What |
| --- | --- |
| `file` | the model file, under the weights folder |
| `context` | the context size in tokens |
| `output` | the most output tokens of one answer, for the entry that `endpoint` prints; `qwen-opencode.sh` always asks for 32768 |
| `args` | `llama-server` preset keys, written as given (see the rules below) |
| `download` | `repo` (`owner/name` on Hugging Face), `revision` (optional; default `main`) and `files` (paths in the repo; each lands at the same path under the weights folder) |
| `price` | `input` and `output` (required), `cache_read` and `cache_write` (optional): OpenRouter's price in dollars per million tokens |

The rules for `args`:

- Do not set `model`, `m`, `ctx-size`, `c`, `host`, `port`, `alias` or `a`. The preset writes them.
- A flag with no value takes `"true"` or `"false"`.
- An empty value is refused.
- A path names the container's view, such as `/models/...`.
- `llama-server` takes the sampling settings (`temp`, `top-k`, `top-p`) from the model file. Set them only to
  override the file. The example sets `min-p: "0"` because the Qwen file has no `min_p`.

`setup` makes one chat template only, at `/models/chat-template.jinja`, for the model it loads. That file holds one
model's template.

**Caution:** this procedure stops the server. Do it only when no run uses the server.

1. Edit the model list. Add the model under `models:`, or change the keys of a model.
2. Stop the server:

   ```zsh
   scripts/ygg-models.sh stop
   ```

3. Run the setup for that model:

   ```zsh
   scripts/ygg-models.sh setup --model NAME
   ```

4. Check that the model is loaded:

   ```zsh
   scripts/ygg-models.sh status
   ```

`setup` downloads the missing files, starts the server with the new preset and loads the model.

To switch between models that are in the list, run `scripts/ygg-models.sh load NAME`. Do it before the
run starts.

A run reads the sizes and the price from `endpoints` in `factory.yaml`, and not from this list. After a change of `context`,
`output`, `parallel` or `price`, print the entry again with `scripts/ygg-models.sh endpoint`, and copy it.

## After a Windows driver update or on a new Podman machine

A driver update can make the GPU unreachable for the engine. A new Podman machine has no NVIDIA toolkit.
`ygg-models.sh start` sets up a stale spec by itself.

1. Check the GPU:

   ```zsh
   scripts/ygg-gpu.sh check
   ```

   Expect `gpu: NVIDIA ...`, with the GPU's name and memory.

2. If it prints `missing: toolkit`, `missing: spec` or `missing: stale spec` (exit 3), set it up:

   ```zsh
   scripts/ygg-gpu.sh setup
   ```

3. On a new Podman machine, run the setup again:

   ```zsh
   scripts/ygg-models.sh setup
   ```

On a new Podman machine, `setup` builds the missing image and starts the server. Add `--machine NAME` to
`ygg-gpu.sh` when the machine is not the default one.

## Clean up

**Caution:** `clean` does not see a run from after the switch. Run it only when no run uses the server.

`clean` refuses, and changes nothing, while another container is on the model network. Except
`<weights>/.cache/huggingface`, `clean` never deletes a folder, the model list, `chat-template.jinja` or a file that
the list does not download.

**Caution:** each form of `clean` removes the server image. The next `setup` builds it again with CUDA, which takes a
long time.

**Caution:** `clean --weights` deletes 18 GB of downloads. The next `setup` downloads them again.

Run one of these commands:

| Command | What it removes |
| --- | --- |
| `scripts/ygg-models.sh clean` | the container, the network and the image |
| `scripts/ygg-models.sh clean --state` | the same, and the state files (`preset.ini`, `allowed` and their temporary files); the state folder stays |
| `scripts/ygg-models.sh clean --weights` | the same, and the files that the list's `download` names and `<weights>/.cache/huggingface`; it refuses when `.cache` or `.cache/huggingface` is a symlink |

`--state` and `--weights` go together too: `scripts/ygg-models.sh clean --state --weights`.

If `clean` names containers of runs that have ended, remove those first:

1. See what would be cleaned:

   ```zsh
   scripts/ygg-clean.sh --dry-run
   ```

2. Clean:

   ```zsh
   scripts/ygg-clean.sh
   ```

3. Run your `scripts/ygg-models.sh clean` command again.

## Troubleshooting

| Symptom | Cause | What to do |
| --- | --- | --- |
| `start` or `setup` fails with `unresolvable CDI devices nvidia.com/gpu=all`, or says `the engine cannot resolve the GPU` | The NVIDIA toolkit or its CDI spec is missing where the engine runs: in the Podman machine's own distro, not in the distro that runs `ygg` | `scripts/ygg-gpu.sh setup` |
| `ygg-gpu.sh check` prints `missing: stale spec` | A Windows driver update moved the driver folder that the spec names | `scripts/ygg-gpu.sh setup`. `start` also does it |
| `ygg-gpu.sh check` fails with `the CUDA container failed` (exit 1) | After a driver update, the spec names folders that still exist but no longer match. `setup` does not generate such a spec again | Run `scripts/ygg-gpu.sh setup`. If the check still fails, generate the spec in the machine's distro (see below) |
| `ygg-engine.sh` refuses `XDG_RUNTIME_DIR` | WSL restarted without a user session, so `/run/user/<uid>` is gone | Do one of the fixes in "Before you start" |
| `ygg-engine.sh` says `the bind mount /mnt/wsl/ygg-bind is missing` | WSL restarted | Mount it again, as [Proof runs, before the first run](proof-runs.md#before-the-first-run) says |
| `ygg models server` says that a folder `is under none of ...'s sandbox.mounts` | The weights or the state folder is outside every mounted folder | On a first setup, run `setup --weights DIR --state DIR` with folders under a mount, or add a mount to `factory.yaml`. For an existing list, move the folder under a mount and change the list. A symlink to a file outside the mounts does not resolve in the engine |
| Every Claude Code request fails with HTTP 500, `System message must be at the beginning` | The fixed chat template is missing, or the list does not name it | Make sure that the model has `chat-template-file: /models/chat-template.jinja` in `args`. When no run uses the server, run `scripts/ygg-models.sh stop`, then `scripts/ygg-models.sh setup` |
| The same HTTP 500 on another model of the list | `chat-template.jinja` holds the template of the model that `setup` loaded | When no run uses the server, stop the server, delete `<weights>/chat-template.jinja` and run `scripts/ygg-models.sh setup --model NAME`. The file then holds NAME's template |
| A resume fails with `missing localhost/ygg-work:<tag>` | `ygg` was rebuilt from other commits, so the sandbox image tags changed | `../yggdrasil/scripts/ygg-engine.sh run -- ygg sandbox build --all --config FACTORY_YAML`, then resume |
| `setup` or `clean` says `other containers are on the network ygg-models` | A run uses the server, or an ended run left containers | Let the run end. For an ended run, `scripts/ygg-clean.sh --dry-run`, then `scripts/ygg-clean.sh`. Run the command again |
| `setup` fails with `the download of ... failed` | The download stopped. `hf` keeps the partial file as `.incomplete` under `<weights>/.cache/huggingface/download` | Run `scripts/ygg-models.sh setup` again |
| A load fails (`the load failed, exit_code N`) with a model file that you put in the weights folder yourself | The file is truncated. `setup` never replaces a file that is there | Delete that file, then run `scripts/ygg-models.sh setup` |
| `start` fails to publish the port | Another program uses port 8088 | Stop that program, or change `server.host_port` in the list |
| `setup` fails on `ygg models sources`, or `ygg models` is unknown | The `ygg` on `PATH` is older than `ygg models` | `../yggdrasil/scripts/ygg-build.sh` |
| A run says `endpoints.home failed the small request`, and `no answer came` | The server is not running, or the load takes too long | `scripts/ygg-models.sh start`, then `scripts/ygg-models.sh load NAME`. Then resume the run |
| The first request, or a run's start, waits for about a minute | The model loads: about 40 seconds without the draft model, 80 seconds with it | Wait. `load` waits up to 300 seconds |
| The server goes away in a long session, and `dmesg` shows `Out of memory: Killed process (llama-server)` | WSL ran out of RAM | Lower `cache-ram` and `ctx-checkpoints` in `args`, then stop and start the server. Or give WSL more memory in `.wslconfig` |
| `setup` refuses with `a new list needs --price` | There is no list yet | Run `setup` with `--price IN:OUT` |

To generate the CDI spec by hand, in the machine's distro (`podman-machine-default` for the default machine):

```zsh
echo 'mkdir -p /etc/cdi && nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml' | wsl.exe -d podman-machine-default -u root -- sh -s
```

Then run `scripts/ygg-gpu.sh check` again.
