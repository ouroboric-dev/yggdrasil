---
title: Credential gateway design doc
status: accepted
date: 2026-12-24
related: [../charter.md, 2026-12-23-layers-design.md, 2026-12-23-environment-and-process-design.md, ../../5-research/2026-12-23-operator-journey-audit.md]
style: direction
---

# Credential gateway design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Fable 5.2), from a conversation held 2026-12-24 |
| **Within** | Gleipnir holds the gateway, its image, the sandbox's network to it and what the agent adapters pass to a session; Gungnir holds the schema of a credential's source; Odin reads a credential from its source and hands it to the gateway |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation or in the audit. **Proposed** is the author's call, with
its reason.

This design carries out decision 6 of the
[operator journey audit](../../5-research/2026-12-23-operator-journey-audit.md): no agent can read a credential.
It needs none of the other designs of the audit, and can be built before them.

> **Changed by [model endpoints](2026-12-29-model-endpoints-design.md) (2026-12-29), from the switch to endpoints
> on.** That change takes the place of step 3 of §6: every session of a real agent reaches its model through a
> gateway, at OpenRouter and at a server of the operator's own too. The block `credentials` of §5.1 becomes
> `endpoints.<name>.credential`, with the same form of command. The rest of this design stands. Its requirements are
> in the [delta](../../2-engineering/changes/2026-12-29-model-endpoints/delta.md).

## 1. Summary

Today the token that pays for the models is inside every session, where the agent can print it. It reaches the
session from the environment of `ygg`, which the operator fills from a plain file.

This design keeps the token out of both places. A gateway outside the sandbox holds it. A session holds a
placeholder that is worth nothing elsewhere. The operator's own secret tool is the source, and `ygg` holds the
token only in memory.

```text
the operator's secret tool
        | a command that ygg runs; the answer stays in memory
        v
       ygg  -- a pipe, once -->  the gateway  -- the real token -->  the model provider
                                     ^
                                     | a placeholder made for this session
                              the session in its sandbox
```

The gateway also checks what passes: only the requests a session needs, and only for the model its role names.

## 2. Intent

The founder, at the start of the audit: "I currently have my claude token on a protected file, but Id rather
have it follow closer to a secret flow instead of writing sensitive tokens down." And on the first proposal: "the
agents or llm should not be able to print or grep the environment to get the token. today this is possible since
the secret is an environment variable."

An agent is a program that reads what it can and may be told by a hostile text to send it away. A credential it
can read is a credential that can leak. The intent is that no step of a run gives it one.

## 3. Goals, non-goals, anti-goals

### Goals

- A session cannot read a real credential of a model provider: not in its environment, its files, its process
  list or its network.
- On the host, with a command as the source, that credential is in no file, no environment and no command
  line: nothing can simply print it.
- The operator keeps credentials in the secret tool they already trust, and `ygg` asks that tool.
- A session can call only the model its role was given.
- Every paid provider goes through the gateway, and every credential that `ygg` reads may come from a command.

### Non-goals

- **A credential beyond the reach of the operator's own user.** Decided: the first build keeps it out of every
  easy place, and is shaped so that the stronger build can follow (§8). A program that runs as the operator,
  with full rights and enough effort, can still reach the memory of `ygg` or of the gateway.
- **A helper that holds the token between commands.** Decided: later (§8).
- **A cap on spending at the gateway.** Decided: later (§8). The budget that `ygg` keeps today stays.
- **The tracker's protocol.** A tracker adapter is a program that `ygg` starts, and it gets its token in its
  environment. This design gives that token a command as its source and leaves the hand-over as it is (§5.1).
- **A secret store of the factory's own.** The operator's tool is the store.
- **Secrets of the products that a run builds,** and the dashboard's own key.

### Anti-goals

- **A second place where the token is written down.** A cache file, a container's settings, a log line.
- **A hole from the sandbox to the host.** The gateway must not be reached by opening the host to a session.
- **A project that chooses the command.** A repository that could name the command of a credential would run a
  program on the operator's machine.

## 4. What is there today

- **The token is in the session.** The Claude Code adapter reads `CLAUDE_CODE_OAUTH_TOKEN` from the environment
  of `ygg` and sets it in the session's environment inside the sandbox (`claudecode/driver.go`). The OpenCode
  and pi adapters do the same with `OPENROUTER_API_KEY` for a model of OpenRouter.
- **Both of those already use an address with no key for a local model:** OpenCode by a provider's `baseURL`,
  pi by `baseUrl` with a key of `none`. What no one has tried is another address for their built-in OpenRouter
  provider.
- **`ygg` never opens a credentials file.** The scripts source `factory.env` into the environment of the `ygg`
  they start. The file is plain text; its mode of `0600` is a convention that nothing checks.
- **On the host the token is easy to read:** in that file, in the environment of every `ygg` process, and in
  the environment of what `ygg` starts: each `git`, each `podman` client of a session, and every `ygg` that the
  dashboard starts, so in the dashboard's own long-lived process too.
- **The Claude Code adapter refuses the variables a gateway needs** when a task's list of allowed variables
  names them: `ANTHROPIC_BASE_URL`, `ANTHROPIC_AUTH_TOKEN` and four others, because they could change who is
  billed. Nothing in Odin fills that list today.
- **A sandbox reaches the internet only through its firewall.** The list of hosts is one for the whole run: the
  hosts of every role's adapter (`api.anthropic.com`, `openrouter.ai`) and the hosts the realm names. So a
  sandbox whose own role uses a local model still has the provider open when another role uses it. The rule is
  by address, on port 443, and a realm's list may name a provider.
- **A gate exists for the local models, and it is simpler than what this design needs.** The model gate is a
  small program in the model server's container. It passes one kind of request for the one model in its allow
  file. It holds no credential, knows no session, has no route out, and serves one run at a time. The operator
  starts the server with `ygg models start`, and it outlives every run. A sandbox reaches it over the server's
  own network, which the sandbox's firewall joins and its work container does not.
- **No run starts a container outside its sandbox today.** The checks for leftovers find containers by the
  run's labels.
- **The tracker token** is read by `ygg` from the variable that the tracker's entry in the config names
  (`token_env`), one entry for each project, and is given to the tracker adapter in its environment as
  `YGG_TRACKER_TOKEN`. It never enters a sandbox.
- **Secrets are scanned for in what a checkpoint commits and in what a publish writes.** Transcripts are
  written as they come. `ygg report` hides secret values that it takes from its own environment.
- **`ygg` tells a live run from a dead one by reading the other process's entries under `/proc`** on some file
  systems, and two scripts do the same.
- **The spike of 2026-12-23 passed, narrowly.** Claude Code 2.1.357, on the host, with an empty home and none
  of the adapter's flags, completed two requests through a gateway that replaced the `Authorization` header with
  a subscription token. The sandbox pins 2.1.284. The paths and the models of those requests were not recorded.
  It proved the route, not a session as the factory runs one.
- **The provider's terms** forbid a developer to "collect, store, or intermediate" its users' credentials. They
  do not speak of one person who passes their own token through their own gateway for their own sessions. The
  founder judged that reading acceptable before running the spike.

## 5. The design

### 5.1 Where a credential comes from

**Decided.** The operator's config may name a command as the source of a credential. `ygg` runs it and holds the
answer in memory. The plain file stays as the fallback, named as the weakest choice.

**Proposed.**

```yaml
# the operator's factory.yaml
credentials:
  claude:     {command: [op, read, "op://factory/claude/token"]}
  openrouter: {command: [pass, show, factory/openrouter]}
trackers:
  - project: example
    token: {command: [secret-tool, lookup, service, ygg-tracker]}    # in place of token_env
```

- **The command is an argument list,** run with no shell and with the environment of `ygg`, which the tool
  needs to find its agent. Its standard output is the credential, less one trailing line end. Its standard
  error goes to the operator's terminal, so the tool can ask for an unlock.
- **A project never names it.** `ygg` refuses `credentials`, and a tracker's `command`, in a config file that
  lies inside a git work tree. The operator's config is outside every repository. When the layers design is
  built, a project's and a layer's defaults refuse the keys too.
- **A credential with no command is read from the environment,** as today. That is the fallback the file feeds.
  `ygg doctor` names it as the weakest source, and the docs recommend a tool that asks the operator to confirm.
- **The fallback is not held to the host's goals.** The token is then in the first environment of `ygg`, which
  the system shows for as long as the process lives. `ygg` still gives it to no session, and takes it out of
  the environment of everything it starts.
- **The tracker's token gets the same source,** and is still handed to the tracker adapter in that one
  program's environment. Decided: changing the protocol is a later matter.

**Decided.** Each `ygg` command that needs a credential runs the command of its source. Nothing is kept running
between commands. How often the operator is asked is the tool's matter: most remember an unlock for a time.

**Decided 2026-12-28:** one exception to "nothing is kept running": a run that waits
([who decides at an approval point](2026-12-28-who-decides-at-a-gate-design.md); the change
[a-run-that-waits](../../2-engineering/changes/2026-12-28-a-run-that-waits/proposal.md)). A `ygg` that was started in a
terminal, or with `--wait`, leaves one process at the run's stop. It holds the run's credentials in memory, and no
sandbox, gateway or lock of the run. An answer to that stop then usually needs no unlock. The process ends 12 hours
after its latest stop, or after the time that `wait:` in the operator's config names, or with `ygg run stop`. So
for such a run `ygg` keeps its copy of the credentials after the gateway has them (§5.2), and the gateway ends at the
stop, before its `ygg` (§5.3).

**Proposed.** `ygg` asks only for the credentials that the command at hand will use, and at most once in its
life.

**Decided.** A `ygg` that was started with no terminal, such as an approval from the dashboard or a detached
one, works while the tool is unlocked, and fails with a plain message when the tool needs to ask. That is
accepted for the first build. The helper of §8 ends the limit.

### 5.2 What `ygg` does with it on the host

**Proposed.** With a command as the source, the token is in the memory of `ygg` and of the gateway, and nowhere
else:

- **Never in a file, an environment or a command line** that `ygg` writes or starts. Not in the ledger, a
  transcript, a log or the run's record.
- **`ygg` marks itself so that other processes of the user cannot read its memory,** and leaves no core file.
  The ways that `ygg` and the scripts tell a live run by reading `/proc` move to another signal first, because
  the mark hides those entries too.
- **The gateway's container holds the token in its memory only.** Its settings, its environment and its
  command line show nothing. The same mark is set, and is worth less there: the operator's user owns the
  container and can enter it. That is the limit that §3 states.
- **`ygg` lets go of its copy** once the gateway holds the token, as far as the language allows. No test can
  prove it, and none is promised.
- **`ygg report` takes the values it hides from the holder of the credentials,** and no longer from the
  environment.

### 5.3 The gateway

**Decided.** A gateway outside the sandbox holds the token, so that none enters it.

**Proposed.** The gateway is a small program in a container of its own, which `ygg` starts when its first
session needs a paid provider:

- **It gets the token over a pipe, once,** when it starts: a plain container that `ygg` holds open, outside
  the sandbox's compose project. The same pipe then carries the sessions that begin and end.
- **It lives as long as the `ygg` that started it,** and ends when the pipe closes or falls silent.
- **Its network outlives it.** A sandbox that a resume takes up again must still find the gateway, so the
  network belongs to the run, and each `ygg` that works on the run starts a gateway on it.
- **A sandbox reaches it as it reaches the model server:** the firewall joins the network, opens the one port,
  and the work container does not join. The sandbox's schema and its checks gain a second such network. They
  are guarded code, and each change is a person's decision.
- **The firewall no longer opens a provider's hosts to a session,** and a list of hosts that names one is
  refused. A session that got a token from somewhere else still could not use it.
- **The gateway dials the provider's address and no other.** The program holds that, with no firewall of its
  own.
- **It logs no header and no body.** It writes, for each session, the count of its requests and refusals into
  the run's log. The ledger gains nothing in this build.
- **It is a leftover that the cleaning knows:** `ygg doctor` and the cleaning script find a gateway whose
  `ygg` is gone.

A listener inside the `ygg` process was the first idea, and is turned down: a session would then need a route to
the host, which no sandbox has today.

### 5.4 What a session holds

**Proposed.** `ygg` makes a random placeholder for each session and tells the gateway which role's it is. The
adapter gives the session the gateway's address and the placeholder, and no token:

- **For Claude Code:** `ANTHROPIC_BASE_URL` and `ANTHROPIC_AUTH_TOKEN`. The adapter sets them itself. They stay
  on the list of variables that a task may never pass.
- **For OpenCode and pi:** another address for their OpenRouter provider, and the placeholder as its key. A
  spike comes first for each (§6).
- **A printed placeholder is worth nothing** outside the sandbox's network, and the gateway forgets it when the
  session ends.
- **No path around the gateway is kept.** A paid provider is always reached through it, whatever the source of
  the credential.

**Decided.** The founder's own subscription token goes through the gateway in the factory's ordinary runs, on
the reading of the provider's terms in §4.

### 5.5 What the gateway passes

**Decided.** The gateway replaces the credential and passes only what the role was given: the requests a session
needs, for the model its role names. Everything else is refused.

**Proposed.**

- **A request passes when** its placeholder is a live session's, its method and path are on the short list of
  the provider's API that the agent's program uses, and the model in its body is one that session may call.
- **A role names a model as the agent's program takes it,** such as `sonnet`, and the request carries a full
  name. Each adapter declares, for the version of the program it pins, the full names that an alias may become
  and the helper models that the program calls for its own housekeeping.
- **Those lists come from a recording, not from a guess.** Step 2 starts by running the pinned program through
  a gateway that passes everything and records the paths and the models. A wrong list would fail real sessions.
- **For OpenRouter the body is checked for the other ways to name a model,** such as a list of fallbacks.
- **A refusal is answered plainly** and counted. The provider never sees the request.
- **The body is passed as it was checked,** and the response is streamed as the provider writes it.

## 6. Approaches considered, and the order of work

| Approach | What it trades | Verdict |
| --- | --- | --- |
| Keep the token in the session, and take it from a secret tool | the file goes; the agent can still print the token | turned down: it misses the requirement |
| A listener inside the `ygg` process | no new container, and memory that is better hidden; the sandbox needs a route to the host | turned down |
| A gateway as a system service under another user | the token is beyond the operator's own user; a privileged setup on every machine | later (§8) |
| **A gateway in a container of its own, fed over a pipe, on a network the firewall joins** | one more container in a run, and several new parts (§4); nothing in the sandbox's isolation is opened | **chosen** |

**Proposed.** The order, each step with its own change proposal:

1. **The source.** `credentials` and a tracker's `command` in the operator's config, the refusal inside a work
   tree, and the token kept out of what `ygg` starts. The scripts stop sourcing the file where the config names
   a command. It changes no session yet.
2. **The gateway for Claude Code.** First three small proofs: the recording of §5.5 with the pinned program in
   the sandbox's image and the adapter's flags; a secret handed to a container over a pipe through the engine's
   socket, and the container's end when `ygg` dies; and whether a subscription still counts as one behind a
   placeholder. Then the program, its image, the network, the placeholder, the checks and the hardening. It
   ends with a whole task with tools on a real run, and a session that looks for a token and finds none.
3. **The gateway for OpenRouter,** after a spike that shows OpenCode and pi take another address for it.
4. **The documents:** the host guide, the page on credentials, and the examples with three secret tools.

## 7. Changes to other documents

- The v0 spec §6.3: the sandbox no longer needs a model credential, and none is passed as a variable.
- The local models spec: the sandbox's second network of this kind.
- The host guide of the company: `factory.env` becomes the fallback, and the page shows the command source.
- The requirements page: "no agent can read a credential" is met in the sandbox, and on the host as §3 says.
- The audit brief: decision 6 has its design.
- The tracker adapters design: `token_env` gives way to a source.

## 8. What comes after

- **A helper that holds the token between commands,** as an agent for keys does, so that the operator unlocks
  once and a command with no terminal always works. Decided as a later step.
- **The same helper under another system user,** which puts the token beyond the reach of the operator's own
  user. It is the stronger build of §3.
- **A cap on spending at the gateway,** which counts tokens and cuts a run off, with its events in the ledger.
- **A tracker protocol that takes its token another way** than the environment.
- **Other providers and other secrets** as adapters need them.

## 9. Open questions

- **Whether a session as the factory runs one passes through the gateway.** The proofs of step 2 answer it, and
  a failure there sends the design back.
- **Whether a subscription behind a placeholder is treated as a subscription:** its model names, its limits and
  the messages by which `ygg` knows a quota was reached.
- **Whether a later version of an agent's program still accepts a placeholder.** The recording of step 2 is run
  again when a pin moves.

## 10. Left to the builder

- The schema of `credentials`, the time limit of a command and its error messages.
- The other signal by which a live run is known, and what `ygg doctor` reports where the mark cannot be set.
- The lines of the pipe, the silence after which the gateway ends, and its names where several `ygg` work at
  once.
- How a sandbox that was kept finds a gateway that started again at another address.
- How many requests the gateway holds at once, with parallel sessions.
- The image of the gateway: built as the model gate is, with the standard library only.
- What the adapters' checks in `ygg doctor` say, now that no token is in the environment.

## 11. Success

- A session that prints its environment, reads its files and lists its processes shows no real credential.
- With a command as the source, a search of the host for the token finds it in no file that `ygg` wrote, in no
  environment and in no command line, while a run is going.
- The operator runs the factory for a day with no credentials file.
- A session that asks for a model other than its role's, or for another path of the provider's API, is refused
  by the gateway, and the run's log shows the refusal.
- A session cannot reach the provider's own address.
- A whole task with tools completes through the gateway, and a resume after a killed `ygg` goes on.
