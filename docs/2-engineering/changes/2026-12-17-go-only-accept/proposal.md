---
title: A Go-only product can run the software graph
status: proposed
date: 2026-12-17
related: [delta.md, tasks.md, ../../backlog.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../specs/2026-12-09-process-library.md]
style: direction
---

# Change proposal: a Go-only product can run the software graph

| | |
| --- | --- |
| **Author** | the building agent (Claude Code), with the founder, who chose option 1 of B-478 on 2026-12-17 |
| **Part of** | backlog B-478 (the entry is on the branch `backlog-b477`, not yet on `main`) |
| **Process** | tier 2: one realm gains a check, one graph serves one more realm, one spec paragraph each |
| **Changes** | `helheim-go` (a check, a stack target, tests); `voluspa` (the `software` graph's `serves`, the spec prompt's realm list); `odin` (a test and the proof, no code expected); `yggdrasil` (this spec) |

## Bottom line

A brief for a Go-only product stalls at the spec. The `software` graph's `move` node runs the acceptance check
`accept`, and Odin refuses a graph whose node asks for an acceptance check that no realm of the project's leaves
defines (`run.CheckAcceptance`). Of the realms the graph serves, only `midgard-react` defines `accept`, so a project
with no web leaf is refused. The graph also serves only `helheim-go` and `midgard-react`, so a Go-only command-line
brief, which would be a `nidavellir-go` leaf, is refused before it starts.

This change closes both gaps, and loosens no check:

1. **`helheim-go` gains an `accept` check**, `accept-api.sh`, and an acceptance stack to run it on. In the snapshot of
   the project, it builds the API, starts it with the runtime's names (Postgres, the S3 store) and calls every
   operation of its contract on the API's own port. It fails one operation that gets an answer the contract does not
   declare, or the answer of a path with no route.
2. **The `software` graph serves `nidavellir-go`.** That realm already has `accept` (`accept-go.sh`) and an
   acceptance stack, so a Go-only tool project then has an acceptance check for every leaf.
3. **The spec prompt names the three realms**, so a spec planner may use them.

`niflheim-local` is left alone. It is the runtime realm: it holds services and the product start, no leaf, so no
acceptance check has anything to run on. `midgard-react` is left alone: it is the pattern.

## Why

- **Proved** (eight planning attempts, 2026-12-17, B-478): the first loop experiment's frozen task (`slotbook`) needed
  an extra one-page web leaf, only to get a project past the refusal. A Go-only CLI brief stalled at the spec.
- **Option 2 of B-478 was rejected.** Letting the graph accept a project whose leaves have no `accept` makes the
  pointer move check less than it does today, which is what the refusal's message says it exists to prevent. The
  refusal stays; the realm gets the check.
- **The check has a precedent in each direction.** `midgard-react`'s `accept-e2e.sh` already builds the API, starts
  it against Postgres and calls every operation of its contract, but through the web server's port and only when it
  has a web leaf to start. `nidavellir-go`'s `accept-go.sh` shows the shape for a realm that checks leaves from the
  root of a snapshot.

## How a project with both realms behaves

A pointer move runs the check of each realm that defines `accept`, by realm name (`AcceptanceRealms`). A product
with an API and a web leaf will now run `helheim-go`'s `accept` first and `midgard-react`'s second. The first calls
the contract on the API's own port, the second calls it again through the web server's port and runs the browser
specs. The repeat is cheap (a build, a start, one request for each operation) and fails earlier, with a message that
names the API and not the seam. This proposal accepts the repeat rather than make the script guess whether a web leaf
exists: a script that skipped itself on a guess would be a check that can pass having checked nothing.

## What the check does

- It reads the API leaf's folder as the project's snapshot lists it, builds it, starts it with `run.sh` (the leaf run
  contract, §9.4) on a free `PORT`, with `DATABASE_URL`, `S3_ENDPOINT` and `S3_BUCKET` from the sandbox's services.
- It calls each operation of the leaf's `openapi.yaml` and fails one whose answer is not a declared status, and one
  that answers 404 for a path it declares. In a run with a binding contract (§4.2), Odin's `YGG_OPERATIONS` limits it
  to the done tasks' operations and the moving task's, as it does for the web realm's probe.
- It fails closed: no leaf with an `openapi.yaml`, an API that does not accept a connection in 60 seconds, or a
  contract that declares no operation is a failure with a message, never a pass that checked nothing.
- It writes the typed result every other check writes (`lib/result.sh`): one failure for each operation that fails,
  and the kind `service` when a service does not answer.

## How it is checked

- **A test in `helheim-go`** that fails first: the pack defines `accept`, names an acceptance stack, and `accept-api.sh`
  fails on a leaf whose API drops an operation of its contract and passes on the template.
- **A test in `voluspa`**: `software`'s `serves` holds all three realms, and the spec prompt names them.
- **A test in `odin`** that fails first, at the pins: a Go-only API project and a Go-only tool project both pass
  `CheckAcceptance` with the realms at their pinned commits, and a project of `niflheim-local` alone is still refused.
- **The proof**: a content smoke (`scripts/ygg-smoke-content.sh --graph software`) on a Go-only fixture project that
  reaches the `plan` node with no web leaf.

## Left to the founder

1. **Does the `software` graph suit a leaf with no screens?** The graph has `design_input: true`, and the design
   step comes first. A Go-only tool has nothing to design. The proposal assumes the graph skips the design and the
   screens when the project has no web leaf; if it cannot, the builder stops and asks (§1 of the invariants), because
   the fix is a graph change, not a realm one.
2. **Whether the repeat of the contract probe in a two-leaf product is acceptable** (see above). The alternative is a
   `helheim-go` accept that skips itself when a web leaf is in the snapshot; the proposal does not take it.

## Left to the builder

The probe's language (shell with `curl`, or a small Go program built in the acceptance image), the exact service
names for the API's environment, and the fixture's contents. Fixtures use "Example Studio".
