---
title: "Every model is reached through a gateway, at an endpoint proposal"
status: accepted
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

SELinux, a Podman machine under WSL2 and macOS are untested.

### One general provider is enough for OpenRouter

Both programs ran against stand-ins first, 46 sessions, and then against OpenRouter. The paid run had 15 sessions and 88 requests on three models: DeepSeek V4.1 Flash, GLM 5.3 Flash and Qwen4 35B A3B. It cost 0.0127 dollars. Each program did each task through its general OpenAI provider and through its built-in OpenRouter one. All 12 tasks were done.

| Point | OpenCode, general | pi, general |
| --- | --- | --- |
| reasoning effort | sent on every request | sent on every request |
| strict settings | on every request | on every request |
| picture | read, the colour was right | read, the colour was right |
| cached tokens | counted as the provider counts them | counted as the provider counts them |
| reasoning sent back | the text, in `reasoning_content`; the structured `reasoning_details` are lost | whole |

- **OpenCode's loss did no visible harm** with these models, whose reasoning is plain text. For DeepSeek the general provider had no reasoning to send back in that session, so the paid run says nothing about it there.
- **Reasoning that is signed or encrypted has to come back unchanged,** as models such as Claude, Gemini and GPT ask. Against the stand-in, OpenCode's general provider lost it, and pi kept it. So OpenCode is stopped with such a model. pi with one is untested against the provider, and so is `cache_control`, which Claude needs for its cache.
- **The three models return none of it.** Every entry of `reasoning_details` in the paid run was `reasoning.text`, with a format, an index and a text, and no signature.
- **Two efforts that differ are refused.** All three models answered 400 when `reasoning_effort` and `reasoning.effort` held different words, and 200 when they held the same one. OpenCode adds the first beside ours by itself: on the request for a title, and for one model name on every request.
- **A made-up field was accepted by all three.** So an accepted request proves nothing about a setting in it.
- **The programs count money wrongly.** Their figures were between 0 and a little over three times the provider's `usage.cost`: a general provider multiplies tokens by a stated price, and the provider that served the request may charge another. OpenCode also leaves its title request out of its count. The provider gave a cost with every answer.

### The small request works on a real server

One token of answer with one tool, against a `llama-server` that had the model loaded: 200 after 0.31 s, and after 0.05 s the second time.

- **The list of models gives more than one context.** It said 1,048,576 as `context_length`, the most that the weights allow, and 262,144 as `meta.n_ctx`, which the server ran with.
- **`low` changed the answer.** `high` and `none` each gave 179 characters of thinking in 48 tokens and no text, as a request with no effort did. So `none` seemed not to turn the thinking off.
- **A made-up effort got 500,** where OpenRouter answers 400.
- **Loading a model by a request is untested:** the model was loaded already. LM Studio and Ollama were not tried.
- **OpenRouter has not seen this request.** The small requests there asked for up to 16 tokens and offered no tool.

## What changes

[The delta](delta.md) holds the requirements. In short:

- **The config** (Gungnir, Odin). `endpoints` takes the place of `credentials` and `models`. A graph may hold `roles`. `replace` and `serve` are the operator's. `ygg run --serve` names the place of each step, and `ygg run --dry-run` shows the table of steps and starts nothing.
- **The adapters** (Gleipnir). OpenCode and pi have one path each: the general OpenAI provider, at the gateway's address, with a placeholder. One effort goes into a request, in the spelling of the endpoint.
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

M2, M3 and M4 are built one after the other. Their pull requests wait as a stack in each repository, with auto-merge off, and merge together. Then the umbrella's pins move once. Until then an operator's `ygg` works as today, and a repair of it can land.

The stacks merge only after all of these, on one build of the whole:

1. The smoke test of a local model passes without a graphics card.
2. The founder ran one graph with Claude Code, one model on OpenRouter and one on a local server.
3. A run started with a local model that was **not** loaded, and the small request loaded it, or the message said what to do. This closes the gap that the third proof left.
4. A session on OpenRouter and one on a local server printed their environment and tried the provider's and the server's address. They showed no credential and reached neither.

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
- A session of OpenCode whose model returns signed reasoning stops at that answer, and the run goes on after a resume with pi or another model.
- No request of OpenCode or pi holds two efforts, and none asks for a title.
- The dollars in the ledger for a session on OpenRouter equal the sum of the provider's own `usage.cost`.
- After `kill -9` of `ygg` in the middle of an answer, no session takes the cut answer for a whole one, and the next `ygg run resume` works.
- The switch changes no line of a graph that runs today.

## Risks

- **The lists are too short.** A field that no recording showed is refused, and stops a run until there is a new `ygg`. The recordings force every field that each program knows, and the refusal names the field.
- **OpenCode with a model that signs its reasoning stops late.** The small request may show none of it, so the stop can come in the first session, and that session's work is done again.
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
| §5.5: a recording against llama-server as part of M1 | it is made in M3, before the lists are written | the proof ran on stand-ins and on OpenRouter only |

## Decisions

Decided by the founder, in the design: one kind of endpoint; every model through the gateway; the graph chooses the model and the operator the place; a replacement only when it is written down; rules live outside `ygg`; each graph's choice holds for its own steps.

Decided by the founder on 2026-12-29, on this proposal:

- **OpenCode is stopped when a model's reasoning is signed or encrypted,** and not only warned about. The run stops at the first such answer and says how to go on: with pi, or with another model. The cost is accepted: models that might have worked well are shut out in OpenCode, and the work of that session is done again.

Settled by the author from the proofs, each open to the founder:

- **That stop is a failed run, exit code 1, and no pause.** A pause means that the provider takes no more requests for now, and that a resume alone is enough. Here a person has to change the config first.
- **One provider package for every endpoint in OpenCode.** Its OpenRouter package keeps the structured reasoning, and drops the reasoning of servers that send plain text. Two packages would bring back a path for each place.
- **No title request.** Nobody reads the title of a session, and it costs money that the program does not count.
- **OpenCode's `variants` are off,** so that it adds no effort of its own.
- **An effort is a stated fact.** `ygg endpoint models` never says that a server takes one because it accepted it.
- **The context that is printed is the one the server runs with.** The most that the weights allow is never printed as the context.

## Open questions

None.
