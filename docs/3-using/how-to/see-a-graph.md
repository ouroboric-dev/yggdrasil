---
title: See a graph
status: draft
date: 2026-12-08
style: procedure
related: [../../2-engineering/specs/2026-12-08-graph-editor.md, ../operations/README.md, create-a-realm.md]
---

# See a graph

A graph pack tells a run which stages to go through, where a person approves, and which loops check the work. Its
`graph.yaml` is plain text, and a long one is hard to follow. The graph editor shows it as a map, and says whether a run
on this machine would accept it.

The graph editor only shows. It reads the pack, changes no file and does not touch git. Changing a graph in the page
is not built yet: edit `graph.yaml` as before.

## 1. Start it

Run `ygg graph` from the folder that holds your `factory.yaml`. There are three ways:

```zsh
ygg graph software          # a pack by name, from the graphs folder of factory.yaml
ygg graph ./my-pack         # a pack in a folder
ygg graph                   # the list of the packs in the graphs folder
```

- A name needs a `graphs` section in `factory.yaml`. So does no argument. With no `graphs` section and no argument,
  the command is refused and says so.
- `--config <file>` names another `factory.yaml`.
- `--port <port>` picks the port. By default it takes a free one.
- A pack that holds no graph is refused, as `ygg run --graph` refuses it.

The command prints an address and keeps running. Open the address in a browser on the same machine. It looks like
`http://127.0.0.1:<port>/g/<key>/`.

The address holds a key. It is for this machine and this run of the command only. Do not share it. Stop the command
with Ctrl-C; a later run makes a new key.

## 2. Read the map

The top bar has the pack's name and version, a list of packs (**Packs**), a choice of realm (**Realm preview**), a button that opens the
graph file (**File**), and **Light**, **Dark** and **System** for the colours. The map follows the mode of your system
until you choose one.

The map goes from left to right, in the order of the file. A pack opens at 100%, at the start of the map. **Zoom out**
and **Zoom in** change the scale, and **Fit** fits the whole map into its area.

| What you see | What it is |
| --- | --- |
| A box with a bold name in a typewriter-style font and `role X` under it | An agent, with the role it works in. |
| A box with a thinner edge, a lighter name and its kind under the name | A step Odin does itself, such as `exec`, `publish`, `tasks`, `merge` or `grade`. |
| A filled diamond with its name under it | A gate: a point where a person approves. |
| A solid frame called `<name> loop` | A loop. Inside, from left to right: the implementer, the checks, and the reviewers. |
| A dashed frame called `<name> foreach over X` or `fanout over X` | A node that runs its body once for each item of X. The body is inside. |
| A solid arrow, with `reviews`, `over` or `deviation from` | A reference from one node to another. |
| A solid arrow from the reviewers back to the implementer, with `up to 3 attempts` | The findings of the reviewers sent back to the implementer. The number is the loop's attempts: `up to 1 attempt` for one, and `findings` when the graph gives no number. |
| A dashed arrow, `back to` or `reruns` | A way back: the graph goes back to an earlier node. |
| A dotted arrow, with `(implied)` in its words | A way back or a link that the file does not write and the graph contract sets. |

A node that reviews an earlier node is not in the row. It is drawn under the node it reviews.

A reviewer's box shows the id the file gives it. A name too long for its box is cut with an ellipsis; the whole name
is in the box's title and in the fields.

## 3. Pick a node

Click a box, or Tab to it and press Enter or Space. The box gets a thick edge, and the fields appear under the map:

- the id, the kind, and the lines of the file the node spans;
- each key the file writes for it, with its value, in the file's order;
- under **Given by the contract, not written in the file**, what the contract implies, such as the `attempts` of a loop;
- for a role, the agent and the model that `factory.yaml` gives it, or that it defines no such role;
- for a loop, its checks.

Open **File** to see the text of `graph.yaml` with line numbers. When the file is open, the lines of the picked node
are marked and scrolled into view. Picking a node does not open a closed file. Escape, or a click on empty space of the map,
picks nothing.

The loop's checks come from the leaf's realm. Pick a realm in **Realm preview** to see its checks; with none, the
loop says the checks come from the leaf's realm. Changing the realm keeps your pick, your scale and your place on the
map.

## 4. Read the verdict

The verdict is under the map. It has two parts. Each says `accepted`, or `refused` with the text of the check that
refused, unchanged.

- **Contract.** What the checks of Gungnir say of the pack: the pack's files, the graph's schema, and the stage
  prompts it names. If the contract refuses the graph, there is no map. The page shows the file and the refusal, and
  the machine part says it was not checked.
- **This machine.** What the checks a run makes before it starts say here: the pack's limits and, in a git work tree,
  its commit state; that each prompt is in the pack and that `factory.yaml` defines each role; that a node that does
  work names a repo; the `sandbox` section a `grade` node needs; the checks on the UI and `publish` nodes; and that
  the skills library has every skill the graph names. With a realm picked in **Realm preview**, the part is called
  `This machine, with the realm <name>` and also checks that realm's prompts, and that it offers a recipe for a leaf
  when a node takes its realm from the leaf.

Two accepted parts do not mean a project accepts the graph. A run also checks what only a project or a run has: its
repos and leaves, the graph pin, the design input, acceptance, needs, the budget, the sandbox, the local model and the
agent of each role. The page says so under the verdict.

A pack with a changed file that is tracked by git but not committed is listed with a refusal in the pack list, and it
still opens: you see its map with the machine part refused. A new file that git does not track is not refused.

## 5. After you edit the file

The editor reads the pack again each time the page loads it. Edit `graph.yaml`, then reload the page.
