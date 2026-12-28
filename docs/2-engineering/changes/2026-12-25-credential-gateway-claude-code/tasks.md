---
title: "Claude Code reaches its provider through a gateway tasks"
status: accepted
date: 2026-12-25
related: ["delta.md", "proposal.md"]
---

**Goal:** a Claude Code session holds a placeholder, a gateway outside the sandbox holds the token, and no agent or
model can print it.

**Approach:** the recording becomes a script, and its free part completes the lists. Beside it, every reader of a live
run learns to say "cannot tell". Gungnir gains the fields. Gleipnir gains the gateway as a program that a person can
run by hand, then its place in a sandbox. Odin gains its part while no session uses it. Then one pull request in
Gleipnir and one in Odin switch every session over. A proof with a made-up token runs on a build beside the installed
`ygg`, before the umbrella's pointers move. A real run follows, before the company takes the new version.

**Spec:** [the proposal](proposal.md), [the delta](delta.md) (R1 to R27 and R29), and the
[credential gateway design](../../../1-product/design/2026-12-24-credential-gateway-design.md) §5.2 to §5.5.

**How it is built:** outside the factory, one pull request for each task, in an order that the table below allows. A
task with code writes its named test first and sees it fail on the parent commit. The commands of a leaf are
`go test ./...` and `go vet ./...`, also with `GOWORK=off`; a script's test is the file named in its task.

## Constraints of every task

- **No agent and no model can print the token (R1).** No test, log, message, record or pull request holds a credential.
  An agent that builds a task never has one: it uses a made-up token, which the test makes at its start. A test that
  looks for the made-up token also plants it in one place and finds it there.
- No agent opens a credentials file or prints an environment. Only T018 needs a real token, and a person runs it.
- No test but those named "on a real engine" uses an engine or a network. A stand-in provider listens on `127.0.0.1`
  or on an internal network, and its certificate comes from the test.
- No flag, variable or line of the pipe serves a test. A test build sets a value at link time, as the model gate's does.
- A task states its references as inputs. An agent that lacks one stops and says so, and does not look for it on the
  internet.
- A task that says **guarded** touches a path that a `guardrails.yaml` guards, or a guardrail itself. Its pull request
  says so in its first line, for the person who approves it. No task takes an entry off such a list.
- `sandbox/assets/egress.sh` changes in T023 alone. No task touches Odin's `internal/engine/gates.go` or `land.go`,
  which are guarded. If one turns out to need it, it stops and says so.
- Every top-level test in Odin's `internal/cli`, `internal/run` and `internal/engine` starts with `t.Parallel()` or
  carries `// serial: <why>`.
- A behaviour change carries its lines of the leaf's architecture page in the same pull request.
- Tests on a real engine go through `scripts/ygg-engine.sh`, and remove what they made by name.

## The tasks at a glance

| Task | What it gives | Depends on | Guarded | Needs |
| --- | --- | --- | --- | --- |
| T001 | the recording as a script | nothing | no | an engine |
| T002 | Gungnir's fields | nothing | yes | |
| T003 | the lists and the check of a body | T022 | yes | |
| T004 | the program: pipe, placeholders, life | T003 | yes | |
| T005 | the program: passing, reports, limits, the 401 | T004 | yes | |
| T006 | the image and its start: a gateway to run by hand | T005 | yes | an engine |
| T007 | the sandbox's firewall joins the gateway's network | T002 | yes | an engine |
| T008 | the lock file names its holder | nothing | yes | |
| T009 | no reader calls a live run ended | T008 | no | |
| T010 | the two scripts read the same signal | T008 | no | |
| T011 | Odin starts, feeds and stops a gateway | T002, T006 | no | |
| T012 | Odin judges a failed session by the gateway's report | T011, T020 | no | |
| T013 | `ygg doctor`, `ygg run clean` and `ygg sandbox build` know it | T006, T009 | no | |
| T014 | the adapter takes a placeholder and no token | T002, T003, T006, T007, T011, T012, T013, T023 | no | |
| T015 | **the switch** | T014, T021, T023 | no | |
| T016 | the umbrella's pointers move, with the documents | T017 | no | |
| T017 | the proof with a made-up token, on a build beside the installed one | T015 | no | an engine |
| T018 | the real run, on the same build | T017 | no | **a person, with the real token** |
| T020 | Jormungandr's pause does not claim a used-up quota | nothing | no | |
| T021 | Odin restarts a gateway, gives up, and keeps its log | T011, T012 | no | |
| T022 | the free part completes the lists | T001 | no | an engine |
| T023 | the sandbox's name server answers the listed names exactly | T007 | yes | an engine |

There is no T019. It was the mark on `ygg`, which is now a change of its own, filed in the company's task tracker.

**Merged by 2026-12-27:** T001 to T017 and T020 to T023, and T018, the run by a person, is done. A criterion is ticked
below where a merged test or the proof of T017 shows it. One criterion of T017 stays open, so the change is not yet
`implemented`.

T001, T022, T008, T009 and T010 are useful without the rest: the first two are what a move of the pin needs, and the
others mend what a reader says of a live run today.

**The order of the switch.** Odin takes Gleipnir by its commit, so T014 must not be on Gleipnir's `main` before Odin has
all that it needs from there. T023 is a change of Gleipnir too, so it merges before T014. Between T014 and T015 no other
pull request merges in Gleipnir. From T014 until T017 has passed, no pull request moves the umbrella's pointer of
Gleipnir or Odin: T017 and T018 run on a build whose sources equal the merged leaves, made with `ygg-build.sh --out FILE --beside-path`.
The umbrella's pointers move after T017 has passed (T016). The company's pin of yggdrasil, which is the release, moves
after T018 has passed. It moves only to an umbrella whose Gleipnir has the same `gateway/` and `claudecode/` as the
build of T018, or after T018 was run again. So a list that is too short is found before an operator meets it.

Every pull request needs a person's approval. A guarded one needs that person to read the guarded part.

## Review focus

Inputs that the delta implies and that are most likely to bite. Each has its test in the task named.

1. An empty token, a token with a line break, and a beat that comes first (T004).
2. A placeholder of a session that has ended, with a request still open (T004).
3. A key twice, once written with an escape; a key with another letter case; `container` inside free data and outside
   it (T003).
4. `thinking` contents, a `content` that is a string, and a request that is not streamed (T003, T005).
5. A path with `quota` in it that the gateway refused, and a refused `count_tokens` after a good answer (T012).
6. A second 401 to the same session, and a session that causes 401s on purpose (T005).
7. A 429 with `allowed`, with `allowed_warning`, with no header, and with a value that nobody has seen (T005, T012).
8. A gateway that dies between a request and the report on it (T005, T021).
9. A process id that was given to another process, and an entry that an earlier holder left (T008).
10. Lists for another version than the pinned one, and lists made from a crafted request (T001, T003).
11. `cache_control` on a content where no short session had it (T022).

## credential-gateway-claude-code-T001: the recording is a script

- **Acceptance criteria:**
  - [x] The script has the parts of R17: `--stand-in`, `--provider`, `--lists FILE` and `--clean`. `--provider` with
        no token, an empty, a short and a broken one exits 2, and nothing was sent.
  - [x] With a made-up token, `--stand-in` runs the eleven sessions of the wider recording.
  - [x] `--lists` on the records of 2026-12-25 writes a file that holds every entry of the program's own sessions, by
        path, each with its origin. `thinking` contents are in it. Run twice, it writes the same bytes.
  - [x] The crafted request and the probes in those records give no entry: `fallbacks`, `helper`, `container`,
        `mcp_servers` and a `source.type` of `url` are not in the file, and neither is their path.
  - [x] A record of a session of the program that holds a `source.type` of `url` makes `--lists` print it as a way out,
        exit 1 and write nothing.
  - [x] No record and no output holds the made-up token, a placeholder, a planted text, an identifier or a limit's
        value. The test plants each and finds it when the check is pointed at a file that has it.
  - [x] After `kill -9` of the script, its gateway is gone within 20 seconds, and `--clean` removes the rest by name.
- **Requirement:** R17
- **Named test:** `scripts/tests/ygg-gateway-record.test.sh`, with a fake engine; the sessions themselves are shown by
  the run on a real engine
- **Shown by:** `scripts/ygg-gateway-record.sh --stand-in --out DIR`
- **Layer:** the yggdrasil umbrella (`scripts/`, `scripts/testdata/gateway/`)
- **Size:** M
- **Depends on:** nothing
- **Inputs:** the scripts and the records of the two proofs of 2026-12-25, handed to the task as files; no page of the
  internet

### What the plan says

The proof's scripts are the start: the recorder, the stand-in, the sessions and the summary. The recorder already
decides free data by place and writes no string. It names the session of each request, so a crafted one can be told
from the program's. The records of the wider recording were made with the subscription, and hold names only. They become
test data, so that no one needs to record this version again.

## credential-gateway-claude-code-T002: Gungnir names a gateway for a sandbox and for a session

**Guarded:** `sandbox*.go`.

- **Acceptance criteria:**
  - [x] A spec with `Gateway: {Network, Name, Port}` is valid, also beside `Models`. Each value that `ModelServer`
        refuses is refused, with `gateway` in the message.
  - [x] A gateway with the network or the name of the model server, and a service with the name of either, are
        refused.
  - [x] `fmt.Sprintf` with `%v`, `%+v` and `%#v` on a `Task` with a gateway prints neither the address nor the
        placeholder. So does an error that wraps it.
  - [x] A spec without `Gateway` and a task without one behave as before: the tests of today pass unchanged.
  - [x] `agent.Registry` gives a role's `GatewayNeed`, nil for an adapter without the function, and nil for a local
        model.
- **Requirement:** R2, R3
- **Named test:** `sandbox_gateway_test.go`: `TestGatewayIsValidated`, `TestGatewaySharesNoName`; `agent_test.go`:
  `TestATaskNeverPrintsItsPlaceholder`; `agent/spec_test.go`: `TestGatewayNeed`
- **Shown by:** `go test ./... -run 'Gateway|Placeholder'`
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

```go
// sandbox.go
type Gateway struct {
	Network string
	Name    string
	Port    int
}

// agent.go
// SessionGateway is how one session reaches its provider. It has a String and a GoString that hide both.
type SessionGateway struct{ URL, Placeholder string }

// agent/spec.go
type GatewayNeed struct {
	Provider string   // "anthropic"
	Models   []string // the full names a session of the role may ask for
}

// In Spec; nil for an adapter that uses no gateway.
Gateway func(role schema.Role) (*GatewayNeed, error)
```

## credential-gateway-claude-code-T003: Gleipnir holds the lists and checks a body against them

**Guarded:** the task adds `gateway/**` to `guardrails.yaml`, in its first commit.

- **Acceptance criteria:**
  - [x] Every request of the program's own sessions in both parts of the recording passes, rebuilt from its record with
        made-up texts.
  - [x] Each of these is refused, and the reason names it: another `model`; `fallbacks` with another model; a tool
        with a `model`; `speed`; `service_tier`; an unknown field at the top level, in a message, in a content, in a
        `source`, in a tool and in `output_config`; `Model` beside `model`; an unknown value of `anthropic-beta`.
  - [x] On `count_tokens`, a body with `system`, with `thinking`, with a picture or with a tool's result is refused,
        unless T022 recorded it on that path. A beta value that only `/v1/messages` has is refused there too.
  - [x] Each of the five ways out is refused, in a message and inside a tool's result, on both paths. It is refused
        too when a test puts it on the lists, and `Load` refuses those lists.
  - [x] A tool's input and a tool's schema that hold `model`, `container` and `{"source": {"type": "url"}}` pass.
  - [x] Refused as no such JSON: a key twice, `mod\u0065l` beside `model`, two objects, a list, an empty body, bytes
        that are not UTF-8, and a nesting of 10,000, and of 200 in free data.
  - [x] A key twice inside an unlisted field is refused as that field, with 403. So is a way out inside it, which the
        reason does not name. An object outside free data with 65 members is refused with 403,
        and named as an unlisted field is.
  - [x] The time of a check grows with the size of the body alone: a large body made of unlisted objects that are
        nested or side by side is refused within two seconds.
  - [x] Refused too, as R6 says: another `role`, a `stream` that is no boolean, and outside free data a field such as
        `x_model`, a key with one of `.<>[]`, and a list of plain strings.
  - [x] `content` as a string and as a list, a message with the role `system` and an `output_config`, `stream` true,
        false and absent, and `thinking` contents pass.
  - [x] `Models("sonnet")` gives `claude-sonnet-5-5`, `Models("opus")` gives `claude-opus-5-5`, and
        each full name on the lists gives itself, `claude-sonnet-5` among them. `haiku`, `claude-opus-4-1`,
        `claude-sonnet-5[1m]` and `Sonnet` are errors that name what the lists hold.
  - [x] Lists with an unknown key, a key twice or an entry with no origin do not load. Nor do lists with one of the
        two parts missing, or with a part of another version than `version`. Lists for another version than
        `sandbox.ClaudeCode` fail `TestTheListsNameThePinnedVersion`.
  - [x] Fuzzing for one minute finds no body that the check passes and that `encoding/json` reads with a field that is
        not on the lists.
- **Requirement:** R4, R5, and the body of R6
- **Named test:** `gateway/lists_test.go`: `TestLists`, `TestListsRefuse`, `TestModels`,
  `TestTheListsNameThePinnedVersion`; `gateway/program/check_test.go`: `TestTheRecordingPasses`, `TestABodyIsRefused`,
  `TestTheWaysOutAreClosed`, `TestFreeData`, `TestTheTimeOfACheck`, `FuzzCheck`;
  `gateway/guardrails_test.go`: `TestTheGatewayIsGuarded`
- **Shown by:** `go test ./gateway/...`
- **Layer:** engine/gleipnir
- **Size:** M
- **Depends on:** credential-gateway-claude-code-T022

### What the plan says

The folder is `gateway/`, with `lists/claude-code.json` and `program/`. The program has the standard library only and
is embedded as source, as the model gate is, so the package that starts it and the program share no code. The check
reads the body in place and makes no second copy of it. The way that the recorder writes a place, such as
`messages[].content[]<tool_use>.input`, is the key of the lists.

## credential-gateway-claude-code-T004: the gateway takes the token over a pipe and knows its sessions

**Guarded:** `gateway/**`.

- **Acceptance criteria:**
  - [x] With a good token, addresses and a beat, the program prints `ready` and listens. Before the token, and before
        that beat, it listens on nothing.
  - [x] Added while building: `begun` comes once a request with the placeholder is accepted, and after `ready` for a
        `begin` that came before it. A `begin` with a placeholder that was used, or with a live name, ends the program.
        An `end` of a session that it does not know is answered `ended`.
  - [x] An empty token, one of 19 characters, one with a space, one with a carriage return, a `beat` as the first
        line, a line that is no JSON and a second `token` each end the program with a reason. No output holds the
        value or its length.
  - [x] A request with no placeholder, a wrong one, one that differs in its last character and one of a session that
        has ended gets 401. Its body was never read, and the stand-in counted no request.
  - [x] At `end`, an open request of that session is cut, one of another session goes on, and `ended` comes after both
        facts are true.
  - [x] The program listens on the address of the internal network alone. A connection from an address outside that
        network is closed with no answer.
  - [x] When standard input closes, and when it is silent for eight seconds, the program ends and open requests are
        cut. A test build shortens the time. Added while building: it ends within a few seconds also when nobody reads
        its standard error.
  - [x] On Linux, `/proc/<pid>/mem` of the program cannot be opened by another process of the same user. Its core limit
        is 0 before it reads its first line, also when it was started with no limit and with
        `GOTRACEBACK=crash`.
- **Requirement:** R9, the placeholders and the listening of R10, R13
- **Named test:** `gateway/program/feed_test.go`: `TestFeed`, `TestABadTokenEndsIt`, `TestPlaceholders`,
  `TestEndCutsASession`, `TestItListensOnOneAddress`, `TestSilenceEndsIt`, `TestABeginIsAnswered`,
  `TestItEndsWithAFullStandardError`, `TestItsMemoryIsClosed`
- **Shown by:** `go test ./gateway/program`
- **Layer:** engine/gleipnir
- **Size:** M
- **Depends on:** credential-gateway-claude-code-T003

## credential-gateway-claude-code-T005: the gateway passes a request, reports on it, and confirms a 401

**Guarded:** `gateway/**`.

- **Acceptance criteria:**
  - [x] A good request reaches the stand-in with the token, the same bytes as its body, the headers of the list and no
        other, and the `oauth-` value also when the session left it out. The placeholder is in nothing that the
        stand-in got. `host` is `api.anthropic.com`, also when the session sent another one. `content-type` is
        `application/json`, whatever the session sent in it.
  - [x] A streamed answer arrives piece by piece, one that is not streamed arrives whole, and a compressed one arrives
        as it was sent. The provider's status and headers are unchanged. A redirect is passed and not followed.
  - [x] Every other method, path and query is refused, with an escaped slash, a doubled slash and a dot segment among
        them. `HEAD /api/hello` gets 401 and no `refused` line.
  - [x] Each status of R8 is shown by one case. A name of 200 characters with a line break and an escape sequence is
        cut and made visible in the answer and in the report. A path and a field's name that hold a placeholder show
        `[placeholder]` in its place, also when the cut would fall inside it.
  - [x] The certificate of another name, and one that no known authority signed, end the request. The stand-in got no
        byte of it.
  - [x] The provider's 429 is reported with `rejected`, `allowed`, `allowed_warning` and `absent`. A value with a space
        or of 33 characters is reported as `allowed` when it begins so, and else as `other`.
  - [x] **The 401:** the stand-in answers 401 to one session, twice, and 200 to the gateway's own request: no
        `rejected`. Two sessions get a 401 each and the own request gets 200: no `rejected`. The own request gets 403,
        429, 500 or no answer: no `rejected`. It gets 401: `rejected`, after that one request. Ten 401s in a minute
        cause one own request.
  - [x] A request past a limit is refused before its body is read as JSON: with a body that is no JSON, it gets the
        status of the limit and not 400.
  - [x] A check that takes longer than 30 seconds is ended and the request gets 413, since a second try would be as
        slow. Another session goes on. A test build shortens the time. An ordinary body of 32 MiB takes far less.
  - [x] The fifth request of a session at once, and a body past 32 MiB in all, get 503. A body of 33 MiB gets 413.
        Another session goes on. With each session at its limits, the program's memory stays below the limit that
        `ygg` sets.
  - [x] A broken connection to the stand-in is reported as `cut`, also after a 200, and no status is made up for it.
  - [x] Added while building: one address has at most 64 connections open, and all have 1,024. One past that is closed
        with no answer, and another address still gets in. A head that is too large, or not there after 5 seconds, ends
        the connection.
  - [x] Added while building: the stand-in gets no request of a session after its `ended`. For an unknown name, `ended`
        says `unknown` and holds no counts and no last answer.
  - [x] Added while building: a proxy or an authority that the environment names is not used.
  - [x] After a 429 on `/v1/messages` and then a refused `count_tokens`, `ended` holds the 429. After a 429 and then a
        refused request on an unknown path, it holds the refusal.
- **Requirement:** R6, R7, R8, the dialling of R10, R11, R12, and the reports of R9
- **Named test:** `gateway/program/pass_test.go`: `TestAGoodRequest`, `TestStreams`, `TestPathsAndMethods`,
  `TestRefusals`, `TestTheCertificate`, `TestLimits`, `TestCut`; `gateway/program/reject_test.go`:
  `TestA401IsConfirmed`; `gateway/program/limit_test.go`: `TestTheLimitsOnConnections`, `TestNothingAfterEnded`;
  `gateway/program/env_test.go`: `TestTheEnvironmentNamesNoAuthority`
- **Shown by:** `go test ./gateway/program`
- **Layer:** engine/gleipnir
- **Size:** L
- **Depends on:** credential-gateway-claude-code-T004
- **Inputs:** the provider's page on token counting, for the form of the gateway's own request, and the check of
  2026-12-25 in the proposal's Notes

## credential-gateway-claude-code-T006: a gateway runs in its container, and the pinned program works through it

**Guarded:** `gateway/**`.

- **Acceptance criteria:**
  - [x] The tag changes with each input: the program, the lists, the Containerfile and the base. A base with no digest
        is refused before a pull.
  - [x] The code that starts the gateway shows a reason that the program defines, shows `unknown reason` for any other
        text on its standard error, and keeps 4 KiB of 1 MB.
  - [x] The whole argument list of the start equals the one in the test, with `--ulimit core=0` in it, and the token,
        the placeholder and the addresses in none of it. It gives the program the run's internal network, the port and
        the lists. Its memory limit is 128 MiB, and 128 MiB more for each session that the caller names (R11).
  - [x] Added while T005 was built: the container's environment equals the one in the test. With proxy variables,
        `SSL_CERT_FILE` and `GODEBUG` set where `podman` is called, none of them is in it.
  - [x] Lists that do not load, one with a way out among them, fail the build of the image.
  - [x] Added while T003 was built: `check_test.go` gains the small case of the nesting. A body nested 128 deep in free
        data passes, and one nested 129 deep is refused with 400.
  - [x] On a real engine: the image holds the program, the lists and the certificates, and no shell. The token that
        the test made is not in `podman inspect`, `podman logs`, the container's environment or a host command line,
        and is not in what `podman image save` gives.
  - [x] On a real engine, against the stand-in: a session of the pinned program with a task of three tools completes
        through the gateway. So do a read-only one with `ygg-submit`, one with `thinking`, and one that compacts its
        context. No request but `HEAD /api/hello` was refused.
  - [x] On a real engine: two sessions, whose first requests the stand-in holds open until both are there, both
        complete, each with its own placeholder.
  - [x] From a container on the default network, the gateway's port is closed at both of its addresses.
  - [x] Added while T005 was built: on a real engine, two sandboxes reach the gateway from two addresses, one each.
  - [x] A start on an address that was used before gives the gateway that address again.
- **Requirement:** R14, the standard error of R9, and R1 for the container
- **Named test:** `gateway/start_test.go`: `TestTheArgumentsOfTheStart`, `TestTheTag`, `TestTheReasonOfAnEnd`;
  `gateway/integration_test.go`, with the build tag `sandbox`: `TestBadListsFailTheBuild`,
  `TestGatewayHoldsTheTokenAlone`, `TestThePinnedProgramWorksThroughIt`, `TestTwoSessionsAtOnce`;
  `gateway/program/check_test.go`: `TestFreeData`, the new case
- **Shown by:** `go test ./gateway/...`, and `go test -tags sandbox ./gateway` on a real engine
- **Layer:** engine/gleipnir
- **Size:** L
- **Depends on:** credential-gateway-claude-code-T005

Run on 2026-12-28 on Gleipnir `fb4e209`, the commit that the umbrella pins: `go test -tags sandbox ./gateway` passes on a
real engine, with no test of the engine skipped. CI does not run these tests.

### What the plan says

The stand-in stands in for `api.anthropic.com` through a test build of the program, with the test's own authority.
That build has another tag than the image of a run, and the test shows that `Image()` never names it. After this task
a person can start the gateway by hand with a token of their own.

## credential-gateway-claude-code-T007: a sandbox's firewall joins the gateway's network

**Guarded:** `sandbox/**`.

- **Acceptance criteria:**
  - [x] A spec with `Gateway` gives a compose file in which `fw` alone joins the external network `gateway`, and a
        line `<name> <port>` in the services file. With `Models` too, both networks are there.
  - [x] A spec without it gives the files of `sandbox/testdata`, byte for byte.
  - [x] Refused before the start: the network on `work` or on a service, another external network, another name for
        it, and a network for which the engine says anything but `true`.
  - [x] On a real engine: the work container connects to the gateway's port and to no other port of it, and cannot
        connect to `api.anthropic.com` on port 443, by name or by address.
- **Requirement:** R15
- **Named test:** `sandbox/gateway_test.go`: `TestTheFirewallJoinsTheGateway`, `TestOnlyTheFirewallJoins`,
  `TestTheNetworkIsInternal`; `sandbox/integration_gateway_test.go`: `TestSandboxReachesTheGatewayAlone`
- **Shown by:** `go test ./sandbox`, and the integration test on a real engine
- **Layer:** engine/gleipnir
- **Size:** M
- **Depends on:** credential-gateway-claude-code-T002

## credential-gateway-claude-code-T008: the lock file names the process that holds it

**Guarded:** Odin's `internal/lock/**`.

- **Acceptance criteria:**
  - [x] After `Take`, the file is exactly the line of R25, `<pid> <start>`, also when a longer entry was
        there. After a release and a second `Take` by another process, it holds the second one's.
  - [x] With a fake `/proc` whose `fd` folders cannot be read and a list in which only the inode matches, the lock is
        held, from the file alone.
  - [x] The same with a process id that belongs to a process with another start time: cannot tell, and never "not
        held".
  - [x] **An entry that an earlier holder left,** and a line with the inode of another process whose `fd` can be read:
        held when that process has the file open, and not held when it does not. When its `fd` cannot be read: cannot
        tell.
  - [x] A file with no entry is read as today, through `fd`. When that cannot be read: cannot tell.
  - [x] While `ygg run clean` holds a lock that it took with `takeLock`, the file holds its entry.
  - [x] A list of locks that cannot be opened: cannot tell. A file that is not there, and a short list with no line
        for the inode: not held.
  - [x] An entry with a negative number, with letters, with 1 MB of text or with a line break in it is no entry.
  - [x] A `Take` that fails because the lock is held leaves the file as it was.
  - [x] **A long list of locks.** While another lock is taken and released without a pause, no look at any of 150 held
        locks says "not held". A list that lacks the lock is read again, also when it is the same as before or came
        in one full piece. A short list is read once.
  - [x] With a long list that lacks the lock, and an entry that names a live process: held when that process has the
        file open, and cannot tell when its `fd` cannot be read. A process that ended and was not reaped is not asked.
  - [x] A "cannot tell" of one reading stays when a later reading merely lacks the lock.
  - [x] `Take` refuses a lock file that is a link, or whose folder is one, and writes nothing through it.
  - [x] `Held` is gone, and the module builds.
- **Requirement:** R25
- **Named test:** `internal/lock/lock_test.go`: `TestTheFileNamesItsHolder`, `TestHeldByTheFileAlone`,
  `TestAnotherProcessWithTheSameID`, `TestCannotTell`, `TestAnEntryOfAnEarlierHolder`, `TestABadEntry`,
  `TestAFailedTakeChangesNothing`, `TestEachHeldLockIsSeenWhileOneComesAndGoes`, `TestAListInPiecesIsReadAgain`,
  `TestALongListWithoutTheLockAsksTheEntrysProcess`, `TestTakeFollowsNoLink`;
  `internal/runclean/apply_test.go`: `TestTakeLockNamesItsHolder`
- **Shown by:** `go test ./internal/lock ./internal/runclean`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

`Held` has two callers, `run.Locked` and `bumpRunning`. In this task both call `HeldOrUnknown` and read "cannot tell"
as "held", which stops nothing by mistake. T009 gives each reader its own answer. The start time is the one that
`procStart` in `internal/run/state.go` reads; it moves to `internal/lock`, with the
one function that writes the entry. `takeLock` calls that function, and keeps its own rules on folders and links.

## credential-gateway-claude-code-T009: no command calls a live run ended when it cannot tell

- **Acceptance criteria:**
  - [x] With a signal that cannot be read, for a run whose `run.json` says that it runs: `ygg doctor` and `ygg view
        status` say `cannot tell whether a ygg works on this run`; `ygg run retry` refuses with exit code 2; `ygg run
        clean` and `ygg run rm` of another run of the project stop nothing of it; the dashboard answers a gate with
        that sentence and starts no `ygg`.
  - [x] The same for a bump whose runs lock cannot be read.
  - [x] With that signal, `ygg run retry`, the renaming of a run and the dashboard do not say that the run is running,
        or to wait for its end. The dashboard names `ygg run approve <id> <gate>` or `ygg run reject <id> <gate>`, with
        `--project`, and says that the person's note or reason was not sent. The renaming says to try again later, and
        names no command that starts work. `ygg run retry` of a run that is not done names `ygg run resume <id>`, and
        says that this continues the run when the lock is free, which can start paid sessions.
  - [x] With that signal, `ygg run retry` of a run that is done, with a task given up, goes on to open the run. When
        another process holds the run's lock or the project's, it refuses, and `run.json`, the ledger and each leaf are
        as they were. When both are free, it takes up the task.
  - [x] `ygg run retry` looks at the run's lock first, and sends an update that the run kept for the tracker only when
        that lock is known to be free.
  - [x] `ygg run clean` names what it could not tell, and the run. It names `/proc/locks` only when that list is what it
        could not read.
  - [x] With a signal that can be read, each prints what it prints today. The golden files change in no line.
  - [x] A live run on a real btrfs folder, or a fake of one, is called running by each.
- **Requirement:** R26
- **Named test:** `internal/run/state_test.go`: `TestLockedHasThreeAnswers`; `internal/cli/unknown_lock_test.go`:
  `TestEachCommandSaysItCannotTell`, `TestRetryOfADoneRunTakesTheRealLock`,
  `TestRetryKeepsTheKeptUpdateUntilTheLockIsFree`;
  `internal/graphserve/write_test.go`: `TestNoAnswerWhenItCannotTell`
- **Shown by:** `go test ./internal/run ./internal/cli ./internal/graphserve`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** credential-gateway-claude-code-T008

## credential-gateway-claude-code-T010: the company's two scripts read the same signal

- **Acceptance criteria:**
  - [x] `ygg-clean.sh` skips a project whose lock file names a live process, with a list of locks that shows only the
        inode and an `fd` folder that cannot be read.
  - [x] With an entry that an earlier holder left, it reads the `fd` folders as today.
  - [x] It skips a project when it cannot tell, and the summary names the reason. The other projects are still
        cleaned.
  - [x] It reads a long list of locks by the rule of R25: a list that lacks a held lock once, and shows it at the next
        reading, skips the project. It reads the list with a buffer that holds all of it, or more than a page, and a
        test shows how its reader reads.
  - [x] When only an open lock file speaks for a live run, it looks again after a moment. It skips the project when the
        file is still open, and does not when a reader had it open for that moment alone.
  - [x] `ygg-regroup.sh` refuses, with nothing changed, when a leaf is to move and a process named `ygg` runs whose
        `cwd` cannot be read. With `--force-cwd` it goes on. A run that moves no leaf does not look.
  - [x] The cases of today pass unchanged.
- **Requirement:** R27
- **Named test:** `scripts/tests/ygg-clean.test.sh` and `scripts/tests/ygg-regroup.test.sh`, new cases
- **Shown by:** the two test files
- **Layer:** the company umbrella
- **Size:** S
- **Depends on:** credential-gateway-claude-code-T008

## credential-gateway-claude-code-T011: Odin starts, feeds and stops a gateway

- **Acceptance criteria:**
  - [x] A fake gateway gets, in this order: the token, the addresses, then beats, and a `begin` and an `end` around
        each session. A session starts only after its `begun`, and not before when `begun` comes late.
  - [x] A graph with no role that needs one starts none, and looks up no address.
  - [x] A host for which the look-up gives an IPv6 address first gives the gateway its IPv4 addresses alone. A later
        look-up that fails, or gives no IPv4 address, keeps those of before. A first one that does stops the run before
        a session, with a message that names `api.anthropic.com`.
  - [x] Before the first sandbox joins the run's gateway network, `ygg` asks the engine about it. A network that is not
        internal, one with IPv6, and one that holds a container beside the gateway each stop the run. No sandbox was
        started and no session, and the message names the network and what is wrong with it.
  - [x] Over 1,000 tries, no placeholder and no name comes twice in a `begin`. A placeholder is 128 random bits in
        base64url.
  - [x] `ended` that comes late is waited for. One that never comes is waited for 20 seconds after an `answered` with
        401 to that session, and 10 seconds else.
  - [x] When the run ends, is interrupted or panics, the gateway and its network are removed. A resume first removes
        what a killed `ygg` left.
  - [x] The core limit of `ygg` is 0 before the credential's command runs, and so is that of the gateway's client.
  - [x] No output, no file and no command line of the test holds the token or a placeholder.
- **Requirement:** R18 without the refusals before the token, the address look-up of R10, the waiting of R9, and R1 for
  what Odin writes
- **Named test:** `internal/gateway/gateway_test.go`: `TestTheOrderOfTheLines`, `TestNoGatewayWithoutANeed`,
  `TestTheAddresses`, `TestTheNetworkIsCheckedFirst`, `TestEndedIsWaitedFor`, `TestWhatIsLeftIsRemoved`,
  `TestNoCoreDump`, `TestNothingHoldsTheToken`
- **Shown by:** `go test ./internal/gateway`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** credential-gateway-claude-code-T002, credential-gateway-claude-code-T006

### What the plan says

The package `internal/gateway` stands between `internal/run`, which starts sandboxes, and Gleipnir's `gateway`. No
session uses it before T015: the adapters of this moment name no `GatewayNeed`.

## credential-gateway-claude-code-T012: Odin judges a failed session by the gateway's report

- **Acceptance criteria:**
  - [x] A table test has a case for each row of R19, in its order, with the kind, the exit code and whether a loop
        attempt was spent. The ledger's next `loop_attempt` has the same number after each row that spends none.
  - [x] Two rows that both fit: the first decides. One such case is a cap on tokens with a refusal as the last answer.
  - [x] A 429 with `rejected`, with `other` and with a value that nobody has seen, such as `exceeded`, pauses at the
        first try with exit code 4, also with the words `Server is temporarily limiting requests (not your usage
        limit)`.
  - [x] A 429 with `allowed`, with `allowed_warning` and with `absent` is tried three more times, also with the words
        `You've hit your session limit`. A good answer in between goes on. When the tries are used up, the run pauses
        with exit code 4. When the last try ends on a broken connection, it stops with exit code 1.
  - [x] A session whose last answer is a 200, and whose connection was then cut, is tried again: the `cut` line says so,
        and the last answer does not.
  - [x] Added while T005 was built: a session with a `cut`, then a good answer, then a failure of its own is judged by
        the last row, and is not transient.
  - [x] The message at a pause gives the value, and only that for `rejected` says that a quota is used up. After a
        resume, the next `loop_attempt` has the same number.
  - [x] A refused path that holds `quota` does not pause the run.
  - [x] A refused or failed `count_tokens` after the last answer on `/v1/messages` decides nothing and gives a warning.
        A session whose messages all went to another path, which was refused, is a fault of the factory.
  - [x] After a refusal of a path, query, field, type, value or model, the message ends with the sentence of R19, and no
        line tells the operator to resume without an update. After a 503 for a limit, it does not.
  - [x] A session that was refused something at its start and fails later for its own reason spends an attempt. One
        that succeeds gives a warning.
  - [x] `rejected` ends the sessions beside the one that met it. A 403 does not, and the run stops when they are done:
        with reviewers side by side, and in a fanout with `parallel: 2`.
  - [x] A session with no request and a request with an unknown placeholder while it ran: a fault of the factory.
        Without the second: as today.
  - [x] A session without a gateway is judged by the adapter alone, and the cases of `failure_test.go` pass unchanged.
  - [x] No message holds `Failed to authenticate`.
- **Requirement:** R19, R20
- **Named test:** `internal/engine/gateway_verdict_test.go`: `TestHowAFailedSessionIsJudged`, `TestA429`,
  `TestARejectedTokenEndsEverySession`, `TestA403LetsTheOthersFinish`, `TestARefusalAndASuccess`
- **Shown by:** `go test ./internal/engine -run 'Judged|429|Rejected|403|Refusal'`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** credential-gateway-claude-code-T011, credential-gateway-claude-code-T020

### What the plan says

The judgement is one function that takes the result, the error and the gateway's `ended` report, and gives the result
or a `*gungnir.SessionError`. `session` in `internal/engine/session.go` calls it before `jormungandr.Classify`, so the
retrier and the pause stay as they are. The try function that `session` gives to the retrier already gets
the number of the try. At the last one, `n > r.Setup.Backoff.Retries`, it returns `FailureQuota` in place of
`FailureTransient` for a 429. The task also changes the three places in `internal/cli/cli.go` and the line of the README
that say what exit code 4 means. A fault of the factory is `FailureInfra`, which stops a run with no loop attempt today.
The order of the three is T011, T012, T021: the row of a gateway that cannot be started again is made here, and T021
builds what gives a gateway up.

## credential-gateway-claude-code-T013: the commands of an operator know the gateway

- **Acceptance criteria:**
  - [x] `ygg sandbox build` builds the gateway's image once, also with several realms, and prints its tag.
  - [x] `ygg doctor` says that the image is there, or that it is missing with the command that builds it. It names
        each role whose session still gets a credential, such as `opencode` on OpenRouter.
  - [x] It names a gateway container and a network that a killed `ygg` left, and `ygg run clean` removes both. It
        leaves those of a live run, and those for which it cannot tell.
  - [x] A gateway of another project is reported and left.
- **Requirement:** R23, and the build of R14
- **Named test:** `internal/cli/gateway_test.go`: `TestSandboxBuildBuildsTheGateway`, `TestDoctorAndTheGateway`,
  `TestCleanRemovesAGateway`
- **Shown by:** `go test ./internal/cli -run Gateway`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** credential-gateway-claude-code-T006, credential-gateway-claude-code-T009

### What the plan says

The line of `ygg doctor` on the image is printed only when a role has a `GatewayNeed`, so nothing changes for an
operator before T015. `ygg run rm` removes nothing of a project while a gateway of a run that goes runs, is paused or
cannot be told. `ygg run clean` reads the lock again before a gateway's network goes. The label alone does not decide:
the run is a run id, and the names are `ygg-gateway-<run>-…` and `ygg-gw-<run>`.

## credential-gateway-claude-code-T014: the Claude Code adapter takes a placeholder and no token

- **Acceptance criteria:**
  - [x] The session's command has `ANTHROPIC_BASE_URL` with the address and `CLAUDE_CODE_OAUTH_TOKEN` with the
        placeholder. With a token in the environment that the adapter can read, the token is nowhere in the command.
  - [x] A task without a gateway is refused with the message of R16, and no process started.
  - [x] A task whose list of allowed variables names a variable that begins with `ANTHROPIC_` or `CLAUDE_`,
        `OPENROUTER_API_KEY` or a proxy variable, in either case, is refused.
  - [x] `Hosts` gives none. `Gateway` gives `anthropic` and one full name for `sonnet`, for `opus` and for each full
        name on the lists, and an error that names them for `haiku`.
- **Requirement:** R16, and `Spec.Gateway` of R3
- **Named test:** `claudecode/gateway_test.go`: `TestASessionGetsAPlaceholder`, `TestNoGatewayNoSession`,
  `TestTheModelsOfARole`, `TestTheTokenVariableIsRefused`; the golden files
  of the command change in these two variables alone
- **Shown by:** `go test ./claudecode ./adapters ./contract`
- **Layer:** engine/gleipnir
- **Size:** S
- **Depends on:** credential-gateway-claude-code-T002, credential-gateway-claude-code-T003,
  credential-gateway-claude-code-T006, credential-gateway-claude-code-T007,
  credential-gateway-claude-code-T011, credential-gateway-claude-code-T012,
  credential-gateway-claude-code-T013, credential-gateway-claude-code-T023

### What the plan says

This is the last pull request in Gleipnir before the switch. Odin's `go.mod` moves past it in T015 and not before,
because an Odin without the gateway could start no Claude Code session with it. Whatever Odin still needs from Gleipnir
is merged before it, and between the two no other pull request merges in Gleipnir. The two pull requests are prepared
together and merged one after the other, since a `ygg` built from the newest leaves refuses those sessions in between.
It refuses, and never passes a token.

## credential-gateway-claude-code-T015: the switch: every Claude Code session goes through the gateway

- **Acceptance criteria:**
  - [x] A run with a Claude Code role starts its gateway before its first sandbox. The specs of a leaf's, a reviewer's
        and a scratch sandbox name it. Those of a snapshot, a release, a drawing and a bump do not.
  - [x] No sandbox of such a run has `api.anthropic.com` in its list of hosts.
  - [x] Each refusal of R18 comes with exit code 2, before the credential's command runs: the test's command writes a
        file, and the file is not there.
  - [x] A run with only scripted, OpenCode, pi or local roles starts no gateway, and its sandbox files are those of
        before.
  - [x] A run that an older `ygg` started and that is resumed starts a gateway and goes on.
  - [x] An approval from the dashboard, with no terminal, starts a gateway of its own.
  - [x] The made-up token is in no file of the run's folder, no event and no output after a run that was done, one
        that was refused, one that was killed and one whose provider answers 401.
  - [x] `ygg` sets its core limit to 0 before it asks the holder of the token for it. The test's command writes what
        `ulimit -c` says, and it says 0.
  - [x] What gives the gateway the token returns what the holder gives at that moment, never a value from before. Its
        error quotes nothing that the holder wrote.
  - [x] The gateway is opened after the sandboxes that the run recorded are stopped, and closed at the end of the run,
        at an interrupt and at a panic.
  - [x] It is opened with the most sessions that the graph may run at once, with `gateway.jsonl` in the run's folder as
        its log, with the terminal for its lines, and with the run's own `ygg run resume`, project included.
  - [x] A run whose gateway is given up ends its live sessions and stops with the message of R21.
  - [x] `ygg doctor` prints the lines of R23 for the image and for each credential that a session is still given.
- **Requirement:** R18, R24, R1 for a whole run
- **Named test:** `internal/run/gateway_test.go`: `TestWhichSandboxesGetAGateway`, `TestTheRefusalsComeFirst`,
  `TestARunWithoutOneIsUnchanged`; `internal/cli/gateway_run_test.go`: `TestARunHidesTheToken`,
  `TestAResumeOfAnOlderRun`
- **Shown by:** `go test ./...`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** credential-gateway-claude-code-T014, credential-gateway-claude-code-T021,
  credential-gateway-claude-code-T023

### What the plan says

T011 to T013 and T021 built the parts and no run uses them. This task wires them: it gives `Open` its `Sessions`,
`Log`, `Say` and `Resume`, and makes the package fit the engine's `Gateway`, with `Rejected()` and `GivenUp()`. The
new lines of `ygg doctor` change the output that a test of today pins.

The umbrella's pointers do not move with this pull request (T016). The way back is the build before it. An operator
runs `ygg sandbox build` once after it. The pull request says both in its body, for the release note.

## credential-gateway-claude-code-T016: the umbrella takes the switch, and the documents say what is true

- **Acceptance criteria:**
  - [x] The pointers of Gungnir, Jormungandr, Gleipnir and Odin move together to the commits that T017 proved, or
        commits with the same trees, or later ones on which `ygg-smoke-gateway.sh` was run again and passed. The body
        names the commits and the line `smoke-gateway: PASS`.
  - [x] The body says that an operator runs `ygg sandbox build` once, and that the company's pin of yggdrasil waits for
        T018.
  - [x] Each document of R29 says what the delta says, and none says that a Claude Code session gets a token.
  - [x] The operations page has, for each message of R19, what to do. It says how a move of the pin goes: who records,
        with which command, what it costs, and which test fails until then.
  - [x] The requirements page and the audit brief stay as they are, since the promise is whole only after step 3. The
        pages say that a session of OpenCode or pi on OpenRouter still holds its key.
  - [x] The table of scripts names `ygg-gateway-record.sh`.
- **Requirement:** R29, and the page of R17
- **Named test:** none; the lint of the repository, and `git grep` for `CLAUDE_CODE_OAUTH_TOKEN` and
  `api.anthropic.com` in `docs/2-engineering/specs` and `docs/3-using`, each line read
- **Shown by:** the pull request
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** credential-gateway-claude-code-T017

## credential-gateway-claude-code-T017: the proof on a real engine, with a made-up token

- **Acceptance criteria:**
  - [x] It runs on a `ygg` that `ygg-build.sh --out FILE --beside-path` made, a `ygg` whose sources equal the merged
        ones, file for file. The installed `ygg` and the umbrella's pointers are as before.
  - [x] A scripted session prints its environment, searches the files that it can read and lists the processes. The
        made-up token is not in its output. The case joins `TestSandboxEscapes`.
  - [x] While that run goes and after it, the search of the proposal's second success criterion finds the token
        nowhere but in the place where the test planted it. A process that cannot be read is listed as unread.
        The memory of a process is not searched: R1 says which programs hold the token there.
  - [x] The pinned program does a whole task with tools, reviewers side by side and `ygg-submit` through `ygg` against
        the stand-in.
  - [ ] Each other success criterion of the proposal that needs an engine and no subscription is shown by one line of
        the output, `PASS` or `FAIL` with its name. It stays open for what the list "What no line of the script shows",
        below, still names, and for the four parts named after it.
  - [x] Two runs at once both complete, and neither's placeholder is accepted by the other's gateway.
  - [x] With four busy processes for each processor of the host, a run of five minutes shows no gateway that ended for
        silence. If one does, the eight seconds of R13 are raised, and the criterion of ten seconds after a stopped
        `ygg` with them.
  - [x] A stand-in that answers 429 for ever pauses the run with exit code 4, once with `rejected` and once with no
        header.

Run on 2026-12-27 on a `ygg` built beside the installed one. The second run was on what is merged now: Odin's main
`65dbe5e` has the files of `1132e2c`, and the other commits are the mains themselves. The fifth criterion stays open: the
list below holds success criteria that no line shows.

- With `--long`, on yggdrasil `3102a7c`, Odin `47b8de3`, Gleipnir `fb4e209`, Gungnir `3af2dd6`, Jormungandr `11668bc`
  and Voluspa `d13f22b`: `smoke-gateway: PASS (23 of 23 checks)`.
- Without `--long`, on yggdrasil `aa500c9`, Odin `1132e2c`, Gleipnir `fb4e209`, Gungnir `3af2dd6`, Jormungandr
  `68433cc` and Voluspa `ff1938d`: `smoke-gateway: PASS (22 of 23 checks, 1 skipped)`. The check skipped is that of a
  gateway that ends every four minutes. There was a second run because the umbrella's pins moved after the first, among
  them Odin, where CI's race detector had found that cutting the placeholder changed the gateway's own lists.

On 2026-12-27 the proof got a check in a repository of a project below, and the order of the rounds was this. In both,
Gleipnir is `fb4e209`, Gungnir `3af2dd6`, Jormungandr `68433cc` and Voluspa `ff1938d`, and the script is that of
yggdrasil `1d05214`.

- With `--long`, on Odin `57532e3`: `smoke-gateway: PASS (24 of 24 checks)`, in 2 hours and 4 minutes.
- With `--nested`, on Odin `e7826f6`: `smoke-gateway: PASS (1 of 1 checks)`. That commit makes the new check stricter
  after its review, and changes tests alone. So the new check has passed as it is now, and the other 23 passed on the
  commit before it.

The umbrella pins Odin `a8f5d5b`, which has the files of `e7826f6`.

What surprised: a run waits about 13 minutes at a provider that keeps answering 429 with no pause header. In the check
of the long run for that case, which took 790 seconds, each try of the session lasted about 3 minutes of the program's
own retries before the next try of `ygg`. The checks of a 429 with `allowed`, of a 529 that stays and of an unreachable
provider took about as long. Their tries were not looked into.

What no line of the script shows. The script prints the same list.

- The gateway container's own `/proc`, which is not read.
- Two sessions with a shell at once in one run (a fanout with `parallel` above 1).
- An answer of the provider that repeats the token, which the gateway would pass on unchanged.
- A link that a session leaves where `ygg` reads on the host. The check that there was could not fail, and is gone.
- A service with the gateway's name.
- In a repository of a project below (a check that came later, with cross-repository changes T006): a sandbox with
  services of its realm beside the gateway, and one run with sessions in repositories of two projects.
- A gateway network that is not internal, has IPv6 or holds another container.
- A lock signal that cannot be read on btrfs. The unit tests hide the lock file instead: `ygg doctor`, `ygg run clean`
  and `ygg run rm` then say that they cannot tell, or remove nothing, and leave the gateway.
- A program that crashes before its first request. A unit test with a stand-in gateway shows that it is tried again and
  spends no attempt: `TestHowAFailedSessionIsJudged`.
- The file systems of the firewall's and the gateway's containers.
- The engine's own processes and storage.
- The token in hex, in the escapes of a URL or of JSON, in a compressed file or in two parts, which no search knows.

Four checks of the script leave out a part that the proposal names. A unit test in Odin shows each part:

- That a 401 and a resume leave the attempt's number as it was: `TestHowAFailedSessionIsJudged`.
- That the terminal has one line for the restart of a killed gateway, and the attempt's number stays: `TestARestart` and
  `TestHowAFailedSessionIsJudged`.
- That the message of a 429 with no header says that the header was absent, and that one with `rejected` is not tried
  again: `TestA429`.
- That `ygg doctor` names the gateway's container which a killed `ygg` left, and `ygg run clean` removes it:
  `TestDoctorAndTheGateway` and `TestCleanRemovesAGateway`.

- **Requirement:** R1, R11, R13, R18 to R22
- **Named test:** `internal/cli/sandbox_e2e_test.go`: `TestSandboxEscapes`, a new case;
  `scripts/ygg-smoke-gateway.sh`, with `scripts/tests/ygg-smoke-gateway.test.sh`
- **Shown by:** `scripts/ygg-smoke-gateway.sh`, which ends in `smoke-gateway: PASS`
- **Layer:** engine/odin and the yggdrasil umbrella
- **Size:** L
- **Depends on:** credential-gateway-claude-code-T015

## credential-gateway-claude-code-T018: the real run, by a person

- **Acceptance criteria:**
  - [x] A person runs one whole task with tools and reviewers through `ygg`, with the subscription, on the build of T017
        and before the company's pin of yggdrasil moves. It ends done, and
        `gateway.jsonl` shows no refusal but `HEAD /api/hello`.
  - [x] The person's own shell searches the run's folder for the token with a script that prints only a count. The
        count is 0.
  - [x] The share of tokens read from the cache, in the ledger, is written beside that of an earlier run of a like
        task from before the switch. If it is lower by more than a fifth, the founder is told before the next run.
  - [x] A date and the figures that may be public are in the proposal's Notes. No limit's value is.
- **Requirement:** R1, and the last two success criteria that need the subscription
- **Named test:** none; it is a run
- **Shown by:** the run's id, its `gateway.jsonl` and the note
- **Layer:** the yggdrasil umbrella (the note)
- **Size:** S
- **Depends on:** credential-gateway-claude-code-T017
- **Inputs:** the ledger of a run from before the switch, which the person names

## credential-gateway-claude-code-T020: a pause does not claim that a quota is used up

- **Acceptance criteria:**
  - [x] `(&QuotaError{Reason: "x"}).Error()` is `the run waits for the provider: x`.
  - [x] What the retrier and the loop do with `FailureQuota` is as before: no other test changes.
  - [x] The comments and the architecture page say that the run pauses because the provider takes no more requests for
        now, of which a used-up quota is one case.
- **Requirement:** R20, for Jormungandr
- **Named test:** `jormungandr_test.go`: `TestTheOutcomesSayWhatHappened`, with the new text
- **Shown by:** `go test ./...`
- **Layer:** engine/jormungandr
- **Size:** S
- **Depends on:** nothing

### What the plan says

The type keeps its name, so Odin builds with it unchanged. Its `go.mod` takes the new commit in T012.

## credential-gateway-claude-code-T021: Odin restarts a gateway, gives up in time, and keeps its log

- **Acceptance criteria:**
  - [x] A gateway that ends is started again at the same address, with the live placeholders and with no second run of
        the credential's command. No beat comes before the `begin` of each live session is written. The restart is one
        line in the terminal and in `gateway.jsonl`.
  - [x] The fourth end in ten minutes, the tenth end, and three failed first starts each stop the run with the
        proposal's message, and end the live sessions. The clock is a variable that the test sets.
  - [x] The gateway's container gets 128 MiB, and 128 MiB more for each session that the graph may run at once. `ygg`
        starts no more than that number.
  - [x] Added while T005 was built: 1,000 refusals with no live placeholder give 100 lines, and then lines that count
        the rest, at most one a minute and one when the gateway ends. The founder decided the 100.
  - [x] A session with 1,000 refusals gives 200 lines and one that counts the rest. No line of the file holds the
        token, a placeholder or a header's value but the one of R20.
- **Requirement:** R21, R22, and the memory of R11
- **Named test:** `internal/gateway/restart_test.go`: `TestARestart`, `TestItGivesUp`, `TestTheMemory`;
  `internal/gateway/log_test.go`: `TestTheLog`; `internal/run/gateway_test.go`:
  `TestTheGatewayIsOpenedForTheSessionsAtOnce`
- **Shown by:** `go test ./internal/gateway`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** credential-gateway-claude-code-T011, credential-gateway-claude-code-T012

## credential-gateway-claude-code-T022: the free part of the recording completes the lists

- **Acceptance criteria:**
  - [x] `--stand-in` also runs these: an answer with `thinking`, with `redacted_thinking`, with two tool calls at once,
        and with an empty text; a read of a PDF, of a notebook and of a picture; a tool that fails; a broken stream
        until the program sends its request not streamed; and one refusal of the gateway for each of 400, 408, 413 and
        503.
  - [x] It runs a session of at least 40 turns with tools and `thinking`, and one with two compactions. It runs one with
        every tool for `opus` and one for `claude-sonnet-5`, and a read of a file that is too large for each of the
        three models.
  - [x] It runs a short session for each of the full names `claude-opus-5-5` and `claude-sonnet-5-5`. A name that is
        sent unchanged joins the lists, and one that is not is named as changed.
  - [x] A table in the proposal's Notes gives, for each of these, the fields and types that no other session showed,
        and what the program does after the four statuses. It names every place where `cache_control` was seen, and each
        kind of content where it was not. A content that the program could not be made to send is named there as not
        tried, with what was tried.
  - [x] `--lists` on the records of 2026-12-25 and on the new ones writes a file that holds every entry of both, by
        path.
  - [x] **What stops the work:** the program sends something that needs one of the five ways out, or another model.
        Then T003 does not start, and the founder decides. It did not happen.
- **Requirement:** the lists of R5
- **Named test:** `scripts/tests/ygg-gateway-record.test.sh`, new cases with a fake engine; the sessions themselves are
  shown by the run on a real engine
- **Shown by:** `scripts/ygg-gateway-record.sh --stand-in --out DIR`, and the table
- **Layer:** the yggdrasil umbrella
- **Size:** M
- **Depends on:** credential-gateway-claude-code-T001

## credential-gateway-claude-code-T023: the sandbox's name server answers the listed names exactly

**Guarded:** `sandbox/**`.

- **Acceptance criteria:**
  - [x] On a real engine, in a sandbox with a gateway, a model server and a service: the work container gets the address
        of each of the three names, and connects to the listed port of each.
  - [x] In the same sandbox, a name below each of the three gets the answer that a name on no list gets, for the types
        A, AAAA and TXT. The test compares the two answers, status included.
  - [x] A host of the sandbox's list is answered as before, and so is a name below it.
  - [x] A service that starts late is still waited for. After a refresh, a service with a new address is reached by its
        name.
  - [x] The rules of the firewall and the files of `sandbox/testdata` do not change with gleipnir#102.
- **Requirement:** R15, the name server
- **Named test:** `sandbox/integration_names_test.go`, with the build tag `sandbox`: `TestTheListedNamesAnswerExactly`;
  `sandbox/firewall_test.go`, new cases
- **Shown by:** `go test ./sandbox`, and the integration test on a real engine
- **Layer:** engine/gleipnir
- **Size:** S
- **Depends on:** credential-gateway-claude-code-T007

### What the plan says

The change is in `sandbox/assets/egress.sh` alone. It merges before T014, since no other pull request merges in Gleipnir
between T014 and T015.

Added while building, as gleipnir#105: the name server answers every listed name itself and has no resolver to ask, and
one rule of the firewall lets no DNS out but the look-ups of its own script. `TestTheListedNamesAnswerExactly` shows on
a real engine that no query of the work container leaves the firewall's container. With it, `failure.Classify` takes a
host with no route or no address as a transient failure (R20).
