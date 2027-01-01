---
title: "Every model is reached through a gateway, at an endpoint proposal"
status: implemented
date: 2026-12-29
related: ["delta.md", "../../../1-product/design/2026-12-29-model-endpoints-design.md", "../../../1-product/roadmap.md", "../2026-12-25-credential-gateway-claude-code/proposal.md", "../2026-12-28-a-run-that-waits/proposal.md", "../../specs/2026-10-25-local-models.md", "../../specs/2026-10-11-yggdrasil-v0-spec.md"]
---

## Why

The accepted [model endpoints design](../../../1-product/design/2026-12-29-model-endpoints-design.md) leaves one kind of model. A graph says which agent and model a step needs. The operator says where that model is served, for each run. Every session reaches its model through the gateway of that endpoint. This proposal is its steps M2, M3 and M4, which reach an operator together as one switch. After it, no session holds a real credential of a model provider, and `ygg` treats a cloud model and a local one in the same way.

This change is a `guardrail-change`: it changes what holds a credential, what a session may send, and what a sandbox can reach.

What is there today is §4 of the design. In short: Claude Code goes through the gateway, OpenCode and pi hold the real OpenRouter key in the session, and a local model has a network and a gate of its own.

## What the proofs showed

The three proofs of step M1 ran on 2026-12-29, with the pinned OpenCode (1.18.32) and pi (1.10.0). They answer the open questions of the design's §10, except whether a request loads a model. No part of the design comes back. Some details change, and [Where this departs from the design](#where-this-departs-from-the-design) lists them.

### The socket holds

A host process listened on a Unix socket and carried the bytes to a server on `127.0.0.1`. A container with the gateway's own restrictions served a session from it. Native Linux, rootless Podman 6.2.1.

| Tried | Result |
| --- | --- |
| a streamed answer of 80 s with 60 s of silence in it | whole and in order; a piece was at most 0.16 ms late |
| eight sessions at once, bodies up to 32 MiB | all whole; the gateway used at most 190 MiB |
| the whole way for a small request, middle value | 0.09 ms, against 0.03 ms without gateway and socket |
| `kill -9` of the host process with five sessions waiting | cut within about 1 ms; nothing hung |
| a session that leaves early | the server saw it at once, and within 0.5 s when its container was removed |
| what the session's container reaches | the gateway alone: not the socket, not the server, no route out |

What it asks of the change:

- **An answer with no length and no chunks looks whole after a kill.** The gateway has to look for the protocol's own end.
- **A killed `ygg` leaves the socket's file,** which blocks the next listener at that path.
- **A gateway that still runs does not reach a new socket at the same path.** A new `ygg` needs a new gateway.
- **The error of a failed connection names the socket's path on the host.** It must not reach a session.
- **The folder needs mode 0700 and the socket 0666.** The container's user is refused at 0600 and at 0660. Other users of the host are stopped by the folder. The path has at most 107 bytes.
- **An open file cannot be handed over in place of the mount.** Podman ignores `--preserve-fds` without a word when it is called through `CONTAINER_HOST`, as `ygg` calls it.

A machine that enforces SELinux, a Podman machine under WSL2 and macOS are untested. The mount asks for a private SELinux label. Whether an enforcing machine then lets the container reach a socket of a process outside is not known.

### OpenRouter works, with its own package in OpenCode

Both programs ran against stand-ins first, 46 sessions, and then against OpenRouter. The paid run had 15 sessions and 88 requests on three models: DeepSeek V4.1 Flash, GLM 5.3 Flash and Qwen4 35B A3B. It cost 0.0127 dollars. Each program did each task through its general OpenAI provider and through its built-in OpenRouter one. All 12 tasks were done.

| Point | OpenCode, general | OpenCode, OpenRouter package (stand-in only) | pi, general |
| --- | --- | --- | --- |
| reasoning effort | sent on every request | sent on every request | sent on every request |
| strict settings | on every request | on every request | on every request |
| picture | read, the colour was right | read, the colour was right | read, the colour was right |
| cached tokens | counted as the provider counts them | counted as the provider counts them | counted as the provider counts them |
| reasoning sent back | the text, in `reasoning_content`; the structured `reasoning_details` are lost | whole; plain text without `reasoning_details` is lost | whole |

- **OpenCode's loss did no visible harm** with these models, whose reasoning is plain text. For DeepSeek the general provider had no reasoning to send back in that session, so the paid run says nothing about it there.
- **Reasoning that is signed or encrypted has to come back unchanged,** as models such as Claude, Gemini and GPT ask. Against the stand-in, OpenCode's general provider lost it. Its OpenRouter package and pi kept it, in every later request. Neither is tested against the provider, and nor is `cache_control`, which Claude needs for its cache.
- **The package is not the same thing as the built-in provider.** The built-in one is the same package under OpenCode's own name `openrouter`, with facts from its catalogue. Against the stand-in both sent the same fields, but for a `temperature` that the built-in one adds for Gemini and GLM. In the paid run the built-in one did all three tasks and kept the details. The package at an endpoint of our own name ran against the stand-in only.
- **The package needs no download.** The pinned program has it, and its sessions ran on a network with no way out.
- **The package is wrong for other servers.** It lost the plain `reasoning_content` that they send.
- **The package as this change uses it did all its tasks.** Five more sessions against the stand-in, apart from the 46, had `variants` off and no title. For a GPT model OpenCode still added `reasoningEffort: medium` beside our `high`, until that field was set to our word too.
- **With no effort chosen, OpenCode chose one for some models.** Five further sessions against the stand-in tried it. The package sent `medium` for GPT and `high` for Gemini, and none for Claude and GLM. The general provider sent `medium` for GPT.
- **The three models return none of it.** Every entry of `reasoning_details` in the paid run was `reasoning.text`, with a format, an index and a text, and no signature.
- **Two efforts that differ are refused.** All three models answered 400 when `reasoning_effort` and `reasoning.effort` held different words, and 200 when they held the same one. OpenCode adds the first beside ours by itself: on the request for a title, and for one model name on every request.
- **A made-up field was accepted by all three.** So an accepted request proves nothing about a setting in it.
- **The programs count money wrongly.** Their figures were between 0 and a little over three times the provider's `usage.cost`: a general provider multiplies tokens by a stated price, and the provider that served the request may charge another. OpenCode also leaves its title request out of its count. The provider gave a cost with every answer.

### The paid recording showed no field that the free ones lack

A person ran it on 2026-12-31, with OpenCode through its OpenRouter package under our provider name, and with pi. Each did one task with GLM 5.3 Flash, and two short sessions with DeepSeek V4.1 Flash. It cost 0.0075 dollars. The records hold no field, type, role or header that those of the stand-in lack.

- **Not seen from OpenRouter itself:** signed reasoning, encrypted reasoning, summaries of it, and the marks for a cache. The lists hold their places from the stand-in alone.
- **A model that always reasons refuses `off`.** OpenRouter answered 400 to the effort `none` for GLM 5.3 Flash, whose list of efforts there has no `none`.
- **A new version of OpenCode or pi needs this recording again,** for about a cent, and a person has to start it. Until then the gateway does not start for that version at `openrouter`.

### The small request works on a real server

One token of answer with one tool, against a `llama-server` that had the model loaded: 200 after 0.31 s, and after 0.05 s the second time.

- **The list of models gives more than one context.** It said 1,048,576 as `context_length`, the most that the weights allow, and 262,144 as `meta.n_ctx`, which the server ran with. In a newer version of `llama-server`, `context_length` is what one request can use. So the smaller value is the safe one, and a `context_length` alone says too little.
- **`low` changed the answer.** `high` and `none` each gave 179 characters of thinking in 48 tokens and no text, as a request with no effort did. So `none` seemed not to turn the thinking off.
- **A made-up effort got 500,** where OpenRouter answers 400.
- **Loading a model by a request was not tested here:** the model was loaded already. [The runs by a person](#a-person-ran-it-with-real-providers) show it. LM Studio and Ollama were not tried.
- **OpenRouter had not seen this request by then.** The small requests of the proof asked for up to 16 tokens and offered no tool. In [the runs by a person](#a-person-ran-it-with-real-providers) it passed there, with a tool.

### A person ran it with real providers

The founder made two runs on 2027-01-01 (T045), with a `ygg` built beside the installed one. One graph had a step with Claude Code, a step with Qwen3.8 27B on OpenRouter and a step with a model on a local `llama-server`, under a cap of 1 dollar for each run. Its [graph, run file and script](../../../../scripts/testdata/endpoints/README.md) are kept.

| | Run `20270101-032913-7231b9` | Run `20270101-104430-4350e2` |
| --- | --- | --- |
| The local model before it | loaded | **not loaded** |
| Result | done, 25 of 25 checks | done, 25 of 25 checks |
| OpenRouter, in the ledger | $0.0042894 | $0.0025340 |
| OpenRouter, on its page for activity | $0.0042881 | $0.0025331 |

- **No credential was found in a sandbox.** In each session the script looked for the forms of both credentials in the environments and the usual folders. It found none, and it found a made-up one that it had planted. A search from outside for the two credentials themselves found neither: not in the arguments of the machine's processes, in what the engine shows of the containers and their logs, in the processes and files of the three sandboxes, or in the files of the runs.
- **The addresses that were tried are closed.** Each session reached the gateway of its own endpoint. It did not reach those of the others, the two providers by name, or the local server's port at `127.0.0.1` and `host.containers.internal`.
- **The small request loaded the local model.** In the second run all three endpoints had passed about ten seconds after the first sandbox was up, and in the first run after less than one.
- **Claude Code's answers were not compressed.** The gateway refuses a compressed one, and both sessions finished their step.
- **The dollars agree, but for the page's rounding.** The ledger is higher by $0.0000013 and $0.0000009. The page seems to show each request with three significant digits: the requests' costs, worked out from their tokens and the price and rounded so, add up to its totals exactly, in both runs.
- **The runs came after the merges, not before.** The stacks of the leaves, and the pull requests of the pages and scripts, had merged by then. The runs used a build of those merged `main` branches, which equal the tested build file for file. No pointer on `main` had moved.

### The switch was made

On 2027-01-01 the pointers moved (T046): yggdrasil #613 merged as `fcad770`, and ouroboric #364 as `5fd17b1`. The operator's machine moved to the merged versions on the same day. An agent ran the commands at the operator's request.

- **Before:** the old `ygg` and the old config were copied.
- **The update:** both checkouts were updated and `ygg` was built. That build has one commit of Odin more than the pointer, which changes tests alone.
- **The config:** it used Claude Code alone, so no line had to be rewritten. It gained `serve: { default: [claude] }` and `endpoints: claude: {}`.
- **The checks:** `ygg sandbox build --all` built the images, and `ygg doctor` showed no `ERROR`. A dry run of `voluspa/software` had all 13 steps at `claude`.
- **A small run:** the operator started `20270101-220737-087178`, one step with Claude Code at `claude`. It was done in 11 seconds and 3 turns, and answered with the exact line of the project's file. Its containers and the network of its gateway were gone afterwards. No file of the run held text with the form of a Claude token.

**What did not go as planned,** which the founder accepted on 2027-01-01:

- **The merges came before the runs by a person.** So the pull requests of the leaves were approved before all four conditions of [the switch](#the-switch) were met. The pointers moved after all four.
- **The order of the merges was another one.** Odin, and the pull requests of the pages and scripts, merged some minutes before Gleipnir. Each `main` was compared with the tested build after all the merges, and not between them. They are equal, file for file.

**What was still open at the switch:**

- **One check by a person:** that of [a run that waits](../2026-12-28-a-run-that-waits/tasks.md) on a real terminal (its T011).
- **One criterion of [the gateway for Claude Code](../2026-12-25-credential-gateway-claude-code/tasks.md),** in its T017, on what its proof shows. The plan wanted it closed or moved before the switch.
- **The way back was not tried on this machine.** The page on endpoints [describes it](../../../3-using/operations/endpoints.md#go-back), and it was rehearsed on an engine before the merges.

## What changes

[The delta](delta.md) holds the requirements. In short:

- **The config** (Gungnir, Odin). `endpoints` takes the place of `credentials` and `models`. A graph may hold `roles`. `replace` and `serve` are the operator's. `ygg run --serve` names the place of each step, and `ygg run --dry-run` shows the table of steps and starts nothing.
- **The adapters** (Gleipnir). OpenCode and pi reach the gateway's address with a placeholder. pi uses its general OpenAI provider everywhere. OpenCode uses its OpenRouter package for `openrouter` and its general provider for every other endpoint. One effort goes into a request, in the spelling of the endpoint.
- **The gateway** (Gleipnir). The same program serves one endpoint of any kind. It speaks `openai` with recorded lists, works without a credential, reaches a server on this machine through a socket, makes the small request and reports the provider's cost.
- **The run** (Odin). One gateway for each endpoint that its steps use, agent, model and place kept for each step, and money counted by `paid`.
- **The sandbox** (Gleipnir). It reaches the run's gateways, and no provider or model server.

```text
$ ygg run --graph voluspa/change --brief b.md --serve home,claude --dry-run
step               agent        model            place   context  output  effort  paid
proposal           claude-code  opus             claude        -       -  -       no
implement          opencode     glimmer-1.5-30b  home     262144   32768  high    no
implement-quality  opencode     glimmer-1.5-30b  home     262144   32768  high    no
Nothing was started.
```

The example is shortened: a real table has every step of the graph.

## What does not change

- The checks, approval points, caps and modes of a run.
- What Claude Code may send, and how its failures are judged. Its answers change in one way: they are no longer compressed, and one that holds the credential is cut.
- Where a credential comes from: the change [credential source](../2026-12-24-credential-source/proposal.md) stays as built and moves into the endpoint.
- The model gate, its network and `ygg models` stay in the code until M6. After the switch no run uses them.

## The switch

M2, M3 and M4 are built one after the other, and the lists of the gateway only after its check of the answers. So no pull request on its own serves an endpoint whose answers are not searched for the credential. Their pull requests wait as a stack in each repository, with auto-merge off, and merge together. Then the umbrella's pins move once. Until then an operator's `ygg` works as today, and a repair of it can land.

The stacks merge only after all of these, on one build of the whole:

1. The smoke test of a local model passes without a graphics card.
2. The founder ran one graph with Claude Code, one model on OpenRouter and one on a local server. This is also the first uncompressed answer from Anthropic.
3. A run started with a local model that was **not** loaded, and the small request loaded it, or the message said what to do. This closes the gap that the third proof left.
4. A session on OpenRouter and one on a local server printed their environment and tried the provider's and the server's address. They showed no credential and reached neither.

A paid session with a model that signs its reasoning is wanted, with a key that can reach one. It is no condition of the switch.

The operator then finishes or ends waiting runs, writes the new block, for which `ygg doctor` prints the lines, and builds the images.

## Impact

| Leaf | What |
| --- | --- |
| Gungnir | the schema of `endpoints`, `roles`, `replace`, `serve` and the run file; the sandbox's list of gateways; the ledger's fields |
| Gleipnir | the gateway, its lists and recordings; the adapters; the firewall |
| Odin | the config, the table of steps, the gateways, the relay to the socket, the money, `ygg doctor`, `ygg endpoint models` |
| Voluspa | no change needed; its graphs may name models later |
| yggdrasil | the recording script, the smoke tests, the v0 spec, a page on endpoints |
| ouroboric | the scripts that write a config or start a run on a model |

Guarded paths: `schema/**` and `sandbox*.go` in Gungnir, `gateway/**` and `sandbox/**` in Gleipnir. Odin's `guardrails.yaml` gains the code that chooses an address or opens the socket, before the first line of it.

## Success criteria

- One graph with one model on every step runs wholly at home, wholly on OpenRouter and split by step, with three run files and no other change.
- A step whose model nobody serves is refused before a folder, a container or a question for a credential, and every such step is named at once.
- An endpoint's credential is in its own gateway and in no other, and in no session.
- A run whose server is down stops before its first session and names the endpoint.
- Signed and encrypted reasoning comes back unchanged from OpenCode at `openrouter` and from pi, against the stand-in.
- At an own endpoint, a session of OpenCode whose model returns signed reasoning stops at that answer. The run goes on after a resume with pi or another model.
- No request of OpenCode or pi holds two different efforts, or one that nobody chose, and none asks for a title.
- The dollars in the ledger for a session on OpenRouter equal the sum of the provider's own `usage.cost`.
- After `kill -9` of `ygg` in the middle of an answer, no session takes the cut answer for a whole one, and the next `ygg run resume` works.
- The switch changes no line of a graph that runs today.

All of them are met on 2027-01-01. Merged tests and the smoke tests of T040 show them, and the runs of T045 show the dollars. The run wholly on OpenRouter used a stand-in. With the provider itself, one step of a run was served there.

## Risks

- **The lists are too short.** A field that no recording showed is refused, and stops a run until there is a new `ygg`. The recordings force every field that each program knows, and the refusal names the field.
- **Signed reasoning is untested against OpenRouter.** The paid recording saw plain text alone. OpenCode's package and pi kept it against the stand-in. If the package loses it in a later version, only the test at the move of the pin shows it.
- **OpenCode at an own endpoint stops late with a model that signs its reasoning.** The small request may show none of it, so the stop can come in the first session, and that session's work is done again.
- **The switch of a pin waits for a person.** The lists for `openrouter` are bound to the version of the program, and only a paid recording makes them.
- **A machine that enforces SELinux may refuse the socket.** Nobody tried one. A server on such a machine is then out of reach until it is solved.
- **A resume goes on when a server changed under its name.** The operator wrote the change, and the run says it. But a session then works on another server than the one before it.
- **A local server has no gate of its own any more.** What guards it is the gateway's one path and one model. The gate's tests move to the gateway first.
- **A broken gateway can use all that its server offers.** That is so for the gate today.
- **`ygg` carries the bytes to a local server.** When `ygg` ends, so do the sessions on it. They do today.
- **A big switch.** Nothing reaches an operator until all three steps work together, so faults show late. The stack is tested as a whole on each move.
- **The config breaks once.** No old block works after the switch.

## Where this departs from the design

The design is accepted and is not edited. These points take the place of its text:

| The design | This change | Why |
| --- | --- | --- |
| §5.7, §5.2: the caps count the price of the entry | on `openrouter` they count the cost that it reports, and the price only where it reports none; an own endpoint still counts by its price | the programs' figures were wrong by a little over three times at worst, and the provider's was there every time |
| §5.7: a paid session with tokens and no cost is refused | it is counted at the entry's price and marked as an estimate | every paid model has a price, so nothing is missing |
| §5.2: `off` stays allowed | `off` is allowed only when the model lists it, or lists no efforts | a server accepted `none` and went on thinking |
| v0 spec, "Reasoning": `off` sends no effort | it sends the word `none` | without an effort the server's default holds, which may be to think |
| §5.6: a small request for each model at each endpoint, with a fixed body | one for each model, endpoint and effort that the run uses, fixed but for that effort; the answer may be longer than one token where a provider asks for more | a wrong effort then stops the run before its first session, with 400 or with 500 |
| §12: perhaps hand over an open file | a mount | Podman ignores the open file without a word when it is called through `CONTAINER_HOST`, as `ygg` calls it |
| §5.9 and §8: one path in the OpenCode adapter for every `openai` endpoint | one path, with a package for each of the two kinds of endpoint | the general package loses signed reasoning, and OpenRouter's package loses plain reasoning of other servers |
| §5.5: a recording against llama-server as part of M1 | it is made in M3, before the lists are written, with a short paid recording of both programs against OpenRouter, which the founder starts | the proof ran on stand-ins and on OpenRouter only, and OpenCode's OpenRouter package at our own provider name has not met OpenRouter |

## Decisions

Decided by the founder, in the design: one kind of endpoint; every model through the gateway; the graph chooses the model and the operator the place; a replacement only when it is written down; rules live outside `ygg`; each graph's choice holds for its own steps.

Decided by the founder on 2026-12-29, on this proposal:

- **OpenCode uses its OpenRouter package for `openrouter`,** and its general provider for every other endpoint. So models that sign their reasoning can be used in OpenCode there.
- **Everywhere else OpenCode is stopped when a model's reasoning is signed or encrypted,** and not only warned about. The run stops at the first such answer and says how to go on: with pi, or with another model. The cost is accepted: models that might have worked well are shut out there, and the work of that session is done again.
- **That stop is a failed run, exit code 1, and no pause.** A pause means that the provider takes no more requests for now, and that a resume alone is enough. Here a person has to change the config first.

Settled by the author from the proofs, each open to the founder:

- **No second net at `openrouter`.** The gateway does not check in this version that the reasoning came back. The test at each move of the pin does.
- **No title request.** Nobody reads the title of a session, and it costs money that the program does not count.
- **OpenCode's `variants` are off,** which takes away most efforts of its own. Where it still adds one, that field is set to the role's word. Such a model has to list its `efforts`, or the run is refused.
- **An effort is a stated fact.** `ygg endpoint models` never says that a server takes one because it accepted it. It prints `off` only when the provider's list has `none`, since some models always reason.
- **The context that is printed is the one a request can use.** Where a list has two values, it is the smaller one. A `context_length` alone, from an own server, is printed as missing, since it may be the most that the weights allow.
- **A name that lets the provider choose the model is refused,** also when the config gave it, and so are `:online` and `@preset/`. The run would not know which model answers.
- **As soon as a run has a choice of endpoints, it uses no other.** A step that the choice does not reach is refused, and goes to no server by itself.
- **A resume goes on when a server changed under its name.** It says for each step what changed, and never shows the address. A process that waits gives the answer back instead, since it holds a credential that was asked for the server of before.
- **No command that `ygg` prints moves a step to a paid endpoint** while a free one that the run may use serves its model.
- **No network of the container engine is an endpoint's address.** A server in a container is reached by its published port and `localhost`. When a later look-up of a name is refused, the run keeps the addresses of before and says so.

## Open questions

None.
