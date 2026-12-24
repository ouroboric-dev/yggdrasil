---
title: Environment, process and the end of realms design doc
status: accepted
date: 2026-12-23
related: [../charter.md, 2026-12-23-layers-design.md, 2026-12-23-project-shapes-design.md, 2026-12-23-standards-labels-judges-design.md, 2026-12-16-stacks-library-design.md, 2026-12-09-process-library-design.md, ../../5-research/2026-12-23-operator-journey-audit.md]
style: direction
---

# Environment, process and the end of realms design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Fable 5.2), from a conversation held 2026-12-23 |
| **Within** | Gleipnir builds a repository's environment and runs the checks; Gungnir holds the schemas of a rule's subject, a check's declaration and the project files; Odin applies the judges at each node, fetches libraries and layers, and sets up a new repository; the realm repositories end |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

This design is the second of two that carry out decision 5 of the
[operator journey audit](../../5-research/2026-12-23-operator-journey-audit.md). The other, the
[standards design](2026-12-23-standards-labels-judges-design.md), separated a standard from its judge. This one
gives the rest of what a realm does to its right owner, and ends the realm.

## 1. Summary

A realm is a repository that the factory needs before it can work on a language. It holds an image, check
scripts, a template, a prompt and a list of hosts. The founder could not say what a realm is for, and none of its
parts needs one realm per language. This design retires the realm.

```text
what a realm holds today            where it goes

the image with the toolchain        the repository's own Dockerfile
the services                        the project's own compose file
the check scripts and their tools   the layer that owns the rule (the standards design)
which checks run, and when          the rule's subject and labels, applied at each node
the template of a new repository    a template, or the factory writes the setup and stops
the implementer's prompt            skills, and the repository's AGENTS.md
the hosts a run may reach           the repository's guarded settings
```

Three more things follow. A rule has a subject: a request, the process, an artifact, code, or the whole change.
The judges of a rule run at the node where its subject appears, and not on the repository as a whole. A project
may carry its own graphs, steps, loops and skills. And the factory may be built from outside itself while this
lands.

## 2. Intent

The founder's doubt, from the audit: "I'm just not understanding really what a realm is." Then, on what a realm
gives a repository: it "looked very similar to what I'd expect from a docker file, a devcontainer or a docker
compose". A realm also set a gate. A language without a realm could not be used, and the React realm could not
build a static page, because it required a backend and a client API.

The intent is that the repository says how it is built and run, with the files that the trade already uses. The
layers say what must be true of it. The factory adds only the things that are its own: isolation, the judges, and
the process. Where a repository's files do not fit the factory's rules, the operator reshapes the repository: the
founder decided that in the audit.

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
- **The engine's own protocols for UI designs, scenarios and API contracts.** Decided: they stay features of the
  engine for now:
  the rendered and measured check of a UI design, the screen captures, the scenarios rung with its step patterns,
  and the copy of a consumed contract. They lose the realm as the place their commands come from (§5.7), and
  keep their form. Whether they become ordinary rules and checks is a later design.
- **The credential gateway.** It is the design of decision 6.

### Anti-goals

- **An agent chooses the rules for its own work.** A label, a subject or a classification that the working agent
  sets would let it decide what binds it.
- **A check from another party runs with the reach of the factory.** A pack's program gets no more than the code
  it judges.
- **The repository's files change what the sandbox isolates.** A Dockerfile says what is installed. It never
  says what is mounted, which user runs, or what the network reaches.
- **A guardrail of the sandbox is loosened without a person's decision.** The rules on images stay, and the
  rules on services change in two named points that the founder decided (§5.1).

## 4. What is there today

- **Four realm repositories.** `nidavellir-go`, `helheim-go` and `midgard-react` are stacks. `niflheim-local` is
  a runtime realm: it holds no stack, and gives the services (Postgres, SeaweedFS), a start script and a
  product's root files.
- **A realm's `pack.yaml`** names its checks as commands, the ladder of a leaf (`leaf.checks`), a template, the
  files of the first commit, the implementer's prompt, the folder with its `Containerfile`, the hosts a run may
  reach (`sandbox.egress`) and an acceptance stack. It also holds the wiring of a product: `needs`, `provides`,
  `settings` (such as a database URL filled from a service's host and port), `leaf.contract`, `contract_copy`,
  `scenarios`, `product.start` and `compose_version`. The UI realm sets `ui`, `captures` and `renders`.
- **A project pins a realm for each leaf** in `umbrella.yaml` (`realm`, `realm_version`), and one runtime realm.
  The spec stage writes them first in `leaves.yaml`, and init copies them. The same file already pins each
  process library at a commit. The operator's `factory.yaml` says where the realm checkouts are (`realms.dir`).
- **`pack.yaml` is not only a realm's.** A graph pack and the process pack of every library run are loaded by
  the same schema and the same package (`realm.LoadPlain`).
- **The work image has two layers.** Gleipnir builds the factory's layer on a stack image: the agents'
  programs, node, the secret scanner, the submit and check-result tools, and managed settings. Its
  `Containerfile` tests the stack image for `bash`, `timeout`, `git`, `sh`, `realpath`, `head` and `env`. It
  needs more that it does not test: a Debian-family C library that runs the node binary it copies in, linux on
  x64, and `sleep`, `find`, `chmod` and `mkdir`. The stack image is the realm's, with the check scripts and
  their tools (linters, scanners, a browser) installed as root.
- **A run never builds or pulls.** Only `ygg sandbox build` does. The build of a stack refuses a `FROM` that is
  not pinned by digest or comes from an argument, any `ADD`, and a `COPY --from` an image. An image's tag is a
  hash of its build context. A scratch session (design, spec, plan) runs on a stack image that the factory
  ships.
- **Gleipnir writes the dev container and compose files of a sandbox itself,** and refuses them unless they
  equal what it rendered (`sandbox/validate.go`). No code reads a repository's own dev container or compose
  file. What it writes never holds lifecycle commands, mounts, features, a user, a published port, a `build`,
  a variable with a secret's name, or a `$` in a value.
- **The services of a sandbox come from the packs:** the leaf's realm, the realms of the leaves it consumes,
  and the runtime realm. Each has an image by digest, made-up development values and ports. A sandbox gives a
  service no volume and no health check; those are for a local `make up` only.
- **Checks run in four places.** A loop runs the ladder after an attempt, typed (`ygg.check/v1`), scoped to
  the changed files, with the scenarios that are due. A merge node runs checks again. A pointer node runs the
  leaf's checks and the acceptance checks, in a snapshot of the whole project on the realm's acceptance stack.
  The names come from the graph node (`checks:`, `acceptance:`) and are looked up in the realm.
- **Some checks already judge an artifact,** and they are the engine's own: the schema of every typed output
  at submit, the owner-decisions check that sends a spec back once, the Definition of Ready of a plan, and the
  rendered and measured check of a UI design before its approval point. No layer can add one.
- **Agent and loop nodes declare what they output,** by a contract of Gungnir: `ygg.design/v1`, `ygg.spec/v1`,
  `ygg.plan/v1`, `ygg.proposal/v1` and others. Nodes such as `init`, `merge`, `pointer` and `publish` declare
  none.
- **A library run has a flattened graph before its first session** (`graph.yaml` in the run's process folder).
  It still holds `foreach` bodies and `when:` conditions, so the tasks are not known then. A run on a graph pack
  has none.
- **A session gets the skills its node names,** as text in its prompt. The set is fixed and hashed before the
  run. Havamal's four skills are embedded in `ygg`; an operator may add a private folder. None is about a
  stack: a realm's implementer prompt reaches a session through `realm: leaf` on the node.
- **The realm is in 111 Go files** of the engine outside the tests, with about 2,000 mentions. It is also in
  223 test files, 168 schemas, prompts and fixtures, the graphs of Voluspa (`realm: leaf`, `when: ui-realm`,
  the `realm_rules` input), 41 scripts and about 260 documents.
- **The company's one-way-in standard** asks every repository for a Makefile with shared targets, and software
  that runs for a `compose.yaml`; a product's is at its umbrella (`OU-WI-01`, `OU-WI-02`). It says that
  `make check` runs every check the factory judges by (`OU-WI-06`), and that the factory starts the
  repository's own compose file, which a task may change (`OU-WI-07`). The engine does not do the last yet.

## 5. The design

### 5.1 The repository's environment

**Decided.** A repository's environment is its own standard files: a Dockerfile, a dev container, a compose
file. The factory needs no realm to know how a repository is built and run.

**Proposed.** The factory does not run those files as they are, because a dev container file may mount the
host, add capabilities and run commands on the host. It reads three things, and keeps writing the sandbox
itself:

| The file | What `ygg` takes | What `ygg` leaves out, and says so |
| --- | --- | --- |
| The repository's Dockerfile (or `Containerfile`) | The stack image: `ygg` builds it and puts the factory's layer on it | nothing, and it refuses what the build refuses today |
| The repository's `.devcontainer/devcontainer.json` | Only which Dockerfile and stage to use, when it names them | every other key |
| The project's `compose.yaml` | The services: image, development values, the ports to reach | `build`, published ports, mounts, substitutions, and every key the sandbox never writes today |

- **The dev container file stays for people.** A person who opens the repository in an editor gets the same
  toolchain as the factory, from the same Dockerfile.
- **`ygg` names what it left out** in `ygg doctor` and at the start of a run, so no one believes a mount or a
  variable reached the sandbox.
- **Where the Dockerfile is.** `ygg` looks for the one the dev container file names, then `Dockerfile`, then
  `Containerfile`, at the repository's root. A repository names another in its environment file.
- **A repository with no Dockerfile is refused** with the command that writes one (§5.6). The factory ships no
  default image for a repository: a default would be a realm again. Scratch sessions keep theirs.

**Decided.** The rules of the build stay for now, and the repository meets them. This follows the founder's
earlier decision that the operator reshapes a repository to fit.

**Proposed.** In detail:

- **The base is pinned by digest,** with no `ADD` and no base taken from an argument, as the build of a stack
  refuses today.
- **The image runs the factory's layer.** Today that means linux on x64 with a Debian-family C library and the
  tools of §4. `ygg` tests all of it when it builds, and names what is missing. An Alpine image is refused
  until the factory's layer no longer needs the C library.
- **The image works as the sandbox runs it:** as the operator's user, with no capabilities and an empty home. A
  toolchain installed under root's home does not.
- **The build context is a folder the environment file names,** and the repository's root by default. A
  repository keeps its image small and stable by naming a folder that holds the Dockerfile and what it copies.
- **A run still builds nothing.** `ygg` builds before the first session, from the run's starting commit, as
  `ygg sandbox build` does today, and reuses an image whose context did not change. The two moments at which a
  person approved a new environment are the exception (below, and §5.6).

**Proposed.** The environment is guarded, and read at the run's starting commit:

```yaml
# .ygg/guardrails/environment.yaml (every key is optional)
version: 1
dockerfile: build/dev.Dockerfile     # when it is not found by the rule above
context: build                       # the build context
target: dev                          # the build stage
egress: [proxy.golang.org, sum.golang.org]   # hosts a run may reach on port 443, beside the model APIs
```

- **The build context, the dev container file and this file are guarded in every repository,** by the engine
  and not by a list a repository may forget. So is the project's compose file.
- **A task that changes one stops at `guardrail-change`.** When the person approves, `ygg` builds the new
  environment and the run goes on in it. A task that needs a new system package can then pass in the run that
  adds it, and nothing a person did not read was built.
- **A layer rules on environments as it rules on code.** "Base images come from the mirror" is a rule with a
  check that reads the Dockerfile. A layer's rule may also list the hosts that `egress` may name.

**Proposed.** Services come from the compose file of the project: the umbrella's, or the single repository's.
A sandbox starts the services that the repository's own service depends on. The wiring that a realm's `settings`
does today (a database URL from a service's host and port) is written in the compose file as the service's
environment, and `ygg` gives the work container the environment of the repository's own service.

**Decided.** The sandbox's rules on a service are loosened narrowly, with rules, so that ordinary compose files
work with small edits. This changes a guardrail, and the founder decided it.

**Proposed.** Two allowances, and no more:

- **A literal development value under a name that looks like a secret,** such as `POSTGRES_PASSWORD: dev`. It
  is allowed only for a service on the sandbox's closed network, which has no route out, and never for the work
  container. The value is written in the file. `ygg` says at the start of a run which such values it took.
- **A health check,** so that the work waits for a service that is up.

Everything else holds as today: an image by digest, no `$` in a value and no file of variables, no mount, no
published port, no `build`, at most eight services. A secret that is real never goes in the file; the
credential gateway is the way for those. The tests of the sandbox gain a case for each allowance and for each
refusal that stays. Step 6 of §6 starts with a spike that takes real compose files and counts what the two
allowances admit.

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

| `Subject:` | The rule is about | Its checks run | A failure |
| --- | --- | --- | --- |
| `request` | the brief or the tracker item | once, before the first session | refuses the run |
| `process` | the graph the run will follow, flattened | once, before the first session | refuses the run |
| `artifact <type>` | an output of that contract, such as `spec` or `plan` | when a node outputs one, before its approval point | goes back to the node's session, as the owner-decisions check does today |
| `code` (the default) | the files a task changed | in the task's loop after an attempt, and again at its merge | goes back to the implementer |
| `change` | everything the run changed, in every repository | at each pointer move, where the acceptance checks run today | fails the move, as an acceptance check does |

```markdown
## EX-SP-02 (MUST) A spec follows the specify template
Subject: artifact spec
Judge: deterministic
```

- **The connection is the type, never a node's name.** A graph that someone changed keeps its rules, because
  its nodes still declare what they output. A check names no graph and no node, and a graph node no longer
  names checks: the kind of a node says which subject is judged there.
- **The types are the contracts that a node may output,** by their short names. A layer cannot invent one.
- **A check of an artifact is given the typed output,** the JSON that the node submitted, and its published
  text when the engine can write it before the approval point.
- **`process` rules need a library run.** Every run becomes one when graph packs go (§5.7). The check sees the
  flattened graph with its conditions, and not the tasks, which no one knows before the plan.
- **A rule with no judge is shown to its owners.** `ygg layers show` and the lint of the layer's repository
  list each rule that no check enforces and no reviewer's instruction names. It is a warning: a rule may be
  written before its judge. This is the founder's test of whether a standard can exist.
- **A layer that requires a process needs nothing more.** "Runs use one of these graphs" and "an approved spec
  comes before implementation" are rules with `Subject: process`. This is the form that the standards design
  left to this one.

**Proposed.** The engine runs the deterministic judges of every subject. It adds no session that the graph does
not name. A non-deterministic judge of a request, a process or an artifact is a node of the graph: a reviewer of
the spec, or a session that classifies the request. A layer that wants one requires a graph that has it, with a
`process` rule. The coverage of a run says, for each bound rule, which judges there were, and "none" where the
graph had no reviewer for that subject.

### 5.3 The labels of the work

**Decided.** For code, the labels belong to the work done in a node. A repository with a Go backend and a
JavaScript front end keeps a map of its folders, and a rule fires where a task touched matching files.

**Proposed.** An agent never chooses the labels of its own work. They come from facts that the agent cannot
pick, or from a judge that a layer defined:

| Subject | Where its labels come from |
| --- | --- |
| `code` | the files the task changed, looked up in the `paths:` of the guarded `.ygg/guardrails/labels.yaml` |
| `change` | the same, for every file the run changed |
| `artifact`, `process`, `request` | the labels of each repository the run works on, and the labels of the work |

- **The text and the verdict differ on purpose.** The implementer is given every rule that binds the
  repository, so it knows them before it writes. The checks run by the files it then changed. A task that
  touched only `web/` is not judged by a Go check.
- **A file under no labelled path is judged as every part of the repository is.** A task cannot escape the Go
  rules by writing Go in a new folder, or by changing only a file at the root. The judge that questions labels
  reports the path, so a person labels it.
- **A file that was removed or moved counts** at the path it left and at the path it reached.
- **Labels are never joined across repositories.** A rule binds a run's artifact when one repository of the run,
  or one of its parts, meets `Applies to:` by itself.
- **Before a spec names the repositories it creates,** only the labels of the work exist.
- **This replaces the binding of the standards design for the checks.** `ygg layers show` still lists, for a
  repository, every rule that may bind work in it.

**Decided.** The owner of a standard defines how it is evaluated, a classification included. A person's
statement in the request is one way. A small, fast model that triages the request is another.

**Proposed.** So a judge may return a classification: labels of the work, which later rules use.

- **A layer defines the labels of work** in `standards/labels.yaml`, in a list apart from the labels of code.
  `large-initiative` is one. A rule's `Applies to:` may use both kinds.
- **A person's statement is a label in the request.** The brief or the tracker item carries it.
- **A deterministic classifier is a check** with `Subject: request`. It runs before the first session.
- **A model that classifies is a node of a graph,** which outputs a new contract, the labels of the work. Odin
  judges the `process` rules again when that node ends, and a failure then stops the run for a person.
- **The record says who labelled what:** the person, the check or the node.

Then "large initiatives are built spec-first" is one rule, with `Subject: process` and
`Applies to: large-initiative`, and its owner chose how "large" is decided.

### 5.4 Where a layer keeps its checks, and where they run

**Decided.** A check runs in the repository's container, or in a container of its own. Each check says which.

**Proposed.** A layer keeps a check in a folder of its own, beside its rules: `standards/checks/<name>/`, with
its declaration and its program. A pack has the same layout. The declaration of the standards design gains
what this design adds:

```yaml
# standards/checks/unit-tests/check.yaml
name: unit-tests
enforces: [EX-QA-02]
subject: code                        # one of the five; the default is code
in: repository                       # or: image
command: [./unit-tests.sh]           # relative to the check's folder; it calls `make test`
---
# standards/checks/go-static/check.yaml
name: go-static
enforces: [EX-GO-01]
applies_to: go
in: image
image: ghcr.io/example-org/go-checks@sha256:…   # by digest; it holds the linter and the toolchain
command: [go-static]
```

| | `in: repository` | `in: image` |
| --- | --- | --- |
| It runs | in the work container, with the repository's toolchain | in a container that `ygg` starts from the check's image |
| The program | mounted read-only from the layer, at its resolved commit | is in the image |
| Its tools | only what it carries in its folder, and the repository's `make` targets | are in the image, which the layer's owners build |
| It reads | the work, as the agent saw it | the work, a snapshot or the artifact, mounted read-only |
| Network | the sandbox's allow-list | none, unless the declaration lists hosts and a layer allows them |
| The agent | may run it while it works | cannot run it in its sandbox |
| Fits | running the repository's tests and build | linters, scanners, comparisons, checks of a spec or a graph, anything from another party |

**Decided.** The tools of the checks live in a dedicated repository, and not in a layer above. A project that
is a single repository has no layer above it, and must be served as well.

**Proposed.** That repository is a pack of the standards design: rules, their checks, and the images that hold
the checks' tools, which its owners build and publish by digest. Anyone includes it by its address and a commit
in `standards/packs.yaml`: a company's layer, or a single repository for itself.

- **A check never relies on a tool that the repository installed for it.** Today a realm's image holds the
  linters, the scanners and a browser, installed as root. If those moved into the repository's Dockerfile, the
  repository would hold a part of its own judge. So a check that needs a tool runs in an image that holds it,
  and a check in the repository's container only runs what the repository itself is: its tests and its build.
- **A single repository gets the same judges as a company's.** It includes the reference pack, and the checks
  and their images come from there. Rules and checks that it writes for itself stay in its own `standards/`,
  less protected, as the project shapes design says.
- **A layer's own check that needs a tool** names an image too. Where that image is built is the layer's
  choice: its own repository, or a dedicated one.

- **No image is rebuilt for a change to a check's program.** `ygg` mounts it read-only. Read-only is what
  holds: a bind mount cannot make root its owner.
- **A check in the repository's container gets no more than the agent had.** No credential, no wider network,
  no mount the agent lacked. It runs where the agent worked, so it defends itself as the realm scripts do
  today, such as by verifying the dependency cache.
- **A check of a pack runs in its own image,** unless the layer that includes the pack says otherwise for that
  check. That is the isolation of another party's program: it reads the work and returns a result.
- **A check whose subject is not `code` runs in an image.** No work container exists before the first session,
  an artifact needs no toolchain, and a `change` is a snapshot of several repositories.
- **One protocol for both.** A check writes its result, a `ygg.check/v1`, to a path that `ygg` gives it, and
  may write files (a screen capture, a report) to a folder beside it. Its exit code alone is a result with no
  detail. `ygg` tells it the scope, the changed files, as it does today.
- **A person and CI run the same checks** with a new command, `ygg check`, which resolves the layers and runs
  each check where its declaration says. A repository's `make check` calls it. The agent's sandbox runs only
  the `in: repository` ones.
- **`ygg` fetches the layers it resolved,** checks included, and pulls the checks' images, before the first
  session. A run records each commit and digest. A resume reads them again, as the layers design does for the
  floor, and records what changed.

### 5.5 The process a project carries

**Proposed.** A project carries its own process in `.ygg/process/`, a library like any other: graphs, steps and
loops, with a `library.yaml`. Its skills are in `.ygg/skills/`. A repository's `AGENTS.md` stays what it is: the
knowledge of the repository, which every session reads.

- **`ygg` reads both at the run's starting commit,** and a run never follows a process that it changed itself.
- **Both are guarded by the engine,** with `.ygg/factory.yaml`. The defaults file chooses the next run's graph
  and roles, so a task that changes it stops at `guardrail-change`. The layers design left it unguarded; this
  corrects that.
- **A shared library has an address.** The project file, which already pins each library at a commit, gains
  where to fetch it from, and `ygg` fetches it into its own folder. Today a library is a folder that the
  operator cloned by hand. The pin stays in the project file, and `.ygg/factory.yaml` holds none.

```yaml
# in umbrella.yaml, or in .ygg/project.yaml of a single repository
libraries:
  voluspa: {source: https://github.com/ouroboric-dev/voluspa, commit: 1bdf6e1399aa717778e944efc8726d341176ea1d}
```

- **The operator may still point a library at a folder,** in their own `factory.yaml`, to work on a library. The
  run's record says so, and a layer's rule with `Subject: process` may refuse it.
- **A layer that requires graphs carries them the same way:** a library in the layer's repository, named by a
  rule with `Subject: process` (§5.2). This is the optional path of the standards design.
- **Stack knowledge is a skill.** What a realm's implementer prompt says today, such as how a Go module is laid
  out, becomes a skill with labels, in a pack, a layer or the project.
- **A node still names its skills.** A session of a task also gets the skills whose labels its repository
  meets. Both sets are fixed and hashed before the run, as today. They add to the skills that `ygg` embeds, and
  two skills with one name are refused.

### 5.6 A new repository, and its stack

**Decided.** The tech stack is a decision of the design, and the spec states it, bounded by the layers. For a new
repository the factory writes the environment and stops for the operator's approval, unless the standards or the
guardrails say otherwise.

**Proposed.** The spec states, for each repository it creates, its labels and how it starts: from a template, or
from nothing. Both are written in `leaves.yaml`, where the realm is written today, and Odin writes the labels
into the new repository's first commit.

- **A template is a folder with an address:** a repository and a commit, or a folder of a pack. It holds the
  files of a first commit: a Dockerfile, a Makefile with the shared targets, CI, `AGENTS.md`, and the labels it
  gives. It holds no checks: those come from the layers, by the labels.
- **With no template, a setup step writes those files.** It is a step of the process, run by a scratch session,
  with the spec's stack and the layers' rules as its inputs.
- **Then the run stops at a new approval point, `environment`.** The person reads the Dockerfile before
  anything builds it. On approval `ygg` builds the image, and the run goes on in it.
- **The stop holds in every mode.** The operator's settings cannot turn it off. Only a layer can: its
  `standards/templates.yaml` lists the templates, by address and commit, whose use needs no stop, because its
  owners reviewed them.
- **The same setup step serves an existing repository with no Dockerfile:** `ygg project init` offers it, and
  its result is a pull request like any other.

### 5.7 The end of realms

**Decided.** The realm is retired as a concept, and its names with it. The order of the conversion does not
matter. Yggdrasil is pre-alpha with one operator, and breaking things is accepted where it lets the work move
faster.

**Proposed.** Each part of a realm goes to one owner, and the engine loses the fields:

| Today | Becomes |
| --- | --- |
| A realm's check scripts and the tools in its image | checks of Yggdrasil's reference pack, each with its rules written, its declaration and, where it needs tools, its image |
| `leaf.checks`, and `checks:` on a graph node | nothing: a rule's subject and labels decide what runs. A loop may order the checks it runs |
| `accept` and the acceptance stack | checks with `Subject: change`, in images |
| `captures`, `renders`, `ui`, `scenarios`, `leaf.contract`, `contract_copy` | the engine's protocols stay (§3); their commands are checks of the pack, and a label (`ui`, `http-api`) says where they apply in place of `when: ui-realm` |
| A realm's `Containerfile` | a base image that the templates' Dockerfiles start from, published by digest |
| A realm's template and first commit | a template of the pack |
| The implementer's prompt, `realm: leaf` on a node, the `realm_rules` input | a skill with labels; the rules as text, from the standards design |
| `sandbox.egress` | `egress` in the repository's environment file |
| `needs`, `provides`, `settings`, the services, `product.start`, `compose_version`, the root files | the project's compose file and Makefile, from a template |
| `leaf.make` | nothing: the shared targets of `OU-WI-01` |
| `realm`, `realm_version` and `runtime` in `leaves.yaml`, `umbrella.yaml` and `.ygg/project.yaml` | removed; `leaves.yaml` names a template, and a repository's labels are in its own labels file |
| Graph packs (`graphs.dir`, `graph` in `umbrella.yaml`) | removed: a graph comes from a library |
| `realms.dir`, the realm's keys of `pack.yaml`, the loading of realms in Odin | removed; the process pack of a library run keeps its file and its loader, under another name |
| The realm readiness rules (`standards/realms.md`) | removed; what still holds becomes rules for a pack |
| The four realm repositories | archived, once their content is in the pack |

- **The reference pack is named Forseti.** Decided: after the god of justice, who settles every dispute in his
  hall. The founder waived the collision check that the naming rules ask for. The name is for this pack alone:
  the concept stays the plain word "pack". Proposed: its repository is `ouroboric-dev/forseti`, a leaf of
  Yggdrasil's umbrella under `libraries/`.
- **Forseti is one new repository,** the dedicated repository of §5.4 and the first pack of the
  standards design: rules, checks, check images, templates and skills for Go tools, Go APIs and web front ends.
  Ouroboric's layer includes it at a commit, as any company or any single repository would.
- **Forseti's CI publishes its images, and their Dockerfiles sit beside them.** Decided. The images of the
  checks and the base images of the templates go to the organisation's registry, and a declaration names each by
  digest, so everyone who includes Forseti at one commit runs the same tools. Anyone may build an image again
  from its Dockerfile and compare, or build it locally where pulling is forbidden. Proposed: `ygg` pulls before
  the first session, outside the sandbox, and only the digests that the resolved layers name. A company that
  allows no outside registry copies the images to its own, and its layer says where.
- **A converted check is as strict as the script it came from.** Each realm's tests of its checks move with the
  check, and pass against it before the realm is archived.
- **No fallback.** When the realm fields go, a project that still pins one is refused with the command that
  converts it. The engine's own repositories and the products are converted in the same effort.
- **The size is plain.** The realm is in about 110 Go files, more than 200 test files, the graphs, the scripts
  and some 260 documents (§4). Step 9 of §6 is the largest step of the four designs.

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
2. **Labels, the `Applies to:` line and a check's declaration** (the standards design, steps 1 and 2).
3. **Checks from the layers.** The folder of a check, the mount, the isolated container, the protocol,
   `ygg check`, and the choice of a run's checks by subject and labels for `code` and `change`. The Go tool
   realm's checks are the first to move, with their image.
4. **The environment from the repository.** The stack image from its Dockerfile, the environment file and its
   guard, the rebuild at an approved stop. Each engine repository gets its Dockerfile here.
5. **The subjects `artifact`, `process` and `request`,** and the labels of the work.
6. **Services from the project's compose file,** after a spike on real compose files.
7. **Libraries by address, a project's own process and skills,** and the end of graph packs.
8. **Templates, the setup step and the `environment` approval point.**
9. **The reference pack is completed,** the other realms and the products are converted, and the realm leaves
   the engine: the fields, the loader, the graphs, the scripts, the documents, the repositories.

After step 4 a repository in a language that no realm serves completes a run. After step 9 the factory builds a
change to its own engine again, and that run is the proof that the conversion is done.

## 7. Changes to other documents

- The standards design: its §5.4 paragraph "This design does not yet choose a run's checks by labels" ends with
  step 3; its §5.3 binding by repository becomes the binding by work of §5.3 here; a check's declaration gains
  `subject`, `in`, `image` and `command`; `standards/labels.yaml` gains the labels of work.
- The layers design: `.ygg/factory.yaml` is guarded in runs. Its §5.4 sentence that a floor's exception is "the
  first exception that a program applies" is wrong, and is corrected.
- The project shapes design: `.ygg/project.yaml` loses `realm` and `realm_version`, and gains a library's
  source.
- The company's one-way-in standard, which is the founder's to change: `OU-WI-06` (a person and CI run the
  factory's checks with `ygg check`; a check in an image is not run by the agent); `OU-WI-07` (the factory
  takes the services from the compose file under the sandbox's rules, and a task that changes the file stops
  for a person); `OU-WI-09` (the dev container may name a Dockerfile); `OU-WI-05` (it names the runtime realm).
- The charter and the requirements page: the realm leaves the vocabulary, and "a realm exists for the language"
  leaves the requirements.
- The naming and mythology page of the company: the nine realms, the rule that names a realm leaf, and
  Ginnungagap leave; Forseti joins the glossary.
- The stacks library design (a draft): superseded by the reference pack.
- The process library design: a project's `.ygg/process/` is a library; a library has an address.
- `standards/realms.md`: removed at step 9.
- The repository map, the README files and the how-to guides that name a realm.

## 8. What comes after

- The credential gateway design (decision 6).
- Skills and tools for agents that drive `ygg`, then a tutorial that brings an outside repository through a run.
- One plan to build the four designs as one initiative.
- Whether the engine's UI, scenarios and contract protocols become ordinary rules and checks.
- Decided, as a later step: the factory's layer carries what it needs, so that it runs on any linux image, such
  as Alpine, and on ARM. Until then `ygg` refuses such an image by name.

## 9. Open questions

- **How many real compose files the two allowances of §5.1 admit** (step 6's spike).

## 10. Left to the builder

- The grammar of the `Subject:` line and the short names of the contracts.
- How many times a failed check of an artifact returns to its session before the run stops.
- The cache of built images, and how a check's image is pulled and with which credentials.
- The layout of `ygg`'s folder of fetched layers and libraries, inside what the engine can mount.
- A rule and its check that disagree on the subject, and a check that enforces rules of two subjects: refused.
- How the `run` or `lint` field of the standards design combines with `in:`.
- A compose service with no digest: refused by name.
- The command that converts a project which pins a realm.

## 11. Success

- A repository written in a language that no realm ever served, with a Dockerfile that meets the build's rules
  and a Makefile, completes a run. Nothing was added to the engine for it.
- A task that changes only the front end of a repository with a Go backend is judged by no Go check, and the
  run's coverage says why. A task that writes Go in an unlabelled folder is judged by the Go checks.
- A layer's rule on the form of a spec fails a spec at the node that wrote it, before a person is asked to
  approve it. A run on a graph with no spec is not judged by that rule.
- A layer's rule with `Subject: process` refuses a run whose graph breaks it, before any session starts.
- A check of an included pack runs in its own container, with the work read-only and no network.
- A project that is a single repository, with no layer above, includes the reference pack and is judged by the
  same checks, from the same images, as a repository of Ouroboric's tree.
- `ygg check` on a person's machine gives the verdicts that the run gave on the same commit.
- A run creates a repository from a spec that chose a stack with no template. It stops at `environment` with
  the Dockerfile to read, and builds nothing before the approval.
- A project's own graph in `.ygg/process/` runs, and a task that changes it stops at `guardrail-change`.
- No file of the engine names a realm, and the factory lands a change to its own engine.
