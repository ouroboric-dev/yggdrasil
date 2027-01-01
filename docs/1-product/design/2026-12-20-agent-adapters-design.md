---
title: Agent adapters design doc
status: proposed
date: 2026-12-20
related: [../roadmap.md, ../../2-engineering/backlog.md, ../../5-research/2026-12-20-change-graph-shapes-by-task-size.md]
style: direction
---

# Agent adapters design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Sonnet 5.5), from a brainstorming session held 2026-12-20 |
| **Within** | the engine: Gungnir holds the contract, Gleipnir the adapters, Odin the run |
| **Engineering specs** | none yet. A spec and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the session. **Proposed** is the author's call, with its reason.

> **Changed by [model endpoints](2026-12-29-model-endpoints-design.md) (2026-12-29), from the switch to endpoints
> on.** A role's model has no place in its name, so there is no `local/<name>` and no `openrouter/<id>`. What an
> adapter gets is the endpoint that serves the step: its protocol, the gateway's address, a placeholder, and what the
> entry of the model says of its sizes, pictures and efforts. So these go:
>
> - `RunsLocal`, `Hosts` and `Paid` of the capability list: no sandbox opens a model's host, and `paid` is a word of
>   the endpoint.
> - the model list in `agent.Env`, and the helper that both adapters call for it.
> - the role's `images` and `price` (§5.1).
>
> The registry and the session runner stand.

## 1. Summary

Adding a third agent adapter today means copying 400 lines of session code and editing three places in Odin that
switch on the agent's name. This design makes an adapter small and local: it builds a command, reads its own events
and says what it can do. One session runner in Gleipnir owns everything else: the process, the silence guard, the
transcript, the caps and the failure kinds. Odin learns the adapters from a list and asks them, instead of naming
them.

The first reason is to add `pi`, a second local-model harness next to opencode. The second reason is a bug the
current shape hides: a local model's session was ended as stalled while it ran the test suite, because the silence
guard lives in one adapter and counts only printed events. In the runner it can count a running tool call.

## 2. Intent

- **Decided:** adapters follow ports and adapters. The port is small, and an adapter does not reach into Odin.
- **Decided:** refactor first, then add `pi`. A third adapter on the present shape would copy the duplication.
- **Decided:** the operator list is one person for now, so `factory.yaml` may change its format once, with no
  compatibility layer. The founder rewrites their own configs.
- **Decided:** the scope is the large one: the runner, the registry with capabilities, and the `options:` block.
- **Proposed:** four stacked pull requests, each green on its own, so a failure points at one step (§6).

## 3. Goals, non-goals, anti-goals

### Goals

1. A new adapter is one package in Gleipnir and one line in a list. Odin, the schema and `doctor` change only when
   the adapter brings a new kind of setting.
2. One silence guard, one transcript writer, one set of caps and one failure sorter, used by every adapter.
3. No behaviour change for a run that works today: the same ledger events, the same transcripts, the same failure
   kinds and the same exit codes.
4. A session that runs a long tool call is not ended as stalled, for adapters whose events say a tool started.

### Non-goals

- The `pi` adapter. It gets its own design once this one lands (§7).
- Changing the sandbox, the checks or the secret scan. Gleipnir guards them, and this design does not touch them.
- Changing the role fields every agent has: `model`, `reasoning`, `price`, `inactivity` and `images` stay where
  they are (§5.3).

### Anti-goals

- A plugin system that loads adapters at run time. The list is compiled in, as it is today.
- An adapter interface so wide that a scripted test adapter needs to fake half of it.
- A refactor that lands with its tests changed to match. A test that fails after a step is a finding, not a thing
  to edit.

## 4. What is there today

- The port is `gungnir.Agent`: `Name()` and `Run(ctx, Task) (Result, error)`. Two optional interfaces add to it:
  `Submitter` and `ImageReader` (`engine/gungnir/agent.go`).
- `claudecode.Run` and `opencode.Run` are the same sequence: check the sandbox, build the environment, set the
  timeout, open the transcript, run the command with a line watcher for tokens, end the session on a cap, then sort
  the failure and parse the stream. They differ in the environment, the first message (Claude Code attaches
  images), the token tally, and one extra guard: only opencode has the silence guard
  (`engine/gleipnir/opencode/opencode.go:80-93` and `:425-435`).
- Both define `openTranscript`, `transcriptPath`, `tail`, `clip` and `lastSubmit` themselves.
- Odin names adapters in three places: the factory switch in `internal/agents/agents.go`, which also copies role
  fields into `opencode.Config` by hand; `ReadsImages` in `internal/engine/screens.go:44`; and a price rule in
  `internal/cli/doctor.go:301`. The firewall hosts come from a second switch, `agents.Hosts`.
- `Role` in `engine/gungnir/schema/factory.go` has seven fields, and `factory.schema.json` repeats them. The graph
  editor and the dashboard read the role fields too (`docs/2-engineering/specs/2026-12-08-graph-editor.md`).

## 5. The design

### 5.1 The registry and what an adapter says about itself

Gungnir gains one type, `agent.Spec`, the descriptor of an adapter:

- `Name`, as in `factory.yaml`.
- `New(role, env)` builds the agent from the role's common settings and its own options.
- `ReadsImages(role)`, `NeedsPrice(role)` and `Hosts(role)`: pure functions of the role, so Odin can ask before a
  session exists. They replace the three name switches.
- `Options`: the JSON schema of the adapter's `options:` block (§5.3).

Gleipnir gains one package, `adapters`, with one explicit list of the specs: `claude-code`, `opencode`, `scripted`.
No `init()` registration: the list is read top to bottom, and a missing adapter is a build error.

**Proposed:** the specs hold functions of the role, not an instance, because `ygg doctor` and the screen check run
before any agent is built.

**Package direction.** The `agent` package lives in Gungnir and imports `schema`. Gleipnir imports Gungnir, and Odin
imports both. `schema` never imports `agent`, so there is no cycle.

**What `env` holds.** `agent.Env` carries the privacy setting, the model list, the environment lookup and the
directory of `factory.yaml`: what `agents.Options` and `configDir` carry today. The resolution of `local/<name>`
into a base URL, context, output limit and price (`fillLocal` today) becomes one helper in `agent`, which opencode
and `pi` both call. The rule "a local model needs no firewall hosts" also lives once, in `agent.Hosts`, which
checks it before it asks a spec.

**Today's image rule, kept.** `claude-code` reads images always, `opencode` only when the role sets `images: true`,
and `scripted` never. The registry must give the same answers; a test asserts the table.

### 5.2 The session runner

Gleipnir gains one package, `session`. An adapter hands it a **driver** with three parts:

- `Command(task) (argv, env, stdin)`: what to run in the sandbox.
- `Observe(line) Signal`: called for each line of output. A signal can say tokens were used, a turn ended, a tool
  call started or a tool call ended.
- `Finish(stream, exit, stderr) (Result, error)`: turn the stream into a result.

The runner owns the rest: the sandbox call, the timeout, the bounded buffers, the transcript file, the token and
turn caps, the failure kinds (agent, infra, quota, transient, token limit), and the **silence guard**. The guard
resets on every line and also holds while a tool call is in flight, so a long `go test` does not end a session.
A role's `inactivity` still sets the limit, from 30 seconds to an hour.

**Proposed:** an adapter whose events do not say a tool started gets the old behaviour, a limit on printed events.
Whether opencode's `--format json` stream names a tool before it ends is not known; step 1 reads it (§8).

**The submit tool stays the adapter's.** Reading the submitted document out of the stream depends on each tool's
event shape, so `Finish` does it and returns it in `Result.Submitted`. The runner does not know the submit tool.

**Proposed:** the guard's default stays as it is per adapter. opencode keeps its 5 minutes. `claude-code` has none
today, so its guard is off unless the role sets `inactivity`. The runner gives `claude-code` the ability, not a
new default, which keeps goal 3.

### 5.3 Role settings: common fields and `options:`

The common fields stay on the role, because the runner and the capabilities consume them, not one adapter:
`model`, `reasoning`, `price`, `inactivity` and `images`. Anything only one adapter understands moves under
`options:`. Today that is `script`, for the scripted adapter. Later it holds `pi`'s settings.

```yaml
roles:
  implementer: { agent: opencode, model: local/glimmer-q4, inactivity: 30m }
  designer:    { agent: scripted, model: none, options: { script: replay.yaml } }
```

`factory.schema.json` allows an `options:` object and nothing else new, and Gungnir's loader reads it as an opaque
map. Odin validates the block against the adapter's own schema straight after it loads `factory.yaml`, before any run
starts, with the same error messages and exit codes as today. An unknown key is refused. The graph editor and the
dashboard show `options:` as a plain map.

## 6. Approaches considered, and the order of work

| Decision | Chosen | Not chosen, and why |
| --- | --- | --- |
| How Odin learns the adapters | **A registry list in Gleipnir** | Keep Odin's switch as the one naming place: smaller, but every adapter still edits Odin. |
| Role config | **Common fields stay, adapter-specific under `options:`** | Everything under `options:`: each adapter would reinvent `reasoning`, `price` and `inactivity`. |
| Shape of the runner | **The runner owns the process; the adapter is a driver** | A helper library the adapters call: less to change, but each adapter still orchestrates, so `pi` repeats the glue. |

Four stacked pull requests, in this order. The existing tests of both adapters (about 1,600 lines for opencode) are
the safety net, and no step changes one to make it pass.

1. **The runner, with opencode on it.** Adds `session`, moves opencode onto it, adds the tool-in-flight guard.
   Gleipnir only. Its first commit adds golden tests: the existing fake-sandbox tests (caps, quota, transient
   failures, compactions, local models) write the ledger-relevant result, usage and transcript to golden files
   while the old code is still in place. The move then has to leave every golden file byte for byte unchanged.
2. **claude-code on the runner.** Gleipnir only. It gains the ability to guard against silence, off unless a role
   sets `inactivity`.
3. **The registry and capabilities.** Adds `agent.Spec` to Gungnir, the `adapters` list to Gleipnir, and removes the
   three name switches from Odin. Three leaves, so three pull requests and a pointer move in the umbrella.
4. **`options:`.** The schema, the loader, the graph editor's role view and the founder's own configs.

## 7. What comes after

The `pi` adapter, in its own design: a driver, a spec, a TypeScript extension for the submit tool, and the image
that installs it. The research it builds on is `docs/5-research/research-pi-headless-agent.md`.

## 8. Open questions

- Does opencode's JSON stream say a tool call started, or only that it ended? Step 1 reads the stream. If it does
  not, opencode keeps the event-silence guard and the stall fix stays the per-role `inactivity` setting.
- Does `ygg doctor` print a text that scripts read? Step 3 must keep it byte for byte, or name the change.
- Gleipnir's `guardrails.yaml` guards `sandbox/`, `checks/` and `scan/`. The runner must not need a change in any of
  them. If it does, that step stops at a guardrail for a person to approve.

## 9. Success

The four steps land with every existing test unchanged and green, and the golden files of step 1 unchanged. A
`claude-code` role that sets `inactivity` is ended as stalled by a silent session, which it could not be before. A
local session that runs a ten-minute test is not ended as stalled, if its adapter's events name the tool call.
