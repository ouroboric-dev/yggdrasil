---
title: "Claude Code reaches its provider through a gateway proposal"
status: accepted
date: 2026-12-25
related: ["../../../1-product/design/2026-12-24-credential-gateway-design.md", "../../../1-product/roadmap.md", "../../../5-research/2026-12-23-operator-journey-audit.md", "../2026-12-24-credential-source/proposal.md", "../../specs/2026-10-11-yggdrasil-v0-spec.md"]
---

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

- **One path:** `POST /v1/messages`, with the query that the recording saw. `HEAD /api/hello` is refused quietly, since a session does not need it.
- **Only what is on a list of what is allowed.** The gateway reads the whole body first, as the model gate does: one JSON object, no key twice, no encoding, no upgrade. Then it checks each place in the table. It compares names exactly, letter case included. An unknown entry is refused, and the refusal names it.
- **It never looks inside free data:** the text of a message, the input of a tool call, the schema of a session's own tool.
- The gateway drops every credential header that the session sent, and puts in the token. It always sends the `oauth-` value of `anthropic-beta` that the recording shows, also when the session left it out. It drops any other header that is not on the list. It passes the checked body byte for byte, and streams the answer as it comes, with the provider's status and headers.

| Place in the request | What is allowed |
| --- | --- |
| `model` | a full name that the role's model may become in the pinned version, or a helper model that the recording found |
| any other place that names a model, such as `fallbacks[].model` or a tool's `model` | nothing, unless the recording shows that the program needs that place; then the same names as for `model` |
| top-level fields | those the recording shows. The first one shows `model`, `messages`, `system`, `tools`, `metadata`, `max_tokens`, `stream`, `thinking`, `output_config` and `context_management`. So `fallbacks` is refused, and so are `speed` and `service_tier`, which can change the price |
| fields inside `thinking`, `output_config`, `context_management` and `metadata` | those the recording shows |
| fields of each entry of `messages`, `system` and `tools`, and of each content, at every depth outside free data | those the recording shows, by name |
| types of tools | the session's own tools, and no tool that the provider runs |
| types of content, at every depth, also inside a tool's result | those the recording shows |
| types of a content's `source` | `base64`, which the adapter uses for pictures, and others only if the recording shows them, but never `url` or `file` |
| values of `anthropic-beta` | those the recording shows, since such a value can switch on a feature or a price |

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

- **The lists belong to one version of Claude Code.** They are written from the wider recording, in a file of Gleipnir that names the version. `guardrails.yaml` gains that file, since an entry added to it opens something.
- **A role whose model is not on the lists is refused at the start.** For an alias, `ygg` names the aliases it knows. A full model name is allowed if the recording shows that the program sends such a name unchanged; if not, only recorded names are.
- **What that costs:** each time the pin moves, the recording runs again, with the subscription, and a person approves the new lists. A test fails until then. A rare field that no recording saw stops a run, and only a new build of `ygg` with a longer list lets it pass.
- **Any other path, method, field or model is refused loudly.** The session gets 403 with a message that names what was refused. `ygg` prints the same line in the terminal and writes it in the run's folder: `ygg-gateway refused GET /v1/x, which is not on the list for Claude Code 2.1.284`. A name that came from the session is cut to a fixed length, and its control characters are made visible. If the session still succeeds, the run ends with a warning.

When a session fails:

**A fault of the factory costs no loop attempt.** `ygg` finds such a fault by what the gateway reported, and never by the agent's text. What counts is the **last** answer that the session got: an earlier refusal or error that the session got past changes nothing. The first row that fits decides.

| What happened | What the run does | Loop attempt |
| --- | --- | --- |
| the provider answered 401, and a second request was rejected with 401 too: a small one of the gateway's own, or one of another session | stops, with every live session. The message names the credential and how to replace it | not spent |
| the provider's last answer to the session was 403, or a 401 that the second request did not confirm, and the session failed | ends this session only. The sessions beside it go on to their end, and then the run stops for a person, with the provider's error type | not spent |
| the last answer was the provider's, and the status and text of the session's last event say that a quota is used up | pauses, as today | not spent |
| the last answer was the gateway's own refusal (its 400, 401, 403, 408, 413 or 503), and the session failed | stops as a fault of the factory, and names what was refused | not spent |
| the gateway ended, or its connection to the provider broke, while a request of the session was open, and the session then failed | tries the session again after a wait, as today for a network failure. When its tries are used up, the run stops | not spent |
| the gateway cannot be started again | stops as a fault of the factory | not spent |
| nothing of these | as today: the status and the text of the session's last event decide (`failure.Classify`) | as today |

- The message of the first row reads: `credentials.claude: the provider rejected the token (401), twice. Replace it where the command op gets it, then run: ygg run resume <run-id>`. With the environment as the source it names the variable instead. The message for a 403 never says to replace the token.
- The gateway's own request is the smallest one that the provider takes. The gateway sends at most one in a minute, so a session cannot spend much by causing them.
- A session that sent no request ends as today: a program that crashes at its start is tried again. There is one exception. If a request with an unknown placeholder arrived while that session ran, the run stops as a fault of the factory, because the gateway may not have learned the placeholder. Such a request decides nothing else, and is counted for the run.
- A session that reached its cap on turns, tokens or time ends as today, whatever was refused.
- Each stop leaves the run resumable, with the same attempt number.

The network and the sandbox:

- Gungnir: the sandbox's specification gains the gateway: a network, a name and a port, as it has for the model server.
- Gleipnir: the run's gateway network is internal, and named and labelled by the run. The sandbox's firewall joins it and opens the gateway's one port. The work container does not join it. The check before the start allows exactly this network beside the model server's, and refuses it when it is not internal. The firewall's script does not change. A service or a model server with the gateway's name is refused, because the firewall opens a name's ports on all its addresses.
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
- **After three restarts within ten minutes, `ygg` gives up.** The same holds for a first start that fails three times. It ends the live sessions and stops the run: `the gateway ended 4 times in 10 minutes (last: <reason>). This is a fault of the factory, and no attempt was spent. Run: ygg doctor. Then: ygg run resume <run-id>`. It also gives up at the tenth restart in its whole life, with the same message and that count, so that a slow series ends too.
- **Requests at once have a limit for each session, and a body has a limit on its size.** The gateway's memory is sized for these limits with the most sessions that a run may have at once. A request that would go past a limit is refused with 503 before its body is read, so no session can take the memory or the places of another.
- A run with no Claude Code role starts no gateway, and its sandbox files stay byte for byte as they are.

The host, the checks and the documents:

- **`ygg` still learns of a used-up quota as it does today:** from the status and the text in the session's last event (`failure.Classify`). The gateway passes the provider's status, headers and body unchanged, and its report does not decide this. There is one limit: when the last answer was the gateway's own refusal, the words do not count, because a refused path may hold a word such as `quota`. A 429 alone is not a used-up quota: the program waits and tries again, and if it gives up, `ygg` tries the session again, as today. The stand-in proof (see Notes) checks that the words stay the same behind a placeholder, and Decisions says what holds if they do not.
- Odin: the run's folder gains a gateway log. For each session it holds the count of requests by path, model and status, and the refusals. It holds no header value, no body and no query. The number of lines for each session has a limit. The ledger gains nothing.
- Odin: `ygg` marks itself so that no other process of the user can read its memory or its first environment, and leaves no core file. This is the last part of the change, and it has a condition: every reader of a live run must be ready for it (next table). If one is not, or the new signal is not sound, the mark becomes a change of its own, and the rest of this step lands without it.
- Odin: `ygg doctor` checks that the gateway's image is there, says which credentials still enter a session, and names a gateway or a network that a dead `ygg` left. `ygg run clean` removes it. A gateway has a label of its own, as a grader has. Today's cleaning finds a container by the run's label and refuses one with no compose project.

The mark hides `/proc/<pid>/fd`. On some file systems, such as btrfs, that folder is what tells whether a run is live. The new signal is the lock file: it names the process that holds it and when that process started, and a reader compares this with the kernel's list of locks. A reader that cannot tell says so, and never says "ended". What each reader does today when it cannot read it:

| Reader | Today | Before the mark lands |
| --- | --- | --- |
| `lock.HeldOrUnknown`, used by `ygg run clean`, `ygg run rm` for the run it removes, and the run pages | says that it cannot tell | reads the new signal, and otherwise says the same |
| `lock.Held`, by `run.Locked` and `bumpRunning` | says "not held", so a live run looks ended | goes; its callers get the answer "cannot tell" |
| the search for leftovers, by `run.Locked`. `ygg run rm` stops what it lists, for every run of the project | could stop the sandboxes of a live run | "cannot tell" counts as live: nothing is stopped |
| `ygg doctor`, `ygg view status` and `ygg run retry`, by `run.Locked` | call a live run interrupted, or go on until the lock refuses them | say that they cannot tell |
| the dashboard, before it answers a gate (`graphserve/write.go`), by `run.Locked` | goes on until the lock refuses it: the run is safe | says that it cannot tell, and does not start the answer |
| `ygg-clean.sh`, by its own reading of the locks and of `/proc` | takes the run for ended | reads the new signal, and refuses when it cannot tell |
| `ygg-regroup.sh`, by `/proc/<pid>/cwd` | skips a process it cannot read, so it could move a leaf under a live `ygg` | refuses while a `ygg` runs whose folder it cannot read |

- Documents that this step makes wrong: §6.2 and §6.3 of the v0 spec, the host table of the agent adapters spec, the network section of the local models spec, the architecture pages of Gungnir, Gleipnir and Odin, and the operations page. The requirements page and the audit brief, which the design also lists, wait for step 3: only then is the promise whole.

## What does not change

- **Later work, step 3: OpenRouter.** Until then a session of OpenCode or pi on an OpenRouter model works as today: it holds the real `OPENROUTER_API_KEY`, and its agent can print it. In a run with such a role, `openrouter.ai` also stays open to every sandbox that can hold a session, Claude Code's included. So the roadmap's promise for order 2, "no session holds a real credential", is kept only for Claude Code until step 3. `ygg doctor` and the documents say so. Step 3 needs a spike of its own: whether OpenCode and pi take another address for their built-in OpenRouter provider.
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
- engine/odin
- the yggdrasil umbrella (scripts, documents)
- the company umbrella (`ygg-clean.sh`, `ygg-regroup.sh`)

## Success criteria

Tests with a made-up token and a stand-in provider cost nothing. The real runs use the subscription.

- **A session that looks for the token finds none.** A scripted session on a real engine prints its environment, searches the files it can read and lists the processes. The made-up token, which a command gave, is not in its output. The test joins the suite of escape attempts.
- **No place shows the token.** While that run goes, and again after it, a search for the made-up token prints no match in: the run's folder with its transcripts, ledger and logs, the output of `ygg`, `podman inspect` and `podman logs` of each container, and the environment and command line of each process of the user. The processes of the containers are searched from inside. A process that cannot be read is listed as unread, and never counts as a pass. The search runs again after a refused token, a provider that answers 401, an unreachable provider and a killed `ygg`. The same search does find a value that the test planted, so it is shown to work.
- `podman exec` in the work container cannot connect to `api.anthropic.com` on port 443, by name or by address. It connects to the gateway's port and to no other port of the gateway.
- From a container on the engine's default network, the gateway's port is closed at both of its addresses. In the sandbox, a request with no placeholder, a wrong one or an ended one prints 401, and the stand-in provider counted no request.
- Each of these prints 403, the gateway log names what was refused, and the stand-in provider counted no request: another `model`, `fallbacks` with another model, a tool with a `model`, `speed`, a field that nobody knows at the top level, in a message, in a content and in a tool, a known field with another letter case, a value of `anthropic-beta` that is not on the list, and `GET /v1/models`.
- The same holds for each of the five ways out: a web tool of the provider's, a code tool of the provider's and the field `container`, the field `mcp_servers`, and a content with `source.type` `url` or `file`, in a message and inside a tool's result.
- A tool's input that holds the words `model` and `url` as data passes.
- A session that fails after a refusal stops the run with a message that names the path. After `ygg run resume`, the ledger's next `loop_attempt` has the same attempt number as before. The same holds for a path that contains `quota`: `ygg run` does not exit with 4.
- When the stand-in provider answers 401 to every request, `ygg run` stops after the second one and prints `credentials.claude` and how to replace it. With a good token, a resume goes on at the same attempt number.
- When it answers 401 or 403 to one session only, the session beside it completes. The run then stops with the provider's error type, and its message does not say to replace the token.
- A request that leaves out the `oauth-` value reaches the stand-in provider with it.
- A session that is refused `GET /v1/models` at its start, goes on, and later fails for a reason of its own, ends as today: an attempt is spent. A program that crashes before its first request is tried again, as today.
- After a kill of the gateway in the middle of a stream, the terminal shows one restart, the session runs again, and the attempt number is the same.
- With an image whose gateway ends at once, `ygg run` stops after three restarts with the message above, and exits. With one that ends every four minutes, it stops at the tenth restart. After the image is put right, a resume completes the run.
- With every session at its limits of requests and of body size, the gateway stays up, one request more gets 503, and the other sessions go on.
- An empty token, and one of a few characters, are refused with a message that names `credentials.claude` and no value. The stand-in provider counted no request.
- When the stand-in provider answers that the quota is used up, `ygg run` exits with 4 and `ygg view status` says paused. When it answers 429 or 529 for a while, the session goes on.
- After `kill -9` of `ygg` in the middle of a session, `podman ps` shows no gateway within ten seconds, and `ygg run resume` completes the run.
- After `kill -STOP` of `ygg`, the gateway is gone within ten seconds. After `kill -CONT`, `ygg` starts it again and the run completes.
- `ygg doctor` names a gateway and a network that a killed `ygg` left, and `ygg run clean` removes both. Neither touches those of a live run.
- `ygg run` refuses, before the first session: a realm whose hosts name `api.anthropic.com`, a gateway network that is not internal, a service with the gateway's name, and a role whose alias was not recorded.
- **The mark,** in this change or in its own if it has to wait: while a marked `ygg` runs, `cat /proc/<pid>/environ` as the same user prints "Permission denied". On btrfs, `ygg doctor`, `ygg run clean`, `ygg run rm` of another run of the project, and `ygg-clean.sh` all leave the live run's sandboxes and gateway up. With the new signal taken away too, each says that it cannot tell.
- Two runs at once, one of them with reviewers side by side, both complete. Neither run's placeholder is accepted by the other's gateway.
- On a real run with the subscription, a whole task with tools completes through the gateway, and the gateway log shows no refusal but `HEAD /api/hello`.
- For a run with no Claude Code role, the sandbox files equal the recorded ones (`sandbox/testdata`).

## Risks

- **The evidence is one short session.** It had one model, and no MCP server, picture, long context, retry or parallel session. The factory's sessions have all of these: each session that returns a contract uses the `ygg-submit` MCP server. A path or a model that nobody recorded would fail real sessions. So the wider recording comes before the lists are written (see Notes), and a refusal names what it refused.
- **A new version of Claude Code may use another path, model or variable.** A move of the pin needs the recording again, and until then the pin cannot move.
- **Claude Code may behave otherwise behind another address.** It may cache or retry differently, or word a used-up quota in another way. The wider recording compares the cached tokens with those of a session without a gateway. The words of a used-up quota were not seen behind a placeholder.
- **There is no way around the gateway.** If it fails, no Claude Code session runs. The switch lands in one pull request of Odin, so that the build before it is the way back.
- **Uncommitted work is lost more often.** A resume, and each new try of a session, puts the leaf back to its last checkpoint. In a run with a sandbox the uncommitted changes are not saved, because no scan for secrets has seen them. The run leaves a note that says so. This is so today. But this change adds ways to get there: a refused field, a rejected token, a gateway that died or fell silent. A rejected token also ends the sessions beside the one that met it. The change cannot save the work cheaply: that needs the scan and a commit at a place where the loop makes none. It does two small things. The message of each stop says that the leaf still holds the work until the resume, so a person can copy it first. And a restart is fast, so that a session whose program tries its request again goes on and loses nothing.
- **A project that works today should not break,** as the roadmap says of this order. Three cases need care. The operator must run `ygg sandbox build` once, and `ygg` says so before it asks for the token. A realm that names the provider's host is refused. A role with an alias that was not recorded is refused at the start.
- **Guarded code.** The change touches Gleipnir's `sandbox/**`, Gungnir's `sandbox*.go` and Odin's `internal/lock/**`, and Gleipnir's `guardrails.yaml` gains an entry. A person approves each. The check on external networks is widened for one more network, and must refuse all others as before.
- **What an agent can still do.** With its shell, a session can send its own requests to the gateway while it lives. They spend the subscription, on the role's model and at its normal price, and the session's token cap does not see them. The same is true today, with every model and every feature. The gateway log now shows the count. A session can also cause a refusal on purpose as its last act, which stops the run for a person. It gains one more try without a spent attempt, and only when a person resumes the run.
- **Ways out through the provider.** The five that are known are closed (see What changes). A role that used one without anyone knowing would now stop, and needs its material as a formal input. One way stays open: what a session writes to its model reaches the provider.
- **A placeholder is not tied to its sandbox.** Another sandbox of the same run that learned a live one could use it. No way for it to learn one is known: processes are killed after each command, reviewers only read, and the placeholder ends with its session. This is accepted.
- **The provider's headers reach the session,** with an identifier of the account's organisation, as today. This is accepted.
- **An older `ygg` on the same host.** It cannot read the new signal. On a file system such as btrfs, it takes a marked live run of the same project for ended: its `ygg doctor` calls the run interrupted, and its `ygg run rm` could stop that run's sandboxes. Its `ygg run clean` refuses, and its `ygg run resume` is still refused by the lock. The new build cannot prevent this, so the release note says to replace every `ygg` and the two scripts at once.
- **The firewall works by address.** An allowed host that shares an address with the provider would open the provider. The session would have no token to use there.
- **The operator's own user can still reach the token,** in the gateway's container and, for a moment, in the memory of the `podman` client that carries the pipe. The design accepts this for the first build.
- **A busy or stopped host.** If `ygg` is paused, or the machine is too busy to send the beat, the gateway ends and open requests are cut. It is then started again. The proof ended after five seconds of silence. The limit must be tried under load.
- **Many large requests at once.** The gateway holds each body in memory while it checks it. If the memory were too small for the limits, one session could end the gateway for all. So a test sends the most that the limits allow, from every session at once.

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
- **Decided 2026-12-25:** a role whose alias was not recorded for the pinned version is refused at the start, and `ygg` names the aliases it knows. A full model name is allowed if the recording shows that the program sends it as it was given; if not, only recorded names are.
  Was q3. The wider recording covers `sonnet` and `opus`, which the shipped configs and scripts use. A role with no model cannot exist: the schema of the config requires one.
- **Decided 2026-12-25:** the gateway closes all five ways out through the provider that What changes lists.
  Was q4. The adapter gives a session none of the provider's tools and sends pictures as `base64`, so only an agent that goes around its program should notice.
- **Decided 2026-12-25:** research on the internet happens outside the factory. Specs, references and anything else that a run needs are given to it as formal inputs.
  The founder's rule, added to the answer to q4. A session that turns out to want one of the five ways out is first a missing input, and only then a question for the founder.
- **Decided 2026-12-25:** a refusal by the gateway stops the run when it was the last answer that the session got and the session then failed. The run stops as a fault of the factory, names what was refused and spends no loop attempt.
  Was q6. To count it as the agent's failure would spend attempts on a list that is too short. An agent could end on a refusal on purpose. That gives it one more try, and only when a person resumes the run.
- **Decided 2026-12-25:** the wider recording may use the founder's subscription, now and at each move of the pin.
  Was q7. It takes one real small task with tools, one long session, and one short session for each alias in use and for one full model name.
- **Decided 2026-12-25:** a 401 that a second request confirms stops the run with every live session, and the message says which credential was rejected and how to replace it. A 403, or a 401 that is not confirmed, ends only the session that got it if that session fails. The sessions beside it go on, and then the run stops for a person. Neither spends a loop attempt.
  Was q9. One 401 alone is no proof, because a session can write a request that is rejected with a good token. A 403 depends on the request or on what the account may use, so its message never says to replace the token.
- **Decided 2026-12-25:** if the mark on `ygg` has to wait, this step still lands, `ygg` still keeps the token, and the mark becomes a change of its own.
  Was q10. This step takes the token from the agents, and that does not need the mark. Without it, another program of the operator's own user can read the token in the memory of `ygg`, as it can today. Such a program can also enter the gateway's container, which the design accepts.

What the stand-in proof decides:

- **Decided 2026-12-25:** the proof shows whether the pinned program still says in the same words, behind a placeholder, that a quota is used up. If it does, `ygg` learns of it as today. If the words differ, `ygg` pauses on the provider's 429 and its `anthropic-ratelimit-unified-status` header, which the gateway reports.
  Was q8. The proof costs nothing and runs before the delta and the tasks are written.

What the design proposes for this step is taken as it is, except where these decisions differ:

- `ygg` keeps its copy of the token, and the mark on `ygg` may land later.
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

Built outside the factory, by agent sessions with pull requests a person approves, test first, as the roadmap says for this initiative. The order:

1. Gungnir, then Gleipnir's gateway, image and network check.
2. Every reader of a live run answers "cannot tell" safely, in Odin, in `ygg-clean.sh` and in `ygg-regroup.sh`, and all but the last read the new signal.
3. Odin starts the gateway, and the adapter switches to it.
4. The mark on `ygg`, once item 2 is in every build in use. It can wait, and nothing else depends on it.

Two proofs come before the delta and the tasks are written:

1. **The wider recording,** with the subscription, as the founder allowed. The proof's gateway, corrected as above, passes every path for requests that carry the placeholder, and records methods, paths, query names, the names of headers, the values of `anthropic-beta`, and from each body every place of the table above: models, field names at every depth outside free data, and the types of tools, contents and sources. It covers a real task with tools and the `ygg-submit` MCP server, a session with pictures, a read-only reviewer, two sessions at once, a session long enough to compact its context, each alias in use, and a role with a full model name. It also tries a subagent: the adapter gives a session no tool for one, and the recording shows whether that holds. It also sends one request without the `oauth-` value of `anthropic-beta`. That this gives a 401 with a good token is likely and **not proven**. It writes no body and no value of a credential.
2. **The stand-in provider,** at no cost. The pinned program meets made-up answers: 429 and 529 that clear, 429 that does not, a used-up quota, 401 and 403 from the provider, 403 from the gateway, answers whose `anthropic-ratelimit-unified-fallback-percentage` header is past its limit, a stream that breaks, and a gateway that is gone for a few seconds. It shows what the program retries, whether it changes its model near the quota, and the words and the status that reach `ygg`. If it changes its model, that model goes on the list or the change is switched off, and the founder is asked which.
