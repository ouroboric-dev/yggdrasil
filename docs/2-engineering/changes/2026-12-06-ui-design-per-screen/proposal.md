---
title: The UI design is produced one screen at a time
status: accepted
date: 2026-12-06
related: [delta.md, tasks.md, ../2026-10-27-product-ui-from-design-system/proposal.md, ../2026-12-05-screen-model/proposal.md, ../2026-12-05-reviewer-screenshots/proposal.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: direction
---

# Change proposal: the UI design is produced one screen at a time

## Bottom line

The founder's rule of 2026-12-06: the UI design is produced one page at a time, as a rule from now on, and it can run
in parallel. This proposal recommends **option A**: a short **outline** session, a **recipes** session, then **one
`ui-screen` session for each screen**, run side by side. Odin joins the answers into the same `ygg.ui/v1` output that
`ui-design` gives today. Everything after it (the UI gate page, `ui.md`, `earlier_ui`, the publication, the capture
rung) stays as it is. The graph engine needs one new node kind (`fanout`) for this. **The founder accepted all
recommendations on 2026-12-06** (see Decisions).

## Why

The paid dry run of UI-T06 failed once. The `ui-design` node asks one session to write `out/ui.json` for the whole
product: every screen, flow and recipe, and one XHTML prototype for each screen and each state, in one JSON document.
The prompt with its inputs was about 61 KB (`voluspa/software/prompts/ui-design.md` itself is 7.4 KB; the rest is the
spec, the design input and the earlier designs).

- **Evidence.** `transcripts/ui-design-2.jsonl` and `ui-design-3.jsonl` of run `20261206-134753-c26cf3` (model
  `qwen/qwen3.8-27b`) each end the same way: the last step finishes with reason `length`. Step tokens: output 2,381 and
  reasoning 29,619 in session 2; output 2,158 and reasoning 29,842 in session 3. Each sums to exactly 32,000, the
  model's cap for one step. The model spent the whole step thinking about the whole product, and wrote no
  `out/ui.json`. Each failed session took about three minutes and about $0.11.
- A retry with `reasoning: low` is still running. Whatever it shows, the shape of the task is the weak point: its
  output grows with the number of screens, and so does the thinking before it. A 12-screen product is a 12-screen
  JSON file written in one go. One bad prototype fails the whole file, and the whole file is written again.
- Today the stage is one session, so it cannot run in parallel and a retry repeats all of it.

## Options

### A. Outline, recipes, then one session for each screen, joined by Odin (recommended)

```text
ui-outline ──► ui-recipes ──► ui-design (fanout over the outline's screens, parallel: N) ──► ui-gate
 ygg.ui-outline/v1  ygg.ui-recipes/v1      one ygg.ui-screen/v1 per screen; Odin joins them into ygg.ui/v1
```

- **ui-outline** (one session, small output): the title, slug and summary; for each screen its id, name, address,
  purpose, failure states (id, name, requirement) and the names of the components it uses; the flows; the shared
  `shell` (the page frame and navigation every prototype repeats, in a few lines); the names and purposes of the
  product's own components. It reads `spec`, `design_input`, `earlier_ui`, `decisions` and `rejection`, and says
  which earlier screens it keeps (`#existing-<id>`).
- **ui-recipes** (one session): the recipe of every component the outline named, from the design input's tokens, and
  the earlier recipes copied exactly. **The recipes are the one shared thing, and they are written once, before any
  screen.** A screen session may not add or change one. If it cannot do without, it answers `blocked` with the
  reason, and the run stops at that node for a person (or goes back to the outline).
- **ui-screen** (one session for each screen, at most `parallel` at a time): reads the outline whole (so it knows
  the other screens' ids and the flows, and the shell), the recipes, the design input, and from `earlier_ui` only
  the screen it changes. It writes one `ygg.ui-screen/v1`: layout, sections, base and product components, the
  prototype, and the prototype of each state the outline named. It cannot rename the screen, move its address or add
  a state: Odin copies those from the outline.
- **Join** (Odin, no agent): builds the `ygg.ui/v1` in the outline's order, runs the same `Check` and
  `uipage.Check` as today on the whole, and keeps it as the output of node `ui-design`. A screen whose part fails the
  check alone is asked again alone (the node's `attempts`).

### B. One session that writes the file in pieces

The prompt would ask the model to write `out/ui.json` in parts (screens one by one, then merge). It is the smallest
change to the graph, but it keeps one context that holds the whole product, one reasoning budget, and no
parallelism. The step cap that failed above (32,000 tokens, reasoning included) applies to each piece in the same
way. It does not meet the founder's rule ("especially because we can also parallelize it"). Not recommended.

### C. One session for each screen with no outline, recipes grown by the screens

The sessions would read the spec and each design its own screen, and Odin would merge by name. It is the most
parallel, but ids, addresses and flows collide, two screens invent the same component twice with different recipes,
and the merge cannot decide between them. Consistency is lost. Not recommended.

## Trade-offs of A

| Concern | Under A |
| --- | --- |
| Cost | More sessions. Each screen session reads the design input again (about 40,000 input tokens in the transcripts, mostly cache reads), so input tokens grow by about N times. Output and thinking for each session are small and bounded. Total cost is the open number: UI-D10 measures it. |
| Time | The wall time is the outline, the recipes and the slowest screen, not the sum of all. With a local model on one GPU, `parallel: 1` is the right setting and the result is the same. |
| Consistency | Held by the outline's `shell`, the shared recipes and the flows. What no text holds (two screens that look unlike) shows at the UI gate, which shows all screens together. A checker for it is not in this change. |
| Recipe owner | The `ui-recipes` session, once. Recipes cannot drift between screens. A screen that needs a missing one is blocked, not improvised. |
| Token budgets | Each node sets `max_tokens` and `max_turns` (they exist today, spec §7.4). Reasoning is a setting of the role in `factory.yaml`, so a cap on it needs the screen sessions to name their own role: see Q5. |
| Retries | For each screen (`attempts`), with the others kept. The outline and the recipes are asked again only when a person rejects the design. |
| `earlier_ui` | Odin reads and keeps it once, as now. The outline and the recipes see it all. A screen session sees its own earlier screen and its prototype file. The "keep names and recipes" rule moves to `ui-recipes`. |
| Gate, `ui.md` | Unchanged for the founder. The gate's `reruns:` names `ui-outline`, so a rejection redoes the design from the outline. A rejection that names screens could redo only those: Q4. |
| Capture rung | Unchanged: it reads the same screens, states and prototypes by id from the published design. |

## What the graph engine needs

Today a `foreach` repeats its body for each task of the plan, one after another; only `over: tasks` exists
(`gungnir/schema/graph.go`), and the engine in `odin/internal/engine/engine.go` runs one node at a time. There is no
node that runs sessions side by side. The smallest addition is one kind, `fanout`:

- `over: <node>.screens` (a list in the typed output of an earlier node), `parallel: N` (default 1), one agent node as
  its body, and `assemble: ygg.ui/v1`, which names the join. Only a scratch agent may be its body.
- It runs inside one node, so `Position`, the gates and `back_to` keep their meaning. Sessions run in separate
  scratch workspaces. State, the ledger and usage are written under a lock. Caps are checked before each launch, so a
  run can pass a cap by at most the sessions already running.
- Each answer is kept in the run folder. A resume runs only the screens with no kept answer.
- With `parallel: 1` it behaves like a sequential loop: this is built and proved first.

## Risks

- The join is Odin's code on the founder's key path: it MUST give the same `ui.json` for the same parts in any order
  of finishing. A test proves the same design in one piece and in parts publishes byte-identical files.
- Parallel sessions can pass a cap by up to `parallel` sessions. The default is low (see Q3).
- A model may still reason too long on one screen. The node's `max_tokens` fails that session alone and it is asked
  again alone: a smaller loss than today.
- `outline` quality is now the weak point: wrong ids or addresses reach every screen. The outline's own check (ids,
  addresses, flows, states) runs before any screen starts.

## For every frontend project

The rule belongs to the `software` graph and to any graph that has a UI design stage, not to one realm: the stage's
agent MUST NOT produce `ygg.ui/v1` in one session. A test in `voluspa` fails any graph with a node of that form.
The `ui-realm` condition is unchanged, so a run with no UI realm skips all three stages.

## What can start before the retry result, and what waits

- **Can start now** (they hold whatever the retry shows): the contracts and the join (UI-D01, UI-D03), the
  `fanout` kind with `parallel: 1` (UI-D02, UI-D04), `parallel: N` (UI-D05), the `earlier_ui` filter (UI-D06), the
  gate and `ui.md` proof (UI-D08).
- **Waits for the retry:** the prompts' final text and the budgets in the graph (UI-D07): the retry says how much
  reasoning one session needs, so the `reasoning` setting, `max_tokens` and the default `parallel`. It also says
  whether the outline and the recipes can be one session. The paid dry run of the new stages (UI-D10) follows UI-D07.
- The rule itself does not wait: even if the retry succeeds, the founder has decided the stage is per screen.

## Decisions of the founder (2026-12-06)

The founder approved every recommendation of Q1 to Q6.

| ID | Decision |
| --- | --- |
| Q1 | Option A: outline, recipes, then one `ui-screen` session for each screen, joined by Odin. |
| Q2 | Two sessions: the outline and the recipes. |
| Q3 | `parallel: 1` in the shipped graph; the operator raises it. |
| Q4 | A rejection at the UI gate redoes everything from the outline, for now. |
| Q5 | A new role, `designer`, in `factory.yaml`, for the screen sessions' reasoning cap. |
| Q6 | UI-T10 waits for UI-D10, the dry run of the per-screen stage. |

**Found in the failed dry run, and added to the scope:** the `opencode` adapter has no inactivity guard. A silent
session in run `20261206-134753-c26cf3` burned 45 minutes until the node timeout. Task UI-D11 (layer `gleipnir`) ends
a session that gives no event for a set time, as a failed attempt. It does not depend on option A, and it protects
every stage. Backlog items: [B-235](../../backlog.md#b-235-the-ui-design-one-shot-stalls-and-hits-the-output-limit) and
[B-236](../../backlog.md#b-236-the-opencode-adapter-has-no-inactivity-guard).
