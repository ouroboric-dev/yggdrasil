---
title: Endpoints
status: draft
date: 2026-12-31
related: [README.md, local-models.md, gateway-first-run.md, ../../2-engineering/changes/2026-12-29-model-endpoints/proposal.md, ../../2-engineering/changes/2026-12-29-model-endpoints/delta.md]
style: procedure
---

# Endpoints

> **Not in use yet.** This page is for the `ygg` of the change
> [model endpoints](../../2-engineering/changes/2026-12-29-model-endpoints/proposal.md). The `ygg` of today refuses the
> configs on this page. Until the switch, use [Operations](README.md) and [Local models](local-models.md).

This page is for the operator who connects `ygg` to the servers of the models. It gives the entry of each server in
`factory.yaml`, the checks, and what to do when something fails.

## What this is

- An **endpoint** is a server that answers for models. `factory.yaml` has one entry for each, under `endpoints`.
- `claude` and `openrouter` are known to `ygg`. You choose the name of every other endpoint.
- A role names an agent and a model. It does not say where the model is. `--serve` and `serve` say that.
- One gateway for each endpoint holds the credential. No session gets it.
- Claude Code needs the entry `claude: {}`. It has no `models`. Without `credential`, `ygg` reads the variable
  `CLAUDE_CODE_OAUTH_TOKEN`.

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
3. In the table, make sure that `SERVED AT` and `BILLED BY USE` are correct for each step.
4. Load the model on a local server before you start the run.

Before the first session, a run sends one small request to each model that it uses. It waits five minutes at most for a
server that loads a model.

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

| What you see | What to do |
| --- | --- |
| A step has no place | Add the endpoint that the message names to `--serve`, or add the model to an endpoint. |
| The name of an endpoint leads to this machine | Write `127.0.0.1` or `localhost` in `url`. |
| A message names `XDG_RUNTIME_DIR` | Start `ygg` in a session of your own user, where the system sets this variable. |
| No answer came in five minutes | Load the model on the server. Then start the run again. |
| A 400 or a 500 before the first session | Remove the effort that the message names from `efforts`, or choose another one. |
| OpenCode does not send the reasoning of a model back | Use pi as the agent, or another model. Then run `ygg run resume`. |
| A resume says that a server changed | Make sure that the new server is the correct one. The run continues on it. |
| The gateway has no list for a new version of OpenCode or pi | Use the pinned version. A maintainer must record the new one, which costs about one cent at OpenRouter. |
| `ygg run grade --config NEW` was killed, and `NEW` names another engine | Run `ygg doctor --config NEW`. It finds what is left there. |

## At the switch

This is an outline. The parts of `ygg` that it needs are not complete, and the commands can change.

1. Finish or end each run that waits or is paused, with the `ygg` of before.
2. Make each redacted report that you need of an earlier run, with `ygg run report --redact`. The new `ygg` refuses it for
   a run from before the switch.
3. Make a copy of `factory.yaml`. You need it if you must go back.
4. Wait until the pull request that moves the pointers of this repository is merged. Do not run `make sync` before that.
5. Run `make sync`, and build the new `ygg`.
6. Run `ygg doctor`. It prints the new lines for the old `credentials` and `models` blocks.
7. Write the lines in `factory.yaml`, and remove the old blocks.
8. Build the images with `ygg sandbox build --all`.
9. Run `ygg doctor` again. Continue only when no line starts with `ERROR`.
10. Do steps 2 and 3 of [Check the config](#check-the-config) for your first run.

To go back, use the `ygg` of before together with the copy of `factory.yaml`. The old `ygg` does not read the new
config.
