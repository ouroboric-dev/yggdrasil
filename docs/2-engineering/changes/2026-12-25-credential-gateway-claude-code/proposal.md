---
title: "Claude Code reaches its provider through a gateway proposal"
status: proposed
date: 2026-12-25
related: ["../../../1-product/design/2026-12-24-credential-gateway-design.md", "../../../1-product/roadmap.md", "../../../5-research/2026-12-23-operator-journey-audit.md", "../2026-12-24-credential-source/proposal.md", "../../specs/2026-10-11-yggdrasil-v0-spec.md"]
---

## Why

The accepted credential gateway design (2026-12-24) keeps the token that pays for the models out of every session. This proposal is its step 2: G2, the first part of order 2 of the operator journey initiative in the roadmap. After it, a Claude Code session holds a placeholder that is worth nothing elsewhere. A gateway outside the sandbox holds the token.

What is there today, read in the code on 2026-12-25:

- **The token is in the session.** The Claude Code adapter puts `CLAUDE_CODE_OAUTH_TOKEN` in the environment of the session's command (`claudecode/driver.go` in Gleipnir). It is also in the environment of the `podman exec` client on the host. The change [credential-source](../2026-12-24-credential-source/proposal.md) took it out of everything else that `ygg` starts, and left this one place for step 2.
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
- Gleipnir: `ygg` starts it in a plain container beside the sandboxes, with no mount, no published port, no capability, a read-only file system, a user that is not root, no core file and no engine log.
- **One pipe feeds it.** Standard input carries the token, the provider's addresses, the placeholders that begin and end, and a beat. Each line says what it is, so a beat can never be taken for the token. `ygg` refuses a token that is too short or holds a line break. The gateway refuses it too, and ends before it listens. In the proof, an empty credential made the first beat the credential.
- **It adds the token only to a request that carries the placeholder of a live session.** A request with no placeholder, a wrong one or one of a session that has ended gets 401, and nothing goes to the provider. In the proof, the first harness added the credential to every request that reached it.
- **It listens only on its address in the run's internal network,** never on the network that is its way out. The first harness listened on every address, so any container on the engine's default network could have spent the credential.
- **It asks no name server.** `ygg` looks up `api.anthropic.com` on the host, sends the addresses over the pipe and refreshes them. The gateway dials only those, on port 443, and checks the provider's certificate for that name before it sends anything. In the proof, the internal network's name server answered first and did not find the provider.
- The provider's name is fixed in the program. No flag, variable or line of the pipe changes it. A test build may set another at link time, as the model gate's test does for its time limit.

What passes:

- `POST /v1/messages`, with the query that the recording saw, for a model that the session's role may use. The gateway reads the whole body first, as the model gate does: one JSON object, one `model`, no encoding, no upgrade.
- The adapter declares, for the version it pins, the full names that an alias such as `sonnet` may become, and any helper model that the wider recording finds. A role that names a full model name may use that name.
- The gateway takes out every credential header that the session sent, and puts in the token. It passes the rest, and the checked body byte for byte. It streams the answer as it comes, with the provider's status and headers.
- `HEAD /api/hello` is refused quietly: the recording shows that a session does not need it.
- **Any other path, method or model is refused loudly.** The session gets 403 with a message that names the method and the path. `ygg` prints the same line in the terminal and writes it in the run's folder. If the session then fails, it fails as a fault of the sandbox and not of the agent: `ygg-gateway refused GET /v1/x, which is not on the list for Claude Code 2.1.284`. The run stops, spends no loop attempt, and can be resumed. If the session succeeds, the run ends with a warning.
- The text of a refusal avoids the words by which `ygg` knows a quota, so a refusal never pauses a run.

The network and the sandbox:

- Gungnir: the sandbox's specification gains the gateway: a network, a name and a port, as it has for the model server.
- Gleipnir: the run's gateway network is internal, and named and labelled by the run. The sandbox's firewall joins it and opens the gateway's one port. The work container does not join it. The check before the start allows exactly this network beside the model server's, and refuses it when it is not internal. The firewall's script does not change.
- Gleipnir: the Claude Code adapter names no host for the firewall any more. A sandbox whose realm names no host has none open.
- Odin: a list of hosts that names `api.anthropic.com` is refused before the run starts. No realm of the tree names it.
- Only the sandboxes that can hold a session get the gateway. Those of a snapshot, a release, a drawing or a dependency bump get none, as they get no provider today.

What a session holds:

- Odin: `ygg` makes a random placeholder for each session, tells the gateway which models it may use, and ends it with the session.
- Gleipnir: the adapter sets `ANTHROPIC_BASE_URL` to the gateway, and puts the placeholder where the token was. Only the adapter sets that variable. It stays on the refused list, so no task can pass one, and a run with no gateway gets no session.
- A Claude Code session never gets the real token, whatever its source. There is no switch to go around the gateway.

Its life:

- **One gateway for each `ygg` that works on a run.** It starts before the first sandbox that can hold a session, because the firewall must find it. It serves all sessions of that `ygg`, side by side, each with its own placeholder.
- **Several `ygg` at once** have a gateway and a network each. Two never share one run: the run's lock allows one.
- **A killed or hung `ygg`:** the pipe closes or falls silent, and the gateway ends by itself. A resume removes what is left, asks for the token as today, and starts a new gateway, network and sandboxes.
- **A gateway that ends while its `ygg` lives** is started again at the same address, so the firewall's rules stay right. It gets the live placeholders before it listens. A request in between fails as a network failure does, which is retried.
- A run with no Claude Code role starts no gateway, and its sandbox files stay byte for byte as they are.

The host, the checks and the documents:

- **`ygg` still learns of a used-up quota as it does today:** from the status and the text in the session's last event (`failure.Classify`). The gateway changes neither.
- Odin: the run's folder gains a gateway log. For each session it holds the count of requests by path, model and status, and the refusals. It holds no header, no body and no query. A path is cut to a fixed length and its control characters are made visible. The number of lines for each session has a limit. The ledger gains nothing.
- Odin: `ygg` marks itself so that no other process of the user can read its memory or its first environment, and leaves no core file. The mark hides `/proc/<pid>/fd`, by which `internal/lock` and `ygg-clean.sh` know a live run on some file systems. So both move to another signal first (q5).
- Odin: `ygg doctor` checks that the gateway's image is there, says which credentials still enter a session, and names a gateway or a network that a dead `ygg` left. `ygg run clean` removes it.
- Documents that this step makes wrong: §6.2 and §6.3 of the v0 spec, the host table of the agent adapters spec, the network section of the local models spec, the architecture pages of Gungnir, Gleipnir and Odin, and the operations page.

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
- the company umbrella (`ygg-clean.sh`)

## Success criteria

Tests with a made-up token and a stand-in provider cost nothing. The real runs use the subscription.

- **A session that looks for the token finds none.** A scripted session on a real engine prints its environment, searches the files it can read and lists the processes. The made-up token, which a command gave, is not in its output. The test joins the suite of escape attempts.
- **No place shows the token.** While that run goes, and again after it, a search for the made-up token prints no match in: the run's folder with its transcripts, ledger and logs, the output of `ygg`, `podman inspect` and `podman logs` of each container, and the environment and command line of each process of the user. The search runs again after a refused token, a provider that answers 401, an unreachable provider and a killed `ygg`. The same search does find a value that the test planted, so it is shown to work.
- `podman exec` in the work container cannot connect to `api.anthropic.com` on port 443, by name or by address. It connects to the gateway's port and to no other port of the gateway.
- From a container on the engine's default network, the gateway's port is closed. In the sandbox, a request with no placeholder, a wrong one or an ended one prints 401, and the stand-in provider counted no request.
- A request for another model, and one for `GET /v1/models`, print 403. The run's gateway log shows both, with the method and the path.
- A session that fails after a refusal stops the run with a message that names the path. The run's ledger holds no `loop_attempt` event for that session.
- An empty token, and one of a few characters, are refused with a message that names `credentials.claude` and no value. The stand-in provider counted no request.
- When the stand-in provider answers that the quota is used up, `ygg run` exits with 4 and `ygg view status` says paused. When it answers 429 or 529 for a while, the session goes on.
- After `kill -9` of `ygg` in the middle of a session, `podman ps` shows no gateway within ten seconds, and `ygg run resume` completes the run.
- Two runs at once, one of them with reviewers side by side, both complete. Neither run's placeholder is accepted by the other's gateway.
- On a real run with the subscription, a whole task with tools completes through the gateway, and the gateway log shows no refusal but `HEAD /api/hello`.
- For a run with no Claude Code role, the sandbox files equal the recorded ones (`sandbox/testdata`).

## Risks

- **The evidence is one short session.** It had one model, and no MCP server, picture, long context, retry or parallel session. The factory's sessions have all of these: each session that returns a contract uses the `ygg-submit` MCP server. A path or a model that nobody recorded would fail real sessions. So the wider recording is the first task, before the lists are written (see Notes), and a refusal names its path.
- **A new version of Claude Code may use another path, model or variable.** A move of the pin needs the recording again. The lists carry the version they were recorded with, and a test fails when the pin is another.
- **Claude Code may behave otherwise behind another address.** It may cache or retry differently, or word a used-up quota in another way. The wider recording compares the cached tokens with those of a session without a gateway. The words of a used-up quota were not seen behind a placeholder.
- **There is no way around the gateway.** If it fails, no Claude Code session runs. The switch lands last, in one pull request of Odin, so that the earlier build of `ygg` is the way back.
- **A project that works today should not break,** as the roadmap says of this order. Three cases need care. The operator must run `ygg sandbox build` once, and `ygg` says so before it asks for the token. A realm that names the provider's host is refused. A role with an alias that was not recorded is refused at the start (q3).
- **Guarded code.** The change touches Gleipnir's `sandbox/**`, Gungnir's `sandbox*.go` and Odin's `internal/lock/**`. A person approves each. The check on external networks is widened for one more network, and must refuse all others as before.
- **What an agent can still do.** With its shell, a session can send its own requests to the gateway while it lives. They spend the subscription, on the role's model only, and the session's token cap does not see them. The same is true today, with every model. The gateway log now shows the count. A session can also cause a refusal on purpose and then fail, which stops the run for a person. It gains nothing by it.
- **The provider's own tools.** The body of a request can ask the provider to search or fetch the web, which is a way out past the firewall. It is open today. See q4.
- **The firewall works by address.** An allowed host that shares an address with the provider would open the provider. The session would have no token to use there.
- **The operator's own user can still reach the token,** in the gateway's container and, for a moment, in the memory of the `podman` client that carries the pipe. The design accepts this for the first build.
- **A busy or stopped host.** If `ygg` is paused, or the machine is too busy to send the beat, the gateway ends and open requests are cut. It is then started again. The proof ended after five seconds of silence. The limit must be tried under load.
- **Many large requests at once.** The gateway holds each body in memory while it checks it. It needs a limit on requests at once, as the model gate has, and one that reviewers side by side do not reach.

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

What the design proposes for this step is taken as it is, except in the calls below and in q1 and q2.

The author's calls, which the founder may overrule:

- **Decided 2026-12-25:** this change is step 2 alone, with only the documents it makes wrong.
  The design gives each step its own proposal, and OpenRouter needs its own spike.
- **Decided 2026-12-25:** the gateway starts before the first sandbox that can hold a session, and not at the first session.
  The firewall must find the gateway's name when it starts, and a sandbox starts before its session.
- **Decided 2026-12-25:** the gateway's network lives as long as its `ygg`, and not as long as the run.
  The design keeps the network for a sandbox that a resume takes up again. The code never does that: a resume starts new sandboxes.
- **Decided 2026-12-25:** `ygg` looks up the provider's address, and the gateway asks no name server.
  This avoids the fault of the proof, and the gateway needs no other host.

## Open questions

- **q1:** Which variable holds the placeholder? The design names `ANTHROPIC_AUTH_TOKEN`. The proofs used `CLAUDE_CODE_OAUTH_TOKEN`, and with it the program behaved as it does for a subscription. Proposed: `CLAUDE_CODE_OAUTH_TOKEN`, since only that is proven.
  (Who can answer: the author; the founder may overrule)
- **q2:** Does `ygg` keep its copy of the token once the gateway holds it? The design lets go of it. But then a gateway that ended could not be started again without asking the secret tool a second time. Proposed: `ygg` keeps it for its life, in memory that other processes cannot read.
  (Who can answer: the founder)
- **q3:** What happens to a role whose alias was not recorded for the pinned version? Proposed: `ygg` refuses the run at the start, names the aliases it knows, and says that a full model name always works. The wider recording covers at least `sonnet` and `opus`, which the shipped configs and scripts use.
  (Who can answer: the founder)
- **q4:** Does the gateway refuse a request that asks for the provider's own tools, such as a web search, or for a remote MCP server? Proposed: yes, unless the wider recording shows that a session needs one. The adapter gives a session no such tool, so only an agent that goes around its program would ask.
  (Who can answer: the founder, since it closes something that is open today)
- **q5:** By what is a live run known, once `/proc/<pid>/fd` is hidden? Proposed: the lock file names the process that holds it, and a reader compares that with the kernel's list of locks. When it cannot tell, it says so, as today. If this turns out to loosen the lock's check in any case, the mark on `ygg` moves to a change of its own.
  (Who can answer: the author; a person approves the guarded change)
- **q6:** Does a refused path stop the run when the session fails after it? Proposed: yes, as written above. The other way is to count it as the agent's failure, which would spend loop attempts on a fault of the factory.
  (Who can answer: the founder)
- **q7:** May the wider recording use the founder's subscription, and for which roles? Proposed: one real small task with tools, one long session, and one short session for each alias in use.
  (Who can answer: the founder)
- **q8:** Does the pinned program still say in the same words that a quota is used up, behind a placeholder? Proposed: answer it with a stand-in provider before the tasks are written. If the words differ, the gateway tells `ygg` of the provider's 429 and its `anthropic-ratelimit-unified-status` header, and `ygg` pauses on that.
  (Who can answer: the second proof below)

## Notes

Built outside the factory, by agent sessions with pull requests a person approves, test first, as the roadmap says for this initiative. The order: Gungnir, Gleipnir, Odin with the live-run signal before the mark, and the switch of the adapter last.

Two proofs come before the delta and the tasks are written:

1. **The wider recording,** with the subscription. The proof's gateway, corrected as above, passes every path for requests that carry the placeholder, and records methods, paths, query names, models and the types of the tools in each body. It covers a real task with tools and the `ygg-submit` MCP server, a session with pictures, a read-only reviewer, two sessions at once, a session long enough to compact its context, and each alias in use. It also tries a subagent: the adapter gives a session no tool for one, and the recording shows whether that holds. It writes no body and no value of a credential.
2. **The stand-in provider,** at no cost. The pinned program meets made-up answers: 429 and 529 that clear, 429 that does not, a used-up quota, 401, 403 from the gateway, and a stream that breaks. It shows what the program retries, and the words and the status that reach `ygg`.
