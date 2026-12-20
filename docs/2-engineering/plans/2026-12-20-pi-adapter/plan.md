---
title: pi adapter plan
status: draft
date: 2026-12-20
related: [tasks.md, ../../specs/2026-12-20-pi-adapter.md, ../../../1-product/design/2026-12-20-pi-adapter-design.md]
style: spec
---

# pi adapter plan

**Goal:** `agent: pi` works in any role of any graph, on a local model or an OpenRouter one, as a peer of `opencode` and
`claude-code`.

**Spec:** [2026-12-20-pi-adapter.md](../../specs/2026-12-20-pi-adapter.md). **Design:**
[2026-12-20-pi-adapter-design.md](../../../1-product/design/2026-12-20-pi-adapter-design.md). Tasks:
[tasks.md](tasks.md).

## Order

```text
PI-T01 gungnir:  pack schema pattern, schematest gains pi, inactivity text
PI-T02 odin:     doctor gives adapters the model list and the config folder
PI-T03 gleipnir: the pi package for a local model, adapters.All, the sync test    needs PI-T01 merged
PI-T04 gleipnir: OpenRouter models                                                stacked on PI-T03
PI-T05 gleipnir: read-only roles and images                                       stacked on PI-T04
PI-T06 gleipnir: the bridge extension (sandbox/assets, guarded)                   stacked on PI-T05
PI-T07 gleipnir: pi in the work image, pinned (sandbox, guarded)                  stacked on PI-T06
PI-T08 odin, yggdrasil, ouroboric: the pins, and scripts/ygg-smoke-pi.sh          needs PI-T01 to PI-T07 merged
PI-T09 research: the check against the real llama-server                          waits for the model server's owner
PI-T10 docs: user docs and "adding an adapter"                                    stacked on PI-T07 (gleipnir), then yggdrasil
```

PRs of one repo are stacked, in task order, each on the branch of the one before it, and opened with
`scripts/pr-open.sh` (a stacked PR gets no auto-merge). PI-T03 pins gungnir's `go.mod` to PI-T01's commit, so it opens
as a draft until PI-T01 merges, and is re-pinned to the merge commit then. After the leaves merge, one yggdrasil pull
request moves the `engine/*` pins together (PI-T08), then an ouroboric one moves `products/yggdrasil`. Before a PR
whose `go.mod` pins another leaf is opened, check that the leaf's main has not moved: CI builds the merge with main.

## Global constraints

- Test first. `go test ./...`, `go vet ./...`, `gofmt -l .` empty, the repo's golangci-lint config, no `//nolint`.
- No existing test is edited to make a step pass. The goldens of `opencode` and `claudecode` and Odin's doctor golden
  never change byte for byte. A failing existing test is a finding, and the step stops.
- Guarded paths stop for a person: gleipnir `sandbox/**` (PI-T06, PI-T07), gungnir `schema/**` (PI-T01). Each such pull
  request says so on its first line, with the approved design behind it. They open as drafts.
- No change to the shared session runner (`session/`), the `submit` package or the other adapters.
- The model server is in use by another session: no task calls it, loads a model or runs a GPU job. Only PI-T09 would,
  and it waits for the owner's message that the slot is free.
- Never read or print a secret. pi is pinned to an exact version and installed with `--ignore-scripts`.
- Docs: `npx --yes markdownlint-cli2@0.23.3` from inside the repo before pushing.
- No test or fixture names the operator or a real org but `ouroboric-dev`; made-up names are `example-studio`.
- Error text of the adapter has the prefix `pi:` and a space.

## Review focus

1. pi exits 0 after a failed run (a server that is down, a stalled stream, an `error` stop reason): the result must be
   a failure of the right kind, never `ok`.
2. A session that never calls `ygg_submit` when the task has an output, and one whose submit is refused and then
   fixed: `Submitted` is nil in the first and the document of the accepted call in the second.
3. A tool call in flight at the limit: the guard holds until `tool_execution_end`, then restarts from the full limit.
4. The turn cap on a turn that called a tool, and on a closing answer: the first ends the session, the second does not.
5. stdin that never closes would hang pi: every command closes it, and a test pins that the prompt is on stdin.
6. A role with `images: true` on a local model, with `privacy: strict` on a local model, and with `reasoning` on a
   local model: the first lists image input, the second is accepted, the third is refused.
7. The bridge's child dies mid-session, and the session ends before the child answers: pi still exits.
