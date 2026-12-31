---
title: Endpoints
status: draft
date: 2026-12-31
related: [README.md, local-models.md, gateway-first-run.md, ../../2-engineering/changes/2026-12-29-model-endpoints/proposal.md, ../../2-engineering/changes/2026-12-29-model-endpoints/delta.md]
style: procedure
---

# Endpoints

> **From the switch on.** This page is for a `ygg` that has the change
> [model endpoints](../../2-engineering/changes/2026-12-29-model-endpoints/proposal.md). An older `ygg` refuses the configs
> on this page. To move to the new one, do the steps of [At the switch](#at-the-switch).

This page is for the operator who connects `ygg` to the servers of the models. It gives the entry of each server in
`factory.yaml`, the checks, and what to do when something fails.

## What this is

- An **endpoint** is a server that answers for models. `factory.yaml` has one entry for each, under `endpoints`.
- `claude` and `openrouter` are known to `ygg`. You choose the name of every other endpoint.
- A role names an agent and a model. It does not say where the model is. `--serve` and `serve` say that.
- One gateway for each endpoint holds the credential. No session gets it.
- Claude Code needs the entry `claude: {}`. It has no `models`. Without `credential`, `ygg` reads the variable
  `CLAUDE_CODE_OAUTH_TOKEN`.

These rules apply to every endpoint:

- **The effort.** A role without `reasoning` gets the highest effort that `efforts` has in the entry of its model. A higher
  effort uses more tokens. At a paid endpoint, list only the efforts that you want to pay for.
- **The realms.** A run refuses a realm that opens the host of an endpoint in your `factory.yaml`. This is so also when no
  step uses that endpoint. `ygg doctor` warns of such a realm.
- **The key of the marks.** `ygg` keeps a file `endpoint-marks.key` beside the spend journal. Do not remove it. Without it,
  a resume cannot tell whether a server changed.

The commands use the `factory.yaml` of your work folder. To use another file, add `--config FILE`.

## Before you start

1. Keep `factory.yaml` out of every git repository. `ygg` refuses `endpoints` in a file of a git work tree. A
   `factory.yaml` that is committed in a project can have scripted roles only.
2. Make sure that `factory.yaml` has a `sandbox` section. Every agent but `scripted` runs only in a sandbox.
3. Make sure that `budget` has caps for `tokens` and `turns`, for each run and each day. Add `usd` to both when a run
   can use a paid endpoint.

> **Caution:** A session can pass a cap in dollars. `ygg` checks the caps between sessions, and does not stop a session
> in the middle. Set a limit on the key at the provider also.

## Connect OpenRouter

1. Make a key at OpenRouter, with a limit in dollars.
2. Put the key in a password manager that has a command to read it. Do not write the key in `factory.yaml`.
3. Add the entry to `factory.yaml`, with your own command:

   ```yaml
   endpoints:
     openrouter:
       credential: { command: [secret-tool, lookup, service, openrouter] }
   ```

   Without `credential`, `ygg` reads the variable `OPENROUTER_API_KEY`.
4. Print the entry of the model that you want. The command sends no credential and costs nothing:

   ```bash
   ygg endpoint models openrouter | grep -B 1 -A 5 'as: qwen/qwen3.8-27b$'
   ```

5. Copy the entry below `models`. Name the model in a role:

   ```yaml
   roles:
     implementer: { agent: opencode, model: qwen3.8-27b }
   endpoints:
     openrouter:
       credential: { command: [secret-tool, lookup, service, openrouter] }
       models:
         qwen3.8-27b:
           as: qwen/qwen3.8-27b
           context: 262144
           output: 32768
           images: true
           efforts: [low, medium, off]
           price: { input: 0.06, output: 1.96, cache_read: 0.059 }
   ```

6. Do the steps of [Check the config](#check-the-config).

The role in this example has no `reasoning`, so `ygg` sends `medium`, the highest effort of the entry. These tokens cost
money. To pay for less, set `reasoning: low` on the role, or take `medium` out of `efforts`.

The figures are those of the public list on 2026-12-31, with a smaller `output`. A price is in dollars for one million
tokens.

These rules apply to the models at OpenRouter:

- Keep `efforts` in the entry of a DeepSeek model. In an earlier run, DeepSeek V4 Flash took its prompt for an empty
  message when no effort was sent.
- Keep `efforts` in the entry of a GPT-5 or Gemini 3 model. Without it, `ygg` refuses the model for OpenCode.
- Do not add `off` when the list does not have it. Some models always reason, and OpenRouter refuses the request.
- Do not use a name that lets OpenRouter choose, such as `openrouter/auto`, or a name with `:online` or `@preset/`.
  `ygg` refuses them.

## Connect a llama-server

1. Start the server on `127.0.0.1`, with a name for the model and a context:

   ```bash
   llama-server -m MODEL.gguf --alias glimmer-1.5-30b --host 127.0.0.1 --port 8080 --ctx-size 65536 --parallel 1
   ```

   Without `--alias`, the name of the model can be the path of its file. That path is then in the ledger.
2. Add the entry to `factory.yaml`:

   ```yaml
   endpoints:
     home:
       url: http://127.0.0.1:8080/v1
       paid: false
       private: true
   ```

3. Print the entries of its models:

   ```bash
   ygg endpoint models home
   ```

4. Copy the entry of the model below `home`. Write `output`, which no list has. Then name the model in a role:

   ```yaml
   roles:
     implementer: { agent: opencode, model: glimmer-1.5-30b }
   endpoints:
     home:
       url: http://127.0.0.1:8080/v1
       paid: false
       private: true
       models:
         glimmer-1.5-30b:
           as: glimmer-1.5-30b
           context: 65536
           output: 16384
   ```

5. If the model takes an effort, add `efforts`, such as `efforts: [low, high]`. Without `efforts`, `ygg` sends none.
   If the role has no `reasoning`, `ygg` sends the highest of the list, here `high`. An accepted request does not show
   that an effort works.
6. If the model reads pictures, add `images: true`.
7. Do the steps of [Check the config](#check-the-config).

These rules apply to every server of your own:

- `paid` is `true` when you do not write it. An endpoint with `paid: false` does not count towards a cap in dollars.
- `private: true` is your statement that the server keeps nothing. `ygg` cannot check it. A run with
  `privacy: strict` needs it.
- For a server on this machine, write `127.0.0.1` or `localhost` with `http`. `ygg` refuses `https` there, an IPv6
  address and another name of this machine.
- For a server in a container, publish its port on this machine. `ygg` refuses the addresses of the engine's networks.
- For a server on another machine, use `https`. A `credential` needs `https` there. Without a credential, `http` is
  possible, and `ygg doctor` warns of it. A run with `privacy: strict` refuses it.

## Connect vLLM

This connection is untested. The steps come from the documents of vLLM and from the form of its list.

1. Start the server with the parsers for your model. The documents of vLLM name them:

   ```bash
   vllm serve MODEL --served-model-name qwen3-8b --host 127.0.0.1 --port 8000 \
     --enable-auto-tool-choice --tool-call-parser PARSER --reasoning-parser PARSER
   ```

   Without the tool parser, the model cannot use tools, and a session can do no work. Use `--reasoning-parser` only for
   a model that reasons.
2. Add the entry `vllm`, with `url: http://127.0.0.1:8000/v1` and `paid: false`.
3. Print its models with `ygg endpoint models vllm`. The list of vLLM gives the context.
4. Copy the entry, and write `output`:

   ```yaml
   endpoints:
     vllm:
       url: http://127.0.0.1:8000/v1
       paid: false
       models:
         qwen3-8b:
           as: qwen3-8b
           context: 40960
           output: 8192
   ```

5. Do the steps of [Check the config](#check-the-config).

If vLLM has an `--api-key`, add a `credential` to the entry. `ygg` sends no credential for a list, so vLLM can refuse
to give it. Then write the entry of the model by hand.

## Connect Ollama

This connection is untested. The steps come from the documents of Ollama and from the form of its list.

1. Start the server with a context that is large enough. The documents of Ollama ask for 64000 tokens or more for
   coding tools. The default can be 4000 tokens on a small graphics card:

   ```bash
   OLLAMA_CONTEXT_LENGTH=64000 ollama serve
   ```

2. Add the entry `ollama`, with `url: http://127.0.0.1:11434/v1` and `paid: false`.
3. Print its models with `ygg endpoint models ollama`. The list of Ollama does not give the context.
4. Load the model with `ollama run NAME`, and read its context in the output of `ollama ps`.
5. Copy the entry, and write `context` and `output`:

   ```yaml
   endpoints:
     ollama:
       url: http://127.0.0.1:11434/v1
       paid: false
       models:
         qwen3-8b:
           as: qwen3:8b
           context: 64000
           output: 8192
   ```

6. Do the steps of [Check the config](#check-the-config).

> **Caution:** `context` must not be larger than what the server uses. `ygg` cannot compare the two for Ollama.

## Say where a run gets its models

1. Write the usual order in `factory.yaml`:

   ```yaml
   serve: { default: [home, claude] }
   ```

   Each step uses the first endpoint in the list that has its model. `ygg` uses no endpoint that is not in the list.
2. To change the order for one run, add the names: `ygg run --serve openrouter,claude`.
3. To put one step at another endpoint, write a run file, such as `split.yaml`, and add `--serve ./split.yaml`:

   ```yaml
   default: [home, claude]
   steps:
     implement-quality: openrouter
   ```

`--serve` takes the place of `serve` in `factory.yaml`. With no choice at all, a model must be at one endpoint only.

## Check the config

1. Run `ygg doctor` in the folder of a project. Correct each line that starts with `ERROR`, and read each `WARN`.
2. Add `--dry-run` to the command of your run. It prints a table and starts nothing.
3. In the table, make sure that these columns are correct for each step:

   - `SERVED AT` is the endpoint.
   - `EFFORT` is what `ygg` sends. `none sent` means that the server decides.
   - `BILLED BY USE` says whether the step counts toward the caps in dollars.

4. Load the model on a local server before you start the run.

Before the first session, a run sends one small request to each model that it uses. It waits five minutes at most for a
server that loads a model. After 15 seconds, the terminal says what `ygg` waits for.

## What is untested

- **OpenRouter and a llama-server in a run:** no run of `ygg` has reached one of them through the new gateway yet. Tests
  covered the config, and the requests of OpenCode and pi to each of them.
- **vLLM, Ollama and LM Studio:** no person or test connected them.
- **A model that is not loaded:** no test shows that the small request makes a server load it.
- **A server on this machine, where SELinux is enforced:** the gateway possibly cannot reach it. A Podman machine under
  WSL2 and macOS are untested also.
- **Models at OpenRouter that sign or encrypt their reasoning,** such as Claude, Gemini and GPT: the programs keep this
  reasoning in a test with a stand-in. No test used OpenRouter itself. The marks for the cache of Claude are the same.
- **An effort at a server of your own:** a server can ignore it and give no error.

## When something fails

A message names the endpoint, and never its address. Exit code 1 means that the run stopped, and exit code 4 that it is
paused. In both cases, correct the cause, and then run `ygg run resume`. A message with `This is a fault of the factory`
spent no attempt.

Before a run starts, or when it is taken up again:

| What you see | What to do |
| --- | --- |
| `credentials: gone`, `models: gone`, or `a model's name holds no place` | The config is from before endpoints. Write the lines that the message shows. |
| `these steps of the graph ... have no place` | Do what the message says for each step: add the endpoint to `--serve`, or add the model to an endpoint. |
| `its name leads to this machine` | Write `127.0.0.1` or `localhost` in `url`. For `claude` and `openrouter`, look at the resolver and the hosts file of this machine. |
| `its name leads to the network ... of the container engine` | Publish the port of the container on this machine. Write `localhost` and that port in `url`. |
| A message names `XDG_RUNTIME_DIR` | Start `ygg` in a session of your own user, or set the variable to a private folder of yours. |
| `the realm ... opens ... to a sandbox, which a run with a gateway reaches through the gateway alone` | Take the host out of `egress` in the realm. If no run needs the endpoint, you can take the endpoint out of `factory.yaml` instead. |
| `the gateway's image ... is not there` | Run the command in the message. |
| `it has no lists for this kind of endpoint` | This version of OpenCode or pi is not recorded for this kind of endpoint. Use the pinned version. A maintainer must record a new one, which costs about one cent at OpenRouter. |
| `The endpoint ... of the step ... is not as it was` | Read what changed. The run continues. If the new server is not the correct one, stop the run and correct the config. |

The small request, before the first session. Each message begins with `endpoints.NAME failed the small request`:

| What you see | Exit code | What to do |
| --- | --- | --- |
| `it answered 401, so it does not take the credential` | 1 | Replace the credential where the message says. |
| `it answered 402: the credit is used up` | 4 | Add credit at the provider. |
| `it answered 429, also after five minutes` | 4 | Wait, or use another endpoint: `ygg run resume ID --serve NAMES`. |
| `it answered 404` | 1 | Compare `as` in the entry with the list of `ygg endpoint models NAME`. Then examine the path in `url`. |
| `it answered 400` or `500`, and `It may not take the effort` | 1 | Set another `reasoning` as the message says. Then remove the wrong effort from `efforts`. |
| `it answered 503`, or `no answer came` | 1 | Make sure that the server runs. Load the model on it. |
| `it answered 200, and not with one whole answer` | 1 | Make sure that `url` is that of an OpenAI interface, usually with `/v1` at its end. |

A session, or for signed reasoning also the small request:

| What you see | What `ygg` does | What to do |
| --- | --- | --- |
| `the endpoint NAME answers this session with 402` | It pauses at once, with exit code 4. | Add credit at the provider. |
| the same with `429` | It tries again. When no try is left, it pauses with exit code 4. | Wait, or use another endpoint. |
| the same with `408` or `500` and above, or `the connection to the provider broke` | It tries again. When no try is left, it stops with exit code 1. | Look at the server and its log. |
| the same with another code, such as `400`, `403` or `404` | It stops with exit code 1. | Look at the log of the server. Examine the entry of the model. |
| `the endpoint NAME gave this session no answer. Look whether the server runs.` | It tries again. When no try is left, it stops with exit code 1. No attempt of a loop is spent. | Make sure that the server runs and has the model loaded. |
| `endpoints.NAME: the provider rejected the token (401), twice` | It ends all sessions and stops with exit code 1. | Replace the credential where the message says. |
| `answers with signed reasoning, which opencode does not send back there` | It ends the session and stops with exit code 1. | Take pi as the agent, or another model, at the key that the message names. |
| `the gateway refused ...` | It stops with exit code 1. | See [What to do about a message](README.md#what-to-do-about-a-message). |

`ygg` sees signed reasoning while the answer comes. So it can also end a session whose last answer has it, when the work of
that session was complete. The leaf then holds this work until the resume.

If `ygg run grade --config NEW` was killed, and `NEW` names another engine, run `ygg doctor --config NEW`. It finds what is
left there.

## At the switch

The switch is the update to the first `ygg` that has endpoints. That `ygg` refuses the old `factory.yaml`, and an older
`ygg` refuses the new one. Do the steps in this order. `WORK` is your work folder, `PROJECT` is the folder of a project, and
`ID` is the id of a run.

### Before the update

> **Caution:** Do not run `make sync` before the pull request that moves the pointers of `yggdrasil` is merged. It would
> get the new parts without the rest.

1. In each project, find the runs that are not complete:

   ```bash
   ygg doctor --project PROJECT --config WORK/factory.yaml
   ```

   Each run has a line with its status, such as `run ID: stopped`.
2. Finish each run that you can finish soon.
3. End the process of each run that waits. The run itself stays, and you can resume it after the switch:

   ```bash
   ygg run stop ID --project PROJECT
   ```

4. Make each redacted report that you need of an earlier run. The new `ygg` refuses it for a run from before the switch:

   ```bash
   ygg run report ID --redact --project PROJECT > report-ID.md
   ```

5. Finish the proof runs that you want to continue with `ygg-proof-run.sh --continue`. The new script refuses their folders.
6. Keep the old `ygg` and the old config. You need both if you must go back:

   ```bash
   cp -p "$(command -v ygg)" WORK/ygg-before
   cp -p WORK/factory.yaml WORK/factory.yaml.before-endpoints
   ```

### Update and write the config

1. Make sure that the pull request that moves the pointers of `yggdrasil` is merged.
2. In your clone of `yggdrasil`, get the new commits and build:

   ```bash
   git pull --ff-only
   make sync
   scripts/ygg-build.sh
   ```

   `make sync` prints a line `SKIPPED` for a submodule that it did not move. Correct that before you build. The build
   prints the path of `ygg` and the commits.
3. If you use the scripts of the company's repository, update that clone too. In `ygg-proof-run.sh` and
   `ygg-smoke-real.sh`, `--serve` takes the place of `--models`.
4. Let `ygg` print what the new config needs:

   ```bash
   ygg doctor --project PROJECT --config WORK/factory.yaml
   ```

   You see `ERROR` and `config`, and the lines that take the place of each old key.
5. In `factory.yaml`, write `endpoints`. Use the lines that you saw, and these rules:

   - A role with `claude-code` needs `claude: {}`, or `claude` with its `credential`.
   - The command of an old `credentials.<name>` goes to `endpoints.<name>.credential`, with no change.
   - For the models at OpenRouter, do the steps of [Connect OpenRouter](#connect-openrouter).
   - For a server that `ygg-models.sh` runs, copy what `scripts/ygg-models.sh endpoint` prints. The script is in the
     company's repository. It reads your list of models, and the server does not have to run.
   - For another server, do the steps of its section on this page.
6. In `roles`, write each model with no place: `openrouter/qwen/qwen3.8-27b` and `local/qwen3.8-27b` become `qwen3.8-27b`.
7. Move `images` and `price` of a role to the entry of its model.
8. Set the efforts. Before, a role without `reasoning` got `high`. Now it gets the highest effort that the entry of its
   model lists. List only the efforts that you want to pay for, or set `reasoning` on the role.
9. Remove the blocks `credentials` and `models`.
10. Write the usual order of your endpoints, such as `serve: { default: [home, claude] }`.
11. Do steps 5 to 9 for each other config that you use, such as the config of a run that you want to resume.

### Build the images and check

1. Build the images of the sandboxes and of the gateway:

   ```bash
   ygg sandbox build --all --config WORK/factory.yaml
   ```

   At the end you see `Built the gateway's image`, or `The gateway's image is there already`.
2. Start each local server and load the model, such as with `scripts/ygg-models.sh start` and
   `scripts/ygg-models.sh load NAME`. A run does not start the server.
3. Run `ygg doctor` again, as before. Continue only when no line starts with `ERROR`. Make sure that you see these lines:

   - `OK` and `gateway`, with `the image ... is there`.
   - `OK` for each credential, with the command or the variable that it comes from.
   - `OK` for each endpoint of yours, with `its list has the models of its entry`.
4. If a `WARN` says that a run refuses a realm, correct the realm. A realm that worked before can be refused now, because
   it opens the host of an endpoint. Take that host out of its `egress`.
5. Do steps 2 and 3 of [Check the config](#check-the-config) for your first run.
6. Start a small run, and look at it until it is done.

### Resume a run from before

A run of an older `ygg` recorded no endpoints. The first resume takes them from the config, or from `--serve`, and records
them.

1. Resume the run:

   ```bash
   ygg run resume ID --project PROJECT --config WORK/factory.yaml
   ```

2. Find the line `An older ygg started run ID and recorded no places. They come from ...`. Make sure that it has the
   correct endpoint for each step.
3. If an endpoint is wrong, stop the run. Then resume it with `--serve NAMES`.

If `ygg` says that the run needs the `ygg` from before your last build, finish it with `WORK/ygg-before` and the old config.

### Go back

1. Stop the runs that the new `ygg` started. Do not resume them with the old one.
2. Use the old `ygg` together with the old config:

   ```bash
   WORK/ygg-before run --config WORK/factory.yaml.before-endpoints --project PROJECT --graph GRAPH --brief FILE
   ```

Do not mix the two. The old `ygg` does not read the new config. If its images are gone, build them with
`WORK/ygg-before sandbox build --all` and the old config.
