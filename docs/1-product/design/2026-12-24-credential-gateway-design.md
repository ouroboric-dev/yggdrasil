---
title: Credential gateway design doc
status: proposed
date: 2026-12-24
related: [../charter.md, 2026-12-23-layers-design.md, 2026-12-23-environment-and-process-design.md, ../../5-research/2026-12-23-operator-journey-audit.md]
style: direction
---

# Credential gateway design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Fable 5.2), from a conversation held 2026-12-24 |
| **Within** | Gleipnir holds the gateway, its image and what the agent adapters pass to a session; Gungnir holds the schema of a credential's source; Odin reads a credential from its source and hands it to the gateway |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation or in the audit. **Proposed** is the author's call, with
its reason.

This design carries out decision 6 of the
[operator journey audit](../../5-research/2026-12-23-operator-journey-audit.md): no agent can read a credential.
It stands by itself: it needs none of the other designs of the audit, and can be built before them.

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
                                     | a placeholder made for this run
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

- A session cannot read a real credential: not in its environment, its files, its process list or its network.
- On the host, a credential is in no file, no environment and no command line: nothing can simply print it.
- The operator keeps credentials in the secret tool they already trust, and `ygg` asks that tool.
- A session can call only the model its role was given.
- Every paid provider goes through the gateway, and every credential that `ygg` reads may come from a command.

### Non-goals

- **A credential beyond the reach of the operator's own user.** A program that runs as the operator, with full
  rights and enough effort, may still find the token in memory. Decided: the first build keeps it out of every
  easy place, and is shaped so that the stronger build can follow (§8).
- **A helper that holds the token between commands.** Decided: later (§8).
- **A cap on spending at the gateway.** Decided: later (§8). The budget that `ygg` keeps today stays.
- **A secret store of the factory's own.** The operator's tool is the store.
- **Secrets of the products that a run builds.** A service's development values are the environment design's.

### Anti-goals

- **A second place where the token is written down.** A cache file, a container's settings, a log line.
- **A hole from the sandbox to the host.** The gateway must not be reached by opening the host to a session.
- **A project that chooses the command.** A repository that could name the command of a credential would run a
  program on the operator's machine.

## 4. What is there today

- **The token is in the session.** The Claude Code adapter reads `CLAUDE_CODE_OAUTH_TOKEN` from the environment
  of `ygg` and sets it in the session's environment inside the sandbox (`claudecode/driver.go`). The OpenCode
  and pi adapters do the same with `OPENROUTER_API_KEY`.
- **`ygg` never opens a credentials file.** The scripts source `factory.env` into the environment of the `ygg`
  they start. The file is plain text with mode `0600`.
- **On the host the token is easy to read:** in that file, and in the environment of every `ygg` process, which
  any program of the same user may read.
- **The Claude Code adapter refuses the variables a gateway needs.** `ANTHROPIC_BASE_URL` and
  `ANTHROPIC_AUTH_TOKEN` are on its list of variables that are never passed, because a task that set them could
  change who is billed.
- **A sandbox reaches the internet only through its firewall,** on a list of hosts: the provider's API, and the
  hosts the realm names.
- **A gateway of this kind exists for the local models.** The model gate is a small program in the model
  server's container. It passes one kind of request, for the one model in its allow file, and refuses the rest.
  A sandbox reaches it over a network that only its firewall joins.
- **The tracker token** is read by `ygg` from its environment (`YGG_TRACKER_TOKEN`) and never enters a sandbox.
- **The spike of 2026-12-23 passed.** With Claude Code 2.1.357, a session that held a placeholder completed its
  requests through a gateway that replaced the `Authorization` header with a subscription token. The gateway
  added nothing else. It was one request of one word: it proved the route, not a long session with tools.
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
  tracker:    {command: [secret-tool, lookup, service, ygg-tracker]}
```

- **The command is an argument list,** run with no shell. Its standard output is the credential, less one
  trailing line end. Its standard error goes to the operator's terminal, so the tool can ask for an unlock.
- **It is only ever in the operator's own config.** `ygg` refuses `credentials` in a project's
  `.ygg/factory.yaml` and in a layer's defaults.
- **A credential with no command is read from the environment,** as today. That is the fallback the file feeds.
  `ygg doctor` names it as the weakest source, and the docs recommend a tool that asks the operator to confirm.
- **The names are fixed:** one for each provider that an adapter uses, and `tracker`.

**Decided.** Each `ygg` command that needs a credential runs the command of its source. Nothing is kept running
between commands. How often the operator is asked is the tool's matter: most remember an unlock for a time.

**Proposed.** `ygg` asks only for the credentials that the command at hand will use, and at most once in its
life. A command that starts no session and reaches no tracker asks for none. A `ygg` that was started with no
terminal, such as a detached approval, fails with a plain message when the tool needs one.

### 5.2 What `ygg` does with it on the host

**Proposed.** The token is in the memory of `ygg` and of the gateway, and nowhere else:

- **Never in a file, an environment or a command line** that `ygg` writes or starts. Not in the ledger, a
  transcript, a log or the run's record.
- **`ygg` and the gateway mark themselves so that other processes of the user cannot read their memory** or
  their environment, and leave no core file.
- **`ygg` drops its copy** once the gateway holds the token.
- **The check that scans transcripts for secrets stays,** as the second line.

### 5.3 The gateway

**Decided.** A gateway outside the sandbox holds the token, so that none enters it.

**Proposed.** The gateway is a small program in a container of its own, which `ygg` starts when its first
session needs a paid provider. It follows the model gate:

- **It gets the token over a pipe, once,** when it starts. The container's settings hold no secret, so reading
  them shows nothing.
- **It lives as long as the `ygg` that started it.** When that pipe closes, it ends.
- **A sandbox reaches it over a network that only the sandbox's firewall joins,** as it reaches the model
  server. The firewall no longer opens the provider's hosts to a session: a session that got a token from
  somewhere else still could not use it.
- **The gateway alone reaches the provider,** and only the provider's hosts.
- **It logs no header and no body.** It counts, for each session, the requests and their statuses, which `ygg`
  writes into the ledger.

A listener inside the `ygg` process was the first idea, and is turned down: a session would then need a route to
the host, which no sandbox has today.

### 5.4 What a session holds

**Proposed.** `ygg` makes a random placeholder for each session and tells the gateway which role's it is. The
adapter gives the session the gateway's address and the placeholder, and no token:

- **For Claude Code:** `ANTHROPIC_BASE_URL` and `ANTHROPIC_AUTH_TOKEN`. The adapter sets them itself. They stay
  on the list of variables that a task may never pass.
- **For OpenCode and pi:** the same, by the settings of each program for a provider's address and key. A spike
  comes first for each (§6).
- **A printed placeholder is worth nothing** outside the sandbox's network, and the gateway forgets it when the
  session ends.
- **No path around the gateway is kept.** A paid provider is always reached through it, whatever the source of
  the credential.

### 5.5 What the gateway passes

**Decided.** The gateway replaces the credential and passes only what the role was given: the requests a session
needs, for the model its role names. Everything else is refused.

**Proposed.** As the model gate does:

- **A request passes when** its placeholder is a live session's, its method and path are on the short list of
  the provider's API that the agent's program uses, and the model in its body is one that session may call.
- **A session may call its role's model, and the helper models of its agent's program.** Claude Code calls a
  small model for its own housekeeping. Each adapter declares that list, and the gateway takes it from there.
- **A refusal is answered plainly** and counted. The provider never sees the request.
- **The body is passed as it was checked,** and the response is streamed as the provider writes it.

## 6. Approaches considered, and the order of work

| Approach | What it trades | Verdict |
| --- | --- | --- |
| Keep the token in the session, and take it from a secret tool | the file goes; the agent can still print the token | turned down: it misses the requirement |
| A listener inside the `ygg` process | no new container; the sandbox needs a route to the host | turned down |
| A gateway as a system service under another user | the token is beyond the operator's own user; a privileged setup on every machine | later (§8) |
| **A gateway in a container of its own, fed over a pipe, on a network only the firewall joins** | one more container in a run; it reuses the model gate's shape and changes nothing in the sandbox's isolation | **chosen** |

**Proposed.** The order, each step with its own change proposal:

1. **The source.** `credentials` in the operator's config, the command, the refusal in a project's defaults, and
   the tracker token from it. The scripts stop sourcing the file where the config names a command. It changes
   no session yet.
2. **The gateway for Claude Code.** The program, its image, the pipe, the network, the placeholder, the checks
   of §5.5 and the hardening of §5.2. It ends with a proof on a real run: a whole task with tools, and a session
   that tries to print its environment and finds no token.
3. **The gateway for OpenRouter,** after a spike that shows OpenCode and pi work with a placeholder and another
   address.
4. **The documents:** the host guide, the page on credentials, and the examples with three secret tools.

## 7. Changes to other documents

- The v0 spec §6.3: the model credential is no longer passed to a session as an environment variable.
- The host guide of the company: `factory.env` becomes the fallback, and the page shows the command source.
- The requirements page: "no agent can read a credential" is met in the sandbox, and on the host as §3 says.
- The audit brief: decision 6 has its design.
- The environment design: a service's development values are not credentials of the factory, and never go to the
  gateway.

## 8. What comes after

- **A helper that holds the token between commands,** as an agent for keys does, so that the operator unlocks
  once and a detached command works. Decided as a later step.
- **The same helper under another system user,** which puts the token beyond the reach of the operator's own
  user. It is the stronger build of §3.
- **A cap on spending at the gateway,** which counts tokens and cuts a run off. The counts of §5.3 are its start.
- **Other providers and other secrets** as adapters need them.

## 9. Open questions

- **Whether a long session with tools passes through the gateway** as the one-word request did. Step 2 proves
  it, and a failure there sends the design back.
- **Whether a later version of an agent's program still accepts a placeholder.** The check that pins each
  program's version is the guard, and the proof of step 2 is run again when a pin moves.

## 10. Left to the builder

- The schema of `credentials`, the time limit of a command and its error messages.
- How `ygg` and the gateway mark themselves on linux, and what `ygg doctor` reports where that cannot be done.
- The list of methods and paths for each provider, and each adapter's helper models.
- Whether the gateway is one container for a `ygg` process or one for each run, and how parallel sandboxes join
  its network.
- How the gateway learns of a new session and of its end.
- The image of the gateway: built as the model gate is, with the standard library only.

## 11. Success

- A session that prints its environment, reads its files and lists its processes shows no real credential.
- A search of the host for the token finds it in no file that `ygg` wrote, in no environment and in no command
  line, while a run is going.
- The operator runs the factory for a day with no credentials file.
- A session that asks for a model other than its role's, or for another path of the provider's API, is refused
  by the gateway, and the ledger shows the refusal.
- A session cannot reach the provider's own address.
- A whole task with tools completes through the gateway.
