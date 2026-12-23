---
title: Standards, labels and judges design doc
status: proposed
date: 2026-12-23
related: [../charter.md, 2026-12-23-layers-design.md, 2026-12-16-stacks-library-design.md, 2026-12-09-process-library-design.md, 2026-12-22-tracker-adapters-design.md, ../../5-research/2026-12-23-operator-journey-audit.md]
style: direction
---

# Standards, labels and judges design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Fable 5.2), from a conversation held 2026-12-23 |
| **Within** | Gungnir holds the schemas of labels and of a check's declaration, and resolves which rules bind a repository; Odin gives the rules to the sessions and writes the coverage; each layer holds the checks of its rules |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

This design is the first of two that carry out decision 5 of the
[operator journey audit](../../5-research/2026-12-23-operator-journey-audit.md) and answer its open doubt: what a
realm is for. It builds on the [layers design](2026-12-23-layers-design.md). The second design covers a
repository's environment, the process a project carries, and the retirement of realms.

## 1. Summary

A standard says what must be true of a codebase. A judge decides whether a codebase meets it. Today a realm holds
both, fused in one script, and a realm must exist before a language can be used. This design separates them.

```text
layers                      repository                       a run
──────                      ──────────                       ─────
rules, each with            labels: what the                 the rules that bind
"Applies to: <labels>"  ──► codebase is and what it  ──►     the repository, judged by
labels, defined             is written in                    a panel of judges
```

- **Rules live in the layers** and say which labels they apply to.
- **A repository labels itself,** in a guarded place: what it is (`backend-service`, `http-api`) and what it is
  written in (`go`).
- **A panel of judges** judges the work against the rules that bind the repository. A deterministic judge is a
  check. A non-deterministic judge is a reviewer. A person is the last barrier behind both.
- **The run's record says, for each rule, which judges covered it.**

## 2. Intent

**Decided.** The framework serves the product's vision: the operator defines the level of determinism and the
place of the human in the loop that their needs call for.

**Decided.** The standard and the judge are two things. How standards are defined was settled by the layers
design. This design settles what judges and enforces them.

**Decided.** A realm should not gate a language, and should not weld an opinion about architecture to a
toolchain. The founder's cases: the four jobs of a realm do not need one realm per language; the React realm could
not build a static page, because it required an API; and a language with no realm could not be used at all.

## 3. Goals, non-goals, anti-goals

### Goals

- A rule binds every codebase it is meant for, in any language, and no other.
- An operator chooses the mix of judges, and a layer can require a minimum.
- One rule is judged the same way in every repository it binds.
- A person can see, for one repository, which rules bind it and what judges each.
- A company can take rules and judges that work for another, and keep control of when they change.
- A fault in a check, once found, is not forgotten.
- A codebase in a language nobody prepared can be judged on its first day.

### Non-goals

- **A repository's environment** (its dev container, its services), **templates, and where a project's process
  lives.** They are the second design.
- **Moving every rule out of today's realm scripts.** This design gives the rules a form and a place. The second
  design moves them, realm by realm.
- **An index or a market of packs.** A pack is found by its address.

### Anti-goals

- **A rule that silently does not apply.** A rule that does not bind a repository says so in the record, with the
  reason.
- **A repository that escapes a rule by how it labels itself, unseen.**
- **A judge that is a fallback for another.** Every judge on the panel is responsible for the whole job.
- **Double standards.** Two repositories under one rule, each with a judge of its own.

## 4. What is there today

- **A realm fuses the rule and its enforcement.** Each realm has a ladder of checks, scripts baked into the
  sandbox image where the agent cannot edit them. The Go tool realm has six (`static`, `unit`, `tdd`, `deps`,
  `security`, `docs`). The Go API realm has eight: it has no `docs` rung and adds `contract`, `authz` and
  `integration`. The React realm has twelve, with design tokens, screens and accessibility. The scripts are hardened: the Go `static` check verifies the
  module cache against `go.sum`, because an agent could edit a cached dependency.
- **The rules those scripts enforce are written nowhere else.** "A change has a failing test first" exists as
  `go-tdd.sh` and `web-tdd.sh`, and as no rule with an ID. **Read:** one file under the realms' checks names a rule
  ID.
- **Rules with IDs exist for other things.** The layers hold rules as headings, `## <ID> (MUST|SHOULD|MAY) <title>`,
  with a `Tightens:` line. Yggdrasil's `standards/realms.md` holds 28: the rules a realm itself must meet.
- **A precedent for both ideas exists.** Each realm readiness rule has a scope (`all`, `build`, `document`,
  `runtime`) that says which kind of realm it applies to, and a check that is `auto` (a script decides), `human`,
  or both.
- **Reviewers are judges without the name.** The task loop runs reviewer sessions after the checks. Their prompts
  are steps of the process library. They are not given the rules of the layers.
- **A check's failure names the check,** not a rule.
- **An exception names a rule and repositories.** One program applies one: `check-repos.sh --check images` passes
  a deviation from `OU-WI-05` while an unexpired exception covers it. `check_standards.py` only validates the
  records. No run applies an exception. (The layers design says a floor's exception is the first that a program
  applies; that sentence is wrong and is corrected with this design.)
- **The spec stage picks a realm from a list written into its prompt.** The prompt is a step of Jormungandr, so a
  new realm means a new version of that step. The session also gets the realms and their versions as an input.

## 5. The design

### 5.1 Standards and judges

**Decided.** A standard is a rule: what must be true. A judge decides whether a codebase meets it. They are
written apart.

**Decided.** There are two kinds of judge, and a person behind them:

| | What it is | Its nature |
| --- | --- | --- |
| A deterministic judge | a check: a program | the same answer every time |
| A non-deterministic judge | a reviewer: a model that reads the work against the written rules | broad, and it can miss or vary |
| A person | the operator, at the approval points | the last barrier, in case the two above failed |

**Decided.** The judges of a run are a panel. Once defined, all of them are responsible for the job; none takes
over from another. A repository with only deterministic judges has its strengths and its gaps, and so has one with
only non-deterministic judges. An operator who values tight guards uses both.

**Proposed.** A rule with no judge is unjudged, and the record says so. It is not "judged by a person": the person
stands behind the judges and is not one of them. A rule that needs a person's taste gets a non-deterministic judge
that prepares the case, and an approval point where the person decides.

### 5.2 Labels

**Decided.** Labels connect rules to codebases, and they are defined on both sides. A rule says which labels it
applies to. A repository classifies itself among the labels that exist, in a place the guardrails protect.

**Decided.** Labels describe separate things: what a codebase is, and what it is written in. A Go service with an
HTTP API carries all three: `go`, `backend-service`, `http-api`. A rule that every HTTP API provides OpenAPI
documents binds it whatever its language. A rule that backend services follow a ports and adapters architecture
binds it too. A rule that Go code uses one logging library binds any Go codebase, a service or a tool.

**Proposed.** The layers define the labels, as they define rules. A layer's `standards/labels.yaml` lists each
label with its meaning. A repository may carry only labels that its chain defines, so a label means one thing
below the layer that defines it. A lower layer may add labels, and the file merges as a list does: it keeps every
entry above.

```yaml
# standards/labels.yaml of a company
version: 1
labels:
  go: code written in Go
  backend-service: a long-running process that serves other programs
  http-api: it serves requests over HTTP that other code depends on
  web: it runs in a browser
```

**Proposed.** A repository's labels are in `.ygg/guardrails/labels.yaml`, beside the hierarchy file of the layers
design. That folder is guarded in every repository, and its code owners are the repository's and those of the
layer above. A repository with two parts labels its folders, so neither part takes the other's rules:

```yaml
# .ygg/guardrails/labels.yaml of a repository with an API and a front end
version: 1
labels: []                       # for the whole repository
paths:
  api/: [go, backend-service, http-api]
  web/: [web]
```

**Proposed.** A repository that labels itself too little is the weak point: leaving out `http-api` escapes the
OpenAPI rule. Three things answer it. The file is guarded, so a run that changes it stops. Its code owners approve
a change at merge. And one judge has the job of questioning the labels: it reads the code and reports, for a
person, a label that the code seems to deserve and the file lacks. It is a non-deterministic judge that a graph
runs once in a run, not in each task's loop. Its report goes to the run's record and to an item, as a gap does,
and never to the implementer, who cannot change the guarded file. Reading the files is used to question what a
repository claims, and never to decide what applies.

### 5.3 Which rules bind a repository

**Decided.** A rule names its labels with logical operations. Some rules apply only to backend services written in
Go, others to any Go codebase.

**Proposed.** The rule carries one more line under its heading, beside `Tightens:`:

```markdown
## EX-GO-03 (MUST) A Go service logs through the company's logging library

Tightens: none
Applies to: go and backend-service
```

| Line | Binds |
| --- | --- |
| `Applies to: go and backend-service` | Go backend services |
| `Applies to: go` | any Go codebase |
| `Applies to: http-api or grpc-api` | either kind of API |
| `Applies to: backend-service and not prototype` | backend services, except prototypes |
| no line | every repository below the layer, as today |

**Proposed.** Three rules keep it safe:

- **Brackets are required** where `and` and `or` are mixed.
- **A change of labels shows its effect.** With `not`, adding a label can make a rule stop binding. When a
  repository's labels change, the lint of the repository prints the rules that start and that stop binding it. The
  reviewer of the pull request reads the list in the lint's output; nothing comments on the pull request.
- **A lower layer does not narrow a rule.** A rule that tightens one above binds at least what that one binds.
  Narrowing is a loosening, and a loosening is an exception.

**Proposed.** `ygg layers show` prints, for a repository or a folder of it, each rule of its chain as bound or not
bound, with the reason: the labels the rule asks for and the labels the repository has.

### 5.4 Checks name their rules

**Decided.** Every check names the rules it enforces.

**Decided.** The layer that defines a standard defines its judges. A judge defined lower down would make double
standards: a fault in one repository's judge would loosen a rule there while another repository enforces it well,
and the judges would drift apart.

**Proposed.** So a rule and its judges live in the same layer and change together, in one pull request, under the
same owners:

- **A layer carries the checks of its rules.** `ygg` takes them from the layers it resolved, at the same commit as
  the rules. A project does not choose which library judges a rule of a layer above.
- **A check enforces only rules of its own layer.** A check in a lower layer that names a rule from above is
  refused. A lower layer that wants more writes a rule of its own that tightens the one above, and judges that.
- **A new language is a contribution upward.** A team with a service in a language that the company's rule has no
  check for adds the check to the company's layer, where the rule's owners review it. Every such service then has
  it at once. Until then the coverage shows no deterministic judge for that rule.
- **The reviewers' instructions on a rule** come from the layer that owns the rule, by the same reasoning.

**Proposed.** The deterministic judges are then the same everywhere. The non-deterministic judges get the same
instructions everywhere, and the operator still chooses the process and the model that run them, so two teams may
get different judgements.

**Decided.** The answer to that is a path, and no requirement: a layer that needs its rules judged one way
defines the graphs too, and requires them. The reviewers, their number and their place in the process are then
the layer's. An operator or a project's owner takes this path when they see the need. The form of a rule that
requires a process is the second design's, as the layers design says.

**Proposed.** A check is a part with a declaration beside its program:

```yaml
# a check's declaration
name: go-tdd
enforces: [EX-QA-01]             # the rules it judges
applies_to: go                   # the codebases it can judge
```

- **`enforces`** names rules by ID. A check that enforces no rule is refused: the rule is written first.
- **`applies_to`** is the check's own reach, in labels. One rule may have several checks, one for each language:
  `go-tdd` and `web-tdd` both enforce `EX-QA-01`.
- **A failure names the rule.** The result of a check carries the IDs it enforces, so the implementer and the
  person read which standard the work broke.

**Proposed.** The deterministic judges of a run are the checks, in the layers of the repository's chain, that
enforce a rule binding the repository and whose own `applies_to` the repository meets. The process still decides
when they run: after an attempt, before landing.

**Proposed.** This design does not yet choose a run's checks by labels. Until the second design, a repository
still pins a realm, the realm's ladder decides which checks run and in which order, and the checks stay baked in
the realm's image. What this design adds to them is the declaration: each check of a realm gains `enforces` and
`applies_to` in the realm's `pack.yaml`, and the rules it enforces are written in Yggdrasil's layer. The refusal
of a check that names a rule of another layer starts when the checks move into the layers. So does a run on a
language that no realm serves, and so do checks that run in a labelled folder: until then `paths:` serves the
binding, `ygg layers show` and the text of the rules.

**Proposed.** A check says which rule each failure is about. A failure in a check's result gains an optional
`rule`. A check that enforces one rule need not set it; a check that enforces several sets it on every failure.
The coverage of §5.8 and the exceptions of §5.10 work by rule from that field.

**Proposed.** Some rules are judged outside a run: by the lint of a repository, as the docs standard and the
repository's settings are today. A check's declaration says where it runs, `run` or `lint`, and the coverage shows
a lint check as the deterministic judge of its rule, with no result from the run.

**Proposed.** A rule may ask for a kind of judge, with a third line: `Judge: deterministic`. Such a rule, bound to
a repository for which no check exists, fails before the run's first session, with the rule's name. Without the
line, any judge of the panel may cover the rule.

### 5.5 Packs: sharing rules with their judges

**Decided.** A company reuses another's rules and judges as a shareable pack: rules together with the judges that
enforce them, taken at a pinned version.

**Proposed.** A pack is a repository, or a folder of one, that holds rules, the labels they use, and the checks
and the reviewers' instructions for those rules. A layer includes a pack by naming its address and a commit:

```yaml
# standards/packs.yaml of a company's layer
version: 1
packs:
  - source: https://github.com/example-org/quality-pack
    commit: 4f2a9c1e7b3d5a6f8091a2b3c4d5e6f708192a3b
```

- **The included rules become the layer's own.** They bind everything below the layer at once, as its other
  rules do, and their judges come with them. The rule of §5.4 holds: the layer that owns the rule owns the judge.
- **The pin is the layer's choice.** A new version of the pack reaches the layer when its owners move the commit,
  in a pull request they review. Inside a company a pin would be a quiet loosening; between companies it keeps an
  outside party from changing the company's rules without its say.
- **Rule IDs keep the pack's prefix,** so a rule reads the same in every company that includes it. Two packs with
  one prefix, or a pack's ID that the layer already uses, are refused.
- **A layer may tighten an included rule** with a rule of its own, as it may for a rule from above. It does not
  edit the pack's text or its checks; a change goes to the pack.
- **Ouroboric's own rules and checks become the first pack,** the reference that the charter promises. The second
  design moves them there.

Making another company's repository the layer above was turned down: its changes would bind at once. So was no
mechanism at all, where each company copies by hand.

### 5.6 The non-deterministic judges, and the text of the rules

**Decided.** The non-deterministic judges read the rules that bind the repository. Where the deterministic checks
have a gap, a non-deterministic judge should catch it and raise it for a person to decide.

**Proposed.** The rules reach the sessions as text. Odin gives the implementer and each reviewer the rules that
bind the repository, or the folder a task works in: the ID, the word, the title and the body of each. This is the
sharing of context and standards that the audit's decision 3 asks of the factory.

**Proposed.** A reviewer reports each finding against a rule's ID where one applies. A finding against no rule is
allowed and says so: it is the reviewer's own judgement.

### 5.7 A layer's floor on the panel

**Proposed.** The layers give the checks of their rules. The operator chooses the rest of the panel: how many
reviewers the process runs, and with which models. A layer may require a minimum, in the floor file of the layers design:

```yaml
# standards/hvergelmir/floor.yaml
version: 1
mode: key-points
stops: [plan, merge]
judges:
  reviewers: 1                   # at least this many non-deterministic judges read the rules
```

Together with `Judge: deterministic` on a rule, that is the whole floor. It merges one way: a lower layer may ask
for more, and not for less.

### 5.8 The record of a run

**Decided.** A person can see which judges covered each rule.

**Proposed.** Each run writes a coverage file, and the pull request tool copies its summary:

| Rule | Bound | Deterministic | Non-deterministic | Result |
| --- | --- | --- | --- | --- |
| `EX-QA-01` a failing test first | yes | `go-tdd` | 2 reviewers | met |
| `EX-AP-02` an HTTP API has OpenAPI documents | yes | none | 2 reviewers | met |
| `EX-GO-03` the logging library | no: lacks `backend-service` | | | |
| `EX-BR-07` the brand voice | yes | none | none | unjudged |

A language nobody prepared needs nothing special. The rules bind the repository through its labels, the judges of
the panel judge it, and the table shows where no deterministic judge exists. Whether that is acceptable is the
operator's choice, or a layer's.

### 5.9 A gap in a check feeds back

**Decided.** When a non-deterministic judge catches what a deterministic judge passed, the run reports it and
files an item. It does not stop. This is the self-improving behaviour that Ouroboric values.

**Proposed.** Two findings are kept apart:

- **The work breaks a rule.** The loop handles it as today: the implementer gets the finding and fixes it, and the
  run stops for a person only when the loop gives up.
- **A check has a gap.** The reviewer says so: a finding carries a mark that names the check and why it should
  have caught the fault. Reviewers only ever see work that passed every check, so a finding on a rule that has a
  check is not a gap by itself; most rules are broader than their checks. The work is fixed in the loop. A gap
  counts when the finding stood: the implementer fixed it, and no one overruled it. It is written into the run's
  record, shown in the pull request, and filed through the tracker the project uses, with the rule, the check and
  the evidence. One open item exists for each pair of check and rule: a later gap of the same pair adds its
  evidence to that item. A person decides, at the item, whether the gap is real. With no tracker, the record and
  the pull request carry it.

### 5.10 Exceptions act

**Proposed.** An exception already names a rule and the repositories it covers. Since checks name their rules, an
unexpired exception switches off, for those repositories, the checks' verdict on that rule: the check still runs,
its failure on that rule is recorded as excused, and the coverage file names the exception. A check whose
failures are all excused counts as passed for the loop; one with any other failure still fails. The reviewers
are given the exception with the rules.

### 5.11 The spec chooses the stack

**Decided.** The tech stack of new software is a design decision. It is stated in the brief, or the spec proposes
it and a person approves it with the spec. The layers bound the choice: a company's rule may name the stacks it
allows.

**Proposed.** The spec states the labels of each repository it creates. For such a repository the rules are
bound when the spec is approved, and a rule that asks for a deterministic judge it lacks is refused then, not
before the first session. Odin writes `.ygg/guardrails/labels.yaml` into the repository's first commit from the
approved spec, as it writes the pins today. The list of realms leaves the spec stage's prompt with the second
design, which also says how the new repository gets its first files.

## 6. Approaches considered, and the order of work

For how a rule finds its repositories:

| Approach | For | Against |
| --- | --- | --- |
| **Labels on both sides** (chosen) | rules cross languages; "does not apply" is a visible fact; a layer can require | a repository can label itself too little |
| Rules decide from the files | nothing to declare | a rule that decides it does not apply is a silent hole |
| The repository lists the rules or suites it adopts | explicit | a repository leaves out what it finds inconvenient |

For what judges: the author first proposed a non-deterministic judge that "takes over" where no check exists. The
founder turned that down for the panel of §5.1.

**Proposed** order of work. Each step is useful alone, and none changes a run until step 3:

1. **Labels and binding.** The schemas of both label files; the `Applies to:` line and its check; `ygg layers show`
   with bound and not bound. The rules that exist get their lines in this step, with the founder: today none has
   one, so all 47 of Ouroboric's and Yggdrasil's would bind every repository, and the realm readiness rules are
   meant for realm repositories only. It follows steps 1 and 2 of the layers design, which is accepted and not
   yet built.
2. **Checks name rules.** The rules that today's realm checks enforce are written, with IDs. Each realm check gets
   its declaration; a failure gets its `rule`; the coverage file.
3. **The rules as text** to the implementer and the reviewers; findings against rule IDs.
4. **The gap report** and its item.
5. **The floor on the panel,** `Judge: deterministic`, and exceptions that act.
6. **Packs:** the schema of `packs.yaml`, the fetch at the pinned commit, and the refusals of §5.5.
7. **The judge that questions labels.**

## 7. Changes to other documents

- The layers design: the floor file gains `judges`; `.ygg/guardrails/` gains `labels.yaml`; `ygg layers show`
  gains the bound rules.
- `standards/README.md` of the company umbrella: the `Applies to:` and `Judge:` lines, labels, and that a layer
  carries the checks of its rules.
- The stacks library draft: superseded in part. Its library of one folder per stack becomes a library of checks;
  its other points are for the second design.
- The process library design: a check becomes a part with a declaration. A library's levels today are steps,
  loops and graphs, and skills come from Havamal by another way; where a layer keeps its checks is for the
  second design.
- The engineering spec: the check's result, the coverage file, the sessions' inputs, by change proposal.

## 8. What comes after

- **The second design:** the environment a repository declares, templates, the process a project carries, and the
  move of each realm's rules and checks into this form.
- **Skills that help an operator** write rules, labels and checks.

## 9. Open questions

- **How many rules fit in a session's context.** A company with hundreds of rules bound to one repository needs a
  selection or a summary. It is not a problem at today's sizes.
- **The cost of the reviewers reading the rules** on every task, in tokens.

## 10. Left to the builder

- The grammar of `Applies to:` within §5.3, and its error messages.
- Where a layer keeps its checks, and the form of a check's declaration.
- The form of the coverage file.
- The names of the first labels, with the founder, when the first rules are written.

## 11. Success

- A rule `Applies to: http-api` binds a Go service and a service in another language, and does not bind a static
  page. `ygg layers show` prints all three, with the reasons.
- A failing check tells the implementer the ID and the title of the rule it broke.
- A rule binds a repository whose realm has no check for it. The run's coverage file shows the rule with the
  reviewers that read it and "none" for the deterministic judge. (A run on a language that no realm serves is a
  success criterion of the second design.)
- A reviewer catches a missing test that the test-first check passed. The run lands the corrected work, the pull
  request lists the gap, and an item names the check.
- A repository drops a label. A run that does so stops at `guardrail-change`, and the pull request of a hand
  edit lists the rules that would stop binding.
- A check in a project that names a rule of its company is refused by `ygg layers check`.
- A company includes a pack at a commit. Its repositories are bound by the pack's rules and judged by the pack's
  checks. A new commit of the pack changes nothing for the company until its owners move the pin.
- A layer sets `Judge: deterministic` on a rule. A run on a bound repository with no check for it is refused
  before its first session.
