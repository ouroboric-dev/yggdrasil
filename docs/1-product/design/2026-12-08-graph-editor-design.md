---
title: Graph editor design doc
status: accepted
date: 2026-12-08
related: [../charter.md, ../roadmap.md, 2026-10-11-yggdrasil-v0-design.md, ../../2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md, https://github.com/ouroboric-dev/ouroboric/blob/main/docs/7-branding/identity/README.md]
style: direction
---

# Graph editor design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Opus 5.5), from a brainstorming session held 2026-12-07 and 2026-12-08. Accepted by the founder 2026-12-08 |
| **Within** | the v0 design. A side project in parallel with the roadmap's order: the tool changes no contract, it reads and writes the graph packs that Gungnir already defines. It replaces the terminal UI the roadmap named (§12) |
| **Engineering specs** | one spec, then a plan in three slices (§9) |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

Each choice below is marked. **Decided** is the founder's, said in the session. **Proposed** is the author's
call, with its reason; the founder accepted them with this document on 2026-12-08.

> **Changed by [model endpoints](2026-12-29-model-endpoints-design.md) (2026-12-29), from the switch to endpoints
> on.** A graph may name an agent and a model for a step. In §4 and §5, the roles of `factory.yaml` are the only
> place for them.

## 1. Summary

An operator can see a graph and change it in a browser page. `ygg graph` serves the page on this machine. The
page draws a graph pack as a map, left to right: the stages, the approval points, the loop with its checks and
reviewers, and the ways back. The operator picks a part of the map and changes it there: add or remove a
reviewer, change the attempts of a loop, add a stage, move a gate. A side panel shows the real `graph.yaml` and
what the changes do to it.

The tool writes the same files Odin reads today. Gungnir's own parser judges every change. Nothing in the engine
changes.

## 2. Why

- **A graph is hard to read as a file.** `voluspa/software/graph.yaml` is about 230 lines. Its shape is in the
  order of the nodes and in seven kinds of reference between them (`back_to`, `reruns`, `reviews`, `from`,
  `deviation_from`, `over`, `input`). Nobody sees the loop or the ways back without reading all of it.
- **Operators will make their own graphs.** The founder expects most use to be new variants: a graph for the
  mobile realm, other design patterns, a graph with one more QA reviewer. Today that is a copy of a folder and
  hand edits, checked only when a run starts.
- **Mixing and matching should be cheap.** Adding or removing a reviewer is one small decision. It should not
  need the schema open in another window.
- **The founder looked at OpenRig** (2026-12-07) for this. Its graph is a team chart, not a control-flow graph,
  and it has no bounded loop, so it does not fit Odin or Jormungandr. What it does well is one clear picture. This
  design takes that idea and nothing else.

## 3. Goals, non-goals and anti-goals

### 3.1 Goals

1. An operator sees a whole graph as one map and can tell, without the file, what runs, in what order, where a
   person decides, what a loop checks, and where work can go back.
2. An operator changes a graph on the map. Every node kind can be added, removed, moved and edited, and so can
   the reviewers of a loop.
3. An operator makes a new graph from one that exists, under a new name, in their own graphs folder.
4. An operator changes a local graph in place, with nothing pushed anywhere.
5. The page follows the Ouroboric design system: its palette, its type and both modes.
6. The page and the Go code behind it are apart, joined only by a small documented interface, so the page can
   later become an app of its own (§7.2).

### 3.2 Non-goals

- **Defining roles.** Roles come from `factory.yaml`. The tool reads them and never writes that file.
- **Writing prompts.** A prompt is a file that exists before the tool opens. The tool picks among them.
- **Editing a realm.** Checks, stacks and templates belong to realms. The tool shows a loop's checks and does not
  change them.
- **A run's live state on the map.** The map is built so it can take that later (§8). It is not in this work.
- **Typing in the file panel.** The panel shows the file; an editor changes it by hand (Proposed, §5.3).
- **Anything remote.** No push, no pull request, no account.

### 3.3 Anti-goals

The work has failed, even if it runs, when any of these is true:

- The tool accepts a graph that `ygg run` refuses, or refuses one that `ygg run` accepts. It must hold no rule
  of its own.
- A save changes lines the operator did not touch: a lost comment, a moved key, a changed quote.
- The picture hides something the file says, so that a graph looks safer or simpler than it is.
- The page asks any other host for anything.

## 4. Context and constraints

- **Where a graph lives.** A graph pack is a folder with a `pack.yaml`, a `graph.yaml` and the `prompts/` the
  graph names. Packs sit in the folder that `graphs.dir` of `factory.yaml` names. Voluspa ships `software`.
- **Three files make a run's shape.** The graph pack holds the stages, gates, loops and reviewers. `factory.yaml`
  holds the roles (which agent and model). A leaf's realm holds the checks and the implementer's prompt. The tool
  writes the first, and reads the other two to label the map.
- **A graph is an ordered list with nesting.** Nodes run in order. A `foreach` or `fanout` node holds a body. A
  loop holds reviewers. The arrows come from the order and the references. So the map needs no general layout
  engine, and editing is add, remove, move and set a field, never drawing an arrow by hand.
- **Pins.** A project pins a graph's name and version in `umbrella.yaml`. A later run of another version is
  refused. `run.json` keeps a hash of the pack, and a resume refuses a pack that changed. So a change in place
  with the version kept reaches every project that pins the graph on its next run, and stops the resume of any
  run now in flight on it. A project that pins a graph refuses any other graph name (`checkGraphPin`), so a new
  variant serves a project that has no pin yet; an existing project gets a change only through a change in place.
- **Git.** A pack inside a git work tree is read as its last commit: a run refuses a tracked file that differs
  from it, and a folder with no committed file (`odin/internal/realm/committed.go`). A pack in a plain folder is
  read as it is.
- **Name and version are written twice**, in `pack.yaml` and in `graph.yaml`. Pins read `pack.yaml`'s.
- **The rules exist**, in two places. The contract is in Gungnir: `schema.ParseGraph` and `schema.LoadPack`.
  What a run needs on this machine is in Odin's `internal/run` (`Prepare`): each role defined, each prompt and
  skill present, the pack committed. Those are mixed there with checks that need a project. Each stops at its
  first refusal.
- **A page server exists.** `ygg review` serves a page on `127.0.0.1` behind a key in the address, with a
  bounded save and a content security policy (`odin/internal/gate/uireview`). This tool follows that pattern.
- **The design system** is `docs/7-branding/identity/` of the `ouroboric` repo: `tokens.css`, `tokens.json` and
  the rules in its `README.md`. No font file of the system is committed in any repo yet.
- **Odin's rule:** interfaces live in Gungnir, never in Odin.

## 5. The tool, as the operator meets it

### 5.1 Starting it

```text
ygg graph [--config factory.yaml] [--port N] [<name|dir>]
```

It prints an address that holds a key, as `ygg review` does, and serves until it is interrupted. With a name
or a folder it opens that pack. With none it lists the packs of `graphs.dir` to pick from. It serves on
`127.0.0.1` only.

### 5.2 The map

**Decided 2026-12-08:** the screen is the left-to-right map. A toggle opens the file beside it and closes it.

```text
file closed                            file open
┌─────────────────────────────────┐    ┌──────────────────────┬──────────┐
│ software 0.1.0   [File] [Save…] │    │ software 0.1.0  …    │ graph    │
│                                 │    │                      │ .yaml    │
│  map, full width                │    │  the same map,       │ with the │
│                                 │    │  narrower            │ changes  │
│ fields of what is picked        │    │ fields of the pick   │ marked   │
│ ✓ or ✗ the verdict              │    │ ✓ or ✗ the verdict   │          │
└─────────────────────────────────┘    └──────────────────────┴──────────┘
```

The map draws, in the order Odin runs them:

- **An agent's stage** as a box with its id and its role. A scratch reviewer (`reviews`) hangs under the stage
  it reviews.
- **An approval point** as an orange diamond. The identity guide gives orange that one meaning: a person decides
  here.
- **A step Odin does itself** (`exec`, `publish`, `tasks`, `init`, `merge`, `pointer`, `grade`) as a quieter box.
- **A `foreach` or `fanout`** as a dashed frame around its body, with what it repeats over.
- **A loop** as a frame that holds the implementer, then the checks, then the reviewers, with an arrow from the
  reviewers back to the implementer marked with the attempts.
- **A way back** (`back_to`, `reruns`) as a dashed arrow to the node it names. A gate that names no `reruns`
  gets the one `ParseGraph` gives it, and the map draws that one too, marked as implied.

The checks of a loop come from the leaf's realm. The map says so. When the operator picks a realm to preview
with, from `realms.dir`, the map shows that realm's check names. They cannot be changed here (Proposed).

A map wider than the window scrolls and zooms, and a button fits it to the window.

### 5.3 Changing a graph

The operator picks a node or a reviewer. Its fields open under the map: every field the schema gives that kind,
and no other.

- **A role** is picked from the roles of `factory.yaml`, each shown with its agent and model.
- **A prompt** is picked from the prompt files of the packs in `graphs.dir`. One from another pack is copied
  into this pack when the graph is saved, because a graph can only name a prompt inside its own pack (Proposed:
  copying a file is reuse, not writing a prompt).
- **A node id that other nodes name** (`back_to`, `reruns`, `reviews`, `from`, `deviation_from`, `over`,
  `input`) is picked from the nodes that may be named there.
- **Add** puts a new node of a chosen kind after the picked one, or a new reviewer in the picked loop.
  **Remove** takes one out. **Move** changes its place in the order.
- **A body takes fewer kinds, with other fields** (a `foreach` body's node names `realm: leaf` and no `repo`).
  The page offers in each place only what the schema allows there. It does not move a node across the edge of a
  body: the operator removes it and adds it on the other side (Proposed).

After each change the verdict line says whether the graph is accepted. A refusal is shown in the words of the
check that made it; the checks stop at the first, so the line shows one at a time. The change stays on screen
so the operator can go on and fix it.

**Proposed:** the map says so, in plain words beside the verdict, when the graph has fewer approval points or
fewer reviewers than the graph it was opened from. Removing them is the operator's right; the page must not make
it quiet.

**Proposed:** the file panel is read-only. It shows the file as it would be saved, marks the changed lines, and
scrolls to the lines of what is picked. An operator who wants to type opens the file in an editor; the page says
when the file changed on disk and offers to load it again.

**Proposed:** the page has undo and redo for the changes since the pack was opened.

### 5.4 Saving

**Decided 2026-12-08:** the tool serves two uses. Most often, a new graph from one that exists. Also, a change
to a local graph in place.

- **Save as a new graph** asks for a name and writes a new pack folder in `graphs.dir`: the `pack.yaml` and
  `graph.yaml` with the new name, version `0.1.0`, and the prompts. It refuses a name that is taken. A project
  with no graph pin uses it with `ygg run --graph <name>`; the page says that a project that already pins a
  graph cannot change to it.
- **Save here** writes the open pack in place and keeps its version. Before it writes, the page says that every
  project that pins this graph runs the changed graph from its next run, and that a run now in flight on it
  cannot resume (Proposed: the version is a field the operator can change; the tool does not bump it).
- A change to the name or the version is written to both `pack.yaml` and `graph.yaml`.
- Save is off while the contract refuses the graph (Proposed: the tool never writes a graph Gungnir refuses).
- A write is all or nothing: a failed save leaves the files as they were.

**Decided 2026-12-08:** the tool never touches git. When the saved pack is inside a git work tree, a run refuses
it until it is committed (§4). So after a save there the page says that the pack is not committed yet, and shows
the command that commits that pack's files and no other. In a plain folder it says nothing: the pack is ready.
Nothing is pushed in either case.

## 6. Design system

**Decided 2026-12-08:** the page follows the Ouroboric design system: palette, type, dark and light mode.

- **Tokens.** The page's colours and type come from `tokens.css` and from nothing else. The tool carries a copy
  that names its source and the commit it was taken at, and a check with a `--check` mode fails when the copy
  is stale (docs standard §5).
- **Modes.** Dark first. The page follows the system's mode, and a control in the top bar sets it by hand
  (Proposed).
- **Colour, by the identity rules.** Orange (`accent`) marks approval points and the primary action, with
  `on-accent` text. Status colours stay status: `ok` for an accepted graph and added lines, `crit` for a refusal
  and removed lines, `warn` for the notices of §5.3 and §5.4. A line that carries meaning (a loop's frame, an
  arrow, a way back, the outline of what is picked) uses `text` or `muted`, never a status colour, because none
  of them is a status. `border` is decorative, as the guide says, and nothing is told by it alone.
- **Type.** Inter for the interface (`ui`, `caption`), JetBrains Mono for the file panel, ids and durations.
  No Cinzel, Fjalla One or Literata: the page has no wordmark, headline or running text.
- **Fonts are self-hosted** (identity type rule 6). Inter and JetBrains Mono, weights 400 and 600, are committed
  with `LICENSES/OFL-1.1.txt` and a `REUSE.toml` entry, and the tool serves them itself.
- **The mark.** **Decided 2026-12-08:** the Ouroboric mark is in the top bar, and it is the file of the page's
  mode: the light file in light mode, the `-dark` file in dark mode, also when the mode is set by hand. The logo
  rules hold: the files as they are, the clear space, the icon from 48 px and the simplified favicon mark below
  that. The page writes both pictures and its stylesheet hides the one that is not of the mode, as
  `odin/internal/uipage/logo.go` does for a company's logo. The logo files are trademarks (`TRADEMARKS.md` of
  the `ouroboric` repo), so the copies get their own `REUSE.toml` entry, apart from the code's licence.
- **Contrast and keyboard.** Every text pair on the page passes WCAG AA (4.5:1) and every shape that carries
  meaning passes 3:1, in both modes. A test computes the pairs the page uses from the tokens. The guide lists
  five pairs today, all on `bg`; adding the status colours and `surface` to its table is a small change to the
  `ouroboric` repo that this work proposes and does not wait for (Proposed). Every node, field and action can be
  reached and used from the keyboard.

## 7. How it is built

### 7.1 Approaches

| | Approach | For | Against |
| --- | --- | --- | --- |
| 1 | **Inside Odin, as `ygg graph`**: a local page from the `ygg` binary | Gungnir judges in the same process; `ygg review` is the pattern; no new toolchain; one binary | hand-written page script gets heavy as editing grows |
| 2 | **Its own component**: a React app in a new repo | pan, zoom and drag from a library; the UI grows more easily | a Node build chain in the factory's core; a new repo and CI; the rules reached through a service or copied |
| 3 | **A terminal UI** (the roadmap's old candidate) | no browser | a wide map with a file beside it does not fit a terminal |

**Decided 2026-12-08:** approach 1 for now, built decoupled, so a move to approach 2 later is easy.

### 7.2 The seam

The work is three parts. Each depends only on the one before it.

1. **The model** (Go, depends on Gungnir only, not on Odin's engine). It reads a pack and gives the *map
   document*: the nodes in order with their nesting, fields and derived arrows, and no pixel. It applies an
   *edit* to the text of a `graph.yaml` and gives the new text. It gives the contract's part of the *verdict*:
   accepted, or the refusal as Gungnir worded it.
2. **The server** (Go, in Odin). It holds the open pack and the unsaved text, serves the model over HTTP as
   JSON on `127.0.0.1` behind the key, adds this machine's part of the verdict (§7.3), and writes files on save.
3. **The page** (HTML, CSS and script, embedded in the binary). It lays the map out, draws it and sends edits.
   It reads and writes nothing but that interface, and it holds no rule of the contract.

The interface between the page and the server is the seam. Its documents (the map, an edit, the verdict, the
lists of packs, roles and prompts) are typed and versioned, and their schemas live in Gungnir, as Odin's rule
asks (Proposed). An app in another repo could then replace the page and keep the server.

An edit is data, not text: set a field, add, remove or move a node or a reviewer, set the pack's name or
version. The server answers each edit with the new text, the new map and the new verdict.

### 7.3 One source of rules

The verdict has two parts, and the page shows which part refused.

- **The contract** (the model): `schema.ParseGraph` and `schema.LoadPack`. A graph this part refuses cannot be
  saved.
- **This machine** (the server): the checks of `Prepare` that need the pack, `factory.yaml`, the skills library
  and nothing of a project. Today those are that each role is defined, each prompt and each skill is there, and
  the pack loads as a run loads it. With a preview realm picked, the checks that hold a loop to that realm (its
  implementer prompt, its check names) join, named as that realm's. A graph this part refuses can be saved: the
  fix is outside the pack.

A check that needs a project (its repos, its pins, its design input) is not in the verdict, and the page says
that a project may still refuse the graph. The spec lists the checks of `Prepare` on each side of that line.

No check moves into Gungnir, and the tool adds none (Proposed). Where a check of `Prepare` can only be called
from inside a run today, taking it out so both a run and the server call the same function is part of this work.

### 7.4 Writing the file back

The first anti-goal to defend is the noisy save. An edit must change the lines it means to change and no other:
comments, blank lines, key order, quoting and flow lists (`input: [a, b]`) stay as they were. Parsing the file
and printing it again does not keep all of that. The first task of the work is a spike that proves a way: either
a round trip that is shown to keep `voluspa/software/graph.yaml` byte for byte with no edit, or edits made on
the text at the positions the parser gives. The spike's result goes into the spec.

### 7.5 Safety

- Loopback only, a key in the address, bounded request bodies, a content security policy that allows no other
  host: as `ygg review`, with the page's own fonts allowed.
- The server writes only inside the open pack's folder, or a new folder directly under `graphs.dir`. It follows
  no symbolic link and refuses a path that leaves those folders.
- It reads `factory.yaml` and the realms; it never writes them, and it reads no secret.

## 8. Later, not now

- **A run on the map.** The same map document can carry a run's state from `run.json` and the ledger: the node
  that runs, the loop's attempt, the open findings, the gate that waits. This is the picture `ygg status
  --watch` gives as text today. Backlog item
  [B-242](../../2-engineering/backlog.md#b-242-a-person-cannot-see-where-a-run-is-on-its-graph) holds what it
  must show and its rules.
- **A drawing for the docs.** The map as a file, in both modes, for a graph's README.
- **The page as its own app** (approach 2), over the same interface.

## 9. Slices

Each slice is usable alone, and each ends with the map of `voluspa/software` checked by hand in both modes.

1. **See.** `ygg graph`, the model's map document and verdict, the page with the map, the file panel, the
   fields shown read-only, the realm preview, the design system.
2. **Change.** Edits to fields and to a loop's reviewers; undo; the notices; save here and save as a new graph.
3. **Rearrange.** Add, remove and move nodes, of each kind the schema allows in that place.

## 10. Success criteria

1. Opening `software` shows every node and reviewer of its `graph.yaml`, and every reference as an arrow or a
   label. A test compares the map document with the parsed graph.
2. Adding a reviewer that uses a role and a prompt that exist, then saving as `software-qa`, gives a pack that
   `ygg doctor` accepts and `ygg run --graph software-qa` starts on, in a project with no pin: at once in a plain
   folder, and after the commit the page shows in a git work tree.
3. Changing one field other than the name or the version, in place, changes that one line of `graph.yaml`, and
   no other byte of the pack.
4. For a set of graphs broken in a way a check of §7.3 catches, the tool's verdict is the text `ygg run` gives.
5. The page makes no request to another host, and passes the identity guide's contrast pairs in both modes.
6. The page calls nothing but the documented interface. A test serves that interface to a second, minimal
   client.

## 11. Left to the builder

- The names of the packages, the routes and the documents.
- How the page lays out and draws the map (SVG is the likely way), and how it is tested.
- Where the stale-token check runs, and how the font files are produced and embedded.
- Whether the realm preview needs anything beyond a realm's check names.
- How undo is kept.

## 12. Decisions on the roadmap and the name

**Decided 2026-12-08:** this is a side project, built in parallel with the roadmap's order. It is a tool, it
changes no contract, and no step of the roadmap waits for it.

**Decided 2026-12-08:** it replaces the terminal UI that the roadmap named as a candidate of iteration 2. The
roadmap says so from this change on. The v0 spec still names a Bubble Tea terminal UI among the later work,
and a terminal UI as the next step of its visualisation choice; the spec of this work corrects those lines.

**Decided 2026-12-08:** the tool's name is **Hlidskjalf**, Odin's high seat, and `ygg graph` stays the command.
The naming story already has him there: "Odin, the All-Father, sits in his high seat and sees all nine worlds."
From the seat he sees the whole order of the work and directs it, which is what the tool is for, and the tool
lives in Odin. Its cost is the spelling. The name has not been screened yet: it is screened by the method of the
company's name checks before it is used in a package, a repo or the page, and the naming story gains its
paragraph then.

**Decided 2026-12-08:** the [screening](../../5-research/2026-12-08-hlidskjalf-name-screening.md) found the name
taken on npm by another tool, and clear as the name of a component under Ouroboric. The founder accepted it as
that. The naming story gains its paragraph in `ouroboric`. What is built still says "graph editor": a rename of the page's title or
of a package is a change of its own.
