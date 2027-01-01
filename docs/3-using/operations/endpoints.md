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
- **The realms.** A run refuses a realm that opens the host of an endpoint in your `factory.yaml`. It refuses
  `openrouter.ai` and `api.anthropic.com` also when your `factory.yaml` has neither endpoint. Each realm that the project pins
  counts, also one that this run does not use. This is so at each start and each resume, also when no step uses that endpoint,
  or only completed steps do. `ygg` asks for no credential before this check. `ygg doctor` warns of such a realm.
- **The key of the marks.** `ygg` keeps a file `endpoint-marks.key` beside the spend journal. Do not remove it. Without it,
  a resume cannot tell whether a server changed.

The commands use the `factory.yaml` of your work folder. To use another file, add `--config FILE`.

## Before you start

You need a work folder with a `factory.yaml`, the images, and a project. If you have none of them, do these first:

- [Set up a Linux host](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/2-engineering/host-setup.md#procedure) makes the work folder with `ygg init`, writes the `sandbox` section and builds the
  images of the sandboxes and of the gateway.
- [The first factory.yaml](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/2-engineering/host-setup.md#the-first-factoryyaml) shows a whole file, with the caps in `budget`.
- A project is a git repository with an `umbrella.yaml` in its top folder. See
  [What the factory requires of a project](../explanation/what-the-factory-requires-of-a-project.md). Run `ygg doctor` and `ygg run` in the folder of a
  project, or add `--project FOLDER`.

Then:

1. Keep `factory.yaml` out of every git repository. `ygg` refuses `endpoints` in a file of a git work tree. A
   `factory.yaml` that is committed in a project can have scripted roles only.
2. Make sure that `factory.yaml` has a `sandbox` section. Every agent but `scripted` runs only in a sandbox.
3. Make sure that `budget` has caps for `tokens` and `turns`, for each run and each day. Add `usd` to both when a run
   can use a paid endpoint.

> **Caution:** A session can pass a cap in dollars. `ygg` checks the caps between sessions, and does not stop a session
> in the middle. Set a limit on the key at the provider also.
>
> **Caution:** Some servers do not report how many tokens they used. At an endpoint with `paid: false`, no cap in tokens
> or in dollars holds the sessions of such a server.

For such a server, set these limits:

- `turns` in `budget`, for each run and each day. `ygg` counts the turns that the agent reports, and not the server.
- `timeout` and `max_turns` of the step, and `attempts` of the loop, if the graph is your own.

To see whether a server reports its tokens, do a small run. Then run `ygg view metrics ID`. The run has 0 tokens when
neither the server nor the agent reported any.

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

   Without `--alias`, the name of the model can be the path of its file. That path is then in the ledger. `ygg doctor`
   gives a `WARN` for a name that is clearly a path, such as `/srv/models/x.gguf`, and a redacted report hides it. The report
   also hides a name that has only the slashes of a path, two or more, such as `accounts/x/models/y`. For that name
   `ygg doctor` gives an `OK` line, `it has the form of a file's path`. If it is the server's own name for the model, do nothing.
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

If vLLM has an `--api-key`, add a `credential` to the entry. The key needs at least 20 printable ASCII characters and no space:
`ygg` refuses a shorter one. This is so for `llama-server` too. `ygg` sends no credential for a list, so vLLM can refuse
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

## Set how long a server may be silent

`ygg` ends a session of `opencode` or `pi` that prints nothing for 5 minutes. A `claude-code` session has no such limit, unless
you set `inactivity`. A slow server can need more time. Set `inactivity` on its endpoint, from `30s` to `1h`:

```yaml
endpoints:
  home:
    inactivity: 20m
```

What the time must cover:

| Agent | The time must be longer than |
| --- | --- |
| `opencode` | the longest answer, since `opencode` prints a part of an answer only when it is complete. Also the longest tool call, such as a full test run, with the time to write the call. `opencode` prints a tool call only when it has ended |
| `pi` | the time to the first piece of an answer. The time of a tool does not count |

For both, add the time that a request waits for other requests. A server with one slot, such as `--parallel 1`, answers one
request at a time. When two sessions ask at once, the second one hears nothing until the answer to the first is complete.

To find a value:

1. Set a long value for one run, such as `inactivity: 1h`.
2. After the run, find the two speeds of the server, in tokens for each second. `llama-server` writes them in its log for each
   request: `prompt eval time` is for reading, and `eval time` is for writing.
3. Calculate the reading time: divide the largest prompt that you expect by the speed for reading.
4. Calculate the writing time: divide `output` of the model's entry by the speed for writing.
5. Calculate the time of one session:

   - For `pi`, take the reading time.
   - For `opencode`, add the reading time, the writing time and the time of the longest tool call.

6. If the server has fewer slots than sessions that ask at once, add the reading time and the writing time once for each
   session that can be in front.
7. Add some time, and write the result as `inactivity`.

For example, a server with one slot reads 500 tokens and writes 20 tokens each second. A prompt of 60000 tokens takes
2 minutes, and an answer of 16384 tokens takes 14 minutes:

| Agent | One session at a time | Two sessions at a time |
| --- | --- | --- |
| `pi` | 2 minutes: the default is sufficient | 2 + 16 = 18 minutes: `20m` |
| `opencode`, with short tool calls | 2 + 14 = 16 minutes: `20m` | 16 + 16 = 32 minutes: `40m` |
| `opencode`, with a test run of 25 minutes | 2 + 14 + 25 = 41 minutes: `45m` | 41 + 16 = 57 minutes: `1h` |

If the result is more than `1h`, do one of these:

- Make `output` in the entry of the model smaller.
- Give the server more slots, such as `--parallel 2` for `llama-server`. The slots divide the context, so make `--ctx-size`
  larger by the same factor. Each answer is slower when the slots work at the same time.
- Let fewer sessions ask at once. Sessions run at the same time in a step with `parallel` above 1, in a loop with more than one
  reviewer, and in two runs that use the same server. Set `parallel: 1` in a graph of your own, put one reviewer at another
  endpoint, or start the second run later.

The `timeout` of the step still ends a session that takes too long in total.

At `claude`, a longer `inactivity` does not make Claude Code wait longer for an answer. By
[its own documentation](https://code.claude.com/docs/en/network-config#streaming-idle-watchdogs), Claude Code gives up a
request after about five minutes of silence.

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

4. If `ygg doctor` says that the gateway's image is not there, run the command in its message.
5. Load the model on a local server before you start the run.

Before the first session, a run sends one small request to each model that it uses. It waits five minutes at most for a
server that loads a model. After an error of 500 or above, or a broken connection, it asks again
after 5, 10 and 20 seconds, and says so with `ygg asks again in 5s`. After 15 seconds, the terminal says what `ygg` waits for.

## What is untested

- **OpenRouter in a run:** no run of `ygg` has reached it through the new gateway yet. Tests covered the config, and the
  requests of OpenCode and pi to it.
- **A llama-server on a graphics card:** a session of OpenCode got a whole answer from a real `llama-server` with a small
  model on the processor. No run reached one on a graphics card, such as the server of `ygg-models.sh`, and no run with pi
  reached a real `llama-server`.
- **vLLM, Ollama and LM Studio:** no person or test connected them.
- **A model that is not loaded:** no test shows that the small request makes a server load it.
- **A server on this machine, where SELinux is enforced:** the gateway possibly cannot reach it. A Podman machine under
  WSL2 and macOS are untested also.
- **Models at OpenRouter that sign or encrypt their reasoning,** such as Claude, Gemini and GPT: the programs keep this
  reasoning in a test with a stand-in. No test used OpenRouter itself. The marks for the cache of Claude are the same.
- **Another endpoint in the middle of a run:** `ygg run resume --serve` moved a run that was at an approval point. No test on
  an engine moved one between two of its tasks.
- **The model server after going back:** no person started a real one with the old `ygg`, as step 6 of [Go back](#go-back) does.
- **An effort at a server of your own:** a server can ignore it and give no error.

## When something fails

A message names the endpoint, and never its address. Exit code 1 means that the run stopped, and exit code 4 that it is
paused. In both cases, correct the cause, and then run `ygg run resume`. A message with `This is a fault of the factory`
spent no attempt. The tables have the messages that need more than they say. For another message, do what it says.

Before a run starts, or when it is taken up again:

| What you see | What to do |
| --- | --- |
| `credentials: gone`, `models: gone`, or `a model's name holds no place` | The config is from before endpoints. Write the lines that the message shows. |
| `these steps of the graph ... have no place` | Do what the message says for each step: add the endpoint to `--serve`, or add the model to an endpoint. |
| `its name leads to this machine` | Write `127.0.0.1` or `localhost` in `url`. For `claude` and `openrouter`, look at the resolver and the hosts file of this machine. |
| `its name leads to the network ... of the container engine` | Publish the port of the container on this machine. Write `localhost` and that port in `url`. |
| A message names `XDG_RUNTIME_DIR` | Start `ygg` in a session of your own user, or set the variable to a private folder of yours. |
| `the realm ... opens ... to a sandbox, which a run with a gateway reaches through the gateway alone` | Take the host out of `egress` in the realm. If the host is that of a server of your own, and no run needs it, you can take its endpoint out of `factory.yaml` instead. For `openrouter.ai` and `api.anthropic.com` that does not help. The realm can be one that this run does not use. If the message ends with `start a new run: this one goes on with what it kept`, a resume keeps the old realm. Then take the host out and start a new run. |
| `the gateway's image ... is not there` | Run the command in the message. |
| `its credential is not a token: it needs at least 20 printable ASCII characters and no space` | Give the server a longer key. If the key is long enough, look at what the command of the credential prints. |
| `its name could not be looked up on this machine`, or `its name has no IPv4 address` | Compare the host in `url` with the name of the server. Look at the network and the resolver of this machine. A gateway uses IPv4 only. |
| `its name leads to a link-local address` | Give the server an ordinary address in its network, and write that one or its name in `url`. |
| `it has no lists for this kind of endpoint` | This version of OpenCode or pi is not recorded for this kind of endpoint. Use the pinned version. A maintainer must record a new one, which costs about one cent at OpenRouter. |
| `The endpoint ... of the step ... is not as it was` | Read what changed. The run continues. If the new server is not the correct one, stop the run and correct the config. |

The small request, before the first session. Each message begins with `endpoints.NAME failed the small request`:

| What you see | Exit code | What to do |
| --- | --- | --- |
| `it answered 401, so it does not take the credential` | 1 | Replace the credential where the message says. |
| `it answered 402: the credit is used up` | 4 | Add credit at the provider. |
| `it answered 429, also after five minutes` | 4 | Wait, or use another endpoint: `ygg run resume ID --serve NAMES`. |
| `it answered 404` | 1 | Compare `as` in the entry with the list of `ygg endpoint models NAME`. Then examine the path in `url`. |
| `it answered 403`, `400` with no word on the effort, or another code that is not here | 1 | Make sure that the credential may use this model. Compare `as` with the name on the server. Then look at the log of the server. |
| `its answer holds the error N`, or `its answer holds an error with no code` | 1 | The server began an answer and then failed. For `N`, do what the row of that code says. With no code, do what the row of `500` says. |
| `it answered 400` or `500`, and `It may not take the effort` | 1 | Set another `reasoning` as the message says. Then remove the wrong effort from `efforts`. |
| `it answered 500` or above, `at the last of 4 tries`, and `Such a fault can pass by itself: try again later` | 1 | Wait, and then run `ygg run resume ID`. If it comes again, look at the server and its log. |
| `it answered 503`, or `no answer came` | 1 | Make sure that the server runs. Load the model on it. `ygg` waits five minutes for a server that is silent, and does not ask it again. |
| `it answered 200, and not with one whole answer`, and for a server of your own `The url of endpoints.NAME may be wrong` | 1 | Make sure that `url` is that of an OpenAI interface, usually with `/v1` at its end. If it is, look at the log of the server. |

A session, or for signed reasoning also the small request. Before each new try, the terminal says why and when: `the session
... failed for a reason that is not the agent's: ... ygg tries it again in 5s (try 2 of 4)`. You do not have to do anything then.

| What you see | What `ygg` does | What to do |
| --- | --- | --- |
| `the endpoint NAME answers this session with 402` | It pauses at once, with exit code 4. | Add credit at the provider. |
| the same with `429` | It tries again. When no try is left, it pauses with exit code 4. | Wait, or use another endpoint. |
| the same with `408` or `500` and above, or `the connection to the provider broke` | It tries again. When no try is left, it stops with exit code 1. | Look at the server and its log. |
| `answers this session with 401, and the gateway's own request did not confirm that the credential is rejected` | It stops with exit code 1. | Make sure that the credential may use this model. Look at the log of the server. |
| the same with `the error N inside its answer`, or `an error with no code inside its answer` | It does what the row of `N` says. With no code, it does what the row of `500` says. | Do what that row says. |
| the same with another code, such as `400`, `403` or `404` | It stops with exit code 1. | Look at the log of the server. Examine the entry of the model. |
| `the endpoint NAME gave this session no answer. Look whether the server runs.` | It tries again. When no try is left, it stops with exit code 1. No attempt of a loop is spent. | Make sure that the server runs and has the model loaded. |
| `the endpoint NAME gave no answer to a request of this session, which was ended for its silence. Look whether the server runs. One that is only slow needs a longer endpoints.NAME.inactivity.` | It tries again. When no try is left, it stops with exit code 1. No attempt of a loop is spent. | Look at the server. If it was only slow, [set a longer `inactivity`](#set-how-long-a-server-may-be-silent). |
| `no output for 5m0s: the session was ended as stalled` | The attempt is spent. At an endpoint other than `claude`, no request was without an answer: a tool ran for a long time, the server wrote slowly, or the program did nothing. When the gateway ended at that time, or did not report in time, you see that message instead, and no attempt is spent. | [Set a longer `inactivity`](#set-how-long-a-server-may-be-silent). |
| a session that was ended for its silence, with the message for `402`, `429`, `500` and above, or a broken connection | It does what the row of that answer says. The program was waiting to ask again. | Do what that row says. |
| `endpoints.NAME: the provider rejected the token (401), twice` | It ends all sessions and stops with exit code 1. | Replace the credential where the message says. |
| `answers with signed reasoning, which opencode does not send back there` | It ends the session and stops with exit code 1. | Take pi as the agent, or another model, at the key that the message names. |
| `the gateway of NAME refused ...` | It stops with exit code 1. | See [What to do about a message](README.md#what-to-do-about-a-message). |

When a gateway ended, `ygg` starts it again. A request can have been open at that moment, and `ygg` cannot know what it cost:

| What you see | What it means | What to do |
| --- | --- | --- |
| `the gateway of endpoints.NAME ended while the session ... ran, or gave no report. A request may have been open then, and ygg counts $X for it, which is nearly always too much` | `ygg` added one request to the cost, as an estimate. The ledger has the same line. At an endpoint with `paid: false`, the line ends with `Nothing is billed for it there`, and no cap in dollars counts it. | Nothing. If you need the real cost at a paid endpoint, look at the provider's page. |
| `the per-run cap is reached: $X spent of $Y. This run counted $Z for requests that may have been open when a gateway ended.` | The run stops at an approval point, with exit code 3. `$Z` is the part that is such an estimate. | Compare `$X` with the provider's page. If the real cost is lower, raise `usd` in the config of the run, and answer with the command that the stop prints. |
| `the gateway of NAME ended N times in M minutes` | The run stops with exit code 1. | Run `ygg doctor`. Then run the command in the message. |

`ygg` marks each cost that has an estimate in it. An estimate can also come from a price in the config, when the server gives
no cost. What a paid endpoint billed has a mark of its own: a sum that a provider reported is not an estimate because of another
cost beside it. The small requests before the first session are a part of the run's cost, and of no role and no session:

| Where | What you see |
| --- | --- |
| `ygg view status ID` | `(estimated)` after the cost. In the line of the caps, `(estimated)` before `billed` |
| The page of an escalation | `(estimated)` after the cost |
| `ygg view metrics ID` | `$X of it estimated` in the line `cost:`. For a task, a role and the line `small requests:`, `(estimated)` after a cost that is all an estimate, and `, $X of it estimated` after one that is so in part. `(estimated)` before `billed` when that part has an estimate in it |
| `ygg view metrics FIRST..LAST` | `~` before the cost, and before the billed part when that is an estimate too |
| `ygg view metrics --compare A B` | a line `estimated:` with the dollars of each run |

An endpoint that only completed steps use does not stop a run. But `ygg` refuses a realm that opens its host, as it does for
each other endpoint:

| What you see | What `ygg` does | What to do |
| --- | --- | --- |
| `endpoints.NAME is not open: ... Only steps that are done use it, so the run goes on` | It says this once, and continues. The cause can be that the endpoint `changed since the run began to wait`: `ygg` asked for its credential with the config of before. | Nothing, if no work goes back to these steps. |
| `the step STEP has work again, and endpoints.NAME, where it runs, is not open` | It stops with exit code 1, and spends no attempt. | Correct the cause that the message names. Then run the command in the message. Do not give your rejection again, since `ygg` recorded it. To use another endpoint, add `--serve NAMES` to the command. |

`ygg` sees signed reasoning while the answer comes. So it can also end a session whose last answer has it, when the work of
that session was complete. The leaf then holds this work until the resume.

If `ygg` was killed, containers and networks of its gateways and sandboxes can stay. `ygg doctor` names them, also a network of
a sandbox that has no container any more: `left the sandbox network ..., with no container`. To remove them, run the `ygg run
clean` command that it prints, first without `--apply` to see the plan, and then with it.

If `ygg run grade --config NEW` was killed, and `NEW` names another engine, run `ygg doctor --config NEW`. It finds what is
left there.

## At the switch

The switch is the update to the first `ygg` that has endpoints. That `ygg` refuses the old `factory.yaml`, and an older
`ygg` refuses the new one. Do the steps in this order, in one terminal.

Use bash or zsh. Set these names first. Use your own paths, and write each path in full, from `/`:

- `WORK` is your work folder, which has `factory.yaml`.
- `PROJECT` is the folder of a project.
- `YGGDRASIL` is your clone of `yggdrasil`.
- `OUROBORIC` is your clone of the company's repository. If you do not use its scripts, leave `OUROBORIC` out of both lines.

```bash
WORK=/path/to/work
PROJECT=/path/to/project
YGGDRASIL=/path/to/yggdrasil
OUROBORIC=/path/to/ouroboric
CONFIG="$WORK/factory.yaml"
: "${WORK:?}" "${PROJECT:?}" "${YGGDRASIL:?}" "${OUROBORIC:?}" "${CONFIG:?}"
```

The last line prints nothing when each name has a value. If it prints the name of one, set that name and run the block
again. Do not continue before that.

The scripts of the company's repository find their helpers in its folder `products/yggdrasil/scripts`. If your clone does not
have that folder, because you did not check out the submodule, run this line too:

```bash
export YGG_SCRIPTS="$YGGDRASIL/scripts"
```

If you start `ygg` through `ygg-engine.sh`, do it here too. In place of `ygg`, write
`"$YGGDRASIL/scripts/ygg-engine.sh" run --folder "$WORK" -- ygg`. Where a command begins with the path of a program, such as
`"$WORK/ygg-before"`, write that path after `--` in place of `ygg`.

### Before the update

> **Caution:** Do not run `make sync` before the pull request that moves the pointers of `yggdrasil` is merged. It would
> get the new parts without the rest.

1. Find the runs that are not complete. Do steps 1 to 4 for each of your projects:

   ```bash
   ygg doctor --project "$PROJECT" --config "$CONFIG"
   ```

   Each run has a line with its id and its status, such as `OK    run 20261224-101500-a1b2c3: stopped`. A run that is
   `done` needs nothing.
2. Write down the id of a run that is not complete, and look at it:

   ```bash
   ID=20261224-101500-a1b2c3
   ygg view status "$ID" --project "$PROJECT"
   ```

   If you can finish the run soon, finish it:

   - If the output has a line `waiting:`, the run is at an approval point. `GATE` is the first name in that line:
     in `waiting:  spec-gate (spec-approval)` it is `spec-gate`. `CODE` is the value of the line `seen:`. Accept the work with the first command, or send it back with the second one:

     ```bash
     ygg run approve "$ID" GATE --seen CODE --project "$PROJECT"
     ygg run reject "$ID" GATE --seen CODE --reason "..." --project "$PROJECT"
     ```

   - If the run stopped for another reason, or failed, correct the cause. Then resume it:

     ```bash
     ygg run resume "$ID" --project "$PROJECT"
     ```

3. If the output has a line `waits:`, end the process that waits. The run itself stays, and you can resume it after the
   switch:

   ```bash
   ygg run stop "$ID" --project "$PROJECT"
   ```

   If a run works in a terminal, press Ctrl-C there. A run that has stopped needs no command.
4. Make each redacted report that you need of an earlier run. The new `ygg` refuses it for a run from before the switch, with
   exit code 2 and the words `is from before endpoints`. The old `ygg` cannot make it either when the new one has resumed the
   run or taken an answer for it:

   ```bash
   ygg run report "$ID" --redact --project "$PROJECT" > "$WORK/report-$ID.md"
   ```

5. Finish the proof runs that you want to continue with `ygg-proof-run.sh --continue`. The new script refuses their folders.
6. Keep the old `ygg`. You need it if you must go back:

   ```bash
   cp -p "$(command -v ygg)" "$WORK/ygg-before"
   ```

7. Keep each config that you will change for the new `ygg`, not `factory.yaml` alone. A run can have a config of its own. In
   place of `/path/to/other.yaml`, write the paths of your other configs, or leave it out if you have none:

   ```bash
   for config in "$CONFIG" /path/to/other.yaml; do
     [ -e "$config.before-endpoints" ] || cp -p "$config" "$config.before-endpoints"
   done
   ```

   Each copy is beside its config, with `.before-endpoints` after the name. A second run of these lines changes no copy.

### Update `ygg`

1. Make sure that the pull request that moves the pointers of `yggdrasil` is merged.
2. Get the new commits:

   ```bash
   cd "$YGGDRASIL"
   git switch main
   git pull --ff-only
   make sync
   ```

   Each submodule has a line that begins with `updated` or `already`. If a line begins with `SKIPPED`, correct what it
   says and run `make sync` again.
3. Build:

   ```bash
   scripts/ygg-build.sh
   ```

   It prints the path of `ygg` and the commits.
4. If you use the scripts of the company's repository, update that clone too:

   ```bash
   cd "$OUROBORIC"
   git switch main
   git pull --ff-only
   make sync
   ```

   In `ygg-proof-run.sh` and `ygg-smoke-real.sh`, `--serve` takes the place of `--models`.

### Write the config

This is an example of a whole change. The old lines:

```yaml
credentials:
  claude: { command: [secret-tool, lookup, service, claude] }
  openrouter: { command: [secret-tool, lookup, service, openrouter] }
models:
  file: /path/to/models.yaml
roles:
  planner: { agent: claude-code, model: sonnet }
  implementer: { agent: opencode, model: local/glimmer-1.5-30b }
  reviewer: { agent: opencode, model: openrouter/qwen/qwen3.8-27b, images: true }
```

The new lines:

```yaml
roles:
  planner: { agent: claude-code, model: sonnet }
  implementer: { agent: opencode, model: glimmer-1.5-30b }
  reviewer: { agent: opencode, model: qwen3.8-27b, reasoning: medium }
serve: { default: [home, claude, openrouter] }
endpoints:
  claude:
    credential: { command: [secret-tool, lookup, service, claude] }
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
  home:
    url: http://127.0.0.1:8088/v1
    paid: false
    private: true
    models:
      glimmer-1.5-30b:
        context: 65536
        output: 16384
```

1. Look at what the new `ygg` says of your old config:

   ```bash
   ygg endpoint models openrouter --config "$CONFIG"
   ```

   It refuses the file, and prints the lines that take the place of each old key. `ygg doctor` says the same.
2. Open `factory.yaml` in an editor. Do steps 3 to 7 before you save it. While an old key is there, each command of `ygg`
   refuses the file.
3. Add `endpoints`. Write each command of `credentials.<name>` at `endpoints.<name>.credential`, with no change. If you have
   no such command, write `claude: {}` and `openrouter: {}`. `ygg` then reads the same variables as before.
4. If a role had a model at `local/`, add an endpoint `home` with its `url`, `paid: false` and `private: true`.
5. Remove the blocks `credentials` and `models`.
6. In `roles`, write each model with no place. `openrouter/qwen/qwen3.8-27b` and `local/qwen3.8-27b` both become
   `qwen3.8-27b`.
7. Remove `images` and `price` from each role. Write them down for the entry of the model.
8. Save the file. Then print the entries of the models at OpenRouter that your roles use:

   ```bash
   ygg endpoint models openrouter --config "$CONFIG" | grep -B 1 -A 5 'as: qwen/qwen3.8-27b$'
   ```

9. Print the entries of the models of your own server. For a server that `ygg-models.sh` runs, use the first command. It
   reads your list of models, and the server does not have to run. It needs `uv`, and the first time also the network, to get
   PyYAML. For another server, start the server, and then use the
   second one:

   ```bash
   "$OUROBORIC/scripts/ygg-models.sh" --folder "$WORK" endpoint
   ygg endpoint models home --config "$CONFIG"
   ```

10. Copy the entries that you need below `models` of their endpoint. Write each value that is `missing`. A key with no value
    is refused.
11. Set the efforts. Before, a role without `reasoning` got `high`. Now it gets the highest effort that the entry of its
    model lists. List only the efforts that you want to pay for, or set `reasoning` on the role.
12. Write the usual order of your endpoints in `serve`, as the example shows.
13. If one model is at two endpoints, each step uses the first one in `serve`. To put one step at the other endpoint, use a
    [run file](#say-where-a-run-gets-its-models).
14. Do steps 2 to 13 for each other config that you use, such as the config of a run that you want to resume. Make
    sure first that its copy from [Before the update](#before-the-update), step 7, is there.

### Build the images and check

1. Build the images of the sandboxes and of the gateway:

   ```bash
   ygg sandbox build --all --config "$CONFIG"
   ```

   At the end you see `Built the gateway's image:`, or `The gateway's image is there already:`. If your config has no
   `realms`, `ygg` refuses `--all`. Then name each realm: `--realm /path/to/realm`.
2. Start each local server and load the model. A run does not start the server. For `ygg-models.sh`:

   ```bash
   "$OUROBORIC/scripts/ygg-models.sh" --folder "$WORK" start
   "$OUROBORIC/scripts/ygg-models.sh" --folder "$WORK" load glimmer-1.5-30b
   ```

3. Check the config and this machine:

   ```bash
   ygg doctor --project "$PROJECT" --config "$CONFIG"
   ```

   Continue only when no line begins with `ERROR`. Make sure that you see these lines:

   - `OK    config:` with the path of your config.
   - `OK    gateway: the image ... is there`.
   - `OK    endpoints.<name>.credential: from the command ...`, or `from the environment`, for each credential that a role
     needs.
   - `OK    endpoints.<name>: its list has the models of its entry` for each endpoint but `claude`. For `claude` you see
     `SKIP`, since `ygg` sends no credential for a list.
4. Read each `WARN`. If one says that a run with a gateway refuses a realm, correct the realm. A realm that worked before can
   be refused now, because it opens the host of an endpoint. Take that host out of its `egress`.
5. Print the table of your first run. `GRAPH` is the graph, `BRIEF` is the file and `DESIGN` is the folder with the design that
   you give a run today. `voluspa/software` needs a design. If your graph has none, leave `--design` out. Add the other options
   that you use today:

   ```bash
   GRAPH=voluspa/software
   BRIEF=/path/to/brief.md
   DESIGN=/path/to/design
   ygg run --project "$PROJECT" --config "$CONFIG" --graph "$GRAPH" --brief "$BRIEF" --design "$DESIGN" --dry-run
   ```

   Make sure that `SERVED AT`, `EFFORT` and `BILLED BY USE` are correct for each step. The table does not show whether the brief
   and the design are correct, or whether one is missing. The run itself checks them when it starts.
6. Start a small run with the same command, without `--dry-run`. Look at it until it is done.

### Resume a run from before

> **Caution:** You cannot undo this. After the new `ygg` resumed a run, or took an answer for it, the old `ygg` refuses that
> run. An answer is `ygg run approve`, `ygg run reject` or `ygg run retry`, also when the old `ygg` printed the command. If you
> possibly want to go back, finish the run with the old `ygg` before the update. Or do not resume or answer it until you are
> sure.

A run of an older `ygg` recorded no endpoints. The first resume or answer takes them from the config and records them. Only a
resume can take them from `--serve`. Thus resume the run before you answer it.

1. Set the names again. A new terminal does not have them. Use your own paths. If the run has a config of its own, write its
   path at `CONFIG`. `ID` is the id of the run. `YGGDRASIL` is for a start through
   `ygg-engine.sh`, as [At the switch](#at-the-switch) shows. If you do not use that, leave `YGGDRASIL` out of both lines:

   ```bash
   WORK=/path/to/work
   PROJECT=/path/to/project
   YGGDRASIL=/path/to/yggdrasil
   CONFIG="$WORK/factory.yaml"
   ID=20261224-101500-a1b2c3
   : "${WORK:?}" "${PROJECT:?}" "${YGGDRASIL:?}" "${CONFIG:?}" "${ID:?}"
   ```

   The last line prints nothing when each name has a value. If it prints the name of one, set that name and do this step
   again. Do not continue before that.
2. Resume the run:

   ```bash
   ygg run resume "$ID" --project "$PROJECT" --config "$CONFIG"
   ```

3. Find the line `An older ygg started run ID and recorded no places. They come from ...`. Make sure that it has the
   correct endpoint for each step. If the run is at an approval point, the resume only shows that point again. Give your answer
   with `ygg run approve` or `ygg run reject`.
4. If an endpoint is wrong, press Ctrl-C. Then resume the run with the endpoints that you want:

   ```bash
   ygg run resume "$ID" --project "$PROJECT" --config "$CONFIG" --serve claude,openrouter
   ```

If `ygg` says that the run needs the `ygg` from before your last build, or refuses its realm because it opens the host of an
endpoint, finish the run with the old one:

```bash
"$WORK/ygg-before" run resume "$ID" --project "$PROJECT" --config "$CONFIG.before-endpoints"
```

### Go back

After these steps you have two programs, and each old config is in its place again. Each program continues its own runs only:

| Run | Program | Config |
| --- | --- | --- |
| The old `ygg` started it, and the new one did not resume it or take an answer for it | `"$WORK/ygg-before"` | `"$CONFIG"` |
| The new `ygg` started it, resumed it or took an answer for it | `"$WORK/ygg-endpoints"` | `"$CONFIG.endpoints"` |

For a run that has a config of its own, set `CONFIG` to the path of that config before its command.

> **Caution:** Both programs print commands that begin with `ygg`, such as `ygg run resume ...`. A plain `ygg` is still the new
> one. If you use it for a run of the old one, the old one possibly cannot continue that run. In each printed command, write
> the path of the correct program in place of `ygg`, and add `--project` and `--config`.
>
> **Caution:** Do not use `ygg-proof-run.sh` or another script that starts `ygg` for the old `ygg`. The scripts are from
> the update too, and they start the new one. Only `ygg-models.sh` can work with the old one, as step 6 shows.
>
> **Caution:** Do not run `make sync` while you need the old `ygg`. It also moves the libraries and the realms, which the old
> config reads from the same clone. The old `ygg` can refuse a later version of them.

1. Set the names again. A new terminal does not have them. Use your own paths. `GRAPH`, `BRIEF` and `DESIGN` are for new runs.
   If your graph needs no design, leave `DESIGN` out of both lines. Do the same with `OUROBORIC` if you do not use
   `ygg-models.sh`, and with `YGGDRASIL` if you do not start `ygg` through `ygg-engine.sh`:

   ```bash
   WORK=/path/to/work
   PROJECT=/path/to/project
   YGGDRASIL=/path/to/yggdrasil
   OUROBORIC=/path/to/ouroboric
   CONFIG="$WORK/factory.yaml"
   GRAPH=voluspa/software
   BRIEF=/path/to/brief.md
   DESIGN=/path/to/design
   : "${WORK:?}" "${PROJECT:?}" "${YGGDRASIL:?}" "${OUROBORIC:?}" "${CONFIG:?}" "${GRAPH:?}" "${BRIEF:?}" "${DESIGN:?}"
   ```

   The last line prints nothing when each name has a value. If it prints the name of one, set that name and do this step
   again. Do not continue before that.

   The scripts of the company's repository find their helpers in its folder `products/yggdrasil/scripts`. If your clone does not
   have that folder, because you did not check out the submodule, run this line too:

   ```bash
   export YGG_SCRIPTS="$YGGDRASIL/scripts"
   ```

2. Keep the new `ygg` and each new config. Name the same configs as in [Before the update](#before-the-update), step 7:

   ```bash
   cp -p "$(command -v ygg)" "$WORK/ygg-endpoints"
   for config in "$CONFIG" /path/to/other.yaml; do
     [ -e "$config.endpoints" ] || cp -p "$config" "$config.endpoints"
   done
   ```

3. End the runs of the new `ygg` that work or wait now:

   - If a run works in a terminal, press Ctrl-C there.
   - If a run waits, which `ygg view status` shows with a line `waits:`, stop it. Set `ID` to the id of the run:

     ```bash
     ID=20261224-101500-a1b2c3
     "$WORK/ygg-endpoints" run stop "$ID" --project "$PROJECT"
     ```

   A run that has stopped needs no command.
4. Make sure that each config of step 2 has a copy that ends in `.endpoints`. Then put each old config back:

   ```bash
   for config in "$CONFIG" /path/to/other.yaml; do
     [ -e "$config.endpoints" ] && cp -p "$config.before-endpoints" "$config"
   done
   ```

   A config with no such copy stays as it is.

5. If the old images are gone, build them. Do it for each old config:

   ```bash
   "$WORK/ygg-before" sandbox build --all --config "$CONFIG"
   ```

6. If a role uses a server that `ygg-models.sh` runs, give that script the old `ygg` in each call. The new one refuses the old
   config. Start the server if it does not run, and load the model:

   ```bash
   YGG_CMD="$WORK/ygg-before" "$OUROBORIC/scripts/ygg-models.sh" --folder "$WORK" start
   YGG_CMD="$WORK/ygg-before" "$OUROBORIC/scripts/ygg-models.sh" --folder "$WORK" load glimmer-1.5-30b
   ```

7. Start new runs with the old `ygg` and the old config. If your graph needs no design, leave `--design "$DESIGN"` out. Add the
   other options that you use today:

   ```bash
   "$WORK/ygg-before" run --project "$PROJECT" --config "$CONFIG" \
     --graph "$GRAPH" --brief "$BRIEF" --design "$DESIGN"
   ```

8. Continue a run of the old `ygg` with the old one:

   ```bash
   ID=20261224-101500-a1b2c3
   "$WORK/ygg-before" run resume "$ID" --project "$PROJECT" --config "$CONFIG"
   ```

   If it says that `run.json was written by a newer ygg`, the new `ygg` resumed this run or took an answer for it. Do step 9
   for it.
9. Finish a run that the new `ygg` started, resumed or took an answer for with the new one:

   ```bash
   ID=20261224-101500-a1b2c3
   "$WORK/ygg-endpoints" run resume "$ID" --project "$PROJECT" --config "$CONFIG.endpoints"
   ```

Keep the new program and its configs until these runs are done. The cap for the day counts the runs of both programs.

The old `ygg` cannot read each record of a run that the new one started, resumed or took an answer for. For these runs alone,
this is expected:

- The old `ygg doctor` prints `ERROR run ID: ledger: ...`, with `jsonschema validation failed`, and ends with exit code 1.
- The old `ygg view metrics` refuses the run. `ygg view status` works.

Nothing is broken, and the runs of the old `ygg` can continue. Correct every other `ERROR`. Look at these runs with the new
program:

```bash
ID=20261224-101500-a1b2c3
"$WORK/ygg-endpoints" view metrics "$ID" --project "$PROJECT"
```

To use the new `ygg` for all runs again, change the configs back. Do this only when step 4 is done. The first `mv` keeps the
old config, with the changes that you made to it, as `.before-endpoints`. The second one puts the new config in its place:

```bash
for config in "$CONFIG" /path/to/other.yaml; do
  [ -e "$config.endpoints" ] && mv "$config" "$config.before-endpoints" && mv "$config.endpoints" "$config"
done
```

Then use a plain `ygg`, and add `--config "$CONFIG"` when you resume a run. Add it also for a redacted report of a run that
`ygg-endpoints` worked on. That run recorded `factory.yaml.endpoints`, which is not there any more:

```bash
ID=20261224-101500-a1b2c3
ygg run report "$ID" --redact --project "$PROJECT" --config "$CONFIG" > "$WORK/report-$ID.md"
```
