---
title: "Research: whether LangChain or LangGraph fits the factory, and where"
status: draft
date: 2026-12-21
related: [2026-12-21-robin-comparison.md, curation.md, research-loops-graphs.md, research-stack.md, research-pi-headless-agent.md, ../1-product/design/2026-10-11-yggdrasil-v0-design.md, ../1-product/roadmap.md]
style: research
---

# Research brief: LangChain and LangGraph in the factory

Prepared 2026-12-21. The question was whether LangChain, LangGraph or their siblings (Deep Agents, LangSmith, the Go
port) could serve Yggdrasil, and at which seam.

**Answer [ANALYSIS]:** not as the engine, and not beside it. One part deserves a cheap trial: **Deep Agents as a fourth
agent adapter**, because its maker's published scores beat pi's
on two closed models and tie on an open one. Three ideas are worth borrowing in Go:
stopping at a node boundary, forking a run from a node, and running independent tasks side by side. OpenTelemetry
export, already on the roadmap, makes LangSmith an optional destination and not a dependency.

## How to read the evidence labels

- **[MEASURED]**: run on 2026-12-21, in a scratch folder, under the conditions given.
- **[READ]**: read in this tree's code or documents, or in the vendor's own documentation, source or registry entry.
  Vendor pages were read on 2026-12-21.
- **[ANALYSIS]**: reasoning from the above.
- **[UNVERIFIED]**: not confirmed; do not rely on it.

Paths such as `odin/internal/engine/engine.go` are in the component repos, read at their `main` of 2026-12-21.

## 1. What was already decided

| Where | What it says |
| --- | --- |
| [v0 spec §18](../2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md#18-decision-log) | "Orchestrator approach: own orchestrator", with LangGraph.js named as the alternative. "Frameworks: none as core", with CrewAI, LangGraph, AutoGen and ADK named |
| [curation §2.8](curation.md) | LangGraph: MUST, for the concepts: `interrupt()`, per-node checkpoints, time travel |
| [curation §2.9](curation.md) | LangChainGo: SKIP. "You need SDKs, not chains" |
| [research-loops-graphs §2.4](research-loops-graphs.md) | `Send`, checkpointers and `interrupt()`, with the caveat that the node re-runs from the top on resume |
| [research-stack §3](research-stack.md) | Python has the best ready-made checkpointing and the weakest distribution; start with files and git |
| [Charter](../1-product/charter.md) | "State lives in files and git", "No lock-in", "Language and runtime: Go" |

**Do today's facts change these? [ANALYSIS]** No conclusion is overturned. Three details have moved:

- LangGraph 1.2 and later has per-node timeouts, error handlers and a cooperative shutdown, so it now covers more of
  what an engine needs than the October notes describe ([fault tolerance][ft]).
- A typed resume schema, which the October note gives as advice, is now a feature ([interrupts][int]).
- The curated list has no entry for LangSmith or for Deep Agents' coding CLI. Both are assessed here.

## 2. What the factory does today

All of this section is **[READ]** unless marked.

- **The walk.** `odin/internal/engine/engine.go` moves one position through a list of typed nodes and saves `run.json`
  after each. The kinds are `exec`, `agent`, `gate`, `merge`, `pointer`, `loop`, `foreach`, `publish`, `tasks`, `init`,
  `fanout` and `grade` (`gungnir/schema/graph.go`). An unknown kind fails the run.
- **How much of Odin is the walk.** `engine.go` is 26 kB of the 622 kB of non-test Go in that package. The rest is the
  merge gate, realms, contracts, publishing, captures and escalation.
- **Resume.** A checkpoint is a commit plus a state line. A resume resets the leaf to it and restarts the interrupted
  node from scratch ([spec §4.3](../2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md#43-checkpoints-and-resume)). A
  resume refuses a graph pack, realm, prompt or skill that changed.
- **The ledger.** One JSONL file for each run. Each line holds the hash of the line before and is synced to disk;
  `run.json` keeps an anchor, so a line cut from the end is caught (`odin/internal/ledger/ledger.go`).
- **Gates.** A gate is a node of its own. The process exits, and `ygg approve` or `ygg reject` starts it again. Some
  gates cannot be switched off.
- **Side by side.** A `fanout` node takes `parallel: N`, and the reviewers of one attempt run together while every cap
  is under 80% used. The answers that arrived are kept across a stop (`keptAnswer`, `fanout.go`). Tasks in a `foreach`
  run one after another; "parallel agents with concurrency caps" is later work (spec §15.3).
- **Budgets.** Caps on tokens, turns and dollars, for each run and each day, are checked before every session
  (`odin/internal/budget/meter.go`).
- **The loop.** `jormungandr/loop.go` holds the attempt bound, typed findings with stable ids, disputes and one extra
  attempt. Its state lives in `run.json`.
- **Adapters.** `gleipnir/adapters/adapters.go` registers `claude-code`, `opencode`, `pi` and `scripted`. An adapter is
  a driver on a shared session runner: it builds a command and reads the event lines
  ([spec](../2-engineering/specs/2026-12-20-agent-adapters.md)). The pi adapter is 944 lines of Go without its tests,
  plus a 6 kB bridge.
- **Telemetry.** The ledger already names its fields after OpenTelemetry's `gen_ai.*` attributes (`gungnir/event.go`).
  Nothing in Odin exports them.

**Where a run's time goes.** On the measured runs it went to the leaf's checks and the reviewers. A local implementer
took 25 of 78 minutes on the medium item
([measurements](2026-12-20-local-and-claude-models-on-the-change-graph.md)). **[ANALYSIS]** A different graph engine
would shorten none of that.

## 3. What LangChain offers today

### 3.1 Packages, languages and licences

| Package | Version, date | Languages | Licence | Role |
| --- | --- | --- | --- | --- |
| [LangGraph](https://pypi.org/project/langgraph/) | 1.3.5, 2026-12-18; [npm](https://www.npmjs.com/package/@langchain/langgraph) 1.8.1 | Python 3.11+, JS/TS | MIT | graph runtime |
| [LangChain](https://pypi.org/project/langchain/) | 1.7.0, 2026-12-15 | Python, JS/TS | MIT | agent framework, built on LangGraph |
| [Deep Agents](https://pypi.org/project/deepagents/) | 0.7.53, 2026-12-14; [npm](https://www.npmjs.com/package/deepagents) 1.17.3 | Python, JS/TS | MIT | agent harness, built on both |
| [Deep Agents Code](https://github.com/langchain-ai/deepagents/tree/main/libs/code) (`dcode`) | 0.2.27 in source, marked beta | Python 3.14 only | MIT | coding CLI with a headless mode |
| [Agent Server](https://pypi.org/project/langgraph-api/) (`langgraph-api`) | 0.20.4, 2026-12-15 | Python | **Elastic-2.0** | the server and deployment runtime |
| [langsmith-go](https://github.com/langchain-ai/langsmith-go) | 0.36.0, 2026-12-16 | Go | MIT | a client of the LangSmith API only |
| [LangChainGo](https://github.com/tmc/langchaingo) | 0.1.18, 2026-12-14 | Go | MIT | community port, not LangChain's |

**There is no official Go runtime for LangGraph [READ].** The `langchain-ai` organisation's public Go repositories are
the LangSmith client, a Terraform provider, a file-system fork and an archived collector. LangGraph's own
[README](https://github.com/langchain-ai/langgraph) names the JS/TS library as its only equivalent. Community ports
appear on pkg.go.dev; none was assessed.

LangGraph and its SQLite checkpointer install 43 packages, 62 MiB. Deep Agents installs 58, 102 MiB **[MEASURED]**.
LangGraph had 25 releases in the last six months and Deep Agents 64 ([PyPI](https://pypi.org/project/deepagents/#history)).

### 3.2 LangGraph's execution model

- **Checkpoints** are written at each super-step, and finished nodes of a failed step are kept as pending writes. There
  are three durability modes. With `exit`, a crash loses the run; with `async`, there is a small risk of a lost
  checkpoint; `sync` writes before the next step ([checkpointers][cp]).
- **Storage** is SQLite "for experimentation and local workflows" or Postgres "for using in production"
  ([checkpointers][cp]).
- **Re-execution.** A retry, a crash resume and an `interrupt()` resume all run the node again from its start. The
  documentation calls this at-least-once and leaves idempotency to the application ([fault tolerance][ft]).
- **`Send`** runs one node for each item in parallel and merges the results with reducers
  ([Send](https://docs.langchain.com/oss/python/langgraph/graph-api-send-command)).
- **Time travel** replays or forks from an earlier checkpoint. Later nodes run again, model calls included
  ([time travel][tt]).
- **Shutdown.** `request_drain()` lets the current super-step finish, then stops with a resumable checkpoint
  ([fault tolerance][ft]).
- **Streaming** has modes for state, updates, model tokens and custom data
  ([streaming](https://docs.langchain.com/oss/python/langgraph/streaming)). Token streaming comes from model calls made
  inside LangChain. **[ANALYSIS]** A coding CLI in a container would reach it only as custom data.

**[MEASURED]** LangGraph 1.3.5 with SQLite and `durability="sync"`, on a graph of a plan, three `Send` workers and a gate:

| Test | Result |
| --- | --- |
| The process is killed inside the third worker, then resumed | the third worker ran again; the plan and the other two did not |
| Approve at an `interrupt()` | the command before the interrupt ran a second time |
| Change a finished worker's result in the SQLite file while the run waits at the gate, then approve | the run went on with the changed value and reported nothing |

The first is close to what Odin does in a fanout. The second is why a gate as a node of its own is the safer shape. The
third is what the ledger's hash chain and the hashes in `run.json` exist to catch.

### 3.3 Driving a coding CLI from a node

**[READ]** Nothing found in LangGraph's documentation offers a node type for an external agent process. **[ANALYSIS]** A
node would start the container command with an async subprocess, forward its lines through the stream writer and return
the parsed result. Node timeouts work on async nodes only, and an idle timeout needs a heartbeat call for each line
([fault tolerance][ft]). Killing the container, counting tokens and turns, telling a quota failure from an agent
failure, read-only roles and the firewall would all stay ours. That is Gleipnir's session runner, written again.

### 3.4 Deep Agents

- **Two sandbox patterns:** the agent runs inside the sandbox, or outside with the sandbox as a tool. A sandbox backend
  must supply one method, `execute()` ([sandboxes](https://docs.langchain.com/oss/python/deepagents/sandboxes)).
- **The local shell backend** runs commands "directly on the host system without any sandboxing"
  ([source](https://github.com/langchain-ai/deepagents/blob/main/libs/deepagents/deepagents/backends/local_shell.py)).
  **[ANALYSIS]** Inside Gleipnir's container that is what an adapter wants.
- **Local models** work through Ollama or an OpenAI-compatible URL. Some servers drop the system prompt silently,
  because Deep Agents sends it as an array; the documentation gives a workaround
  ([models](https://docs.langchain.com/oss/python/deepagents/models#openai-compatible-endpoints)).
- **Headless `dcode`** has `-n`, `--max-turns` and `--timeout`. The shell is off unless an allow-list is given. Usage is
  printed as a table for people; no event stream in JSON was found. It starts a local `langgraph dev` server for every
  session ([threat model](https://github.com/langchain-ai/deepagents/blob/main/libs/code/THREAT_MODEL.md)).
- **Claude models** go through an Anthropic API key
  ([integration](https://docs.langchain.com/oss/python/integrations/chat/anthropic)), so a Claude subscription does not
  cover them.

**The vendor's scores.** LangChain ran the harnesses on the same models, at medium effort, with three trials a task.
Terminal-Bench 4.0, pass rate and median cost of a task ([method](https://docs.langchain.com/oss/python/deepagents/benchmarks),
[data](https://github.com/langchain-ai/docs/blob/main/src/snippets/deepagents-benchmark-chart.jsx)):

| Model | Deep Agents | Vendor's own harness | pi |
| --- | --- | --- | --- |
| Claude Opus 5.5 | 57.0%, $1.87 | 52.6%, $1.57 (Claude Code) | 49.4%, $1.30 |
| GPT-6.1 Sol | 48.9%, $0.40 | 47.4%, $0.45 (Codex) | 36.2%, $0.16 |
| Kimi K3.1 Pro, open weights | 53.9%, $1.43 | none; Codex 58.6%, Claude Code 58.3% | 49.4%, $1.34 |

LangChain calls differences under about five points noise. By that rule Deep Agents beats pi on the two closed models
and ties on the open one. On the science subset it leads pi by 12 and 30 points on the closed models and ties on Kimi.
**[ANALYSIS]** These are a vendor's figures for its own product. They leave out OpenCode and any model that fits a 24 GB
card, which are the two cases the factory has.

### 3.5 LangSmith

- **Intake.** It accepts OTLP from any OpenTelemetry source. Its documented mapping includes
  `gen_ai.usage.input_tokens`, `gen_ai.usage.output_tokens`, `gen_ai.usage.cache_read.input_tokens` and
  `gen_ai.request.model`, all four of which the ledger writes. The mapping table lists `gen_ai.system` for the provider,
  not the ledger's `gen_ai.provider.name`
  ([OpenTelemetry](https://docs.langchain.com/langsmith/trace-with-opentelemetry)).
- **Price.** Developer is $0 with one seat and 5,000 traces a month; Plus is $39 a seat with 10,000
  ([pricing](https://www.langchain.com/pricing)). The price of a trace over the allowance was not read **[UNVERIFIED]**.
- **Retention** is 14 days for a base trace and up to 180 for an extended one on the cloud
  ([usage and billing](https://docs.langchain.com/langsmith/usage-and-billing)).
- **Self-hosting** is an add-on to the Enterprise plan and runs on Kubernetes with Postgres, Redis and ClickHouse or
  SmithDB ([self-hosted](https://docs.langchain.com/langsmith/self-hosted)).
- **Agent Server** on its own needs Postgres, Redis, a licence key and, unless air-gapped, egress to a LangChain address
  for licence checks and usage reports
  ([standalone server](https://docs.langchain.com/langsmith/deploy-standalone-server)).

### 3.6 Security record

LangGraph's repository lists 14 advisories from 2025-10-29 to 2026-12-17. Four concern unsafe loading of stored
checkpoints, one of them rated high with remote code execution
([advisories](https://github.com/langchain-ai/langgraph/security/advisories)). Deep Agents lists two, both on bypassing
its approval rules ([advisories](https://github.com/langchain-ai/deepagents/security/advisories)). **[ANALYSIS]**
Published advisories show a project that looks. They also show that the checkpoint store is an attack surface, which
matters where agents write files on the same machine.

## 4. The fit, seam by seam

The verdicts are **[ANALYSIS]**.

| Seam | Verdict |
| --- | --- |
| a. Replace Odin's engine | **Skip** |
| b. LangGraph beneath or beside Odin | **Skip** |
| c. Deep Agents as an agent adapter | **Trial**, on a frozen task, before any adapter is written |
| d. Products the factory builds | **Skip now**; decide with the first product that needs it |
| e. OpenTelemetry export of the ledger | **Adopt** the export (already planned); LangSmith optional |
| f. Prototyping graph shapes | **Skip** |
| g. Ideas Odin lacks | **Borrow** three |
| h. Robin, LangChain's own software factory | **Borrow** by reading |
| i. LangChainGo | **Skip**, as before |

### a. Replacing Odin's engine

- **How.** Rewrite the walk as a `StateGraph` in Python or TypeScript. Each node kind becomes a function that calls Go
  binaries or a port of them.
- **The case for it.** Parallel branches, fork, drain, typed resume values, a visual Studio and tracing would come
  ready-made and maintained. Parallel tasks are work Odin still has to do.
- **The cost.** It replaces about 4% of the engine package. The merge gate, contracts, budgets, realms and loop have no
  counterpart and would be rewritten or called across a language boundary. A single Go binary becomes a Python or Node
  environment.
- **Conflicts.** The charter's "Language and runtime: Go" and "State lives in files and git"; the decision log's "none as
  core"; the ledger's tamper evidence, which a checkpointer does not give (§3.2). A custom checkpointer that writes files
  is possible, since the interface is public, but it brings back the code the move was meant to remove.

### b. A LangGraph process beside Odin

- **How.** Odin starts a Python process for one stage, such as planning, and reads its result as one node.
- **The benefit.** `Send` and subgraphs inside a stage, with no rewrite.
- **The cost.** Two engines, two states to resume, two places that count budgets. A stop inside the sidecar is invisible
  to `run.json`.
- **Conflicts.** Odin is the ledger's only writer and checks the caps before every session. A sidecar that starts
  sessions passes round both. A sidecar that starts none has nothing left to do.
- If one is ever wanted, it should be an agent behind the adapter interface, which is seam c.

### c. Deep Agents as an adapter

- **How.** Use the JS package, since the sandbox's factory stack is already a Node image. A script of our own calls
  `createDeepAgent` with the local shell backend, an OpenAI-compatible model pointed at the model gate or OpenRouter, and
  the `ygg-submit` MCP server through [`@langchain/mcp-adapters`](https://www.npmjs.com/package/@langchain/mcp-adapters).
  It prints one JSON line for each event, and a Go driver reads them. `dcode` is the weaker base: it needs Python 3.14,
  starts a server and has no machine-readable event stream that this research found.
- **The benefit.** Possibly a better harness for open and local models than pi or OpenCode, on the evidence in §3.4.
  Owning the script also gives control over prompts, tools and compaction.
- **The cost.** An adapter near the size of pi's, plus a script to maintain against a 0.x package on PyPI that ships more
  than twice a week. The system-prompt problem in §3.4 must be tested against `llama-server`.
- **Conflicts.** None with the charter, which lists agent tools among the things that are swappable. Claude roles stay on Claude Code, because
  Deep Agents would bill the API. Tracing must be off and the firewall must refuse LangSmith's hosts.

### d. Products the factory builds

- **How.** A realm, or a choice in one, for products with LLM features: LangGraph.js in a Node service, or LangGraph in a
  Python one.
- **The benefit.** For a chat or agent product, threads, streaming and human approval are what LangGraph is best at. The
  libraries are MIT, so a template may use them.
- **The cost.** The realms today are a Go API, a React app, a Go tool and a local runtime. This needs a new one, with
  checks, a template and images.
- **Conflicts.** Agent Server is Elastic-2.0 with a licence key, so a template must not depend on it.
- **When.** No product on the roadmap calls a model. The first small LLM feature is better served by a provider's
  official Go SDK, as [curation §2.9](curation.md) says. A product whose core is a long conversation with tools reopens
  this.

### e. Observability and evaluation

- **How.** A command reads a finished ledger and sends OTLP: the run as the root span, then nodes, attempts and sessions.
  It stays outside the engine, so a run never depends on a collector. The ledger pairs start and finish lines but holds
  no span ids, so the exporter must derive them from the run id and the sequence number.
- **The benefit.** A trace view and long-term queries for the price of one mapping, with any backend.
- **The cost.** Small. The provider attribute needs a second name for LangSmith (§3.5).
- **Conflicts.** Sending prompts and transcripts to a hosted service publishes private work, so the default should be
  numbers and names only. LangSmith's 14-day base retention and Enterprise-only self-hosting make it a poor default for
  an open-source factory. [Curation §2.6](curation.md) already prefers Langfuse for self-hosting; nothing here changes
  that.
- **Evaluation.** `ygg metrics --compare`, `record.json`, the hidden suites and the loop experiments already hold this
  job. LangSmith's datasets would be a second place for the same facts.

### f. Prototyping graph shapes

- **How.** Sketch a graph in LangGraph and Studio before writing it in Voluspa.
- **The benefit.** Quick changes to topology, and a picture. Studio is free, though it needs a LangSmith account and key
  ([Studio](https://docs.langchain.com/oss/python/langgraph/studio)).
- **The cost.** What the experiments measure is the checks, prompts, models and reviewers. A sketch without them answers
  a question nobody asked, and with them it is seam a.
- **What exists.** A local lab library, the frozen tasks and `ygg graph` do this on the real engine
  ([loop experiments](../1-product/design/2026-12-17-loop-experiments-design.md)).

### g. Ideas worth borrowing

Each was checked against Odin's code, its commands and the backlog.

| Idea in LangGraph | What Odin has | What to borrow |
| --- | --- | --- |
| [Drain][ft]: finish the step, checkpoint, stop | An interrupt cancels the context, and the resume starts the node again. No command or flag stops at a boundary | "Stop after this node", so a planned stop does not throw away a paid session |
| [Fork][tt] from a checkpoint with changed state | No command. Done by hand once (backlog [B-260](../2-engineering/backlog.md#b-260-a-runs-accepted-answers-are-replayed-by-hand)), then by experiment scripts. `ygg replay` is planned | Name a run and a node; get a new run that keeps the earlier outputs and records its parent |
| `Send` over independent items | `foreach` is serial. The plan already holds each task's dependencies, and `fanout` already shares a budget safely | Independent tasks side by side, first where they are in different leaves |

Not worth borrowing: `interrupt()` inside a node, since Odin's gate nodes avoid the double run; pending writes, which the
fanout already has; idle timeouts, which the session runner already has; and node caching, because the planned scoped
checks and `recheck: changed` answer the same need with stricter rules.

### h. Robin

LangChain publishes its own software factory, [Robin](https://github.com/langchain-ai/open-swe) (formerly Open SWE), on
Deep Agents and LangGraph, under MIT. It shows that Deep Agents can carry a factory in daily use, but on LangSmith's managed
runtime: since 2026-10-16 every run plays on Managed Deep Agents, and the backend refuses to start without it. LangChain also
removed its plan and approval gates, on 2026-09-22. The guard on pushes to protected paths is off until an administrator lists
a path. Yggdrasil's gates and egress rules are stricter. What Robin does after a pull request opens is worth taking for the
GitHub remote of iteration 2. The full reading is in [Robin compared with ours](2026-12-21-robin-comparison.md).

## 5. Recommendation

**[ANALYSIS]**

1. Keep Odin. Record LangGraph as considered twice and declined, for the reasons in 4a.
2. Run the trial below before deciding on a Deep Agents adapter.
3. When OpenTelemetry export is scheduled, build it neutral, with LangSmith as one address among several.
4. Put "stop after this node" in the backlog, and add the fork's recorded parent to B-260.

### The cheapest experiment that could prove this wrong

The recommendation is most likely to be wrong about how much a harness matters. Test that first, without an adapter:

- Take one frozen task and one local model. Run OpenCode, pi and a Deep Agents script of about 100 lines, three sessions
  each, in the same work image. Score each on whether the leaf's checks pass, with turns, tokens and minutes.
- The Deep Agents sessions start by hand in the sandbox and their diffs go through the same checks, so nothing in Odin or
  Gleipnir changes.
- **Write the adapter** if Deep Agents passes clearly more often than both, and repeat with six sessions before trusting
  it. **Drop it** if it ties: a fourth adapter that ties is only maintenance.
- First check, in minutes: does `llama-server` receive the system prompt? If not, every score is void.

### What would change the answer

| If this happens | Then |
| --- | --- |
| An official LangGraph runtime for Go appears | look at a and b again; the language conflict goes, the state conflict stays |
| The factory becomes a hosted, multi-user service | compare durable engines again, with Temporal and DBOS first, because both have Go SDKs |
| A product needs long agent conversations as its core | open seam d with a realm proposal |
| Deep Agents wins the trial | write the adapter |
| LangSmith's self-hosting becomes available outside Enterprise | compare it with Langfuse |

## 6. What was not verified

- The prices of extra traces, and what LangSmith does with a trace sent long after its run ended.
- Deep Agents against `llama-server`, on any model that fits one consumer GPU, or against OpenCode. No session was run.
- LangChain's benchmark figures. They were read from the chart's data and not reproduced.
- That `dcode` has no machine-readable output. Its help text and headless source were searched, and its ACP server mode
  was not tried.
- The Go community ports of LangGraph: seen in a search, not read.
- Whether OpenTelemetry's agent conventions are still in development. The page that curation cites was not found at its
  old address.
- The tamper test changed a SQLite file with full write access. It shows that LangGraph does not detect the change, not
  that an agent in the sandbox could make it. The encrypted serializer was not tested.

[cp]: https://docs.langchain.com/oss/python/langgraph/checkpointers
[ft]: https://docs.langchain.com/oss/python/langgraph/fault-tolerance
[int]: https://docs.langchain.com/oss/python/langgraph/interrupts
[tt]: https://docs.langchain.com/oss/python/langgraph/use-time-travel
