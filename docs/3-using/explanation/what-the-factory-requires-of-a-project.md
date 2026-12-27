---
title: What the factory requires of a project
status: draft
date: 2026-12-23
style: guide
related: [../../5-research/2026-12-23-operator-journey-audit.md, ../../1-product/charter.md, ../how-to/create-a-realm.md, ../how-to/build-a-process-from-parts.md, ../how-to/change-several-repositories.md]
---

# What the factory requires of a project

This page says what a project must have before `ygg run` can work on it, and which part of the factory asks for
each thing. Read it before you start a project by hand, or before you bring in a repository that the factory did
not create.

It describes the factory as it is on 2026-12-23. It was read from the code and checked with `ygg doctor` and with
runs of scripted agents, which cost nothing; the
[operator-journey audit](../../5-research/2026-12-23-operator-journey-audit.md) (sections 3.4 and 7) holds the
evidence.

## The short answer

Three parts of the factory ask things of a project, and they ask different things:

| Part | It requires | Can you change it? |
| --- | --- | --- |
| The engine | a tree of git repositories that it can walk, and a realm for each leaf | no: these are the rules of `ygg` |
| The graph you run | the folders it publishes documents to | yes: run another graph, or write your own |
| The realm of each leaf | that the leaf passes the realm's checks | yes: pin another realm, or write your own |

Nothing else is required. The factory reads no company charter, no brand and no standards folder unless a graph you
run asks for them.

## What the engine requires

1. **An `umbrella.yaml` at the top of the project**, with `owner` and `visibility`. One umbrella of the tree sets
   `root: true`: the project's own, or one above it that lists the project.
2. **Each leaf is a git submodule of the project.** A leaf is a repository that agents change. It is listed under
   `children` in `umbrella.yaml`, at the path of the submodule. The project itself cannot be a leaf, and a plain
   folder cannot be one:

   ```text
   ERROR tree: the umbrella <project> lists src as a child, but has no submodule there
   ```

3. **Each leaf names a realm**: `realm` and `realm_version` in its entry. The realm must be in the `realms.dir` of
   your `factory.yaml`.
4. **Each leaf has a branch `main` with nothing uncommitted.** A run branches from `main` and lands on it.
5. **The project is a clone of its own.** The sandbox needs each leaf's git folder inside the project's
   `.git/modules`. A project that is itself a submodule of a company repository does not have that. `ygg doctor`
   accepts such a tree, and the run fails late, at the first task, after the planning sessions have run:

   ```text
   node <task>-implement: the sandbox didn't start: git dir "<company>/.git/modules/..." is not inside <project>/.git/modules
   ```

   To run on such a project, clone the project's repository by itself and add `root: true` to its `umbrella.yaml`
   in that clone.

A minimal `umbrella.yaml` for a project with one leaf:

```yaml
root: true
owner: example-studio
visibility: private
children:
  tools/hello: {kind: leaf, owner: example-studio, visibility: private, realm: nidavellir-go, realm_version: 0.1.0}
```

A project may have several leaves, and one request can change more than one of them with the graph `voluspa/change`.
`consumes` in a leaf's entry says that it is built on another leaf. A leaf that needs another one without `consumes` waits
until you have merged the other. The request needs a sandbox, git 2.38 or later, and each repository checked out:
see [Change several repositories with one request](../how-to/change-several-repositories.md).

Check a project at any time. The line `tree` says whether the engine accepts it:

```zsh
ygg doctor --project <project> --config <factory.yaml>
```

The engine also writes into the project: a folder `.factory/` for the records of its runs, which it adds to
`.gitignore`, and the pins of the graph and the libraries in `umbrella.yaml`.

## What a graph adds

A graph publishes the documents its steps write, at fixed paths under the project's `docs/` folder:

| Document | Path |
| --- | --- |
| a design doc | `docs/1-product/design/` |
| a spec, a plan, a review | `docs/2-engineering/specs/`, `plans/`, `reviews/` |
| a change (proposal, delta, tasks) | `docs/2-engineering/changes/<date>-<name>/` |

The graph `voluspa/software` also keeps `docs/leaves.yaml`, `docs/contract/openapi.yaml` and `docs/scenarios/`.
The change graphs (`voluspa/change`, `voluspa/change-small`) read your project as it is and ask for no document
beforehand.

## What a realm adds

A realm holds the image an agent works in and the checks that decide when a task is done. The checks are strict
on purpose. For example, the realm `nidavellir-go` requires that:

- the leaf is one Go module at its top;
- every change to Go code comes with a test that fails on `main`;
- every dependency is a tagged release;
- every document under `docs/` has front matter and a lower-case file name;
- a task does not change the CI workflows, the lint configs or the licence.

A repository with its own history rarely passes another team's checks on the first day. That is the realm doing its
job. The answer is a realm of your own for that repository, not a looser first-party realm: see
[How to create a realm](../how-to/create-a-realm.md).

## Give the factory your context

Your charter, your brand, your design system and your rules make the result yours. The factory does not look for
them in fixed places. Hand them to a run as a folder of files, which the agent sessions of the first-party steps
read:

```zsh
ygg run --graph <graph> --project <project> --brief <brief.md> --resources <folder>
```

The files may come from anywhere: the project's own `docs/`, a company repository above it, or a folder that no
repository links to.

## Bring in a repository the factory did not create

Today this takes a wrap and a realm. Your repository itself does not change shape.

1. Create a new, empty repository: the project.
2. Add your existing repository to it as a submodule. Its default branch must be `main`.
3. Write the project's `umbrella.yaml`, as in the example above, with your repository as the one leaf.
4. Choose the realm for the leaf. If no first-party realm fits your repository, write one for it (see below).
5. Commit, and run `ygg doctor --project <project> --config <factory.yaml>` until `tree` and `realms` say OK.
6. Build the realm's image: `ygg sandbox build --realm <name> --config <factory.yaml>`.
7. Run a change graph with a small brief first.

### A realm that wraps the checks you already have

A realm of your own can be small. This one was run on 2026-12-23 with the graph `voluspa/change`: its checks call the
repository's own `make test`, and its image is one `FROM` line with Go, `make` and `git` in it.

```yaml
name: wrap-make
version: 0.1.0
checks:
  unit: [make, test]
  accept: [make, -C, tools/hello, test]
leaf:
  description: A repo whose checks are its own make targets
  first_commit: [README.md]
  template: templates/tool
  implementer: prompts/implementer.md
  checks: [unit]
sandbox:
  build: image
  acceptance:
    build: image
```

- The change graph needs the check `accept` and the `sandbox.acceptance` section. `accept` runs at the top of the
  project, so it names the leaf's path.
- A check passes when its command exits with 0.

> **Caution:** a check that lives in the repository is a check the agent can edit. In the same test, an agent
> replaced the Makefile's `test` target with an `echo`, added a test that always fails, and the task landed. Bake
> the checks into the realm's image, owned by root, as the first-party realms do, or guard the files in the leaf's
> `guardrails.yaml` so that a change to them stops for a person.

## What is decided and not built yet

On 2026-12-23 the founder decided that the umbrella is a recommended shape and not a requirement: what the factory
needs is a project's context and its standards (audit, section 5, decision 3). The engine does not work that way
yet: points 2 and 5 above still stand. Until a design changes them, this page is the truth.
