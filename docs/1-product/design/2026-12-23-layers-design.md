---
title: Layers design doc
status: accepted
date: 2026-12-23
related: [../charter.md, ../users.md, ../../5-research/2026-12-23-operator-journey-audit.md, ../../3-using/explanation/what-the-factory-requires-of-a-project.md, ../../2-engineering/backlog.md]
style: direction
---

# Layers design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Fable 5.2), from a conversation held 2026-12-23 |
| **Within** | Gungnir holds the schemas of the new files, Odin resolves the layers and enforces them, `ygg` gets the commands |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

This design carries out decision 4 of the
[operator journey audit](../../5-research/2026-12-23-operator-journey-audit.md). It extends the
[tree and standards design](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/1-company/design/2026-12-11-tree-and-standards-design.md)
of the company umbrella, which built layers of standards for Ouroboric's own tree.

## 1. Summary

A company's rules reach every project below it, and `ygg` enforces them. The rules sit in layers that form a tree of
any depth: a company, its domains, their projects. A lower layer may add a rule or tighten one, and never loosens
one. The operator's own settings are the last layer, below the project.

```text
company            rules, defaults            a repo
  └─ domain        adds, tightens             a repo
       └─ project  adds, tightens             a repo
            └─ operator's settings            the operator's machine
```

Four things are new:

1. **Any company can have layers.** Today only Ouroboric can, because the check is a script in its umbrella.
2. **Every repository names the layer above it,** in a file of its own. An umbrella is no longer needed for layers.
3. **A layer can set a floor for how runs behave:** which approval points always stop, and the loosest mode.
4. **A project can carry defaults,** so a person who clones it can run it without writing a config.

`ygg` works out the layers itself: at the start of a run, in a repo's lint, and from the company's side.

## 2. Intent

**Decided.** The operator is in the driver's seat and decides how tight the guardrails of their own work are. A
project may stand alone or sit under a company. When it sits under a company, the project does not loosen the
company's rules: a person responsible for the rule at the company's level decides that. The factory supports
layers of guardrails, each with an owner.

**Decided.** Who owns a layer is settled by the access to its repository: the repository's settings and its code
owners. The factory adds no accounts or roles of its own.

## 3. Goals, non-goals, anti-goals

### Goals

- A company other than Ouroboric gets layers with the `ygg` binary alone.
- A project needs no umbrella to sit under a company.
- A rule above binds a run, and not only the files of a repository.
- A second operator on a project starts from the project's defaults.
- A project that leaves its company's rules is caught.

### Non-goals

- **Where processes and realms sit in the layers.** That is the design for decision 5 of the audit (the authoring
  path). This design leaves room for it and decides nothing of it.
- **Caps on spending and lists of allowed models in the floor.** No one has needed them yet.
- **A project with no umbrella at all, and delivery across repositories.** That is the design for decisions 3
  and 7. This design does not change what a run needs of a project's shape.
- **Accounts, roles or permissions inside `ygg`.**

### Anti-goals

- **A rule that a lower layer loosens without a record.** Every loosening is impossible, or visible where a person
  must approve it.
- **A copy of the rules that can differ from the rules.** No resolved file is written into a repository.
- **A pin per repository.** See §5.6.

## 4. What is there today

- **Standards in layers, for Ouroboric.** Each umbrella may hold a `standards/` folder. Rules have stable IDs. Data
  files merge one way: a list keeps every entry of the list above, a number moves only in its stricter direction.
  A loosening is a record in `standards/urd/exceptions.yaml` of the layer that owns the rule, with the person who
  approved it and an end date.
- **The check is a script.** `check_standards.py` is in the company umbrella's `scripts/`. It takes the root as an
  argument and fetches each layer above from GitHub. It finds the chain by the submodules of each umbrella, and it
  fails when the "Standards" list of a repo's `AGENTS.md` differs from that chain.
- **Guarded paths.** Each repo lists them in `guardrails.yaml`. A run reads the list as it stood at the task's
  starting commit, and stops at `guardrail-change` when a task changes a guarded path. A layer's
  `standards/hvergelmir/baseline.yaml` names paths that every repo below guards. **Read, not run:** the baseline is
  enforced nowhere today. The lint checks only that a lower baseline keeps the entries of the one above. Nothing
  compares a repo's `guardrails.yaml` with the merged baseline, and no code of Odin loads it: a run reads the repo's
  own list only. Yggdrasil's baseline names `.github/workflows/**`, its `guardrails.yaml` does not, and lint passes.
- **The operator's config.** One file, `factory.yaml`, outside the project. It holds the mode and the `gates:`
  overrides. An override may only tighten, to `stop`. The exceptions are `design: auto` and `ui: auto` in
  unattended mode. A hard approval point takes no override.
- **No say for a project or a company in a run's behaviour.** Nothing above the operator's file can say "the plan
  approval always stops" or "never unattended".
- **A second link file.** Asgard's company template writes `.ouroboric/standards.yaml`, which links Ouroboric's
  standards at a pinned commit. No check reads it.

## 5. The design

### 5.1 The tree

**Decided.** The layers are a tree of any depth. A small company has a company and its projects. A larger one has
domains between them, and domains inside domains. Nothing in the design names a number of layers.

**Decided.** The operator's own settings are always the last layer. They live on the operator's machine (§5.5).

**Proposed.** A layer is a repository. A project with nothing above it is the top of its own tree. A layer that
holds rules holds them in `standards/`, as today; a project may hold rules too, for the operators below it.

### 5.2 The hierarchy file

**Decided.** A dedicated file names a repository's place in the tree. `AGENTS.md` no longer carries the link: a
lower layer must be free to edit its `AGENTS.md`. The file lives in the folder `.ygg/guardrails/` at the root of the
layer's repository. The repository's `guardrails.yaml` moves into the same folder. Code owners are usually named
for a folder, so one entry covers both files.

**Decided.** The code owners entry for `.ygg/guardrails/` names both sets of owners: the repository's own, and those
of the layer above. GitHub cannot tell an added guarded path from a removed one, so a project that guards one more
path of its own also asks the layer above. That is the price of a simple rule.

**Decided.** The file is YAML: it is data that `ygg` reads, like `umbrella.yaml` and `guardrails.yaml`.
**Proposed:** its name is `hierarchy.yaml`, and Gungnir holds its schema.

```yaml
# .ygg/guardrails/hierarchy.yaml of a project
version: 1
parent: https://github.com/example-co/payments-domain   # the layer above; absent at the top of a tree
```

```yaml
# .ygg/guardrails/hierarchy.yaml of a domain
version: 1
parent: https://github.com/example-co/company
children:                                               # the layers below that are not its submodules
  - https://github.com/example-co/ledger-service
  - https://github.com/example-co/payout-service
```

**Decided.** Every repository below the top of a tree declares its parent with `parent:`, inside an umbrella or
not. A repository cloned alone then still knows what binds it: a leaf's CI clones only the leaf, and a run works
on a clone of the project. The umbrella becomes an optional way to arrange repositories, and no part of the layers
depends on it. This replaces the founder's first choice, in which a child of an umbrella declared nothing; the
builder check showed that such a child, cloned alone, would skip its company's floor.

**Decided.** A layer keeps a list of its children. It is the view from above, and the check of §5.7 uses it.
**Proposed:** in an umbrella, every submodule in `.gitmodules` is a child, except one under `standards/`. That is
what `check_standards.py` does today, and it keeps Asgard, the libraries and the realms in Ouroboric's tree, which
`umbrella.yaml` does not list. A layer whose children are not its submodules lists them under `children:`.

**Proposed.** `parent:` names a repository and no commit (§5.6). `ygg` reads the parent at its default branch. The
check fails when a repository's `parent:` and the layer that lists it as a child disagree: a repository has one
layer above it.

**Proposed.** The "Standards" list in `AGENTS.md` becomes an aid for readers. The check no longer compares it with
the chain. `ygg layers show` (§5.8) prints the chain for people and agents.

### 5.3 What a layer carries

| Kind | Binds | Where in the layer's repository | Merges |
| --- | --- | --- | --- |
| Rules in words | yes | `standards/**/*.md`, with IDs | a lower rule names what it tightens |
| Rules as data | yes | `standards/**/*.yaml`: the baseline of guarded paths, and the floor (§5.4) | one way, never looser |
| Exceptions | n/a | `standards/urd/exceptions.yaml` | never merged; each belongs to its layer |
| Defaults | no | `.ygg/factory.yaml` (§5.5) | a lower layer overrides freely |

**Decided.** Rules bind and defaults do not. An operator overrides a default freely, while the result stays above
the floor.

**Decided.** A layer above a project may carry defaults too, and may turn one into a rule, such as "every project
uses this process". **Proposed:** the form of such a rule belongs to the design of the authoring path, with the
question of where processes live. This design builds the defaults and the floor of §5.4 only.

### 5.4 The floor

**Decided.** A layer may set a floor for how runs behave. The operator's config tightens from the floor and never
goes below it.

**Proposed.** The floor is a data file, `standards/hvergelmir/floor.yaml`, beside the baseline. It holds two keys
and no more:

```yaml
# standards/hvergelmir/floor.yaml
version: 1
mode: key-points          # the loosest mode a run may use: step-by-step, key-points or unattended
stops: [plan, merge]      # approval points that stop in every run, in every mode
```

- **`mode`** merges to the tightest value on the path. The order is the one Gungnir has: `step-by-step`,
  `key-points`, `unattended`.
- **`stops`** merges as a list does today: a lower layer keeps every entry and may add.
- **A hard approval point** already stops always. Naming one in `stops` changes nothing and is allowed.
- **`design: auto` and `ui: auto`** in the operator's config are refused when the floor's `stops` holds that point.

**Proposed.** `ygg` checks the operator's config against the merged floor where it checks the config today, before
the first session of a run. It refuses a config below the floor with a message that names the rule's file, the
layer that owns it, and the setting that broke it. `ygg doctor` runs the same check.

**Decided.** A loosening of a floor is an exception: the record that exists today, at the layer that owns the
rule, with its owner and its end date. **Proposed:** an exception to a floor names the file and the key as its
`rule`, such as `hvergelmir/floor.yaml#stops.plan`, because a data rule has no ID.

**Proposed.** An exception to a floor is the first exception that a run applies, so it carries its effect as
data, in a new field `allows`: for `stops`, the approval points it takes off the list; for `mode`, the loosest
mode it allows. `ygg` computes the floor of a run as the merged floor, less the unexpired exceptions whose `scope`
covers the run's repository. (One program applies an exception today, outside any run: `check-repos.sh --check
images` passes a deviation from `OU-WI-05` while an unexpired exception covers it.) The scope stays a list of
repositories, and never names an operator. The run's record names each exception it applied.

### 5.5 Defaults, and what stays on the operator's machine

**Decided.** A project carries defaults. A person who clones the project and runs `ygg` gets the project's process
without writing a config.

**Decided.** One file becomes three kinds of thing:

| Kind | Where | Owner | Examples |
| --- | --- | --- | --- |
| Rules | the layers' repositories | each layer's owners | standards, guarded paths, the floor |
| Defaults | `.ygg/factory.yaml` in a layer's repository | the layer | the default graph, parameters, suggested roles, a stricter mode or stops |
| The operator's own | the operator's machine | the operator | where credentials come from, the container engine, models, spending caps, stricter approvals |

**Proposed.** `.ygg/factory.yaml` has the schema of `factory.yaml`, less the keys that belong to a machine. `ygg`
refuses these keys in a repository's defaults: the sandbox engine, any path on the host (the realms folder, a
private skills folder, the spend journal, mounts), and anything about credentials. The builder writes the exact
list from the schema; the rule is "a key whose value is true of one machine only".

> **Changed by [model endpoints](2026-12-29-model-endpoints-design.md) (2026-12-29), from the switch to endpoints
> on.** `endpoints`, `serve` and `replace` are the operator's own, so a repository's defaults may not hold them. They
> may hold the agent and the model of a role, since a model's name no longer says where it is served or who pays. The
> change that brings these defaults also brings this refusal.

**Proposed.** `ygg` builds a run's config in this order, each one overriding the one before:

1. the defaults of each layer, from the top of the tree down to the project;
2. the operator's own `factory.yaml`;
3. the flags of the command.

Then it checks the result against the floor. The operator's file is found as today, and backlog item B-580 widens
where `ygg` looks for it. A run prints which files it read.

**Proposed.** The folders of the libraries and the realms stay the operator's own for now. In today's schema a
library is a folder on the host, and `ygg` fetches none. The versions of the libraries and the graph are already
pinned in the project's `umbrella.yaml`. A source that `ygg` can fetch a library from belongs to the design of the
authoring path. Until then, a second operator sets their credentials, their caps and where the libraries are.

**Proposed.** Spending caps stay the operator's own. A cap in a repository's defaults would spend the operator's
money by someone else's choice.

### 5.6 When a rule starts to bind

**Decided.** At once. A repository is checked against the current rules of the layers above it. There is no pin
per repository. This keeps the decision of the tree and standards design: the lag a pin allows is a quiet
loosening.

**Decided.** A team that needs time gets an exception with an end date. It is the grace period, and a person at
the layer that owns the rule approves it.

**Decided.** The layer that adds or tightens a rule checks its children before the change merges. Its author
brings the fixes or the exceptions with the rule. The list of children (§5.2) is what makes that check possible.

**Proposed.** A run reads each layer above at the head of its default branch when the run starts, and records the
commit of each in the run's ledger. A run is then repeatable from its record, with no pin in the repository.

**Proposed.** When a paused run continues (`resume`, `approve`, `reject`, `retry`), `ygg` reads the layers again and
checks the floor and the baseline as they are then, and records the new commits. A floor that tightened during
the pause refuses the operator's config, not the run: the operator continues with a tighter mode. The defaults
stay as they were merged at the start, so a run does not change its process halfway.

**Proposed.** When a layer above cannot be reached, `ygg` uses the copy it fetched last, if that copy is less than
a day old, and the run's record says so. With no such copy, the run does not start. A longer window would be the
lag that this section rules out; no window would stop work on every network fault.

### 5.7 A project that leaves its layers

**Decided.** A person with access to a lower repository can change or remove its link. Three defences apply, each
for what the one before cannot hold:

1. **In a run, the link is guarded.** `.ygg/guardrails/**` joins the guarded paths that every repository has, with
   or without a layer above. The defaults in `.ygg/factory.yaml` are not guarded, unless a repository lists them. A run reads the files as they stood at its starting commit. A task that changes the link
   stops at `guardrail-change`, and gains nothing from the change in the same run.
2. **At merge, the owners of the layer above approve.** The repository's code owners file names them for
   `.ygg/guardrails/` and `standards/`, and its ruleset requires their review. `ygg layers check` warns when the code
   owners file has no entry for `.ygg/guardrails/`.
3. **From above, the layer knows its children.** A scheduled check in the layer's repository reads each child it
   lists and fails when a child no longer names it as parent, or no longer passes. People of the child cannot edit
   that check.

**Decided.** One limit stays. On their own machine an operator can delete the link and run. The factory makes
that visible and does not claim to prevent it: a run records the layers it ran under in a file of the run, a tool
that opens the run's pull request copies them into it (the company umbrella's `ygg-run-prs.sh` does), and the change to the link still has to pass defences 2 and 3 to merge.

**Proposed.** An organisation-wide required check on GitHub would strengthen defence 2, because a repository's
admin cannot remove it. **Not verified:** which GitHub plans offer it. The design does not depend on it.

### 5.8 What `ygg` does

**Decided.** `ygg` resolves the layers itself. The separate checker script is retired into it.

**Proposed.** The commands, with names the change proposal may improve:

| Command | What it does | Where it runs |
| --- | --- | --- |
| `ygg layers show` | prints the chain of this repository, the rules that bind it with their layer, the merged floor, the defaults, and the exceptions in force | a person's or an agent's terminal |
| `ygg layers check` | checks this repository against its chain: what `check_standards.py` checks today, the floor, the hierarchy file, the code owners entry | every repository's lint |
| `ygg layers check --children` | checks each child this layer lists, at the head of its default branch; an umbrella also checks each submodule at its pinned commit, as the script does today | the layer's own lint, before a rule merges, and on a schedule |
| `ygg run`, `ygg doctor` | resolve the layers, merge the defaults, check the config against the floor, load the merged baseline | every run |

**Proposed.** A run also loads the merged baseline of guarded paths. This enforces the baseline for the first time
(§4): a guarded path of a layer above stops a run even when the repository's own list omits it. Runs on Ouroboric's
own tree will meet new `guardrail-change` stops, such as a change under `.github/workflows/`. That is what the
Hvergelmir page already says a run does.

**Proposed.** The code that resolves and checks the layers lives in Gungnir, with a small command of its own beside
`ygg layers`, as `guardrails check` has today. A repository's lint runs that command as a pre-commit hook built
from Gungnir's source at a tag. Odin depends on Gungnir, so the hook cannot be `ygg`; and Odin has no released
binary today. A release of `ygg` is a gap of its own, and this design does not wait for it.

**Proposed.** `ygg` fetches a layer with `git`, with the access the operator's own `git` has. `ygg` reads and
stores no token for it. A layer the operator cannot read is a refusal with the repository's name.

### 5.9 What changes for Ouroboric

- Ouroboric's tree does not change. Each repository below the company umbrella gains a
  `.ygg/guardrails/hierarchy.yaml` that names its parent, in a pull request of its own. In each repository's lint,
  `--parent` takes the place of `--root` (changed 2026-12-29).
- `check_standards.py` stays until `ygg layers check` passes the script's own tests on Ouroboric's tree, and until the
  company's daily check runs too (changed 2026-12-29). Then the
  script is removed with the base CI's `standards` piece. The `layers` piece, which runs Gungnir's hook
  `check-layers`, takes its place (changed 2026-12-31).
- The baseline gains `.ygg/guardrails/**`.
- **`guardrails.yaml` moves** from the root of each repository to `.ygg/guardrails/guardrails.yaml`. `ygg` reads the
  new place and, for a time, the old one. A repository that has both is refused. Each repository moves in a pull
  request of its own, and the baseline's entry `guardrails.yaml` goes when the last one has moved. The file still
  guards itself.
- Asgard's company template writes `.ygg/guardrails/hierarchy.yaml` when the company has a layer above, and drops
  `.ouroboric/standards.yaml`. Whether a company made with Asgard sits under Ouroboric's standards at all is that
  company's choice, and the template's default is no parent.

## 6. Approaches considered, and the order of work

| Approach | For | Against |
| --- | --- | --- |
| **`ygg` resolves the layers itself** (chosen) | one implementation; any company gets it with the binary; the run needs the merged floor anyway | the largest change to the engine; a run must reach the layers above |
| A separate standards tool writes a resolved file that `ygg` reads | the engine stays small | the file is a copy that can drift or be edited; two tools to install |
| `ygg` takes the floor and the defaults, the script keeps the written rules | the least work now | two programs work out the layers, and will disagree |

**Decided:** the first.

For how a rule reaches a repository, the founder first chose a declared link at a pinned commit with automated
bumps, then chose "at once" when shown that the tree and standards design had already turned pins down (§5.6).

**Proposed** order of work. Each step is useful alone:

1. **Resolve and show.** The schema of `hierarchy.yaml`; `ygg` finds the chain by `parent:`; `ygg layers show`.
   Ouroboric's repositories get their files.
2. **Check.** `ygg layers check` does what the script does, proved by the script's tests, plus the hierarchy file.
   `--children` follows. The script is retired.
3. **The floor.** The schema of `floor.yaml`, its merge, and the refusal in `ygg run` and `ygg doctor`.
4. **The run.** The merged baseline in a run; the layers and their commits in the ledger and in a file of the run,
   which `ygg-run-prs.sh` copies into the pull request.
5. **Defaults.** `.ygg/factory.yaml` and the merge order.
6. **Asgard's template** and the documents of §7.
7. **The move of `guardrails.yaml`** (§5.9), repository by repository. Nothing else waits on it.

## 7. Changes to other documents

- The tree and standards design, §9.5: the chain comes from the hierarchy file and the tree, not from `AGENTS.md`.
- `standards/README.md` and the Hvergelmir page of the company umbrella: the floor, the hierarchy file, and that a
  run loads the merged baseline.
- The page [What the factory requires of a project](../../3-using/explanation/what-the-factory-requires-of-a-project.md):
  how a project names its company.
- The engineering spec: the config's merge order and the floor's check, by change proposal.

## 8. What comes after

- **Processes and realms in the layers,** with a rule that requires a process (the authoring path).
- **A project with no umbrella, and delivery across repositories.**
- **A way to write a company's first standards,** for a company that is not Ouroboric. Asgard is its likely home.
- **Caps and allowed models in the floor,** when someone needs them.

## 9. Open questions

- **Access from above.** `ygg layers check --children` needs to read every child. In CI that is a token of the
  layer's repository with read access to its children. Who sets that up, and how the docs say it, is open.
- **The one-day window of §5.6.** It is a guess. A run with only local models on a machine with no network is the
  case that tests it.

## 10. Left to the builder

- The names of the commands and their flags.
- The exact list of machine-only keys that `.ygg/factory.yaml` refuses.
- Where `ygg` keeps its fetched copies of the layers.
- The wording of each refusal, within the rule that it names the file, the layer and the setting.
- How `ygg layers check` reaches the tests of `check_standards.py`.

## 11. Success

- A company that is not Ouroboric writes a rule in its repository, and a project in another repository, outside
  any umbrella, fails its lint when it breaks the rule.
- A company sets `stops: [plan]`. An operator's `ygg run` with a config that lets the plan pass alone is refused
  before the first session, and the message names the company's file.
- A person clones a project that has `.ygg/factory.yaml`, sets their credentials, their caps and where the libraries
  are, and runs the project's process with no other config.
- A project removes its `parent:`. A factory run that does so stops at `guardrail-change`; a hand edit needs the
  code owners' review; and the company's scheduled check fails within a day of a merge.
- The record of a run lists the layers the run ran under, with the commit of each, and the pull request that
  `ygg-run-prs.sh` opens shows them.
- Ouroboric's tree passes `ygg layers check` with the results the script gives today.
