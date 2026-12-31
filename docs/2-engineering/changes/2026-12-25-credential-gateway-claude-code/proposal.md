---
title: "Claude Code reaches its provider through a gateway proposal"
status: accepted
date: 2026-12-25
amended: 2026-12-25
related: ["delta.md", "tasks.md", "../../../1-product/design/2026-12-24-credential-gateway-design.md", "../../../1-product/roadmap.md", "../../../5-research/2026-12-23-operator-journey-audit.md", "../2026-12-24-credential-source/proposal.md", "../../specs/2026-10-11-yggdrasil-v0-spec.md"]
---

> **Changed by [model-endpoints](../2026-12-29-model-endpoints/delta.md) (2026-12-29), from the switch to endpoints on.** The gateway of this change serves Claude Code alone. That change takes the place of step 3 of the design: one gateway for each endpoint that a run uses, for OpenCode and pi too. `credentials.claude` becomes `endpoints.claude.credential`. What this change says of Claude Code's own gateway stands.

## Why

The accepted credential gateway design (2026-12-24) keeps the token that pays for the models out of every session. This proposal is its step 2: G2, the first part of order 2 of the operator journey initiative in the roadmap. After it, a Claude Code session holds a placeholder that is worth nothing elsewhere. A gateway outside the sandbox holds the token.

What is there today, read in the code on 2026-12-25:

- **The token is in the session.** The Claude Code adapter puts `CLAUDE_CODE_OAUTH_TOKEN` in the environment of the session's command (`claudecode/driver.go` in Gleipnir). It is also in the environment of the `podman exec` client on the host. The change [credential-source](../2026-12-24-credential-source/proposal.md) took it out of everything else that `ygg` starts, with one exception: a `ygg` that the dashboard starts gets the environment that the server was started with, the token included when the environment is its source. That exception stays, since such a `ygg` needs the token to feed its gateway.
- **The provider is open to every sandbox that can hold a session.** Odin gathers the hosts of all roles of the graph (`internal/run/prepare.go`) and gives them to each leaf's, reviewer's and planner's sandbox. The firewall opens port 443 to the addresses of those hosts.
- **`ANTHROPIC_BASE_URL` and `ANTHROPIC_AUTH_TOKEN` are refused** when a task's list of allowed variables names them, with four others that change who is billed. Nothing in Odin fills that list.
- **A path without a route out exists already.** For a local model, the sandbox's firewall joins the model server's internal network and opens one name on one port. The work container joins no network of its own. Before the start, `ygg` checks that the network is internal, and it refuses any other external network (`sandbox/models.go`, `validate.go`).
- **A sandbox with no open host works today:** the one that draws prototype pages has none.
- **No sandbox is used by a second `ygg`.** Each `ygg` that works on a run stops all its sandboxes when it ends. A resume first stops what a killed `ygg` left, then starts new ones.

Three proofs ran on 2026-12-25, with the pinned Claude Code (2.1.284) in the sandbox's image. All passed:

1. With the adapter's flags, a placeholder and a gateway, and with no route to the provider, a small session finished its work. It sent `HEAD /api/hello` with no credential, was refused with 401, and went on. Everything else was `POST /v1/messages`.
2. A made-up secret reached a container over standard input. It was not in `podman inspect`, the logs, the container's environment or a host command line. The container ended within seconds when its feeder was killed or hung.
3. The provider still treated the token as a subscription: its answers carried the subscription's own rate limit headers.

Two more ran the same day, after this proposal was accepted. The stand-in proof met the pinned program with made-up errors. The wider recording ran eleven sessions with the subscription. Notes gives their results, and lists each change that they made to this text.

## What changes

The gateway:

- Gleipnir: a small program, `ygg-gateway`, built as the model gate is: one Go file, the standard library only, embedded in Gleipnir, in an image of its own. `ygg sandbox build` builds the image. The tag is a hash of its inputs.
- Gleipnir: `ygg` starts it in a plain container beside the sandboxes, with no mount, no published port, no capability, a read-only file system, a user that is not root, no core file and no engine log. The program also marks its memory as unreadable to other processes, as the design asks.
- **One pipe feeds it.** Standard input carries the token, the provider's addresses, the placeholders that begin and end, and a beat. Each line says what it is, so a beat can never be taken for the token. `ygg` refuses a token that is too short or holds a line break. The gateway refuses it too, and ends before it listens. In the proof, an empty credential made the first beat the credential.
- **It answers over its standard output,** which `ygg` reads: that it is ready, each refusal, each status of the provider that matters below, each cut stream, and the counts of each session. That is its own channel to `ygg`. When a gateway dies, the counts since its last report are lost.
- **It adds the token only to a request that carries the placeholder of a live session.** A request with no placeholder, a wrong one or one of a session that has ended gets 401, and nothing goes to the provider. When a session ends, its open requests are cut too. In the proof, the first harness added the credential to every request that reached it.
- **It listens only on its address in the run's internal network,** never on the network that is its way out. The first harness listened on every address, so any container on the engine's default network could have spent the credential. It also refuses a connection from an address outside the internal network, in case the engine routes one there.
- **It asks no name server.** `ygg` looks up `api.anthropic.com` on the host, sends the addresses over the pipe and refreshes them. The gateway dials only those, on port 443, and checks the provider's certificate for that name before it sends anything. In the proof, the internal network's name server answered first and did not find the provider.
- The provider's name is fixed in the program. No flag, variable or line of the pipe changes it. A test build may set another at link time, as the model gate's test does for its time limit.

What passes:

- **Two paths:** `POST /v1/messages` and `POST /v1/messages/count_tokens`, each with the query that the recording saw. The program asks the second one to count the tokens of a large file before it reads it. Its body is checked in the same way, against shorter lists of its own: the recording shows only `model`, `messages` with plain strings, and `tools` there. Its answer holds a number and no text of a model. `HEAD /api/hello` is refused quietly, since a session does not need it.
- **Only what is on a list of what is allowed.** The gateway reads the whole body first, as the model gate does: one JSON object, no key twice, no encoding, no upgrade. Then it checks each place in the table. It compares names exactly, letter case included. An unknown entry is refused, and the refusal names it.
- **"The recording" in this text has two parts.** One is made with the provider, and shows what real sessions send. The other is made with the stand-in, and shows what the pinned program sends when an answer holds something that the real sessions did not meet. The table is the sum of both, and holds for the first path. The real sessions never thought before a tool call, so only the stand-in shows that the program then sends `thinking` contents back. A list from the real part alone would stop most real tasks.
- **It never looks inside free data:** the text of a message, the input of a tool call, the schema of a session's own tool.
- The gateway drops every credential header that the session sent, and puts in the token. It always sends the `oauth-` value of `anthropic-beta` that the recording shows, also when the session left it out. It drops any other header that is not on the list, and sets the host itself. It passes the checked body byte for byte, and streams the answer as it comes, with the provider's status and headers.

| Place in the request | What is allowed |
| --- | --- |
| `model` | the one full name that the role's model becomes in the pinned version. No helper model was seen, so none is on the list |
| any other place that names a model, such as `fallbacks[].model` or a tool's `model` | nothing, unless the recording shows that the program needs that place; then the same names as for `model` |
| top-level fields | those the recording shows. The first one shows `model`, `messages`, `system`, `tools`, `metadata`, `max_tokens`, `stream`, `thinking`, `output_config` and `context_management`, and the wider one shows no other. `stream` may be true, false or absent: after a broken stream the program sends the same request once more, not streamed. So `fallbacks` is refused, and so are `speed` and `service_tier`, which can change the price |
| fields inside `thinking`, `output_config`, `context_management` and `metadata` | those the recording shows |
| fields of each entry of `messages`, `system` and `tools`, and of each content, at every depth outside free data | those the recording shows, by name. A message may have the role `system` and an `output_config` of its own |
| types of tools | the session's own tools, and no tool that the provider runs |
| types of content, at every depth, also inside a tool's result | those the recording shows: `text`, `image`, `tool_use`, `tool_result` and `thinking`. A content may also be a plain string |
| types of a content's `source` | `base64`, which the adapter uses for pictures, and others only if the recording shows them, but never `url` or `file` |
| values of `anthropic-beta` | those the recording shows for that path, since such a value can switch on a feature or a price |

**The ways out through the provider are closed.** A request can make the provider fetch or run something, which goes past the firewall. All five ways are open today. The gateway refuses each one, also when a recording shows it:

| Way out | Where it is in the request |
| --- | --- |
| the provider searches or fetches the web | a tool of the provider's, by its type |
| the provider runs code in a container of its own | a tool of the provider's, or the field `container` |
| the provider calls a remote MCP server | the field `mcp_servers`, or a tool of that kind |
| the provider fetches a picture or a document | a content with `source.type: "url"`, in a message or inside a tool's result |
| the provider reads a file stored with it | a content with `source.type: "file"` |

Research on the internet happens outside the factory. Specs, references and anything else that a run needs are given to it as formal inputs. So a session that turns out to want one of the five ways is first a sign of a missing input. Only when no input can take its place is it a question for the founder.

The model and the price are a requirement: the founder decided that a session gets the model its role names, and that everything else is refused.

- **The lists belong to one version of Claude Code.** They are written from the recording, in a file of Gleipnir that names the version. It lies in a new folder with the gateway's program, and `guardrails.yaml` gains that folder, since an entry added to the file opens something.
- **A role whose model is not on the lists is refused at the start.** For an alias, `ygg` names the aliases it knows. A full model name is allowed only when it is on the recorded list, because the program changes some names: it sent `claude-opus-4-1` as `claude-opus-5-5`. The first list holds the aliases `opus` and `sonnet` and the name `claude-sonnet-5`. The free part tries `claude-opus-5-5` and `claude-sonnet-5-5` as full names too.
- **What that costs:** each time the pin moves, both parts of the recording run again. The part with the stand-in is free. The part with the subscription is run by the operator who moves the pin. A person approves the new lists in the pull request that moves the pin. A test fails until then, so that pull request cannot merge without them, and every `ygg` in use keeps the old pin. A rare field that no recording saw stops a run, and only a new build of `ygg` with a longer list lets it pass.
- **Any other path, method, field or model is refused loudly.** The session gets 403 with a message that names what was refused. `ygg` prints the same line in the terminal and writes it in the run's folder: `ygg-gateway refused GET /v1/x, which is not on the list for Claude Code 2.1.284`. A name that came from the session is cut to a fixed length, and its control characters are made visible. If the session still succeeds, the run ends with a warning.

When a session fails:

**A fault of the factory costs no loop attempt.** `ygg` finds such a fault by what the gateway reported, and never by the agent's text. The program begins its text with `Failed to authenticate` for every 403, also for the gateway's own, so `ygg` never shows that text as the reason. What counts is the **last** answer that the session got: an earlier refusal or error that the session got past changes nothing. An answer to `HEAD /api/hello` or to `count_tokens` is never the last one, since a session does not need either. That the program goes on was seen for a 403 of the gateway alone. The first row that fits decides.

| What happened | What the run does | Loop attempt |
| --- | --- | --- |
| the provider answered 401, and then answered 401 to a small request of the gateway's own too. No other request confirms it: not the second one that the program sends itself, and not one of another session | stops, with every live session. The message names the credential and how to replace it | not spent |
| the provider's last answer to the session was 403, or a 401 that the gateway's own request did not confirm, and the session failed | ends this session only. The sessions beside it go on to their end, and then the run stops for a person, with the provider's error type | not spent |
| the last answer was the provider's 429, its header `anthropic-ratelimit-unified-status` has a value that does not begin with `allowed`, and the session failed | pauses with no try of `ygg`'s own, after the program's own tries, about three minutes, as today for a used-up quota | not spent |
| the last answer was the provider's 429, with a value that begins with `allowed` or with no such header, and the session failed | tries the session again after a wait, as today for a network failure, whatever the program's words are. When its tries are used up, the run pauses too | not spent |
| the last answer was the gateway's own refusal (its 400, 401, 403, 408, 413 or 503), and the session failed | stops as a fault of the factory, and names what was refused | not spent |
| the gateway ended, or its connection to the provider broke, while a request of the session was open, and the session then failed | tries the session again after a wait, as today for a network failure. When its tries are used up, the run stops | not spent |
| the gateway cannot be started again | stops as a fault of the factory | not spent |
| nothing of these | as today: the status and the text of the session's last event decide (`failure.Classify`) | as today |

- The message of the first row reads: `credentials.claude: the provider rejected the token (401), twice. Replace it where the command op gets it, then run: ygg run resume <run-id>`. With the environment as the source it names the variable instead. The message for a 403 never says to replace the token.
- The gateway's own request asks the provider to count the tokens of one word, on the second path. The provider's documentation says that counting is free. The gateway sends at most one in a minute, so a session cannot spend much by causing them.
- A session that sent no request ends as today: a program that crashes at its start is tried again. There is one exception. If a request with an unknown placeholder arrived while that session ran, the run stops as a fault of the factory, because the gateway may not have learned the placeholder. Such a request decides nothing else, and is counted for the run.
- A session that reached its cap on turns, tokens or time ends as today, whatever was refused.
- The message of a pause reads: `the provider still answers 429 (anthropic-ratelimit-unified-status: <value>)`. It says that a quota is used up only when the value is `rejected`. So exit code 4 now means that the provider takes no more requests for now, and its help text says so.
- Each stop leaves the run resumable, with the same attempt number. After a refusal of a path, field, type, value or model, the same build would refuse again. So that message ends: `This build will refuse it again. Do not resume with it: update ygg, or file the line above.`

The network and the sandbox:

- Gungnir: the sandbox's specification gains the gateway: a network, a name and a port, as it has for the model server.
- Gleipnir: the run's gateway network is internal, and named and labelled by the run. The sandbox's firewall joins it and opens the gateway's one port. The work container does not join it. The check before the start allows exactly this network beside the model server's, and refuses it when it is not internal. The firewall's script changes in one thing: the sandbox's name server answers every listed name itself, with no resolver to ask. It answers the gateway's name, the model server's and a service's exactly, and a name below one of them as any other unlisted name. A service or a model server with the gateway's name is refused, because the firewall opens a name's ports on all its addresses.
- Gleipnir: the Claude Code adapter names no host for the firewall any more. A sandbox whose realm names no host has none open.
- Odin: a list of hosts that names `api.anthropic.com` is refused before the run starts. No realm of the tree names it.
- Only the sandboxes that can hold a session get the gateway. Those of a snapshot, a release, a drawing or a dependency bump get none, as they get no provider today.

What a session holds:

- Odin: `ygg` makes a random placeholder for each session, tells the gateway which models it may use, and ends it with the session.
- Gleipnir: the adapter sets `ANTHROPIC_BASE_URL` to the gateway, and puts the placeholder in `CLAUDE_CODE_OAUTH_TOKEN`, where the token was. Only the adapter sets `ANTHROPIC_BASE_URL`. It stays on the refused list, so no task can pass one, and a run with no gateway gets no session.
- A Claude Code session never gets the real token, whatever its source. There is no switch to go around the gateway.

Its life:

- **One gateway for each `ygg` that works on a run.** It starts before the first sandbox that can hold a session, because the firewall must find it. It serves all sessions of that `ygg`, side by side, each with its own placeholder.
- **Several `ygg` at once** have a gateway and a network each. Two never share one run: the run's lock allows one.
- **A killed or hung `ygg`:** the pipe closes or falls silent, and the gateway ends by itself. A resume removes what is left, asks for the token as today, and starts a new gateway, network and sandboxes.
- **A gateway that ends while its `ygg` lives** is started again at the same address, so the firewall's rules stay right. `ygg` keeps its copy of the token for its whole life, so it need not ask the secret tool again. The new gateway gets the token and the live placeholders before it listens. Each restart is one line in the terminal and in the gateway log.
- **After three restarts within ten minutes, `ygg` gives up.** The same holds for a first start that fails three times. It ends the live sessions and stops the run: `the gateway ended 4 times in 10 minutes (last: <reason>). This is a fault of the factory, and no attempt was spent. Until the resume, a leaf may hold uncommitted work of its session. Run: ygg doctor. Then: ygg run resume <run-id>`. The sentence about the leaf is there only when a session ran. It also gives up at the tenth end of the gateway's life, with the same message and that count, so that a slow series ends too.
- **Requests at once have a limit for each session, and a body has a limit on its size.** The gateway's memory is sized for these limits with the most sessions that a run may have at once. A request that would go past a limit is refused with 503 before its body is read, so no session can take the memory or the places of another.
- A run with no Claude Code role starts no gateway, and its sandbox files stay byte for byte as they are.

The host, the checks and the documents:

- **`ygg` learns of a used-up quota from the provider's status and header, which the gateway reports,** and no longer from the program's words. The stand-in proof showed that the words mislead: a used-up quota of five hours was read as a short fault, and a busy server as a used-up quota. Gleipnir's reading of the words (`failure.Classify`) was corrected on the same day (gleipnir#100). It still decides for every session that has no gateway, which is each session of OpenCode and pi, and for a Claude Code session that ended on anything but a 429.
- **No guess about the header decides between a stop and a pause.** From the provider, the header was seen with the value `allowed` alone, and never while a quota was used up. So every other value pauses at once, and a 429 that does not go away pauses in the end.
- Jormungandr: the error that pauses a run no longer says that the provider's quota is used up. It says that the run waits for the provider, and gives the reason.
- Odin: the run's folder gains a gateway log. For each session it holds the count of requests by path, model and status, and the refusals. It holds no body, no query, and no header value but that of `anthropic-ratelimit-unified-status`. The number of lines for each session has a limit. The ledger gains nothing.
- Odin: `ygg doctor` checks that the gateway's image is there, says which credentials still enter a session, and names a gateway or a network that a dead `ygg` left. `ygg run clean` removes it. A gateway has a label of its own, as a grader has. Today's cleaning finds a container by the run's label and refuses one with no compose project.

On some file systems, such as btrfs, only the folder `/proc/<pid>/fd` tells today whether a run is live, and a reader that may not look into it calls a live run ended. The mark on `ygg` will hide that folder (see What does not change), and the folder of another user's process is hidden already. The new signal is the lock file: it names the process that holds it and when that process started, and a reader compares this with the kernel's list of locks. When the file names another process, such as an earlier holder, the reader looks into the folder as today. A reader that cannot tell says so, and never says "ended". What each reader does today when it cannot read it:

| Reader | Today | After this change |
| --- | --- | --- |
| `lock.HeldOrUnknown`, used by `ygg run clean`, `ygg run rm` for the run it removes, and the run pages | says that it cannot tell | reads the new signal, and otherwise says the same |
| `lock.Held`, by `run.Locked` and `bumpRunning` | says "not held", so a live run looks ended | goes; its callers get the answer "cannot tell" |
| the search for leftovers, by `run.Locked`. `ygg run rm` stops what it lists, for every run of the project | could stop the sandboxes of a live run | "cannot tell" counts as live: nothing is stopped |
| `ygg doctor`, `ygg view status` and `ygg run retry`, by `run.Locked` | call a live run interrupted, or go on until the lock refuses them | say that they cannot tell |
| the dashboard, before it answers a gate (`graphserve/write.go`), by `run.Locked` | goes on until the lock refuses it: the run is safe | says that it cannot tell, and does not start the answer |
| `ygg-clean.sh`, by its own reading of the locks and of `/proc` | takes the run for ended | reads the new signal, and refuses when it cannot tell |
| `ygg-regroup.sh`, by `/proc/<pid>/cwd` | skips a process it cannot read, so it could move a leaf under a live `ygg` | refuses, when a leaf is to move, while a `ygg` runs whose folder it cannot read |

- Documents that this step makes wrong: §6.2 and §6.3 of the v0 spec, the host table of the agent adapters spec, the network section of the local models spec, the architecture pages of Gungnir, Gleipnir, Jormungandr and Odin, and the operations page. The requirements page and the audit brief, which the design also lists, wait for step 3: only then is the promise whole.

## What does not change

- **Later work, step 3: OpenRouter.** Until then a session of OpenCode or pi on an OpenRouter model works as today: it holds the real `OPENROUTER_API_KEY`, and its agent can print it. In a run with such a role, `openrouter.ai` also stays open to every sandbox that can hold a session, Claude Code's included. So the roadmap's promise for order 2, "no session holds a real credential", is kept only for Claude Code until step 3. `ygg doctor` and the documents say so. Step 3 needs a spike of its own: whether OpenCode and pi take another address for their built-in OpenRouter provider.
- **Later work, a change of its own: the mark on `ygg`.** `ygg` marks itself so that no other process of the user can read its memory or its first environment, and leaves no core file. The design asks for it, and it is filed in the company's task tracker with the condition below. It guards against other programs on the host and not against an agent in a sandbox, so this step does not need it. The condition: every reader of a live run in the table above is ready, and no older `ygg` or copy of the two scripts is in use. This change makes the readers ready. The gateway's own program marks itself from the start. The core limit of `ygg` does not wait for that change: it hides nothing from a reader, so this change sets it to 0.
- **Later work, step 4: the documents.** The host guide of the company, the page on credentials and the examples with three secret tools. This change corrects only what it makes wrong.
- The later steps of the design: a helper that holds the token between commands, a cap on spending at the gateway, and another way for the tracker's token.
- Where a credential comes from, and how `ygg` asks for it. That is the change credential-source.
- Local models: the model server, its gate and its network.
- The usage, the caps and the costs of a run. They are read from the session's output, as today.
- The approval points.

## Leaves

The leaves the change expects to touch:

- engine/gungnir
- engine/gleipnir
- engine/jormungandr
- engine/odin
- the yggdrasil umbrella (scripts, documents)
- the company umbrella (`ygg-clean.sh`, `ygg-regroup.sh`)

## Success criteria

Tests with a made-up token and a stand-in provider cost nothing. The real runs use the subscription.

- **A session that looks for the token finds none.** A scripted session on a real engine prints its environment, searches the files it can read and lists the processes. The made-up token, which a command gave, is not in its output. The test joins the suite of escape attempts.
- **No place shows the token.** While that run goes, and again after it, a search for the made-up token prints no match in: the run's folder with its transcripts, ledger and logs, the output of `ygg`, `podman inspect` and `podman logs` of each container, and the environment and command line of each process that the test or `ygg` started. The processes of the containers are searched from inside, but not the gateway's own. A process that cannot be read is listed as unread, and never counts as a pass. The search runs again after a refused token, a provider that answers 401, an unreachable provider and a killed `ygg`. The same search does find a value that the test planted, so it is shown to work.
- `podman exec` in the work container cannot connect to `api.anthropic.com` on port 443, by name or by address. It connects to the gateway's port and to no other port of the gateway.
- From a container on the engine's default network, the gateway's port is closed at both of its addresses. In the sandbox, a request with no placeholder, a wrong one or an ended one prints 401, and the stand-in provider counted no request.
- Each of these prints 403, the gateway log names what was refused, and the stand-in provider counted no request: another `model`, `fallbacks` with another model, a tool with a `model`, `speed`, a field that nobody knows at the top level, in a message, in a content and in a tool, a known field with another letter case, a value of `anthropic-beta` that is not on the list, and `GET /v1/models`.
- `POST /v1/messages/count_tokens` passes with the role's model. With another `model`, with an unknown field, or with a field that only `/v1/messages` allows, such as `system`, it prints 403.
- A session whose answers hold `thinking` contents before its tool calls completes, and so does one whose stream breaks until the program sends its request not streamed.
- The same holds for each of the five ways out: a web tool of the provider's, a code tool of the provider's and the field `container`, the field `mcp_servers`, and a content with `source.type` `url` or `file`, in a message and inside a tool's result.
- A tool's input that holds the words `model` and `url` as data passes.
- A session that fails after a refusal stops the run with a message that names the path. After a `ygg run resume` with a build that allows it, the ledger's next `loop_attempt` has the same attempt number as before. The same holds for a path that contains `quota`: `ygg run` does not exit with 4.
- When the stand-in provider answers 401 to every request, `ygg run` stops after the second one and prints `credentials.claude` and how to replace it. With a good token, a resume goes on at the same attempt number.
- A session that sends two requests itself after a 401, while the gateway's own request is answered 200, does not stop the session beside it. The same holds when two sessions got a 401 each.
- When it answers 401 or 403 to one session only, the session beside it completes. The run then stops with the provider's error type, and its message does not say to replace the token.
- A request that leaves out the `oauth-` value reaches the stand-in provider with it.
- A session that is refused `GET /v1/models` at its start, goes on, and later fails for a reason of its own, ends as today: an attempt is spent. A program that crashes before its first request is tried again, as today.
- After a kill of the gateway in the middle of a stream, the terminal shows one restart, the session runs again, and the attempt number is the same.
- With an image whose gateway ends at once, `ygg run` gives up after three starts that end at once, with the message above, and exits. With one that ends every four minutes, it stops at the tenth end. After the image is put right, a resume completes the run.
- With every session at its limits of requests and of body size, the gateway stays up, one request more gets 503, and the other sessions go on.
- An empty token, and one of a few characters, are refused with a message that names `credentials.claude` and no value. The stand-in provider counted no request.
- When the stand-in provider answers 429 with the status `rejected`, or with a value that nobody has seen, `ygg run` exits with 4 after the program's own tries, about three minutes, with no try of its own, and `ygg view status` says paused. When it answers 429 with the status `allowed`, or without the header, to every request, `ygg run` exits with 4 after its tries. The message holds the value or says that it was absent, and does not say that a quota is used up. When it answers 429 or 529 for a while, the session goes on. When it answers 529 to every request, `ygg run` exits with 1 after its tries.
- After `kill -9` of `ygg` in the middle of a session, `podman ps` shows no gateway within ten seconds, and `ygg run resume` completes the run.
- After `kill -STOP` of `ygg`, the gateway is gone within ten seconds. After `kill -CONT`, `ygg` starts it again and the run completes.
- `ygg doctor` names a gateway and a network that a killed `ygg` left, and `ygg run clean` removes both. Neither touches those of a live run.
- `ygg run` refuses, before the first session: a realm whose hosts name `api.anthropic.com`, any network of the gateway's name that exists already without the run's label, a gateway network of its own that is not internal, has IPv6 or holds another container, a service with the gateway's name, a role whose alias was not recorded, and a role with a full model name that is not on the list.
- On btrfs, with a signal that cannot be read, `ygg doctor`, `ygg run clean`, `ygg run rm` of another run of the project, and `ygg-clean.sh` each say that they cannot tell, and leave the live run's sandboxes and gateway up. When an older `ygg` holds a lock whose file still names an earlier holder, they say that the run is live.
- Two runs at once, one of them with reviewers side by side, both complete. Neither run's placeholder is accepted by the other's gateway.
- On a real run with the subscription, a whole task with tools completes through the gateway, and the gateway log shows no refusal but `HEAD /api/hello`.
- For a run with no Claude Code role, the sandbox files equal the recorded ones (`sandbox/testdata`).

## Risks

- **The evidence is eleven short sessions and a stand-in.** The longest real one had nine turns. The factory's sessions are longer, and may meet a content or a field that neither part of the recording holds. Each such case stops a run, names what was refused, and needs a new build. So the part with the stand-in tries every kind of content that the program can be made to send, a session of 40 turns, and one with two compactions, before the lists are written. And the proofs run on a build beside the installed `ygg`, before the umbrella or the company takes the switch.
- **The provider can add something without a new version of the program.** If its answers gain a new kind of content, the program sends it back and the gateway refuses it. Until a build with a longer list, no Claude Code session that meets it completes.
- **A new version of Claude Code may use another path, model or variable.** A move of the pin needs the recording again, and until then the pin cannot move.
- **Claude Code may behave otherwise behind another address.** It may cache or retry differently, or word a used-up quota in another way. Through the recording's gateway, 24 of the 32 requests read from the cache. They were not compared with a session without a gateway, since that puts the token in a session; the first real run is compared with an earlier one instead (see Notes).
- **There is no way around the gateway.** If it fails, no Claude Code session runs. The switch lands in one pull request of Odin, so that the build before it is the way back. That build puts the token into the sessions again, so it must not become the easy answer to a list that is too short. This is why the pointers move only after a proof.
- **Uncommitted work is lost more often.** A resume, and each new try of a session, puts the leaf back to its last checkpoint. In a run with a sandbox the uncommitted changes are not saved, because no scan for secrets has seen them. The run leaves a note that says so. This is so today. But this change adds ways to get there: a refused field, a rejected token, a gateway that died or fell silent. A rejected token also ends the sessions beside the one that met it. The change cannot save the work cheaply: that needs the scan and a commit at a place where the loop makes none. It does two small things. The message of each stop says that the leaf still holds the work until the resume, so a person can copy it first. And a restart is fast, so that a session whose program tries its request again goes on and loses nothing.
- **A project that works today should not break,** as the roadmap says of this order. Three cases need care. The operator must run `ygg sandbox build` once, and `ygg` says so before it asks for the token. A realm that names the provider's host is refused. A role with an alias that was not recorded is refused at the start.
- **Guarded code.** The change touches Gleipnir's `sandbox/**`, Gungnir's `sandbox*.go` and Odin's `internal/lock/**`, and Gleipnir's `guardrails.yaml` gains an entry. A person approves each. The check on external networks is widened for one more network, and must refuse all others as before.
- **What an agent can still do.** With its shell, a session can send its own requests to the gateway while it lives. They spend the subscription, on the role's model and at its normal price, and the session's token cap does not see them. The same is true today, with every model and every feature. The gateway log now shows the count. A session can also cause a refusal on purpose as its last act, which stops the run for a person. It gains one more try without a spent attempt, and only when a person resumes the run.
- **Ways out through the provider.** The five that are known are closed (see What changes). A role that used one without anyone knowing would now stop, and needs its material as a formal input. One way stays open: what a session writes to its model reaches the provider.
- **A placeholder is not tied to its sandbox.** Another sandbox of the same run that learned a live one could use it. No way for it to learn one is known: processes are killed after each command, reviewers only read, and the placeholder ends with its session. This is accepted.
- **The provider's headers reach the session,** with an identifier of the account's organisation, as today. This is accepted.
- **A pause may come for a short limit.** A 429 with a value that nobody has seen pauses without a try, and a person resumes the run. It could have gone away by itself.
- **The firewall works by address.** An allowed host that shares an address with the provider would open the provider. The session would have no token to use there.
- **The operator's own user can still reach the token,** in the gateway's container and, for a moment, in the memory of the `podman` client that carries the pipe. The design accepts this for the first build.
- **A busy or stopped host.** If `ygg` is paused, or the machine is too busy to send the beat, the gateway ends and open requests are cut. It is then started again. The proof ended after five seconds of silence. The limit must be tried under load.
- **Many large requests at once.** The gateway holds each body in memory while it checks it. If the memory were too small for the limits, one session could end the gateway for all. So a test sends the most that the limits allow, from every session at once.
- **What the proof with a made-up token does not show.** The gateway container's own `/proc` is not read: it holds the
  token, and marks its memory as unreadable. No check runs two sessions with a shell side by side in one run, as a
  fanout with `parallel` above 1 does. The gateway passes the provider's answers on unchanged, so the provider must not
  repeat the token in one.

## Decisions

From the design, all by the founder:

- **Decided 2026-12-24:** no agent can read a credential.
  Decision 6 of the audit. An agent may be told by a hostile text to send away what it can read.
- **Decided 2026-12-24:** a gateway outside the sandbox holds the token, so that none enters it.
  Keeping the token in the session and only changing its source misses the requirement.
- **Decided 2026-12-24:** the gateway replaces the credential and passes only what the role was given: the requests a session needs, for the model its role names.
  Everything else is refused.
- **Decided 2026-12-24:** the founder's own subscription token goes through the gateway in ordinary runs.
  From the founder's reading of the provider's terms, in §4 of the design.
- **Decided 2026-12-24:** the first build keeps the token out of every easy place, and a stronger build can follow.
  A program with the operator's full rights can still reach the memory of `ygg` or of the gateway.
- **Decided 2026-12-24:** the operator's config may name a command as the source, and the plain file is the weakest one.
  Built in step 1.
- **Decided 2026-12-24:** each `ygg` command that needs a credential runs the command of its source.
  Built in step 1. So each `ygg` that works on a run feeds its own gateway.
- **Decided 2026-12-24:** a `ygg` with no terminal works while the secret tool is unlocked, and fails plainly when it must ask.
  This holds for an approval from the dashboard, which starts a gateway too.
- **Decided 2026-12-24:** a helper that holds the token, and a cap on spending at the gateway, come later.
  The budget that `ygg` keeps today stays.
- **Decided 2026-12-24:** the protocol of the tracker does not change here.
  Its token never enters a sandbox.

The answers to this proposal's questions, all accepted by the founder:

- **Decided 2026-12-25:** `ygg` keeps its copy of the token for its life, also once the gateway holds it.
  Was q2. Otherwise a gateway that ended could not be started again without asking the secret tool a second time, and an unattended run would stop. `ygg` has kept it since step 1, so this opens nothing new. It does not depend on the mark.
- **Decided 2026-12-25:** a role whose alias was not recorded for the pinned version is refused at the start, and `ygg` names the aliases it knows. A full model name is allowed only when it is on the recorded list.
  Was q3. The accepted text allowed every full name if the recording showed that one is sent unchanged. The recording's dry run showed that some are and some are not, so its other half applies: only recorded names. The recording covers `sonnet` and `opus`, which the shipped configs and scripts use. A role with no model cannot exist: the schema of the config requires one.
- **Decided 2026-12-25:** the gateway closes all five ways out through the provider that What changes lists.
  Was q4. The adapter gives a session none of the provider's tools and sends pictures as `base64`, so only an agent that goes around its program should notice.
- **Decided 2026-12-25:** research on the internet happens outside the factory. Specs, references and anything else that a run needs are given to it as formal inputs.
  The founder's rule, added to the answer to q4. A session that turns out to want one of the five ways out is first a missing input, and only then a question for the founder.
- **Decided 2026-12-25:** a refusal by the gateway stops the run when it was the last answer that the session got and the session then failed. The run stops as a fault of the factory, names what was refused and spends no loop attempt.
  Was q6. To count it as the agent's failure would spend attempts on a list that is too short. An agent could end on a refusal on purpose. That gives it one more try, and only when a person resumes the run.
- **Decided 2026-12-25:** the wider recording may use the founder's subscription, now and at each move of the pin.
  Was q7. It takes one real small task with tools, one long session, and one short session for each alias in use and for one full model name.
- **Decided 2026-12-25:** a 401 that a second request confirms stops the run with every live session, and the message says which credential was rejected and how to replace it. A 403, or a 401 that is not confirmed, ends only the session that got it if that session fails. The sessions beside it go on, and then the run stops for a person. Neither spends a loop attempt.
  Was q9. One 401 alone is no proof, because a session can write a request that is rejected with a good token. Which request confirms it changed with the amendment (below). A 403 depends on the request or on what the account may use, so its message never says to replace the token.
- **Decided 2026-12-25:** if the mark on `ygg` has to wait, this step still lands, `ygg` still keeps the token, and the mark becomes a change of its own.
  Was q10. It is now a change of its own, since it guards against programs on the host and not against an agent. This step takes the token from the agents, and that does not need the mark. Without it, another program of the operator's own user can read the token in the memory of `ygg`, as it can today. Such a program can also enter the gateway's container, which the design accepts.

What this amendment changes in the accepted answers, for the founder to decide:

- **Decided by the founder, by approving the pull request of this amendment:** only the gateway's own request confirms a 401. A 401 to another session no longer does.
  This changes the answer to q9. The accepted text also counted a 401 to another session, even when the gateway's own request had been answered well. But a session can write a request that is rejected with a good token, so two sessions could end every live one. The cost: when the gateway's own request gets no answer, a rejected token ends each session by itself, and the message does not name the token.
- **Decided by the founder, by approving the pull request of this amendment:** a 429 is judged by the header `anthropic-ratelimit-unified-status`, which the gateway reports, whatever the program's words are. A value that does not begin with `allowed` pauses at once. Any other 429 is tried again, and pauses when the tries are used up. So exit code 4 means that the provider takes no more requests for now, and no longer that a quota is used up.
  This changes the answer to q8, which named this header for the case that the words differ, and only the value `rejected` as a pause. The words do differ: of six answers for a used-up quota, only the weekly one was read rightly. The value for a used-up quota was never seen from the provider. With this rule nothing depends on it. The cost: a short limit can pause a run, and a person resumes it.
- **Decided by the founder, by approving the pull request of this amendment:** the gateway passes a second path, `POST /v1/messages/count_tokens`, with lists of its own.
  This reopens the accepted answer "one path".
  The accepted text had one path, because a session should reach only what it needs. The pinned program needs this one to read a large file by its own rules. If it were refused, a session would go on, but each such read would be a refusal and a warning. It opens little: the provider makes no text for it, the five ways out stay closed on it, and what a session writes to it could also be sent on the first path. The provider's documentation calls it free, with a limit of its own. The cost is one more path to keep on the lists, and that an agent may count tokens as often as that limit allows.

What the design proposes for this step is taken as it is, except where these decisions differ:

- `ygg` keeps its copy of the token, and the mark on `ygg` is a change of its own.
- The placeholder is in another variable.
- The gateway starts earlier, and its network ends with its `ygg`.
- The check of the body is wider: the design looks for other ways to name a model for OpenRouter only, and they exist here too.

The author's calls, which the founder may overrule:

- **Decided 2026-12-25:** the placeholder is in `CLAUDE_CODE_OAUTH_TOKEN`.
  Was q1. The design names `ANTHROPIC_AUTH_TOKEN`. The proofs used `CLAUDE_CODE_OAUTH_TOKEN`, and with it the program behaved as it does for a subscription. Only that is proven.
- **Decided 2026-12-25:** a live run is known by its lock file, which names the process that holds it and when that process started. A reader compares this with the kernel's list of locks, and one that cannot tell never says "ended".
  Was q5. It needs nothing that the mark hides. The code is guarded, so a person approves the change.
- **Decided 2026-12-25:** this change is step 2 alone, with only the documents it makes wrong.
  The design gives each step its own proposal, and OpenRouter needs its own spike.
- **Decided 2026-12-25:** the gateway starts before the first sandbox that can hold a session, and not at the first session.
  The firewall must find the gateway's name when it starts, and a sandbox starts before its session.
- **Decided 2026-12-25:** the gateway's network lives as long as its `ygg`, and not as long as the run.
  The design keeps the network for a sandbox that a resume takes up again. The code never does that: a resume starts new sandboxes.
- **Decided 2026-12-25:** the gateway allows what is on a list, and does not refuse what is on one.
  A new field of the provider's API could name a model or raise a price, and only a list of what is allowed refuses it.
- **Decided 2026-12-25:** the gateway's own report decides whether a failure is the factory's.
  The agent's text can say anything, and the program's words change with its version.
- **Decided 2026-12-25:** `ygg` looks up the provider's address, and the gateway asks no name server.
  This avoids the fault of the proof, and the gateway needs no other host.

## Open questions

None. The ten questions (q1 to q10) were settled on 2026-12-25; see Decisions.

## Notes

**Amended on 2026-12-25, after the two proofs.** The changes: a second path; the recording in two parts, and `thinking` contents on the list; full model names only from the list; the two rows on a 429, which both end in a pause; the 401, which only the gateway's own request confirms, by counting tokens; the mark on `ygg`, which leaves for a change of its own; the lists in a folder with the program; and the order of the work. The [delta](delta.md) and the [tasks](tasks.md) follow this text.

Built outside the factory, by agent sessions with pull requests a person approves, test first, as the roadmap says for this initiative. The order:

1. The recording as a script of the repository, and its part with the stand-in, which completes the lists.
2. Beside it: every reader of a live run reads the new signal and answers "cannot tell" safely, in Odin, in `ygg-clean.sh` and in `ygg-regroup.sh`. This helps today's runs too.
3. Gungnir's fields, then Gleipnir's gateway, image and network check. From here a person can run the pinned program through the real gateway by hand.
4. Odin's part of the gateway, with no session on it yet. Then the switch: the adapter and Odin, in one pull request each, with no other in Gleipnir between them.
5. A proof on a real engine with a made-up token, on a build of the merged leaves beside the installed `ygg`. When it has passed, the umbrella's pointers move.
6. One real run with the subscription, on that build. When it has passed, the company's pin of yggdrasil moves, to an umbrella with the same gateway and adapter as that build.

**What the proofs showed.** The first two used Claude Code 2.1.284 in the sandbox's image.

1. **The wider recording,** with the subscription, as the founder allowed: eleven sessions and 32 requests, each answered 200. They covered a task with every tool and `ygg-submit`, a read-only reviewer, pictures, a compaction, both aliases, one full name and an attempt at a subagent, for which the program offered no tool. No other model was asked for, and none of the five ways out was seen.
   - One request went out without the `oauth-` value of `anthropic-beta`, and was answered 200. So a missing value is not known to cause a 401, as this text had supposed. One request proves little. The gateway still adds the value, because that costs nothing and the program always sends it. A 401 still needs a second request, because a wrong stop ends every live session.
   - Requests of different sessions were open at the same moment and all were answered 200, such as those of the reviewer and the task. The two sessions that were made for this ran beside each other, but none of their requests overlapped.
2. **The stand-in provider,** at no cost: 31 sessions with made-up answers.
   - The program tries again up to ten times, for about three minutes, after a 429, a 529, a broken stream or a gateway that is gone. A gateway that was gone for five seconds cost the session nothing.
   - A 401 is tried once more, after half a second. A 403 is not tried again.
   - It never changed its model, near the quota or after a used-up one. So no other model goes on the list.

3. **A made-up token at the provider,** on 2026-12-25, with `curl` and a made-up bearer value: one request each, to `claude-sonnet-5`, with one short message.

   | Request | `anthropic-beta` | Answer |
   | --- | --- | --- |
   | `POST /v1/messages/count_tokens` | `oauth-2025-04-20,token-counting-2024-11-01` | 401 `authentication_error` |
   | `POST /v1/messages/count_tokens` | none | 401 `authentication_error` |
   | `POST /v1/messages`, `max_tokens` 1 | `oauth-2025-04-20` | 401 `authentication_error` |

   So a request that counts tokens can show a rejected token. The gateway's own form of it was not tried. A token that was valid once and has expired or was revoked was not tried.

**What none of them showed, and where it is checked:**

| Not shown | Where it is checked |
| --- | --- |
| two requests open at once through the real gateway | with the stand-in, which holds both open (T006, T017) |
| the contents that no answer of a proof caused, such as a PDF | with the stand-in, before the lists are written (T022): shown below |
| the program's behaviour after a 400, 408, 413 or 503 of the gateway | with the stand-in (T022): shown below |
| `cache_control` on a tool's result, a picture or a `thinking` content, and the fields of a long session | with the stand-in: 40 turns, and two compactions (T022): shown below |
| cached tokens, compared with a session without a gateway | the real run is compared with the ledger of an earlier one (T018) |
| the header's value for a used-up quota | nowhere: no rule depends on it, and the gateway log shows it when it comes |
| the answer to a token that has expired or was revoked | nowhere: with a 401 the first row fits, and with a 403 the run stops as that row says, with the provider's error type |

No further recording with the subscription is needed before the build.

**What the free part added,** on 2026-12-25, with Claude Code 2.1.284 and the stand-in: 34 sessions, 23 of them new. None of them sent anything that needs one of the five ways out, or asked for another model. The lists grew from 147 entries to 159: ten fields and types, and two full names. Each of the twelve has the origin `stand-in`.

| Session | What no other session showed | What else was seen |
| --- | --- | --- |
| an answer with `thinking` | nothing: `thinking` was on the lists | the content is sent back with its signature |
| an answer with `redacted_thinking` | the content `redacted_thinking`, with `type` and `data` | |
| two tool calls in one answer | nothing | |
| an answer with an empty text | nothing | the program does not send the empty text back; after a last answer that held only an empty text it asked once more |
| a read of a PDF | the content `document` in a tool's result, with `type` and `source`; in the source, the type `base64` with `type`, `media_type` and `data` | |
| a read of one page of a PDF | nothing | not shown: the tool failed. The sandbox's image has no `pdftoppm` |
| a read of a notebook with a picture | nothing | its text and its picture come as `text` and `image` in the tool's result |
| a read of a picture | nothing | `image` in the tool's result |
| three tools that fail | nothing | `is_error`, which was on the lists |
| a broken stream | nothing | with two retries allowed, it sent the request three times as a stream, then once not streamed |
| 44 calls of tools in 45 turns, with `thinking` | nothing | |
| two compactions | nothing | |
| every tool, for `opus` and for `claude-sonnet-5` | nothing | |
| a read of a file that is too large, for each of the three models | nothing | one request to `count_tokens` each, of the form that was known |
| `claude-opus-5-5` | the full name | it is sent unchanged |
| `claude-sonnet-5-5` | the full name | it is sent unchanged |

What the program does after a refusal of the gateway, which came once, on the second request of its session:

| Status | Error type in the answer | What the program does |
| --- | --- | --- |
| 400 | `invalid_request_error` | it does not try again; the session ends with an error, exit 1 |
| 408 | `timeout_error` | it tries again within about a second, and the session goes on |
| 413 | `request_too_large` | it does not try again; the session ends with an error, exit 1. It is the same when a picture is in the request |
| 503 | `api_error` | it tries again within about a second, and the session goes on |

A 408 or a 503 that stays was not tried, and neither was another error type or text.

Where `cache_control` was seen, in every session of the free part:

- on a `text` of `system`;
- on a `text` in a message;
- on a `tool_use` in a message, only in the request for the summary of a compaction, and without `ttl`.

It was not seen on `thinking`, `redacted_thinking`, `tool_result`, `image` or `document`, on a content inside a tool's result, or on a tool. Each of these was in a request. The second compaction came straight after a read of a text and a picture together, and the mark was on the `tool_use` there too.

Not tried, because the program could not be made to send it: the pages of a PDF as pictures, for which one page was asked with the field `pages`. A `document` that the program puts in a message outside a tool's result was not seen, and nothing was tried for it.

**The first real run,** on 2026-12-27, by a person with a Claude subscription (T018), on a build of the umbrella `918a0ab`: Odin `65dbe5e` and Gleipnir `fb4e209`. It repeated the run of backlog item B-557 of 2026-12-23, from the same commits of the project and with the same brief and the same names of the graph and the models. The graph, its steps and the realm were those of the build, so they are newer than in the earlier run. It ended done, with one leaf changed and three reviewers.

| | Before the gateway | Through the gateway |
| --- | --- | --- |
| Share of the input read from the cache | 85.0 % | 85.2 % |
| Turns | 74 | 93 |
| Sessions | 11 | 13 |
| Time in work | about 10.5 minutes | about 10 minutes |

- `gateway.jsonl` has no refusal.
- The person's shell searched the run's folder and the output of the start for the token: 0 files, with a control that found it. What the later commands of the run printed was not saved, so it was not searched.
- The new run made its proposal three times and the earlier one twice, since the person's answer was sent twice. A fourth session of it, which the stop below ended, is among the 13. That is part of the difference in turns.
- The person stopped `ygg` by accident during a session. `ygg run resume` took the run up again, through a new gateway.
- Not shown: how the gateway does with a used-up quota or a token that has expired, as the table "What none of them showed" says.
