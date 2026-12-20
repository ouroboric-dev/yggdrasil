---
title: Research: pi as a headless agent harness for local models
status: draft
date: 2026-12-20
related: []
style: research
---

# Research: pi as a headless agent harness for local models

Goal: decide whether the pi coding agent can run headless, in a locked container, as a second local-model
harness next to opencode, and give a developer what they need to write the adapter.

## How to read the evidence labels

- **MEASURED**: I ran it on 2026-12-20 and saw the result. Setup: pi 1.10.0 installed with npm into a scratch
  folder (`<scratch>/pi-research/inst`), Node 26.3.0, run against a 40-line fake OpenAI-compatible server
  (Python, `-I`) that logs each request and streams a scripted reply. The real `llama-server` was not used, so
  nothing here is measured against llama.cpp itself.
- **READ**: read in the documentation or source shipped in the npm package (`docs/*.md`, `examples/`,
  `dist/`), in the repository, or in a GitHub issue. Paths are relative to
  `<scratch>/pi-research/inst/node_modules/@earendil-works/pi-coding-agent/` (called `PKG` below).
- **INFERRED**: my reasoning from the above. Check before relying on it.

## 0. Which project, which package, which version

- The package `pi-coding-agent` under the old personal npm scope (and its old personal-account repo `pi-mono`) is **deprecated**. Its last
  version is 0.73.1 (modified 2026-05-07) and `npm view` prints "please use @earendil-works/pi-coding-agent
  instead going forward". MEASURED (`npm view` on the old package name).
- The current package is **`@earendil-works/pi-coding-agent`**, `latest` = **1.10.0**, published 2026-12-11,
  binary `pi` (`dist/bundle/cli.js`). The `legacy-node20` tag is 0.74.2. MEASURED (`npm view`).
- The current repo is **`github.com/earendil-works/pi`** (MIT, last push 2026-12-20). The old
  old repo URL answers "Moved Permanently". MEASURED (GitHub API). The coding agent
  lives in `packages/coding-agent` of that repo (per the docs link to `src/modes/json-event.ts`). READ
  (`PKG/docs/json.md`).
- Every claim below is about **1.10.0**. The project moves fast (the docs mention fixes dated 2026-12-11), so
  pin the version.

## 1. Install

- Package: `@earendil-works/pi-coding-agent@1.10.0`. Requires **Node >= 22.19.0**. READ (`npm view ... engines`).
  The `legacy-node20` tag (0.74.2) is the line for Node 20.
- No global tool needed:
  `npm init -y && npm i @earendil-works/pi-coding-agent@1.10.0` then run `node_modules/.bin/pi`.
  MEASURED: 121 packages, 11 s, `node_modules` = 170 MB (the package itself is 42 MB; npm reports 25.4 MB
  unpacked for the tarball). One dependency (`protobufjs`) has a postinstall script that npm reported as
  "not yet covered by allowScripts"; pi ran fine without approving it. MEASURED. The docs' own Dockerfile uses
  `npm install -g --ignore-scripts`. READ (`PKG/docs/containerization.md`).
- Startup time: a full run with one tool call took 0.5 s wall against the fake server. MEASURED.
- Offline: after install, it needs no network except the model server **if you set `PI_OFFLINE=1` (or
  `--offline`)**, which disables the version check and model-catalog refresh at start. READ
  (`PKG/docs/environment-variables.md`, `PKG/docs/cli.md`). I ran with `PI_OFFLINE=1` and no other network
  traffic existed (the fake server was the only peer on loopback), but I did not prove "no outbound traffic"
  with a network namespace. So: READ for the flag, and the no-leak claim is INFERRED.
- The package bundles the full docs and examples (`PKG/docs`, `PKG/examples`); the default system prompt
  points the model at these paths (section 8).

## 2. Headless modes

All three modes use the same agent, tools and sessions. READ (`PKG/docs/cli-integration.md`).

### Command lines

```sh
# print mode: the final assistant text on stdout
pi -p --no-session "PROMPT"
echo "PROMPT" | pi -p --no-session            # prompt on stdin
git diff | pi -p "Review this change"           # stdin is PREPENDED to the prompt argument

# JSON mode: one session header, then one JSON event per line, then exit
pi --mode json --no-session "PROMPT" > events.jsonl

# RPC mode: long-lived; commands as JSONL on stdin, events and responses on stdout
pi --mode rpc --no-session
```

READ (`PKG/docs/cli.md`, "Invocation and output"). MEASURED for the first three forms (all exit 0 and print
what is described below).

**Critical: stdin must reach EOF.** pi reads all of a non-TTY stdin before it starts. If the parent leaves
stdin as an open pipe that never closes, pi prints nothing, not even the session header, and hangs forever.
MEASURED: with `< <(sleep 30)` it produced 0 bytes until `timeout` killed it (exit 124); with `</dev/null`
it ran normally; the same hang cost me two minutes by accident when the tool harness gave it an open stdin.
This is the open upstream issue "Startup hangs indefinitely when stdin is an open non-TTY pipe without EOF
in readPipedStdin()" (earendil-works/pi#10415, open, READ). An adapter must either pass the prompt on stdin
and close it, or redirect stdin from `/dev/null`.

Also: `@file` arguments are rejected in RPC mode, `--` ends option parsing so a prompt can start with `-`, and
with a terminal on both stdin and stdout pi opens the TUI unless `-p`, `--mode json` or `--mode rpc` is
given; when either stream is redirected and no mode is set, it uses print mode. READ (`PKG/docs/cli.md`).

### What each mode prints

- **Print mode** prints only the final assistant text. A final response with stop reason `error` or `aborted`
  gives a **nonzero exit** and the error on stderr; a response cut off by the output limit (`length`) prints
  the partial text, warns on stderr and also exits nonzero. READ (`PKG/docs/cli-integration.md`). MEASURED:
  with the model server down, print mode printed `Connection error.: connect ECONNREFUSED ...` on stderr after
  14 s of retries (2 s + 4 s + 8 s backoff, 3 retries). I did not capture its exit code; the docs say nonzero.
- **JSON mode** exits **0 even when the run failed**. "A failed or aborted assistant response appears in the
  event stream but does not by itself produce a nonzero exit status." READ (`PKG/docs/cli-integration.md`).
  MEASURED: with the server down, and again with a server that stalls mid-stream, JSON mode exited 0 and
  the last record was `agent_settled` with `aborted:false`. **An adapter must inspect the events**: the
  failure is in the last assistant `message_end` as `stopReason:"error"` plus `errorMessage` (MEASURED:
  `"errorMessage":"terminated: Body Timeout Error (UND_ERR_BODY_TIMEOUT)"`), and in an
  `auto_retry_end` with `success:false` and `finalError`.
- **RPC mode** emits the same session events (without the session header), plus `response` records for
  commands and a few RPC-only events. A successful `prompt` response means "accepted", not "done": consume
  events until `agent_settled`. READ (`PKG/docs/rpc.md`, `PKG/docs/cli-integration.md`). I did not run RPC
  mode. For a one-shot factory step, JSON mode is simpler and needs no protocol.

### JSON event stream schema

Framing: one JSON object per line, LF-terminated. Do not use Node `readline` (it also splits on U+2028 and
U+2029); split on `\n` only. Stdout is reserved for the stream, diagnostics go to stderr. A reader that stops
consuming can stall pi when the pipe fills. READ (`PKG/docs/json.md`).

Order of a run, MEASURED (31 records for one tool call and one text answer):

```text
session                      {"type":"session","version":3,"id":...,"timestamp":...,"cwd":...}   (JSON mode only)
agent_start
turn_start
message_start / message_end  role "system"  (pi's system prompt, as sections; see section 8)
message_start / message_end  role "user"
message_start                role "assistant" (stopReason "pending" in the docs)
message_update ...           assistantMessageEvent: thinking_start/_delta/_end, toolcall_start/_delta/_end, text_start/_delta/_end
message_end                  role "assistant"   <- authoritative final message
tool_execution_start         toolCallId, toolName, args
tool_execution_update ...    partialResult
tool_execution_end           toolCallId, toolName, result, isError, durationMs
message_start / message_end  role "toolResult"
turn_end                     message, toolResults
turn_start ... (next turn) ...
agent_end                    messages, willRetry
agent_settled                aborted
```

Where each thing appears (MEASURED unless noted):

| Thing | Where |
| --- | --- |
| Assistant text | `message_update.assistantMessageEvent` `text_delta` (`delta`), and `text_end` (`content`, authoritative). Final: `message_end.message.content[]` item `{"type":"text","text":...}` |
| Reasoning / thinking | `thinking_start`, `thinking_delta`, `thinking_end` (`content`). Final: content item `{"type":"thinking","thinking":"...","thinkingSignature":"reasoning_content"}`. The `reasoning_content` delta of llama-server maps to this. |
| Tool call | `toolcall_start` (`id`, `toolName`), `toolcall_delta` (partial argument JSON), `toolcall_end` (`toolCall`). Final: content item `{"type":"toolCall","id","name","arguments":{...}}` (arguments already parsed) |
| Tool execution | `tool_execution_start` (`args`) then `tool_execution_end` (`result.content[]` text blocks, `isError`, `durationMs`; for bash also `structuredContent` with `output`, `exit_code`, `truncated`, `wall_time_seconds`) |
| Tool result in history | `message_end` with `role:"toolResult"` |
| Token usage | top-level `usage` on every `message_update` (cumulative, can stay 0 until the end), and `message.usage` on the assistant `message_end`: `{input, output, cacheRead, cacheWrite, reasoning, totalTokens, cost:{...}}`. With a server that reports usage in the stream, the fake's 100/7 arrived intact. Cost is 0 unless the model entry sets `cost`. |
| Retry | `auto_retry_start` (`attempt`, `maxAttempts`, `delayMs`, `errorMessage`), `auto_retry_end` (`success`, `finalError`) |
| Compaction | `compaction_start` (`reason`: manual, threshold, overflow), `compaction_end` (`result`, `aborted`, `willRetry`, `errorMessage`) |
| Stop reason | `message_end.message.stopReason` (seen: `error`; the docs list `pending`, `error`, `aborted`, `length`, tool use and stop) |

How a run ends: the last record is **`agent_settled`** `{"aborted":bool}`, after `agent_end`. `agent_end` is
not final, because retries, compaction recovery and queued messages can follow it; `agent_settled` means
pi has no automatic work left. READ (`PKG/docs/json.md`), MEASURED. Process exit code is 0 in JSON mode
unless pi itself throws (READ). So the adapter's success rule is: stream ended with `agent_settled`, process
exit 0, last assistant `message_end` has no `stopReason` of `error`, `aborted` or `length`.

`message_update` records carry deltas only (no cumulative message), so stream size grows linearly. Rebuild
from deltas if you want live output, then replace with `message_end`. READ (`PKG/docs/json.md`).

## 3. Local models (llama-server)

pi has two ways to talk to llama.cpp:

1. A **built-in "llama.cpp" provider** for the `llama serve` router (default `http://127.0.0.1:9931`),
   configured by `LLAMA_BASE_URL` and `LLAMA_API_KEY` or `/login llama.cpp`. READ
   (`PKG/docs/llama-cpp.md`). It reads each model's chat template through `/props` and sends reasoning levels
   as `chat_template_kwargs`. This targets the newer `llama` router, not the plain `llama-server` binary the
   factory runs.
2. A **custom provider in `models.json`** with `api: "openai-completions"`. This is the right one for the
   factory's `llama-server` (and its model gate). READ (`PKG/docs/models.md`, "Configure a compatible
   endpoint"; `PKG/docs/models-configuration.md`).

`models.json` lives in the agent directory (`~/.pi/agent` by default; `--agent-dir DIR` or
`PI_CODING_AGENT_DIR` moves it). READ (`PKG/docs/cli.md`). Fields (READ, `PKG/docs/models-configuration.md`):

- Provider: `baseUrl`, `api`, `apiKey` (literal, `$NAME`, or `!command`), `headers` (values resolve like
  `apiKey`), `authHeader`, `compat`, `models[]`.
- Model: `id` (sent to the API), `name`, `reasoning` (bool, default false), `thinkingLevelMap`, `input`
  (`["text"]`), `contextWindow` (default 128000), `maxTokens` (default 16384), `cost`, `samplingParams`
  (fields merged into every request body), `samplingParamsByThinkingLevel`, `headers`, `compat`.
- `compat` for `openai-completions` (selected fields): `supportsDeveloperRole`, `supportsReasoningEffort`,
  `supportsUsageInStreaming` (default true), `supportsFinishReason`, `maxTokensField`
  (`max_completion_tokens` or `max_tokens`), `requiresToolResultName`,
  `requiresAssistantAfterToolResult`, `requiresNonNullAssistantContent`,
  `requiresReasoningContentOnAssistantMessages`, `requiresThinkingAsText`,
  `thinkingFormat` (`openai`, `qwen`, `qwen-chat-template`, `chat-template`, `deepseek`, `zai`, ...),
  `chatTemplateKwargs`, `thinkingTokenBudgetField` (its docs name `thinking_budget_tokens` as the llama.cpp
  field), `supportsStrictMode`.

Minimal config for the factory (MEASURED to parse and to produce the request below; not tested against a real
`llama-server`):

```json
{
  "providers": {
    "local": {
      "baseUrl": "http://MODEL-SERVER:8088/v1",
      "api": "openai-completions",
      "apiKey": "none",
      "compat": {
        "supportsDeveloperRole": false,
        "supportsReasoningEffort": false,
        "maxTokensField": "max_tokens",
        "thinkingFormat": "qwen-chat-template"
      },
      "models": [
        { "id": "MODEL-NAME", "name": "MODEL-NAME", "reasoning": true,
          "contextWindow": 32768, "maxTokens": 4096 }
      ]
    }
  }
}
```

Run it with `--model local/MODEL-NAME`. Select the config folder with `PI_CODING_AGENT_DIR` (MEASURED).

What pi sent to the fake server (MEASURED, 1.10.0, `POST /v1/chat/completions`, `Authorization: Bearer none`,
`User-Agent: pi/1.10.0 (...)`), with the `qwen-chat-template` compat above and `--thinking medium`:

```text
model, messages, stream:true, stream_options:{include_usage:true}, store:false,
max_completion_tokens:4096, tools:[...], chat_template_kwargs:{enable_thinking:true, preserve_thinking:true}
```

With `--thinking off` and no `thinkingFormat`, MEASURED: no thinking field at all (the server decides);
with `--thinking high` and no `compat`, MEASURED: `reasoning_effort:"high"` was added.

Things specific to llama.cpp, tool calls and reasoning:

- **Reasoning round-trip.** A streamed `reasoning_content` delta becomes a `thinking` block with
  `thinkingSignature:"reasoning_content"`, and pi **sends it back** as `reasoning_content` on the replayed
  assistant message, together with `content:null` and `tool_calls`. MEASURED (second request). Check that your
  llama-server build and chat template accept `reasoning_content` on input; if not, use
  `requiresThinkingAsText` or turn `reasoning` off. INFERRED. A related open upstream PR is "avoid duplicate
  reasoning aliases on replay" (earendil-works/pi#12848, open, READ).
- **Output-token field.** Default is `max_completion_tokens` (MEASURED). I do not know whether the
  `llama-server` build the factory pins reads that name; set `maxTokensField: "max_tokens"` to be safe.
  INFERRED.
- **Tool schema.** Tools are sent as standard OpenAI function tools; no `strict`, and the default for
  `supportsStrictMode` is false. MEASURED (request) and READ (compat table). llama-server must run with
  `--jinja` for tool calls; that is a server flag, not a pi setting. INFERRED from llama.cpp practice,
  not from pi.
- **Context overflow from llama-server is not recognised** when it happens at decode time ("Context size has
  been exceeded."); pi shows a plain error and does not compact (earendil-works/pi#10885, open, READ).
  A prompt-too-long error is recognised.
- `finish_reason` and usage-in-stream are assumed; if the server omits them set
  `supportsFinishReason:false` or `supportsUsageInStreaming:false`. READ.
- pi tells the server nothing about the context window; `contextWindow` is used only by pi (compaction
  threshold). The server's own `-c` still applies. READ/INFERRED.

## 4. Tools and permissions

- Built-in tools (READ, `PKG/docs/cli.md`): `read`, `bash`, `edit`, `write`, `grep`, `find`, `ls`
  (`powershell` on Windows). **Default enabled: `read`, `bash`, `edit`, `write`** (MEASURED: the request
  carried exactly these four). Two extra built-in extensions, `codemode` and `tool_search`, are off by
  default.
- Restrict with `--tools a,b,c` (allow-list, replaces the default selection), `--exclude-tools` (deny-list,
  patterns allowed), `--no-tools`, `--no-builtin-tools` (keeps extension tools). Read-only example from the
  help: `pi --tools read,grep,find,ls -p "Review the code in src/"`. MEASURED: `--tools read,submit` sent
  exactly those two tools. MCP tools survive `--tools` unless an entry starts with `mcp__`; use `--no-mcp`.
  READ.
- **There are no permission prompts by design.** "Pi ... does not ask for approval before every tool call."
  READ (`PKG/docs/security.md`). It cannot hang waiting for a tool approval, because none exists in the core.
  The only approval-like thing is **project trust** (`--approve`, `--no-approve`): a trust gate on loading
  project-local `.pi/` settings, extensions, skills, prompts, themes, `SYSTEM.md` and `.pi/mcp.json`. In
  print, JSON and RPC modes the prompt cannot be shown; unless a decision is saved or
  `defaultProjectTrust:"always"`, the protected resources are skipped. READ (`PKG/docs/security.md`).
  Pass `--no-approve` to make that explicit.
- **No built-in sandbox.** pi runs with the OS permissions of its user; the docs say isolation must come from
  a container, VM or sandbox, "usually the strongest practical option", and that "lack of a built-in sandbox"
  is outside their security boundary. READ (`PKG/docs/security.md`, `PKG/docs/containerization.md`). This
  fits the factory model: the container is the boundary.
- Extensions can add permission gates (a `tool_call` handler can return `{block:true, reason}`), which is how
  an operator would add approvals. READ (`PKG/docs/extensions.md`). Extension UI calls (`ctx.ui.confirm`)
  in headless hosts have been a source of hangs (issue #9951 closed, #10724 closed, READ); avoid extensions
  that call the UI.

## 5. Limits and control

| Need | How | Label |
| --- | --- | --- |
| Turn / step cap | **None found.** I searched the docs and `dist` for `maxTurns`, `max_turns`, `maxSteps`; only an unrelated bundled library matched. The agent loop runs until the model stops calling tools. Enforce it outside: count `turn_end` events and kill the process, or use an extension that blocks tool calls after N turns. | MEASURED (search) / INFERRED |
| Token cap per response | `models[].maxTokens` (default 16384); sent as `max_completion_tokens` unless `maxTokensField` says otherwise. | READ, MEASURED |
| Total token cap | None built in. Sum `usage` from the assistant `message_end` events. | INFERRED |
| Context growth | Auto-compaction by threshold (`compaction_start`/`_end` events); it runs a summarising LLM call, which a small model may do poorly (open issues: failed compaction retried indefinitely #12483, summary growing #12242). Consider disabling it in `settings.json` and capping turns instead. | READ |
| Timeout | No wall-clock flag. Network: `httpIdleTimeoutMs` in `settings.json` (default 300000, 0 or `"disabled"` turns it off) is a header/body **idle** timeout. MEASURED: set to 4000 against a server that sent headers then stalled, the turn ended in 4.8 s with `UND_ERR_BODY_TIMEOUT`, exit 0. Retries: `retry.enabled`, `retry.maxRetries` (3), `retry.baseDelayMs` (2000). Use an outer `timeout` for the wall clock. | READ, MEASURED |
| Working directory | The process cwd. It decides `@file` resolution, project config, resource discovery and session grouping. No `--cwd` flag. | READ (`PKG/docs/cli.md`) |
| Extra system prompt | `--append-system-prompt TEXT_OR_FILE` (repeatable); `--system-prompt TEXT_OR_FILE` replaces the default. `.pi/SYSTEM.md` and `.pi/APPEND_SYSTEM.md` are trust-gated. | READ |
| AGENTS.md | `AGENTS.md`, `AGENTS.override.md` and `CLAUDE.md` are discovered and loaded **regardless of project trust**; `--no-context-files` (`-nc`) turns it off. MEASURED: with `-nc` the system prompt held no project context. | READ, MEASURED |
| Sessions | `--no-session` keeps the session in memory; otherwise a JSONL file goes under the agent dir (`--session-dir`). | READ, MEASURED |
| Thinking level | `--thinking LEVEL`, with LEVEL one of off, minimal, low, medium, high, xhigh or max (or `--model id:level`); clamped to what the model entry supports. | READ, MEASURED |
| Sampling | `models[].samplingParams` is merged into every request body (for temperature, top_p and similar). Not run. | READ |

Environment variables that matter (READ, `PKG/docs/environment-variables.md`): `PI_CODING_AGENT_DIR`,
`PI_CODING_AGENT_SESSION_DIR`, `PI_OFFLINE`, `PI_SKIP_VERSION_CHECK`, `PI_CACHE_RETENTION`, `HTTP_PROXY`,
`HTTPS_PROXY`, provider keys (not needed with `apiKey` in `models.json`). pi exports `AI_AGENT=pi` and
`PI_CODING_AGENT=true` to child processes, and the bash tool sees `PI_SESSION_ID`, `PI_PROVIDER`, `PI_MODEL`
and `PI_REASONING_LEVEL`.

**Hermetic run recipe** (MEASURED to run end to end with the fake server, with `env -i`):

```sh
env -i PATH="$PATH" HOME=/some/empty/dir PI_OFFLINE=1 PI_CODING_AGENT_DIR=/path/to/agentdir \
  pi --mode json --no-session --no-context-files --no-extensions --no-skills \
     --no-prompt-templates --no-mcp --no-approve --model local/MODEL-NAME --thinking off \
     [--tools read,bash,edit,write,submit] [-e /path/to/submit.ts] \
  < /dev/null > events.jsonl 2> stderr.txt
```

`--no-extensions` still lets explicit `-e` paths load (READ, and MEASURED with my `submit.ts`). The agent
dir holds only `models.json` (and optional `settings.json`), so no user config is discovered. I did not run
`--no-approve`/`--no-themes` in the measured runs; they are READ from `--help`.

## 6. Extension points

- **TypeScript extensions** (READ, `PKG/docs/extensions.md`): a module with `export default function (pi:
  ExtensionAPI)` that calls `pi.registerTool({name, label, description, parameters (typebox), execute})`.
  Load with `-e path.ts` (repeatable, no build step; pi compiles it on load) or place it in
  `~/.pi/agent/extensions/`. Extensions run inside the pi process with its OS permissions.
- **One-call "submit" tool: supported and measured.** A tool whose `execute` returns `{content, details,
  terminate: true}` ends the agent loop without a follow-up LLM call, provided every tool result in that
  batch is terminating. READ (`PKG/docs/extensions.md`, "Early termination";
  `PKG/examples/extensions/structured-output.ts` is exactly this pattern). MEASURED with this extension:

  ```ts
  import { defineTool, type ExtensionAPI } from "@earendil-works/pi-coding-agent";
  import { Type } from "typebox";
  const submit = defineTool({
    name: "submit", label: "Submit",
    description: "Submit the final JSON result. Call exactly once as the last action.",
    parameters: Type.Object({ result: Type.String(), n: Type.Number() }),
    async execute(_id, params) {
      return { content: [{ type: "text", text: "submitted" }], details: params, terminate: true };
    },
  });
  export default function (pi: ExtensionAPI) { pi.registerTool(submit); }
  ```

  Result: the model's `submit` call produced `tool_execution_start` with `args`, then `tool_execution_end`
  with `result.details` = the params and `result.terminate:true`, then `turn_end`, `agent_end`,
  `agent_settled`. No second model request was made (the log shows one request for the submit run).
  The submitted JSON is therefore in **`tool_execution_start.args`** (or `tool_execution_end.result.details`),
  and in the assistant `message_end` content item `toolCall` with `name:"submit"`. The factory can take the
  last such event as the structured answer. The tool schema was sent as a normal function tool
  (`tools:[read, submit]` with `--tools read,submit`). The adapter must also handle the model never calling
  `submit` (it would end with plain text and `stopReason:"stop"`).
  `promptSnippet` and `promptGuidelines` on the tool add a line to the system prompt's `<tools>` and
  `<rules>` sections. READ.
- **MCP**: built in. Servers are declared in `~/.pi/agent/mcp.json` (stdio or streamable HTTP; SSE is not
  supported) or `.pi/mcp.json` (trust-gated); tools appear as `mcp__<server>__<tool>`. READ
  (`PKG/docs/mcp.md`). `--no-mcp` disables it. A stdio MCP server connected in `-p` mode was reported to
  keep the process from exiting (issue #12238, still open; #12241 closed), so for a submit tool prefer the
  TypeScript extension over an MCP server. READ.
- **Skills, prompt templates, packages, SDK**: pi has skills (`--skill`), prompt templates and installable
  packages; and an SDK to embed the agent in a Node process (`PKG/docs/sdk.md`). Not needed for the factory
  adapter. READ.

## 7. Known problems

Searched with the GitHub API on 2026-12-20 (`repo:earendil-works/pi`), READ. The state is as of that date.

| Issue | State | Why it matters here |
| --- | --- | --- |
| #10415 Startup hangs when stdin is an open non-TTY pipe without EOF | open | I reproduced it (section 2). Always close stdin. |
| #12238 `pi -p` does not exit when a stdio MCP server stays connected | open | Avoid MCP in the factory. |
| #12241 `pi -p` still does not exit on 1.5.2 "hangs whenever extensions are loaded" | closed 2026-11-16 | My runs with `-e` extension exited cleanly on 1.10.0 (MEASURED). |
| #10761 / #10762 Headless `pi -p` hangs forever when an OpenAI-compatible provider silently drops the connection | closed | Fixed by an idle timeout; MEASURED that `httpIdleTimeoutMs` ends a stalled stream. |
| #11339 No stream timeout: one hung completion wedges the turn | closed 2026-10 | Same. |
| #11336 `pi -p` never exits after `session.abort()` | closed | Relevant if the adapter kills runs by abort in RPC/SDK mode. |
| #9718 `--print` exits 0 with empty output when the model exhausts its output budget | closed | Newer docs say `length` now exits nonzero in print mode. In JSON mode check `stopReason`. |
| #10885 llama-server "Context size has been exceeded." not detected as overflow | open | A small context with many tool results yields a plain error, no compaction. |
| #12880 Preserve reasoning-only assistant messages on output length reached; #12997 empty `length` thinking-only turns loop on replay | closed (2026-12-07, 2026-12-11) | Reasoning models that spend the whole budget thinking. Fixed in the 1.10 line; verify. |
| #12261 A tool call naming an unregistered tool never resolves, halting the turn | closed 2026-11-17 | The failure mode of a small model that emits a tool name it was not given. |
| #11573 `tools.<name>` copied into the tool-call name by small local models (codemode) | closed | Keep `codemode` off. |
| #10096 print mode sent `max_tokens=1` for `reasoning:false` models | closed 2026-09 | Old; shows `max_tokens` handling has been a bug source. |
| #12848 duplicate reasoning aliases on replay | open (PR) | Possible 400s on strict servers. |
| #10024 a mid-run change to the tool set moves the head of the system prompt, re-billing the cache | open | Do not change tools mid-run. |
| #12483, #12242, #12572, #12076 compaction failures and loops | open | Cap turns externally; consider disabling compaction. |

I found no issue reporting a tool-call parsing failure specific to `llama-server` in the 35 results for
"llama-server tool call"; the tool-call parsing happens on the server (the `--jinja` chat template), and pi
just reads the OpenAI-format `tool_calls` delta. INFERRED. #9974 (closed) concerned the Responses API of
llama.cpp, which the factory does not use with `openai-completions`.

## 8. Better or worse than opencode for small local models

MEASURED, pi 1.10.0, default tools, with `--no-context-files`, no extensions, no skills:

- System prompt: **2,505 characters** (about 600 tokens at 4 characters per token, INFERRED). It has a one
  line preamble, a `<tools>` list, a `<rules>` list of 8 lines, a `<docs>` block (six lines pointing at the
  installed docs path, which is wasted on a task-bound agent: it can be dropped with `--system-prompt` at the
  cost of losing the tool rules), a `<model>` line and a `<cwd>` line.
- Tool definitions, 4 tools (`read`, `bash`, `edit`, `write`): **2,956 characters** of JSON (about 740
  tokens, INFERRED). With `--tools read,submit`, the system prompt shrank to the one-tool list.
- Whole first request body: **5,849 bytes** (about 1.4k tokens of fixed overhead, INFERRED).

Those numbers are small. I did **not** measure opencode's prompt and tool set in this session, so I can not
state the ratio. From prior knowledge only (INFERRED, unverified here): opencode sends a longer system prompt
and more tool definitions (it has a todo tool, a task tool, glob, grep, webfetch and more by default), so
pi's smaller fixed overhead is plausible. Measure opencode with the same fake server before deciding.

Other points for small models:

- Better: tight, explicit tool selection (`--tools`), a typed terminating `submit` tool with one call, no
  permission prompts, one JSON stream with `usage`, an `edit` tool with exact-text replacement and multi-edit
  batching, and a documented hermetic mode.
- Worse or risky: pi has **no turn cap and no wall-clock cap** (outer enforcement needed); **JSON mode exits
  0 on failure**; the stdin-EOF hang; compaction can run an LLM summary on a small model; the project
  releases a major-looking number every few weeks (1.10.0 in about a month of 1.x), the package was renamed
  and moved organisations in 2026, so pin exact versions and re-run the fake-server check on each upgrade;
  the fixed 170 MB `node_modules` and Node >= 22.19 requirement are heavier than a single binary.
- The default `edit` tool requires `edits[].oldText` to match exactly and uniquely; small models often get
  that wrong. Same class of problem as opencode's edit tool. INFERRED, not measured.

## 9. Check against the real llama-server (PI-T09)

Setup. MEASURED on 2026-12-20: pi 1.10.0 (npm into a scratch folder, `--ignore-scripts`), run with
`--mode json --no-session --tools ls` in a folder of two empty files, against the local model server's
`llama-server` (`--jinja`, `--reasoning-effort low`, model `qwen4-35b-a3b`, build named `b1-59b7165` in
`system_fingerprint`). The config was what the adapter writes for a local model: `api: openai-completions`,
`compat.supportsDeveloperRole: false`, `compat.supportsReasoningEffort: false`, `compat.maxTokensField: max_tokens`,
`reasoning: true`, compaction off, `maxTokens` 1024. A logging proxy on loopback sat between pi and the server and
wrote each request and the head of each reply; it changed nothing. The run was one prompt that needs one tool call:
two requests, nothing loaded or changed on the server.

Result. Both requests came back `200` and pi ended with `agent_settled`; the first assistant message stopped on
`toolUse`, the second on `stop`, no error, no retry. The three points of the spec's open question:

- **`max_tokens`.** The first request holds exactly these keys: `max_tokens` (1024, the model's limit from the
  config), `messages`, `model`, `store` (false), `stream` (true), `stream_options` (`include_usage`), `tools`. No
  `max_completion_tokens`, no `reasoning_effort`, no `chat_template_kwargs`. The server accepted it and streamed.
- **`content: null` on replay.** The second request replays the assistant turn with `content: null`, a
  `tool_calls` array (one `ls` call) and the `tool` message with its `tool_call_id`. The server accepted it and
  answered. The user message's content is an array (`[{"type":"text",...}]`), also accepted.
- **`reasoning_content` on replay.** The replayed assistant message carries a `reasoning_content` field (139
  characters of the model's thinking, as the server streamed it). The server accepted it. The replies stream
  `reasoning_content` in the deltas, and the first delta has `content: null`; pi read both.

Usage. The first message counted input 777 and output 43; the second input 16, output 11 and `cacheRead` 820
(llama.cpp's prompt cache reused the prefix), so `usage.input` there is the new tokens only. `cost.total` is 0 for a
model with no price, as the adapter expects.

What this does not show. One short run with a 1024-token output limit, `--reasoning-effort low` and one tool call. A
long output that ends on `length`, a model that answers without reasoning, a call to `ygg_submit` through the bridge
and an image were not run against the real server (the stand-in smoke covers the bridge and `terminate`).

## What is not known

- Section 9 ran pi against the real `llama-server` (one prompt, one tool call). Not run there: a long output that
  ends on `length`, a model without reasoning, `chat_template_kwargs` (pi does not send it), and images.
- RPC mode was read but not run.
- I did not capture the exit code of print mode on failure (docs say nonzero) and did not prove there is zero
  outbound traffic with `PI_OFFLINE=1` (needs a network namespace).
- Opencode's own prompt and tool-definition size was not measured, so section 8's comparison is one-sided.
- Whether the retry-and-compaction defaults help or hurt a 30B-class local model is untested; no real task
  was run.
- The size and tokenisation of the prompt are estimated at 4 characters per token, not tokenised with the
  model's tokenizer.
- Whether the in-process `terminate:true` behavior holds when the model calls `submit` together with another
  tool in the same assistant message (the loop continues unless every result terminates) was read, not run.
