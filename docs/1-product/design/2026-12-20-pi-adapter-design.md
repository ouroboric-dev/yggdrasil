---
title: pi adapter design doc
status: proposed
date: 2026-12-20
related: [2026-12-20-agent-adapters-design.md, ../../2-engineering/specs/2026-12-20-agent-adapters.md, ../../5-research/research-pi-headless-agent.md]
style: direction
---

# pi adapter design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Sonnet 5.5), from a brainstorming session held 2026-12-20 |
| **Within** | the engine: Gungnir holds the contract, Gleipnir the adapters, Odin the run |
| **Engineering specs** | none yet. A spec and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the session. **Proposed** is the author's call, with its reason.

> **Changed by [model endpoints](2026-12-29-model-endpoints-design.md) (2026-12-29), from the switch to endpoints
> on.** pi has one way to a model, whoever serves it: a provider of its own named `endpoint`, in the OpenAI protocol,
> with the gateway's address and a placeholder. So these parts of §5 no longer hold:
>
> - the two kinds of model, `openrouter/<id>` and `local/<name>`, with pi's built-in OpenRouter provider and the
>   model list.
> - the key in the environment, and the host that the firewall opens.
> - the role's `images` and `price`, and `high` for a role that sets no `reasoning`. These are facts of the model at
>   its endpoint.
>
> The command, the bridge, the tools of a role and the events stand.

## 1. Summary

Add `pi` as a third agent adapter, on the registry and the session runner that the
[agent adapters design](2026-12-20-agent-adapters-design.md) built. pi is a peer of `opencode` and `claude-code`: an
operator can name it on any role of any graph, run a whole graph on it, or mix it with the others. It brings one new
thing the others lack for a local model: it names a tool call when the call starts, so the silence guard holds while
a long test runs.

## 2. Intent

- **Decided:** pi is for any stage, graph or loop, not a special harness for one loop. The operator will run a graph
  wholly on `opencode`, wholly on `pi`, wholly on `claude-code`, or a mix.
- **Decided:** what each adapter can reach follows from the models. Anthropic models on the operator's subscription
  run only through `claude-code`. Hosted models of other makers run through OpenRouter on `opencode` or `pi`. Local
  models, served by the sandbox's llama.cpp, run on any of the three.
- **Proposed:** the adapter is built in slices, each a stacked pull request that leaves the factory green, so a
  failure points at one step (§6).

## 3. Goals, non-goals, anti-goals

### Goals

1. A role can set `agent: pi` with an OpenRouter model (`openrouter/<id>`) or a local one (`local/<name>`), in any
   role of any graph: planner, designer, implementer and reviewers.
2. pi does everything `opencode` does for a role: read-only roles, images, typed output through a submit tool, the
   turn and token caps, `reasoning`, `price`, `privacy: strict` and `inactivity`.
3. A silent session is ended as stalled, and a session that runs a long tool is not.
4. No change to the other adapters: their goldens and doctor output stay byte for byte.

### Non-goals

- Anthropic's subscription through pi. Not available, and not needed.
- pi's own features that the factory does not use: its TUI, skills, prompt templates, packages, MCP and compaction.
- A change to Odin beyond the pins.

### Anti-goals

- A pi session that reaches a network host the role did not declare.
- A pi version that moves under a run. The version is pinned in the image and checked by a test.
- A change to the shared session runner to suit pi.
- A generic adapter kit, designed ahead of need. More adapters will follow, but pi is the only one seen so far that
  needs config files and a submit bridge. Shared code is lifted out of the `pi` package when a second adapter
  needs it, not before.

## 4. What is there today

The research is [pi as a headless agent harness](../../5-research/research-pi-headless-agent.md), measured against pi
1.10.0 and a stand-in server. What the adapter builds on:

- **The pieces.** An adapter is `Spec()` and a driver in a Gleipnir package, plus one line in `adapters.All`. The
  driver has `Command`, `Observe`, `Usage` and `Finish`, and the optional `Starter`. A signal carries tokens, turns,
  `TurnCap`, `ToolStart` and `ToolEnd`.
- **How pi runs.** `pi --mode json --no-session` prints one JSON event per line and exits 0 even when the run failed.
  stdin must reach end of file or pi hangs. pi has no turn cap, no permission prompts and no sandbox of its own.
- **Events that matter.** `tool_execution_start` and `tool_execution_end` name a tool call. The last assistant
  `message_end` holds `usage` and a `stopReason`. `agent_settled` ends a run. A tool that returns `terminate: true`
  ends the loop after its call.
- **Models.** A local model is a custom provider in `models.json` with `api: "openai-completions"`. OpenRouter is a
  built-in provider on `OPENROUTER_API_KEY`, with `openRouterRouting` for provider choice.
- **Images and read-only.** `@path` arguments attach images, and `--tools` is an allow-list.
- **Not measured.** pi has never run against the real `llama-server` here (§8).

## 5. The design

### 5.1 The package and the spec

A new package `gleipnir/pi` holds `Spec()`, a driver and the adapter, shaped like `opencode`:

- `Name: "pi"`, `RunsLocal: true`, `SandboxOnly: true`.
- `ReadsImages(role)` is `role.Images`, as for opencode. `Paid(role)` is true for an OpenRouter model and false for
  a local one, so the dollar caps count only paid sessions.
- `Hosts(role)` is `openrouter.ai` for an OpenRouter model. A local model has none, as today.
- `Options` is a JSON schema for the role's `options:` block. It starts with none: the common role fields cover
  what pi needs. A pi-only setting (a thinking budget, say) is added under `options:` when a run needs it.
- `Doctor` warns what opencode's does for OpenRouter prices, and checks that a local model named by the role is in
  the operator's list.
- `adapters.All` gains `pi.Spec()`, after `opencode`.

Local models go through `agent.ResolveLocal` and the operator's model list, as for opencode, so one `local/<name>`
entry serves all three adapters.

### 5.2 The command

**Proposed (2a).** The driver's command is `sh -c` over a short script. The script makes a throwaway agent
directory in the session's own temporary folder, writes `models.json` into it, and runs
`exec pi --mode json --no-session …` with stdin taken from the prompt and closed. The flags are the hermetic recipe
of the research: `--no-context-files --no-extensions --no-skills --no-prompt-templates --no-mcp --no-approve`,
`PI_OFFLINE=1` and `PI_CODING_AGENT_DIR` pointing at the throwaway directory, `-e` for the submit extension, and
`--tools` for the role.

- **Why a script, not a runner change.** The runner's `Command` is `Argv, Env, Stdin`. A script that writes its own
  config needs nothing new in shared code, so the other adapters cannot change, and their goldens stay as they are.
  The script is built by one small function in the `pi` package that takes a map of files and an argv and returns
  the command, so it can move into `session` when a second adapter needs config files.
  The config file's content comes from Go, in an environment variable the script copies to a file, so the script
  holds no model data.
- **Read-only role.** `--tools read,grep,find,ls` plus the submit tool. A role that may edit gets
  `read,bash,edit,write,grep,find,ls` plus the submit tool.
- **Images.** One `@path` per image, in order, and the model entry lists `input: ["text", "image"]` only when the
  role sets `images: true`, as opencode does.
- **Reasoning.** A local model's thinking is set by its entry in the model list. An OpenRouter model's effort goes
  through `--thinking` from the role's `reasoning`, and an unset value means `high`, as for opencode.
- **Privacy.** `privacy: strict` sets `openRouterRouting` to no data collection, zero data retention and no
  fallbacks, the same three settings `opencode` sends.
- **The key.** `OPENROUTER_API_KEY` goes in the environment, never in a file the script writes.
- **Compaction.** Off. A summary written by a small model is a source of loops (research §5), and the session's token
  and turn caps already bound a run.

### 5.3 The submit tool

**Decided (B), after the founder's question about inference cost.** A small TypeScript extension, the bridge, is baked
into the sandbox image. At startup it starts `ygg-submit` as a child process, asks it for its tools over stdio, and
registers each one in pi with the same name, description and parameter schema. A call is forwarded to the child, and
the child's answer goes back as the tool's result. When the `submit` call is answered "accepted", the bridge returns
`terminate: true`, so the session ends without another model request. The child is stopped when the session ends.

- **One source of truth.** `ygg-submit.mjs` is 2,962 lines: two tools (`submit` and `check`), draft files under
  `out/`, the OpenAPI and scenario forms, and the UI vocabulary checks. The bridge reimplements none of it, so a
  change to a contract reaches pi and the other adapters together. Odin validates the document again after the
  session, so the server only helps the model repair its output in the session.
- **Why not pi's own MCP client.** Open issue #12238: a connected stdio server can keep `pi -p` from exiting, and the
  research never ran pi with MCP. A hang would be a wall-clock timeout on every role that submits. The bridge keeps
  the child under the extension's own control. It was not measured either, so step 4 has a test for it (§8).
- **Why not a native extension.** Rewriting the validation in TypeScript would be a second copy of 2,962 lines, kept
  in step by hand.
- **Why not text.** A document parsed out of the final message has no schema check at submit time and no clear
  rule for where it starts.
- **Cost of a session.** The two tool definitions go in the prompt once, and llama.cpp keeps that prefix cached across
  the turns. Their size is estimated at several hundred tokens and is not measured. `terminate: true` saves the one
  closing request that opencode makes after "accepted". Decoding speed does not change.
- **`Finish` reads the submission** from the last `submit` call in the stream (`tool_execution_start.args`), as the
  other adapters read theirs. A session that never calls `submit` ends with plain text and `stopReason: "stop"`, and
  `Finish` reports that no document was submitted.
- **The image.** The bridge extension and a pinned pi go under `sandbox/`. That is a guarded path, so the pull request
  that touches it says so on its first line and stops for a person.

### 5.4 Reading the events

- **Tokens.** From `usage` on each assistant `message_end`, summed. Reasoning tokens are counted inside output, as
  the other adapters count theirs.
- **Turns.** One per `turn_end`. pi has no cap, so the driver says `TurnCap` when the count reaches the task's
  `MaxTurns` and the step called a tool, as opencode's does, and the runner ends the session.
- **Tool calls.** `tool_execution_start` gives `Signal.ToolStart`, `tool_execution_end` gives `ToolEnd`. The runner's
  guard then holds while a tool runs, which opencode cannot offer. The role's `inactivity` still sets the limit.
- **Failure.** Exit code 0 means nothing in JSON mode. `Finish` sorts a failure from the events: the last assistant
  `message_end` with `stopReason` of `error`, `aborted` or `length`, an `auto_retry_end` with `success: false`, or
  a stream that does not end with `agent_settled`. A quota or rate error from OpenRouter, or from the stand-in
  server, is classified by the shared `failure` package, as for opencode.

### 5.5 What the pi work needs from the parked review minors

Three of the four minors found in the adapters' final review block pi, and are done first (§6, steps 1 to 3):

1. `schema/pack.schema.json` lists agent names for a pack's roles. A pack could not name `pi` until it asks the
   registry.
2. Odin's doctor builds an `agent.Env` with no `Models` and no `ConfigDir`. pi's `Doctor`, which reads the model
   list, would see nothing.
3. A test keeps gungnir's `schematest.Adapters` stand-in in step with `adapters.All`, so a new adapter cannot be
   forgotten in one of the two.

The fourth, one `cli.loadFactory` helper in place of seven call sites, is a tidy-up and is not needed by pi. It goes in
last as a separate pull request, or is dropped.

## 6. Approaches considered, and the order of work

| Decision | Chosen | Not chosen, and why |
| --- | --- | --- |
| Submit tool | **A bridge extension that forwards to the existing `ygg-submit` and ends the session on "accepted"** | pi's own MCP client: no new code, but it may keep `pi` from exiting (#12238), and it needs one more model request after "accepted". A native extension: a second copy of 2,962 lines of validation. Text parsing: no check at submit time. |
| Where the session's config is written | **A `sh -c` script in the driver's command** | A runner that puts files into the sandbox: cleaner, but a change to shared code that every adapter then carries, and the goldens would need a second look. |
| How much of the other adapters pi matches | **All of it: every role, local and OpenRouter** | A local-only pi for the implement loop first: smaller, but the founder wants to choose pi for any role, so the second half would be the same work later. |
| Order | **Prerequisites, then slices of the adapter** | One large pull request: harder to review and a single point of failure. |

Stacked pull requests, one per task, in this order. The plan names the tasks and the repo of each.

1. Gungnir: the pack schema asks the registry for agent names.
2. Odin: doctor passes `Models` and `ConfigDir` in `agent.Env`.
3. Gleipnir and Gungnir: the sync test between `schematest.Adapters` and `adapters.All`.
4. Gleipnir: the `pi` package for a local model, with the driver, the events and a stand-in server. The submit
   tool in the first slice is the bridge with its own test.
5. Gleipnir: OpenRouter models, `reasoning`, `price`, `privacy: strict` and the hosts.
6. Gleipnir: read-only roles and images.
7. Gleipnir `sandbox/`: pi and the extension in the image, behind its guarded-path stop. Pinned, and with a test of
   the pin.
8. Yggdrasil: a smoke script that runs a scripted graph and a real local session on `pi`, then the umbrella pins.
9. Gleipnir: an "adding an adapter" section in `docs/architecture.md` that records what pi, the first adapter on the
   registry and the runner, found hard, and what should be lifted into shared code when a second adapter needs it.

Each step is test first. Steps 1 to 3 change no adapter's output.

## 7. What is left to the builder

- The exact `models.json` fields for the llama.cpp servers the sandbox runs. Step 4 starts with one small check
  against the running model server, with the operator's leave (§8).
- Whether pi exposes `check` as well as `submit`. The bridge forwards whatever `ygg-submit` lists, which is what
  opencode sees, so it starts with both. Dropping `check` would shrink the prompt for a small model and change the
  behaviour against opencode. The builder measures the tool definitions in step 4 and proposes it with the number.
- The names of the doctor warnings and their text, which follow the `<what>: <message>` rule.
- Whether `Options` is empty or holds a thinking budget for a local model. It starts empty.

## 8. Open questions

- **Does the real `llama-server` accept what pi sends?** `reasoning_content` on replay, `chat_template_kwargs`, and
  `max_tokens` against `max_completion_tokens`. The research ran against a stand-in server. One small check, a few
  requests, answers it. It needs the operator's leave, because the handover says the running model server is not to
  be touched.
- **Does `terminate: true` hold when the model calls `submit` together with another tool in one message?** The loop
  continues unless every result terminates. The bridge's test runs it.
- **Does the bridge exit cleanly?** The child process must not keep `pi` alive after `terminate`, the failure of issue
  #12238 in another form. The bridge's test runs a session to its end against a stand-in server and checks the exit.
- **Does a prompt that closes stdin early stop pi from reading it all?** The prompt goes on stdin as in the research's
  recipe, with the stream closed. The first slice's test pins it.

## 9. Success

The nine steps land with every existing test unchanged and green, and the goldens of `opencode` and `claude-code`
unchanged. A role with `agent: pi` runs in a graph on a local model and on an OpenRouter model, ends a silent session
as stalled, holds the guard while a ten-minute test runs, and hands back a typed document through the submit
bridge. The founder can run a graph wholly on `pi`, and the smoke script shows it.
