---
title: pi adapter spec: a peer of opencode and claude-code
status: draft
date: 2026-12-20
related: [../../1-product/design/2026-12-20-pi-adapter-design.md, ../plans/2026-12-20-pi-adapter/plan.md, 2026-12-20-agent-adapters.md, ../../5-research/research-pi-headless-agent.md]
style: spec
---

# pi adapter spec: a peer of opencode and claude-code

The engineering spec of the [pi adapter design](../../1-product/design/2026-12-20-pi-adapter-design.md). It builds on
the registry and the session runner of the [agent adapters spec](2026-12-20-agent-adapters.md), and on the
[pi research](../../5-research/research-pi-headless-agent.md), whose labels (MEASURED, READ, INFERRED) it keeps. Where
this spec differs from the design, §6 says so.

> **From the switch on, parts of this spec no longer hold.** The change
> [model-endpoints](../changes/2026-12-29-model-endpoints/delta.md) (R3, R10 to R12) is built, and it holds when its
> pointers are on `main`. From then on:
>
> - There is one way to a model for every endpoint. `models.json` holds one provider, `endpoint`, in the OpenAI
>   protocol, with the address of the gateway and a placeholder. pi's built-in OpenRouter provider is not used.
> - A role names its model without `openrouter/` or `local/`. The endpoint's own name for the model, the sizes,
>   `images` and `efforts` come from the entry of the model.
> - The effort is the role's `reasoning`, within the `efforts` of the entry, at every endpoint. A role with none gets
>   the highest of them. When the entry lists none, pi sends none.
> - `OPENROUTER_API_KEY` is not in a session, and the firewall opens no host for pi.
> - The adapter reports tokens and no cost. The role's `price` ends.
> - So `RunsLocal`, `Hosts`, `Paid` and `Doctor` of §3.1, the two kinds of model in §3.2 and §3.3, and the first
>   paragraph of §3.8 no longer hold. The script, the bridge, the events and the failure kinds stand.

## 1. Summary

A new Gleipnir package `pi` holds the adapter's `Spec()` and a driver, and `adapters.All` gains one line. A role says
`agent: pi` with an `openrouter/<id>` or a `local/<name>` model and gets everything an `opencode` role gets. A
**bridge** extension in the work image forwards pi's `ygg_submit` and `ygg_check` tools to the existing `ygg-submit`
server and ends the session on an accepted submit. Three small changes come first, because pi cannot be named
without them (§3.9).

## 2. Components

| Part | Where | Task |
| --- | --- | --- |
| A pack's roles name any agent; the stand-in `schematest.Adapters` gains `pi`; the schema's `inactivity` text names pi | gungnir `schema` | PI-T01 |
| Doctor gives an adapter the model list and the config folder | odin `internal/cli/doctor.go` | PI-T02 |
| The `pi` package for a local model: `Spec`, `Agent`, `Config`, the command, the events, `Finish`; `adapters.All` gains pi, with the test that keeps it equal to the stand-in | gleipnir `pi` (new), `adapters` | PI-T03 |
| OpenRouter models: reasoning, privacy, price, hosts | gleipnir `pi` | PI-T04 |
| Read-only roles and images | gleipnir `pi` | PI-T05 |
| The bridge extension | gleipnir `sandbox/assets/pi-bridge.js` | PI-T06 |
| pi in the work image, pinned | gleipnir `sandbox` | PI-T07 |
| The pins in Odin, the umbrella and the product; the smoke script | odin, yggdrasil, ouroboric | PI-T08 |
| The check against the real `llama-server` | a note in the research | PI-T09 |
| User docs and "adding an adapter" in gleipnir's architecture | yggdrasil `docs/3-using`, gleipnir `docs/architecture.md` | PI-T10 |

## 3. Behaviour

### 3.1 The spec

```go
package pi

// Spec describes the pi adapter.
func Spec() agent.Spec
```

| Field | Value |
| --- | --- |
| `Name` | `"pi"` |
| `ReadsImages(role)` | `role.Images` |
| `Paid(role)` | true, as opencode's is; `schema.PaidModel` already says a local model is not paid |
| `RunsLocal` | true |
| `SandboxOnly` | true |
| `Hosts(role)` | `[]string{"openrouter.ai"}` for an OpenRouter model; `agent.Hosts` already returns none for a local one |
| `Options` | nil: pi takes no `options:` key |
| `Doctor` | the price warning of opencode for a Claude model through OpenRouter, with `{role}`. It does not read the model list yet; PI-T02 gives it one for pi's later checks and for the next adapter |

The silence guard defaults to 5 minutes, as opencode's does, and the role's `inactivity` sets it from 30 seconds to an
hour. `New(role, env)` reads the role's common fields exactly as opencode's does: `Reasoning`, `Images`, `Inactivity`
(through `session.ParseInactivity`), `Price`, and for `local/<name>` the model list through `agent.ResolveLocal`. Its
refusals are those of opencode with `pi:` as the prefix: a model that is neither `openrouter/<id>` nor a valid
`local/<name>`, an unknown privacy, a bad reasoning value, a price field that is NaN, infinite or negative, a local
model without a price above 0 for input and output, and a local model with `reasoning` set (the model list and the
server decide it).

### 3.2 The command

The driver's `Command(t)` returns `session.Command{Argv: ["sh", "-c", script, "pi-session"], Env, Stdin}`.

`script` is a constant:

```sh
set -eu
dir=$(mktemp -d "${HOME:-/tmp}/pi.XXXXXX")
trap 'rm -rf "$dir"' EXIT
umask 077
printf '%s' "$YGG_PI_MODELS" > "$dir/models.json"
printf '%s' "$YGG_PI_SETTINGS" > "$dir/settings.json"
PI_CODING_AGENT_DIR="$dir" PI_OFFLINE=1 exec pi "$@"
```

The arguments after the script's name are pi's flags, so no model data is in the script. The command:

```text
pi --mode json --no-session --no-context-files --no-extensions --no-skills --no-prompt-templates --no-mcp
   --no-approve --model <provider>/<id> --thinking <level> --tools <list> -e /opt/ygg/lib/pi/pi-bridge.js
   [@<image> ...]
```

`exec` replaces the shell, so the sandbox kills pi directly at a cap. The trap does not run after `exec`; the
temporary folder is inside the sandbox's own writable home and goes with the container. Stdin is the task's prompt and
reaches end of file when it is read (research §2, pi#10415).

| Part | Rule |
| --- | --- |
| `--model` | `local/<name>` for a local model, `openrouter/<id>` for an OpenRouter one |
| `--thinking` | local: `off` (the server decides, MEASURED: pi then sends no thinking field). OpenRouter: the role's `reasoning`, `high` when unset, `off` when `off` |
| `--tools` | read-only role: `read,grep,find,ls,ygg_submit,ygg_check`. Otherwise: `read,bash,edit,write,grep,find,ls,ygg_submit,ygg_check`. `ygg_submit` and `ygg_check` only when `t.Output != ""` |
| `-e` | the bridge, only when `t.Output != ""` |
| images | one `@<path>` per `t.Images`, in order, after the flags; refused as opencode refuses them (`t.CheckImages`; the role's `images` must be true) |

`Env`: `YGG_PI_MODELS` (the file's text, §3.3), `YGG_OUTPUT_CONTRACT` when the task has an
output (the bridge reads it, §3.6), `OPENROUTER_API_KEY` for an OpenRouter model (the value of the adapter's `KeyVar`, an error when unset),
and the values of `t.EnvAllowlist` that the host has, refusing the names opencode refuses plus `PI_*`, `YGG_PI_*` and `YGG_OUTPUT_CONTRACT`. Compaction is
off through `settings.json` in the same folder: the script also writes `{"compaction":{"enabled":false},
"retry":{"enabled":true,"maxRetries":3}}` from `YGG_PI_SETTINGS`.

### 3.3 `models.json`

A local model:

```json
{"providers":{"local":{"baseUrl":"<base>","api":"openai-completions","apiKey":"none",
  "compat":{"supportsDeveloperRole":false,"supportsReasoningEffort":false,"maxTokensField":"max_tokens"},
  "models":[{"id":"<name>","name":"<name>","reasoning":true,"input":["text"],
             "contextWindow":<context>,"maxTokens":<output>}]}}}
```

`<base>`, `<context>` and `<output>` come from `agent.ResolveLocal`. `input` is `["text","image"]` when the role's
`images` is true. An OpenRouter model needs no provider entry unless the role sets `privacy: strict`, or an image or a
price: then `models.json` holds an `openrouter` provider. For strict privacy its `compat.openRouterRouting` is
`{"data_collection":"deny","zdr":true,"allow_fallbacks":false}` (the same three settings as opencode's
`strictProvider`; pi 1.10.0 reads it under `compat`, at provider level). `input` as above and `cost` (from the role's
price, per million tokens, so pi's own `usage.cost` is not the figure the adapter reports, §3.5) go in a
`modelOverrides.<id>` entry, never a `models` entry: an override merges field by field, and a `models` entry replaces
the catalogue's model and resets its reasoning flag, context window and output limit (false, 128000, 16384). pi builds
a fallback model for an id its catalogue lacks and then ignores the override, so the adapter's own estimate holds; the
smoke script (PI-T08) runs an id outside the catalogue to check it.

### 3.4 Reading the events

`Observe(line)` parses one JSON object. It never errors; a line that is not JSON is the zero `Signal`.

| Event | Signal |
| --- | --- |
| `message_end` with `message.role == "assistant"` | `Tokens`: `usage.input + usage.output + usage.cacheWrite`; `usage.output` already holds the reasoning tokens (measured by PI-T03 against the stand-in), so `reasoning` is never added |
| `turn_end` | `Turn: true`, and `TurnCap: true` when the count of `turn_end` reaches `t.MaxTurns` and that turn called a tool (its `toolResults` is not empty) |
| `tool_execution_start` | `ToolStart: true` |
| `tool_execution_end` | `ToolEnd: true` |

pi has no turn cap, so the driver counts `turn_end` itself (research §5). The runner's own `Turn` count is a plain count
and the driver's `TurnCap` the tool-calling rule of opencode's, so a closing answer at the cap is left to run.

### 3.5 `Usage` and `Finish`

`Usage(stream)` sums the assistant `message_end` events: `InTok = input + cacheWrite`, `OutTok = output (+ reasoning
as above)`, `CacheTok = cacheRead`, `Turns` = the count of assistant `message_end` events with no `compaction`. The
cost is the price's when the role has one (a local model always), computed as opencode computes it and marked
estimated; otherwise the sum of `usage.cost.total`, also marked estimated.

`Finish` reads the whole stream. The session **succeeded** only when all of these hold; the first that does not is the
failure:

1. The stream holds an `agent_settled` record, unless the runner capped the session itself, which kills pi before it
   prints one. If not: agent failure, "the session did not settle", or a transient one
   when the process exited non-zero before it printed any event, as opencode does.
2. The last assistant `message_end` has a `stopReason` that is not `error`, `aborted` or `length`. For `error`, the
   text is `errorMessage`, classified by `failure.Classify` with the leading HTTP status of the message (pi writes `500: {...}` or `429 ...`) so a quota or rate error is a quota or
   transient failure. For `aborted` and `length`: agent failure with that word.
3. No `auto_retry_end` with `success: false`: its `finalError` is the failure text, classified the same way.
4. The exit code is 0 (JSON mode exits 0 even on failure, so this checks only that pi itself did not crash).

On success `Result.Summary` and `Output` are the text of the last assistant `message_end` that has any (clipped to
1,000 characters for the summary), `Provider` is `"local"` or `"openrouter"`, and `CLIVersion` is `pi --version`,
asked once through the `Starter` as opencode does. When `t.Output != ""`, `Submitted` is the document of the last
accepted call of `ygg_submit`: the driver feeds each `tool_execution_start` (`toolCallId`, `args`) and
`tool_execution_end` (`toolCallId`, the text of `result.content`, `isError`) to `submit.Tracker` and reads the
document with `submit.Document`, exactly as opencode does with its `tool_use` events. A session at its turn cap with
no accepted submit is `failure.TurnLimit`, by the rule opencode uses.

### 3.6 The bridge

`sandbox/assets/pi-bridge.js` is a pi extension (a module with `export default function (pi)`; pi loads `.js` through
jiti, READ). At load it starts `/opt/ygg/bin/ygg-submit` as a child with the session's environment, completes the MCP
handshake over stdio, asks for `tools/list`, and registers each tool with pi under the name `ygg_<tool>`, the same
description and the server's `inputSchema` as the parameter schema (pi validates a JSON Schema as it is, READ). A call
is forwarded as `tools/call`; the server's answer text becomes the tool's content and `isError` is kept. When the
tool is `submit` and its text is the acceptance of the session's contract (`submit.Tracker`'s own rule), the result
carries `terminate: true`. The child is killed on `session_shutdown` and when the bridge's own `process` exits, and a
child that exits early makes every later call return an error result. pi's guidance is to start session resources at
`session_start`; the bridge cannot, because the tools' schemas come from the child and the tools must be registered
before pi fixes its tool set (#10024: a changed tool set re-bills the cache). So it starts the child while it loads, in an
async factory function. PI-T06 measured with the real pi 1.10.0 that pi waits for that function (the first request
already lists the tools), that an accepted submit ends the session after one request, and that pi exits promptly with
no child left. Two details came from the real pi only: the bridge must not `unref` the child or its pipes (pi ended
the process while a `tools/call` was waiting), and `YGG_PI_SUBMIT_BIN` names the server's program for a test, with
`/opt/ygg/bin/ygg-submit` the default. pi's docs say a factory should not start processes, because one may run in an
invocation that starts no session; the bridge kills its child on process exit, so such an invocation leaves none.

The names are `ygg_submit` and `ygg_check`, the names opencode shows its model for the same server.

### 3.7 The image

`pi` is installed in the work image's tools stage with the same `npm install -g --prefix /opt/ygg` as the other CLIs,
at an exact version (`Pi = "1.10.0"` next to `OpenCode` in `sandbox/images.go`), with `--ignore-scripts`, and
`pi-bridge.js` is copied to `/opt/ygg/lib/pi/pi-bridge.js`. `Pi` and the bridge's bytes are inputs of the image tag, so
a change to either is a new image. The pinned Node image must be at least 22.19.0, the version pi needs (READ). PI-T07
checked it by hand in a built image (`node --version` printed v22.23.3); no test pins it, so a bump of `NodeImage` to an
older Node would not be caught. pi's own dependencies (about 120 packages) are not locked: only pi's version is pinned,
as claude-code's and opencode's are, and `ygg-submit` is the one tool with a lockfile.

### 3.8 Egress

A local model needs no firewall host. An OpenRouter model needs `openrouter.ai`, as for opencode. The `models.json`'s
`baseUrl` for a local model is on the model network, which the sandbox already attaches for opencode. `PI_OFFLINE=1`
turns off pi's version check and catalogue refresh; the no-leak claim is INFERRED (research §1) and the firewall, not
pi, is what keeps it true.

### 3.9 The three prerequisites

1. **The pack schema.** `pack.schema.json` lists `["claude-code","opencode","scripted"]` for a pack's roles. It
   becomes the name pattern `^[a-z][a-z0-9-]*$`: a pack's role is a default that the factory's registry check judges
   later (no non-test code reads `Pack.Roles`). A test loads a pack that names `pi`.
2. **Doctor's `Env`.** `adapterWarnings` builds `agent.Env{Privacy, Getenv}`. It gains `Models` and `ConfigDir`, read
   the way `internal/agents` reads them, so a `Doctor` that reads the model list sees it.
3. **The sync test.** `adapters` gains `TestStandInMatchesTheRegistry`: for each name in `adapters.All.Names()` and a
   table of roles, `schematest.Adapters` answers `Known`, `Paid`, `RunsLocal`, `SandboxOnly` and `CheckOptions`
   like the registry. `schematest.Adapters` gains `pi` in PI-T01, so the test passes in PI-T03, which adds pi to the
   registry.

## 4. Tests

- **The driver** is tested like opencode's: a fake sandbox that prints recorded pi event lines, goldens for success,
  submit, token cap, turn cap, quota, transient crash, infra error, truncated output, `error`, `aborted` and `length`
  stop reasons, a stream that never settles, and a local model. The recorded streams come from a stand-in
  OpenAI-compatible server and the real pi, once, kept under `testdata`; the goldens are written once and read after.
- **The command** is tested as data: for each role shape, the argv, the `Env` names (never values), the generated
  `models.json` and `settings.json`, byte for byte.
- **The bridge** is tested under `node` in the layout of the work image, as `ygg-submit` is: the real `ygg-submit`
  behind it, a stub `pi` that records `registerTool`, an accepted and a refused submit, the `terminate` flag, the
  child's death and the shutdown, and a stub whose factory function is async.
- **The guard**: a test that a `tool_execution_start` with no end holds the guard past the limit, and that the end
  restarts it from the full limit.
- **The doctor, the loader and the registry**: the capability table gains pi's row in the existing table test.
- **No test starts a model server.** The one check against the real `llama-server` is a manual step (PI-T09).

## 5. Out of scope

pi's TUI, skills, prompt templates, packages, MCP client and compaction; Anthropic models through pi; a pi-only
`options:` key; changes to the other adapters, their goldens or Odin's doctor golden.

## 6. Where this spec differs from the design

- **The tools are named `ygg_submit` and `ygg_check`,** the names opencode shows its model, not `submit`.
- **`Options` is nil.** The design said it starts empty. A local model's thinking format is left to the server (the
  model list's `args`), so no pi setting is needed; one is added when a model family needs it.
- **Compaction is off through `settings.json`,** which the script writes beside `models.json`.
- **Found building PI-T03:** `Paid` is true for every pi role; the status goes to `failure.Classify`; a session capped
  by the runner has no `agent_settled`; assistant messages between `compaction_start` and `compaction_end` are not
  turns; `Usage.Turns` counts every assistant `message_end`, retried error messages included; the goldens hold a
  transcript as its length and SHA-256, not its text.
- **The design counted three prerequisites, and the pack schema's is not an enum of a registry:** it becomes a name
  pattern, since the schema package cannot ask the registry.

## 7. Open points

- Whether the pinned Node image is at least 22.19.0 (§3.7): true today (v22.23.3), checked by hand.
- pi's own `httpIdleTimeoutMs` defaults to 300000 ms and the adapter does not set it. A role's `inactivity` cannot
  lengthen a request that a model server leaves silent for more than 5 minutes (a long local prefill): pi gives up,
  retries three times and fails as transient. opencode has the same default.
- For an OpenRouter id outside pi's catalogue, pi copies another model's cost, inputs and limits and ignores
  `modelOverrides` (found in the whole-branch review). `Doctor` warns of a role with no `price` and of one with
  `images: true`; the smoke script (PI-T08) should run such an id.
- Whether piped stdin together with `@path` image arguments behaves as pi's docs say (stdin is prepended to the first
  prompt and the files are added to it). It was read, not run; the smoke script and PI-T09 check it. A file named
  `.png` that is not a PNG is inlined as text, because `t.CheckImages` checks the suffix only; opencode has the same
  limit.
- Answered (PI-T09, research §9): the real `llama-server` accepts what pi sends: `max_tokens`, an assistant message
  with `content: null` and `tool_calls`, and `reasoning_content` on replay. One short run; a long output ending on
  `length` and a model without reasoning were not run.
