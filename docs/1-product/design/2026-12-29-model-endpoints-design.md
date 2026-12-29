---
title: Model endpoints design doc
status: accepted
date: 2026-12-29
related: [../charter.md, ../roadmap.md, 2026-12-24-credential-gateway-design.md, 2026-10-25-local-models-design.md, 2026-12-20-agent-adapters-design.md, 2026-12-20-pi-adapter-design.md, ../../2-engineering/specs/2026-10-25-local-models.md]
style: direction
---

# Model endpoints design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Opus 5.6), from a conversation held 2026-12-29 |
| **Within** | Gungnir holds the schema of an endpoint and of a model; Gleipnir holds the gateway, its lists and the agent adapters; Odin starts the gateways, checks the endpoints and counts the money |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

## 1. Summary

`ygg` treats each kind of model as a case of its own today. Claude goes through the credential gateway, OpenRouter
goes straight through the firewall, and a local model has a network, a gate and a server that `ygg` builds and runs.

This design leaves one kind. A model is served by an **endpoint**: an address that speaks a known protocol, with a
credential or without one. `ygg` knows a list of endpoints, and every session reaches its model through the
gateway. Who serves the model, with which engine and on whose machine, is not `ygg`'s matter.

It also takes two things apart that are one word today: which model a step needs, and where that model runs. The graph
says the first. The operator says the second, for each run.

```text
session in its sandbox  -->  gateway of the endpoint  -->  api.anthropic.com
   (a placeholder)            (holds the credential,   -->  openrouter.ai
                               checks each request)    -->  a server on this machine
                                                       -->  a server on another machine
```

So the model gate, the model network, the engine's image and the `ygg models` commands leave Yggdrasil. Help to run
a server of one's own becomes a separate thing that nobody has to use (§9).

## 2. Intent

The founder, after measuring a faster engine for a local model and finding that it needs a change in Gleipnir:
"Serving a model and its engine is something that ygg or gleipnir should be decoupled." And on what it should
become: "cloud or local should feel and integrate the same way."

And on who decides: "I'd like to respect the model and agent chosen for a particular step on a graph, but the cloud vs
local inference is a user decision in the end, similar to a provider in openrouter." The choice "isn't a graph
configuration, but a run configuration".

The local models design of October promised that a new model is a matter of configuration. It kept the promise for
the weights and the flags, and missed it for the engine, because the server's image lies in Gleipnir beside the gate
that guards it. The engine is only where it showed first. As long as `ygg` has a local case, each new way to serve a
model needs new code.

## 3. Goals, non-goals, anti-goals

### Goals

1. A graph says which agent and which model a step needs. The operator says who can serve that model, and each run says
   who does.
2. Nothing else in a run depends on where a model is served, except through the facts that its endpoint states: not
   the sandbox, the checks before the start or the ledger's fields.
3. A new engine, new weights, new flags or another machine changes nothing in Yggdrasil and needs no new `ygg`. §5.5
   names the one exception.
4. No session holds a real credential of any model provider. This finishes step 3 of the
   [credential gateway](2026-12-24-credential-gateway-design.md).
5. A sandbox can reach no provider and no model server, only the run's gateways.
6. An operator connects any server that speaks the protocol with a few lines of config.
7. A model that no endpoint of the operator serves, or a choice that nobody made, stops a run before anything starts, as
   far as the graph alone can tell. A server that is down, a wrong name or a rejected credential stops it before its
   first session.

### Non-goals

- **Running a server:** to build, start, stop, tune or load one, or to look after a graphics card. The operator
  does that, as with the container engine.
- **The starter kit for local models.** It gets a design of its own (§9).
- **Translation between protocols.** An adapter works with an endpoint that speaks the protocol it needs.
- **Claude Code on a local server.** The shape allows it, since an endpoint says which protocol it speaks. It is a
  later change.
- **A choice that `ygg` makes by itself during a run:** no fallback and no spreading of load.
- **Rules for where a step runs,** such as "what runs side by side goes to the cloud". A rule is the operator's own
  script. `ygg` takes its result (§5.3).
- **A cap on spending at the gateway.** That stays a later step of the credential gateway.

### Anti-goals

- **Code that asks whether a model is local.** A difference is a stated fact of the endpoint, such as whether it is
  paid.
- **A wider sandbox.** No session gets a route to the host or to a server.
- **A credential that can reach another endpoint than its own.**
- **A graph or a project that names an endpoint.** It may name a model. If it named the place, a repository would choose
  where the prompts go.
- **A quiet move to another place.** A run that was asked to stay on this machine never goes to the cloud by itself.
- **An easier check because it is only local.** Every endpoint of a protocol has the same list of what may pass. The
  two that `ygg` knows can add demands to it, never take one away.

## 4. What is there today

| | Claude | OpenRouter | Local model |
| --- | --- | --- | --- |
| The way out of the sandbox | the run's gateway | the firewall opens the provider's address | the server's own network |
| The credential | in the gateway | in the session | none |
| Who checks a request | the gateway, against a recorded list | nobody | the model gate: one path, one model |
| Before the first session | the model's name is looked up in the list | nothing | the server is asked to load the model |
| Limits and price of the model | known to the agent's program | known to the agent's program, unless the role gives a price | the model list |
| Reasoning effort | a role's is ignored | the role's, and `high` when it sets none | the model list's; a role that sets one is refused |
| Dollar caps | not counted for a subscription | counted | not counted, by the model's name |

- **Gleipnir builds the engine.** The recipe of the server's image holds the commit of llama.cpp, the CUDA build and
  the start command, in `sandbox/`, which is guarded. The commit moved three times in December. Each move is a
  change to a guarded path that guards nothing, then a pin in Odin, a pointer here and a new `ygg`.
- **A run does not need to know the engine.** It uses the server's network, name and port, two calls of
  llama-server's own (its list with a load status, and the load), and the file that tells the gate the allowed model.
- **`ygg models` has twelve subcommands,** most of them moved from scripts into `ygg` in December, so that someone
  with only Yggdrasil can run a local model.
- **A graph names no model.** A step names a role, and the operator's `factory.yaml` gives each role its agent and model.
  The schema of a graph pack has a place for both, which no graph fills and no code reads. A library graph, which is
  what we use, has none.
- **A model's name holds its place:** `local/…` or `openrouter/…`. The same model in two places is two models to `ygg`.
- **OpenCode and pi each have two paths in their adapter.** The local one already uses a general provider for the
  OpenAI protocol, with an address, limits and a price. The other uses the program's built-in OpenRouter provider.
- **One local model for a run.** `ygg` refuses a graph whose roles name two, because the server holds one at a time
  and the gate allows one. Two runs at once on two local models disturb each other.
- **The gateway holds one credential for one provider,** whose name is fixed in the program. Its list belongs to the
  pinned version of Claude Code. It refuses five ways in which a request can make the provider fetch or run
  something.
- **The operator's server already listens on `127.0.0.1`,** where the interactive tools use it.
- **Measured on 2026-12-29** (native Linux, rootless Podman 6.2.1): a container on the engine's default network
  cannot reach a server that listens on `127.0.0.1` of the host. A Unix socket of the host, given to the container,
  can be reached, also with the gateway's own restrictions (no root, no capability, a read-only file system).

## 5. The design

### 5.1 An endpoint

**Decided.** `ygg` knows endpoints, and cloud and local ones are the same kind of thing.

**Proposed.**

```yaml
# the operator's factory.yaml
endpoints:
  claude:                                             # known to ygg: only the credential is given
    credential: {command: [op, read, "op://factory/claude/token"]}
  openrouter:                                         # known to ygg
    credential: {env: OPENROUTER_API_KEY}
    models:
      glm-5:
        {as: z-ai/glm-5, context: 200000, output: 32000, efforts: [low, medium, high], price: {input: 0.60, output: 2.20, cache_read: 0.11}}
      glimmer-1.5-30b:
        {as: example/glimmer-1.5-30b, context: 131072, output: 32768, images: true, price: {input: 0.20, output: 0.80}}
  home:                                               # the operator's own; the name is free
    url: http://127.0.0.1:8088/v1
    paid: false
    private: true
    models:
      glimmer-1.5-30b: {context: 262144, output: 32768, images: true}
```

The values are examples.

| Field | Meaning | When it is left out |
| --- | --- | --- |
| `url` | the address, up to the part that the protocol adds | refused |
| `api` | the protocol: `openai` (chat completions) or `anthropic` (messages) | `openai` |
| `credential` | the source: a command, or the name of a variable in the environment, which `ygg` takes out of what it starts | the endpoint needs none |
| `paid` | its sessions cost money by use | `true`, so an unknown endpoint counts towards the caps |
| `private` | the operator states that nothing sent there is kept or used by others | `false` |
| `inactivity` | how long a session may wait for output before it is ended as stalled | the role's |
| `models` | the models it serves, with the facts of each (§5.2) | it serves none; `claude` serves those on its gateway's list |

- **Two endpoints are known to `ygg`:** `claude` and `openrouter`. What it knows of them is data in one table: the
  address, the protocol, whether it is paid, and what `privacy: strict` asks of it. `claude` is unpaid, since its
  credential is a subscription's. They follow the same path as every other endpoint. Without a `credential` they read
  the variable that they read today.
- **The config cannot bend a known endpoint.** `url`, `api`, `paid` and `private` are refused on it, and so is an
  endpoint of the operator's own at a known one's address. Otherwise one line could switch off a dollar cap or the
  strict check.
- **`api: anthropic` is refused on an operator's own endpoint** until the later change that brings Claude Code there.
- **A credential goes only over HTTPS, or to this machine.** The certificate must be a public one, and the credential
  has at least 20 characters and no space, both as today. A server without a credential may be at a plain address on
  the operator's network. Whoever is on that network could then read the prompts and change the answers, so
  `ygg doctor` warns, and `privacy: strict` refuses it.
- **An address is an address and nothing more.** A user, a query or a fragment in it is refused. Nobody follows a
  redirect. `localhost` counts as this machine. Any other name that leads to this machine, to a link-local
  address or into the run's own network is refused, each time it is looked up.
- **Endpoints belong to the operator.** `ygg` refuses the block in a file inside a git work tree, as it refuses the
  command of a credential today. A graph's pack and a repository's defaults may hold neither `endpoints` nor `serve`
  nor `replace`.
- **The operator's word is on record.** A run prints which of its endpoints are called unpaid or private, and keeps it.
  `ygg doctor` warns about an unpaid endpoint of the operator's own that has a credential and is on another machine.
- **The format changes once.** The blocks `credentials` and `models` go, with no period in which both work, and
  `ygg doctor` shows the new lines for the old ones. Waiting runs are ended or finished first. A paused run goes on
  with the new config, which gives it its models and its places, since it recorded no place. A command that only reads
  or cleans an old run still takes its old config.

### 5.2 A model and its facts

**Proposed.** A model has one common name, such as `glimmer-1.5-30b`: the maker's name for it with its version, in
lower case. Graphs and roles use that name and no other. An alias such as `opus` is a name that only `claude` serves.
Each endpoint lists the models it serves under their common names, and `as` gives the endpoint's own name where it
differs. So the same model may stand under several endpoints.

- **The facts stand with the model at its endpoint,** since they differ from place to place: its context, its longest
  answer, whether it reads pictures, the reasoning efforts it takes, and its price. The role's `images` and `price` go.
- **`context` and `output` are needed for every model** that OpenCode or pi uses. Claude Code knows its own models, so
  `claude` needs no `models`: it serves the names and the aliases on its gateway's list, such as `opus`.
- **A paid model has a price,** with input and output above 0. A missing price for cached tokens counts as the input
  price, never as 0. The caps count this price, and `ygg doctor` warns when OpenRouter's public list says another.
- **The role keeps `reasoning`,** which is a choice. A role that sets none gets `high`, or the highest that the model
  takes. `off` stays allowed. An effort that is not among a model's `efforts` is refused. A model that lists none, as on
  `claude`, takes none: the server decides, and the table of §5.3 says so where a role asks for one. So a run can move
  to such a place without a change to its roles.
- **`ygg endpoint models NAME` prints entries to paste,** from the endpoint's own list. It sends no credential.
  Servers differ in what they tell, so a missing fact is printed as missing.

What this costs: an operator writes the facts of an OpenRouter model, which the agents' programs look up for
themselves today. In return, a price or a limit never changes in the middle of a run.

One name does not mean one quality. A local copy of a model is often compressed, and may answer less well than the one
in the cloud. That the two carry one name is the operator's word. The record keeps the place, so runs can be compared.

### 5.3 Which model, and where

**Decided.** The graph chooses the agent and the model. The operator chooses the place, for each run. The operator may
also replace the graph's choice of a model, when they write that down. Rules for the place live outside `ygg`, and what
they produce is a plain file.

| Question | Who answers | Where |
| --- | --- | --- |
| Which agent and model does this step need? | the graph; the operator where it is silent, or by a written replacement | the graph's `roles`; `roles` and `replace` in `factory.yaml` |
| Who can serve that model? | the operator, once | `endpoints` in `factory.yaml` |
| Which of them serves it in this run? | the operator, for each run | the run's `serve` |

**Proposed.**

```yaml
# the graph: what it needs, never where
roles:
  planner:     {agent: claude-code, model: opus}
  implementer: {agent: opencode, model: glimmer-1.5-30b}
  reviewer:    {agent: opencode, model: glimmer-1.5-30b, reasoning: medium}
---
# the operator's factory.yaml, only to change what a graph chose
replace:
  acme/website:
    reviewer: {agent: opencode, model: glm-5}
---
# the run file: where, never what
default: [home, claude, openrouter]
steps:
  implement-simplicity: openrouter
```

**What a step needs:**

- **A graph gets a key `roles`,** with the agent, the model and the reasoning effort of each. It is new for a library
  graph, and a graph pack has its beginning. A realm's pack may not hold it. A step that needs a model of its own gets a
  role of its own, so a step gains no new field.
- **Each graph's choice holds for its own steps,** also when another graph includes it. Two graphs may both have a
  `reviewer` with different models, and neither changes the other. A graph that wants another model in a part that it
  includes gives that part another role, which a part can offer as a parameter today. Where the included graph is
  silent, the graph that includes it answers.
- **`roles` in `factory.yaml` answers where the graph is silent,** as for our own graphs, which name no models today and
  need not. A repository's suggested roles do the same, and the operator's go before them. An entry may also hold only
  limits, such as `inactivity`. Where the graph chose, the agent and the model of an entry are not used, and the run
  says so.
- **Only `replace` changes what a graph chose.** It names the graph that is run, because roles such as `implementer` have
  the same name in many graphs, and an entry for one must not reach another. Agent, model and effort are replaced
  together. Only the operator has it. An entry reaches the steps of included graphs too. An entry for a role
  that the graph lacks is refused. A run shows each replaced role, and what it was before.
- **A role that nobody gives an agent and a model is refused.**

**Where it runs:**

- **`ygg run --serve FILE`** takes the run file. `--serve home,claude` is short for a file with that `default` alone. An
  operator's standing choice may stand in `factory.yaml` as `serve`. It holds a `default` and no steps, since steps
  differ from graph to graph. A run file takes its place whole.
- **The choice for a step** is its entry in `steps`. Without one it is the first endpoint in `default` that serves the
  step's model in the protocol of its agent. So a subscription for Claude Code never serves another program.
- **`default` looks at nothing else.** When that endpoint cannot give what the role asks for, such as an effort that is
  not on its list, the run is refused. It does not try the next one: one missing fact would otherwise send prompts from
  this machine to the cloud.
- **A run never uses an endpoint that its choice does not name.** `--serve home` means on this machine or not at all.
- **With no choice given,** neither a run file nor `serve`, a model that one endpoint serves goes there. A model that
  several serve is refused, and the message lists them.
- **A step's name** is its node in the graph as it is run, and a reviewer's is the node's with its own, such as
  `implement-quality`. A step that runs many sessions has one place for all of them. A name that the graph lacks is
  refused, so a slip of the pen cannot send a step elsewhere.

**Before anything starts:**

- **The whole graph is checked first,** also for a run that works in the project itself: before a copy of the project, a
  container or a question for a credential. The message names every step without a place at once, with its model and
  what to add. A step that may be skipped needs a place too.
- **`ygg run --dry-run` stops there** and prints each step with its agent, its model, its place, the context and the
  longest answer there, and whether it is paid. As data it also says who else could serve the step, and whether its
  sessions may run beside others, and how many. That is what a rule needs, such as "one after the other at home, side
  by side in the cloud".
- **Every run prints the same table,** and records it.
- **Pictures are the one need that only a later step can settle.** A reviewer gets pictures when the spec names a user
  interface. The table marks such a step when its place reads none, and the run is refused after the spec, as today.

**Later in the run:** a resume keeps the recorded places. `ygg run resume --serve` replaces them for the sessions to
come, with the same checks for the steps that are left, such as when the graphics card is needed for something else. It
asks for the credential of an endpoint that is new to the run. A resume reads the roles again from the config, as today,
so a run whose model keeps failing can be saved with another one. It prints and records what changed. A recorded endpoint
that has gone from the config stops the resume, by name.

An agent that starts a run can write a run file too. It can then choose among the operator's endpoints and no others,
and the caps hold.

### 5.4 One door

**Decided.** Every model is reached through the gateway.

**Proposed.**

- **One gateway for each endpoint that the run uses.** Each is the same small program in a container of its own, on
  the run's one internal network, with at most one credential and with one address. No code in it could then send a
  credential to the wrong place. A placeholder is known only to the gateway of its session's endpoint. The cost is one
  more small container for each endpoint.
- **The program itself still holds the addresses of `claude` and `openrouter`,** and takes no other for them. Only an
  endpoint of the operator's own sends its name and port, over the pipe, once, before anything listens.
- **A server on this machine is reached through a socket.** `ygg` listens on a Unix socket in a private folder, gives
  that one socket to the gateway's container, and carries the bytes to the one address of the endpoint. A session's
  sandbox never sees it. This gateway joins no network with a way out, as the model server's gate has none today.
- **A server on another machine is dialled as a provider is:** `ygg` looks up the name, and the gateway dials only
  those addresses.
- **The firewall opens the run's gateways, and no provider or server.** A list of hosts that names an endpoint's address
  is refused, in every umbrella of the run.
- **An answer that holds the credential is cut,** and the gateway asks for no compressed one, so that it can see it.
  Today it relies on the provider not to repeat the credential. That is too much to ask of any server.
- **The code that chooses an address or opens the socket is guarded** from its first line, in Odin as in Gleipnir.
- **The rest stays as built:** the placeholder for each session, the pipe, the beat, the reports, the restart, and
  the cleaning of what a dead `ygg` left.

A gateway that is itself broken could use everything the server offers at that address. That is so for the model gate
today.

**This changes rules of the accepted
[gateway change](../../2-engineering/changes/2026-12-25-credential-gateway-claude-code/proposal.md), and approving
this design decides them:**

| The rule today | The rule then |
| --- | --- |
| the provider's name is fixed in the program | fixed for the two known endpoints; the operator's word for others |
| always port 443 and a checked certificate | a checked certificate wherever there is a credential, except on this machine; port 443 for the two known endpoints, the address's own port for others |
| the container gets nothing of the host | a gateway for a server on this machine gets one socket |
| a run has one gateway, alone on its network | one for each endpoint, and nothing else on that network |
| the first line is always a token | an endpoint without a credential says so in that line |
| the answer passes as it comes | it is cut when it holds the credential, so the gateway asks for none that is compressed |
| a request of its own only after a rejected token | also the small request of §5.6 |
| it joins two networks | one, when it has a socket |

### 5.5 What passes

**Proposed.**

- **One path for `openai`:** `POST` to the protocol's chat completions. So a session cannot load a model, read
  another session's prompt from the server or change a setting. That is what the model gate guards today, and its
  tests move to the gateway before the gate goes.
- **What is allowed comes from a recording** of OpenCode and of pi, at the versions that Gleipnir pins, as for Claude
  Code. No config relaxes the list.
- **The list depends on the program, not on the server.** A program sends back parts of what a server answered, such
  as its reasoning. So the recording makes each program send every field that it knows, against OpenRouter,
  llama-server and a stand-in that answers in each known style. A field that was still missed is refused, and needs a
  new `ygg`. **That is the one exception to goal 3.**
- **The model is the one of the session's step,** by the endpoint's own name for it. For this protocol the closed ways
  are also: a list of other models and the routing between them, a model name that lets the provider choose, a suffix
  that adds a web search, tools that the provider runs, its plugins, and a picture or a file given by its web address.
- **`privacy: strict` is checked at the door.** On OpenRouter the gateway refuses a request that lacks the strict
  settings, which today only the adapter puts in. On an endpoint of the operator's own, strict needs `private: true`
  and no plain address on the network.
- **The body is passed as it was checked,** and the answer is streamed as it comes.

What this costs: each move of the OpenCode or pi pin needs a new recording. The part with the stand-in and a local
server is free. The first lists also need a paid part, which is made together with the proof of §10.

### 5.6 Before the first session

**Proposed.** For each model at each endpoint that the run will use, the endpoint's gateway makes one very small
request when `ygg` asks for it over the pipe. The request has a fixed body, with the strict settings in a strict run,
and no session can cause it. It proves the server, the credential, the model's name and the way between the gateway
and the server.

- **It is the same for all endpoints.** For Claude it asks to count the tokens of one word, which is free. The gateway can
  make that request already, though only after a rejected token. For `openai` it asks for one token, and offers one
  tool, since every answer of a step comes through a tool.
- **It also loads a local model,** without a call of one server's own: llama-server and LM Studio load a model on
  its first request by default. The wait is up to five minutes, as today.
- **What it costs:** a few input tokens and one output token of each paid model, each time a run starts or goes on.
- **`ygg doctor` spends nothing and sends no credential.** It asks an endpoint for its list of models, and says what it
  could not check.

### 5.7 Money

**Proposed.**

- **The dollar caps count the paid endpoints.** `paid` decides, and no longer the model's name.
- **A paid session with tokens and no cost is refused,** as today.
- **An unpaid endpoint may have a price.** Its sessions then show what they would have cost elsewhere, marked as an
  estimate, as local ones do today. Without a price they show tokens only.
  Claude Code's own figure stays, as an estimate.
- **The ledger names the model, the endpoint and the endpoint's own name for the model** for each session, and says
  whether it was paid. A comparison of two runs shows a change of place as a difference of its own. Lines from before
  do not, so one function still reads their names as today. It is the only place that does.

### 5.8 Several models, several runs

**Proposed.** `ygg` no longer refuses a graph that names two local models, nor cares about a second run. How many
models a server holds, and how it queues requests, is the server's matter. **This turns back a decision of 2026-10-25,
that a run uses one local model,** from step M4 on.

What this costs: with one graphics card, a change of role can mean a change of model, and the session waits for it.
The checks of §5.6 then load one model after the other, and the first session may load its own again. A session that
gets no answer for longer than its role's `inactivity` is ended as stalled, so a slow server gets a larger
`inactivity` at its endpoint. The page for operators says so.

### 5.9 What leaves Yggdrasil

| What | Where it goes |
| --- | --- |
| the recipe of the server's image, its start script and its build (`ygg models build`, `image`) | the operator's own setup; the company keeps its recipe in the ouroboric repository |
| the model gate and the file of the allowed model | gone; the gateway does its work |
| the model network, and its field in the sandbox's specification | gone |
| the model list, its schema, and the preset made from it | the facts of a model go to its endpoint; the rest becomes the server's own files |
| the other subcommands of `ygg models`, and the checks of the model server and the graphics card in `ygg doctor` | gone from `ygg`; the company's scripts keep what it uses |
| the second path of the OpenCode and pi adapters | gone; one path for every `openai` endpoint |

**Decided.** The `ygg models` commands leave `ygg`. This turns back, for the models only, the accepted change of
2026-12-21 that made commands out of scripts. Its reason still counts, that someone with only Yggdrasil can use a
local model. The answer is now a page that shows how to connect common servers, and the kit of §9.

Scripts that rely on what leaves, and change with it: in ouroboric `ygg-models.sh`, `ygg-proof-run.sh`,
`ygg-smoke-pi.sh` and the experiments' scripts; in Yggdrasil `ygg-smoke-real.sh` and `ygg-smoke-gateway.sh`. Those
that write a config change at the switch of §8. The blind copy for a retrospective hides models by fixed prefixes of
their names, so it must learn the names of the endpoints.

## 6. The server that runs today

- **The present server is an endpoint already.** It answers on `127.0.0.1`, so it is the `home` of §5.1 as it is, and
  need not change. The operator changes the config once, at the switch of §8. The server's gate and network then lie
  unused until they are removed.
- **A new engine does not wait for this design.** The operator can run a server with any engine in the place of the
  present one. Until the switch, a run still needs the gate and the network beside it.
- **The company's server becomes simpler:** llama-server alone, from the recipe and the settings that the company's
  research chose, with the interactive tools and the factory at the same address.

## 7. Approaches considered

| Approach | What it trades | Verdict |
| --- | --- | --- |
| Leave it, and move the engine's commit when needed | no work now; each engine is a change to a guarded path, and one operator's engine becomes everyone's | turned down |
| Name the server's image in the model list, with the gate in a container of its own | a small change; `ygg` still runs servers and still has a local case | turned down by the founder in favour of the full step |
| Unify only the config, and keep three ways out | cheap; a local server must still be a container on `ygg`'s network, and the OpenRouter key stays in the session | turned down |
| A role that names the endpoint and the model in one, such as `home/glimmer` | less to learn; a graph could not name a model without its place, and moving a run means editing its roles | turned down by the founder |
| Rules in `ygg` for where a step runs | one tool does it all; a small language to learn, and never the rule that is wanted | turned down by the founder: the rule is outside, its result is a plain file |
| A ready-made proxy, such as LiteLLM, as the door | speaks to many providers; a large program would hold every credential, without the placeholder and the lists | turned down |
| **The gateway as the only door, endpoints as data, and a run file for the place** | a gateway for each endpoint and a second recorded protocol; one way for every model | **chosen** |

## 8. The order of work

**Proposed.** The proofs of M1 come before the change proposal. M2, M3 and M4 are built one after the other and reach
an operator together, as **one switch**. Their changes wait as stacked pull requests and merge together, when a run
works end to end, and the umbrella's pins move once. So a repair of today's `ygg` can still land and reach an operator
meanwhile. Before the switch everything is as today. After it, the config has the new block.

| Step | What | After it |
| --- | --- | --- |
| **M1** | Three proofs (§10): the socket under a real session's load; OpenCode and pi on OpenRouter through their general provider, with the first recordings; the small request against real servers | the open questions are answered, or the design comes back |
| **M2** | Endpoints and models in the config, the graph's `roles`, carried into the run's own copy, `replace` and `serve` with their checks and the dry run, agent, model and place kept for each step and no longer for each role, one path in the OpenCode and pi adapters, `ygg doctor` and `ygg endpoint models` | the model and its place are two things |
| **M3** | The gateway takes an address, speaks `openai` with the recorded lists, works without a credential, and makes the small request | the program can serve every endpoint |
| **M4** | A run starts one gateway for each endpoint that its steps use, and asks for those credentials, with the socket for a server on this machine; the money by `paid`; the smoke test of a local model without a graphics card; every script that writes a config. **The switch** | no session holds a real credential; cloud and local are one path |
| **M5** | The company's own server in the ouroboric repository, with its recipe, its own settings file and its scripts | the company needs nothing of `ygg models` |
| **M6** | The gate, the network, the image, the model list's schema and `ygg models` are removed, after the operator has run `ygg models clean`; the documents say what is true | a new engine touches nothing in Yggdrasil |

M4 needs M2 and M3. M5 can be built beside them, and the company switches to it after M4. M6 needs M4 and M5. Until M6
the file of the model list stays, read by `ygg models` alone. The check of the model server in `ygg doctor` goes at
the switch.

## 9. What comes after: a kit for local models

**Decided.** Starting with a local model can be made easier by a curated choice of models and engines. It is wholly
optional, and an operator can always bring their own. It may be scripts, or a product of its own under Ouroboric.

**Proposed**, for its own design to take up:

- **One thing joins the two:** the kit starts a server and prints an endpoint entry. `ygg` never calls the kit and
  does not know that it exists. A server from the kit gets no better treatment than any other.
- **It begins as optional scripts in the ouroboric repository,** out of the company's own server (M5). It becomes a
  product when others use it.
- **What it curates is measured:** a model, its weights, an engine, its settings and the graphics card they were
  measured on, from the company's research notes.

## 10. Open questions

The three proofs of M1 answer the first three. A failure sends that part of the design back.

- **Does the socket hold up?** Long streams, eight sessions at once, and a `ygg` that is killed. It must pass on native
  Linux with rootless Podman. A system with SELinux, a Podman machine under WSL2 and macOS are tried when somebody has
  one, and called untested until then. A server at an address on the network needs no socket.
- **Do OpenCode and pi lose anything that counts on OpenRouter** when they use their general provider in place of the
  built-in one? These must work: the reasoning effort, the strict settings, pictures, tool calls with the reasoning sent
  back, and the count of cached tokens. Losing OpenRouter's own figure of the cost is acceptable, since the entry has a
  price. It is tried with both programs on two or three models. It costs money, so it is run by the founder, with a
  limit that the founder sets first.
- **Does the small request work on real servers?** Loading on request is the documented default of llama-server and
  LM Studio. Ollama's page on the protocol does not say it.
- **Does a server take a reasoning effort for each request?** If it does, a local model gets `efforts` like any
  other. If not, its entry has none. The third proof tries this too, and the tool that the request offers.

## 11. Changes to other documents

- The credential gateway design and its change for Claude Code: this design takes the place of step 3 and changes the
  rules in the table of §5.4. Step 4, the documents, follows M6. The credential source stays as built, and moves into
  the endpoint.
- The local models design and spec: the rule of one model for a run ends at M4, and both are superseded at M6.
- The agent adapters design and the pi adapter design: one path for each adapter, and the facts of a model stand
  with the model.
- The layers design, §5.5: `endpoints`, `serve` and `replace` are on the list of what a repository's defaults may not
  hold. The agent and the model of a role may stand there, where the table lists models as the operator's own today.
- The process library design and the graph editor design: a graph may name an agent and a model for each role.
- The change for a run that waits: the waiting process gives what the run's recorded places need, not what the config
  names.
- The loop experiments design: weights, engine and effort no longer come from the model list, and the place of
  each arm is its run file.
- The v0 spec, on the roles, the sandbox's hosts and the caps.
- The company's change of 2026-12-21 on scripts and commands: a note that its model commands were turned back. The
  company's page on setting up a host.
- The operations page on local models: a page on endpoints takes its place, with examples of common servers.
- The roadmap: the steps M1 to M6.

## 12. Left to the builder

- The schema of `endpoints`, its messages, and how a wrong entry is named.
- The names of the gateways on the run's network, and how a waiting or resumed run finds them again.
- The socket's folder, its rights, and whether an open file can be handed over in place of a mount.
- How the errors of the `openai` protocol map to the rules for a used-up quota, a busy server and a rejected
  credential.
- How the ledger's new fields stand beside the old ones, what becomes of the count of local sessions in the records,
  and what the dashboard shows.
- How the experiments' scripts name the server that each cell uses.
- The shape of the dry run's data, and how `--serve` tells a file from a list of names.

## 13. Success

- The founder changes the engine of the local server, and no repository of Yggdrasil changes.
- A credential of one endpoint is found in no gateway but its own.
- A graph with one model on every step runs wholly at home, wholly in the cloud, and split by step, with three run files
  and no other change.
- A graph that asks for a model that no endpoint serves is refused with every such step named, and no folder,
  container or question for a credential came before.
- One run uses Claude, OpenRouter and a local model, and its config, its sandboxes and its ledger show no difference
  but the names, the prices and what is paid.
- A session on OpenRouter that prints its environment and reads its files shows no real credential, and cannot reach
  the provider's address.
- From a sandbox, nothing of the operator's server answers but a chat request for the role's own model.
- A run whose server is down stops before its first session, and says which endpoint did not answer.
- Someone who has only Yggdrasil and a server of their choice completes a run by following one page.
- A search of Odin, Gleipnir and Gungnir finds no code that asks whether a model is local, outside the one function that
  reads old ledgers, and no engine's name outside examples and recordings.
