---
title: "One request changes several repositories proposal"
status: draft
date: 2026-12-25
related: ["../../../1-product/design/2026-12-21-multi-leaf-changes-design.md", "../../../1-product/design/2026-12-23-project-shapes-design.md", "../../../1-product/roadmap.md", "../2026-12-25-run-copy-and-single-repository/proposal.md"]
---

## Why

The accepted [design](../../../1-product/design/2026-12-21-multi-leaf-changes-design.md) says that one request may change several repositories, in one project or in several projects of a company, and that a person coordinates only the merges. This proposal is steps P3 and P4 of the operator journey initiative, order 4 of the roadmap. It comes right after the [run's own copy](../2026-12-25-run-copy-and-single-repository/proposal.md) and rests on it.

What is there today, read in the code on 2026-12-25:

- **A run sees one level.** The layers of a plan, the realm of a leaf, the services and the acceptance checks are read from the project's own `umbrella.yaml` alone. The code that makes a run's copy refuses a project that lists another project.
- **A plan has tasks and no parts.** `ygg.plan/v1` gives each task one `layer` and the tasks it depends on. Nothing says why one repository needs another, or what has to be live.
- **A run goes straight through its tasks.** It has one position and one approval point it can wait at. It delivers when it is done, and no command of it learns of a merge.
- **A pin is moved by hand.** The Go realm builds a repository alone, so a part that needs a sibling's new code stops.
- **The company's tools stop at one leaf.** `backlog-brief.py` refuses an item that names two. `ygg-run-prs.sh` opens the pull requests when the run is over.

## What changes

A run from the top of a tree:

- Odin: the run's copy holds the projects below its project, each with its own leaves. `ygg run --only <path>` copies only the children that it names.
- Odin: each repository takes its realm, its services and its acceptance checks from the umbrella that lists it. The graph, the libraries and the limits are those of the project where the run starts.
- Odin: a tree that is too large for the planner is refused before the first session. A company folder with no `umbrella.yaml` gets the text of the file to write.

A plan in parts:

- Gungnir and Jormungandr: the plan has a list `parts`, one for each repository that it changes. A part says why it is safe to merge alone, and what it needs from another part, with the reason, the files to read, and what must be `live`.
- Odin: it checks the parts, works out from the files whether a need is met by the landed commit or by the merge, and stops at the plan gate in every mode when there is more than one part.

The walk by part:

- Odin: a part is delivered when its last task has landed. The run goes on with the next part whose needs are met. When there is none, it stops at the gate `part-done`, which no mode passes alone.
- Odin: at `ygg run approve <run-id> part-done`, `ygg` fetches and finds each merge by itself. A person says what is live, names a merge that `ygg` cannot find, and may drop a part.
- Odin: the next part starts from its repository's default branch at that time. It gets the pin moved to the merge commit, or the files that the plan names.
- Odin: after the merges, the run delivers a branch with the pointers for each umbrella up to the project. The project's own branch is last.

The tools:

- Scripts: `backlog-brief.py` takes an item with several repositories. `ygg-run-prs.sh` opens a part's pull request as soon as it is delivered, with the approved spec in its text and the pull request to merge first.

## What does not change

- A plan that changes one repository. It runs and is delivered as run copy says.
- A graph that does not ask for parts. Only `voluspa/change` asks. The graphs that build or redesign a product go on as today, inside one umbrella.
- The sandbox, its mounts, and Gungnir's rule on the place of a git folder. No guarded file of Gleipnir or of a realm is touched.
- `ygg` opens, approves and merges no pull request, asks no forge, and never says by itself that something is live.
- **Left for later:** the single repository; two parts built at the same moment; a pin that is not a Go module; a realm or a library as a part; the layers of rules in a run. Until then a repository's own `guardrails.yaml` binds its part, as today.

## Leaves

- engine/gungnir
- engine/odin
- engine/jormungandr
- libraries/voluspa
- the yggdrasil umbrella (scripts, documents)
- the company umbrella (scripts)

## Success criteria

Each but the last is shown with scripted agents, at no cost, on a made-up company of two products.

- From the company's folder, one request changes the API of one product and the website of another that calls it. The API's part ends in a branch. The website's part starts after the merge and reads the API's merged description.
- A third repository in that request, which needs neither, is delivered before the first merge.
- With the need marked `live`, the website's part does not start on the merge alone.
- Inside one product, a website that `consumes` the API is built on the landed commit with no wait.
- A merge commit, a squash and a fast-forward are each found with no help from the person. A change that review altered stops the run and is shown.
- A request that names a Go library and a program that requires it moves the pin with no hand in it.
- No container runs while the run waits. After `ygg`, a realm and a skill were updated, the run goes on.
- The checkout of the operator is as it was, in every repository of the tree.
- One real change across two products ends in merged pull requests.

## Risks

- **A run stays open for days.** Each wait needs a person to come back. A change in two products, each with its own umbrella, can need three rounds of merges (question q2).
- **A second git command with the operator's settings.** Until now the push alone may use them. The fetch runs under the same rules, in a repository that no sandbox mounts.
- **What is merged stays merged.** When a later part fails, nothing takes the first one back. The plan has to say for each part why it can stand alone, and a person judges that.
- **A dependency that nobody declared.** `ygg` finds what files show. The planner and two reviewers are asked for the rest, and can miss it.
- **The walk is guarded in part.** The gates, the landing and the plan's form are under `guardrails.yaml`. A person approves each of those pull requests, and none may loosen for a run of one part.
- **The size.** Most of it is in Odin, where the assumption of one umbrella is in about fifteen places. A place that is missed shows as a refusal or, worse, as a check of the wrong product. Each has a test on a tree of two products.

## Decisions

By the founder:

- **Decided 2026-12-25:** a need between projects is met when the first part is merged, unless the plan marks it `live`, which the approver of the plan confirms.
- **Decided 2026-12-25:** inside one umbrella, a repository that `consumes` another may be built on its landed commit, before the merge.
- **Decided 2026-12-25:** a plan visits a repository once. A later cleanup there is a second request.
- **Decided 2026-12-25:** this comes right after run copy, before the single repository.

What the design proposes is taken as it is. The [delta](delta.md#rulings-of-the-author) lists where this change settles something that the design leaves open, or does it in a simpler way.

## Open questions

| | Question | Recommendation | What it costs |
| --- | --- | --- | --- |
| q1 | Does a run of **one** part also wait for its merge, and then deliver the pointer? The project shapes design proposes it for every run. | No. Only a run of several parts waits. | For one part the pointer still moves by the company's script or by hand, as today. Yes would keep every small run open until its merge. |
| q2 | Does the run move the pointers of **each** umbrella, up to the company? Each level needs the merge of the one below. | Yes, as the design says. The run is done when the whole tree agrees. | For two products: two pull requests with code, two with a product's pointer, one of the company, in three rounds. No would end the run at the products' umbrellas, and leave the company's pointers to a later sync. |
| q3 | May two products pin **one realm at two versions** in one run? | No. The run is refused at the start, and names both. | Such products must be brought to one version first. Yes means that a run holds a realm by name and version, in the prompts, the records and the sandboxes: a change of its own. |
| q4 | What about a Go library in a **private** repository? A sandbox has no credential for it. | The factory moves the pin for modules that the public proxy serves. Else the run stops, a person merges the pin by hand, and the run goes on. | One pull request by hand for each private pin. Handing the module into the sandbox is possible, and a change of its own. |
| q5 | The last proof is a **real** change across two products, with paid sessions. When, and with what cap? | After the free smoke passes, one run, with a cap that you set for it. | The cap you name, and your review of its pull requests. I have no measured figure for a run of this shape. |

## Notes

Built outside the factory, by agent sessions with pull requests that a person approves, test first. The project is pre-alpha: formats change with no migration, and a run that waits while its `ygg` is replaced by one with another form of the records may have to start again.
