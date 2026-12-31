---
title: "Every model is reached through a gateway, at an endpoint delta"
status: accepted
date: 2026-12-29
related: ["proposal.md", "../../../1-product/design/2026-12-29-model-endpoints-design.md", "../2026-12-25-credential-gateway-claude-code/delta.md"]
---

## Requirements

Words used below. An **endpoint** is an entry of `endpoints`. A **known** endpoint is `claude` or `openrouter`; every other one is the operator's **own**. The **place** of a step is the endpoint that serves it. The **gateway change** is [credential-gateway-claude-code](../2026-12-25-credential-gateway-claude-code/delta.md), and G1 to G29 are its R1 to R29; there is no G28. **Signed reasoning** is an entry of `reasoning_details` with a `signature` that is not empty, or of the type `reasoning.encrypted`. An entry of plain text or of a summary, with no signature, is none. What this delta does not change of them stays, for every gateway.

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
  - Will read: `endpoints` is refused in a file that is reached through a git work tree, by the rule that a credential's command has today (`internal/credentials/place.go` in Odin). `serve` and `replace` are the operator's: a graph's pack and a repository's defaults may hold none of the three.
  - Decided by the founder on 2026-12-31: the refusal in a repository's defaults waits for those defaults, which the layers design brings. This change is complete without it.
  - Will read: `credentials` and `models` are refused, with the lines that take their place. A command that only reads or cleans an old run still takes them.
- **R3** (added) [M2], a model at an endpoint
  - Will read: `context` and `output` are needed. `as`, `images`, `efforts` and `price` may be left out. A model of a paid own endpoint, or of `openrouter`, needs a `price` with input and output above 0. A missing price for cached tokens counts as the input price.
  - Will read: `claude` has no `models`. It serves the names on its gateway's list.
  - Will read: a role's `price` and `images` are refused, with the entry that takes their place.
- **R4** (added) [M2], efforts
  - Will read: `efforts` are what the operator states. `ygg` never works them out from an accepted request.
  - Will read: the words are those that a role has today: `low`, `medium`, `high` and `off`, in `efforts` as in `reasoning`. A server's other words, such as `max`, are not taken. `low` is below `medium`, and `medium` below `high`.
  - Will read: a role's effort that is not among a model's `efforts` is refused, `off` too. A role that sets none gets the highest of `low`, `medium` and `high` that is listed, and `off` when the list holds nothing else.
  - Will read: for a model that lists none, no effort is sent. The table of R8 says so where a role asks for one. R11 has the exception for a program that adds an effort of its own.
- **R5** (added) [M2], the graph's `roles`
  - Will read: a graph MAY give each role an agent, a model and a reasoning effort. A realm's pack MUST NOT hold `roles`.
  - Will read: the choice holds for the graph's own steps, also when another graph includes it. It is kept in the run's own copy of the graph.
  - Will read: where an included graph is silent, the graph that includes it answers. Where no graph answers, `roles` of `factory.yaml` does, and then a repository's suggestion. A role that nobody gives an agent and a model is refused. Where the graph chose, an entry's agent, model and effort are not used, and the run says so. Its limits count.
  - Decided by the founder on 2026-12-31: a repository's suggestion waits for the repository's defaults of the layers design. This change is complete without it.
- **R6** (added) [M2], `replace`
  - Will read: `replace.<graph>.<role>` gives an agent, a model and an effort in place of the graph's, together. The name is the graph that is run, and the entry reaches the steps of included graphs. A role that the graph lacks is refused. The run prints each replaced role with what it was.
- **R7** (added) [M2], the place
  - Will read: `ygg run --serve` takes a run file, or names with commas between. An argument that holds a `/` or ends in `.yaml` or `.yml` is a file. A run file holds `default` and `steps`. `serve` in `factory.yaml` holds `default` alone, and a `--serve` takes its place whole.
  - Will read: the place is the step's entry, else the first endpoint of `default` that serves the model in the protocol of the agent. `ygg` never tries the next one for another reason. With no choice, a model that one endpoint serves goes there, and one that several serve is refused with their names.
  - Will read: a step's name is its node in the graph as it is run. A reviewer's is `<node>-<reviewer>`, such as `implement-quality`. A step that runs many sessions has one place for all of them.
  - Will read: a step or an endpoint that does not exist is refused.
- **R8** (added) [M2], the table, before a run
  - Will read: the config, the graph and every place are checked before a copy of the project, a container or a credential's command. All steps without a place are named in one message. This holds too for a run that works in the project itself, and for a step that may be skipped.
  - Will read: each run prints and records a line for each step: agent, model, place, context, output, effort and whether it is paid. `--dry-run` prints it and ends with exit code 0. As data it also gives the other endpoints that could serve the step, and how many of its sessions may run side by side.
  - Will read: the table marks a step that may get pictures when its place reads none. When the spec then names a user interface, the run is refused after the spec, as today.
  - Will read: the run prints and records which of its endpoints the operator calls unpaid or private.
- **R9** (added) [M2], a run that goes on
  - Will read: `ygg run resume` keeps the recorded places. `--serve` replaces them for the steps that are left, with the checks of R7 and R8.
  - Will read: a resume reads the agent and the model of each role from the config again, as today, and `replace` with them. When a recorded place does not serve the new model, the resume is refused. It names the step and `--serve`. The run prints and records each agent, model and place that changed.
  - Will read: a recorded endpoint that the config lacks stops the resume, by name. A run with no recorded place takes them from the config, and says so.
  - Will read: a process that waits (change `a-run-that-waits`) gives the credentials of the recorded places. An answer whose config needs another one is given back to its sender.

### What the programs send, in Gleipnir

- **R10** (modified) [M2], the OpenCode and pi adapters
  - Will read: each has one path, with the address and placeholder of `Task.Gateway`, the endpoint's own model name and the stated facts. A task without a gateway is refused before the program starts. A task passes no `OPENROUTER_API_KEY` and no proxy variable.
  - Will read: pi uses its general provider for the OpenAI protocol at every endpoint. OpenCode uses its OpenRouter package, `@openrouter/ai-sdk-provider`, for `openrouter`, and the general one, `@ai-sdk/openai-compatible`, for an own endpoint. The kind of the endpoint decides. The operator does not see the package and cannot set it.
  - Will read: OpenCode is given one fixed provider name of ours, the same for every endpoint, and never the endpoint's name: OpenCode adds fields to a request by that name.
  - Will read: all else is the same for both packages: the strict settings, one effort, no request for a title, and the money that the gateway counts.
  - Will read: a test in the image, with no network, MUST show that both packages are in the pinned program.
  - Reads now: a local model goes to the model server, and any other to the built-in OpenRouter provider with the real key in the environment.
- **R11** (added) [M2], one effort
  - Will read: a request holds one word of effort or none, for both packages of OpenCode and for pi. For `openrouter` it is `reasoning.effort`; for an own endpoint it is `reasoning_effort`. `off` is sent as the word `none`.
  - Reads now: with `off`, OpenCode sends no effort, and the model takes its own default.
  - Will read: OpenCode's `variants` are off for every model. Its request for a title is switched off.
  - Will read: OpenCode adds an effort of its own for some model names, and `variants` does not stop it. The adapter then sets that field to the same word that is sent as the effort, so `none` for `off`. A role that sets no effort has the word of R4. For a GPT model it is `reasoningEffort` in the OpenRouter package, and `reasoning_effort` in the general one.
  - Will read: one table in Gleipnir names, for each package, the models for which OpenCode does so, by the endpoint's own name for the model. When OpenCode is to use one of them with that package and its entry lists no `efforts`, the run is refused before it starts, and the message asks for `efforts`. Without this, OpenCode would choose the effort by itself.
  - Will read: tests with the pinned program hold this for both packages: with a GPT, a Gemini and a Claude model name, with `off`, and with no effort. The effort in them is `low`, which OpenCode does not choose by itself. They MUST fail when a request holds two different efforts in any spelling, or an effort that nobody chose, or when a title is asked for.
- **R12** (added) [M2], reasoning that is sent back
  - Will read: both programs send back the plain text of the reasoning. pi also sends `reasoning_details` as they came, and so does OpenCode at `openrouter`. OpenCode at an own endpoint does not, so R19 stops it where that counts.
  - Will read: a test holds it for OpenCode's OpenRouter package and for pi. The stand-in gives an answer with a signature and one with encrypted reasoning, and each entry MUST be unchanged in every later request of the session. The test runs again whenever the pin of the program moves.
  - Will read: the facts that a program's own catalogue would know come from one table in Gleipnir, by the maker in the endpoint's own name: that DeepSeek wants reasoning in every earlier answer, and that Claude wants marks for its cache. The maker is the part before the `/`, else the start of the name. Where no maker shows, none of these facts is set, and `--dry-run` says so for pi.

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
  - Will read: what passes is on the list of the program at that kind of endpoint, by field, type and place, made from its recording. The checks of the body, the limits and the form of a refusal are those of G6, G8 and G11. The refusal has the OpenAI protocol's form.
  - Will read: the roles of a message are those of the recording, `tool` among them. Free data is the `parameters` of a function, the `arguments` of a call, the text of a content or of reasoning, and the `signature`, `data` and `summary` in `reasoning_details`. The gateway does not look into it. A list of strings is allowed only at a place where the recording shows one.
  - Will read: whatever the lists say, these are refused: a list of other models and a route between them, a model name that lets the provider choose, a suffix on a model's name that the config did not give, a tool that is not a function, plugins, web search, and a picture or file with an address that is not `data:`.
  - Will read: a request whose efforts differ is refused, in any of the three spellings: `reasoning.effort`, `reasoning_effort` and `reasoningEffort`.
- **R16** (added) [M3], the lists and their recording
  - Will read: one list for each program at each kind of endpoint, bound to the program's version as G5 and G17 say. The lists for `openrouter` come from recordings against OpenRouter and a stand-in, those for an own endpoint from recordings against a `llama-server` and the stand-in. The stand-in answers in each known style of reasoning. OpenCode is recorded with the package of that kind. The recording against OpenRouter is a short paid one that the founder starts in M3. A list does not load when a part is missing.
  - Will read: the lists hold `cache_control` where the program puts it, and what the program sends back in earlier answers: `reasoning_content`, `reasoning` or `reasoning_details`. OpenRouter's `provider` settings pass for `openrouter` alone.
  - Will read: OpenCode's list for `openrouter` also holds, as recorded: `usage.include`, `reasoningEffort`, `top_k` for Gemini, `name` on a tool's answer, and the system text as a list with `cache_control` inside. An entry of `reasoning_details` there has `type`, `format`, `index`, `id`, `text`, `signature`, `summary` or `data`.
  - Will read: each list says whether the program sends signed reasoning back there. R19 and R20 go by that, and not by the program's name.
  - Decided by the founder on 2026-12-31: recordings and tests may download a small model file, checked by its hash. The tiny one, about a megabyte, is tried first, and a larger one only if that fails.
- **R17** (added) [M3], strict
  - Will read: in a run with `privacy: strict`, a request to `openrouter` without `data_collection: deny`, `zdr: true` and `allow_fallbacks: false` is refused by the gateway. An own endpoint needs `private: true`, and `https` or this machine.
- **R18** (modified, G7) [M3], the answer
  - Will read: for every gateway, that of `claude` too: it asks for no compressed answer and refuses one that comes. No proof tried an uncompressed answer from Anthropic: the founder's run before the switch does. The gateway cuts an answer that holds the credential, also when the credential is split between two pieces, and passes no byte of it.
  - Will read: for `openai` alone: a streamed answer is whole when the protocol's end came: `[DONE]`, or a `finish_reason` followed by the end of the stream. An answer that is not streamed is whole when it is one JSON object. Every other end is a `cut`, and the gateway breaks the connection to the session, so that no program takes it for whole.
  - Will read: for every gateway: an error of the connection is told to a session as fixed words. They name no path, address or port of the host.
  - Reads now: the answer passes as it comes, compressed when the provider compresses it.
- **R19** (added) [M3 and M4], what it reports, and signed reasoning
  - Will read: `answered` and `ended` also hold the tokens and the cost that the provider reported. A cost for a key of the operator's own at the provider is the sum of the provider's fee and the upstream part; when that part is missing, there is no cost.
  - Will read: `begin` names the program of the session, `opencode` or `pi`. The gateway takes the lists of that program (R16).
  - Will read: some sessions do not send signed reasoning back (R16): those of OpenCode at an own endpoint. When an answer to one holds signed reasoning, the gateway reports the fixed word `signed-reasoning` with the session's name, once, and nothing of the content. It answers each further request of that session with a 403. pi, and OpenCode at `openrouter`, go on.
  - Will read: `ygg` then ends that one session. This needs a live signal for one session: those of today, for a rejected token and a gateway that was given up, are for the whole gateway.
  - Will read: in the table of G19 this is a row of its own, after a rejected token and before a cap. It is a fault of the factory: the sessions beside it go on to their end, then the run stops as failed, exit code 1. It is not tried again and spends no attempt of a loop. The gateway's 403 is not judged by itself, so no message says to update `ygg`.
  - Will read: it holds for a session that failed or was ended. One that succeeded before it was ended is kept, since nothing had to be sent back after its last answer.
  - Will read: the message names the step, the model and the endpoint, and says that OpenCode does not send this reasoning back there. It names the ways on: pi as the agent, or another model, in the config, and then `ygg run resume`, which reads the roles again (R9). Where the graph made the choice, it names `replace` with the graph and the role.
  - Will read: at `openrouter` nothing watches a session for reasoning that was lost. The test of R12 is what guards it in this version.
  - Will read: tests hold it with stand-ins: an answer with a signature stops a session of OpenCode at an own endpoint, and so does one with encrypted reasoning. Neither stops pi, or OpenCode at `openrouter`. The paid recordings of 2026-12-29, all plain, stop nothing.
- **R20** (added) [M3], the small request
  - Will read: `ygg` asks for it over the pipe with a model and the program that will use it, and with an effort or without one. No session can cause it. For `openai` it is one message, one tool, a small fixed number of tokens of answer, and the strict settings in a strict run. The number is one, or the least that a known provider takes. For `claude` it is the request of G12.
  - Will read: it waits up to five minutes. A 429 or a 503 is tried again until they are over, since a server may still be loading. A 200 with one whole answer passes. It proves the server, the credential, the model's name and that the effort is not refused. It does not prove that the effort does anything.
  - Will read: signed reasoning in its answer is reported as R19 says, when the program that will use the model does not send it back there. A few tokens may show none, so this request is not certain to find it.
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
  - Will read: `ygg` asks for one small request for each model, place, program and effort of the steps that are left. The requests to one endpoint go one after the other. A 402, or a 429 that is still there after five minutes, pauses the run with exit code 4. Signed reasoning that would not be sent back stops it with the message of R19, and any other failure stops it too, before its first session, with exit code 1. The message names the endpoint, the model and the effort, and gives the status. It says that a 400 or a 500 may mean an effort that the server does not take.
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

  - Will read: a provider can fail inside a stream that began with 200, with an `error` in a piece or `error` as the `finish_reason`. The code in it is judged by this table, and as a 5xx when it holds none.
  - Will read: none of these spends an attempt of a loop.
- **R26** (modified) [M4], in Gleipnir's sandbox and Odin's `internal/run`
  - Will read: a sandbox that can hold a session reaches the gateways of its own steps, and no model server. The network of the model server is never joined. A host of a realm or a service that is an endpoint's address is refused, in every umbrella of the run.
  - Reads now: the firewall opens OpenRouter's address, or joins the network of the model server.
- **R27** (modified) [M4], several models
  - Will read: a graph may name any number of models at any place, and two runs may use one server.
  - Reads now: Prepare refuses a graph whose local roles name two models.
- **R28** (modified) [M4], a session that is silent
  - Will read: the `inactivity` of an endpoint, when it is set, takes the place of the role's for the sessions there. Its bounds are those of the role's today.

### Money, in Odin and Gungnir

- **R29** (modified) [M4]
  - Will read: the dollar caps count the sessions of paid endpoints. The name of a model decides nothing.
  - Will read: on `openrouter`, the cost of a session is the sum of the costs that its gateway reported. An answer with tokens and no cost counts as its tokens at the entry's price, and the session is marked as an estimate.
  - Will read: on an own endpoint, the cost is always the tokens at the entry's price, marked as an estimate, whatever cost the server reports. So a server that reports 0 cannot switch off a cap.
  - Will read: the tokens are those that the gateway reported, so a summary counts too. The cost that OpenCode or pi printed is never used.
  - Will read: on `openrouter` an answer that has neither cost nor tokens, and on a paid own endpoint an answer without tokens, counts as its whole request and its longest answer at the entry's price, marked as an estimate. This holds for an answer that began with a 2xx, also one that was cut, and for a connection that broke before a status. An error status costs nothing unless the provider reports a cost. When a gateway died, the larger of its reports and the tokens that the program printed counts, at the entry's price.
  - Will read: the small requests of R24 count towards the caps in the same way.
  - Will read: an unpaid session with a price shows what it would have cost, as an estimate. Claude Code's own figure stays.
  - Reads now: the program's own figure or the role's price counts, and a paid session with tokens and no cost is refused.
- **R30** (modified) [M4], the ledger
  - Will read: each session holds the model's common name, the endpoint, the endpoint's own name for the model and whether it was paid. No line holds an address. One function reads older lines. `ygg view metrics --compare` shows a change of place as a difference of its own.

### What the operator sees

- **R31** (added) [M2], `ygg endpoint models NAME`
  - Will read: it asks an endpoint for its list without a credential, and prints entries to paste. A missing fact is printed as missing.
  - Will read: when the list has `meta.n_ctx`, that is the context. Else it is the `--ctx-size` among the arguments that the list reports. A `context_length` or `n_ctx_train` beside them is the most that the weights allow, and is never printed as the context. When a list has only such a value, it is printed with that remark. OpenRouter's list gives the context of the service itself, so its `context_length` counts. `efforts` is always printed as missing, unless the list itself names them.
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
- **R37** (modified) [M4], v0 spec, the lines on `images: true`
  - Reads now: "`opencode` says yes only when the role sets `images: true` in `factory.yaml`; the default is false."
  - Will read: `opencode` and `pi` say yes only when the entry of the model at its endpoint has `images: true`. The default is false.
- **R38** (modified) [M4], v0 spec, "Usage"
  - Reads now: "When a CLI reports only tokens, the adapter MUST estimate cost from a price table and set `costEstimated: true`."
  - Will read: the cost of a session of OpenCode or pi is that of R29.
- **R39** (modified) [M4], v0 spec, "Reasoning"
  - Reads now: the adapter passes the value as the effort of every request, "and with `off` MUST pass none".
  - Will read: a model's `efforts` say which values a role may have there (R4). With `off` the adapter MUST send the effort `none`. For a model that lists no efforts it sends no effort.
- **R40** (modified) [M4], v0 spec, "Privacy"
  - Reads now: "The adapter does this through OpenRouter's provider data-policy settings".
  - Will read: the adapter sends these settings, and the gateway refuses a request that lacks them. An own endpoint is used in a strict run only by the rule of R17.

## Leaves

| Leaf | M2 | M3 | M4 |
| --- | --- | --- | --- |
| Gungnir | R2 to R7 | the sandbox's list of gateways | R30 |
| Gleipnir | R10 to R12 | R13, R15 to R20 | R21, R26 |
| Odin | R2, R4 to R9, R31, R32 | R14 | R1, R19, R22 to R30, R32 |
| yggdrasil | none | the recording script | R33 to R40, the smoke tests, the page on endpoints |
| ouroboric | none | none | the scripts that write a config |

## For the plan

`tasks.md` gives each of these a place, from §5.9 and §11 of the design:

- the credential gateway design and its change: a note that this change takes the place of step 3
- the agent adapters design and the pi adapter design: one path for pi, a package for each kind of endpoint for OpenCode, and the facts stand with the model
- the layers design, §5.5: what a repository's defaults may not hold
- the process library design and the graph editor design: a graph may name an agent and a model
- the loop experiments design and its scripts: the place of an arm is its run file
- the change `a-run-that-waits`: the credentials of the recorded places
- the company's change of 2026-12-21 on commands, and its page on setting up a host
- the operations page on local models: a page on endpoints
- the scripts `ygg-models.sh`, `ygg-proof-run.sh` and `ygg-smoke-pi.sh` in ouroboric, and `ygg-smoke-real.sh` and `ygg-smoke-gateway.sh` here
- the blind copy for a retrospective: it hides the names of endpoints and models

## What stays a risk

- Signed reasoning is kept by pi and by OpenCode's OpenRouter package against the stand-in, and is untested against OpenRouter. So are the marks for a cache.
- How OpenRouter treats `reasoningEffort` is untested. It took a made-up field without a word.
- OpenCode's OpenRouter package loses reasoning that comes as plain text with no `reasoning_details`. In the paid run no answer of OpenRouter was like that.
- A provider may hold reasoning that has to come back unchanged in a form that this rule does not know. Then OpenCode is not stopped.
- A server that ignores a setting without a word cannot be found out. Only the operator's stated fact stands for it.
- The bound on the cost of an answer without cost or tokens is rough, and is meant to be too high.
