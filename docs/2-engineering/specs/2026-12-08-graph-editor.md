---
title: Graph editor spec
status: draft
date: 2026-12-08
related: [../../1-product/design/2026-12-08-graph-editor-design.md, 2026-10-11-yggdrasil-v0-spec.md, ../plans/2026-12-08-graph-editor-see/plan.md, https://github.com/ouroboric-dev/ouroboric/blob/main/docs/7-branding/identity/README.md]
style: spec
---

# Graph editor spec

The engineering spec of the [graph editor design doc](../../1-product/design/2026-12-08-graph-editor-design.md).
This version specifies slice 1, **see**: the command, the documents, the server and the page that draw a graph
pack and say whether a run accepts it. Slices 2 and 3 (change, rearrange) add §9 after the spike of §8.

## 1. Summary

`ygg graph` serves a page on `127.0.0.1` that draws a graph pack as a map, shows its `graph.yaml` beside the map,
and shows a verdict. Three parts, each depending only on the one before it: the **model** builds two typed
documents from a pack; the **server** serves them as JSON; the **page** draws them. The documents are contracts
in Gungnir. The page reads nothing but the server's routes, so another client can replace it.

## 2. Components

| Part | Where | Depends on |
| --- | --- | --- |
| The documents | `gungnir/schema`: `graph_view.go`, `graph-view.schema.json`, `graph-store.schema.json` | nothing new |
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
of a gate, `reviews` of a fanout whose body holds a review node.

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
| `roles` | list | each `name`, `agent`, `model`, from `factory.yaml`, sorted by name |
| `realms` | list | each `name`, `version`, `checks`: the check ladder of the realm's recipe, in order. Empty with no `realms` section |

### 3.4 The verdict

`schema.GraphVerdict`: `contract` and `machine`, each `{ok, refusal}`, and `realm`, the preview realm's name or
empty. `refusal` is the text of the check that refused, unchanged. `machine` is absent when `contract.ok` is false.

**The contract part**, in this order, stopping at the first refusal:

1. `schema.LoadPack(dir)`.
2. `schema.ParseGraph(path, data)`.
3. `Graph.CheckPrompts(dir)`.

**The machine part**, in this order, stopping at the first refusal:

1. `realm.Load(dir)`: the pack's limits, and in a git work tree its commit state.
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

- Every answer of the two `api` routes validates against its schema; a test checks it. The server checks it too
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
- The server listens on `127.0.0.1` only and answers only its own two host names, as `ygg review`. It sets
  `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, `Cache-Control: no-store` and
  `Cross-Origin-Resource-Policy: same-origin` on every answer. Every method but `GET` is `405` with `Allow: GET`,
  `HEAD` and `OPTIONS` too, as `ygg review`.
- The page's content security policy: `default-src 'none'`; `script-src`, `style-src`, `font-src` and `img-src`
  the `a/` route; `connect-src` the `api/` route; `base-uri 'none'`; `form-action 'none'`; `frame-ancestors
  'none'`.
- Slice 1 has no route that writes.

### 3.6 The page

Files in `page/`: `page.html`, `page.css`, `tokens.css`, `page.js`, `layout.js`, `fonts/`, `logo/`.

- **`layout.js`** holds the layout and nothing of the browser: `layout(view)` takes a `ygg.graph-view/v1`
  document and returns `{width, height, boxes, arrows}`. A box is `{id, kind, x, y, w, h, parent}`. An arrow is
  `{from, to, kind, implied, points}`. It is a plain script that sets `globalThis.YggLayout`, so a test runs it in
  Node where Node is installed, as `uireview`'s tests do. Coordinates are whole numbers from the map's top left
  corner. A top-level box has the `parent` `""`. A loop has three more boxes, `<loop>#implementer`,
  `<loop>#checks` and `<loop>#reviewers`, of the kinds `implementer`, `checks` and `reviewers`; a reviewer's
  `parent` is `<loop>#reviewers`. A box is 176 by 48 and a gate 28 by 28, so the page cuts a long id to fit.
- **The map** (design §5.2) is drawn as SVG from that result. Top-level nodes go left to right in order. A node
  with `reviews` sits under the node it reviews. A `foreach` or `fanout` is a dashed frame around its body. A loop
  is a frame that holds, left to right, the implementer, the checks and the reviewers, with an arrow from the
  reviewers back to the implementer labelled with the attempts. `back_to`, `reruns`, `reviews`, `over` and
  `deviation_from` are arrows; `from` and `input` are labels in the fields. An implied arrow is marked.
- **Picking** a node or a reviewer shows its `fields` and `implied` under the map, read-only in slice 1, with a
  role's agent and model from the store, and scrolls the file panel to its lines.
- **The file panel** shows `text` with line numbers. A toggle in the top bar opens and closes it; closed, the map
  has the full width.
- **The verdict line** shows each part: accepted, or the refusal. With a contract refusal there is no map: the
  page shows the file and the refusal.
- **The realm preview** is a picker of the store's realms. With a realm picked, a loop with `realm: leaf` shows
  that realm's checks; with none, it says the checks come from the leaf's realm.
- **Text from a pack is never markup.** The page writes every id, value and refusal as text.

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

## 5. Security considerations

- The key is in the address. The command says to give it to nobody.
- The server reads the folders `factory.yaml` names and the pack it was given. It writes nothing in slice 1.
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
