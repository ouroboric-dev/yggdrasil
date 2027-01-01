---
title: "Every model is reached through a gateway, at an endpoint tasks"
status: implemented
date: 2026-12-29
related: ["proposal.md", "delta.md", "../../../1-product/design/2026-12-29-model-endpoints-design.md", "../2026-12-25-credential-gateway-claude-code/tasks.md", "../2026-12-28-a-run-that-waits/tasks.md"]
---

**Goal:** a graph says which agent and model a step needs, and the operator says where that model is served. Every session reaches its model through the gateway of that endpoint, and holds no credential.

**Approach:** M2 gives the config, the choice for each step and one path in the adapters. M3 makes the gateway's program serve any endpoint. M4 gives a run one gateway for each endpoint, the socket and the money. Everything waits in stacks. A build of the whole passes four checks, and then the stacks merge together.

**Spec:** [the proposal](proposal.md) and [the delta](delta.md), R1 to R40.

**How it is built:** outside the factory. Each task is one commit or a few, with an independent review of its own. The tasks are bundled into 16 pull requests, each one part that can be judged as a whole. A task with code writes its named test first and sees it fail on the parent commit. The commands of a leaf are `go test ./...` and `go vet ./...`, also with `GOWORK=off`. A script's test is the file named in its task. Test names in this plan are new, unless the task says that the test exists. A test that only shows that something of today stays is called a **guard**: it passes on the parent commit too.

The work follows the company's rules for [branches and pull requests](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/pull-requests.md). Agents work in worktrees, never in a person's checkout. The bot pushes, and it opens every pull request. Each title holds a tracker id, and each body follows the skill `pr-description`.

## What has to be true first

| What | Needed by | State on 2027-01-01 |
| --- | --- | --- |
| G2, the gateway for Claude Code | the first line of code | merged, and the run by a person is done; one criterion of its T017 is still open, so that change is not yet `implemented` |
| `a-run-that-waits`, its part in Odin | T009 and T014 | merged |
| `a-run-that-waits` T011, a person's check on a real terminal | T046; best before T014, which changes the same code | **open, also at the switch**: three of its five criteria are met. The two left are on what still runs after a session ends |
| `a-run-that-waits` T012, the umbrella and the company take part B | T046 | done |

The open criterion of G2 is about what its proof shows. It holds up no task here, but it was to be closed or moved to T040 before the switch. Neither was done.

**What is ticked below,** on 2027-01-01: a criterion that a review, a merged test or a run shows. Where a criterion was changed while it was built, the box says so. A box that is not ticked gives the reason. There are five, one in T045 and four in T046. The founder accepted them, and so the change is `implemented`.

## Constraints of every task

- **No agent and no model can print a credential (R1).** No test, log, message, record or pull request holds one. Tests make up their tokens when they start. A test that looks for a made-up token also plants it in one place and finds it there.
- No agent opens a credentials file or prints an environment. Only T019 and T045 need a real credential, and a person runs them.
- No test but those marked "an engine" uses an engine or a network. A stand-in listens on `127.0.0.1` or on an internal network.
- No task touches the operator's running model server. A test that needs a `llama-server` starts one of its own, with its own name.
- No flag, variable or line of the pipe serves a test. A test build sets a value at link time.
- A task that says **guarded** touches a path that a `guardrails.yaml` guards. The first line of its pull request names the guarded paths. No task takes an entry off such a list.
- New code that chooses an address or opens the socket is on the list, in a commit of its own, before its first line (T015, T027, T030).
- No task touches `internal/engine/gates.go` or `land.go` in Odin. If one turns out to need it, it stops and says so.
- Every top-level test in Odin's `internal/cli`, `internal/run` and `internal/engine` starts with `t.Parallel()` or carries `// serial: <why>`.
- A behaviour change carries its lines of the leaf's architecture page in the same task.
- Tests on a real engine go through `scripts/ygg-engine.sh`, and remove what they made by name. CI runs none of them. The agent that moves a stack runs them on a machine with an engine, and writes the result into the ticket.
- Tests may download a small model file, checked by its hash (the founder, 2026-12-31): the tiny one first, a larger one only if that fails. The file and the image of a `llama-server` that runs without a graphics card are named by hash and by digest, in one file (T018). T040 uses the same.
- A size of L is a warning: the task is more than one commit, split along its boxes. Each commit builds and passes its tests.

## The tasks at a glance

| Task | What it gives | Leaf | Depends on | Guarded | Needs | Pull request |
| --- | --- | --- | --- | --- | --- | --- |
| **M2** | | | | | | |
| T001 | endpoints and the facts of a model | Gungnir | nothing | yes | | PR2 |
| T002 | `serve`, `replace` and the run file | Gungnir | T001 | yes | | PR2 |
| T003 | the graph's `roles`, kept in the run's copy | Gungnir | T001 | yes | | PR2 |
| T004 | what an adapter is given and says | Gungnir | T001 | yes | | PR3 |
| T005 | the two tables of facts | Gleipnir | nothing | no | | PR4 |
| T006 | one path in OpenCode | Gleipnir | T004, T005 | yes, tests | | PR4 |
| T007 | one path in pi | Gleipnir | T004, T005 | no | | PR4 |
| T008 | both pinned programs send what we say | Gleipnir | T006, T007 | no | an engine | PR4 |
| T009 | Odin reads endpoints and their credentials | Odin | T001 to T007 | no | | PR8 |
| T010 | the agent, model and effort of each step | Odin | T009 | no | | PR8 |
| T011 | the place of each step | Odin | T010 | no | | PR8 |
| T012 | the table and `--dry-run` | Odin | T011 | no | | PR8 |
| T013 | a run keeps and uses the choice of each step | Odin | T011, T036 | no | | PR9 |
| T014 | a resume and a waiting run keep the places | Odin | T013 | no | | PR9 |
| T015 | `ygg endpoint models` | Odin | T009 | gains a guard | | PR9 |
| T016 | `ygg doctor` checks endpoints | Odin | T015 | no | | PR9 |
| **M3** | | | | | | |
| T017 | the recording script knows both programs | yggdrasil | T008 | no | an engine | PR1 |
| T018 | the free recordings | yggdrasil | T017 | no | an engine, a small model file | PR1 |
| T019 | the short paid recording | yggdrasil | T018 | no | **a person, money** | PR1 |
| T020 | the gateway serves one endpoint of any kind | Gleipnir | T008 | yes | | PR5 |
| T021 | the path of `openai` and its check | Gleipnir | T020 | yes | | PR5 |
| T022 | the lists of `openai` | Gleipnir | T019, T021, T025 | yes | | PR6 |
| T023 | the answer: whole, plain and without the credential | Gleipnir | T021 | yes | | PR6 |
| T024 | the reports: tokens, cost and signed reasoning | Gleipnir | T023 | yes | | PR6 |
| T025 | the small request | Gleipnir | T024 | yes | | PR6 |
| T026 | a sandbox names a list of gateways | Gungnir | T004 | yes | | PR3 |
| T027 | Odin looks up an endpoint's address | Odin | T014, T025 | gains a guard | | PR10 |
| **M4** | | | | | | |
| T028 | the container: a mount or two networks | Gleipnir | T025 | yes | an engine | PR7 |
| T029 | the firewall reaches several gateways | Gleipnir | T026, T028 | yes | an engine | PR7 |
| T030 | the socket | Odin | T027 | gains a guard | | PR10 |
| T031 | one gateway for each endpoint | Odin | T022, T028, T029, T030 | yes | | PR10 |
| T032 | refused addresses, several models and silence | Odin | T031 | no | | PR10 |
| T033 | the small requests before the first session | Odin | T031 | yes | | PR11 |
| T034 | the table of failures for `openai` | Odin | T031 | no | | PR11 |
| T035 | signed reasoning ends one session | Odin | T033, T034 | yes | | PR11 |
| T036 | the ledger's fields | Gungnir | T004 | yes | | PR3 |
| T037 | money by endpoint | Odin | T031, T036 | no | | PR12 |
| T038 | the ledger's lines and the views | Odin | T037 | no | | PR12 |
| T039 | `ygg doctor` at the switch | Odin | T032 | no | | PR12 |
| T040 | the smoke tests, one with no graphics card | yggdrasil | T018, T033, T035, T038, T039 | no | an engine, a small model file | PR13, one commit in PR12 |
| T041 | this umbrella's scripts that write a config | yggdrasil | T012 | no | | PR13 |
| T042 | the company's scripts that write a config | ouroboric | T012, T038 | no | | PR14 |
| T043 | the specs | yggdrasil | T039 | no | | PR13 |
| T044 | the designs, the pages and the notes | yggdrasil, ouroboric | T039 | no | | PR13, PR14 |
| T045 | the runs by a person | yggdrasil | T040 | no | **a person, money** | its note in PR15 |
| T046 | **the switch** | all | T041 to T045 | the merges | **a person** | PR15, PR16 |

## What can go side by side

- **At the start:** Gungnir's T001 and Gleipnir's T005. Then T002, T003 and T004, whose files are apart but for the schema of the config, and T036 after T004.
- **After T004:** OpenCode (T006) beside pi (T007).
- **After T009:** `ygg endpoint models` (T015) beside the choice and the place (T010 to T014).
- **M3 beside the rest of M2 in Odin:** the recordings (T017 to T019) and the program (T020, T021, T023 to T025) need T008 and nothing of Odin. T027 needs Odin's M2. T021 is built on crafted lists, so it does not wait for the paid recording. Only T022 does. Its lists for an own endpoint need the free records alone.
- **In M4:** T028 beside T030. After T031, T032 to T034 and T037 touch different files.
- **At the end:** T041, T042, T043 and T044.

Side by side is about the work. In one repository the commits still stand in one line, in the order below.

## The pull requests

| Pull request | Repository | What a reader judges | Tasks, in the order of the commits | Guarded paths |
| --- | --- | --- | --- | --- |
| PR1 | yggdrasil | the recording script and its records | T017, T018, T019 | none |
| PR2 | Gungnir | the config, the run file and the graph's roles | T001, T002, T003 | `schema/**` |
| PR3 | Gungnir | what an adapter, a sandbox and the ledger may say | T004, T036, T026 | `schema/**`, `sandbox*.go` |
| PR4 | Gleipnir | what OpenCode and pi send | T005, T006, T007, T008 | `sandbox/**`, tests alone |
| PR5 | Gleipnir | the gateway: where it goes, and how a request is checked | T020, T021 | `gateway/**` |
| PR6 | Gleipnir | the gateway: the answer, the reports, the small request and the lists | T023, T024, T025, T022 | `gateway/**` |
| PR7 | Gleipnir | the gateway's container and the firewall | T028, T029 | `gateway/**`, `sandbox/**` |
| PR8 | Odin | the config, the choice, the place and the table | T009, T010, T011, T012 | none |
| PR9 | Odin | the choice kept for each step, and the two commands | T013, T014, T015, T016 | `guardrails.yaml` gains `internal/endpoint/**` |
| PR10 | Odin | the address, the socket and the gateways of a run | T027, T030, T031, T032 | `guardrails.yaml` gains `internal/gateway/**` and `internal/relay/**` |
| PR11 | Odin | the small requests, and how a session fails | T033, T034, T035 | `internal/gateway/**`, by then |
| PR12 | Odin | money, ledger and `ygg doctor` | T037, T038, T039, and the cases of `TestGatewaySmoke` of T040 | none |
| PR13 | yggdrasil | what an operator runs and reads | T041, T043, T040, T044 | none |
| PR14 | ouroboric | the company's scripts and pages | T042, its part of T044 | none |
| PR15 | yggdrasil | the three pointers, and the note of T045 | T046 | none |
| PR16 | ouroboric | the pin of yggdrasil | T046 | none |

**Those that may be too large to read,** and where each is cut if its reader asks for it:

- **PR2:** before T003. The graph's roles then stand alone.
- **PR8:** after T009, which turns the old config into the new one in many files.
- **PR9:** before T015. The two commands then stand alone, with the only guarded path of it.
- **PR10:** after T030. The address and the socket come first, then the gateways of a run. This is the one to cut first, since a guarded part should be read without haste.
- **PR13:** before T043. The specs and pages then stand alone.

**Why the lists come last in PR6.** The gateway starts for a kind of endpoint only when it has a list for it. So no commit serves a kind whose answers are not yet searched for the credential, and the head of each pull request is safe by itself. A test of the credential in an answer runs at each head.

**Where a guard is added,** the body of the pull request names the commit that adds it, and that it stands before the code (PR9, PR10).

**Where a guarded path meets other work.** PR10 also has code in `internal/run` and `internal/engine` that is not guarded. It cannot be read apart: it decides which credential goes to which gateway. PR9 has one small guarded folder, and PR11 changes one guarded file for T033 and T035. Each says so.

## The stacks and the order of the merges

| Repository | Its stack, bottom to top |
| --- | --- |
| Gungnir | PR2, PR3 |
| Gleipnir | PR4, PR5, PR6, PR7 |
| Odin | PR8, PR9, PR10, PR11, PR12 |
| yggdrasil | PR1 alone and early; PR13, PR15 |
| ouroboric | PR14, PR16 |

**How `main` stays usable.** Odin takes Gungnir and Gleipnir by commit in its `go.mod`, and Gleipnir takes Gungnir so. Nothing of the stacks merges before the switch, with one exception. PR1 merges when its records are whole, since no `ygg` reads the script or its records. The umbrella's pointers move as they do today, to commits of `main`. So a repair of today's `ygg` lands on `main` and is released as ever, until the stacks are opened.

**Between the repositories.** A stack that needs another one pins a pushed commit of that branch in its `go.mod`. In T009 to T030 an OpenCode or pi session cannot run through Odin, because the adapter refuses a task without a gateway. Odin's tests of such sessions use the stand-in of `internal/gatewayfake`. No build from between is given to an operator.

**While the stacks are built** they are pushed branches to read, and not yet pull requests. Where stacks are on, `pr-open.sh` refuses a pull request on `main` while another one of the repository is open. An open stack would so stop each repair for weeks.

- Before the first branch, `scripts/pr-stack.sh check` says for each of the five repositories that stacks are on. It did on 2026-12-31.
- The commits are kept on the `dev` branch of each repository, which is never pushed. The branches of PR2 to PR14 are cut from it. The bot pushes them, and rewrites them with a lease as long as no pull request is open.
- CI runs on pull requests alone. Until then the agent runs its commands for each branch, in each leaf with `GOWORK=off`: `gofmt -l .`, `go vet ./...`, `go test -race ./...`, `govulncheck` at the version that CI names, and `pre-commit run --all-files`. Odin's tests also get `ODIN_NODE_REQUIRED` with the version of its CI, or those that need Node skip.
- After a merge to a leaf's `main` that touches a file of its stack, the stack is rebased within the day. Without one, it is rebased once a week.
- The order of a move is Gungnir, Gleipnir, Odin, and then a branch of the umbrella whose pointers name the tops of the stacks. There `make test` and the smoke tests with stand-ins run, and the engine tests of T008, T028 and T029. This is the build of the whole. Voluspa's graphs are resolved there with the new Gungnir (T003).
- When the pin of OpenCode or pi moves on `main`, T008 runs again and the lists are recorded again (T018, T019) before the switch. The paid part of T019 needs a person. Until its records are there, the gateway does not start for that version at `openrouter`.
- T022 waits for the paid recording. PR6 and PR7 are built meanwhile. Its commits join PR6 at the top, and PR7 is then rebased.
- A person can read each branch as soon as its tasks are done, the guarded ones first. Nobody approves yet.

**How an approval stays valid.**

1. All stacks are rebased on their `main` for the last time. Each pin in a `go.mod` then names the commit of the same task as before, at its new hash. Only the top of each stack pins the tops of the stacks below.
2. PR2 to PR14 are opened. Those of one leaf are linked as a stack, which turns auto-merge off. The branches `endpoints-checked` are pushed. CI passes on every pull request. From here no other pull request merges in the five repositories.
3. One build is made of these tops. `make test` in the umbrella and T040 pass on it, and T045 is run on it. This settles the four conditions of the switch.
4. The person is given a `git range-diff` for each pull request, from the branch that they read to the one that is open. Auto-merge is seen to be off on PR2 to PR12, and then the approvals of these begin. From here nothing is pushed to PR2 to PR14.
5. PR13 and PR14 are not approved yet. Each is alone until the switch, a stack has at least two, and `pr-open.sh` armed auto-merge on them. An approval would merge them before Gungnir.

**When something changes after that,** the approvals stop.

- **A reader finds a fault.** The pull request with the fault and those above it are opened again from new branches, since a branch with approvals is never rewritten. So is each stack whose pins move with it. It begins again at step 2, and `endpoints-checked` moves with it.
- **A repair has to merge on a `main`.** Everything begins again at step 1.
- T040 runs again as a whole. T045 is run again where the change touches what it showed. The pull request says which part and why.

**The order at the switch** (T046). Each stack is merged once, at its top.

1. Gungnir: PR2 and PR3. Its merged `main` is compared with the checked build, file for file.
2. Gleipnir: PR4 to PR7, only when Gungnir is equal. It is compared in the same way.
3. Odin: PR8 to PR12, only when Gleipnir is equal, and compared too.
4. yggdrasil: PR15 is opened on the branch of PR13 and linked with it. Auto-merge is seen to be off on both. Both are approved, and merged at PR15.
5. ouroboric: PR16 is opened on the branch of PR14, and the pair goes the same way.

So each script for the new config reaches a `main` together with the `ygg` that knows it. PR15 can pass its checks at step 4, since the commits that it points to are on the leaves' `main` by then: its CI runs the lint and `make test` at the new pointers, and `make test` has passed on the same files in the checked build. CI of ouroboric runs the lint alone.

**Nobody runs `make sync` until PR15 has merged.** It would bring the new leaves into a checkout whose umbrella does not fit them.

**What can only be made during the switch** is PR15 and PR16, because they name commits that the merges create. Each only moves pointers or a pin, and PR15 also adds the note of T045.

**The pins in `go.mod` do not wait for the merges.** Gleipnir and Odin merge with pins to the checked commits, whose content is that of the merged `main`. `ygg-build.sh` builds with `go.work`, so the code comes from the submodules and not from these pins. But Go still has to find each pinned commit: without it, that build stops too, with `unknown revision`. A branch is deleted when its pull request merges, and Go then no longer finds a commit that only that branch had: a trial on 2026-12-31 failed. It found one that another branch still named. So the bot pushes a second branch, `endpoints-checked`, at the top of Gungnir's and of Gleipnir's stack, with no pull request. The pins of the commits below the top are on it too. No merge starts before a fresh clone of Gleipnir and one of Odin, each with an empty module cache and `GOWORK=off`, have built from it. It is also checked that each pinned commit is on that branch, since the other branches still exist at that time and would hide a mistake. So an operator's build after the merge needs `endpoints-checked` too. A ticket that is filed at the switch moves the pins of Gleipnir and Odin to commits of `main`, and then the pointers here and the company's pin. The branch stays until all of that is merged. Then the bot deletes it, as the last step of that ticket.

If a stack cannot merge, those already merged stay. No pointer has moved, so an operator's `ygg` is as before.

## The steps of a person

| Step | Task | What it costs or needs |
| --- | --- | --- |
| Start the paid recording | T019 | a key for OpenRouter that has a dollar limit of its own; the script prints an estimate first and stops at 1 dollar. The paid proof, with 88 requests, cost 0.0127 dollars |
| Start it again when the pin of OpenCode or pi moves before the switch | T019 | the same, for the program that moved |
| Check a run that waits on a real terminal | `a-run-that-waits` T011 | no money |
| Run one graph with Claude Code, a model on OpenRouter and a local server | T045 | the subscription, some cents to a few dollars under a cap for the run, and the local server with its graphics card |
| Start a run while the local model is **not** loaded | T045 | the local server, stopped or with its model unloaded by the person; minutes of waiting |
| End or finish every waiting or paused run | T046 | the operator's decision for each run |
| Approve and merge PR1 | T019 | after the paid recording, long before the switch; it is opened only then |
| Read the branches of PR2 to PR14 | from the first one on | 13 in five repositories; PR2, PR3, PR4, PR5, PR6, PR7, PR9, PR10 and PR11 have guarded paths; no approval yet |
| Approve PR2 to PR12 | T046 | after the four conditions are met, on the build that was checked, with a `git range-diff` for each |
| Merge the three leaves in their order, then approve and merge PR13 with PR15, and PR14 with PR16 | T046 | one sitting; an agent compares each leaf before the next one merges. No `make sync` until PR15 has merged |
| Move the config to `endpoints` | T046 | `ygg doctor` prints the lines; the person writes them, since they name credentials |
| Build the images | T046 | `ygg sandbox build --all` with the new `ygg`; time and disk, no money |
| Wanted, no condition: a paid session with a model that signs its reasoning | after T045 | a key that can reach such a model |

## Review focus

Inputs that the delta implies and that are most likely to bite. Each has its test in the task named.

1. Two included graphs that both have a `reviewer`, with different models, and a third that is silent (T003, T010).
2. A graph without `roles`: its flat copy and hash are byte for byte those of today (T003).
3. A role whose effort is `off` where the model lists `low` alone, lists only `off`, or lists nothing (T001, T010).
4. A step that may be skipped and has no place, and two such steps at once (T011).
5. A run from before the switch, resumed; an endpoint renamed between a stop and the answer (T014).
6. A name that leads to `127.0.0.1` only at the second lookup, and an IPv6 or mapped address (T027).
7. An error inside a stream that began with 200; a stream without `[DONE]`; a proper end of the connection after half an answer (T023, T034).
8. The credential split between two pieces of an answer, and in an escaped string (T023).
9. A session that succeeded and then had signed reasoning in its last answer (T035).
10. A server that reports a cost of 0 on a paid own endpoint (T037).
11. `kill -9` of `ygg` with a socket in use, and then a resume (T030, T031).
12. Two endpoints at one server, and two runs at one server (T031, T032).

## M2: the model and its place are two things

### model-endpoints-T001: Gungnir knows endpoints and the facts of a model

- **Acceptance criteria:**
  - [x] `endpoints` parses with each field and default of the design's §5.1. An unknown key, and each address that R2 names, is refused with the key's path.
  - [x] One table in Gungnir holds the two known endpoints. `url`, `api`, `paid` and `private` are refused on them, and so is an own endpoint at one of their addresses, in any letter case and with the port written out.
  - [x] `as` is refused when it is an address, and only then (R3). `amazon.nova-pro-v1:0`, `mistral:2409` and the path of a file are names. The ledger's check (T036) is the same function.
  - [x] A model without `context` or `output` is refused, and so is a paid one without a `price` above 0 for input and output. A missing price for cached tokens reads as the input price. `models` on `claude` is refused.
  - [x] The effort of a role at a model is one function: the role's word, the highest that is listed, `off` when nothing else is, or none. A word that is not listed is refused.
  - [x] `credentials`, `models` and a role's `price` and `images` are refused when a config is parsed, with the lines that take their place. The Go names stay until T004, since `agent/` uses them. A second reader, named for old runs, still takes them.
  - [x] An entry of `roles` holds an agent and a model together, or neither. `options` without them are refused. `roles` may be empty or absent.
  - [x] No message prints a value that stands where a variable, a command or a secret belongs: it names the key.
  - [x] A `usd` cap is needed when an endpoint that a run may use is paid.
- **Requirement:** R2, R3, R4
- **Named test:** `schema/endpoints_test.go`: `TestAnEndpoint`, `TestAKnownEndpointCannotBeBent`, `TestTheFactsOfAModel`, `TestTheEffortOfARole`, `TestAnOldBlockIsRefused`
- **Files:** `schema/endpoints.go` (new), `schema/factory.go`, `schema/factory.schema.json`; the tests `factory_local_test.go` and `factory_credentials_test.go`
- **Shown by:** `go test ./schema/...`
- **Layer:** engine/gungnir
- **Guarded:** `schema/**`
- **Size:** L
- **Depends on:** nothing

### model-endpoints-T002: Gungnir knows `serve`, `replace` and the run file

- **Acceptance criteria:**
  - [x] `serve` in the config holds `default` alone. A run file holds `default` and `steps`, and nothing else.
  - [x] `replace.<graph>.<role>` needs an agent and a model, and may hold an effort.
  - [x] An endpoint that the config lacks is refused by name, in all three.
  - [x] A pack that holds `endpoints`, `serve` or `replace` is refused.
- **Requirement:** R2, R6, R7
- **Named test:** `schema/serve_test.go`: `TestARunFile`, `TestTheStandingChoiceHasNoSteps`, `TestReplaceIsWhole`; `schema/pack_test.go`: a new case for the three keys
- **Files:** `schema/serve.go` (new), `schema/run-file.schema.json` (new), `schema/factory.go`, `schema/factory.schema.json`, `schema/pack.go`
- **Shown by:** `go test ./schema/...`
- **Layer:** engine/gungnir
- **Guarded:** `schema/**`
- **Size:** M
- **Depends on:** model-endpoints-T001

### model-endpoints-T003: a graph says which agent and model a role has

- **Acceptance criteria:**
  - [x] A graph of a library and one of a graph pack may hold `roles`, each with an agent, a model and an effort. A role that no step of the graph uses is refused. A model's name with a place in it, such as `openrouter/`, is refused.
  - [x] `Pack.Roles` and its part of `pack.schema.json` are gone, so a realm's pack that holds `roles` is refused.
  - [x] The resolver writes the choice at each node and each reviewer of the run's flat graph, with the graph that made it. Two included graphs with a `reviewer` of different models keep both. Where an included graph is silent, the nearest graph around it that speaks answers.
  - [x] A graph with no `roles` gives a flat graph and a hash that are byte for byte those of today. In Gungnir, fixtures with a fixed hash hold it. For every graph of Voluspa, the build of the whole holds it. On 2027-01-01 each of the seven graphs of Voluspa that can be run gave the same bytes with the Gungnir of before and with the merged one.
  - [x] A graph that a person wrote may not hold the choice at a node.
- **Requirement:** R5
- **Named test:** `process/roles_test.go`: `TestEachGraphsChoiceHoldsForItsOwnSteps`, `TestASilentGraphIsAnsweredByTheOneAroundIt`, `TestAGraphWithoutRolesIsUnchanged` (a guard, with fixtures whose hash is made on the parent commit); `schema/graph_test.go`: `TestRolesOfAGraph`; `schema/pack_test.go`: `TestAPackHoldsNoRoles`
- **Files:** `schema/graph.go`, `schema/graph_part.go`, their two JSON schemas, `schema/pack.go`, `schema/pack.schema.json`, `process/process.go`, `process/expand.go`, `process/include.go`, `process/testdata/roles/` (new)
- **Shown by:** `go test ./schema/... ./process/...`
- **Layer:** engine/gungnir
- **Guarded:** `schema/**`
- **Size:** L
- **Depends on:** model-endpoints-T001

#### What the plan says

The names of roles repeat across graphs, so one map for the flat graph cannot hold them. The choice stands at the node and at the reviewer. The flat graph keeps the number of its schema: the new field is only written when a graph chose, and `encodeGraph` leaves out what is empty. The number 3 already means a graph with parts.

### model-endpoints-T004: Gungnir says what an adapter is given and what it says of itself

- **Acceptance criteria:**
  - [x] An adapter is made from the agent's settings and one place: the kind of the endpoint, the endpoint's own name for the model, context, output, images, efforts and the effort.
  - [x] An adapter says which protocol it speaks and which program it runs. It no longer says whether it is paid or runs local models, and it names no host.
  - [x] One function makes an adapter: it checks the place and then calls `New`. Odin and the tests of the adapters call nothing else. It refuses an unknown kind, an empty model for a program with a protocol, a place for one that needs none, listed efforts with none chosen, and a chosen effort that is not listed. A chosen effort of "" means that none is sent.
  - [x] A task carries the gateway's address and placeholder, as today, for every adapter.
  - [x] A usage can say that its cost came from the gateway.
  - [x] The Go names that T001 left without a use are gone: a role's price and images, and the functions on local and paid models. The model list and its parser stay until M6, for `ygg models`.
  - [x] The scripted adapter says that it needs no place.
- **Requirement:** R10
- **Named test:** `agent/spec_test.go`: `TestAnAdapterIsMadeForAPlace`, `TestMakeChecksThePlace`; `usage_billed_test.go`: `TestAUsageSaysThatItsCostCameFromTheGateway`
- **Files:** `agent.go`, `event.go`, `agent/spec.go`, `agent/local.go` (removed), `schema/factory.go`, `schema/{adapters,models}.go`, `schema/run-view.schema.json`, `schema/schematest`, `docs/architecture.md`; the tests of these, and `schema/factory_local_test.go` (removed)
- **Shown by:** `go test ./...`
- **Layer:** engine/gungnir
- **Guarded:** `schema/**`
- **Size:** M
- **Depends on:** model-endpoints-T001

### model-endpoints-T005: the two tables of facts

- **Acceptance criteria:**
  - [x] The first table gives the maker from the endpoint's own name: the part before the `/`, else the start of the name. It holds two facts: DeepSeek wants reasoning in every earlier answer, and Claude wants marks for its cache. With no maker shown, it gives none.
  - [x] The second table gives, for each of OpenCode's two packages, the models for which OpenCode adds an effort, and the name of that field.
  - [x] Each row of the second table names the recording or the proof that showed it.
- **Requirement:** R11, R12
- **Named test:** `modelfacts/modelfacts_test.go`: `TestTheMaker`, `TestWhereOpenCodeAddsAnEffort`
- **Files:** `modelfacts/modelfacts.go` (new)
- **Shown by:** `go test ./modelfacts`
- **Layer:** engine/gleipnir
- **Size:** S
- **Depends on:** nothing

### model-endpoints-T006: OpenCode has one path

- **Acceptance criteria:**
  - [x] The config that the program gets names one provider, with a fixed name of ours, the gateway's address, the placeholder and the endpoint's name for the model. The package is `@openrouter/ai-sdk-provider` for `openrouter` and `@ai-sdk/openai-compatible` for an own endpoint.
  - [x] A task without a gateway is refused before the program starts. No task passes `OPENROUTER_API_KEY` or a proxy variable.
  - [x] The effort is sent once, in the spelling of the endpoint, and `off` as `none`. `variants` are off and the request for a title is off. Where the table of T005 says so, the field that OpenCode adds holds the same word.
  - [x] A session reports its tokens and no cost, and one with tokens and no cost is not refused. The gateway counts the money (T037).
  - [x] A model of that table whose entry lists no `efforts` is refused, and the message asks for them.
  - [x] The strict settings are sent to `openrouter` in a strict run, on every model that the program may call.
  - [x] The pin of Gungnir is a pushed commit of its stack. `GOWORK=off go test ./...` passes with an empty module cache.
  - [x] The first commit moves the adapters `claudecode` and `scripted` to the form of T004, since the pin stops them from compiling. What they do does not change.
- **Requirement:** R10, R11
- **Named test:** `opencode/place_test.go`: `TestOnePathForEveryEndpoint`, `TestNoTaskWithoutAGateway`, `TestOneEffort`; `golden_test.go`, its files made anew; `local_test.go` is removed
- **Files:** `opencode/opencode.go`, `opencode/spec.go`, `opencode/driver.go`, `opencode/testdata/golden/`, `claudecode/{spec,driver}.go`, `scripted/{spec,scripted}.go`, `adapters/adapters_test.go`, `go.mod`
- **Shown by:** `go test ./opencode ./adapters`
- **Layer:** engine/gleipnir
- **Guarded:** `sandbox/**`, for tests alone: those of attached pictures go (T008), and one reads a task's new form
- **Size:** L
- **Depends on:** model-endpoints-T004, model-endpoints-T005

### model-endpoints-T007: pi has one path

- **Acceptance criteria:**
  - [x] pi gets its general provider for the OpenAI protocol at every endpoint, with the gateway's address, the placeholder, the endpoint's name for the model and the stated facts. No key is in its environment or files.
  - [x] A task without a gateway is refused before the program starts.
  - [x] The effort is sent once, in the spelling of the endpoint, and `off` as `none`. Where none is chosen, none is sent, at both kinds.
  - [x] A session reports its tokens and no cost, as in T006.
  - [x] The facts of the maker come from T005. Where no maker shows, none is set and the adapter can say so.
  - [x] Images are taken only when the place reads them.
- **Requirement:** R10, R11, R12
- **Named test:** `pi/place_test.go`: `TestOnePathForEveryEndpoint`, `TestTheFactsOfTheMaker`, `TestOneEffort`; `openrouter_test.go` is rewritten, and `TestKeyIsInTheEnvironmentOnly` ends
- **Files:** `pi/pi.go`, `pi/config.go`, `pi/driver.go`, `pi/spec.go`, `pi/testdata/golden/`
- **Shown by:** `go test ./pi ./adapters`
- **Layer:** engine/gleipnir
- **Size:** M
- **Depends on:** model-endpoints-T004, model-endpoints-T005

### model-endpoints-T008: both pinned programs send what we say

- **Acceptance criteria:**
  - [x] In the sandbox's image, on a network with no way out, both packages of OpenCode load.
  - [x] For both packages, with a GPT, a Gemini and a Claude name, with `low`, with `off` and with no effort: no request holds two different efforts in any spelling, none holds an effort that nobody chose, and none asks for a title. The same holds for pi. The test fails when the setting for the added field is taken out, or when the title is switched on. With the title off, no request shows whether `variants` are off, so the golden configs of T006 hold that setting.
  - [x] An answer with a signature and one with encrypted reasoning come back unchanged in every later request of the session, for OpenCode's OpenRouter package and for pi.
  - [x] A session of each program with a picture sends it as `data:`. It takes the place of the tests of attached pictures in `sandbox/`.
  - [x] The architecture page says that this test runs whenever the pin of a program moves.
- **Requirement:** R10, R11, R12
- **Named test:** `adapters/integration_programs_test.go`: `TestBothPackagesAreInTheImage`, `TestTheEffortOfEveryRequest`, `TestSignedReasoningComesBack`, `TestAPictureIsSent`
- **Files:** the test, `adapters/testdata/standin.js` (new), `docs/architecture.md`
- **Shown by:** the test with its engine, through `scripts/ygg-engine.sh`
- **Layer:** engine/gleipnir
- **Size:** M
- **Depends on:** model-endpoints-T006, model-endpoints-T007

### model-endpoints-T009: Odin reads endpoints and asks for their credentials

- **Acceptance criteria:**
  - [x] Every command that starts or continues a run reads the new config. `endpoints` in a file that a git work tree reaches is refused, also through a link and from a pipe, by the rule for a credential's command. The config of the work folder, which every command finds by itself, follows the same rule.
  - [x] The holder gives a credential by the endpoint's name. A command and a variable work as today, and the variable is taken out of what `ygg` starts. Without a `credential`, `claude` and `openrouter` read the variable that they read today.
  - [x] The variable of an own endpoint's credential is given to no adapter. A `url` with an IPv6 address, or with `https` at this machine, is refused. No message shows a value that stands where a variable, a command or a secret belongs.
  - [x] `ygg view`, `ygg run rm`, `ygg run clean` and the clean-up of the dashboard read a run whose config is an old one.
  - [x] A strict run refuses an own endpoint that is not `private`, or is neither `https` nor on this machine.
  - [x] `ygg models` finds its list by `--models` or its default place, and needs no `models` in the config.
  - [x] The pin of Gungnir stands below T026, whose list of gateways Gleipnir takes in T029.
  - [x] `ygg run report --redact` of a run whose config is an old one is refused, with the reason.
  - [x] The metrics keep a copy of their own of the rule that says for an older ledger line whether it was paid or local, since T004 takes it out of Gungnir. An older ledger gives the same figures, which is a guard.
  - [x] The example configs of the repository are the new form, and a run with Claude Code and one with scripted roles work as before.
  - [x] Until T011, a role of Claude Code is served at `claude`, and a role of OpenCode or pi is refused with a plain message. The dollar caps count by the endpoint's `paid`.
- **Requirement:** R2, R3, R17
- **Named test:** `internal/credentials/endpoint_test.go`: `TestTheCredentialOfAnEndpoint`; `place_test.go`: `TestCheckPlace`, new cases; `internal/runclean`: `TestAnOldConfigIsReadToClean`; `internal/run`: `TestAStrictRunAndAnOwnEndpoint`
- **Files:** `internal/credentials/{need,holder,sources,place}.go`, `internal/agents/agents.go`, `internal/run/{run,prepare,process,gateway}.go`, `internal/engine/{session,gateway_verdict,screens}.go`, `internal/runclean/held.go`, `internal/graphserve/{clean,store}.go`, `internal/metrics/{setup,collect}.go`, `internal/cli/{loadfactory,graph,detach,waiting,doctor,doctor_host,modelserver,models,gpu}.go`, `testdata/smoke*/factory*.yaml`, `internal/workspace/example.factory.yaml`, `internal/fixture/testdata/tiny/1/template/factory.yaml`, `go.mod`
- **Shown by:** `go test ./...`
- **Layer:** engine/odin
- **Size:** L
- **Depends on:** model-endpoints-T001 to model-endpoints-T007

### model-endpoints-T010: each step has an agent, a model and an effort

- **Acceptance criteria:**
  - [x] One function gives the choice for each step and reviewer: the graph's, else that of `roles` in the config. A step that nobody gives one is refused, and all such steps are named in one message.
  - [x] `replace` for the graph that is run takes the place of the choice whole, in the steps of included graphs too. A role that the graph lacks is refused. The run prints each replaced role with what it was.
  - [x] Where the graph chose, the run says that an entry's agent, model and effort are not used. The entry's limits count.
  - [x] The `options` of an entry go to its own agent alone. An agent that does not exist, or that needs a sandbox which the config lacks, is refused before the run starts.
  - [x] A refusal names what chose the value: `replace`, the graph or `roles`. An entry of `replace` that nothing in the run uses is said in one line, and refuses nothing.
  - [x] The effort is the one of T001. For a model that lists none, nothing is sent and the table can say so.
- **Requirement:** R4, R5, R6
- **Named test:** `internal/run/choice_test.go`: `TestWhoChooses`, `TestReplaceReachesAnIncludedGraph`, `TestTheLimitsOfAnEntryCount`, `TestEveryStepWithoutAChoiceIsNamed`
- **Files:** `internal/run/choice.go` (new), `internal/run/run.go`, `internal/run/graphchecks.go`, `internal/engine/screens.go`
- **Shown by:** `go test ./internal/run ./internal/engine`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** model-endpoints-T009

#### What the plan says

No code reads a repository's defaults today. So there is no suggestion of a role to read (R5), and nothing in which `endpoints`, `serve` or `replace` could stand (R2). The founder decided on 2026-12-31 that both wait for the layers change that brings such defaults. It then adds the suggestion as the last answer of this function, and the refusal of the three keys.

### model-endpoints-T011: each step has a place, before anything starts

- **Acceptance criteria:**
  - [x] `ygg run --serve` takes a file or names with commas, told apart as R7 says. A relative path means the caller's folder, also in the process that waits.
  - [x] The place is the step's entry, else the first of `default` that serves the model in the agent's protocol. Another fault there, such as a missing effort, refuses the run and does not try the next.
  - [x] A step of the scripted agent has no place and needs none. An entry for it in `steps` is refused.
  - [x] With no choice at all, one endpoint that serves the model is taken, and several are refused by name. As soon as there is a choice, an endpoint that it does not name is never used.
  - [x] A name of a model that R15 closes, and one above 200 bytes, are refused here, with the key of the config. So is what the adapter or the gateway's list for `claude` would refuse.
  - [x] A step or an endpoint that does not exist is refused. Every step without a place is in one message, also one that may be skipped, with its model and what to add.
  - [x] When any of this is refused, no copy of the project, no container and no run folder exists, and the credential's command did not run. This holds with `--disposable-clone` too.
- **Requirement:** R7, R8
- **Named test:** `internal/run/place_test.go`: `TestWhereAStepIsServed`, `TestNoSecondEndpointIsTried`; `internal/cli/serve_test.go`: `TestServeIsAFileOrNames`, `TestARefusedPlaceLeavesNothing`
- **Files:** `internal/run/place.go` (new), `internal/run/run.go`, `internal/cli/{cli,detach,begin_copy}.go`
- **Shown by:** `go test ./internal/run ./internal/cli`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** model-endpoints-T010

### model-endpoints-T012: the table of steps, and `--dry-run`

- **Acceptance criteria:**
  - [x] Each run prints a line for each step: agent, model, place, context, output, effort and whether it is paid. It names the endpoints that the operator calls unpaid or private.
  - [x] `ygg run --dry-run` prints it, ends with exit code 0 and leaves nothing. As data it also gives the other endpoints that could serve the step, and how many of its sessions may run side by side.
  - [x] A step that may get pictures is marked when its place reads none. After a spec that names a user interface, the run is refused as today.
  - [x] It says when an effort was asked for and none is sent, and when no maker shows for a step of pi.
- **Requirement:** R4, R8, R12
- **Named test:** `internal/cli/dryrun_test.go`: `TestDryRunStartsNothing`, `TestTheTableAsData`; `internal/run/table_test.go`: `TestTheTable`
- **Files:** `internal/run/table.go` (new), `internal/run/gateway.go` (`sessionsAtOnce` for a step), `internal/engine/screens.go`, `internal/cli/cli.go`
- **Shown by:** `go test ./internal/run ./internal/engine ./internal/cli`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** model-endpoints-T011

### model-endpoints-T013: a run keeps and uses the choice of each step

- **Acceptance criteria:**
  - [x] `run.json` holds, for each step, the agent, the model, the effort, the endpoint and the endpoint's own name for the model, and the table's remarks. An older `run.json` still reads.
  - [x] Every session is started with the adapter of its step, and no code looks an adapter up by a role's name: in the loop, in a fanout, in a scratch session and for pictures.
  - [x] Two steps with one role and two models start two different sessions.
  - [x] The metrics, the store of the dashboard and the run view read the choice by step.
  - [x] A run that has ended is never rewritten from the config of today. In a run that goes on, `run.json` says what a step uses from now on, and the ledger what each session used.
  - [x] A graph whose own choice changed since the start refuses the resume, with the ways on. A role that `replace` covers is no difference.
- **Requirement:** R8, R9
- **Named test:** `internal/engine/step_choice_test.go`: `TestTwoStepsOfOneRole`, `TestAReviewerHasItsOwnModel`; `internal/run/state_test.go`: `TestAnOlderRunHasRolesOnly`
- **Files:** `internal/run/{run,state,newrun,fingerprint}.go`, `internal/engine/{session,loop,scratch,output,screens,fanout,engine}.go`, `internal/metrics/{setup,collect,render}.go`, `internal/graphserve/store.go`, `internal/runview/view.go`
- **Shown by:** `go test ./...`
- **Layer:** engine/odin
- **Size:** L
- **Depends on:** model-endpoints-T011, model-endpoints-T036

### model-endpoints-T014: a resume and a waiting run keep the places

- **Acceptance criteria:**
  - [x] `ygg run resume` keeps the recorded places and reads agent and model again, with `replace`. It prints and records what changed.
  - [x] When a recorded place does not serve the new model, the resume is refused, and names the step and `--serve`. With `--serve` the steps that are left get new places, by the checks of T011.
  - [x] A recorded endpoint that the config lacks stops the resume by name. A run without recorded places takes them from the config and says so.
  - [x] A server that changed under its name does not stop a resume. The run says for each step whose place it is what changed, and never shows the address. Its marks in `run.json` are made with `endpoint-marks.key`, and a fault of that key stops no run.
  - [x] A command that `ygg` prints moves no step that has a good place, and sends none to a paid endpoint while a free one that the run may use serves its model.
  - [x] The process that waits gives the credentials of the recorded places, and runs no command for them. An answer whose config needs another credential is given back to its sender, and so is one when the address, the kind or the credential's source of an endpoint of the run changed.
- **Requirement:** R9
- **Named test:** `internal/run/resume_place_test.go`: `TestAResumeKeepsThePlaces`, `TestANewModelNeedsAPlace`; `internal/credentials/holder_test.go`: `TestCanGive`, rewritten for endpoints; `internal/cli/waiting_place_test.go`: `TestAnAnswerThatNeedsAnotherCredential`
- **Files:** `internal/run/run.go`, `internal/credentials/holder.go`, `internal/cli/{cli,waiting,detach}.go`
- **Shown by:** `go test ./internal/run ./internal/credentials ./internal/cli`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** model-endpoints-T013

### model-endpoints-T015: `ygg endpoint models` prints entries to paste

- **Acceptance criteria:**
  - [x] The first commit puts `internal/endpoint/**` into Odin's `guardrails.yaml`, and a test fails when it is missing.
  - [x] It asks the endpoint for its list with no credential, follows no redirect, and prints one entry for each model. A missing fact is printed as missing.
  - [x] The context is the one of R31: `meta.n_ctx` or `max_model_len`, else the smaller of `--ctx-size` and `context_length`. A `context_length` alone from an own server is printed as missing, with a remark. For `openrouter` it is the smaller of the two that the list has.
  - [x] `efforts` is printed as missing, unless the list names them, and `off` only when the list has `none`.
  - [x] When a run would refuse the address, the output says so.
  - [x] An answer that is not a list, one above a limit and one that never ends are refused.
- **Requirement:** R31
- **Named test:** `internal/endpoint/list_test.go`: `TestTheContextOfAServer`, `TestAnEntryToPaste`, `TestAListIsBounded`; `internal/endpoint/guardrails_test.go`: `TestTheEndpointIsGuarded`; `internal/cli/endpoint_test.go`
- **Files:** `guardrails.yaml`, `internal/endpoint/list.go` (new), `internal/cli/endpoint.go` (new), `internal/cli/{cli,groups}.go`
- **Shown by:** `go test ./internal/endpoint ./internal/cli`
- **Layer:** engine/odin
- **Guarded:** from its first commit on
- **Size:** M
- **Depends on:** model-endpoints-T009

### model-endpoints-T016: `ygg doctor` checks endpoints

- **Acceptance criteria:**
  - [x] It checks each endpoint without a credential and without cost, and says what it could not check.
  - [x] It gives each warning of R32: a context above the server's, a price that differs from the public list, an own unpaid endpoint on another machine with a credential, and a plain address on a network.
  - [x] It says when a run would refuse the address of an endpoint. In a redacted report its text holds no host and no address.
  - [x] For an old `credentials` or `models` block it prints the new lines. A made-up token in the config's command or in the environment is not in the output.
- **Requirement:** R32
- **Named test:** `internal/cli/doctor_endpoints_test.go`: `TestDoctorWarnsOfAnEndpoint`, `TestDoctorPrintsTheNewLines`; `doctor_golden_test.go`, made anew
- **Files:** `internal/cli/doctor.go`, `internal/cli/doctor_endpoints.go` (new)
- **Shown by:** `go test ./internal/cli`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** model-endpoints-T015

## M3: the program can serve every endpoint

### model-endpoints-T017: the recording script knows both programs

- **Acceptance criteria:**
  - [x] `ygg-gateway-record.sh` takes `--program opencode` or `pi` and `--endpoint openrouter` or `own`. The flags and the config of the program come from Gleipnir's adapter, not from a copy. `--gleipnir DIR` names the checkout, and the record keeps its commit.
  - [x] Its sessions force each field that R16 names: each style of reasoning, a signature, encrypted reasoning, a picture, tools side by side, a summary, `cache_control`, each effort and the strict settings.
  - [x] The part against OpenRouter prints an estimate, needs a limit in dollars, and stops when the provider's own costs reach it. It does not start without a terminal.
  - [x] Records hold names, types, places and statuses alone. A made-up key that is planted in an answer is found by the check and in no record.
  - [x] Without the new flags the script does what it does today. The existing cases of its test are the guard.
- **Requirement:** R16
- **Named test:** `scripts/tests/ygg-gateway-record.test.sh`, new cases with a fake engine
- **Files:** `scripts/ygg-gateway-record.sh`, `scripts/testdata/gateway/{recorder,standin,session}.js`, `scripts/testdata/gateway/lists.py`
- **Shown by:** the test, and one free session of each program with an engine
- **Layer:** the yggdrasil umbrella
- **Size:** L
- **Depends on:** model-endpoints-T008

### model-endpoints-T018: the free recordings

- **Acceptance criteria:**
  - [x] Both programs are recorded against the stand-in, as `openrouter` and as an own endpoint, OpenCode with the package of that kind.
  - [x] Each family of names for which a pinned program changes a request has a session at each kind. The families come from the program's source, and a test names them.
  - [x] Both are recorded against a `llama-server` that the script starts, from an image pinned by digest that runs without a graphics card.
  - [x] The model file is checked by its hash. A tiny one, about a megabyte with random weights, is tried first: a recording needs the fields of an answer, not its sense. One of some hundred megabytes is used only if the tiny one gives no tool call or no whole answer, and the record says why.
  - [x] Each record names the program's version.
- **Requirement:** R16
- **Named test:** `scripts/tests/ygg-gateway-record.test.sh`: the records of each part are whole
- **Files:** `scripts/testdata/gateway/records/`, `scripts/testdata/gateway/llama.env` (new: the image and the model file)
- **Shown by:** the records, and the script's own last line
- **Layer:** the yggdrasil umbrella
- **Size:** M
- **Depends on:** model-endpoints-T017

### model-endpoints-T019: the short paid recording, by a person

- **Acceptance criteria:**
  - [x] The founder starts it in a terminal, with a key that has a limit of its own. Both programs run, OpenCode with its OpenRouter package under our provider name. The founder confirmed the limit on 2027-01-01.
  - [x] It uses at least one model whose reasoning is plain text. A model that signs its reasoning is added when the key can reach one.
  - [x] A price is confirmed by a yes after it is shown. At every end, Ctrl-C too, the script prints what was spent and how to record the rest, and keeps the sessions that finished.
  - [x] It is repeated for a program whose pin moves before the switch. No pin moved.
  - [x] The records are committed with no key, address, text or name of a provider behind the key. The cost is in the pull request. The cost is in a comment on #611, added on 2027-01-01, and in the proposal.
- **Requirement:** R16
- **Named test:** none; it is a run
- **Files:** `scripts/testdata/gateway/records/`
- **Shown by:** the records and the cost
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** model-endpoints-T018

### model-endpoints-T020: the gateway serves one endpoint of any kind

- **Acceptance criteria:**
  - [x] The first line names the kind, and holds the credential or says that there is none. For an own endpoint it holds scheme, name, port and path, or says that the socket is used. It comes once, before anything listens.
  - [x] The first line also says whether the run is strict. A line that does not say it is refused.
  - [x] A line that gives an address for a known endpoint is refused. The program has those two addresses, on port 443.
  - [x] A line with no credential for a known endpoint is refused.
  - [x] After a new list of addresses, no new request goes to one that is no longer on it. An open answer may end.
  - [x] The certificate is checked wherever the scheme is `https`. A credential with `http` is refused, but through the socket. No redirect is followed. With no credential there is no `authorization`.
  - [x] `begin` names the program of the session.
  - [x] Each reason for which the program ends is on the list in `gateway/start.go`, the new ones too, or an operator would read "unknown reason".
  - [x] Every test of the gateway for `claude` passes, with its first line in the new form.
- **Requirement:** R13, R17, R19
- **Named test:** `gateway/program/endpoint_test.go`: `TestTheFirstLineNamesAnEndpoint`, `TestTheFirstLineSaysStrict`, `TestAKnownAddressCannotBeGiven`, `TestNoRedirect`, `TestNoCredentialNoHeader`; `feed_test.go`: `TestFeed`, new cases; `gateway/start_test.go`: `TestEveryReasonIsListed`
- **Files:** `gateway/program/{main,feed,serve,pass}.go`, `gateway/start.go`
- **Shown by:** `go test ./gateway/...`
- **Layer:** engine/gleipnir
- **Guarded:** `gateway/**`
- **Size:** M
- **Depends on:** model-endpoints-T008

### model-endpoints-T021: the path of `openai` and its check

- **Acceptance criteria:**
  - [x] The first commit moves the tests of the model gate: each test of `sandbox/modelgate_test.go` has its twin for `openai` here, or a line that says why it needs none, such as the file of the allowed model. The gate and its own tests stay until M6.
  - [x] `POST` to `chat/completions` below the endpoint's path passes, and no other path or method. `model` is the one that `begin` gave.
  - [x] A body passes by field, type and place, as for `claude`. The free data are those of R15. The refusal has the form of the OpenAI protocol and names the field.
  - [x] Each thing that R15 always refuses is refused also when a crafted list allows it.
  - [x] The closed names of R15 are refused also when `begin` gave them.
  - [x] Two efforts that differ are refused in each pair of the three spellings, and the same word twice passes.
  - [x] When the first line says strict, a request to `openrouter` without one of the three settings is refused.
- **Requirement:** R15, R17
- **Named test:** `gateway/program/openai_test.go`: `TestAnOpenAIBodyIsRefused`, `TestWhatNoListCanAllow`, `TestTwoEfforts`, `TestStrict`; `gateway/program/openai_gate_test.go`, the twins; `check_test.go`: `TestTheWaysOutAreClosed`, new cases
- **Files:** `gateway/program/openai.go` (new), `gateway/program/{check,lists,pass}.go`
- **Shown by:** `go test ./gateway/...`
- **Layer:** engine/gleipnir
- **Guarded:** `gateway/**`
- **Size:** L
- **Depends on:** model-endpoints-T020

### model-endpoints-T022: the lists of `openai`

- **Acceptance criteria:**
  - [x] There is one list for each program at each kind of endpoint, made from the records alone and bound to the program's version. A list with a missing part does not load. The gateway does not start for a kind with no list.
  - [x] Each holds what R16 names for it. OpenRouter's `provider` settings are on the lists for `openrouter` alone.
  - [x] Each says whether the program sends signed reasoning back there.
  - [x] The records are searched for a header of OpenRouter's own that changes where a request goes, or who keeps it. One that is found is closed by name (R15).
  - [x] The architecture page says which places only the stand-in showed: signed and encrypted reasoning, summaries and the marks for a cache.
  - [x] Every recorded request passes its list. A move of a program's pin fails the test until the lists are made again.
- **Requirement:** R16
- **Named test:** `gateway/lists_test.go`: `TestLists` and `TestTheListsNameThePinnedVersion`, new cases; `gateway/program/check_test.go`: `TestTheRecordingPasses`, new cases
- **Files:** `gateway/lists/*.json`, `gateway/lists.go`, `gateway/program/lists.go`, `gateway/image.go`, `gateway/program/testdata/recording/`
- **Shown by:** `go test ./gateway/...`
- **Layer:** engine/gleipnir
- **Guarded:** `gateway/**`
- **Size:** M
- **Depends on:** model-endpoints-T019, model-endpoints-T021, model-endpoints-T025

#### What the plan says

The task has two parts. The lists for an own endpoint come from the free records. Those for `openrouter` need the provider's own part too, so they wait for T019. All of them stand above the check of the answers (T023).

### model-endpoints-T023: an answer is whole, plain and without the credential

- **Acceptance criteria:**
  - [x] For every gateway, no compressed answer is asked for, and one that comes is refused.
  - [x] An answer that holds the credential is cut before a byte of it passes, also when it is split at any place, and when it is escaped in JSON. The credential in a header, in a trailer and in the body of an error does not pass either. The test plants it in each of these places. Trailers are not passed on today, and that stays. The lines of one header are also searched joined. A long stream is not held back by more than the credential's length, and a comment or a ping passes at once. Decided while it was built: a credential that a server splits over two events outside a text of the model is not searched for (R18).
  - [x] An answer with an error status passes with its body, when that is free of the credential. The `Location` of a redirect does not pass.
  - [x] For `openai`, an answer is whole only as R18 says. Every other end is a `cut`, and the session's connection breaks.
  - [x] An error of the connection is a fixed text to the session, with no path, address or port of the host.
- **Requirement:** R18
- **Named test:** `gateway/program/answer_test.go`: `TestTheCredentialInAnAnswer`, `TestTheCredentialInAHeader`, `TestAnAnswerIsWhole`, `TestNoCompressedAnswer`, `TestTheErrorNamesNoHost`; `pass_test.go`: `TestStreams` and `TestCut`, changed
- **Files:** `gateway/program/answer.go` (new), `gateway/program/pass.go`
- **Shown by:** `go test ./gateway/...`
- **Layer:** engine/gleipnir
- **Guarded:** `gateway/**`
- **Size:** M
- **Depends on:** model-endpoints-T021

### model-endpoints-T024: the gateway reports tokens, cost and signed reasoning

- **Acceptance criteria:**
  - [x] `answered` and `ended` hold the tokens and the cost that the provider reported, or say that there was none. The cost for a key of the operator's own is the sum of the fee and the upstream part, and none when that part is missing.
  - [x] For `openai`, `answered` is written when the answer has ended, and no longer when its status comes. It is also written when the session ended or went away in the middle, and before that session's `ended`. It then holds the size of the request in bytes, and no tokens. A connection that broke before a status is reported with that size too. Each request that was sent gives one such line, and never two. For `claude` it comes with the status, as today.
  - [x] An error inside a stream is reported with its code, or with none.
  - [x] Tokens and a cost that are not known are null, and never 0.
  - [x] When a list says that the program does not send signed reasoning back, the first such answer gives the fixed word `signed-reasoning` with the session's name, once. Each further request of that session gets a 403. Plain text and summaries without a signature give nothing.
  - [x] No report holds a word of an answer.
- **Requirement:** R19, R25, R29
- **Named test:** `gateway/program/usage_test.go`: `TestTheCostOfAnAnswer`, `TestASessionEndedInAStreamIsCounted`, `TestAnErrorInsideAStream`; `gateway/program/signed_test.go`: `TestSignedReasoningIsReportedOnce`, `TestPlainReasoningIsNot`
- **Files:** `gateway/program/{report,answer,serve,pass}.go`
- **Shown by:** `go test ./gateway/...`
- **Layer:** engine/gleipnir
- **Guarded:** `gateway/**`
- **Size:** M
- **Depends on:** model-endpoints-T023

### model-endpoints-T025: the small request

- **Acceptance criteria:**
  - [x] A line on the pipe asks for it, with a model, a program and an effort or none. Nothing that a session sends can cause it.
  - [x] For `openai` it is one message, one tool, at most 16 tokens at `openrouter` and one at an own endpoint, and the strict settings in a strict run. A closed name of R15 is not sent, and the answer on the pipe says why. For `claude` it is that of today.
  - [x] The request that `ygg` asks for waits up to five minutes, and tries a 429 and a 503 again until then. The answer on the pipe says whether it passed, with the status, the tokens and the cost.
  - [x] Signed reasoning in its answer is reported as in T024.
  - [x] When the time ends a try that was sent, its cost is unknown and not 0.
  - [x] A 401 to a session is confirmed by the same request, with one try and the 15 seconds of today, since `ygg` waits 20 for the end of that session.
- **Requirement:** R20
- **Named test:** `gateway/program/small_test.go`: `TestTheSmallRequest`, `TestAServerThatLoads`, `TestNoSessionCanCauseIt`; `reject_test.go`: `TestA401IsConfirmed`, for both protocols, and `TestAConfirmationIsShort`
- **Files:** `gateway/program/small.go` (new), `gateway/program/{feed,reject}.go`
- **Shown by:** `go test ./gateway/...`
- **Layer:** engine/gleipnir
- **Guarded:** `gateway/**`
- **Size:** M
- **Depends on:** model-endpoints-T024

### model-endpoints-T026: a sandbox names a list of gateways

- **Acceptance criteria:**
  - [x] A sandbox's specification holds any number of gateways, on one network, each with a name and a port. Two with one name, two networks, and a name of a service are refused.
  - [x] The field for a model server is gone.
- **Requirement:** R26
- **Named test:** `sandbox_gateway_test.go`: `TestAListOfGateways`; `sandbox_models_test.go` is removed
- **Files:** `sandbox.go`
- **Shown by:** `go test ./...`
- **Layer:** engine/gungnir
- **Guarded:** `sandbox*.go`
- **Size:** S
- **Depends on:** model-endpoints-T004

### model-endpoints-T027: Odin looks up an endpoint's address and speaks the new lines

- **Acceptance criteria:**
  - [x] The first commit puts `internal/gateway/**` into Odin's `guardrails.yaml`. A test fails when it is missing.
  - [x] Each time a name is looked up, an address of this machine, a link-local one and one of any network of the engine is refused, for every kind. IPv6, and an IPv4 address inside an IPv6 one, count too. `localhost` and `127.0.0.1` in a `url` mean the socket.
  - [x] A later look-up that is refused keeps the addresses of before, shows one line and stops nothing. No error that a record keeps holds an address or a host.
  - [x] A model's name above 200 bytes is refused before a line is written. No fault of one session's request ends the gateway of the others.
  - [x] The first line, `begin`, the small request and the new reports are those of the program: `TestTheLinesAreTheProgramS` builds it from Gleipnir's sources and passes.
  - [x] The first line says strict when the config does, and says that it is not otherwise.
  - [x] A run with Claude Code works as before.
- **Requirement:** R14, and Odin's half of R13, R17, R19 and R20
- **Named test:** `internal/gateway/address_test.go`: `TestAnAddressThatIsRefused`, `TestTheSecondLookup`; `internal/gateway/strict_test.go`: `TestAStrictRunIsSaid`; `internal/gateway/guardrails_test.go`: `TestTheGatewayIsGuarded`; `protocol_test.go`, exists; the tests of a run with Claude Code are guards
- **Files:** `guardrails.yaml`, `internal/gateway/address.go` (new), `internal/gateway/{gateway,protocol,running}.go`, `internal/gatewayfake/fake.go`, `go.mod`
- **Shown by:** `go test ./internal/gateway/... ./internal/run ./internal/engine`
- **Layer:** engine/odin
- **Guarded:** from its first commit on
- **Size:** M
- **Depends on:** model-endpoints-T014, model-endpoints-T025

## M4: one gateway for each endpoint, and the switch

### model-endpoints-T028: the gateway's container has a mount or two networks

- **Acceptance criteria:**
  - [x] A gateway for a server on this machine has one mount, the socket, and joins the run's internal network alone. Every other one has no mount and joins two networks.
  - [x] A mount of a folder, of a file that is no socket, and a second mount are refused. All other restrictions of the container are as today.
  - [x] A session reaches a server through the socket, and reaches neither the socket nor the server by itself.
- **Requirement:** R21
- **Named test:** `gateway/start_test.go`: `TestTheArgumentsOfTheStart`, new cases; `gateway/integration_test.go`: `TestAGatewayWithASocket`
- **Files:** `gateway/{start,image}.go`, `gateway/program/pass.go`
- **Shown by:** `go test ./gateway`, and the test with an engine
- **Layer:** engine/gleipnir
- **Guarded:** `gateway/**`
- **Size:** M
- **Depends on:** model-endpoints-T025

### model-endpoints-T029: the firewall reaches several gateways and no model server

- **Acceptance criteria:**
  - [x] The firewall opens each gateway of the list and answers its name, and nothing else of that network.
  - [x] No sandbox joins the network of a model server, and no code that joins that network is left. The model gate, its image and `sandbox/models.go` stay until M6.
  - [x] The address of a gateway's name is opened only when it lies in the run's own internal network.
  - [x] A sandbox without a gateway gives the kept files, byte for byte.
- **Requirement:** R26
- **Named test:** `sandbox/gateway_test.go`: `TestTheFirewallJoinsTheGateways`, `TestAGatewayChangesNoScript` (exists, a guard); `sandbox/integration_gateway_test.go`: `TestASessionReachesItsGatewaysAlone`; the tests of `models_test.go` that join the network are removed
- **Files:** `sandbox/{config,driver,validate}.go`, `sandbox/assets/egress.sh` if several names need it, `sandbox/{integration_gateway,integration_models,integration_names}_test.go`, `go.mod`
- **Shown by:** `go test ./sandbox`, and the test with an engine
- **Layer:** engine/gleipnir
- **Guarded:** `sandbox/**`
- **Size:** M
- **Depends on:** model-endpoints-T026, model-endpoints-T028

### model-endpoints-T030: the socket

- **Acceptance criteria:**
  - [x] The first commit puts `internal/relay/**` into Odin's `guardrails.yaml`.
  - [x] Each such endpoint has a folder of its own below the user's runtime folder, with mode 0700, and a socket in it with mode 0666. A path above 107 bytes is refused before the start.
  - [x] The whole path of the folder is checked before the start, as the gateway checks it. The message names `XDG_RUNTIME_DIR` and what to change.
  - [x] Every connection goes to the one address of the endpoint, and nothing in the bytes changes that. When one side ends, the other is closed. A stream with a minute of silence arrives whole, by the test's clock.
  - [x] The folder goes at the end. A `ygg` that continues a run removes what a dead one left, only after the run's lock says that it is dead.
- **Requirement:** R22
- **Named test:** `internal/relay/relay_test.go`: `TestOneAddress`, `TestTheModes`, `TestWhenOneSideEnds`, `TestAPathTooLong`, `TestWhatADeadOneLeft`
- **Files:** `guardrails.yaml`, `internal/relay/relay.go` (new), `docs/architecture.md` §Gateway
- **Shown by:** `go test ./internal/relay`
- **Layer:** engine/odin
- **Guarded:** from its first commit on
- **Size:** M
- **Depends on:** model-endpoints-T027

### model-endpoints-T031: a run has one gateway for each endpoint

- **Acceptance criteria:**
  - [x] A run starts one gateway for each endpoint that its steps use, on one internal network, each with a name of its own. Two endpoints at one server have two gateways.
  - [x] The credentials of those endpoints are asked for, and no others. Each is on the pipe of its own gateway alone. The test plants and finds each.
  - [x] A placeholder works at the gateway of its session's place and at no other.
  - [x] A gateway that ends is started again alone, and the sessions at the others go on. One that cannot be started stops the run. One that starts again keeps its address. Decided while it was built: an endpoint that only steps that are done use does not stop the run (R9).
  - [x] After `kill -9` of `ygg`, a resume removes the old gateways and sockets and starts new ones.
  - [x] `ygg run clean` and `ygg run rm` remove the sockets of a dead run, with the run's lock held.
  - [x] A sandbox that can hold a session names the gateways of its own steps. No sandbox opens a host of a provider or joins a model server's network.
  - [x] The core limit of `ygg` is 0 before any credential is asked for, whatever the kind of the endpoint, as today for `claude`.
  - [x] No session's environment holds a credential, for each adapter.
- **Requirement:** R1, R23, R26, R27
- **Named test:** `internal/run/gateways_test.go`: `TestOneGatewayForEachEndpoint`, `TestACredentialReachesItsGatewayAlone`, `TestARestartOfOne`; `internal/run/gateway_test.go`: `TestWhichSandboxesGetAGateway`, new cases; `internal/gateway/gateway_test.go`: `TestNoCoreDump`, for each kind; `internal/gateway/gateway_test.go`: `TestNothingHoldsTheToken`, for each kind
- **Files:** `internal/run/{gateway,run,sandbox,prepare}.go`, `internal/gateway/{gateway,restart,engine,left,log}.go`, `internal/engine/session.go`, `go.mod`
- **Shown by:** `go test ./internal/gateway ./internal/run ./internal/engine`
- **Layer:** engine/odin
- **Guarded:** `internal/gateway/**`
- **Size:** L
- **Depends on:** model-endpoints-T022, model-endpoints-T028, model-endpoints-T029, model-endpoints-T030

### model-endpoints-T032: refused addresses, several models and silence

- **Acceptance criteria:**
  - [x] A host of a realm, or a service, that is an endpoint's address is refused, in every umbrella of the run.
  - [x] A graph with two models on one server, and two runs at one server, start.
  - [x] An endpoint's `inactivity` takes the place of the role's for the sessions there.
- **Requirement:** R26, R27, R28
- **Named test:** `internal/run/gateway_test.go`: `TestTheRefusalsComeFirst`, new cases; `internal/run/prepare_test.go`: `TestTwoModelsOnOneServer`; `internal/engine`: `TestTheSilenceOfAnEndpoint`
- **Files:** `internal/run/{prepare,gateway}.go`, `internal/engine/session.go`
- **Shown by:** `go test ./internal/run ./internal/engine`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** model-endpoints-T031

### model-endpoints-T033: the small requests before the first session

- **Acceptance criteria:**
  - [x] There is one for each model, place, program and effort of the steps that are left. Those to one endpoint go one after the other.
  - [x] A 402, or a 429 that is still there at the end, pauses the run with exit code 4. Every other failure stops it with exit code 1, before a session. The message has the endpoint, the model, the effort and the status, and what R24 asks for. Decided while it was built: a 5xx and a broken connection are first tried again, as for a session.
  - [x] No answer in five minutes says that the server may not load a model by a request, and to load it first.
  - [x] An interrupt ends the wait at once.
- **Requirement:** R24
- **Named test:** `internal/engine/small_test.go`: `TestTheSmallRequests`, `TestHowASmallRequestFails`, `TestAModelThatIsNotLoaded`
- **Files:** `internal/engine/small.go` (new), `internal/engine/engine.go`, `internal/gateway/gateway.go`
- **Shown by:** `go test ./internal/engine ./internal/gateway`
- **Layer:** engine/odin
- **Guarded:** `internal/gateway/**`
- **Size:** M
- **Depends on:** model-endpoints-T031

### model-endpoints-T034: the table of failures for `openai`

- **Acceptance criteria:**
  - [x] A failed session at an `openai` endpoint is judged by the table of R25, each row with its exit code. An error inside a stream is judged by its code, and as a 5xx when it has none. A cut is judged by its code, else by its error status, and only without both as a broken connection. Decided while it was built: a status that the table did not name, and a server that gives no answer, have rows too.
  - [x] None of these rows spends an attempt of a loop.
  - [x] The table for `claude` gives what it gives today.
- **Requirement:** R25
- **Named test:** `internal/engine/gateway_verdict_test.go`: `TestHowAFailedSessionAtOpenAIIsJudged`; `TestHowAFailedSessionIsJudged`, exists, a guard
- **Files:** `internal/engine/gateway_verdict.go`
- **Shown by:** `go test ./internal/engine`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** model-endpoints-T031

### model-endpoints-T035: signed reasoning ends one session

- **Acceptance criteria:**
  - [x] The report ends that session at once. The sessions beside it go on to their end, and then the run stops as failed with exit code 1. No attempt of a loop is spent and nothing is tried again.
  - [x] It is judged after a rejected token and before a cap. The 403 that followed is not judged, and no message says to update `ygg`.
  - [x] A session that succeeded before it was ended is kept.
  - [x] The message names the step, the model and the endpoint, and the ways on. Where the graph chose, it names `replace` with the graph and the role. The same message stops a run at a small request.
  - [x] pi, and OpenCode at `openrouter`, go on.
- **Requirement:** R19
- **Named test:** `internal/engine/signed_test.go`: `TestSignedReasoningEndsOneSession`, `TestASessionThatSucceededIsKept`, `TestTheWaysOn`
- **Files:** `internal/gateway/gateway.go`, `internal/engine/{session,gateway_verdict,small}.go`
- **Shown by:** `go test ./internal/gateway ./internal/engine`
- **Layer:** engine/odin
- **Guarded:** `internal/gateway/**`
- **Size:** M
- **Depends on:** model-endpoints-T033, model-endpoints-T034

### model-endpoints-T036: the ledger can name an endpoint

- **Acceptance criteria:**
  - [x] An event may hold the endpoint, the endpoint's own name for the model, and whether the session was paid. The run view and the run record may hold the same.
  - [x] The run view, the run record and the graph store may hold the agent, the model and the effort of each step, beside the roles of today. T013 writes them.
  - [x] A value that looks like an address is refused. Old ledgers and views read as before.
- **Requirement:** R9, R30
- **Named test:** the schema's tests of events, of the run view, of the run record and of the graph store, new cases
- **Files:** `event.go`, `schema/ledger-event.schema.json`, `schema/{run_view,run_record}.go` and their JSON schemas, `schema/graph-store.schema.json`
- **Shown by:** `go test ./...`
- **Layer:** engine/gungnir
- **Guarded:** `schema/**`
- **Size:** M
- **Depends on:** model-endpoints-T004

### model-endpoints-T037: money by endpoint

- **Acceptance criteria:**
  - [x] The dollar caps count the sessions of paid endpoints, and a model's name decides nothing.
  - [x] On `openrouter` a session costs the sum of the reported costs. On an own endpoint it costs its tokens at the entry's price, also when the server reports 0.
  - [x] Each case of R29 without a cost, without tokens, and with a gateway that died gives its amount and is marked as an estimate.
  - [x] An answer with neither cost nor tokens counts its request as one token for each byte, but no more than the entry's `context`, and its answer as the entry's `output`. This is nearly always too high. Decided while it was built: a small request counts at most the 16 tokens of answer that it asks for (R29).
  - [x] That estimate holds for an answer that began with a 2xx, also one that was cut or ended, and for a connection that broke before a status. An error status costs nothing, unless the provider reports a cost. A request that the gateway refused, and one for which no connection was made, cost nothing.
  - [x] When a gateway died, the tokens count that are the larger of its reports and the program's figures, at the entry's price. Decided while it was built: one request more counts as an estimate, since it can have been open (R29).
  - [x] Such answers alone can reach a dollar cap, and the run then stops.
  - [x] The small requests count, also one that the gateway made to confirm a 401. An unknown figure is never taken as 0. The figure that OpenCode or pi printed is in no sum. Claude Code's own figure stays.
- **Requirement:** R29
- **Named test:** `internal/engine/money_test.go`: `TestWhatASessionCosts`, `TestAServerThatReportsNothing` (it also reaches a cap), `TestAnErrorCostsNothing` (a 429, a 503 and a 403 of the gateway), `TestAGatewayThatDied`; `internal/engine/budget_test.go`: `TestTheSmallRequestsCount`
- **Files:** `internal/engine/money.go` (new), `internal/engine/session.go` (`billed` ends), `internal/run/run.go` (`Meter`), `internal/budget`
- **Shown by:** `go test ./internal/engine ./internal/run ./internal/budget`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** model-endpoints-T031, model-endpoints-T036

### model-endpoints-T038: the ledger's lines and the views

- **Acceptance criteria:**
  - [x] Each session's line holds the model's common name, the endpoint, its name for the model and whether it was paid. No line holds an address.
  - [x] The metrics, the comparison, the experiment record and the run view read the ledger for what a session used, where it has the value.
  - [x] The function of T009 reads older lines, and gives paid and local for them as today.
  - [x] `ygg view metrics --compare` shows a change of place as a difference of its own.
- **Requirement:** R30
- **Named test:** `internal/metrics/endpoint_test.go`: `TestAnOlderLine`, `TestAChangeOfPlace`; `internal/engine`: `TestNoLineHoldsAnAddress`
- **Files:** `internal/engine/session.go`, `internal/metrics/{collect,compare,render,types,setup}.go`, `internal/runview`, `internal/graphserve/store.go`
- **Shown by:** `go test ./internal/metrics ./internal/engine ./internal/runview ./internal/graphserve`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** model-endpoints-T037

### model-endpoints-T039: `ygg doctor` at the switch

- **Acceptance criteria:**
  - [x] The check of the model server is gone, and so are the warnings about a role that holds a key.
  - [x] It checks that the image of the gateway is there when an endpoint is used, whatever its kind.
  - [x] It names the folders of a socket that a dead run left, and each model whose name on the server is the path of a file.
  - [x] `ygg doctor --gpu` runs when it is asked for, since no `models` block can call for it any more.
  - [x] The architecture page, "Credentials", reads as R1, and no line of it says that a session holds a key.
- **Requirement:** R1, R32
- **Named test:** `internal/cli/doctor_models_test.go` is removed; `doctor_gpu_test.go`: `TestDoctorGPUWithoutModels`, new; `doctor_endpoints_test.go`: `TestDoctorAsksForTheGatewaysImage`
- **Files:** `internal/cli/{doctor,doctor_host,modelserver,gpu,models}.go`, `docs/architecture.md`
- **Shown by:** `go test ./internal/cli`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** model-endpoints-T032

### model-endpoints-T040: the smoke tests, and one with no graphics card

- **Acceptance criteria:**
  - [x] A real server: on the build of the whole, a `llama-server` of its own, with the image and model file of T018, is reached through the socket. The small request passes, and one session gets a whole answer. The step may then fail, since such a model does no work.
  - [x] A whole run: with a stand-in behind the socket, a run at an own endpoint ends done. A whole session with a real model on a real server is T045's.
  - [x] One run uses three stand-ins: `claude`, `openrouter` and an own endpoint. Each credential is in its own gateway and nowhere else, and each is planted and found.
  - [x] A scripted session prints its environment and tries the address of the provider and of the server. It shows no credential and reaches neither.
  - [x] After `kill -9` of `ygg` in the middle of an answer, no session took the cut answer for whole, and `ygg run resume` works.
  - [x] One graph runs wholly at home, wholly on the stand-in of `openrouter`, and split by step, with three run files and no other change.
- **Requirement:** R1, R21, R23, R26
- **Named test:** `scripts/ygg-smoke-local.sh` (new) and `scripts/tests/ygg-smoke-local.test.sh`; Odin's `TestGatewaySmoke`, new cases, which are the last commit of PR12
- **Files:** `scripts/ygg-smoke-local.sh`, `scripts/ygg-smoke-gateway.sh`, their tests, `scripts/README.md`
- **Shown by:** the last line of both scripts, `PASS`
- **Layer:** the yggdrasil umbrella
- **Size:** L
- **Depends on:** model-endpoints-T018, model-endpoints-T033, model-endpoints-T035, model-endpoints-T038, model-endpoints-T039

### model-endpoints-T041: this umbrella's scripts write the new config

- **Acceptance criteria:**
  - [x] No script here writes `credentials`, `models`, a role's `price` or a model's name with `openrouter/` or `local/`.
  - [x] `ygg-smoke-real.sh --implementer` takes an agent and a model, and `--serve` says where.
  - [x] The other smoke scripts write scripted roles or take the config of the operator, and `bench/harbor/` writes no config. They need no change, and their tests are the guard.
- **Requirement:** R2, R7
- **Named test:** `scripts/tests/ygg-smoke-real.test.sh`
- **Files:** `scripts/ygg-smoke-real.sh`, and the header of a script that names an old block
- **Shown by:** all of `scripts/tests/`
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** model-endpoints-T012

### model-endpoints-T042: the company's scripts write the new config

- **Acceptance criteria:**
  - [x] `ygg-proof-run.sh`, `ygg-smoke-pi.sh`, `experiment-frozen-task.sh`, `experiment_engine.py` and `experiment_advance.py` write `endpoints` and take the place from a run file. The place of an arm is its run file.
  - [x] `experiment.py` and `experiment-smoke.py` pass the endpoints and the run file of an arm on. `--models` is left only where `ygg-models.sh` is called.
  - [x] `ygg-models.sh` still runs the server until M5, and prints the endpoint's entry for the config.
  - [x] The blind copy for a retrospective hides the names of endpoints and the endpoints' own names of models. The test plants each and finds none.
  - [x] The example configs in `scripts/testdata/` are the new form.
- **Requirement:** R2, R7, R30
- **Named test:** `scripts/tests/ygg-proof-run.test.sh`, `ygg-smoke-pi.test.sh`, `experiment-engine.test.sh`, `experiment-advance.test.sh`, `experiment-cli.test.sh`, `experiment-smoke.test.sh`, `experiment-retro-copy.test.sh`
- **Files:** the scripts named above, `scripts/experiment-retro-copy.py`, `scripts/testdata/proof/factory.proof.example.yaml`, the skill `experiment`
- **Shown by:** those tests
- **Layer:** ouroboric (`scripts/`, `.agents/skills/experiment`)
- **Size:** L
- **Depends on:** model-endpoints-T012, model-endpoints-T038

### model-endpoints-T043: the specs say what is true

- **Acceptance criteria:**
  - [x] The v0 spec reads as R33, R34, R35, R37, R38, R39 and R40, and its example has no `openrouter/`.
  - [x] The local models spec has the note of R36 at its head.
  - [x] No other line of the v0 spec says that a session holds a key or that a role names a price.
- **Requirement:** R33, R34, R35, R36, R37, R38, R39, R40
- **Named test:** none; `pre-commit run` on the files, and a search for the old words
- **Files:** `docs/2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md`, `docs/2-engineering/specs/2026-10-25-local-models.md`, `docs/assets/diagrams/sandbox-boundary.d2` and its two rendered files
- **Shown by:** the pull request
- **Layer:** the yggdrasil umbrella
- **Size:** M
- **Depends on:** model-endpoints-T039

### model-endpoints-T044: the designs, the pages and the notes

- **Acceptance criteria:**
  - [x] Each document of [the table below](#the-documents) has its change.
  - [x] The page on endpoints shows how to connect OpenRouter, a `llama-server` and two other common servers. It says what is untested. It also says that a session can pass a dollar cap, since caps are checked between sessions.
  - [x] Only the page and the notes that an operator needs at the switch have to be there then. A note in an older design may follow it.
  - [x] The page has the steps of an operator at the switch, in their order.
- **Requirement:** the part "For the plan" of the delta
- **Named test:** none; `pre-commit run` on the files
- **Files:** those of the table
- **Shown by:** the pull requests
- **Layer:** the yggdrasil umbrella, ouroboric
- **Size:** M
- **Depends on:** model-endpoints-T039

### model-endpoints-T045: the runs by a person

Done on 2027-01-01, after the merges and not before them: [the result](proposal.md#a-person-ran-it-with-real-providers).

- **Acceptance criteria:**
  - [ ] The build is that of the tops of all stacks after their last rebase, made beside the installed `ygg`. CI and T040 passed on it. No pull request of a stack was approved before. **Not met, and accepted by the founder on 2027-01-01:** the pull requests were approved and merged before these runs. The build was that of the merged `main` branches, whose files are those of the tops. CI and T040 had passed on those files.
  - [x] The founder ran one graph with Claude Code, one model on OpenRouter and one on a local server, under a dollar cap. It ended done. Claude Code's answers were not compressed.
  - [x] In that run, a session on OpenRouter and one on the local server ran a script of ours that looks in the environment and tries both addresses. It prints counts and words, never a value. It found no credential and reached neither.
  - [x] A run started while the local model was not loaded. The small request loaded it, or the message said what to do.
  - [x] The dollars in the ledger for the sessions on OpenRouter equal the sum that the provider reported. They do, but for the rounding of the provider's page.
  - [x] The date, the cost and the result are in the proposal's Notes, by PR15. They stand in its part on the proofs.
- **Requirement:** the four conditions of the proposal; R18, R24, R29
- **Named test:** none; they are runs
- **Files:** the note, and `scripts/testdata/endpoints/` with the graph, the run file and the script
- **Shown by:** the runs' ids and the note
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** model-endpoints-T040

### model-endpoints-T046: the switch

Done on 2027-01-01, but not in the order of the plan: [the result](proposal.md#the-switch-was-made). The criteria that are not met are about that order and the approvals. What happened in another order cannot be made good by more work, so the founder accepted it on 2027-01-01.

- **Acceptance criteria:**
  - [ ] The four conditions are met on one build, and nothing was pushed to PR2 to PR14 after it. The branch `endpoints-checked` is there in Gungnir and Gleipnir, and a fresh clone has built Gleipnir and Odin from it. **Not met, and accepted by the founder on 2027-01-01:** the first condition was met before the merges, the other three after them. They were met before a pointer moved, on files equal to the tops. No branch of PR2 to PR14 was rewritten after its pull request was opened.
  - [ ] Gungnir's merged `main` equals that build, file for file, before Gleipnir merges, and Gleipnir's before Odin merges. **Not met, and accepted by the founder on 2027-01-01:** each merged `main` equals the checked build, file for file, but that was compared after all the merges. Odin merged before Gleipnir.
  - [ ] Auto-merge was off on each pull request before its approval. PR13 and PR14 were approved only when linked with PR15 and PR16. **Not met, and accepted by the founder on 2027-01-01:** auto-merge was off on PR2 to PR14, but on for PR15 and PR16, which merged three seconds after their approval. PR13 and PR14 were approved and merged alone, before PR15 and PR16 were there.
  - [x] The ticket that moves the pins to `main` is filed. It says who deletes `endpoints-checked` and when: the bot, in Gungnir and Gleipnir, after the pins of Gleipnir and Odin name commits of `main` and the pointers and the company's pin name those versions. Nobody deletes it before, since an operator's build needs it. It is ou-4hx.
  - [ ] The stacks merge in the order above. PR15 moves the three pointers together with PR13, and then PR16 the company's pin together with PR14. **Not met, and accepted by the founder on 2027-01-01:** the order was Gungnir, Odin, PR13, PR14 and then Gleipnir, within eight minutes. PR15 and PR16 followed in their order later that day.
  - [x] Jormungandr and Voluspa build and pass their tests in the umbrella with the new Gungnir. The check `test` of PR15 passed too.
  - [x] The operator ended or finished the waiting runs, wrote the new block, built the images, and `ygg doctor` shows no error. No `ygg` ran at the switch, and no process waited. Two stopped runs stayed as they were: one of an old test, and one that has a `ygg` of its own. An agent ran the commands at the operator's request.
  - [x] When a fault shows after the pin moved, the pin goes back, and the old config with it. The page says so. No fault has shown. The way back was rehearsed on an engine before the merges, and not tried on the operator's machine.
- **Requirement:** the proposal, "The switch"
- **Named test:** none; `make test` in the umbrella
- **Files:** the pointers, the note of T045 and the company's pin
- **Shown by:** the merged pull requests
- **Layer:** all
- **Size:** S
- **Depends on:** model-endpoints-T041 to model-endpoints-T045, and a-run-that-waits-T012

## The documents

| Document | What changes | Task |
| --- | --- | --- |
| the credential gateway design, and its change for Claude Code | a note: this change takes the place of step 3 | T044 |
| the agent adapters design and the pi adapter design, with their specs | one path for pi, a package for each kind of endpoint for OpenCode, the facts stand with the model | T044 |
| the layers design, §5.5 | a repository's defaults may not hold `endpoints`, `serve` or `replace`; they may hold a role's agent and model | T044 |
| the process library design and the graph editor design | a graph may name an agent and a model | T044 |
| the loop experiments design | the place of an arm is its run file | T044 |
| the change `a-run-that-waits` | a note: the credentials are those of the recorded places | T044 |
| the company's change of 2026-12-21 on commands, and its page on setting up a host | a note on the commands for models; the new `factory.yaml` | T044, in ouroboric |
| `docs/3-using/operations/local-models.md`, and the pages beside it that name the old config | a page on endpoints | T044 |
| the v0 spec and the local models spec | R33 to R40 | T043 |
| the scripts here | the new config | T017, T040, T041 |
| the company's scripts and the blind copy | the new config, the hidden names | T042 |
| the architecture pages of the leaves | with each behaviour | each task |

## The tickets

A ticket follows the tasks that wait for the same thing. A pull request may hold tasks of two tickets. No two tickets wait for each other: T021, T027 and T036 stand where that holds.

**When a ticket is closed.** For the tickets of T001 to T044, when its work is reviewed and tested and its commits are on the pushed branch of their pull request. They merge only at the switch, so a ticket that waited for its merge would hold every one after it. The reason of the close names the branch and says that the merge is part of ou-0mo.16.17. That ticket closes after the last merge, as the company's rule says. The founder decided this on 2026-12-31, for this change alone.

| Ticket | Tasks | Pull requests |
| --- | --- | --- |
| ou-0mo.16.7 | T001, T002, T003, T004, T036 | PR2, PR3 |
| ou-0mo.16.8 | T005, T006, T007, T008 | PR4 |
| ou-0mo.16.9 | T009, T010, T011, T012, T013, T014 | PR8, PR9 |
| ou-0mo.16.10 | T015, T016 | PR9 |
| ou-0mo.16.25 | T017, T018 | PR1 |
| ou-0mo.16.24 | T019 | PR1 |
| ou-0mo.16.11 | T020, T021, T023, T024, T025 | PR5, PR6 |
| ou-0mo.16.12 | T022 | PR6 |
| ou-0mo.16.14 | T027, T028, T030 | PR7, PR10 |
| ou-0mo.16.13 | T026, T029, T031, T032 | PR3, PR7, PR10 |
| ou-0mo.16.26 | T033, T034, T035 | PR11 |
| ou-0mo.16.15 | T037, T038 | PR12 |
| ou-0mo.16.16 | T039, T040, T041, T042 | PR12, PR13, PR14 |
| ou-0mo.16.27 | T043, T044 | PR13, PR14 |
| ou-0mo.16.17 | T045, T046 | PR15, PR16 |

## Every requirement and its tasks

| Requirement | Tasks | Requirement | Tasks |
| --- | --- | --- | --- |
| R1 | T031, T039, T040 | R21 | T028, T040 |
| R2 | T001, T002, T009, T041, T042 | R22 | T030 |
| R3 | T001, T009 | R23 | T031, T040 |
| R4 | T001, T010, T012 | R24 | T033, T045 |
| R5 | T003, T010 | R25 | T024, T034 |
| R6 | T002, T010 | R26 | T026, T029, T031, T032, T040 |
| R7 | T002, T011, T041, T042 | R27 | T031, T032 |
| R8 | T011, T012, T013 | R28 | T032 |
| R9 | T013, T014, T036 | R29 | T024, T037, T045 |
| R10 | T004, T006, T007, T008 | R30 | T036, T038, T042 |
| R11 | T005, T006, T007, T008 | R31 | T015 |
| R12 | T005, T007, T008, T012 | R32 | T016, T039 |
| R13 | T020, T027 | R33 | T043 |
| R14 | T027 | R34 | T043 |
| R15 | T021 | R35 | T043 |
| R16 | T017, T018, T019, T022 | R36 | T043 |
| R17 | T009, T020, T021, T027 | R37 | T043 |
| R18 | T023, T045 | R38 | T043 |
| R19 | T020, T024, T027, T035 | R39 | T043 |
| R20 | T025, T027 | R40 | T043 |

**Two parts that wait,** decided by the founder on 2026-12-31: a repository's suggestion for a role (R5), and the refusal of `endpoints`, `serve` and `replace` in a repository's defaults (R2). No code reads such defaults today. Both come with those defaults, from the layers design, and this change is complete without them.
