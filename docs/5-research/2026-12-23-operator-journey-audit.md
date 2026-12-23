---
title: "Research: the operator's journeys, audited, and the product definition decided from them"
status: draft
date: 2026-12-23
related: [../1-product/charter.md, ../1-product/users.md, ../1-product/roadmap.md, ../1-product/design/2026-12-09-process-library-design.md, ../1-product/design/2026-12-16-stacks-library-design.md, ../1-product/design/2026-12-22-tracker-adapters-design.md, ../1-product/design/2026-12-21-multi-leaf-changes-design.md, ../3-using/README.md]
style: research
---

# Research brief: the operator's journeys

Prepared 2026-12-23. The questions were who Yggdrasil and Asgard are for, when someone should use them, and what
happens when an operator who is not the founder tries each journey today.

**Answer [ANALYSIS]:** the engine is close to general, and the product around it is not yet a product. An outside
operator gets a binary that sets up a machine, and then needs a clone of the source, the company umbrella's scripts
and knowledge that is written nowhere. Seven journeys were audited: none works without friction, two are missing
(bring an existing repo, start a product) and one has a missing half (author your own standards). The cause is the
same each time: the operator's experience lives in Ouroboric's company repository, not in the product. The founder's
answers during this audit give a product definition that fits the charter and removes the doubt about specialised
graphs and realms: they stay specialised, and the work moves to making an operator's own cheap to write.

## How to read the evidence labels

- **[WALKED]**: done by hand on 2026-12-23 as a new operator, with the `ygg` on the path, a scratch `YGG_HOME`
  and a scratch work folder. No run was started, no model was called and no credential was read.
- **[READ]**: read in code or a document, at the path given. Yggdrasil and its leaves were read at the commits the
  `yggdrasil` checkout held that day (`d8a08ec`), Asgard and the company umbrella at their `main`.
- **[DECIDED]**: the founder's answer, given in the conversation of 2026-12-23 that this brief records.
- **[ANALYSIS]**: reasoning from the above.
- **[UNVERIFIED]**: inferred and not confirmed. Do not rely on it.

## 1. A product definition to decide

Nothing in this section is in the charter or the users page yet. Each line marked [DECIDED] is the founder's; the rest
is proposed. Section 5 holds the seven decisions that followed.

### 1.1 Who it is for

- **[DECIDED]** The next operator after the founder is someone who codifies their own house rules: a technical lead
  or a solo builder with strong opinions about how software is built. They are not someone who adopts Ouroboric's
  process as it is.
- **[DECIDED]** Ouroboric's process is a reference. Operators are free to explore their own, and in time to share
  what works for them.
- **[READ]** The charter already says this. Its vision is "Anyone can assemble a trustworthy agentic factory for their
  own use case", its second principle is "Specialised factories are assembled, not rewritten", and its boundaries say
  "Narrow first" (`docs/1-product/charter.md`). The users page is 15 lines, a draft of 2026-10-11, and names the
  operator only as "the project's author" first and "anyone" later (`docs/1-product/users.md`).

### 1.2 Why they use it

**[DECIDED]** The reason to use the factory is a deterministic, opinionated way to build software, with models and
agents for throughput. The founder's words: "I trust the factory more than myself as I can codify and define the
process that follows my company standards, design patterns and my definition of best practices".

**[ANALYSIS]** The value is therefore the tight guardrails, and general graphs and realms would trade them away.
Specialised first-party content is by design. What the design then owes the operator is a cheap way to write their
own content, per operator and per project.

### 1.3 What Ouroboric ships

**[DECIDED]** Four parts, which the docs today present as one:

| Part | What it is | Today |
| --- | --- | --- |
| The engine | Odin, Gleipnir, Gungnir, the loop engine of Jormungandr: runs graphs, sandboxes agents, stops at approval points, measures | general, with the limits of section 4 |
| The reference factory | Voluspa's graphs, the four realms, Havamal's skills, the standards, the company template | Ouroboric's own process, specialised on purpose |
| The authoring path | how an operator writes, pins and later shares their own graphs, steps, realms, checks, skills and standards | the weakest part: sections 3.5 and 3.6 |
| Direction help | help to define the company, the product, the brand, the design system and the charter: Asgard, a skill or other tooling | optional, and the operator need not follow Asgard's form |

**[DECIDED]** The fourth part exists because many engineers find it hard to define their company, product and brand,
and because the factory builds better with them. The founder's evidence: the first frontend the factory built for a
product with none of these was correct "but soulless".

### 1.4 When to use it, and when not

**[DECIDED]** Two reasons to use it. The founder gave the idea and not the final wording:

- **A software lifecycle you control.** A clear, well-defined process where the software follows your standards and
  best practices, giving full control over where to have a human in the loop and the level of determinism needed.
- **Measured comparison.** You want to evaluate skills, agents, harnesses and whole development processes against each
  other, and find what works for you by measurement and not by feel.

**[ANALYSIS]** Do not use it for one-off scripts, for exploratory work with no checks to pass, or when you want an
agent to work directly in your editor. The founder did not object to this list.

**[READ]** The second reason has tools today, and an outside operator cannot reach them: the experiment scripts and
the `experiment` skill are in the company umbrella (`ouroboric/scripts/experiment*.py`, `ouroboric/.claude/skills/`).

### 1.5 What the factory requires of a project

- **[DECIDED]** The requirement is that the factory gets the project's context and its standards. The umbrella is one
  path to that: the recommended one and the reference, because it gives the context of a monorepo while it keeps the
  pieces apart. It is not a requirement. The context may live in the repository's own `docs/` folder, or in another
  repository with no submodule link, and reach the factory through the `resources` input.
- **[DECIDED]** Fitting a project to what the factory requires is the operator's job.
- **[DECIDED]** This may be handled as the task trackers were: the factory states what it needs in its own words
  (`docs/1-product/design/2026-12-22-tracker-adapters-design.md`).
- **[ANALYSIS]** Section 3.4 lists what the engine, the graphs and a realm each require today. Two of the engine's
  rules stand against this decision: a repository cannot be its own project, and a plain folder cannot be a leaf.

## 2. The journeys at a glance

| # | Journey | Verdict | The main reason |
| --- | --- | --- | --- |
| 1 | Set up a machine and credentials | works with friction | `ygg init` ends at a config with no roles, and points to the source |
| 2 | Start a company and its standards | the company works with friction; own standards are missing | the template links Ouroboric's standards and has no way to write your own |
| 3 | Start a product | missing as a journey | no template, no tutorial, and no command writes the first `umbrella.yaml` |
| 4 | Change a project the factory made | works with friction | the smooth path is the company umbrella's scripts |
| 5 | Bring an existing repo | missing | a repo cannot be its own project, and no realm fits code the factory did not write |
| 6 | Author your own graph, step, realm or skill | works with friction | no per-project home, no override short of a copy, fixed publish paths |
| 7 | Day to day: where you sit, and how you call `ygg` | undefined | the only worked example is an agent inside the company umbrella |

## 3. The journeys

### 3.1 Set up a machine and credentials

- **[WALKED]** `ygg` with no argument prints 37 usage lines with no description and no first step. There is no
  `ygg version`.
- **[WALKED]** `ygg init --folder DIR --yes` works in two seconds. It writes `config.yaml` in `YGG_HOME` and a
  `factory.yaml` in the work folder that holds only `sandbox.engine`. Its comment says: "see the example configs under
  engine/odin/testdata in the yggdrasil checkout". An operator with only the binary has no such checkout.
- **[WALKED]** `ygg dashboard workspace add NAME DIR` writes a second, fuller `factory.yaml` (roles, caps, mounts,
  `realms.dir`, `libraries`). So two commands write two different starting configs. Its example paths point into a
  clone of `yggdrasil` (its `realms.dir` is a path inside such a clone), and it lists `voluspa` but not `jormungandr`, which
  Voluspa's graphs need.
- **[ANALYSIS]** The binary does not carry the first-party graphs or realms. The operator must clone `yggdrasil` with
  its submodules to have anything to run. No document says so.
- **[WALKED]** `ygg run --graph voluspa/software` after `ygg init` answers "open factory.yaml: no such file or
  directory": `--config` defaults to the current folder, not to the work folder that `ygg init` just recorded.
- **[WALKED]** `ygg doctor` is good: one line per check, each with its reason.
- **[READ]** The only table of where settings live is in the company umbrella
  (`ouroboric/docs/2-engineering/host-setup.md`), with its build script and smoke scripts as steps. A foreign operator
  does not have that repository's scripts.

Credentials:

- **[READ]** `ygg` never opens `factory.env`. No Go file of the engine names it. The agent adapters read
  `CLAUDE_CODE_OAUTH_TOKEN` and `OPENROUTER_API_KEY` from the environment of the `ygg` process
  (`engine/gleipnir/claudecode/claudecode.go:30`, `engine/gleipnir/opencode/opencode.go:26`). The file is a convention
  of the scripts, which source it (`scripts/lib/ygg-home.sh` and the smoke and proof scripts).
- **[ANALYSIS]** So a secret flow needs no change to the engine: any tool that puts a secret into the environment of
  one command already works with `ygg run` called directly. **[UNVERIFIED]**: not tried with a secret manager. What
  is missing is the statement that this is the contract, a documented example, and scripts that accept a command as
  the source in place of the file.
- **[READ]** The spec requires the model credential to be "dedicated and revocable" and passed as an environment
  variable (`docs/2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md` §6.3). A plain file at mode `0600` meets the
  letter of that and is the weakest storage that does.

### 3.2 Start a company and its standards

- **[READ]** `asgard/scripts/new-company.sh` scaffolds charter, brand, legal, roadmap, readiness, CI and checks. It
  creates no repository. This part works.
- **[READ]** The template gives the operator no standards of their own. Its Yggdrasil add-on links Ouroboric's
  (`asgard/templates/company/yggdrasil/.ouroboric/standards.yaml`, `source: https://github.com/ouroboric-dev/ouroboric`),
  by design: "linked, not copied" (`docs/1-product/design/2026-10-17-asgard-v0-design.md`). The operator's own rules
  get one empty page.
- **[READ]** That link is stale. It names two documents that are now stubs marked superseded; the rules moved to
  `ouroboric/standards/`.
- **[READ]** The checker is general (`ouroboric/scripts/check_standards.py --root OWNER/NAME`), but the CI piece
  hardcodes `--root ouroboric-dev/ouroboric`, and the checker holds Ouroboric's file names for the baseline and the
  exceptions.
- **[READ]** No procedure, template or skill covers writing a level of standards: the rule headings, the data files,
  the exceptions, the chain in `AGENTS.md`. The format is described only in Ouroboric's own `standards/README.md`.
- **[READ]** The tools that create and protect a repository, and the pull-request bot, are in the company umbrella.
  Three of them hardcode the organisation `ouroboric-dev`.
- **[READ]** The kickstart guide names "the rename script" and "the readiness check"
  (`asgard/docs/3-using/kickstart-guide.md`). Neither exists in `asgard/scripts/`.

Asgard's identity, **[READ]**:

| Where | What it says Asgard is |
| --- | --- |
| `asgard/README.md` | "the kickstart realm of Yggdrasil" |
| `asgard/AGENTS.md` | "the company factory", an umbrella |
| `asgard/docs/1-product/charter.md` | superseded; "becomes a leaf of `yggdrasil` after Yggdrasil v0" |
| `ouroboric/.gitmodules` | a product, beside Yggdrasil |
| `yggdrasil/umbrella.yaml` and `realms/` | absent: not a leaf, and not a realm as the engine means it (no pack) |

**[ANALYSIS]** Asgard has a clear job in the definition of section 1: it is how an operator gets the shape the factory
requires. A new company gets it from the kickstart. An existing one follows the same written requirements by hand.

### 3.3 Start a product

- **[READ]** The kickstart guide ends at the hand-over: "each product has its own kickstart". The five product steps
  exist only in Ouroboric's ways of working.
- **[READ]** Asgard has no product template: no product charter, roadmap or `umbrella.yaml`.
- **[READ]** The guide never names `ygg`. `docs/3-using/` has no tutorial, and its one how-to on runs asks for "a
  project that `ygg init` made". `ygg init` sets up the machine and makes no project.
- **[WALKED]** `ygg project init` in a folder with no `umbrella.yaml` answers "open umbrella.yaml: no such file or
  directory". No command writes the first one. The schema's own comment says "Odin is its only writer"
  (`engine/gungnir/schema/umbrella.go:16`).
- **[ANALYSIS]** The founder starts projects successfully because the founder knows to write that file. The journey
  the product is best at has no written first step.

### 3.4 Change a project the factory made, and bring an existing repo

What an outside operator must do by hand that `ouroboric/scripts/ygg-backlog-run.sh` and `ygg-run-prs.sh` do,
**[READ]**:

1. Make a full clone of the project. The sandbox refuses a leaf whose git folder is not under the project's own
   `.git/modules` (`engine/gungnir/sandbox.go:136`).
2. Make sure the tree has a root: `root: true` in its `umbrella.yaml`.
3. Put every leaf on a local `main`. Odin branches from `main` and lands on it.
4. Write a brief, and keep `factory.yaml` outside the project.
5. Push the landed commits and open the pull requests. A leaf the factory created has no remote until someone adds
   one.

What is required, and by which part:

| Required by | What |
| --- | --- |
| The engine **[READ]** **[WALKED]** | `umbrella.yaml` with `owner` and `visibility`, and a root; each leaf listed under `children` and also a git submodule at that path; a `realm` and `realm_version` per leaf; a `main` branch and a clean tree per leaf; `.factory/` in the project |
| The first-party graphs **[READ]** | published documents at fixed paths under `docs/`: `1-product/design`, `2-engineering/specs`, `plans`, `reviews`, `changes` (`engine/odin/internal/engine/publish.go:139-176`, `:273`); for `voluspa/software` also `docs/leaves.yaml`, `docs/contract/openapi.yaml` and `docs/scenarios` |
| A realm (`nidavellir-go`) **[READ]** | one Go module at the top of the leaf; a failing test first for every change; tagged dependencies; front matter on every document; CI and lint configs that a task may not change |
| The company umbrella's scripts only **[READ]** | `products/yggdrasil` as a submodule, a `backlog.md` with `B-nnn` items, the pull-request bot, `standards/` |

Three findings matter most:

- **[WALKED]** A repository cannot be its own project. `ygg doctor` refuses a child `.` ("invalid propertyName") and
  refuses a plain folder as a leaf ("lists src as a child, but has no submodule there").
- **[ANALYSIS]** With today's engine, adoption is therefore a wrap: the operator makes a new umbrella repository and
  adds the old repository to it as a submodule, unchanged. The old repository's own layout is not the obstacle.
  Decision 3 of section 5 goes further and asks for a project with no umbrella.
- **[READ]** The realm is the obstacle. The change spec itself calls "a rung that cannot pass on code the factory did
  not write" a realm defect (`docs/2-engineering/specs/2026-12-12-change-graph.md:185`). No first-party realm fits a
  repository with its own conventions, so bringing a repository in means writing a realm for it (section 3.5).
- **[READ]** The company charter and brand are read by no engine code and by no step of the change graph. They are
  inputs that the operator's own process may want, and the new `resources` input is the way in for them
  (`docs/2-engineering/changes/2026-12-23-resources-input/proposal.md`).

One contradiction, **[READ]** and **[UNVERIFIED]** by a run: Odin's README and
`docs/3-using/operations/first-change-on-yggdrasil.md` describe a project inside a company umbrella as working. The
git-folder rule above refuses it once the sandbox is on, which is why the backlog script makes a clone.

### 3.5 Author your own graph, step, loop or realm

Graphs and steps, **[READ]**:

- A library of the operator's own can live anywhere outside `yggdrasil`, named in `factory.yaml` and pinned per
  project by commit in `umbrella.yaml`. This works.
- A library cannot be a folder of the project's repository: it must be the top of its own git work tree
  (`engine/odin/internal/library/library.go:205-208`). Its path is absolute and sits in the operator's config. So a
  project cannot carry its own process today.
- An operator can reuse a first-party step and set its parameters. To change one prompt they must copy the whole
  step, and a copy has no link to what it was copied from (`forked_from` is specified, not built).
- A step's output must be one of a closed set of contracts, and the publish paths are fixed in Odin. Any graph that
  publishes writes into Ouroboric's document tree.
- The loop is one Go engine. An operator sets attempts and reviewers, and cannot write a new shape of loop.
- The prompts of Jormungandr's steps are mostly neutral: a search found almost nothing of Ouroboric's process in the
  prose. What a reused step drags along is the contract shapes and the publish paths.
- No first-party name is hardcoded in how Odin resolves a graph. The company umbrella's scripts do hardcode them
  (`voluspa/change`, `software`, the realm names).

Realms, **[READ]**:

- The engine's minimum is small: a `pack.yaml` (name, version, checks, a leaf recipe), a Containerfile, an implementer
  prompt and a template folder. A check is a command judged by its exit code
  (`engine/odin/internal/engine/loop.go:242`), so a realm can wrap a repository's existing checks.
  **[UNVERIFIED]**: not built and run. Checks that are not baked into the image as root's are ones the agent can edit.
- A realm may be a plain folder, even a folder of the project's repository. Libraries may not. The two follow
  different rules.
- `realms.dir` is one folder and symbolic links are refused, so mixing first-party realms and your own means a folder
  of clones.
- `docs/3-using/how-to/create-a-realm.md` has ten steps. Six are about publishing a realm as an Ouroboric repository.
  Two are what the engine needs.
- The spec step still names the realms a new product may use, in its prompt: "Use only these"
  (`engine/jormungandr/steps/spec/prompt.md:68-69`). A run of `voluspa/software` will not choose an operator's realm
  unless the operator copies that step. The change graphs take the realm from the leaf's pin and are not affected.
- The draft stacks-library design (`docs/1-product/design/2026-12-16-stacks-library-design.md`) answers several of
  these for Ouroboric's own stacks. It does not yet ask where an operator's or a project's realm lives.

### 3.6 Skills and sharing

- **[READ]** Havamal's four skills are compiled into `ygg` and serve run sessions. An operator adds their own through
  one folder, `skills.private_dir`, which is recorded by hash and has no pin.
- **[READ]** Skills for the operator's own agent hardly exist. Asgard has one (`adopt-brand`). The two that drive the
  factory (`experiment`, `ygg-gates`) are in the company umbrella's `.claude/skills/` and need its scripts, so a
  foreign operator never gets them. The Asgard design promised kickstart skills "in Havamal, with evals, in v0"; none
  exist.
- **[READ]** Sharing is a recorded non-goal for now: a community library is deferred "with its own trust design"
  (`docs/1-product/design/2026-12-09-process-library-design.md`). There is no registry and no trust rule beyond the
  commit pin.

### 3.7 Day to day: configuration, the workspace, and where the operator sits

Where things live today:

| Place | Holds | Named in |
| --- | --- | --- |
| `~/.ygg/` (`YGG_HOME`) | `config.yaml` (the work folder), the model list, the credentials file, the workspace list, the dashboard key | the company umbrella's host guide |
| `~/.local/state/ygg/spend` (or `XDG_STATE_HOME`) | the spend journal the caps read | code only (`engine/odin/internal/budget/journal.go:38`) |
| the work folder | a `factory.yaml`, run projects, model weights, the devcontainer CLI | the host guide |
| a workspace | a named folder with a `factory.yaml` of its own | the dashboard spec |
| the project | `umbrella.yaml`: the tree, the realm of each leaf, the pins of graphs and libraries | Odin's README |

- **[WALKED]** The spend journal is outside `YGG_HOME`: a scratch `YGG_HOME` still read the machine's real journal.
  Odin's README says "The XDG variables are not read" for `YGG_HOME`, and the journal reads one.
- **[ANALYSIS]** "Work folder" and "workspace" are two names for nearly one thing: a folder the operator chooses that
  holds a `factory.yaml`. A workspace is also named and listed for the dashboard. This is a likely source of the
  unclear picture.
- **[READ]** Nothing but pins lives in the project. Roles, caps, gates, libraries' paths and the realms folder are all
  in the operator's `factory.yaml`. "This project uses these roles and these gates" has nowhere to be written and
  shared with a second operator of the same project.
- **[READ]** No document says where an operator sits or how they call the factory. The founder runs an agent in the
  company umbrella, which holds the scripts and skills that make that pleasant. Calling `ygg` directly works for every
  step of a run; what the scripts add (a fresh clone, the brief, the pull requests) is moving into `ygg` by the
  accepted change `docs/2-engineering/changes/2026-12-22-ygg-commands-from-scripts`.

## 4. What the findings share

**[ANALYSIS]**

1. **The operator's experience lives in the company repository.** Host setup, the smooth run flow, the gate skills,
   the standards checker and the repository tools are all there. The product repositories hold the engine and the
   reference content.
2. **The first step of each journey is unwritten.** There is no tutorial, no first `umbrella.yaml`, no first
   `factory.yaml` with roles, and no statement of what a project must have.
3. **The engine is nearer to general than the content suggests.** The hard requirements are few: a tree with
   submodule leaves, a realm per leaf, `main`. The pull toward Ouroboric's shape comes from fixed publish paths, a
   closed set of contracts, one realm list in a prompt, and the scripts.
4. **Authoring has no home below the operator's machine.** A library needs its own repository and an absolute path;
   project-level config does not exist; skills are compiled in or unpinned.
5. **Three words name overlapping things**: work folder, workspace and project. Asgard is described four ways.

## 5. The decisions

The founder decided these on 2026-12-23, one at a time, after reading sections 1 to 4. Each is direction: none
changes the charter, a spec or the code until its own pull request does.

1. **The product definition.** Section 1, as amended there: the operator of 1.1, the four parts of 1.3 and the two
   reasons of 1.4.
2. **Asgard is a product of its own beside Yggdrasil, with strong synergy between the two.** Each works without the
   other. Asgard produces the direction, the brand and the design system; the factory reads them. This reverses the
   charter amendment of 2026-10-17 that made Asgard "Yggdrasil's kickstart realm".
3. **An existing repository.**
   - The umbrella is supported and recommended, never required (section 1.5). A project without an umbrella is to be
     supported.
   - The first-party realms stay strict. Nobody makes them tolerant of code the factory did not write: such a
     repository gets a realm of its own.
   - Open, the founder's doubt: what a realm's role is, and whether realms are needed in that form. A realm carries
     five things today (the sandbox image, the checks that decide when work is done, the network allowlist, the
     starter files, the stack's part of the implementer's prompt). Something must hold them; how they are packaged is
     for the authoring design to answer.
4. **Guardrails and configuration come in layers, each with an owner.**
   - A standalone project is one layer. Its operator is in the driver's seat and sets the guardrails as loose or as
     tight as the project and the graph need.
   - A project under a company inherits the company's layer: the allowed stack, the required patterns (the founder's
     examples: DDD, TDD, event-driven architecture, ports and adapters), the design system, the brand. A lower layer
     may add or tighten, never loosen.
   - To loosen a rule, the owner of the layer that set it decides. For now that is an exception recorded where the
     rule lives. Who may approve it is the repository's own matter: its permissions, its settings and its code
     owners. The factory checks that the exception exists and has not expired.
   - An operator's own settings (agents and models, caps, the source of credentials) are the innermost layer, and a
     layer above may bind them too.
   - **[READ]** This is the model of Ouroboric's standards already ("A lower one may add or tighten, never loosen",
     with exceptions that expire). The decision makes it the model for every guardrail, for any company.
5. **A project may carry its own process in its own repository**: graphs, steps, checks and realms.
   - A run reads the process at the commit it started from.
   - The folder of the process is a guarded path by default. Its owner may lift that, by a recorded exception.
   - Process may live at any layer, beside the rules. A company may keep graphs and realms with its standards, and a
     rule there may require them. This is possible, not required.
6. **Credentials.**
   - A requirement of the product: no agent can read a credential, in the sandbox or on the host. **[READ]** Today's
     design does not meet it: the token is in the environment of the agent's session inside the sandbox
     (`engine/gleipnir/claudecode/driver.go:58`), and on the host anything that runs as the operator can read the
     environment or the file.
   - A gateway outside the sandbox holds the token, so that none enters it. The local models already have this
     shape (the model gate). **[UNVERIFIED]**: whether a Claude subscription token works through a gateway; the
     adapter refuses a custom base URL today. A spike comes first.
   - The config may name a command as the source of a credential, which `ygg` runs and holds in memory. It is as
     secure as the source: the docs recommend one that asks the operator to confirm each release.
   - The plain file stays as the fallback, named as the weakest choice.
7. **Where the operator sits.**
   - In the repository, as with git: `ygg` finds the project from the current folder, reads the project's settings
     from the repository and the operator's from their home folder.
   - Both shapes are supported: a regular repository and an umbrella. In an umbrella the operator may sit at the top
     and the factory delivers one piece of work across several sub-repositories, almost as in a monorepo. Supported,
     never required. **[READ]** A change run is one leaf today; the draft multi-leaf design
     (`docs/1-product/design/2026-12-21-multi-leaf-changes-design.md`) is where this is taken up.
   - The workspace is where `ygg` keeps its own things: run data, the clones that runs work in, model weights. The
     operator does not work in it. "Work folder" stops being a second word for it.
   - `ygg` alone is always enough. The primary way in is expected to be an agent, so the product ships the skills and
     the tooling for that, and they call only `ygg`.

## 6. A suggested order of work

**[ANALYSIS]** Each item would be its own proposal or design:

1. The direction documents: `users.md`, the amendment to Yggdrasil's charter, a live charter for Asgard, and one page
   "what the factory requires of a project".
2. One tutorial, from a clean machine to a first product run, written against the product alone. Each place where it
   needs the company umbrella becomes a backlog item.
3. Small repairs the walk found: `ygg init` writes a config with roles and caps or names where to get one; one
   starting `factory.yaml`, not two; `ygg run` finds its config; a command that writes the first `umbrella.yaml`;
   `ygg version`; the stale standards link in Asgard's template; the two tools the kickstart guide names and that do
   not exist.
4. The credential spike (decision 6), then the gateway and the command source.
5. The layers (decision 4): one design for configuration and guardrails by layer, with the project's own settings in
   the repository.
6. A project without an umbrella (decision 3), and the operator at the top of an umbrella (decision 7, the
   multi-leaf design).
7. The authoring path: the stacks library with the realm question of decision 3 in view; a library inside the project
   (decision 5); an override of one prompt without a copy; the realm list out of the spec prompt; publish paths as
   parameters.
8. Standards for another company: a template level, a checker and CI piece with no organisation in them, and a skill
   that walks the operator through writing theirs.
9. Skills and tooling for agents that ship with the product: machine setup, first project, bringing a repository in,
   answering a gate, running an experiment.
10. Sharing, with its trust design, last.

## 7. What was not checked

- No run was started. Journeys 4 to 6 rest on reading, on `ygg doctor`, and on the scripted smoke scripts' own
  descriptions.
- No secret manager was tried with `ygg run`.
- A realm that wraps existing checks, and a library as a submodule of the project, were not built.
- The realms other than `nidavellir-go` were not read check by check.
- The body of the draft multi-leaf design was not read.

### 7.1 Checked afterwards, on 2026-12-23

Two of the checks above were then made, with scripted agents on the real container engine, in a scratch folder, at no
cost. **[WALKED]** for each:

- **A realm that wraps existing checks works.** A private realm whose image is one `FROM` line and whose checks are
  `unit: [make, test]` and an `accept` ran `voluspa/change` to the end: the task landed and the pointer moved. The
  engine asked for no baked check and no rung name but `accept`, with a `sandbox.acceptance` section, which the
  graph's move needs. The graph's `serves: [nidavellir-go]` did not stop the other realm.
- **Such a check is one the agent can edit.** In a second run the scripted implementer replaced the Makefile's
  `test` target with an `echo` and added a test that always fails. The run ended done and the commit landed. No
  `guardrails.yaml` was in the leaf, so whether a guarded path stops this was not tested.
- **A project inside a company umbrella is refused, and late.** `ygg doctor` accepts the tree. The run then holds
  its proposal, spec and plan sessions, publishes them, and fails at the first task: `the sandbox didn't start: git dir "..." is not
  inside <project>/.git/modules`. With real agents the planning sessions would be paid for before the
  refusal. A project that is a plain clone inside the company folder is refused too. This confirms the contradiction
  of section 3.4.
- Still not checked: a secret manager with `ygg run`, and the credential gateway. A kit for the gateway is on the
  branch `spike/credential-gateway`; it needs the founder's token for one command.

## 8. Where this stands, and what comes next

This section is the place to resume from. It was written on 2026-12-23, after the seven decisions.

### 8.1 Done

- The audit (sections 2 to 4) and the product definition (section 1).
- The seven decisions (section 5).

### 8.2 Not done

Nothing below has started. No backlog item, proposal or design exists for any of it yet, and none of the decisions
is direction until its own pull request is approved.

### 8.3 Next, in order

1. **Write the direction documents.** Each is its own pull request, and each stops for the founder:
   - `docs/1-product/users.md`, rewritten from sections 1.1, 1.2 and 1.4;
   - an amendment to `docs/1-product/charter.md`: the four parts of section 1.3, the two reasons of 1.4, and the
     removal of "the Asgard realm" (decision 2);
   - a live charter for Asgard in the `asgard` repository, in place of the superseded one, and the four descriptions
     of Asgard of section 3.2 made one;
   - a new page, "what the factory requires of a project", from section 1.5 and the table of section 3.4.
2. **File the small repairs** of section 6, item 3, as backlog items. They wait for nothing.
3. **Run the credential spike** (decision 6): does a Claude subscription token work through a gateway outside the
   sandbox? Its answer decides the design of the gateway. It waits for nothing and can run beside step 1.
4. **Write the tutorial** of section 6, item 2, once step 1 is accepted.
5. **Brainstorm the designs**, one at a time, in this order: the layers (decision 4); a project without an umbrella
   and the operator at the top of an umbrella (decisions 3 and 7); the authoring path (decision 5 and the realm
   question). Then standards for another company, the skills and tooling for agents, and sharing.

### 8.4 Questions left open

- What a realm is for, and whether its five jobs need that packaging (decision 3). To be answered in the authoring
  design, with the draft stacks-library design.
- Whether a Claude subscription token works through a gateway (decision 6). To be answered by the spike.
- The wording of the two reasons of section 1.4: the founder gave the idea and asked that it not be taken as final.
- The "do not use it for" list of section 1.4: not objected to, and not explicitly decided.
- Whether a guarded path stops an agent from editing a check that lives in the repository (section 7.1).

## 9. State at the end of 2026-12-23, and what is left

**[DECIDED]** in the conversations of 2026-12-23, after sections 5 and 8 were written. This section is the place to
start from when the work continues.

### 9.1 The designs

| Design | Decisions | State |
| --- | --- | --- |
| [Layers](../1-product/design/2026-12-23-layers-design.md) | 4 | accepted and merged; not built |
| [Project shapes](../1-product/design/2026-12-23-project-shapes-design.md) | 3 and 7 | accepted and merged; not built |
| Standards, labels and judges | 5, first part | accepted; its pull request is open |
| A repository's environment, the process a project carries, the end of realms | 5, second part | agreed in conversation; not written |
| The credential gateway | 6 | not started; the spike passed (branch `spike/credential-gateway`) |

Every design sits on the layers design.

### 9.2 What is decided for the design not yet written

- **The realm is retired as a concept,** and the realm names with it. No number of anything is required.
- **A repository's environment is its own standard files.** **[READ]** The factory generates a hardened container
  setup and refuses most keys of a dev container file (Gleipnir, `sandbox/validate.go`), so the repository's
  Dockerfile is the environment, its compose file names the services, and the dev container file stays for people.
- **The stack is a decision of the spec.** For a new repository the factory writes the environment and the checks
  and stops for the operator's approval, unless the standards say otherwise.
- **A check runs in the repository's container, read-only, or in a container of its own:** chosen per check.
- **A rule has a subject:** a request, the process, an artifact of a type, or code that a task changed. The judges
  apply to the work at each node, not to the repository as a whole. A standard's owner defines how it is
  evaluated, a classification of the work included. A standard that no judge can evaluate may not deserve to
  exist.
- **[ANALYSIS]** An agent never chooses the labels of its own work: they come from fixed facts (the artifact's
  type, the graph's shape, the files a task changed and the guarded map of folders to labels) or from a judge the
  layer defined. "A layer requires a process" is then a rule whose subject is the process.
- **A project carries its own graphs, steps, loops and skills,** guarded and read at the starting commit. Shared
  libraries are fetched by address and commit.
- **The four realm repositories become the first pack** of rules and checks, with templates, a base image and
  skills.

### 9.3 How it is built

- **Yggdrasil is pre-alpha with one operator.** Breaking things is accepted where it lets the work move faster:
  no period in which the old and the new shapes both work.
- **This initiative may be built from outside the factory,** by agent sessions with pull requests a person
  approves, test first. The factory may be broken meanwhile, and builds itself again at the end.

### 9.4 What is left, in order

1. Write the fourth design, from 9.2.
2. Write the gateway design.
3. Skills and tools for agents that drive `ygg`; then a tutorial.
4. One plan to build the designs as one initiative.

Owed besides: a one-line correction to the layers design (§5.4: a floor's exception is not the first that a
program applies); the points the reviewers left for the change proposals (guard `.ygg/factory.yaml` in runs, the
name of the delivered branch, the isolation of a pack's programs); and the documents that still call Asgard a
realm or a leaf. Of the repairs B-578 to B-587: B-584 to B-586 are done; B-581, B-583 and the open part of B-587
are answered by the project shapes design; the others are probably overtaken by this initiative.
