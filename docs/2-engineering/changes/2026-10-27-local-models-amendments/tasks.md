---
title: Tasks for the local models changes
status: implemented
date: 2026-10-27
related: [proposal.md, delta.md]
style: spec
---

# Local models changes: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development. Write the failing
> test first. One pull request per repo, in the order below; the founder merges.

**Goal:** an `args` value may hold quotes, the model server's tag changes with a non-default CUDA architecture,
and the gate caps requests at once and the time to read a body.

**Status:** accepted when the founder merges the pull request that adds this file.

## Tasks

- [x] **T1 `gungnir`:** `plainValue` takes whether quotes are allowed, or `args` gets its own check; `file` keeps
  today's rule. Tests in `schema/models_test.go`: `{"enable_thinking":false}` and `'x'` pass in `args`; `#`, `;`,
  a line break, edge space and an empty value are still refused; a quote in `file` is still refused. The preset
  writes the value unchanged.
- [x] **T2 `gleipnir`:** `ModelsImage(cudaArch string)`: the default (`""` or `"89"`) gives today's tag; any
  other valid value gives another tag; an invalid value is refused as `BuildModels` refuses it. `BuildModels`
  tags with the same function. Tests in `sandbox/models_test.go`, with today's tag pinned so the default never
  moves by accident.
- [x] **T2b `gleipnir`:** the gate's cap (8 in flight, 503 for one more, released when the response ends) and body
  deadline (60 seconds, 408). Tests in the gate's own tests: the ninth concurrent request gets 503 while eight are
  held at the upstream, and passes once one ends; a body sent slower than the deadline gets 408 and the upstream
  never sees it. The deadline must not cut a long streamed response.
- [x] **T3 `odin`:** `ygg models image [--cuda-arch N]`; same value, same tag as `build`. Test in
  `internal/cli/models_test.go`.
- [x] **T4 `yggdrasil`:** fold the delta, mark B-211 done and the tag and gate parts of B-215, move the pointers,
  archive this folder.

**Result:** built in [gungnir#35](https://github.com/ouroboric-dev/gungnir/pull/35) (quotes),
[gleipnir#32](https://github.com/ouroboric-dev/gleipnir/pull/32) (the tag, as `ModelsImageFor(cudaArch)` beside
`ModelsImage()`; the gate; the entrypoint's trap, set before it starts the two programs) and
[odin#CUDAARCH](https://github.com/ouroboric-dev/odin/pull/CUDAARCH) (`ygg models image --cuda-arch`). The gate also
answers 500 when it cannot set or clear the body's read deadline, and closes the connection after every refusal;
the spec's §3.5 says so. The model server still runs as root: backlog B-221. The folder stays here until v0's
`system/` exists ([changes](../README.md)).
