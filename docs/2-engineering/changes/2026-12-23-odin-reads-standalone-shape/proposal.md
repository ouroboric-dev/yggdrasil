---
title: "Odin reads the standalone shape of a realm's leaf proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

A realm's pack can now describe a second shape of its leaf: a standalone leaf, one that consumes no other leaf (B-572, the `leaf.standalone` block). Odin still reads only the first shape, the leaf with an API. So a realm cannot ship its standalone shape yet. This is the second step of B-566, the web-only product: the web realm needs Odin to read the second shape before it can use it. The fix follows the web-only product proposal (2026-12-23), section "Odin and the runtime realm".

## What changes

- Odin treats a leaf as standalone when its realm's pack has a `leaf.standalone` block and the leaf consumes no leaf. Only the leaves file or `umbrella.yaml` says what a leaf consumes; nothing else decides the shape.
- For a standalone leaf, Odin reads the template, first commit, needs, settings, make commands, checks and check ladder from the standalone block. Today it always reads them from the leaf with an API.
- `odin init` creates a standalone leaf from the standalone template, and asks for the needs of the standalone shape.
- The starter files Odin writes for a standalone leaf use the standalone shape's needs, settings and make commands.
- The checks and captures of a task on a standalone leaf use the standalone check ladder and the standalone check commands.
- The sandbox of a standalone leaf starts the services of the standalone shape's needs.
- A needs check of a project counts each shape it holds. One project may hold a standalone leaf and a leaf with an API from the same realm, and both shapes' needs count.
- The realm rules input gives, for each leaf, the rules of its shape: the `AGENTS.md` of the template that shape uses.
- A session that runs before the leaves file exists is given the rules of both shapes of a realm that has the block, each under its own heading. The heading of the standalone rules says they are for a leaf that consumes no leaf.
- Odin's `go.mod` takes `gungnir` at its main, which has the pack's standalone view. No other module dependency is added.

## What does not change

- A realm whose pack has no `leaf.standalone` block behaves exactly as today, in `init`, the starter files, checks, captures, sandboxes, needs checks and the realm rules input.
- A leaf that consumes a leaf is read from the shape with an API, as today, even when its realm has the block.
- A change to what an existing leaf consumes stays refused by `init`, with the same message as today.
- Every existing test of `odin` passes unchanged.
- The realm rules input of a realm without the block keeps its current text: one heading per realm with its name and version, and its rules file whole.
- The rules of a runtime realm are still given as today, with no rules file read.
- A rules file that is too long, that changed since an earlier session of the run read it, or a realm that cannot be loaded still fails the node before its session starts.
- No path that `odin`'s `guardrails.yaml` guards changes: `internal/engine/gates.go`, `internal/engine/land.go`, `internal/{gate,ledger,lock,shrink,testguard}`, `internal/guardrail`, `internal/{merge,pointer}`, `internal/leaf` and `.github/workflows`.
- No other leaf, library, realm or the umbrella is edited.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- A new test realm in `odin`'s tests has a `leaf.standalone` block, and the new tests that use it failed before the change because Odin read the shape with an API.
- `odin init` on a leaves file with a leaf of that realm that consumes no leaf creates the leaf from the standalone template and asks for the standalone needs.
- `odin init` on a leaves file with a leaf of that realm that consumes a leaf creates the leaf from the template with an API, as before.
- The starter files written for a standalone leaf name the standalone needs, settings and make commands.
- A task on a standalone leaf runs the standalone check ladder with the standalone check commands.
- The sandbox of a standalone leaf starts only the services of the standalone needs.
- A needs check of a project with a standalone leaf and a leaf with an API from the same realm counts the needs of both shapes.
- The realm rules input of a session after the leaves file exists gives each leaf the `AGENTS.md` of its shape's template.
- The realm rules input of a session before the leaves file exists gives both shapes of a realm with the block, each under its own heading, and the standalone heading says it is for a leaf that consumes no leaf.
- `odin`'s `go.mod` requires `gungnir` at its main and adds no other module.
- Every test of `odin` that existed before the change passes without edits.

## Risks

- The `gungnir` version that `odin`'s `go.mod` pins now (20261223101921-18d844deef89) may not have the pack's standalone view. The repository builds with `go.work`, which uses the local `engine/gungnir`, so a build outside the workspace could fail until `go.mod` moves.
- A place that reads the pack directly instead of through the leaf's shape would still read the shape with an API. Odin reads the pack in many places (`init`, starter, services, run preparation, the sandbox command, deps, the plan, version and clean-up), so a missed one is likely.
- The guarded files `internal/engine/gates.go` and `internal/engine/land.go` use a loop's checks. If they had to read the shape themselves, the change would stop for a person. The current reading is that they take the checks already chosen, so they should not need to change.
- The run keeps a fingerprint of each realm's rules file. A realm with two shapes has two rules files, so a change to the standalone rules file must also be caught, or a session could read rules that changed during a run.
- With both shapes given, the realm rules input of a session before the leaves file grows. A realm's two rules files together may go over the limit a session is given, which fails the node.
- Tests that pin the exact text of the realm rules input could break if the text of a realm without the block moves by even one line.
- `odin`'s docs (for example DESIGN.md or the docs of the realm rules input) may describe one shape only and could fall out of date.

## Decisions

- **Decided 2026-12-23:** A leaf is standalone when its realm's pack has `leaf.standalone` and the leaf consumes no leaf; only the leaves file or `umbrella.yaml` says what a leaf consumes.
  The request decides it with the founder, as the web-only product proposal says: Odin reads the shape that the leaf's `consumes` selects.
- **Decided 2026-12-23:** A session that runs before the leaves file exists gets the rules of both shapes, each under its own heading, and the standalone heading says it is for a leaf that consumes no leaf.
  The request decides it with the founder: such a session cannot yet know which shape a leaf will take.
- **Decided 2026-12-23:** `odin` takes `gungnir` at its main and adds no other module dependency.
  The request names this as the only dependency change; gungnir's main has the pack's standalone view.
- **Decided 2026-12-23:** A change to what an existing leaf consumes stays refused.
  The request keeps today's behaviour, so a leaf cannot change shape after it exists.

## Open questions

- **q1:** Odin's realm rules input today switches from 'the realms of the folder' to 'the realms of the leaves' once a spec exists among the session's inputs. The request says 'before the leaves file exists'. Should 'before' mean the same thing as today (no spec among the session's inputs), or something else?
  (Who can answer: The founder or the owner of `odin`.)
- **q2:** When a realm with the block has a standalone template with no `AGENTS.md`, should the session before the leaves file get a standalone heading that says the template has no rules file, as is done today for a template with no rules file?
  (Who can answer: The owner of `odin`.)
- **q3:** Should the length limit on a realm's rules apply to each shape's rules file alone, or to both together when a session is given both?
  (Who can answer: The owner of `odin`.)
- **q4:** Should `odin`'s docs that describe the realm rules input and the pack (DESIGN.md, docs/) be updated in this change to name the two shapes?
  (Who can answer: The owner of `odin`.)

## Notes

- The backlog item links the web-only product proposal as `changes/2026-12-23-web-only-product/proposal.md`; in the copy it is at `docs/2-engineering/changes/2026-12-23-web-only-product/proposal.md`.
- The pack's standalone view in `engine/gungnir` takes the block's template, needs, settings and check commands, and its make commands and check ladder where the block names them; otherwise the leaf's own stand.
- `odin`'s `go.sum` lists gungnir at 18d844deef89 and 1cf5a554b3d8; the gungnir leaf in the project is at 27a569af. I did not check which of these has the standalone view; the copy is not a repository.
- The `niflheim-local` product start, also named in the web-only product proposal under the same heading, is not part of this request and is left out.
