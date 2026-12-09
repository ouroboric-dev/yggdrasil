---
title: Graph editor plan, slice 1 (see)
status: implemented
date: 2026-12-08
related: [tasks.md, ../../specs/2026-12-08-graph-editor.md, ../../../1-product/design/2026-12-08-graph-editor-design.md]
style: spec
---

# Graph editor plan, slice 1 (see)

**Goal:** `ygg graph` serves a page that draws a graph pack as a map, shows its `graph.yaml` beside the map, and
says whether a run accepts it. Nothing is edited yet.

**Spec:** [2026-12-08-graph-editor.md](../../specs/2026-12-08-graph-editor.md). **Design:**
[2026-12-08-graph-editor-design.md](../../../1-product/design/2026-12-08-graph-editor-design.md).

This is the first of three plans, one for each slice of the design (§9). The plans of slice 2 (change) and
slice 3 (rearrange) are written after GE-T02, the spike that decides how the file is written back, and after
this slice is in use.

## Order

```text
GE-T01 yggdrasil: the name screening                              (no dependency)
GE-T02 yggdrasil: the write-back spike                            (no dependency; before the plan of slice 2)
GE-T03 gungnir: the view and store documents                      (no dependency)
GE-T05 odin: the pre-run checks a run and the server share        (no dependency)
GE-T06 ouroboric: tokens-copy.sh                                  (no dependency)
GE-T03 ─────────► GE-T03b gleipnir: the session tool knows the two new contracts
GE-T03, GE-T03b ► GE-T04 odin: the model
GE-T06 ─────────► GE-T07 odin: tokens, fonts and the mark
GE-T04, GE-T05 ─► GE-T08 odin: the store and the view
GE-T07, GE-T08 ─► GE-T09 odin: the server
GE-T04 ─────────► GE-T10 odin: the layout
GE-T07, GE-T09, GE-T10 ─► GE-T11 odin: the page's frame
GE-T11 ─────────► GE-T12 odin: the map and the pick
GE-T09 ─────────► GE-T13 odin: ygg graph and its docs
GE-T12, GE-T13 ─► GE-T14 founder: the check by hand, and pointers
GE-T14 ─────────► GE-T15 gungnir: the words of the contract
GE-T15 ─────────► GE-T16 odin: the store carries the words, and the server serves a prompt
GE-T16 ─────────► GE-T17 odin: the fields explain themselves
GE-T17 ─────────► GE-T18 odin: the realm preview says what it does
GE-T18 ─────────► GE-T19 odin: the legend
GE-T19 ─────────► GE-T20 odin: two levels
GE-T20 ─────────► GE-T21 founder: the second check by hand
GE-T21 ─────────► GE-T22 odin: Fit stays on
GE-T22 ─────────► GE-T23 odin: stages
GE-T23 ─────────► GE-T24 founder: the third check by hand
GE-T24 ─────────► GE-T25 odin: the map's controls
GE-T25 ─────────► GE-T26 odin: the wheel and the drag
GE-T26 ─────────► GE-T27 founder: the fourth check by hand
```

GE-T15 to GE-T21 were added after the check of GE-T14: they answer what the founder found and asked for (spec
§11). GE-T22 to GE-T24 were added after the second check, GE-T21, for the same reason. GE-T25 to GE-T27 were added during the third check,
GE-T24, for the same reason. The founder made that check on the page of the watch slice, so GE-T25 and GE-T26
start from the top of the watch slice's stack (`gw-final-fixes`, odin#129), not from `origin/main`, and their
pull requests stack on it.

GE-T04 bumps `gungnir` and `gleipnir` in Odin as its first step. GE-T03b was added during execution: Odin's
guard holds the session tool's table of contracts to Gungnir's, so the two pins move together. Odin's tasks each go in their own pull request, in the order
above.

## Global constraints

- Every task starts from its leaf's `origin/main`, on a branch, test first, and ends with a pull request opened
  by `scripts/pr-open.sh`. No agent merges.
- No new Go dependency, no package manager and no build step for the page (spec §2).
- `internal/graphmap` imports nothing of Odin (spec §2).
- The page's stylesheet names no colour and no font family of its own (spec §3.7), and the page asks no other
  host for anything (spec §3.5).
- The tool holds no rule of the contract: a refusal is the text of the check that made it (spec §3.4).
- The name Hlidskjalf is used in no package, repo or page before GE-T01 clears it. Packages have plain names
  (`graphmap`, `graphserve`).
- Docs, plans and fixtures name no operator.
- `ygg run`, `ygg doctor` and their tests behave as before: GE-T05 moves checks and changes none.

## Risks

| Risk | What happens | Answer |
| --- | --- | --- |
| Taking the checks out of `Prepare` changes the order or the words of a refusal | A run refuses with another message, and tests of `internal/run` fail | GE-T05 moves functions and changes no text; `Prepare` calls them where it called the old ones; the existing tests are the guard |
| The page's script grows past what plain script carries well | Slow work in slices 2 and 3 | The seam (spec §3.5): a later client replaces the page and keeps the server. `layout.js` stays free of the browser |
| A layout test passes and the map is still hard to read | A map nobody uses | GE-T14: the founder reads `voluspa/software` on it in both modes before the slice is called done |
| Node is not installed where the tests run | The layout tests skip | As `uireview` today. GE-T10 says in its pull request where they ran |
| The name fails its screening | A rename | No code carries the name before GE-T01 |

## Review focus

1. A `graph.yaml` the contract refuses (broken YAML, an unknown key): the page opens, shows the file and the
   refusal, and draws no map.
2. Text from a pack that looks like markup (a `run` command or a prompt path holding `<script>`): shown as text.
3. A `graphs.dir` with one broken pack beside good ones: the store lists the good ones and names the broken one
   with its error.
4. A pack that changes or disappears while the page is open: the next load shows the new file, or a plain
   message.
5. A graph far larger than `software` (200 nodes, a fanout and a loop in a body): every box is placed, none
   overlap, and the map scrolls.
