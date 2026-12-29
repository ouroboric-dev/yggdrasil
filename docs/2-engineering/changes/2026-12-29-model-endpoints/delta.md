---
title: "Every model is reached through a gateway, at an endpoint delta"
status: accepted
date: 2026-12-29
related: ["proposal.md", "../../../1-product/design/2026-12-29-model-endpoints-design.md", "../2026-12-25-credential-gateway-claude-code/delta.md"]
---

## Requirements

Words used below. An **endpoint** is an entry of `endpoints`. A **known** endpoint is `claude` or `openrouter`; every other one is the operator's **own**. The **place** of a step is the endpoint that serves it. The **gateway change** is [credential-gateway-claude-code](../2026-12-25-credential-gateway-claude-code/delta.md), and G1 to G29 are its R1 to R29. What this delta does not change of them stays, for every gateway.

The step in brackets is the one that builds the requirement.

### The rule above all others

- **R1** (modified, G1) [M4], in Odin `docs/architecture.md`, "Credentials"
  - Will read: no agent and no model can print the credential of any endpoint. It is in the memory of `ygg`, on the pipe to the gateway of that endpoint and in the memory of that gateway, and nowhere else.
  - Reads now: a session of OpenCode or pi on an OpenRouter model holds its real key.

### The config, in Gungnir and Odin

- **R2** (added) [M2], in Gungnir `schema/`
  - Will read: `endpoints` maps a name to `url`, `api`, `credential`, `paid`, `private`, `inactivity` and `models`, with the meanings and defaults of the design's §5.1. An unknown key is refused.
  - Will read: on a known endpoint, `url`, `api`, `paid` and `private` are refused. An own endpoint at a known one's address is refused. `api: anthropic` on an own endpoint is refused.
  - Will read: a `url` is `https`, or `http`. It has no user, query or fragment. An endpoint with a `credential` needs `https`, except on this machine.
  - Will read: `credentials` and `models` are refused, with the lines that take their place. A command that only reads or cleans an old run still takes them.
- **R3** (added) [M2], a model at an endpoint
  - Will read: `context` and `output` are needed. `as`, `images`, `efforts` and `price` may be left out. A model of a paid own endpoint, or of `openrouter`, needs a `price` with input and output above 0. A missing price for cached tokens counts as the input price.
  - Will read: `claude` has no `models`. It serves the names on its gateway's list.
  - Will read: a role's `price` and `images` are refused, with the entry that takes their place.
- **R4** (added) [M2], efforts
  - Will read: `efforts` are what the operator states. `ygg` never works them out from an accepted request.
  - Will read: a role's effort that is not among them is refused. `off` counts as an effort: it is refused when the model lists efforts and `off` is not one of them. A role that sets none gets `high`, or the highest that is listed.
  - Will read: for a model that lists none, no effort is sent. The table of R8 says so where a role asks for one.
- **R5** (added) [M2], the graph's `roles`
  - Will read: a graph MAY give each role an agent, a model and a reasoning effort. A graph and a project MUST NOT hold `endpoints`, `serve` or `replace`. A realm's pack MUST NOT hold `roles`.
  - Will read: the choice holds for the graph's own steps, also when another graph includes it. It is kept in the run's own copy of the graph.
  - Will read: `roles` of `factory.yaml` answers where the graph is silent, before a repository's suggestion. Where the graph chose, an entry's agent, model and effort are not used, and the run says so. Its limits count.
- **R6** (added) [M2], `replace`
  - Will read: `replace.<graph>.<role>` gives an agent, a model and an effort in place of the graph's, together. The name is the graph that is run, and the entry reaches the steps of included graphs. A role that the graph lacks is refused. The run prints each replaced role with what it was.
- **R7** (added) [M2], the place
  - Will read: `ygg run --serve` takes a run file, or names with commas between. An argument that holds a `/` or ends in `.yaml` or `.yml` is a file. A run file holds `default` and `steps`. `serve` in `factory.yaml` holds `default` alone, and a `--serve` takes its place whole.
  - Will read: the place is the step's entry, else the first endpoint of `default` that serves the model in the protocol of the agent. `ygg` never tries the next one for another reason. With no choice, a model that one endpoint serves goes there, and one that several serve is refused with their names.
  - Will read: a step or an endpoint that does not exist is refused.
- **R8** (added) [M2], the table, before a run
  - Will read: the config, the graph and every place are checked before a copy of the project, a container or a credential's command. All steps without a place are named in one message.
  - Will read: each run prints and records a line for each step: agent, model, place, context, output, effort and whether it is paid. `--dry-run` prints it and ends with exit code 0. As data it also gives the other endpoints that could serve the step, and how many of its sessions may run side by side.
- **R9** (added) [M2], a run that goes on
  - Will read: `ygg run resume` keeps the recorded places. `--serve` replaces them for the steps that are left. A recorded endpoint that the config lacks stops the resume, by name. A run with no recorded place takes them from the config, and says so.
  - Will read: a process that waits (change `a-run-that-waits`) gives the credentials of the recorded places. An answer whose config needs another one is given back to its sender.

### What the programs send, in Gleipnir

- **R10** (modified) [M2], the OpenCode and pi adapters
  - Will read: each has one path: the program's general provider for the OpenAI protocol, with the address and placeholder of `Task.Gateway`, the endpoint's own model name and the stated facts. A task without a gateway is refused before the program starts. A task passes no `OPENROUTER_API_KEY` and no proxy variable.
  - Reads now: a local model goes to the model server, and any other to the built-in OpenRouter provider with the real key in the environment.
- **R11** (added) [M2], one effort
  - Will read: a request holds one effort or none. For `openrouter` it is `reasoning.effort`; for an own endpoint it is `reasoning_effort`. `off` is sent as `none`.
  - Will read: OpenCode's `variants` are off for every model. Its request for a title is switched off. A test with the pinned program MUST fail when a request holds both spellings, or when a title is asked for.
- **R12** (added) [M2], reasoning that is sent back
  - Will read: both programs send back the plain text of the reasoning. pi also sends `reasoning_details` as they came. OpenCode does not.
  - Will read: the facts that a program's own catalogue would know come from one table in Gleipnir, by the maker in the endpoint's own name: that DeepSeek wants reasoning in every earlier answer, and that Claude wants marks for its cache.

### The gateway, in Gleipnir

- **R13** (modified, G9 and G10) [M3], one endpoint
  - Will read: a gateway serves one endpoint. Its first line names the endpoint's kind and holds the credential, or says that there is none. For an own endpoint it also holds the scheme, the name, the port and the path, or says that the socket is used. It comes once, before anything listens.
  - Will read: the program holds the addresses of `claude` and `openrouter`, and refuses a first line that gives one for them. Port 443 holds for these two alone.
  - Will read: it checks the certificate wherever the scheme is `https`. It sends a credential over `https`, or through the socket. It follows no redirect. With no credential it sends no `authorization`.
  - Reads now: the first line is a token, and there is one name, `api.anthropic.com`, on port 443.
- **R14** (added) [M3], addresses
  - Will read: `ygg` looks up the name and refuses an address of this machine, a link-local one and one of the run's networks, each time. `localhost` and `127.0.0.1` in a `url` mean the socket.
- **R15** (added) [M3], the path of `openai`
  - Will read: `POST` to `chat/completions` below the endpoint's path passes, and nothing else. `model` is the endpoint's own name for the session's model.
  - Will read: what passes is on the list of the program, by field, type and place, made from its recording. The checks of the body, the limits and the form of a refusal are those of G6, G8 and G11. The refusal has the OpenAI protocol's form.
  - Will read: whatever the lists say, these are refused: a list of other models and a route between them, a model name that lets the provider choose, a suffix on a model's name that the config did not give, a tool that is not a function, plugins, web search, and a picture or file with an address that is not `data:`.
  - Will read: a request with two efforts is refused.
- **R16** (added) [M3], the lists and their recording
  - Will read: one file for each program, bound to its version as G5 and G17 say. The recording has three parts: OpenRouter, a `llama-server` and a stand-in that answers in each known style of reasoning. The lists do not load when a part is missing.
  - Will read: the lists hold `cache_control` where the program puts it, `reasoning_content`, `reasoning` and `reasoning_details` in earlier answers, and OpenRouter's `provider` settings. These settings pass for `openrouter` alone.
- **R17** (added) [M3], strict
  - Will read: in a run with `privacy: strict`, a request to `openrouter` without `data_collection: deny`, `zdr: true` and `allow_fallbacks: false` is refused by the gateway. An own endpoint needs `private: true`, and `https` or this machine.
- **R18** (added) [M3], the answer
  - Will read: the gateway asks for no compressed answer and refuses one that comes. It cuts an answer that holds the credential, also when the credential is split between two pieces, and passes no byte of it.
  - Will read: a streamed answer is whole when the protocol's end came: `[DONE]`, or a `finish_reason` followed by the end of the stream. An answer that is not streamed is whole when it is one JSON object. Every other end is a `cut`, and the gateway breaks the connection to the session, so that no program takes it for whole.
  - Will read: an error of the connection is told to a session as fixed words. It names no path, address or port of the host.
- **R19** (added) [M3], what it reports
  - Will read: `answered` and `ended` also hold the tokens and the cost that the provider reported. A cost for a key of the operator's own at the provider is the sum of the provider's fee and the upstream part; when that part is missing, there is no cost.
  - Will read: the gateway reports that an answer held signed or encrypted reasoning, once for each session, and nothing of its content.
- **R20** (added) [M3], the small request
  - Will read: `ygg` asks for it over the pipe with a model and an effort, or none. No session can cause it. For `openai` it is one message, one tool, one token of answer, and the strict settings in a strict run. For `claude` it is the request of G12.
  - Will read: it waits up to five minutes. A 200 with one whole answer passes. It proves the server, the credential, the model's name and that the effort is not refused. It does not prove that the effort does anything.
  - Will read: a 401 to a session is confirmed by this request, as G12 says.
- **R21** (modified, G14) [M4], the container
  - Will read: a gateway for a server on this machine has one mount, the socket, and joins the run's internal network alone. Every other gateway has no mount and joins two networks.
  - Reads now: the container has no mount.

### The socket, in Odin

- **R22** (added) [M4], in `docs/architecture.md` §Gateway
  - Will read: `ygg` makes a folder of its own for each such endpoint, below the user's runtime folder, with mode 0700. The socket in it has mode 0666. A path above 107 bytes is refused before the start. `ygg` mounts the socket and never the folder.
  - Will read: each connection goes to the one address of the endpoint on this machine, and to nothing else. `ygg` reads nothing of the bytes. When one side ends, the other is closed.
  - Will read: `ygg` removes the folder at its end. A `ygg` that goes on with a run removes what a dead one left, after it knows by the run's lock that it is dead. It then starts new gateways, and never joins an old one.
  - Will read: this code is in Odin's `guardrails.yaml` before its first line.

### The run, in Odin

- **R23** (modified, G18 and G21) [M4]
  - Will read: a run has one gateway for each endpoint that its steps use, all on its one internal network, each with a name and an address of its own. A placeholder is known to the gateway of its session's place alone. A gateway that has to be started again is started alone, and a gateway that cannot be started stops the run.
  - Will read: only the credentials of those endpoints are asked for.
  - Reads now: a run has one gateway, alone on its network.
- **R24** (added) [M4], before the first session
  - Will read: `ygg` asks for one small request for each model, place and effort of the steps that are left. The requests to one endpoint go one after the other. A failure stops the run before its first session with exit code 1. The message names the endpoint, the model and the effort, and gives the status. It says that a 400 or a 500 may mean an effort that the server does not take.
  - Will read: when no answer came in five minutes, it says that the server may not load a model by a request, and to load it first.
- **R25** (modified, G19 and G20) [M4], a session that failed, for `openai`
  - Will read: the table of G19 decides, with these rows for the provider's last answer:

    | Answer | Kind | The run |
    | --- | --- | --- |
    | 401 that is confirmed | fault of the factory | stops, exit code 1 |
    | 402 | quota | pauses, exit code 4 |
    | 429 | transient, and quota at the last try | tries again, then pauses, exit code 4 |
    | 400, 403, 404, 413 or 422 | fault of the factory | the sessions beside it end, then the run stops, exit code 1 |
    | 408, any 5xx, or a cut | transient | tries again, then stops, exit code 1 |

  - Will read: none of these spends an attempt of a loop.
- **R26** (modified) [M4], in Gleipnir's sandbox and Odin's `internal/run`
  - Will read: a sandbox that can hold a session reaches the gateways of its own steps, and no model server. The network of the model server is never joined. A host of a realm or a service that is an endpoint's address is refused, in every umbrella of the run.
  - Reads now: the firewall opens OpenRouter's address, or joins the network of the model server.
- **R27** (modified) [M4], several models
  - Will read: a graph may name any number of models at any place, and two runs may use one server.
  - Reads now: Prepare refuses a graph whose local roles name two models.
- **R28** (modified) [M4], a session that is silent
  - Will read: the `inactivity` of the endpoint takes the place of the role's when it is longer.

### Money, in Odin and Gungnir

- **R29** (modified) [M4]
  - Will read: the dollar caps count the sessions of paid endpoints. The name of a model decides nothing.
  - Will read: the cost of a session on an `openai` endpoint is the sum of the costs that its gateway reported. For an answer with tokens and no cost it is the tokens at the entry's price, and the session is marked as an estimate. The cost that the program printed is never used. The tokens are the gateway's too, so a summary or a request beside the work counts.
  - Will read: a paid session with an answer that has neither cost nor tokens counts as its longest answer and its whole request at the entry's price, marked as an estimate. When a gateway died and its counts are lost, the tokens that the program printed are used, at the entry's price.
  - Will read: an unpaid session with a price shows what it would have cost, as an estimate. Claude Code's own figure stays.
  - Reads now: the program's own figure or the role's price counts, and a paid session with tokens and no cost is refused.
- **R30** (modified) [M4], the ledger
  - Will read: each session holds the model's common name, the endpoint, the endpoint's own name for the model and whether it was paid. No line holds an address. One function reads older lines. `ygg view metrics --compare` shows a change of place as a difference of its own.

### What the operator sees

- **R31** (added) [M2], `ygg endpoint models NAME`
  - Will read: it asks an endpoint for its list without a credential, and prints entries to paste. A missing fact is printed as missing.
  - Will read: for a `llama-server`, the context is `meta.n_ctx`, else the `--ctx-size` that the server reports. A `context_length` or `n_ctx_train` beside them is the most that the weights allow, and is never printed as the context. When a server gives only such a value, it is printed with that remark. `efforts` is always printed as missing, unless the list itself names them.
- **R32** (modified, G23) [M2 and M4], `ygg doctor`
  - Will read: it checks each endpoint without a credential and without cost, and says what it could not check. It warns when an entry's `context` is above what the server runs with, when the price of an OpenRouter model differs from the public list, when an own unpaid endpoint on another machine has a credential, and when an own endpoint is at a plain address on a network.
  - Will read: it prints the new lines for an old `credentials` or `models` block, with no value of a credential.
  - Will read: the check of the model server ends at the switch.

### The specs

- **R33** (modified) [M4], v0 spec §6.2 "Egress"
  - Reads now: "An allowlist opens only the model APIs and package registries that the realm needs."
  - Will read: "An allowlist opens only the package registries that the realm needs. A model is reached through the run's gateways alone (§6.3), and a realm MUST NOT name an endpoint's address."
- **R34** (modified) [M4], v0 spec §6.3
  - Reads now: "A session of OpenCode or pi on OpenRouter still gets its key as an environment variable, which its agent can read. `ygg doctor` names each such role."
  - Will read: "A sandbox MUST NOT get the credential of any model endpoint."
- **R35** (modified) [M4], v0 spec, "Roles map to agents in `factory.yaml`"
  - Will read: a graph MAY name the agent and the model of a role, and `factory.yaml` answers where it is silent. A model's name holds no place. The example loses `openrouter/`.
- **R36** (modified) [M4], the local models spec
  - Will read: a note at its head that no run uses it after the switch, and that M6 replaces it. Its criterion that refuses two models ends.

## Leaves

| Leaf | M2 | M3 | M4 |
| --- | --- | --- | --- |
| Gungnir | R2 to R7 | the sandbox's list of gateways | R30 |
| Gleipnir | R10 to R12 | R13, R15 to R20 | R21, R26 |
| Odin | R4 to R9, R31, R32 | R14 | R1, R22 to R25, R27 to R29, R32 |
| yggdrasil | none | the recording script | R33 to R36, the smoke tests, the page on endpoints |
| ouroboric | none | none | the scripts that write a config |

## What stays a risk

- Signed or encrypted reasoning and the marks for a cache are tried against stand-ins alone.
- A server that ignores a setting without a word cannot be found out. Only the operator's stated fact stands for it.
- The bound on the cost of an answer without cost or tokens is rough, and is meant to be too high.
