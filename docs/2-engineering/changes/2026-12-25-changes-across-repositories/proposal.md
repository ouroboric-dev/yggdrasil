---
title: "One request changes several repositories proposal"
status: accepted
date: 2026-12-26
related: ["../../../1-product/design/2026-12-21-multi-leaf-changes-design.md", "../../../1-product/design/2026-12-23-project-shapes-design.md", "../../../1-product/roadmap.md", "../2026-12-25-run-copy-and-single-repository/proposal.md"]
---

## Why

One change often needs several repositories, and sometimes one of them must be merged before the next can be built. The accepted [design](../../../1-product/design/2026-12-21-multi-leaf-changes-design.md) lets one request do that, with a person who approves the plan and merges the pull requests. This proposal is its first version. It rests on the [run's own copy](../2026-12-25-run-copy-and-single-repository/proposal.md).

What is there today, read in the code on 2026-12-26:

- A plan has tasks, each with one repository. Nothing says why one repository needs another, or what has to be merged first.
- A run goes straight through its tasks and delivers at its end. It cannot wait for a merge.
- A run sees one level. A project that lists another project is refused.
- The graph `voluspa/change` names one realm in `serves`, the one of Go tools. It was never tried on an API or a website.

## The example

A company has two products. The **shop** has an API and a web repository. The **site** is a website in one repository of its own:

```text
company/            umbrella.yaml
  products/shop/    umbrella.yaml
    repos/api
    repos/web       consumes repos/api
  products/site     one repository, a website; it reads the shop's API and consumes nothing
```

The company's `umbrella.yaml` lists the shop as an umbrella, and the site as a leaf.

One request adds a field to the API and shows it in the shop and on the site. The run builds the API and the shop's web repository, one after the other, and delivers both. Then it waits. The person merges, says so, and the run builds the site with the merged description of the API at hand.

This company needs step 2. Step 1 does the same for a company whose repositories are all listed in one `umbrella.yaml`.

## What changes

### Step 1: a company whose repositories are direct leaves

- The change graph is tried on an API and on a website, and then says that it serves them.
- The acceptance check of a website gets the folder of that website, and of the API that it consumes. So a website may lie anywhere, and an umbrella may have several.
- The plan has a list `parts`, one for each repository: why it is safe to merge alone, and what it needs from another part. A need may say `live`.
- `ygg` puts the parts in one fixed order, those that need no merge first. A plan with several parts stops at the plan gate in every mode.
- A part is delivered when its last task has landed. Before a part that needs a merge, the run stops at the gate `part-done`.
- The person merges, fetches, and approves the gate. `ygg` looks in the operator's repository whether the change was merged as it was delivered. When it was altered, the run stays at the gate and shows how to see the difference.
- The next part starts from its repository's default branch, and its sessions read the files that the plan names from the merged one.
- The run ends when the last part is delivered.

### Step 2, straight after: products with repositories of their own

- The run's copy holds the projects below its project, each with its leaves.
- Each repository takes its realm, its services and its acceptance checks from the umbrella that lists it.

## What does not change

- A plan that changes one repository, and a graph that does not ask for parts.
- The push is still the only command with the operator's git settings. `ygg` fetches nothing.
- The sandbox, its mounts, and Gungnir's rule on the place of a git folder.
- `ygg` opens, approves and merges no pull request, asks no server, and never says by itself that something is live.

## Later, and what a person does meanwhile

| Not in this change | By hand until then |
| --- | --- |
| A run that keeps `ygg` itself, or goes on after what guards in a realm changed (T022 keeps the rest) | Do not update `ygg`, or a realm's image or checks, while a run waits. When the run refuses to go on, it prints the command that puts the realm back as it was. Give that, answer the stop again, and put the newer version back when the run is done. For `ygg`, use the one from before. Or make a new request for the rest. |
| The pointers of the umbrellas (T015) | After the merges, one pull request in each umbrella, lowest first. |
| Moving a pin in `go.mod` (T014) | A pull request of its own in the second repository, merged before the gate is approved. The gate says so when it sees the pin. |
| Dropping a part, and a run that ends as delivered in part | Close the pull request, leave the run, and make a new request for the rest. `ygg run rm` removes the run. |
| The company's scripts (T018, T019) | Write the brief yourself. Run `ygg run push`, and open each pull request with the text of `spec.md`. |
| `--only`, for a tree that is too large for the planner | Start in the folder of one product. |
| Printing a missing `umbrella.yaml` (T007) | Write it from the example in the documents, and commit it. |
| A joint test of all the parts after the merges | Each repository's own CI checks its part. The CI of the umbrella checks the pointers. |
| A run that starts in the folder of a repository with no umbrella, such as the site alone | Start in the company's folder. The single repository comes after this change. |

## Leaves

- engine/gungnir, engine/odin, engine/jormungandr, libraries/voluspa, realms/midgard-react
- the yggdrasil umbrella (smoke, documents)

## Success criteria

Shown with scripted agents, at no cost, but for the last.

- One request changes an API, the web repository that `consumes` it, and a third repository that needs the merge. The first two are built with no wait. The third starts after the merge and reads the merged file.
- With `live`, the third does not start on the merge alone.
- A merge commit, a squash, and a rebase of several commits are each found. A change that review altered, also by white space alone, or by one more commit, stops the run.
- A run that waits holds no container. The operator's checkout stays as it was.
- After step 2, the same holds for the example above, started in the company's folder, with the site at `products/site`.
- One real change ends in merged pull requests.

## Risks

- **A run waits for days.** A run keeps its realms, skills and graph (T022). An update of `ygg` itself, or of what guards in a realm, can still end it.
- **The parts are never tested together** after the merges. The founder accepts this for the first version.
- **The site is checked against its own copy** of the API's description, by a mock. Nothing compares that copy with the API. The sessions get the merged file to update it, and the reviewers see both.
- **A change in review that nobody hears of.** When review changes the API after the shop's web repository was built on it, and no later part waits for the API, the run is over and says nothing. The CI of the web repository and the person who merges are what is left.
- **A dependency that nobody declared.** The planner and the spec's reviewer are asked for it, and can miss it.

## Decisions

By the founder:

- **Decided 2026-12-25:** a need is met by the merge, unless the plan says `live`, which the approver confirms. Inside one umbrella, a repository that `consumes` another is built on the landed commit. A plan visits a repository once. This comes right after run copy.
- **Decided 2026-12-26:** a smaller first version, in two steps.
- **Decided 2026-12-26:** no joint test of the parts by the factory after the merges in the first version.

## Open questions

- **q5: where does the real run take place, and with what cap?** Asked after the free smoke. It needs a company with:
  - an `umbrella.yaml` at its top that lists its repositories, and their realms;
  - two repositories that a realm of today can build, of which one relies on the other without `consumes`. A website must have the shape of its realm's template;
  - a remote with pull requests and a CI for each, and a real change that both need.

  Our own company has one project and no second one that fits. A company like the example fits after step 2.

## Notes

Built outside the factory, one pull request for each task, test first. The project is pre-alpha: formats change with no migration.
