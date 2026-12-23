---
title: "Research: the operator's journeys, audited, and a product definition to decide"
status: draft
date: 2026-12-23
related: [../1-product/charter.md, ../1-product/users.md, ../1-product/roadmap.md, ../1-product/design/2026-12-09-process-library-design.md, ../1-product/design/2026-12-16-stacks-library-design.md, ../1-product/design/2026-12-22-tracker-adapters-design.md, ../3-using/README.md]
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
is proposed.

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

**[ANALYSIS]** Three things, which the docs today present as one:

| Part | What it is | Today |
| --- | --- | --- |
| The engine | Odin, Gleipnir, Gungnir, the loop engine of Jormungandr: runs graphs, sandboxes agents, stops at approval points, measures | general, with the limits of section 4 |
| The reference factory | Voluspa's graphs, the four realms, Havamal's skills, the standards, the company template | Ouroboric's own process, specialised on purpose |
| The authoring path | how an operator writes, pins and later shares their own graphs, steps, realms, checks, skills and standards | the weakest part: sections 3.5 and 3.6 |

### 1.4 When to use it, and when not

**[ANALYSIS]** Proposed, for the founder to correct:

- Use it when you can state your process and your checks, you want every change to pass the same checks and approval
  points, and you accept that the factory, not the agent, decides when work is done.
- Do not use it for one-off scripts, for exploratory work with no checks to pass, or when you want an agent to work
  directly in your editor. Do not use it yet for a repository you cannot wrap in a project (section 3.4).

### 1.5 What the factory requires of a project

- **[DECIDED]** An existing project is reshaped to fit, and the reshaping is the operator's job. The factory needs
  certain things to do its work, among them a company context: documentation, charter, brand, principles and
  standards. The umbrella is the shape that works for the founder; others may prefer another.
- **[DECIDED]** This may be handled as the task trackers were: the factory states what it needs in its own words, and
  adapters serve different shapes (`docs/1-product/design/2026-12-22-tracker-adapters-design.md`).
- **[ANALYSIS]** The first step costs no code: write the requirements down, with the umbrella as the one supported
  shape. Section 3.4 lists what the engine, the graphs and a realm each require today. A tracker is a foreign system
  with an interface, so it needed adapter programs. A repository is files, so a declaration ("my standards are here,
  my leaves are these") may be enough.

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
- **[ANALYSIS]** That makes adoption a wrap, and the wrap is gentler than a reshape: the operator makes a new umbrella
  repository and adds the old repository to it as a submodule, unchanged. This fits the founder's answer in section
  1.5, and it means the old repository's own layout is not the obstacle.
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

## 5. Decisions for the founder

1. Accept, amend or reject the product definition of section 1, and so a rewrite of `users.md` and a charter
   amendment that names the three parts.
2. What Asgard is: the proposal is "how an operator gets the shape the factory requires", for a company and for a
   product, with its skills and templates. Whether it stays a product beside Yggdrasil follows from that.
3. Whether "wrap, do not reshape" is the supported way to bring an existing repository in, with a realm the operator
   writes for it.
4. Where configuration lives. A proposal to react to: the operator's machine (`~/.ygg/`: defaults, credentials'
   source, the list of workspaces), the workspace (one `factory.yaml` for a set of projects) and the project (what
   every operator of the project must share: gates, roles' kinds, libraries and realms it carries), read in that
   order, the later one tightening and never loosening.
5. Whether a project may carry its own library and realm in its repository, which the library rule refuses today.
6. Whether the credential contract is "the environment of the `ygg` process", documented, with a command as the
   source in the scripts and in any later `ygg` flow.
7. Where the operator sits. A proposal to react to: in their company umbrella, which Asgard made, with operator
   skills that ship with the product and call `ygg` only; `ygg` called directly stays complete without an agent.

## 6. A suggested order of work

**[ANALYSIS]** Each item would be its own proposal or design:

1. The direction documents: `users.md`, the charter amendment, one page "what a project must have".
2. One tutorial, from a clean machine to a first product run, written against the product alone. Each place where it
   needs the company umbrella becomes a backlog item.
3. Small repairs the walk found: `ygg init` writes a config with roles and caps or names where to get one; one
   starting `factory.yaml`, not two; `ygg run` finds the work folder's config; a command that writes the first
   `umbrella.yaml`; `ygg version`; the stale standards link in Asgard's template; the two tools the kickstart guide
   names and that do not exist.
4. The authoring path: the stacks library with an operator's and a project's realms in view; a library inside the
   project; an override of one prompt without a copy; the realm list out of the spec prompt; publish paths as
   parameters.
5. Standards for another company: a template level, a checker and CI piece with no organisation in them, and a skill
   that walks the operator through writing theirs.
6. Operator skills that ship with the product: machine setup, first project, wrapping an existing repository,
   answering a gate.
7. Sharing, with its trust design, last.

## 7. What was not checked

- No run was started. Journeys 4 to 6 rest on reading, on `ygg doctor`, and on the scripted smoke scripts' own
  descriptions.
- No secret manager was tried with `ygg run`.
- A realm that wraps existing checks, and a library as a submodule of the project, were not built.
- The realms other than `nidavellir-go` were not read check by check.
- The body of the draft multi-leaf design was not read.
