---
title: Delta for a Go-only product can run the software graph
status: proposed
date: 2026-12-17
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../specs/2026-12-09-process-library.md]
style: spec
---

# Delta: v0 spec §9.5 and §9.4, process library §3.10

## §9.5 The check ladder, the acceptance run

**Added**, after the end-to-end rung's text:

> A build realm that serves a leaf with its own API MUST define the acceptance check `accept` and name an acceptance
> stack (`sandbox.acceptance`). For `helheim-go`, `accept` MUST run in the snapshot of the project, build the API
> leaf, start it with `run.sh` on `PORT` with every name of the runtime (§9.3), and call every operation of the leaf's
> `openapi.yaml` on the API's own port with no session. It MUST fail an operation whose answer the contract does not
> declare and a declared path that answers 404, one failure for each. In a run with a binding contract (§4.2), it
> MUST call only the operations Odin gives it. It MUST fail when the snapshot holds no API leaf, when the API does
> not accept a connection within 60 seconds, and when the contract declares no operation. A product with an API leaf
> and a web leaf runs the `accept` of each realm, in the order of the realms' names.

## §9.4 Pack layout

**Modified**, the `helheim-go` pack: its `checks` gain `accept`, which is no rung of `leaf.checks` (the pointer move
runs it, as it runs `midgard-react`'s and `nidavellir-go`'s), and its `sandbox` gains `acceptance`.

## Process library §3.10 (`serves`)

**Modified**, the `software` graph's `serves` becomes `[midgard-react, helheim-go, nidavellir-go]`. The spec step
may name `nidavellir-go` in the leaves file of a project whose brief is a command-line or desktop tool. The graph's
nodes and gates do not change.

## Not changed

The refusal in `CheckAcceptance`: a graph whose node asks for an acceptance check that no realm of the project has
is still refused, and so is a realm that defines one and names no stack. `midgard-react`'s and `nidavellir-go`'s
`accept`, the `change` graph, and the runtime realm. No check is removed or loosened.
