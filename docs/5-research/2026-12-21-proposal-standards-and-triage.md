---
title: "Research: standards for proposals, and how to triage them"
status: draft
date: 2026-12-21
related: [research-task-triage-and-decomposition.md, 2026-12-20-change-graph-shapes-by-task-size.md, 2026-12-21-robin-comparison.md, ../1-product/charter.md, ../1-product/design/2026-12-09-process-library-design.md, ../2-engineering/changes/README.md, ../2-engineering/backlog.md]
style: research
---

# Research brief: proposals, from intake to decision

Prepared 2026-12-21. The question was how the factory should take in, triage, decide on and record proposals, from a
small change to a big initiative, when each operator and each project may follow different rules. Where work items live
(GitHub, Jira, a file) is a separate question; the seam is in [§6](#from-an-approved-proposal-to-work).

**Answer [ANALYSIS]:** keep a small fixed core and let everything else vary.

- **Fixed for everyone:** seven states, a record of who decided and why, and the rule that a person decides.
- **Set by each project:** what kinds of proposal exist, when each is required, its template, who decides, and where it
  lives. These go in one short file, and the factory ships ready-made profiles of it.
- **Do not build a workflow engine.** The long-lived processes keep one fixed set of statuses and vary the templates and
  the thresholds.

The evidence points at intake more than at templates: in every large process measured here, what fails is **unread and
unfinished proposals**, not badly formatted ones. Ours shows the same signs already.

## How to read the evidence labels

- **[MEASURED]**: counted on 2026-12-21 from a repository or a public API, by the method given.
- **[READ]**: read in a primary source or in this tree's code or documents.
- **[ANALYSIS]**: reasoning from the above.
- **[UNVERIFIED]**: not confirmed; do not rely on it.

## 1. What we have today

### What the documents say

[Spec-driven development][sdd] defines four tiers **[READ]**:

| Tier | Example | Artifacts | A person approves |
| --- | --- | --- | --- |
| 0, kickstart | a new product | charter, roadmap, first design doc | `charter`, then `design` |
| 1, fix or chore | a bug | one task with a failing test | the issue itself |
| 2, small change | a new setting | a change proposal and 1 to 3 tasks | `design` |
| 3, initiative | a new realm, payments | design doc, spec, plan, tasks | `design` |

"When in doubt, use the higher tier." The process says nothing on who triages, how a proposal is declined or deferred, or
what happens to one that nobody picks up. The status list of [`OU-DO-01`][docs] is `draft`, `accepted`, `implemented` and
`superseded`: there is **no status for "no" and none for "not now"**.

### What code enforces, and what is only a habit

| Rule | Enforced by |
| --- | --- |
| A person approves the direction of a run | Code: the `design` gate stops in every mode unless the operator sets it to `auto` (`odin/internal/gate/decide.go`) |
| Some stops can never be switched off | Code: the hard gates (`gungnir/gate.go`) |
| The fields of a proposal | Code: `ygg.proposal/v1` (`gungnir/schema/proposal.go`): why, changes, unchanged, leaves, success, risks, decisions, open questions |
| Standards tighten down the tree and never loosen | Code, for rules with IDs: `check_standards.py` |
| Which tier a piece of work is | Habit. The operator picks the graph by name (B-512) |
| Front matter, statuses, template sections | Habit. The standard says the docs rung checks them; no check of `status` was found in `check_standards.py` |
| A merged proposal moves to `archive/`, and its delta into the living spec | Habit |
| Work comes from an approved source | Partly. In Odin's code the gate `external-input` is raised only when a session answers that it is blocked. Nothing was found that checks where a brief came from |

### The habits are not holding [MEASURED]

- `docs/2-engineering/changes/` holds **65 change folders**, and `archive/` holds 2.
- Of the 65, 31 say `accepted`, 20 `draft`, 7 `proposed` (not in the standard's list) and 7 `implemented`. Some drafts have
  shipped: `2026-12-21-loop-checks-first` merged the same day, and `2026-10-19-voluspa` describes a library in daily use.
- One cause is in our code: Odin writes `status: draft` on every document it publishes (`odin/internal/views/views.go`),
  and nothing changes it when the person approves at the gate.
- The living spec, `docs/2-engineering/system/`, holds only its `README.md`.
- The backlog has **368 items under Open** and 94 under Done. Three new ones describe discovery, not defects (B-511 to
  B-513). It has become the intake for ideas, and it has no triage states. At least one open item, B-509, has merged.

### Where the process is ours and not the operator's

- **Folders:** Odin builds the paths itself (`odin/internal/engine/publish.go`): `1-product/design`,
  `2-engineering/specs`, `2-engineering/plans`, `2-engineering/changes`. A graph can set only the folder above them.
- **Contracts:** a graph's outputs must be of a closed list of types. An operator cannot add a field to a proposal.
- **Gates:** the names are a fixed list, with one approver: whoever runs `ygg approve`. No gate knows of two approvers.
- **Reach:** the docs standard says it binds "every product they build". Read strictly, an operator with an RFC folder of
  their own must leave it. This is the main conflict with the request.

What already bends: a project may use a library of its own with its own graphs and prompts, and the prompt of the
`proposal` step names none of our folders. That is the right place to extend.

## 2. Marola's MIPs, as one reference

Read at commit `2182bfc` of [marola][marola], 2026-12-02 **[READ]**. A MIP is a design doc of a fixed template, numbered
in order, for "non-trivial changes". Bugs and small enhancements are plain issues (MIP-0063 has the three tiers that ours
resemble).

**[MEASURED]** 78 MIPs since 2026-09-05: 42 draft, 19 implemented, 9 accepted, 8 partly implemented, none rejected. The
median length is 3,129 words. The 42 drafts have a median age of 65 days. The implemented ones first said so a median
of 0 days after the file was added, so for many the document and the work landed together.

| Works well | Looks heavy |
| --- | --- |
| Every MIP carries effort, gain and a one-line verdict (`do next`, `do when X lands`, `park`), so the index is a priority list | Every section is required, down to "write None" |
| `CANDIDATES.md`: ideas get one row until someone needs the design, with a "not MIP material" list | More than half the proposals are drafts, and none was ever declined. The verdict does a "no"'s job without saying it |
| Decisions are marked lines in the text, and an index is generated from them | Numbers are picked by hand and checked against open pull requests |
| Every open question carries a default answer | |

Take the verdict line, the candidates list and the default answers. Leave the length and the single template.

## 3. How established processes do it

All **[READ]** in the linked primary source unless marked.

| Process | When it is needed | Statuses | Who decides | What enforces it |
| --- | --- | --- | --- | --- |
| [Python PEP][pep1] | a new feature or a process change; an idea is discussed first | Draft, Accepted, Provisional, Final, Active, Deferred, Rejected, Withdrawn, Superseded | the Steering Council or a delegate; a core developer must sponsor | editors, and a syntax check |
| [Rust RFC][rfc] | "substantial" changes, with a list of what needs none | an open pull request, then merged ("active"), closed or postponed | the sub-team: all members sign off, then a final comment period of ten days | a bot and labels |
| [Kubernetes KEP][kep] | anything a user or operator would notice, or a large refactoring | provisional, implementable, implemented, deferred, rejected, withdrawn, replaced | the approvers of the owning group; a [production review][prr] by a separate team since 1.21 | **strongest found**: `kep.yaml` is validated in CI, and a missing review approval blocks the release |
| [Go proposal][go] | "notable" changes. **An issue first; a design doc only if the discussion asks for one** | Incoming, Active, Likely Accept, Likely Decline, Accepted, Declined, Hold | a small group, weekly, with public minutes | labels and a board |
| [TC39][tc39] | a change to the language | stages 0 to 4, each with entry criteria | the committee, by consensus | tests are required to finish |
| [Oxide RFD][rfd] | broad: decisions on hardware, software or company process | prediscussion, ideation, discussion, published, committed, abandoned | the author merges after 3 to 5 days for comments | a bot corrects the state |
| [Decision records][nygard] ([MADR][madr]) | one architectural decision | proposed, rejected, accepted, deprecated, superseded | whoever is listed as decision maker | none; the metadata is optional |
| [Google design docs][google] | when the solution is ambiguous. Not when the doc is an "implementation manual" | none | varies by team | none |
| [Amazon PR/FAQ][amazon] | a new product or initiative | none stated | senior leaders, after many drafts | none stated |
| [Shape Up pitch][shapeup] | work worth a cycle of up to six weeks | bet, or let go | a "betting table" of four people | the **circuit breaker**: unfinished work gets no extension by default |
| HashiCorp PRD, then RFC | impactful changes. Skip it when building takes less time than writing | WIP, In Review, Approved, Obsolete | named stakeholders | none found. **[UNVERIFIED]**: read in search extracts, the pages refused the fetch |

The size of the document varies a lot: Google suggests 1 to 3 pages for small work and 10 to 20 for large; a PR/FAQ is at
most six pages; the KEP template alone is 4,656 words.

**What they share.** One set of statuses for everybody. A list of what does **not** need a proposal. A written "no" that is
kept. One owner. Kubernetes shows how variation is handled at scale: its groups "have the freedom to customize the KEP
template", and the statuses stay the same.

### What goes wrong, in numbers [MEASURED]

| Process | Result |
| --- | --- |
| Python | 749 PEPs: 376 final, 131 rejected, 75 withdrawn, 36 deferred. Of 53 drafts, 32 are over a year old |
| Rust | 1,135 RFC pull requests merged, 953 closed without merge, 212 open. 55 of the open ones date from 2018 to 2022 |
| Kubernetes | 686 KEPs: 304 implemented, 293 implementable, **3 rejected**. The `provisional` ones have a median age of 7 years |
| Go | about 5,070 closed proposals, 1,302 with the accepted label, 1,257 open |

- **Go says it itself [READ].** Its [2026 reform proposal][goreform] reports a backlog that grows 23% a year, with a median
  age of over two years, and an ordering that is "neither transparent nor community-informed". The proposed fix is not a
  better template. It is a formal triage step, standard reasons for closing, a limit on active work, and a 30-day clock
  on unanswered questions.
- **Statuses rot when only people update them.** The old `provisional` KEPs and our 20 drafts are the same fault.
- **"Never rejected" is a warning.** Three rejections in 686 KEPs, and none in 78 MIPs, mean the "no" happens by silence.
- **Decision records are often dropped.** In a study of GitHub repositories, about half of those with decision records
  hold only one to five ([Buchgeher et al.][adrstudy]; abstract only).
- **Throwing work away is normal.** Amazon's authors say "most PR/FAQs never made it" to launch and call that a benefit.

### Spec tools

| Tool | What a project can change | Does it stop anything? |
| --- | --- | --- |
| [OpenSpec][openspec] | A schema in the project lists the artifacts, their templates and their order. Projects can add rules for each artifact | No, by design: "no phase gates". Its docs say project context and operation guidance are not "an enforceable check" |
| [Spec Kit][speckit] | Presets, extensions, workflows with gates, bundles. Separate paths for a feature, a bug, and **assessing an idea** (`go`, `needs-clarification` or `kill`) | A workflow's gate can stop its steps |
| [Kiro][kiro] | A choice of feature spec, bug-fix spec or a quick spec "with no approval gates" | The feature flow asks for approval of each phase |

**[ANALYSIS]** All three moved toward several process sizes and project-defined templates. So a declarative file with
presets is now a familiar shape and not an invention. What none claims is enforcement outside the agent's tool, which is
what Odin has.

## 4. Triage

### How the good ones triage

| Question | Best answer found |
| --- | --- |
| Does this need a proposal? | Rust and Kubernetes list what does **not**. Google asks whether the solution is ambiguous, not whether the change is large |
| How little is enough to start? | Go: a short issue. The design doc comes only when the discussion asks for it |
| How do you say no? | Go: named reasons, such as duplicate, infeasible, retracted, obsolete. Last call of one week first |
| How do you say not now? | Go's Hold column carries a note of **what it waits for** |
| How do you avoid piles? | Shape Up keeps no backlog. Go takes new proposals only when the active ones are looked at |
| What of missing information? | Go's reform: ask, and close after 30 days without an answer |
| How do you order? | Marola: effort against gain. Go's reform: priority, and time boxes by how contentious a proposal is |

### What an agent may do

| An agent may | A person must |
| --- | --- |
| Suggest the kind, citing the lines that led to it | Accept, decline or defer |
| List likely duplicates with links | Close as a duplicate |
| Ask for missing information, and draft the proposal | Set the priority among accepted work |
| Suggest a decline with a standard reason | Lower a kind that the rules or the agent raised |
| Raise the kind (ask for **more** process) | Change the rules themselves |

The reasons:

- **It works as help [READ].** Go has run a bot since 2024 that posts similar issues on new ones, and stays quiet when it
  finds none. In the part of the [feedback][gaby] that was read, people find it useful and ask for less noise. It suggests
  and does not close.
- **Accuracy varies by task.** A [2026 paper][tianoforge] on one firmware project reports triage time falling from 11 days to
  7 minutes. By a search summary, assigning a bug went very well and finding **invalid** reports was the hardest part
  **[UNVERIFIED]**: only the abstract was read, and it is one project. Finding invalid reports is the "no", the decision
  this table keeps for a person.
- **An approval on the tracker is not a control.** GitHub's own [agent controls for issues][ghagents] hold low-confidence
  changes for review, and say: "Approvals are a workflow convenience, not a security control." An agent that can write
  to an issue can apply the change. So the decision must be recorded by Odin, and agents get no write access.
- **A proposal from outside is data.** Its text can carry instructions. Spec Kit's assessment step says the same of its own
  inputs.

The direction of error matters most. A model that wrongly asks for more process costs minutes. One that wrongly asks for
less skips a person. So let a model only raise.

## 5. Ways to make it flexible

| Option | For | Against |
| --- | --- | --- |
| **A. Fixed process, templates vary** | Least to build. One vocabulary for Odin, reports and docs. Kubernetes works this way | Cannot say "two approvers" or "RFCs live in another repo". Someone else's process does not fit |
| **B. A process file with everything open**: types, fields, states, transitions, roles | Fits anyone | It is a workflow engine, and a second one beside the graphs. Every report must cope with unknown states. A file can describe a process with no person in it |
| **C. Profiles** (`solo`, `tiers`, `rfc`, `decisions-only`) | One line to start. Tested by us | A closed list. The first team that differs needs a fork |
| **D. Map onto a process the project has** | Right for existing projects: no migration, no second record | Needs a reader for each home. A state changed by hand outside must be trusted or checked |

Against our constraints:

| Constraint | A | B | C | D |
| --- | --- | --- | --- | --- |
| Gates that cannot be switched off | yes | only with limits added | yes | yes, if Odin still stops |
| Tighten, never loosen | yes | hard to compare two free workflows | yes | yes |
| Enforced outside the model | yes | yes, at a cost | yes | only where acceptance can be checked |
| Low ceremony for one person | fair | poor | **best** | does not apply |
| Existing projects | poor | good | poor | **best** |

**[ANALYSIS]** Take the narrow part of B, ship C as presets of it, and get D from two of its fields (`home` and `states`).
States and transitions stay fixed, which is what keeps B from becoming an engine.

## 6. Recommendation

### The core that every operator gets

1. **A record.** Each proposal has an id, a title, a kind, a state, an owner, where it came from, and its links.
2. **Seven states:** `incoming`, `needs-info`, `ready`, `accepted`, `declined`, `deferred`, and `closed` with an outcome (done,
   superseded or withdrawn). A project may rename them. Every name must map onto one of the seven.
3. **A decision has a person, a date and a reason.** A decline is kept. A deferral names what it waits for.
4. **Only a person moves a proposal to `accepted`, `declined` or `deferred`.** Odin writes the change. The operator's existing
   override (`gates: { design: auto }`) keeps its meaning, and the record then says that no person decided.
5. **Kinds have a floor set by code.** Rules on paths, contracts, new dependencies and the number of leaves set the lowest
   kind allowed. A model may raise it and never lower it.
6. **One home.** The proposal lives in one place, and everything else links to it.

Hard gates, budgets, the check ladder and the merge gate are not part of the process file and cannot be named in it.

### What each project sets

One file, `standards/process.yaml`. It is under `standards/`, so a change to it already stops for a person. It merges down the tree as
other standards do: a lower file may add a kind, a required section, an approver or a path rule, and may remove none.
The keys below are a sketch and nothing reads them yet.

**A solo founder:**

```yaml
schema: ygg.process/v1
profile: solo
home: {files: docs/proposals}
kinds:
  fix:        {needs: none, graph: voluspa/change-small}
  change:     {needs: [why, changes, unchanged, success], graph: voluspa/change}
  initiative: {needs: [problem, appetite, options, slices], graph: none}
floor:
  - {when: {paths: ["**/openapi.yaml", "**/migrations/**"]}, at_least: change}
  - {when: {leaves: 2}, at_least: initiative}
triage: {active: 3, needs_info_after: 30d}
```

**A team that has an RFC process:**

```yaml
schema: ygg.process/v1
profile: rfc
home: {repo: example-org/rfcs, path: text/, accepted_when: merged-to-default-branch}
states: {open: incoming, final-comment: ready, active: accepted, postponed: deferred, closed: declined}
kinds:
  fix:    {needs: none, graph: voluspa/change-small}
  change: {needs: [why, changes], graph: voluspa/change, approvers: 1}
  rfc:    {template: 0000-template.md, approvers: 2, comment_period: 10d, graph: none}
floor:
  - {when: {paths: ["api/**"]}, at_least: rfc}
```

The factory never writes the team's RFC states. It checks one fact by itself: the file is on the default branch, at a
commit. That is stronger than a label or a comment, and it matches spec §15.2, which refuses approval by comment text
alone.

### The default for us

Profile `tiers`, which is today's process with four repairs. They are worth making even if nothing else here is built:

1. Odin sets `status: accepted` when the person approves, and `implemented` when the work lands.
2. Add `declined` and `deferred` to `OU-DO-01`. Decide whether `proposed` belongs.
3. A check in `lint` refuses an unknown status and a finished change outside `archive/`.
4. Sort the 368 open items once into: do, defer with a trigger, or decline. Then keep a small active set. An idea that
   needs discovery becomes a one-page proposal in state `incoming`, and not a backlog item.

For initiatives, borrow three things: Shape Up's **appetite** (what it is worth, fixed before the design), Marola's one-line
**verdict**, and Go's order (**a short text first, a design doc only when asked for**).

### From an approved proposal to work

1. **The kind lists the graphs it allows.** The proposal names one of them, and the person sees the choice at the gate. This
   is the founder's option in B-512, with a closed list. A new, generated graph is a later step: it has to be checked
   against the same floor first.
2. **Planning and building are two runs.** The second starts from the accepted proposal at its commit. This avoids the
   problem B-512 names, that a resume refuses a changed graph. It needs a way to start `change` from an approved
   proposal, because today that graph always writes its own and asks again.
3. **An initiative becomes an ordered list of slices.** Each is a `change` with its own run and gate. The initiative closes when
   its slices do.
4. **Work items come from the accepted plan,** with the proposal's id on each.

**The seam with the tracker.** The proposal owns *why* and *whether*. The tracker owns *what is next* and *how far*. A tracker item
may be the way a proposal arrives, and may be its home for a team that decides on issues, as Go does. Both sides need the
same two things: a stable id, and a check of who approved that does not rest on text an agent could write.

### What must change

| Where | Change |
| --- | --- |
| Ouroboric `standards/docs.md` | The statuses. Say which parts bind a product whose operator has a process of its own |
| Ouroboric `spec-driven-development.md` | Tiers become the profile `tiers`. Add triage, decline and defer |
| Yggdrasil spec §7 and §10.4 | The core above; who may decide; when a brief from outside counts as approved |
| Gungnir | A schema for the process file and for the decision record |
| Odin | Update the status; take the publish folder from the file; compute the floor; check acceptance in an outside home |
| Voluspa | A graph that starts from an accepted proposal |

This touches approval points, so it is a tier 3 change and a `guardrail-change`.

### The cheapest experiment

No code, about a day:

1. Write the two files above by hand, and a third for a real public repository with decision records or RFCs.
2. Take the last 20 changes. For each, apply the floor by hand, and ask a model for the kind from the brief alone. Compare
   both with what was used and with what the run cost.
3. Take ten accepted documents of the outside repository, and fill in the core record from what is in git.

**It fails if** the floor lets through more than one change that a person would have stopped, or if more than two of the ten
records cannot be filled without guessing. In the first case, a person keeps choosing the kind. In the second, mapping
(option D) is wrong and an outside project has to import its proposals.

## 7. Questions for the founder

1. Do our docs standard and tiers bind products that other operators build, or are they a default they may replace? The rest
   depends on this answer.
2. May an operator run with no person deciding on small changes, as `design: auto` allows today, or should the core forbid it?
3. Is more than one approver worth building before there is a team that uses the factory?
4. Should ideas leave `backlog.md`, and are you willing to decline or defer most of the 368 open items?
5. When outside approval counts, is a merge to the default branch enough, or must the operator also approve in Odin?

### The founder's answers, 2026-12-21

These change the recommendation above, which stays as it was written.

- **1 and 2. It is up to every operator** whether they want gates, checks or a budget. The factory supports them and does not
  enforce them. So the core in §6 is a default that an operator may replace, and not a floor under everyone. Our own tree
  keeps its gates by our own choice. This reverses parts of the charter and the spec:
  [B-516](../2-engineering/backlog.md#b-516-an-operator-cannot-choose-to-run-without-a-hard-gate-or-a-budget-cap-discovery-needed)
  lists them.
- **5. An operator starts every run for now.** Automation comes later.
- **4. Later.** Our own backlog is looked at again when the final solution is in.
- **3** was not answered.

The design goes on as [B-515](../2-engineering/backlog.md#b-515-the-process-for-proposals-is-ours-and-an-operator-cannot-replace-it-discovery-needed).

## 8. What was not verified

- HashiCorp's pages answered with an error; their row rests on search extracts.
- The Go counts come from GitHub's search, by label. The accepted label may miss older proposals.
- Ages of Kubernetes proposals use the `creation-date` in their metadata, which some lack. Many `provisional` ones may be
  finished work with an old status, which is the point made in §3.
- "First said implemented" for Marola was found by searching each file's history for the status line.
- Go's 2026 reform is a proposal. Whether it was adopted was not checked.
- The accuracy of any model at choosing a kind for **our** work. The experiment measures it.
- How many of our 20 draft changes have shipped. Two were confirmed.
- IETF and company processes beyond those in the table were not read.

[sdd]: https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md
[docs]: https://github.com/ouroboric-dev/ouroboric/blob/main/standards/docs.md
[marola]: https://github.com/marola-dev/marola/tree/main/docs/MIPs
[pep1]: https://peps.python.org/pep-0001/
[rfc]: https://github.com/rust-lang/rfcs#readme
[kep]: https://github.com/kubernetes/enhancements/blob/master/keps/sig-architecture/0000-kep-process/README.md
[prr]: https://github.com/kubernetes/community/blob/master/sig-architecture/production-readiness.md
[go]: https://github.com/golang/proposal#readme
[goreform]: https://github.com/golang/go/discussions/80580
[gaby]: https://github.com/golang/go/discussions/67901
[tc39]: https://tc39.es/process-document/
[rfd]: https://oxide.computer/blog/rfd-1-requests-for-discussion
[nygard]: https://www.cognitect.com/blog/2011/11/15/documenting-architecture-decisions
[madr]: https://github.com/adr/madr/blob/develop/template/adr-template.md
[adrstudy]: https://research.jku.at/en/publications/using-architecture-decision-records-in-open-source-projects-an-ms/
[google]: https://www.industrialempathy.com/posts/design-docs-at-google/
[amazon]: https://www.aboutamazon.com/news/workplace/an-insider-look-at-amazons-culture-and-processes
[shapeup]: https://basecamp.com/shapeup/2.2-chapter-08
[openspec]: https://github.com/Fission-AI/OpenSpec/blob/main/docs/customization.md
[speckit]: https://github.com/github/spec-kit#readme
[kiro]: https://kiro.dev/docs/specs/quick-spec/
[ghagents]: https://github.blog/changelog/2026-07-23-agent-automation-controls-in-github-issues-in-public-preview
[tianoforge]: https://arxiv.org/abs/2608.23259
