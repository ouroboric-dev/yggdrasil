---
title: Graph editor spec
status: implemented
date: 2026-12-08
related: [../../1-product/design/2026-12-08-graph-editor-design.md, 2026-10-11-yggdrasil-v0-spec.md, ../plans/2026-12-08-graph-editor-see/plan.md, https://github.com/ouroboric-dev/ouroboric/blob/main/docs/7-branding/identity/README.md]
style: spec
---

# Graph editor spec

The engineering spec of the [graph editor design doc](../../1-product/design/2026-12-08-graph-editor-design.md).
This version specifies slice 1, **see**: the command, the documents, the server and the page that draw a graph
pack and say whether a run accepts it. Slices 2 and 3 (change, rearrange) add §9 after the spike of §8. §11 holds
what the founder's check of slice 1 found; what it added to this spec is §3.8 and the parts of §3.3, §3.5 and §3.6
that §11 names.

## 1. Summary

`ygg graph` serves a page on `127.0.0.1` that draws a graph pack as a map, shows its `graph.yaml` beside the map,
and shows a verdict. Three parts, each depending only on the one before it: the **model** builds two typed
documents from a pack; the **server** serves them as JSON; the **page** draws them. The documents are contracts
in Gungnir. The page reads nothing but the server's routes, so another client can replace it.

## 2. Components

| Part | Where | Depends on |
| --- | --- | --- |
| The documents | `gungnir/schema`: `graph_view.go`, `graph-view.schema.json`, `graph-store.schema.json` | nothing new |
| The words | `gungnir/schema`: `about.go` (§3.8) | the graph schema and the contracts' schema files |
| The model | `odin/internal/graphmap` | Gungnir, the YAML library, the standard library. No other package of Odin |
| The pre-run checks | `odin/internal/run/graphchecks.go` | what `Prepare` uses today |
| The server | `odin/internal/graphserve` | the model, the pre-run checks, `internal/realm` |
| The page | `odin/internal/graphserve/page/` (embedded) | the server's routes only |
| The command | `odin/internal/cli/graph.go` | the server |

A test of `graphmap` reads the imports of its files and fails on any import of `github.com/ouroboric-dev/odin/`.

No new Go dependency. No package manager and no build step for the page: its files are served as they are
committed.

## 3. Interfaces and contracts

### 3.1 The command

```text
ygg graph [--config factory.yaml] [--port N] [<name|dir>]
```

- `--config` defaults to `factory.yaml`, as `ygg run`. The file MUST load with `schema.ParseFactory`.
- `<name|dir>` is resolved with `realm.Resolve(ref, graphs, "graph")`, as `ygg run --graph`. A pack that holds
  no graph is refused with the words `ygg run` uses for it.
- The command reads the named pack with `schema.LoadPack` only, to learn that it holds a graph. It does not run
  the machine part of §3.4: a pack with a change that is not committed, or with nothing committed, opens, and the
  verdict says what a run refuses. An entry of `graphs.dir` that is a symbolic link is refused when it is named by
  name, as §3.5 refuses it. A folder named by path may be a link.
- With no argument the page starts on the list of packs. With no argument and no `graphs` section in
  `factory.yaml`, the command is refused: "ygg graph needs a graph: name a pack folder, or add a graphs section
  to FILE".
- `--port` is as in `ygg review`: 0 (the default) takes a free port; a value outside 0 to 65535 is refused.
- It prints the address, which holds the key, and one line that says the address works on this machine only. It
  serves until it is interrupted, and exits 0.

### 3.2 `ygg.graph-view/v1`

One pack, as the page shows it. Go type `schema.GraphView`.

| Field | Type | Meaning |
| --- | --- | --- |
| `pack` | object | `name`, `version`, `dir` (absolute), `design_input` (bool) from `pack.yaml` |
| `text` | string | the bytes of `graph.yaml` the view was built from |
| `nodes` | list of node | the graph's nodes in order; empty when the contract refuses the graph |
| `refs` | list of ref | every reference between nodes |
| `verdict` | verdict | §3.4 |

A **node** has `id`, `kind` (a node kind of Gungnir, or `reviewer`), `line` and `end_line` (the 1-based lines of
`text` it spans, both inclusive), `fields`, `implied`, `reviewers` (a loop's, in order) and `body` (a `foreach`'s
or `fanout`'s, in order). `fields` is the list of `{key, value}` the file gives the node, in the file's order,
without `id`, `kind`, `nodes` and `reviewers`; `value` is the YAML value as JSON. `implied` is the same shape,
for what Gungnir sets when the file does not: `attempts` of a loop, `returns` of a node with `back_to`, `reruns`
of a gate, `reviews` of a fanout whose body holds a review node. A reviewer's node keeps the `id` the file gives
it (`quality`), not its session key.

**A line is exact, or there is no view.** `line` is the line of the node's dash, and `end_line` is the last line
of the node's last value. The blank lines and comments between two nodes belong to neither; where a block scalar
keeps its last line breaks (`|+`, `>+`), those blank lines are part of the value, so a change keeps them. Slice
2 writes the file at these lines, so the model never guesses: for a layout the contract accepts and the model
does not map, it gives an error that names the file, the line and the construct, and no view. §5 lists these
layouts.

A **ref** has `from`, `to`, `kind` and `implied` (bool). `from` and `to` are node ids; a reviewer is named by its
session key, `<loop>-<reviewer>`. `kind` is one of `back_to`, `reruns`, `reviews`, `from`, `deviation_from`,
`over`, `input`. A value that names no node gives no ref: a built-in source in `input`, `over: tasks`, the `from`
of an `init` node. `implied` is true for the `reruns` Gungnir gave a gate.

### 3.3 `ygg.graph-store/v1`

What the operator can pick from. Go type `schema.GraphStore`.

| Field | Type | Meaning |
| --- | --- | --- |
| `graphs_dir` | string | `graphs.dir` of `factory.yaml`, or empty |
| `packs` | list | each `name`, `version`, `dir`; or `name` (the folder's) and `error` for a folder that does not load. A pack with no graph is left out, as in `ygg doctor` |
| `roles` | list | each `name`, `agent`, `model`, and `reasoning`, `images` and `inactivity` where `factory.yaml` sets them, sorted by name |
| `realms` | list | each `name`, `version`, `checks`: the check ladder of the realm's recipe, in order. Empty with no `realms` section |
| `about` | object | the words of §3.8: `kinds`, `fields`, `sources` and `contracts`, each a map from a name to its sentence |

### 3.4 The verdict

`schema.GraphVerdict`: `contract` and `machine`, each `{ok, refusal}`, and `realm`, the preview realm's name or
empty. `refusal` is the text of the check that refused, unchanged. `machine` is absent when `contract.ok` is false.

**The contract part**, in this order, stopping at the first refusal:

1. `schema.LoadPack(dir)`.
2. `schema.ParseGraph(path, data)`.
3. `Graph.CheckPrompts(dir)`.

**The machine part**, in this order, stopping at the first refusal:

1. `realm.Load(dir)`: the pack's limits, and in a git work tree its commit state. It asks git with
   `--no-optional-locks`, so a request never rewrites the index of the work tree.
2. `run.GraphChecks`: for every agent, loop and reviewer, that its prompt file is in the pack (a node with
   `realm: leaf` takes its prompt from the realm and is skipped here) and that `factory.yaml` defines its role;
   that a node that does work names a repo; a `grade` node's need of the `sandbox` section; `checkEarlierUI`;
   `checkPublish`; that the skills library holds every skill the graph names.
3. With a preview realm, `run.RealmChecks`: `CheckRealmPrompts` for that realm, and that the realm offers a leaf
   recipe when a node takes its realm from the leaf.

`Prepare` MUST call the same functions, so the words are the same. These checks of `Prepare` are **not** in the
verdict, because they need a project or a run: the project's repos and leaves, the graph pin, the design input,
acceptance, needs, the budget, the sandbox, the local model, and the construction of an agent from its role
(`agents.New`). The page says under the verdict that a project may still refuse the graph.

### 3.5 The server's routes

All under `/g/<key>/`, where the key is 16 random bytes in hex, new for every server, compared in constant time.

| Route | Method | Answer |
| --- | --- | --- |
| `/g/<key>/` | GET | the page |
| `/g/<key>/a/<name>` | GET | a file of the page: stylesheet, script, font, picture |
| `/g/<key>/api/store` | GET | `ygg.graph-store/v1` |
| `/g/<key>/api/view?pack=<name>&realm=<name>` | GET | `ygg.graph-view/v1`. `pack` is a name of the store, or `@open` for the pack the command named by folder. `realm` is optional |
| `/g/<key>/api/prompt?pack=<name>&node=<key>&realm=<name>` | GET | the text of one prompt file, as `text/plain; charset=utf-8`. `node` is a node id, or a reviewer's session key. `realm` is optional |

- Every answer of `api/store` and `api/view` validates against its schema; a test checks it. The server checks it too
  before it answers: a document that does not validate is `500` with `{"error": text}`.
- The server reads the pack again for every `view`, so a file changed on disk shows on the next load.
- `pack` and `realm` are names, never paths. The server only compares them with the names the store lists, and
  takes the folder from the store's own entry. A name no entry has, a missing or repeated parameter, and `@open`
  when the command named no folder are `404` with `{"error": text}`.
- A pack opens by name with or without an `error` in the store. So a pack with a change that is not committed,
  which the store lists with `realm.Load`'s refusal, shows its map with the machine part refused.
- By name, an entry of `graphs.dir` that is a symbolic link is `422` with the store's words, and nothing behind
  the link is read. The folder the command named (`@open`) may be a link: the operator chose it, and the machine
  part says a run refuses it.
- A view lists only what it needs: `@open` lists no packs, and the realms are listed only when `realm` is given.
  `api/store` is `500` with `{"error": text}` when `graphs.dir` or `realms.dir` cannot be listed.
- A pack that cannot be read at all (no such folder, no `pack.yaml`) is `404` with `{"error": text}`. A pack the
  contract refuses is `200`: the refusal is in the verdict, and `text` holds the file. A pack with no graph file
  is `200` too: the refusal is the read error, `text` is empty and there are no nodes.
- A pack that is there and gives no view is `422` with `{"error": text}`: a `pack.yaml` or a graph file that is
  not a regular file of the pack, a file over the limit, or a layout the model does not map (§5). The page shows
  the text.
- `api/prompt` gives the prompt a run gives that session: the file the node's `prompt` names in the pack, or, for
  a node with `realm: leaf` and a `realm` in the request, the implementer prompt of that realm's leaf recipe. The
  server finds the path in the graph it parses. The request names a node, never a path. The file is read only
  when it is a regular file inside the pack or the realm, and at most 1 MiB; else `422` with `{"error": text}`. A
  symbolic link at any part of the path is `422`, and the file behind it is not opened. A node the graph does not
  hold, a node with no prompt, and a node with `realm: leaf` when the request names no realm are `404` with
  `{"error": text}`. So is a realm the store does not hold: a realm that does not load, such as one whose
  implementer prompt is a symbolic link or a folder, is not in the store. The route does not build the view and
  does not run the contract's check of the prompts, so it opens `pack.yaml`, the graph file and the one prompt.
- The server listens on `127.0.0.1` only and answers only its own two host names, as `ygg review`. It sets
  `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, `Cache-Control: no-store` and
  `Cross-Origin-Resource-Policy: same-origin` on every answer. Every method but `GET` is `405` with `Allow: GET`,
  `HEAD` and `OPTIONS` too, as `ygg review`.
- The page's content security policy: `default-src 'none'`; `script-src`, `style-src`, `font-src` and `img-src`
  the `a/` route; `connect-src` the `api/` route; `base-uri 'none'`; `form-action 'none'`; `frame-ancestors
  'none'`.
- Slice 1 has no route that writes.

### 3.6 The page

Files in `page/`: `page.html`, `page.css`, `tokens.css`, `page.js`, `layout.js`, `pick.js`, `fonts/`, `logo/`.
`pick.js` holds what a box and a pick say, as `layout.js` holds the layout: a plain script with nothing of the
browser, tested in Node.

- **`layout.js`** holds the layout and nothing of the browser: `layout(view)` takes a `ygg.graph-view/v1`
  document and returns `{width, height, boxes, arrows}`. A box is `{id, kind, x, y, w, h, parent}`. An arrow is
  `{from, to, kind, implied, points}`. It is a plain script that sets `globalThis.YggLayout`, so a test runs it in
  Node where Node is installed, as `uireview`'s tests do. Coordinates are whole numbers from the map's top left
  corner. A top-level box has the `parent` `""`. A loop has three more boxes, `<loop>#implementer`,
  `<loop>#checks` and `<loop>#reviewers`, of the kinds `implementer`, `checks` and `reviewers`; a reviewer's
  `parent` is `<loop>#reviewers`. A box is 176 by 48 and a gate 28 by 28, so the page cuts a long id to fit.
  `layout(view, closed)` takes a second, optional value: the ids of the top-level frames to draw closed. A closed
  frame is one box of its own kind with `closed: true`, 176 by 64, and nothing inside it has a box. An arrow with
  one end inside a closed frame ends at the frame's box. An arrow with both ends inside it is not in the result.
  Two arrows that become the same arrow are one. With no second value every frame is open.
  The result also has `stages`: the stages of "Two levels" below, in order, each
  `{id, name, gate, nodes, x, y, w, h, closed}`. `id` is `<gate>#stage`, `nodes` are the ids of its top-level
  nodes, and the rectangle holds their boxes. An id of a stage in `closed` closes it: the stage is then one box
  in `boxes`, `{id, kind: "stage", x, y, w: 176, h: 64, parent: "", closed: true}`, nothing inside it has a box,
  and its arrows end at that box as a closed frame's do. With no stage and no frame closed, `boxes` and `arrows`
  are what they are without stages: an open stage moves no box.
- **The map** (design §5.2) is drawn as SVG from that result. Top-level nodes go left to right in order. A node
  with `reviews` sits under the node it reviews. A `foreach` or `fanout` is a dashed frame around its body. A loop
  is a frame that holds, left to right, the implementer, the checks and the reviewers, with an arrow from the
  reviewers back to the implementer labelled with the attempts. `back_to`, `reruns`, `reviews`, `over` and
  `deviation_from` are arrows; `from` and `input` are labels in the fields. An implied arrow is marked. A view
  opens at 100%, at the start of the map. A change of the realm keeps the pick, the scale and the place.
- **The map's controls** are one row over the map. **Legend** is at its left; in the middle are **−**, **+**,
  **Fit**, the level button and the scale; **File** is at its right. The top bar holds neither **Legend** nor
  **File**.
- **The wheel and the drag move the map.** A turn of the wheel up or down zooms around the pointer: one notch of a
  mouse wheel is one step of **+** or **−**, the smaller steps of a trackpad zoom in proportion, and a pinch zooms.
  Like the buttons, a turn stops on 100% when it crosses it, keeps the limits of the zoom and turns Fit off. A
  sideways turn of the wheel, and Shift with the wheel, scroll the map sideways. A press on the map that moves
  more than a few pixels drags the map; a press that does not move is a click, as before. The map's area shows no
  scroll bar: the drag, the sideways wheel and the keyboard move the map. Ctrl with the wheel is the map's zoom,
  not the browser's.
- **Fit is a toggle.** A press on **Fit** fits the map to its area and turns Fit on. While Fit is on, the map
  stays fitted: after a stage or a frame opens or closes, after **Overview** or **Details**, after the side panel
  or the legend opens or closes, after the window changes its size, and when another pack or realm is shown. A
  press on **−** or **+**, or a turn of the wheel, turns Fit off and changes the scale from where it is. A second
  press on **Fit** turns it off and keeps the scale. The button looks pressed while Fit is on, and says its state
  to a screen reader. The page keeps whether Fit is on, as
  it keeps the mode, so a pack opens fitted when Fit is on. Fit keeps the limits the zoom has: it makes a small
  map larger, up to 200%, as it makes a large one smaller. With Fit off, the
  scale changes only when a person changes it. The layout and the page make a reviewer's session key,
  `<loop>-<id>`, with one function, `YggLayout.sessionKey`.
- **Two levels.** A top-level `foreach`, `fanout` or loop is a frame that is open or closed. Closed, it is one
  box with its name, its kind and what it holds, such as `7 nodes: 1 loop, 4 gates`. Open, it shows all of its
  inside, a frame inside it too: there is no third level. A pack opens with every top-level frame closed, so a
  person first sees the whole order of the work. A click on a closed frame, or Enter on it, opens it and picks it.
  An open frame has a button on its caption that closes it. One button beside **Fit**, the level button, closes or
  opens every frame. It says **Overview** when every frame is open, and closes them all; otherwise it says
  **Details**, and opens them all. Its word follows what is open, whatever opened or closed it. A pick that names a node inside a closed frame opens that frame: the
  button of an input, and the button of the realm preview's notice. Opening and closing keep the scale, and keep
  the frame's left edge where it is. A change of the realm keeps what is open.
- **Stages.** The overview also folds the work of each gate into one box, so a person sees one box for each
  point where a person decides. A stage is the page's drawing, not a part of the graph contract: the file does
  not write it, and no verdict reads it.
  - The stages are worked out once, in `layout.js`. The page and `pick.js` take them from the layout's result.
  - A stage belongs to one top-level gate. It starts at the top-level node the gate sends the work back to: the gate's
    `reruns`, written or implied. When that node reviews a top-level node before it, the stage starts at the node it
    reviews, since the map draws the two in one column. It ends before the start of the next stage, so a step that
    follows a gate, such as the `publish` of what was approved, is in that gate's stage. The last stage ends at its
    gate. In `voluspa/software` the stages are `design` (3 nodes), `spec` (4), `ui` (5) and `plan` (7), and `tasks`,
    `grade` and `retro` are in no stage.
  - A gate that sends the work back into the latest stage, or to before it, joins the latest stage, which then
    reaches to the gate. A gate with no top-level node before it to send the work back to has no stage. A gate
    whose node to send back to lies after the gate's own column has no stage: such a gate hangs under an earlier
    node that it reviews. A top-level node in no stage is drawn as it is without stages.
  - A node that reviews another node is in the stage of the node it reviews, and in no stage when that node is in
    none: the map draws it in that node's column. So the nodes of a stage are not always next to each other in the
    file's order.
  - A stage's name is its first gate's id without a `-gate` at its end, or the whole id when it does not end so.
  - A stage is open or closed, as a frame is. Closed, it is one box with its name, the word `stage` and what it holds,
    such as `3 nodes: 1 gate`. Open, it shows all of its nodes, and a frame among them is open too: there is still no
    third level. The page never closes a frame that is in a stage, and draws no close button on it. `layout(view,
    closed)` still closes any top-level frame that `closed` names, as before stages; a closed stage hides a frame
    inside it whatever `closed` says. An open stage is marked as one group, with its name and a button that closes it,
    and is told apart from a loop's frame and from a dashed frame without colour alone.
  - A pack opens with every stage closed, and every top-level frame that is in no stage. A click on a closed stage, or
    Enter on it, opens it and gives the focus to its first node. A stage is not picked: it has no lines in the file.
    When a stage closes while a node inside it is picked, nothing is picked.
  - The level button closes or opens every stage and every frame: it says **Overview** when every stage and every
    frame is open, and **Details** otherwise. A pick that names a node inside a closed
    stage opens the stage first. A change of the realm keeps what is open.
- **The legend.** The toggle **Legend**, at the left of the map's controls, opens a small panel over a corner of the
  map, so the legend and the file can be open together. While the legend is open, the map has that much room at the
  legend's side: the map starts clear of the legend, and a box that is picked or takes the focus is brought clear of
  it. It lists every shape and every line the map draws, each drawn as the map draws it, with its name and one
  sentence: an agent's box, the box of a step Odin does, a gate, a loop's frame, the dashed frame of a `foreach` or a
  `fanout`, a closed frame, a stage, a reference, a way back, an implied line, and the mark of what is picked. The
  sentence of a node kind is Gungnir's (§3.8). The sentence of a line or a mark is the page's own, since those are the
  page's drawing. An entry whose look several kinds share, as the box of a step Odin does, names those kinds. Its
  sentence is the page's own and says only how the map draws them: what a kind does is under a picked box. The legend
  starts closed, and the page keeps whether it is open, as it keeps the mode.
- **Picking** a node or a reviewer shows it under the map, read-only in slice 1, and scrolls the open side panel
  to its lines. A closed side panel stays closed.
- **The fields explain themselves.** Under the node's id, its kind has the kind's sentence of §3.8. Each key the
  file writes, and each implied key, is a row with the key, its value and the key's sentence. Nothing is shown on
  hover only.
  - `role` is followed by rows of its own for what `factory.yaml` gives the role: `agent`, `model`, and
    `reasoning`, `images` and `inactivity` where they are set. A role `factory.yaml` does not define says so.
  - `prompt` is a button. It opens the prompt's text in the side panel. A loop with `realm: leaf` says that its
    prompt comes from the leaf's realm, and has the button when a realm is picked.
  - `input` is a list with one row for each entry. An entry that is a node is a button that picks that node, with
    the node's `output` and that contract's sentence. An entry that is a built-in source has the source's sentence.
  - `output` has the contract's sentence.
- **The side panel** shows `text` with line numbers, or the text of one prompt under the prompt's path. Two
  buttons at its top choose between the graph file and the prompt opened last. The first says **Graph file**: the
  view does not carry the file's name. The prompt of a loop with `realm: leaf` is under the words
  `implementer prompt of the realm <name>`, since the view does not carry that path. The toggle **File**, at the
  right of the map's controls, opens and closes the panel; closed, the map has the full width.
- **The verdict line** shows each part: accepted, or the refusal. With a contract refusal there is no map: the
  page shows the file and the refusal.
- **The realm preview** is a picker of the store's realms. A line says what it is for: a loop with
  `realm: leaf` takes its checks and its implementer prompt from the realm of each task's leaf, and the preview
  shows the graph with one realm. The line is in a row of its own under the top bar, so the bar keeps room for
  the open pack's name, and the picker names the line as its description. With a realm picked, a loop with `realm: leaf` shows that realm's checks; with
  none, it says the checks come from the leaf's realm.
- **A picked realm shows where it lands.** A notice under the top bar names the realm and, for each loop with
  `realm: leaf`, the number and the names of its checks. A button in the notice brings that loop into view and
  picks it. When no loop of the graph has `realm: leaf`, the notice says that the preview changes only the machine
  part of the verdict.
- **Text from a pack is never markup.** The page writes every id, value, refusal, sentence and prompt as text.

### 3.7 Design system

- `tokens.css` is a copy written by `ouroboric/scripts/tokens-copy.sh`. Its first line names the source file, the
  source commit and the SHA-256 of the source. After the source's text it holds two generated rules,
  `:root[data-theme="light"]` and `:root[data-theme="dark"]`, with the colour tokens of that mode, so the mode
  can be set by hand. `tokens-copy.sh --check FILE` exits 1 when the copy differs from what it would write.
- `page.css` names no colour and no font family: it uses the custom properties of `tokens.css`. A test fails on a
  hex colour, `rgb(`, `hsl(` or a `font-family` that is not a `var(--font-…)`.
- The mode follows the system. A control in the top bar sets `data-theme` on the root to `light`, `dark` or
  nothing, and the choice is kept in `localStorage`.
- Colour by the identity rules: `accent` with `on-accent` for approval points and the primary action; `ok`,
  `warn` and `crit` for the verdict and notices only; `text` and `muted` for frames, arrows and the outline of
  what is picked; `border` for decoration only.
- Type: `--font-ui` at `--size-ui` and `--size-caption` for the interface; `--font-mono` for the file panel, ids
  and durations.
- Fonts: Inter and JetBrains Mono, weights 400 and 600, as `woff2` files in `page/fonts/`, each named with its
  version and SHA-256 in `page/fonts/SOURCES.md`, under `LICENSES/OFL-1.1.txt` with a `REUSE.toml` entry.
- The mark: `ouroboric-icon.svg` and `ouroboric-icon-dark.svg`, unchanged, 48 px, with 12 px of clear space, in a
  top bar 72 px high. The page writes both and the stylesheet hides the one that is not of the mode. The tab's
  icon is `favicon.svg` and `favicon.ico`. The copies carry the annotation `ouroboric`'s `REUSE.toml` gives the
  logo files.
- A test computes, from `tokens.css`, the contrast of every text pair the stylesheet uses (4.5:1 or more) and of
  every shape that carries meaning (3:1 or more), in both modes.

### 3.8 The words of the contract

The page explains a graph with Gungnir's words, so the words and the rules have one source. In
`gungnir/schema/about.go`:

| Function | Gives |
| --- | --- |
| `AboutKind(kind string) string` | one sentence for each node kind, and for `reviewer` |
| `AboutField(key string) string` | one sentence for each key the graph schema allows on a node or on a reviewer |
| `AboutSource(name string) string` | one sentence for each built-in source of `BuiltinSources()` |
| `AboutContract(c Contract) string` | the `description` of the contract's schema file, whole |

Each gives `""` for a name it does not know. A sentence of the first three is plain text of at most 200
characters. It says what the thing does in a run, and it names no person. Tests hold the lists whole: a test
fails when a node kind, a key of `graph.schema.json`, a built-in source or a contract with a schema file has no
sentence. The store carries the words as `about` (§3.3), and the page writes them as text.

## 4. Acceptance criteria

1. `graphmap.Build` on a fixture pack that holds every node kind gives one node for every node and reviewer of
   the parsed graph, in order, and one ref for every reference of §3.2.
2. `line` and `end_line` of every node name the lines of `text` that hold it, and no line belongs to two
   top-level nodes.
3. For each of a set of fixtures broken in one way a check of §3.4 catches, the verdict's refusal is the text
   `Prepare` gives for the same pack.
4. A pack in a git work tree with an uncommitted change has `contract.ok` true and `machine.ok` false, with the
   refusal of `realm.Load`.
5. A second client, a Go test that uses only the routes of §3.5, lists the packs, opens one and validates every
   answer against its schema.
6. A request with another `Host`, another key or another method is refused, as in `ygg review`.
7. `layout` gives every node and reviewer a box, no two boxes of one parent overlap, and every box of a body or a
   loop lies inside its frame.
8. The stylesheet tests of §3.7 pass, and the page asks no other host for anything (the policy of §3.5).
9. The founder opens `voluspa/software` in both modes and finds on the map what the file says (design §9).
10. Every node kind, every key of the graph schema, every built-in source and every contract with a schema file
    has its sentence (§3.8), and the store's `about` holds each of them.
11. `api/prompt` gives the bytes of the prompt file a run gives the named session: for a node of the pack, and
    for a loop with `realm: leaf` when the request names a realm. A request with a path in `node`, a node with no
    prompt, and a prompt that is a symbolic link are refused as §3.5 says.
12. For a picked node of the `software` graph, `pick.js` gives a row for each key with its sentence, the rows of
    the role, and for each input the node it picks or the source's sentence. For a picked realm it gives the
    notice's words for each loop with `realm: leaf`.
13. The founder picks nodes of `voluspa/software` and reads what each attribute is with no other document open,
    opens a prompt from its node, and sees what a picked realm changed without a search of the map. The founder
    reads the map's shapes from the legend, and goes from the overview into `tasks` and back.
14. `layout(view, closed)` gives a closed frame one box and no box for anything inside it, ends at that box every
    arrow that crosses its edge, and makes one arrow of two that closing made the same. A reference that the view
    itself holds twice stays two arrows, closed as open. With no `closed` it gives what `layout(view)` gave
    before this change, for every fixture view.
15. The legend has an entry for every look a box of the map can have and for every kind of line. A test fails
    when the map gains a look or a line that the legend lacks.
16. With Fit on, the map is fitted again after each change of the map's size or of its area's size that §3.6
    names, with no second press. A press on **−** or **+** turns Fit off. With Fit off, no such change moves the
    scale.
17. `layout(view, closed)` gives the stages of §3.6 for every fixture view: for `voluspa/software` the four
    stages `design`, `spec`, `ui` and `plan` with their nodes. A closed stage is one box, nothing inside it has a
    box, and its arrows end at it. With nothing closed, `boxes` and `arrows` are what the layout gave before this
    change. The legend has the stage's entries.
18. The founder opens `voluspa/software` and sees one box for each of `design`, `spec`, `ui` and `plan` in the
    overview, opens and closes a stage, and goes from **Overview** to **Details** with Fit on without a second
    press on **Fit**.
19. The map's controls are one row: **Legend** at its left, **−**, **+**, **Fit**, the level button and the scale
    in the middle, **File** at its right; the top bar holds neither toggle. **Fit** looks pressed while it is on.
    The level button says **Overview** exactly when every stage and every frame is open, after any open or close.
20. A turn of the wheel up or down zooms around the pointer by the steps of **+** and **−** and turns Fit off; a
    sideways turn scrolls. A press that moves drags the map, and a press that does not move picks as before. The
    map's area shows no scroll bar.

## 5. Security considerations

- The key is in the address. The command says to give it to nobody.
- The server reads the folders `factory.yaml` names and the pack it was given. It writes nothing in slice 1. It
  asks git for a pack's commit state with `--no-optional-locks`: a plain `git status` can rewrite the index of the
  work tree.
- `api/prompt` reads one file, inside the pack or the previewed realm, which it finds by a node's name in the
  graph it parsed. No request names a path.
- Pack text is untrusted: a prompt path or a command may hold markup. §3.6 and the policy of §3.5 keep it text.
- A `graph.yaml` or a `pack.yaml` over 1 MiB is refused before it is parsed; `realm.Load` bounds the rest of the
  pack. A run sets no limit of its own on `pack.yaml`, so a pack with one over 1 MiB runs and has no view.
- The model reads `pack.yaml` and the graph file only when each is a regular file of the pack. A symbolic link, a
  folder or a pipe in that place is an error, and nothing is read. A run refuses a pack that holds a link.
- The model gives an error and no view (§3.2) for these layouts of a graph file, each of which the contract
  accepts: a file that is not UTF-8, or that has a line break other than LF or CRLF; a list of nodes or of
  reviewers in flow style, so a graph written as JSON; a list of nodes or of reviewers, or an entry of one, that
  is an alias; a merge key or an explicit key (`?`) in the file's mapping, in a node or in a reviewer; and, as the
  last value of a node or of a reviewer, a block scalar with an indentation indicator, an anchor or a tag, or a
  quoted value with an anchor or a tag. The graph packs of Voluspa use none of them.

## 6. Testing approach

Go tests for the model, the checks and the server, each test first. `layout.js` is tested by a Go test that runs
it in Node on fixture views and skips where Node is not installed, as `uireview/limits_test.go` does. The
drawing itself is checked by hand (criterion 9).

## 7. Decisions

- **Decided 2026-12-08:** the layout is the page's, and the view document holds no pixel, so another client lays
  out as it likes.
- **Decided 2026-12-08:** one view document carries the file's text and the verdict with the map, so a client
  shows one consistent state of a pack from one request.
- **Decided 2026-12-08:** the mark is the 48 px icon in a 72 px top bar. The simplified favicon mark switches by
  the system's mode alone, so it cannot follow a mode set by hand.
- **Decided 2026-12-08:** the new contracts join `Contracts()`, as `ygg.decisions/v1` and `ygg.run-record/v1`
  do, though no session returns them. So the session tool of Gleipnir lists them too: Odin's guard holds that
  tool's table to `Contracts()`.
- **Decided 2026-12-08:** the machine part holds every check of `Prepare` that needs no project. The first list
  of §3.4 left out the node that names no repo, which `Prepare` refuses whatever the project; it is in now.
- **Decided 2026-12-08:** a preview realm is held to its leaf recipe, not to a node's check names. The contract
  allows no `checks` key on a node with `realm: leaf`, so that check could refuse nothing. A run refuses a realm
  with no leaf recipe when the plan expands, and the preview says the same before a run.
- **Decided 2026-12-08:** a line of a view is exact, or there is no view. The model gives an error for a layout
  it does not map (§5), not a line that may be wrong, because slice 2 writes the file at these lines. The cost is
  that such a file has no map until its layout changes.
- **Decided 2026-12-08:** a pack with a `pack.yaml` and no graph file gives a view with a refusal, not an error:
  the pack is there, and the page says why it has no map.
- **Decided 2026-12-08:** the layout keeps two arrows apart. No two arrows of one result have the same points,
  and a reference from a node to itself gives no arrow. So an implied `reruns` and a `deviation_from` between
  the same two nodes both show.
- **Decided 2026-12-08:** a reviewer's node keeps the id the file gives it, and a ref names it by its session
  key. The first build gave the node its session key, so a reviewer could not be picked from its box. The layout
  and the page now make the key with one function.
- **Decided 2026-12-08:** a view opens at 100%, at the start of the map, and Fit is one press away. A map fitted
  to its area at the start was too small to read for a graph the size of `software`.
- **Decided 2026-12-08:** the command reads the named pack only to learn that it holds a graph. The first build
  ran `realm.Load` in the command and so refused packs the page is there to show, such as a pack with a change
  that is not committed. A linked entry of `graphs.dir` named by name stays refused, as in the server.
- **Decided 2026-12-08:** `--no-optional-locks` goes into `internal/realm/committed.go`, which `ygg run` and
  `ygg doctor` use too. Each load of the page rewrote `.git/index` of the pack's work tree. No output, no message
  and no order of refusals changes. The cost if this is wrong is one argument taken out again.
- **Decided 2026-12-08, after the check of §11:** the words that explain a graph are Gungnir's, and the store
  carries them. Words written in the page would be quicker to add and would drift from the contract. The cost is a
  change in Gungnir for each new key, kind, source or contract, which a test asks for.
- **Decided 2026-12-08, after the check of §11:** an explanation is text that is always there, a row under its
  key, and not a tooltip. A tooltip needs a pointer held still, and a person with a keyboard, a touch screen or a
  screen reader does not get it. The cost is a longer list of fields.
- **Decided 2026-12-08, after the check of §11:** a prompt's text has a route of its own and is plain text. In
  the view it would be read and sent with every view, and as a document it would be one more contract for the
  bytes of a file. The cost is a third route to guard.
- **Decided 2026-12-08, after the check of §11:** `about` and the role's three fields join `ygg.graph-store/v1`
  with no new version. No release holds the document, and its one client, the page, is served by the binary that
  writes it. The cost if another client exists by then is a version 2.
- **Decided 2026-12-08, after the check of §11:** the map has two levels and no more. A top-level frame is open
  or closed, and an open frame shows everything inside it. The founder took the idea from C4 diagrams and judged
  two of its four levels enough. A level for each nested frame would need a state for each, and the largest pack
  has one frame inside another.
- **Decided 2026-12-08, after the check of §11:** a pack opens with its frames closed, and a click on a closed
  frame opens it and picks it. The overview is the reason for the levels, so it comes first. The cost is one more
  click to see a loop, and that a person who wants only the fields of a `foreach` also gets it opened.
- **Decided 2026-12-08, after the check of §11:** which frames are closed is the page's state, and the layout
  takes it as a value. The view document does not change, so another client is free to show one level.
- **Decided 2026-12-08, after the check of §11:** the legend is a panel over a corner of the map with a toggle of
  its own, and it starts closed. In the side panel it would take the file's place, and a person reads the legend
  while the file is open.
- **Decided 2026-12-09, after the second check of §11:** a stage is worked out by the page from the gates of the
  view, and the graph file does not write it. The contract of `graph.yaml` stays as it is, which the design asks
  for, and every pack gets stages with no change. The cost is a rule of the page's own: a pack whose gates do not
  follow the order of the work gets stages that a person did not choose. If that shows, the answer is a key in
  the pack, which is a change of the contract and a decision of its own.
- **Decided 2026-12-09, after the second check of §11:** a stage runs from the node its gate sends the work back
  to, to the start of the next stage. So the step that follows a gate is in the stage, and the overview of
  `voluspa/software` is seven boxes. The other reading ends a stage at its gate and leaves each `publish` step
  as a box of its own between the stages: ten boxes, and a truer picture of what a rejection redoes. The fewer
  boxes won, since the overview is for the order of the work.
- **Decided 2026-12-09, after the second check of §11:** a stage is not a node, so it is not picked and has no
  fields. A click opens it.
- **Decided 2026-12-09, after the second check of §11:** Fit is a state the page keeps, not one press. A person
  who asked for the whole map wants it after each change of what the map holds.
- **Decided 2026-12-09, while building the stages:** a stage starts at the node a reviewer reviews when its gate
  sends the work back to that reviewer, and a reviewer is in the stage of the node it reviews. A stage drawn as a
  rectangle must hold the boxes of its column, and a reviewer is drawn under the node it reviews. Without this,
  the fixture `gate-after-reviewer` gave a stage whose outline covered a box of no stage.
- **Decided 2026-12-09, while building the stages:** the layout still closes any frame named in `closed`, and only
  the page keeps a frame of a stage open. The tests of the two levels stay as they are. The cost is that another
  client could show a third level the page does not.
- **Decided 2026-12-09, during the third check of §11:** the wheel zooms and the drag moves the map, as on a map
  site, and the map's area shows no scroll bar. A mouse with a second, sideways wheel still scrolls sideways. The
  cost is that a person who used the wheel to scroll up and down now drags.
- **Decided 2026-12-09, during the third check of §11:** **Overview** and **Details** are one button whose word
  follows what is open, so the page shows only the move that changes something.

## 8. Spike: writing the file back

Before slice 2 is planned, a spike proves a way to change one field of `voluspa/software/graph.yaml` and leave
every other byte (design §7.4). It tries two ways and reports the diff each gives for five edits: a scalar
changed, a list item added to a flow list, a reviewer added, a reviewer removed, a node moved.

1. A round trip through the YAML library's node tree.
2. Edits made on the text, at the lines and columns the node tree gives.

Result ([the note](../../5-research/2026-12-08-graph-write-back-spike.md)): on the real file both ways changed only
the intended lines on all five edits (0 unintended lines) and wrote the same bytes. On nine hand-style variants of
the file (blank lines, a flush-left list, a two-line flow list, trailing spaces, CRLF and others) way 1 changed
1 to 508 lines the operator had not touched, with the encoder's indent at 2, and way 2 changed none.

**Slice 2 uses way 2**, edits made on the text at the lines and columns the node tree gives. Design §7.4 and §3.3
require that comments, blank lines, key order and quotes of untouched lines stay, and only way 2 meets that on
hand-written files. Slice 2 checks every result before it writes: `ParseGraph` accepts it, its data is the old data
plus the intended change, and the diff holds only the lines of the edit. When a check fails, or a block's start or
end cannot be found, the tool writes nothing and says why.

**Open decision, for a person:** when a node is moved or removed and a blank line sets a comment apart from it,
what does the tool do? (a) The comment stays where it is: it may end up above another node, or describe a node
that is gone. (b) The tool refuses the move or removal: the operator makes that edit by hand, a format rule of the
tool's own. (c) The comment moves or goes with the node: a comment that heads a group may be carried off or
deleted. The note measures (a) and (c) and does not choose.

## 9. Changing a graph

Not written yet: it follows the note of §8.

## 10. Deviations from the design doc

None found: way 2 keeps what design §7.4 lists on the files tried. Two limits, not proven deviations: the tool
refuses an edit, and writes nothing, when it cannot find a block's start or end on the text (no shape that does
this was measured), which sits beside design goal §3.1(2); and the open decision of §8 may end in a refusal (b).

## 11. The check by hand

The founder made the check of criterion 9 on 2026-12-08, at `odin` `36d7372`: `ygg graph software` on
`voluspa/software`, in light and in dark mode, in a desktop browser. The stages, gates, loops, reviewers and ways
back of the file were found on the map, and the map was judged good overall. Five things were hard to use. Each is
part of this spec now, and a task of the plan.

| What the check found | Where this spec answers | Task |
| --- | --- | --- |
| A realm picked in the realm preview seems to change nothing, and what the control is for is not clear. What changes is the checks box of the loop, which is out of sight on a wide map, and the title of the machine part | §3.6, the realm preview and its notice | GE-T18 |
| A picked box shows its attributes and does not say what the node or an attribute does | §3.6, the fields explain themselves; §3.8 | GE-T15, GE-T17 |
| A role's agent and model are a small note beside the role, not attributes of their own | §3.3 `roles`; §3.6, the rows of `role` | GE-T16, GE-T17 |
| `prompt` names a file that the page cannot show | §3.5 `api/prompt`; §3.6, the side panel | GE-T16, GE-T17 |
| `output` and each entry of `input` are names with no meaning beside them, and an input that is a node does not lead to that node | §3.6, the rows of `input` and `output`; §3.8 | GE-T15, GE-T17 |

The check also asked to change a value in the page. That is slice 2 (§9).

After the check the founder asked for two more things, and both are in §3.6:

| What the founder asked for | Why | Task |
| --- | --- | --- |
| A legend, opened by a button as the file is | The map is much easier to read once a person knows that a diamond is a gate | GE-T19 |
| Two levels, as in C4 diagrams: a frame such as `tasks` is one box, and a click opens what is inside | The whole graph is wide. A person goes from the overview to the detail and back | GE-T20 |

The founder made the second check on 2026-12-09, at `odin` `d5dceb9`, with the how-to
[See a graph](../../3-using/how-to/see-a-graph.md): `ygg graph software` on `voluspa/software`. The two levels
were judged to work as expected. The founder reported nothing on the fields, the prompt, the realm preview's
notice or the legend, and asked for two things. Both are in §3.6:

| What the founder asked for | Why | Task |
| --- | --- | --- |
| More boxes that open and close in the overview, one for each gate: `design`, `spec`, the UI and `plan` | Two closed frames leave the overview of `voluspa/software` at 22 boxes. One box for each point where a person decides is a good rule | GE-T23 |
| **Fit** that stays on | The overview fits at 85% and the details at 64%, so each move between them needed a second press on **Fit** | GE-T22 |

Not checked by a person yet: a screen reader, a browser other than the one used, and a window under about 790 px
wide (backlog B-279 and B-282). What the reviews of the build left open is backlog B-271 to B-291, and
B-298 to B-308 for tasks GE-T15 to GE-T20.

Criterion 18 is a third check by the founder, after GE-T23. Slice 1 is done when it passes.

During the third check, on 2026-12-09, the founder used the page of the watch slice on a live run and asked for
four things about the map's controls. All are in §3.6, with criteria 19 and 20:

| What the founder asked for | Why | Task |
| --- | --- | --- |
| **Fit** that looks pressed while it is on | The toggle worked, but nothing showed whether it was on | GE-T25 |
| **Overview** and **Details** as one button beside **Fit**, whose word follows whether every box is open | One button that does the move that changes something | GE-T25 |
| **Legend** and **File** on the map's row, at its left and right, and out of the top bar | The controls of the map belong with the map | GE-T25 |
| The wheel zooms, the drag moves the map, and no scroll bars | The wheel scrolled the map but did not zoom it; a second, sideways wheel already scrolls sideways | GE-T26 |

Criteria 19 and 20 are a fourth check by the founder, GE-T27, after GE-T26.

The founder made the fourth check on 2026-12-09, on odin#132 with a live run. The founder reported one thing: in a
window larger than the map, **Fit** stopped at 100% and left room unused. Fit now makes a small map larger, up to
the most the zoom has, 200% (odin#132). Nothing else was reported on criteria 19 and 20.

The founder counted the checks as passed on 2026-12-09: criterion 18 (the stages and Fit, which the third check used
and reported nothing against) and criteria 19 and 20 (after odin#132). Slice 1 is done. Slices 2 and 3 (change,
rearrange) are not specified yet: §9 waits for them.
