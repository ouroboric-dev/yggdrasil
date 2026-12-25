---
title: "Claude Code reaches its provider through a gateway delta"
status: accepted
date: 2026-12-25
related: ["proposal.md", "tasks.md", "../../../1-product/design/2026-12-24-credential-gateway-design.md"]
---

## Requirements

Words used below. The **token** is the credential `claude`. The **gateway** is the container that `ygg` starts, and the program `ygg-gateway` in it. A **placeholder** is the random value that a session holds in place of the token. The **program** is Claude Code at the version that Gleipnir pins. The **recording** has two parts, one made with the provider and one made with the stand-in, as the proposal says. The **lists** are the file made from it (R5). A **confirmed 401** is one that R12 confirms. The **signal** is what tells whether a run is live (R25).

### The rule above all others

- **R1** (added), in Odin `docs/architecture.md`, "Credentials", and in every part below
  - Will read: no agent and no model can print the token. From the moment that the holder has it, the token is in the memory of `ygg`, on the pipe to the gateway and in the memory of the gateway, and nowhere else. The pipe runs through the engine's own programs on the host, `podman` and `conmon`, which may hold it in their memory while they run. It is in no file, no environment, no command line, no label, no log, no ledger event, no transcript and no message, and in no container that an agent runs in. When the environment is the token's source, it is also in the first environment of `ygg` itself, as today.
  - Will read: no message, no log line and no test output holds a placeholder either, or a header's value but the one of R20. A session can write its placeholder into a path or a name of a field. In such a name, each placeholder that this gateway was given is replaced by `[placeholder]`, before the name is cut (R8).
  - Reads now: the token is in the environment of each Claude Code session, and of the `podman exec` client on the host.
  - This holds for a session of the adapter `claude-code`. A session of OpenCode or pi on an OpenRouter model holds its real key until step 3.

### The fields, in Gungnir

- **R2** (added), in Gungnir `sandbox.go`, `SandboxSpec.Gateway`
  - Will read: a sandbox MAY name one gateway: a network, a name and a port, with the forms that `ModelServer` has. It stands beside `Models`; a sandbox may have both. The spec is refused when the gateway and the model server share a network or a name, and when a service has the name of either. The firewall opens a name's ports on every address that the name has, so a shared name would open more than one port.
- **R3** (added), in Gungnir `agent.go` and `agent/spec.go`
  - Will read: `Task.Gateway` holds the gateway's address and the session's placeholder, or is nil. Its `String` and `GoString` print neither. `agent.Spec.Gateway` says, for a role, which provider the role reaches through a gateway and the full model names that a session of it may use. It is nil for an adapter that uses none. For a model that is not on the lists it returns an error that names the models it knows.

### What passes, in Gleipnir

- **R4** (added), in Gleipnir `gateway/` and `guardrails.yaml`
  - Will read: the folder `gateway/` holds the program, its Containerfile, the lists and the code that starts it. `guardrails.yaml` guards `gateway/**`, with the reason `what holds the token, and what a session may send`. The entry lands before the first file of the folder.
- **R5** (added), in Gleipnir `gateway/lists/claude-code.json` and `docs/architecture.md`
  - Will read: the lists name the version of the program that they were made for. For each path they hold the query, the names of the request headers, the values of `anthropic-beta`, the fields by place, the types by place, and the places of free data. They hold the full name that each alias becomes, and the full names that a role may give. Each path has lists of its own, and an entry for one path allows nothing on the other. Each entry says which part of the recording showed it: `provider`, `stand-in` or both. A file with an unknown key, a key twice or an entry with no origin does not load, and the build of the image fails.
  - Will read: the file has five keys. `version` is the version of the program. `parts` gives, for `provider` and for `stand-in`, the version that this part of the recording was made with. `aliases`, `models` and `paths` hold the full name of each alias, the full names that a role may give, and the lists of each path. The file loads only when `parts` names both parts and each has the version in `version`.
  - Will read: the first lists allow the aliases `opus` (`claude-opus-5-5`) and `sonnet` (`claude-sonnet-5-5`), and the full name `claude-sonnet-5`. They gain `claude-opus-5-5` and `claude-sonnet-5-5` as full names, if the part with the stand-in shows that the program sends each unchanged (T022).
  - Will read: for `/v1/messages/count_tokens`, the first lists hold `model`, `messages` with a `role` and a `content` that is a string, `tools`, and the five values of `anthropic-beta` that were recorded there. So `system`, `thinking`, a picture and a tool's result are refused on that path, unless T022 records them there.
  - Will read: the lists cannot open a way out. The program refuses each of these whatever the lists say, and lists that hold one do not load: a tool with a type other than none or `custom`, the fields `container` and `mcp_servers`, and a `source.type` of `url` or `file` at any depth outside free data.
- **R6** (added), in Gleipnir `docs/architecture.md`, a new part "Gateway"
  - Will read: the gateway passes `POST /v1/messages` and `POST /v1/messages/count_tokens`, each with the query `beta=true` and no other. The path is compared as it is written, so an escaped or a doubled slash is another path. Every other method, path or query is refused. `HEAD /api/hello` gets 401, is counted, and is never named as a refusal (R19) or in a warning.
  - Will read: the gateway reads the whole body before it sends anything. The body is one JSON object in UTF-8, with no key twice at any depth outside free data, no content encoding and no upgrade. It compares every key with letter case. Outside free data, each field, each type and each value of `anthropic-beta` is on the list of that path and place. `model` is one of the names that `ygg` gave for this session. No other field names a model.
  - Will read: the check does not go down into a field or a type that the lists do not have, so its time grows with the size of the body alone. A key twice inside the value of an unlisted field, or inside a field of an object with an unlisted type, is therefore refused as that field or type, with 403. A way out there is refused but not named. An object outside free data with more than 64 members is refused with 403, and named as an unlisted field is.
  - Will read: where the records are silent, the check takes the narrow reading. `role` is `user`, `assistant` or `system`. `stream` is a boolean. Nothing is nested deeper than 128, free data included. Outside free data, no field but `model` has `model` in its name, no key has one of `.<>[]` in it, and a list of plain strings is allowed nowhere.
  - Will read: the way of checking is the same for both paths, and so are the five ways out. What is allowed differs, by the lists of the path (R5). On `/v1/messages`, a `content` may be a list or a plain string. A message may have the role `system`, and an `output_config` of its own. `stream` may be true, false or absent.
  - Will read: free data is the `input` of a `tool_use`, the `input_schema` of a tool, and the text of a content. The gateway never looks into it.
  - Scenario: a tool's input that is `{"model": "x", "source": {"type": "url"}}` passes. The same object as a content of a message is refused.
- **R7** (added), in Gleipnir `docs/architecture.md` §Gateway
  - Will read: the gateway drops `authorization`, `x-api-key`, `proxy-authorization` and `cookie`, and puts in the token. It drops, and does not refuse, any other header that is not on the list. It sets `host` to `api.anthropic.com` and makes the headers of the connection itself, whatever the session sent in them. It sets `content-type` to `application/json` itself, and passes no value of the session for it. It adds the recorded `oauth-` value of `anthropic-beta` when it is missing. It sends the checked body byte for byte. It passes the provider's status, headers and body as they come, streamed or not, compressed or not. It follows no redirect.
  - The recorded request without the `oauth-` value was answered 200. So the value is not known to be needed. It is added because it costs nothing and because every request of the program has it.
- **R8** (added), in Gleipnir `docs/architecture.md` §Gateway
  - Will read: a refusal has the provider's form of an error, and a text that begins with `ygg-gateway refused`. It names the path, the field, the type, the value or the model that was refused, and the version of the lists. A name that came from the session is cut to 80 characters, with its control characters, and those that change the direction of writing, as `\u....`.
  - Will read: the statuses are 401 for a placeholder, 403 for a method, path, query, field, type, beta value, model, encoding or upgrade, 400 for a body that is not such JSON, 408 for a body that takes more than 60 seconds, 413 for its size or for a check that takes longer than 30 seconds, and 503 for a limit on what a session has open (R11). The slow check gets 413 and not 503, because the same body would be as slow at a second try, and the program ends its session at once after a 413 but tries again after a 503. The connection is closed after each. The provider never sees the request.
  - Will read: Go's server answers some malformed requests by itself, with 400, 417, 431, 501 or 505 and a fixed text, before the placeholder is looked at, and closes the connection. Such an answer has not the form above, and no line reports it.

### How the gateway is fed, in Gleipnir

- **R9** (added), in Gleipnir `docs/architecture.md` §Gateway
  - Will read: `ygg` writes one JSON object a line to the gateway's standard input, each with one key that says what it is: `token`, `addresses`, `begin`, `end` or `beat`. The first line is `token`, and there is one. `begin` holds a placeholder, a name for the session and its models. A line that is not such an object, a second token, a token that breaks a rule below, and a `begin` with a placeholder that was used or the name of a live session end the gateway. It says why, and does not quote the line.
  - Will read: a token has at least 20 characters, all of them printable ASCII with no space. `ygg` checks this before it starts anything, and the gateway checks it before it listens. The message names `credentials.claude`, and gives neither the value nor its length.
  - Will read: the gateway answers over its standard output, one JSON object a line, each with one key:

    | Line | It says |
    | --- | --- |
    | `{"ready":{}}` | the gateway listens, which it does from the first beat after the token and the addresses |
    | `{"begun":{"name"}}` | a request with the placeholder of this `begin` is accepted from now on; for a `begin` that came before `ready`, it comes after `ready` |
    | `{"answered":{"name","path","model","status","type","ratelimit"}}` | the provider's answer: its status, the type of an error, and for a 429 the value of `anthropic-ratelimit-unified-status` (R20) |
    | `{"refused":{"name","path","status","kind","refused"}}` | a refusal of the gateway; `name` is empty when no live placeholder came |
    | `{"cut":{"name","path","model"}}` | the connection to the provider broke, before an answer or within one |
    | `{"rejected":{}}` | the token itself is rejected (R12) |
    | `{"ended":{"name","counts","last"}}` | the session is over: how many of its requests were answered or refused, by `path`, `model` and `status`, and its last answer, as R19 defines it, or `null` |
    | `{"ended":{"name","unknown":true}}` | the gateway does not know this session, as after a restart |

  - Will read: a session starts only after its `begun`. `ended` comes after the `end` of a session, when its open requests are cut and done with. No request of the session is sent to the provider after it. So `ygg` knows the last answer before it judges the session. `ended` also waits for the gateway's own request of R12, which has 15 seconds. So `ygg` waits for `ended` up to 20 seconds for a session that had an `answered` with 401, and up to 10 seconds for any other.
  - Will read: `ygg` reads the gateway's standard error too, and keeps the last 4 KiB in memory. It shows a reason only when it is one that the program defines, and else says `unknown reason`.
- **R10** (added), in Gleipnir `docs/architecture.md` §Gateway
  - Will read: the gateway adds the token only to a request whose `authorization` is `Bearer` and the placeholder of a live session. It checks this before it reads the body, and compares in constant time. A placeholder has 128 random bits, written in base64url, and serves one try of one session.
  - Will read: it listens on its address in the run's internal network alone, and refuses a connection from an address outside that network.
  - Will read: it dials only the addresses that `ygg` gave, on port 443, and checks the certificate for `api.anthropic.com`. `ygg` finds the addresses on the host, and again every five minutes. It takes IPv4 addresses only, as the sandbox's firewall does. When there is none, the look-up has failed. A look-up that fails keeps the addresses of before. The gateway asks no name server and uses no proxy. The provider's name and the port are fixed in the program: no flag, variable or line changes them, and only a test build sets others, at link time.
- **R11** (added), in Gleipnir `docs/architecture.md` §Gateway
  - Will read: a session has at most 4 requests open, one body has at most 32 MiB, and the bodies held for one session have at most 32 MiB in all. A request past one of the first and the last limit gets 503, before its body is read. Every limit is checked before a body is read as JSON. A check of a body that takes longer than 30 seconds is ended, and the request gets 413. An ordinary body of 32 MiB takes less than a second, so only a crafted body or a stalled machine comes near that limit. Its size is taken from `content-length`; a body without one counts as 32 MiB. `ygg` gives the container 128 MiB of memory, and 128 MiB more for each session that the graph may run at once, and starts no more than that number.
  - Will read: these limits hold for every connection, also with no placeholder: 64 open from one address and 1,024 in all, a head of 8 KiB, to which Go's server adds 4, and 5 seconds for a head. A connection past the first two is closed with no answer. Each sandbox reaches the gateway from an address of its own, so one that opens all it may takes a sixteenth and shuts out no other.
- **R12** (added), in Gleipnir `docs/architecture.md` §Gateway
  - Will read: when the provider answers a session with 401, the gateway asks whether the token itself is rejected. It sends one request of its own: `POST /v1/messages/count_tokens`, with the model of that session and one word. It sends at most one in a minute, and uses the answer of the last one until then.
  - Will read: the 401 is confirmed when the gateway's own request is answered 401, and in no other way. The gateway then reports `rejected`. Any other answer, and none, confirms nothing. So neither a second 401 to the same session nor a 401 to another session counts: a session can write a request that is rejected with a good token.
  - A request of this kind, sent with `curl` and one made-up token, was answered 401 on 2026-12-25 (the proposal's Notes).
- **R13** (added), in Gleipnir `docs/architecture.md` §Gateway
  - Will read: `ygg` sends a beat every second. The gateway ends by itself, and cuts what is open, when its standard input closes or when no line came for eight seconds. It writes its reason to standard error, and ends after at most a second when nobody reads it. The program marks its memory as unreadable to other processes and writes no core dump: it sets its core limit to 0 before it reads its first line.
  - Will read: the environment chooses neither which authorities the program trusts nor where it goes. Before anything else, the program clears `SSL_CERT_FILE`, `SSL_CERT_DIR` and `GODEBUG`.

### The container and the sandbox, in Gleipnir

- **R14** (added), in Gleipnir `gateway/` and Odin `ygg sandbox build`
  - Will read: the image has the gateway's program, the lists and the certificates of the public authorities, and nothing else. Its base is pinned by digest, and its tag is a hash of every input. `ygg sandbox build` builds it, once for all realms. A run never builds or pulls it.
  - Will read: the container has no mount, no published port, no capability, no new privileges, a read-only file system, a user that is not root, a limit on memory that allows for the largest body, a limit on processes, a core limit of 0 (`--ulimit core=0`), and no engine log (`--log-driver none`). Its environment is fixed: nothing of the host's environment goes into it, and no proxy variable. It carries the label `dev.ouroboric.ygg.gateway` with the run's id, and not the label of a sandbox. It joins two networks: the run's internal one, and the engine's default one as its way out. The test compares the whole argument list.
- **R15** (modified), in Gleipnir `docs/architecture.md`, the sandbox
  - Will read: for a spec with `Gateway`, the firewall alone joins the network, as the external network `gateway`, and opens the one port. The check of the compose file allows exactly this network beside the model server's. Before the start, the network must be internal, as the engine says it.
  - Will read: the sandbox's name server answers every listed name itself, from the addresses that the firewall opens, and has no resolver to ask. Only the look-ups of the firewall's own script leave its container, and a rule holds this for all DNS. The gateway's name, the model server's and a service's are answered exactly: its IPv4 addresses, an empty answer for a question of another type, and for a name below one of them the answer of any unlisted name. A container that comes back with another address is found by its name after the firewall's next refresh, which opens the address first. `egress.sh` changes for this alone (T023).
  - Will read: a sandbox with neither field has the files that it has today, byte for byte.
  - Reads now: only the model server's network may be external.
- **R16** (modified), in Gleipnir `docs/architecture.md`, the Claude Code adapter
  - Will read: the adapter takes `Task.Gateway`. It sets `ANTHROPIC_BASE_URL` to the address and `CLAUDE_CODE_OAUTH_TOKEN` to the placeholder, and reads no token. A task without a gateway is refused before the program starts: `claude-code: a session needs the gateway, and this task has none`. The six names that a task may never pass stay refused, and `CLAUDE_CODE_OAUTH_TOKEN` joins them. The adapter names no host for the firewall.
  - Reads now: the list of refused names does not hold `CLAUDE_CODE_OAUTH_TOKEN`. The adapter passes the token to the session, and names `api.anthropic.com`.

### When the pin moves

- **R17** (added), in the yggdrasil umbrella `scripts/ygg-gateway-record.sh` and its page, and in Gleipnir's tests
  - Will read: one script makes the recording. `--stand-in` makes the part with the stand-in, at no cost and with no credential. `--provider` makes the part with the subscription: it takes the token from `--token-command` or from the variable, over a pipe, and prints an estimate first. `--lists FILE` writes the lists from the records of both parts, with their origins, and prints what is new, what is gone, and which session showed each entry. It reads only the requests of the program's own sessions. A request that the script crafted, to test the recorder or a protection, is marked so in its record and gives no entry. No record holds a text, an identifier, a limit's value or a value of a credential.
  - Will read: **who, when and what fails.** The operator who moves the pin runs both parts, on an image built with the new version. The pull request that moves the pin holds the new lists, and a person approves both together. Until the lists name the new version, `TestTheListsNameThePinnedVersion` fails in Gleipnir, so that pull request cannot merge. Nothing else stops: every build in use keeps the old pin and its lists.
  - Will read: when only the part with the stand-in was made, the lists do not load for a new version. An entry with the origin `provider` alone that the new part with the provider did not show again is printed, and stays until a person takes it out.
  - Will read: a full name or an alias is added in the same way at any time, by one short session of each part. A full name that the lists hold already, as what an alias becomes, needs the part with the stand-in alone.

### The gateway in a run, in Odin

- **R18** (added), in Odin `docs/architecture.md`, a new part "Gateway"
  - Will read: a run whose graph has a role that needs a gateway (R3) has one for each `ygg` that works on it. `ygg` starts it before the first sandbox that can hold a session, on an internal network of the run's name, and only then. That network has no IPv6 and holds the gateway alone. `ygg` checks these three as the engine says them, before the first sandbox joins it, and stops the run when one does not hold. It ends the gateway and removes the network when it stops the last sandbox. `ygg` sets its own core limit to 0 before it takes the token, and what it starts after that inherits the limit. A resume first removes what is left. A run with no such role starts none.
  - Will read: only a sandbox that can hold a session gets the gateway: a leaf's, a reviewer's and a scratch one. The sandboxes of a snapshot, a release, a drawing, a grade and a dependency bump do not.
  - Will read: each try of a session has a placeholder and a name of its own, so a late line of one try is never taken for the next one's. `ygg` sends `begin`, waits for `begun`, and starts the session then. It sends `end` when the session is over, whatever way it ended.
  - Will read: before it asks for the token, `ygg` refuses: a role with a model that is not on the lists, with the names it knows; an image that is not there, with `ygg sandbox build`; a realm whose hosts name `api.anthropic.com`; and a service or a model server with the gateway's name.
- **R19** (added), in Odin `docs/architecture.md` §Gateway
  - Will read: how a failed session is judged. The first row that fits decides.

    | What happened | Kind | The run |
    | --- | --- | --- |
    | the gateway reported `rejected`, for any session | fault of the factory | stops at once with every live session, exit code 1 |
    | the session reached its cap on turns, tokens or time, or its silence limit | as today | as today |
    | its last answer was the provider's 403, or a 401 that nothing confirmed | fault of the factory | the sessions beside it go on to their end; then the run stops, exit code 1 |
    | its last answer was the provider's 429, and the header of R20 has a value that does not begin with `allowed` | quota | pauses at once, exit code 4 |
    | its last answer was the provider's 429, and the value begins with `allowed` or there is no header | transient, and quota at the last try | tries again; when the tries are used up it pauses, exit code 4 |
    | its last answer was a refusal of the gateway, but not that of `HEAD /api/hello` | fault of the factory | as for a 403 |
    | the gateway ended while a request of the session was open, or its connection to the provider broke and no later answer of the session followed | transient | tries again; when the tries are used up it stops, exit code 1 |
    | the gateway cannot be started again (R21) | fault of the factory | stops, exit code 1 |
    | nothing of these | what the adapter says | as today |

  - Will read: the last answer is the last one to a request other than `HEAD /api/hello` and `POST /v1/messages/count_tokens`. A refusal or an error of those two gives a warning at most, except that a 401 to the second one is asked about as R12 says. A cut connection is no answer: a session that was cut after the start of a good answer still has that 200 as its last one. `ygg` knows the cut by the `cut` line, and not by the last answer. Only a `cut` that no later answer of the session follows counts as transient. A session that went on after it and then failed did so for its own reason.
  - Will read: no row but the second and the last can spend a loop attempt. A session that succeeded is never judged by this table. A session that sent no request falls to the last row, unless a request with an unknown placeholder came while it ran: then it is a fault of the factory, because the gateway may not know the placeholder.
  - Will read: the message names what was refused, or the provider's status and error type. It never gives the program's own words as the reason, since the program begins them with `Failed to authenticate` for every 403. The message of the first row is the proposal's, and is the only one that says to replace the token. Each message says that the leaf holds the uncommitted work until the resume.
  - Will read: for a refused path, query, field, type, value or model, the message ends: `This build will refuse it again. Do not resume with it: update ygg, or file the line above.` The usual hint to fix the cause and resume is not printed under it. After the update, `ygg run resume` goes on at the same attempt.
  - Will read: a run in which a session was refused something and still succeeded ends with one warning for each thing refused.
- **R20** (modified), in Odin `docs/architecture.md` §Gateway, Jormungandr `jormungandr.go` and `docs/architecture.md`, and Gleipnir `docs/architecture.md`, "failure"
  - Will read: for a session with a gateway, a 429 is judged by the header `anthropic-ratelimit-unified-status` of the provider's last answer, and never by words. A value that does not begin with `allowed` pauses the run at once, whatever it is. With a value that begins with `allowed`, or with no header, the 429 is transient; when its tries are used up, the run pauses too.
  - Will read: the message is `the provider still answers 429 (anthropic-ratelimit-unified-status: <value>)`. It says that a quota is used up only when the value is `rejected`.
  - Will read: the gateway reports the value when it is 1 to 32 lower case letters and `_`. For any other value it reports `allowed` when it begins so, and else `other`. It reports `absent` when there is no header or an empty one.
  - Will read: a pause means that the provider takes no more requests for now, and not always that a quota is used up. `QuotaError` in Jormungandr says `the run waits for the provider: <reason>`. The help text of exit code 4, the line that `ygg` prints at a pause and the README of Odin say the same.
  - Will read: `failure.Classify` reads the words, as gleipnir#100 corrected them, for a session that has no gateway: those of OpenCode and pi. For Claude Code it still judges the last row of R19: a status such as 529 or 402, or a connection that failed inside the sandbox. With no status, `No route to host`, `EHOSTUNREACH` and `ENOTFOUND` are transient, as a refused connection is. Its cases for Claude Code's 429 stay as tests. They decide nothing in a build that has the gateway.
  - Reads now: the words of the session's last event decide for every adapter. A 429 whose tries are used up stops the run with exit code 1, and `QuotaError` says `the provider's quota is used up: <reason>`.
- **R21** (added), in Odin `docs/architecture.md` §Gateway
  - Will read: a gateway that ended while its `ygg` lives is started again at the same address. It gets the token, the addresses and a `begin` for each live session before it says `ready`: `ygg` holds back its beats until these are written, since the gateway listens at the first beat. `ygg` keeps its copy of the token for its life, so no command runs again. Each restart is one line in the terminal and in the gateway log.
  - Will read: `ygg` gives up at the fourth end within ten minutes, at the tenth restart of its life, and after three failed first starts. It ends the live sessions, and the run stops with the proposal's message.
- **R22** (added), in Odin `docs/architecture.md` §Gateway
  - Will read: the run's folder gains `gateway.jsonl`. For each session it holds the counts by path, model and status, the refusals, the header's value of R20, and each restart. A session has at most 200 lines, and then one line that says how many were left out. Of the refusals with no live placeholder, the first 100 of a run are written. After that, one line counts the rest: it is written at most once a minute, and when the gateway ends. The ledger gains nothing.
- **R23** (modified), in Odin `docs/architecture.md`, `ygg doctor` and `ygg run clean`
  - Will read: `ygg doctor` says whether the gateway's image is there. It says for each role that still puts a credential into a session which one it is. It names a gateway container and a gateway network whose `ygg` is gone, and `ygg run clean` removes both. Neither touches those of a live run, or of a run for which it cannot tell.
- **R24** (modified), in Odin, the order of what `ygg` checks at a start
  - Will read: the checks of R18 come after the config and the graph are read, and before a credential's command runs. So nobody is asked to unlock a tool for a run that is refused.

### How a live run is known, in Odin and the scripts

- **R25** (modified), in Odin `internal/lock` and `docs/architecture.md`
  - Will read: who takes a lock writes its process id and that process's start time into the lock file, after it has the lock. The entry is one line, `<pid> <start>`: two decimal numbers with one space between them and a line feed at the end. `<start>` is field 22 of `/proc/<pid>/stat`, in clock ticks since boot. `lock.Take` writes it, and so does `takeLock` of `internal/runclean`. A reader takes these and the kernel's list of locks. The lock is held when a line of the list has the file's device and inode, as today. It is also held when a line has the file's inode and the process id of the file, and that process started at the time in the file.
  - Will read: when the entry matches no line with the file's inode, or there is no entry, the reader looks into `/proc/<pid>/fd` of each such line's process, as today. So an entry that an earlier holder left does no harm when an older `ygg` holds the lock now. Only when a folder of these cannot be read, and no other shows the file, does the reader say that it cannot tell. It says "not held" only when the file is not there, when no line has the inode, or when it could look into each such process and none holds the file. For a long list, the next lines say what this needs.
  - Will read: the kernel gives a long list of locks in pieces of about a page. One reading of it may lack a lock that is held, when another lock is released between two pieces. Neither the same list twice nor a list in one piece shows that nothing is missing. Only a list of at most 2048 bytes, read with a buffer larger than a page, is sure. When a longer list shows no holder, and the entry names a process that lives and started at that time, the reader looks into that process's `/proc/<pid>/fd`: the lock is held when the file is open there, and the reader cannot tell when it cannot look. A process that has ended and was not reaped is not asked, since it holds no lock. Until a reading shows the lock, the reader reads the list again, up to 20 times, also after it could not tell. A later reading that merely lacks the lock does not undo a "cannot tell".
  - Will read: what stays uncertain. For a long list, "not held" rests on the 20 readings when the file has no entry of its holder. That is so for a lock that an older `ygg` took, and in the moment between the lock and its entry. The kernel leaves out a lock whose holder is outside the reader's process id namespace. So a reader in a container cannot see a run on the host, and `ygg run clean` is not for use there on such a project.
  - Reads now: on some file systems, such as btrfs, only `/proc/<pid>/fd` tells.
- **R26** (modified), in Odin `docs/architecture.md`
  - Will read: `lock.Held` goes. Each reader has three answers, and "cannot tell" is never "ended": the search for leftovers stops nothing, `ygg doctor` and `ygg view status` say that they cannot tell, `ygg run retry` refuses for a run that is not done, the renaming of a run refuses, and the dashboard does not start an answer to a gate. None of these three then says that the run is running, or to wait for its end.
  - Will read: what each of the three says when it cannot tell. The dashboard names `ygg run approve <id> <gate>` or `ygg run reject <id> <gate>`, which take the lock itself. The renaming says to try again later, and names no command that starts work. `ygg run retry` names `ygg run resume <id>`, and says that this continues the run when the lock is free, which can start paid sessions. The dashboard and `ygg run retry` add `--project` where the command needs it.
  - Will read: `ygg run retry` looks at the run's lock first. It sends an update for the tracker that the run kept only when that lock is known to be free. When it cannot tell, the update stays for a later command.
  - Will read: `ygg run retry` of a run that is done, with tasks given up, goes on when it cannot tell. It opens the run as today, which takes the lock itself before it changes a leaf or the run, and refuses when the lock is held. `ygg run resume` is no way out there, since it refuses a run that is done.
  - Reads now: `run.Locked` and `bumpRunning` read "cannot tell" as "not held".
- **R27** (modified), in the company umbrella's `ygg-clean.sh` and `ygg-regroup.sh`
  - Will read: `ygg-clean.sh` reads the signal of R25, and skips a project when it cannot tell, with that reason. It follows the same rule for a long list, and reads the list with a buffer that holds all of it, or more than a page. An open lock file alone still speaks for a live run, since it can be the only sign of an older `ygg`. A reader of the entry has the file open for a moment too. So when nothing else speaks for a live run, the script looks again after a moment, and skips the project if the file is still open. `ygg-regroup.sh` refuses, when a leaf is to move, while a process named `ygg` runs whose working folder it cannot read, unless `--force-cwd` is given.

### The documents

- **R29** (modified), in the documents
  - Will read: §6.2, §6.3 and the used-up quota of §12 of the v0 spec, §4.1 of the agent adapters spec, §3.7 of the local models spec, the architecture pages of Gungnir, Gleipnir, Jormungandr and Odin, and the operations page say what this delta says. The operations page gains a part on the gateway: the image to build once, the messages of R19 with what to do for each, and R17 for a move of the pin. `docs/3-using/operations/README.md` says that a realm may not name `api.anthropic.com`.

## Leaves

- engine/gungnir: R2, R3
- engine/gleipnir: R4 to R16, the test of R17, and its part of R20
- engine/jormungandr: its part of R20
- engine/odin: R1, R18 to R26, and the build command of R14
- the yggdrasil umbrella: R17, R29
- the company umbrella: R27

There is no R28. It was the mark on `ygg`, which is now a change of its own, filed in the company's task tracker (the proposal, "What does not change").

## The author's calls, which the founder may overrule

- **The lists have two origins** (R5). The real sessions never thought before a tool call. The dry run of the same script, with the stand-in, showed that the program then sends `thinking` contents back.
- **The five ways out are closed in the program too, and not only by the lists** (R5). An entry that is added by mistake then opens nothing.
- **What the check takes where the records are silent** (R6): the roles, the boolean, the 128, the names with `model`, the marks in a key, and no list of plain strings. These were added while T003 was built. They are not the founder's words.
- **What was added while T004 and T005 were built** (R8 to R11, R13, R14, R18, R19, R21, R22): `begun`, and a session that starts only after it; `ended` for an unknown name; the shapes of the lines; what Go's server answers by itself; the limits on connections and on a head; the wait of 20 or 10 seconds; the beats held back at a restart; a new name for each try; the `cut` line, which counts only when no later answer follows; the 100 lines for refusals with no live placeholder, a number that the founder has not decided; the end when nobody reads the reason; the size of the memory; no proxy and a fixed environment. They are not the founder's words either.
- **What was added while T023 was built** (R15, R20): the name server has no resolver to ask, for any name, and a host with no route or no address is a transient failure.
- **A header that is not on the list is dropped, and not refused** (R7). The proposal says so. A dropped header cannot stop a session, and the provider never sees it.
- **The gateway's own request only counts tokens** (R12). It costs nothing, and a request of this kind with a made-up token was answered 401.
- **A refused `count_tokens` does not decide how a session ended** (R19), and every other refused path does. If a new version sent its messages to another path, each session would be refused there and nothing else would tell why it failed.
- **A 429 pauses in the end, and a 529 stops** (R19). Both need `ygg run resume`, and neither spends an attempt.
- **The limits** (R6, R9, R11, R13, R21, R22): 64 members, 4 requests, 32 MiB, 30 seconds for a check, 64 and 1,024 connections, 8 KiB and 5 seconds for a head, 8 seconds of silence, 10 and 20 seconds for `ended`, 200 lines for a session and 100 for refusals with no live placeholder. The memory rests on two measurements. Three sessions that each held a body of 32 MiB took 207 MiB. With four kinds of body of 32 MiB, each sent four times by each session, the peak was 122 MiB with one session and 288 MiB with three. The proofs saw one request at a time from one session. 32 MiB is what the model gate allows. The proof's silence limit was 5 seconds; T017 tries this one under load.
- **`failure.Classify` keeps its cases for Claude Code's 429** (R20). They cost nothing, and the build before the switch needs them.

- **A proposed decision, which the approval of its pull request accepts: `ygg run retry` of a run that is done goes on when it cannot tell** (R26). The first text of R26 refused every retry then. For such a run no other command could help, and the lock that the retry takes itself is a better answer than the signal. Opening the run takes the run's lock and the project's before anything of the run or a leaf changes. An update for the tracker that the run kept is not sent in this case.

## What stays a risk

- **A plain 429 may cost more time than today.** The program tries for about three minutes by itself, and `ygg` then tries three more times. With a value that begins with `allowed`, the program gives up at once, so a short limit that outlasts about 35 seconds pauses the run.
- **A token that was good once and has expired or was revoked** was not tried. If the provider answers it with 403, the run stops as that row says, and the message does not name the token as the cause.
- **The lists may be too short.** A refused content or field stops a run until a new build. T022 tries what the stand-in can cause; what the provider may add later cannot be tried.
- **An agent can count tokens** on the second path, as often as the provider's own limit allows.
