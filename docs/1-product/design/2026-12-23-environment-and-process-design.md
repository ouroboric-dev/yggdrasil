---
title: Environment, process and the end of realms design doc
status: proposed
date: 2026-12-23
related: [../charter.md, 2026-12-23-layers-design.md, 2026-12-23-project-shapes-design.md, 2026-12-23-standards-labels-judges-design.md, 2026-12-16-stacks-library-design.md, 2026-12-09-process-library-design.md, ../../5-research/2026-12-23-operator-journey-audit.md]
style: direction
---

# Environment, process and the end of realms design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Fable 5.2), from a conversation held 2026-12-23 |
| **Within** | Gleipnir builds a repository's environment and runs the checks; Gungnir holds the schemas of a rule's subject, a check's declaration and the leaves file; Odin applies the judges at each node, fetches libraries and layers, and sets up a new repository; the realm repositories end |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

This design is the second of two that carry out decision 5 of the
[operator journey audit](../../5-research/2026-12-23-operator-journey-audit.md). The first, the
[standards, labels and judges design](2026-12-23-standards-labels-judges-design.md), separated a standard from
its judge. This one gives the rest of what a realm does to its right owner, and ends the realm.

## 1. Summary

A realm is a repository that the factory needs before it can work on a language. It holds an image, check
scripts, a template, a prompt and a list of hosts. The founder could not say what a realm is for, and none of its
parts needs one realm per language. This design retires the realm.

```text
what a realm holds today            where it goes

the image with the toolchain        the repository's own Dockerfile
the services                        the repository's own compose file
the check scripts                   the layer that owns the rule (the first design)
which checks run, and when          the rule's subject and labels, applied at each node
the template of a new repository    a template, or the factory writes the setup and stops
the implementer's prompt            skills, and the repository's AGENTS.md
the hosts a run may reach           the repository's guarded settings
```

Three more things follow. A rule has a subject: a request, the process, an artifact, or code. The judges of a
rule run at the node where its subject appears, and not on the repository as a whole. A project may carry its
own graphs, steps, loops and skills. And the factory may be built from outside itself while this lands.

## 2. Intent

The founder's doubt, from the audit: "I'm just not understanding really what a realm is." Then, on what a realm
gives a repository: it "looked very similar to what I'd expect from a docker file, a devcontainer or a docker
compose". A realm also set a gate. A language without a realm could not be used, and the React realm could not
build a static page, because it required a backend and a client API.

The intent is that an operator brings a repository as it is. The repository says how it is built and run, with
the files that the trade already uses. The layers say what must be true of it. The factory adds only the things
that are its own: isolation, the judges, and the process.

## 3. Goals, non-goals, anti-goals

### Goals

- A repository in any language runs in the factory with no part written for that language in the engine.
- A person can enforce a standard on any part of the work: a request, the process, a spec, a plan, code.
- A rule about Go code does not bind the front end that sits in the same repository.
- A new repository starts from the stack that its spec chose, and a person approves its setup.
- A project carries its own process and skills, and shares a library by its address.
- The realm, its name and its fields leave the engine and the documents.

### Non-goals

- **Which standards Ouroboric enforces.** This design gives the means. The rules are the layers' own.
- **A period in which realms and the new model both work.** Yggdrasil is pre-alpha with one operator.
- **An index of templates, libraries or packs.** Each is found by its address.
- **The credential gateway.** It is the design of decision 6.

### Anti-goals

- **An agent chooses the rules for its own work.** A label, a subject or a classification that the working agent
  sets would let it decide what binds it.
- **A check from another party runs with the reach of the factory.** A pack's program gets no more than the code
  it judges.
- **The repository's files change what the sandbox isolates.** A Dockerfile says what is installed. It never
  says what is mounted, which user runs, or what the network reaches.

## 4. What is there today

- **Four realm repositories.** `nidavellir-go`, `helheim-go` and `midgard-react` are stacks. `niflheim-local` is
  a runtime realm: it holds no stack, and gives the services (Postgres, SeaweedFS), a start script and a
  product's root files.
- **A realm's `pack.yaml`** names its checks as commands, the ladder of a leaf (`leaf.checks`), a template, the
  files of the first commit, the implementer's prompt, the folder with its `Containerfile`, and the hosts a run
  may reach (`sandbox.egress`). The UI realm adds screen captures, rendered pages and the design input.
- **A project pins a realm for each leaf** in `leaves.yaml` (`realm`, `realm_version`), and one runtime realm.
  The operator's `factory.yaml` says where the realm checkouts are (`realms.dir`). A run uses a checkout only at
  the pinned version.
- **The work image has two layers.** Gleipnir builds the factory's layer on a stack image: the agents' programs,
  under `/opt/ygg`. Its `Containerfile` asks one thing of the stack image: `bash`, `timeout`, `git`, `sh`,
  `realpath`, `head` and `env`. The stack image is the realm's, with the check scripts copied in as root.
- **Gleipnir writes the dev container and compose files of a sandbox itself,** and refuses most keys in what it
  reads back (`sandbox/validate.go`): lifecycle commands, mounts, features, variables, the user, `image` and
  `build`; in compose, `ports`, `build`, `privileged`, `secrets` and others. A repository's own
  `devcontainer.json` could not be run as it is.
- **Odin runs a check by its name in the realm's ladder,** as a command in the work container, after an attempt
  and at a pointer move (`runChecksWith`). No check runs on a spec, a plan or the graph.
- **Artifacts have types.** Gungnir names a contract for each: `ygg.design/v1`, `ygg.spec/v1`, `ygg.plan/v1`,
  `ygg.proposal/v1`, `ygg.process/v1` and others. A node of a graph declares what it outputs.
- **Process libraries are folders on the host.** `factory.yaml` names each by an absolute path
  (`libraries.<name>.dir`). A library's levels are steps, loops and graphs. Havamal's skills are embedded in the
  `ygg` program; an operator may add a private folder (`skills.private_dir`).
- **The realm is in about 120 Go files** of Gungnir, Gleipnir and Odin, outside the tests.
- **The company's one-way-in standard** already asks every repository for a Makefile with shared targets, a
  `compose.yaml` with run targets, and CI steps that only call `make` (`OU-WI-01` to `OU-WI-03`).

## 5. The design

### 5.1 The repository's environment

**Decided.** A repository's environment is its own standard files: a Dockerfile, a dev container, a compose
file. The factory needs no realm to know how a repository is built and run.

**Proposed.** The factory does not run those files as they are, because a dev container file may mount the
host, add capabilities and run commands on the host. It reads three things from them, and keeps writing the
sandbox itself:

| The repository's file | What `ygg` takes | What `ygg` ignores, and says so |
| --- | --- | --- |
| The Dockerfile (or `Containerfile`) | The stack image: `ygg` builds it and puts the factory's layer on it | nothing |
| `.devcontainer/devcontainer.json` | Only which Dockerfile and build stage to use, when it names one | every other key: mounts, features, lifecycle commands, variables, the user |
| `compose.yaml` | The services: image, variables, ports to reach, health check | `build`, published ports, mounts of the host, and every key Gleipnir refuses today |

- **The dev container file stays for people.** A person who opens the repository in an editor gets the same
  toolchain as the factory, from the same Dockerfile.
- **`ygg` names what it ignored** in `ygg doctor` and at the start of a run, so no one believes a mount or a
  variable reached the sandbox.
- **The image asks what it asks today:** `bash`, `timeout`, `git`, `sh`, `realpath`, `head` and `env`. `ygg`
  refuses an image without them, by name.
- **Where the Dockerfile is.** `ygg` looks for the one the dev container file names, then `Dockerfile`, then
  `Containerfile`, at the repository's root. A repository names another in `.ygg/guardrails/environment.yaml`.

**Proposed.** The environment is guarded, and read at the run's starting commit:

```yaml
# .ygg/guardrails/environment.yaml (every key is optional)
version: 1
dockerfile: build/dev.Dockerfile     # when it is not found by the rule above
target: dev                          # the build stage
compose: compose.yaml
service: app                         # the compose service that is the work container, when compose builds it
egress: [proxy.golang.org, sum.golang.org]   # hosts a run may reach on port 443, beside the model APIs
```

- **The Dockerfile, the compose file and this file are guarded in every repository,** by the engine and not by a
  list a repository may forget. A task that changes one stops at `guardrail-change`, and the run goes on with
  the environment of its starting commit.
- **The build runs what a person merged.** Building a Dockerfile runs its commands on the host's engine with the
  network open. That is acceptable for a file that passed a pull request, and for no other: a run never builds
  an environment that it wrote itself before a person approved it (§5.6).
- **A layer rules on environments as it rules on code.** "Base images come from the mirror, by digest" is a rule
  with a check that reads the Dockerfile. The hosts in `egress` are bounded the same way: a layer's rule may
  list the hosts that are allowed.
- **A repository with no Dockerfile is refused** with the command that writes one (§5.6). The factory ships no
  default image: a default would be a realm again.

**Proposed.** Services come from the repository's compose file. A sandbox starts each service that the work
container's service depends on, from its image (by digest), on the sandbox's own network. A local run is the
repository's own `make` target on the same file, as `OU-WI-02` asks. The generated secrets and settings that the
runtime realm writes today become files of a template (§5.6).

### 5.2 A rule has a subject

**Decided.** A standard may be about any part of the work, and its judges run where that part appears. The
founder's examples:

- A spec follows a set template. The rule is judged at the node that outputs a spec. A graph with no spec does
  not enforce it.
- Large initiatives are built spec-first. The rule is judged on the shape of the graph, not inside a node.
- A Go service uses one logging library. The rule is judged at an implementation node that wrote Go service
  code, and not across the whole repository.

**Decided.** These are examples of what an owner may want. The design does not enforce them. It must let the
owner of a standard enforce it. A standard that no judge can evaluate may not deserve to exist.

**Proposed.** A rule names its subject, on a line beside `Applies to:`. Five subjects exist:

| `Subject:` | The rule is about | Its judges run | A failure |
| --- | --- | --- | --- |
| `request` | the brief or the tracker item | once, before the first session | refuses the run, or stops it for a person |
| `process` | the graph the run will follow, resolved and flattened | once, before the first session | refuses the run |
| `artifact <type>` | an output of that contract, such as `spec` or `plan` | when a node outputs one, before its approval point | goes back to the node's session, as a failed check does |
| `code` (the default) | the files a task changed | in the task's loop, after an attempt | goes back to the implementer |
| `change` | everything the run changed, in every repository | before delivery, where the acceptance checks run today | goes back to the run's last loop, or stops for a person |

```markdown
## EX-SP-02 (MUST) A spec follows the specify template
Subject: artifact spec
Judge: deterministic
```

- **The connection is the type, never a node's name.** A graph that someone changed keeps its rules, because its
  nodes still declare what they output. A check names no graph and no node.
- **The types are Gungnir's contracts,** by their short names. A layer cannot invent a type; a new one is a new
  contract.
- **A rule with no judge is shown to its owners.** `ygg layers show` and the lint of the layer's repository
  list each rule that no check enforces and no reviewer's instruction names. It is a warning: a rule may be
  written before its judge. This is the founder's test of whether a standard can exist.
- **A layer that requires a process needs nothing more.** "Runs use one of these graphs" and "an approved spec
  comes before implementation" are rules with `Subject: process`. Their check reads the flattened graph, which
  Odin already makes before a run starts. This is the form that the first design left to this one.

### 5.3 The labels of the work

**Decided.** For code, the labels belong to the work done in a node. A repository with a Go backend and a
JavaScript front end keeps a map of its folders, and a rule fires where a task touched matching files.

**Proposed.** An agent never chooses the labels of its own work. They come from facts that the agent cannot
pick, or from a judge that a layer defined:

| Subject | Where its labels come from |
| --- | --- |
| `code` | the files the task changed, looked up in the `paths:` of the guarded `.ygg/guardrails/labels.yaml` |
| `change` | the same, for every file the run changed |
| `artifact` | its type, and the labels of the repositories the run works on |
| `process`, `request` | the labels of the repositories the run works on, and the labels a classifying judge gave |

- **The text and the verdict differ on purpose.** The implementer is given every rule that binds the repository,
  so it knows them before it writes. The judges run by the files it then changed. A task that touched only
  `web/` is not judged by a Go check.
- **A file under no labelled path** takes the labels of the whole repository.
- **This replaces the binding of the first design for the judges.** `ygg layers show` still lists, for a
  repository, every rule that may bind work in it.

**Decided.** The owner of a standard defines how it is evaluated, a classification included. A person's
statement in the request is one way. A small, fast model that triages the request is another.

**Proposed.** So a judge may return a classification: labels on the work, which later rules use.

- **A classifying judge is a judge of a layer,** deterministic or not, with `Subject: request`. It runs first.
- **It gives only labels that its layer defines** as labels of work, in `standards/labels.yaml`, apart from the
  labels of code. `large-initiative` is one.
- **A person's statement is a label in the request.** The brief or the tracker item carries it, and a
  classifying judge may question it, as one questions a repository's labels.
- **The record says who labelled what:** the judge, or the person.

Then "large initiatives are built spec-first" is one rule, with `Subject: process` and
`Applies to: large-initiative`, and its owner chose how "large" is decided.

### 5.4 Where a layer keeps its checks, and where they run

**Decided.** A check runs in the repository's container, or in a container of its own. Each check says which.

**Proposed.** A layer keeps a check in a folder of its own, beside its rules: `standards/checks/<name>/`, with
the declaration of the first design and the program. A pack has the same layout. The declaration gains what
this design adds:

```yaml
# standards/checks/go-tdd/check.yaml
name: go-tdd
enforces: [EX-QA-01]
applies_to: go
subject: code                        # one of the five; the default is code
in: repository                       # or: image
command: [./go-tdd.sh]               # relative to the check's folder
---
# standards/checks/spec-template/check.yaml
name: spec-template
enforces: [EX-SP-02]
subject: artifact spec
in: image
image: ghcr.io/example-org/spec-lint@sha256:…   # by digest
command: [spec-lint, /work/artifact.json]
```

| | `in: repository` | `in: image` |
| --- | --- | --- |
| It runs | in the work container, with the repository's toolchain | in a container that `ygg` starts from the check's image |
| The program | mounted read-only from the layer, at its resolved commit | is in the image |
| It reads | the work, as the agent saw it | the work or the artifact, mounted read-only |
| Network | the sandbox's allow-list | none, unless the declaration lists hosts and a layer allows them |
| The agent | may run it while it works | cannot run it, and never sees it |
| Fits | tests, linters, builds | scanners, comparisons, checks of a spec or a graph, anything from another party |

- **No image is rebuilt for a check.** Today the scripts are copied into the realm's image. `ygg` mounts them
  instead, read-only and owned by root, so a layer's change of a check reaches the next run with no build.
- **A check in the repository's container gets no more than the agent had.** No credential, no wider network,
  no mount the agent lacked. It also runs where the agent worked, so it defends itself as the realm scripts do
  today, such as by verifying the dependency cache.
- **A check of a pack runs in its own image,** unless the layer that includes the pack says otherwise for that
  check. That is the isolation of another party's program: it reads the work and returns a result, and reaches
  nothing else.
- **A check that is not `subject: code` or `change` runs in an image.** No work container exists before the
  first session, and an artifact needs no toolchain.
- **`ygg` fetches the layers it resolved,** checks included, at the commits it resolved them to, into its own
  folder on the host. A run records each layer's commit.

### 5.5 The process a project carries

**Proposed.** A project carries its own process in `.ygg/process/`, a library like any other: graphs, steps and
loops, with a `library.yaml`. Its skills are in `.ygg/skills/`. A repository's `AGENTS.md` stays what it is: the
knowledge of the repository, which every session reads.

- **`ygg` reads both at the run's starting commit,** and a run never follows a process that it changed itself.
- **Both are guarded by the engine,** with `.ygg/factory.yaml`. The defaults file chooses the next run's graph
  and roles, so a task that changes it stops at `guardrail-change`. The layers design left it unguarded; this
  corrects that.
- **A shared library has an address.** `.ygg/factory.yaml` names each by its repository and a commit, and `ygg`
  fetches it into its own folder. Today a library is a folder that the operator cloned by hand.

```yaml
# .ygg/factory.yaml of a project
default_graph: project/change        # a graph of .ygg/process/
libraries:
  voluspa: {source: https://github.com/ouroboric-dev/voluspa, commit: 1bdf6e1399aa717778e944efc8726d341176ea1d}
```

- **The operator may still point a library at a folder,** in their own `factory.yaml`, to work on a library. The
  run's record says so, and a layer's rule with `Subject: process` may refuse it.
- **A layer that requires graphs carries them the same way:** a library in the layer's repository, named by a
  rule with `Subject: process` (§5.2). This is the optional path of the first design.
- **Stack knowledge is a skill.** What a realm's implementer prompt says today, such as how a Go module is laid
  out, becomes a skill with labels. A session gets the skills whose labels match its work, as the rules do.

### 5.6 A new repository, and its stack

**Decided.** The tech stack is a decision of the design, and the spec states it, bounded by the layers. For a new
repository the factory writes the environment and stops for the operator's approval, unless the standards or the
guardrails say otherwise.

**Proposed.** The spec states, for each repository it creates, its labels (the first design) and how it starts:
from a template, or from nothing.

- **A template is a folder with an address:** a repository and a commit, or a folder of a pack. It holds the
  files of a first commit: a Dockerfile, a Makefile with the shared targets, a compose file, CI, `AGENTS.md`,
  and the labels it gives. It holds no checks: those come from the layers, by the labels.
- **With no template, a setup step writes those files.** It is a step of the process, run by a session, with
  the spec's stack and the layers' rules as its inputs.
- **Then the run stops at a new approval point, `environment`.** The person reads the Dockerfile before
  anything builds it. On approval `ygg` builds the image, and the run goes on in it. This keeps §5.1: no
  environment is built before a person saw it.
- **The standards may say otherwise.** A layer may list templates whose use needs no stop, because its owners
  reviewed them. A layer's floor may put `environment` in `stops`, and then it always stops.
- **The same setup step serves an existing repository with no Dockerfile:** `ygg project init` offers it, and
  its result is a pull request like any other.

### 5.7 The end of realms

**Decided.** The realm is retired as a concept, and its names with it. The order of the conversion does not
matter. Yggdrasil is pre-alpha with one operator, and breaking things is accepted where it lets the work move
faster.

**Proposed.** Each part of a realm goes to one owner, and the engine loses the fields:

| Today | Becomes |
| --- | --- |
| A realm's check scripts | checks of Yggdrasil's reference pack, each with its rules written and its declaration |
| `leaf.checks`, the ladder | nothing: a rule's subject and labels decide what runs. A loop may order the checks it runs |
| `accept`, the scenarios check | checks with `Subject: change` |
| The captures, the rendered pages, the design input of the UI realm | checks and labels (`web`, `ui`); the rendered check has `Subject: artifact ui` |
| A realm's `Containerfile` | a base image that the templates' Dockerfiles start from, published by digest |
| A realm's template and first commit | a template of the pack |
| The implementer's prompt | a skill with labels |
| `sandbox.egress` | `egress` in the repository's environment file |
| The runtime realm's services, start script and root files | a compose file and a Makefile in a template |
| `realm`, `realm_version` and `runtime` in `leaves.yaml` | removed; a leaf keeps its description, what it consumes, its labels and its template |
| `realms.dir` in `factory.yaml`, the `realm` package of Odin, `Pack` in Gungnir | removed |
| The realm readiness rules (`standards/realms.md`) | removed; what still holds becomes rules for a pack |
| The four realm repositories | archived, once their content is in the pack |

- **The reference pack is one new repository,** the first pack of the first design: rules, checks, templates
  and skills for Go tools, Go APIs and web front ends. Ouroboric's layer includes it at a commit, as any company
  would.
- **A converted check is as strict as the script it came from.** Each realm's tests of its checks move with the
  check, and pass against it before the realm is archived.
- **No fallback.** When the realm fields go, a project that still pins one is refused with the command that
  converts it. The engine's own repositories and the products are converted in the same effort.

**Decided.** This initiative may be built from outside the factory. The factory builds itself in normal times,
and it may be broken while this lands. It builds itself again at the end.

## 6. Approaches considered, and the order of work

| Approach | What it trades | Verdict |
| --- | --- | --- |
| Keep realms, and make them easier to write | least work; the gate on a new language and the fused judge stay | turned down by the founder |
| One generic realm that reads the repository's Makefile | removes the gate; keeps a concept nobody could explain, and the image stays the factory's | turned down |
| Run the repository's dev container as it is | nothing to learn; a dev container may mount the host and run commands on it | turned down: it gives the sandbox away |
| **The repository's Dockerfile as the stack image, the layers' checks mounted or isolated, rules applied by subject** | the largest change; every part has one owner, and the engine holds no language | **chosen** |

**Proposed.** The order, each step with its own change proposal. Steps 1 and 2 are the earlier designs, and
everything sits on them:

1. **The layers** (the layers design): `ygg` resolves the chain and fetches it.
2. **Labels, the `Applies to:` line and a check's declaration** (the first design, steps 1 and 2).
3. **Checks from the layers.** The folder of a check, the mount, the isolated container, and the choice of a
   run's checks by subject and labels. The Go tool realm's six checks are the first to move.
4. **The environment from the repository.** The stack image from its Dockerfile, the services from its compose
   file, the environment file and its guard. Each engine repository gets its Dockerfile here.
5. **Subjects other than code:** `artifact`, `process`, `request` and `change`, and the classifying judge.
6. **The reference pack,** and the conversion of the other three realms and of the products.
7. **The realm leaves the engine:** the fields, the package, the documents, the repositories.
8. **A project's own process and skills,** and libraries by address.
9. **The setup step,** templates and the `environment` approval point.

After step 4 a repository in a language that no realm serves completes a run. After step 7 the factory builds a
change to its own engine again, and that run is the proof that the conversion is done.

## 7. Changes to other documents

- The first design: §5.4's paragraph "This design does not yet choose a run's checks by labels" ends with step
  3; its §5.3 binding by repository becomes the binding by work of §5.3 here; a check's declaration gains
  `subject`, `in`, `image` and `command`.
- The layers design: `.ygg/factory.yaml` is guarded in runs. Its §5.4 sentence that a floor's exception is "the
  first exception that a program applies" is wrong, and is corrected.
- The charter and the requirements page: the realm leaves the vocabulary, and "a realm exists for the language"
  leaves the requirements.
- The stacks library design (a draft): superseded by the reference pack.
- The process library design: a project's `.ygg/process/` is a library; a library has an address.
- `standards/realms.md`: removed at step 7.
- The repository map, the README files and the how-to guides that name a realm.

## 8. What comes after

- The credential gateway design (decision 6).
- Skills and tools for agents that drive `ygg`, then a tutorial that brings an outside repository through a run.
- One plan to build the four designs as one initiative.

## 9. Open questions

- **The name and the place of the reference pack's repository.** Creating a repository is the founder's.
- **What a base image is called and who publishes it,** once no realm builds one.
- **How large a first build may be.** A repository's Dockerfile may take long to build; today the realm images
  are built once with `ygg sandbox build`.

## 10. Left to the builder

- The grammar of the `Subject:` line and the short names of the contracts.
- How a failed check of an artifact returns to a session that is outside a loop, and how many times.
- The cache of built images, and when a changed Dockerfile rebuilds.
- Which compose keys of a service are kept, within what Gleipnir refuses today.
- The layout of `ygg`'s folder of fetched layers and libraries.
- How a skill carries labels, and how many skills a session is given.
- The command that converts a project which pins a realm.

## 11. Success

- A repository written in a language that no realm ever served, with a Dockerfile and a Makefile, completes a
  run. Nothing was added to the engine for it.
- A task that changes only the front end of a repository with a Go backend is judged by no Go check, and the
  run's coverage says why.
- A layer's rule on the form of a spec fails a spec at the node that wrote it, before a person is asked to
  approve it. A run on a graph with no spec is not judged by that rule.
- A layer's rule with `Subject: process` refuses a run whose graph breaks it, before any session starts.
- A check of an included pack runs in its own container, with the work read-only and no network.
- A run creates a repository from a spec that chose a stack with no template. It stops at `environment` with
  the Dockerfile to read, and builds nothing before the approval.
- A project's own graph in `.ygg/process/` runs, and a task that changes it stops at `guardrail-change`.
- No file of the engine names a realm, and the factory lands a change to its own engine.
