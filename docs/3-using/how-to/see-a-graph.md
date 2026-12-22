---
title: See a graph
status: draft
date: 2026-12-09
style: procedure
related: [../../2-engineering/specs/2026-12-08-graph-editor.md, ../operations/README.md, create-a-realm.md]
---

# See a graph

A graph pack tells a run which stages to go through, where a person approves, and which loops check the work. Its
`graph.yaml` is plain text, and a long file is hard to follow. The graph editor shows the file as a map. The page
says what each part of the graph does, and whether a run on this machine accepts the graph.

The graph editor only shows. It reads the pack, changes no file and does not touch git. You cannot change a graph
in the page yet: edit `graph.yaml` as before.

## 1. Start the graph editor

1. Go to the folder that holds your `factory.yaml`.
2. Run `ygg graph` in one of these three ways:

   ```zsh
   ygg graph software          # a pack by name, from the graphs folder of factory.yaml
   ygg graph ./my-pack         # a pack in a folder
   ygg graph                   # the list of the packs in the graphs folder
   ```

3. Open the address that the command prints, in a browser on the same machine. The address looks like
   `http://127.0.0.1:<port>/g/<key>/`.
4. To stop the graph editor, press Ctrl-C in the terminal.

Options and limits:

- A name needs a `graphs` section in `factory.yaml`. So does no argument. If there is no `graphs` section and no
  argument, the command refuses and says so.
- `--config <file>` names another `factory.yaml`.
- `--port <port>` picks the port. If you give no port, the command takes a free one.
- The command refuses a pack that holds no graph, as `ygg run --graph` does.

> **Caution:** The address holds a key. The key is for this machine and this run of the command only. Do not
> share the address. A later run makes a new key.

## 2. Read the overview

The top bar has these parts, from left to right:

- **Packs** opens the list of the packs.
- The name and the version of the open pack.
- **Realm preview** picks a realm (section 7). A line under the bar says what the preview is for.
- **Light**, **Dark** and **System** set the colours. The page follows the mode of your system until you choose.

The map goes from left to right, in the order of the file. A pack opens as an overview, at the start of the
map. The overview shows the whole order of the work before the detail. In the overview, two things are one box:

- **A stage.** The work up to each gate at the top level of the graph is one box: a closed stage. The stage starts
  at the node that the gate sends the work back to, and ends where the next stage starts. Its name is the gate's
  name without `-gate`. For `voluspa/software` the stages are `design`, `spec`, `ui` and `plan`, so the overview
  of that pack has seven boxes.
- **A frame.** Each `foreach`, `fanout` or loop at the top level that is in no stage is one box: a closed frame,
  such as `tasks`.

A closed stage has a plus sign, its name, the word `stage`, and how many nodes it holds and how many of them are
gates, such as `3 nodes: 1 gate`.

A closed frame has a plus sign, its name, its kind, and what it holds:

- A `foreach` or a `fanout` says how many nodes it holds, and how many of them are loops and gates, such as
  `7 nodes: 1 loop, 4 gates`.
- A loop says how many reviewers it has, such as `3 reviewers`.

The controls of the map are in one row above it:

- **Legend**, on the left, opens the legend (section 4).
- **−** and **+**, in the middle, change the scale. They also turn Fit off.
- **Fit** fits the whole map into its area and stays on: the map fits again after each change, such as a stage
  that opens or a panel that closes. A small map becomes larger, up to 200%. The button looks pressed while Fit
  is on. Press **Fit** again to stop. The page remembers if Fit is on.
- The level button is next to **Fit**. It says **Details** when a stage or a frame is closed: press it to open all
  of them. It says **Overview** when all of them are open: press it to close all of them.
- The scale, such as `100%`, comes after the level button.
- **File**, on the right, opens the side panel with the text of the graph file.

To move around the map:

- Turn the mouse wheel up or down to zoom in or out at the pointer. Each notch is one step of **+** or **−**. A
  trackpad zooms in smaller steps, and a pinch also zooms. The wheel turns Fit off.
- To scroll to the side, use a sideways wheel or hold Shift while you turn the wheel.
- To move the map in any direction, drag it with the mouse. A click without a move still picks a box.
- The map shows no scroll bars.

## 3. Open and close a stage or a frame

1. To open a closed stage, click it. With the keyboard, press Tab until the stage has the focus, then press
   Enter. The stage opens and the focus goes to its first node. The page picks nothing: a stage has no fields.
2. To close an open stage, press the button with the minus sign at the top left of its outline. The outline is a
   line of dashes and dots around the nodes of the stage.
3. To open a closed frame, click it, or press Enter when it has the focus. The frame opens and the page picks it.
4. To close an open frame, press the button with the minus sign on the caption of the frame.
5. To open or close all stages and frames, press the level button. It says **Details** or **Overview**.

What stays the same:

- If Fit is off, the scale stays the same when a stage or a frame opens or closes. Its left edge stays in its
  place on the screen. If Fit is on, the whole map fits again.
- If you close a stage while a node inside it is picked, the page picks nothing. If you close a frame while a node
  inside it is picked, the page picks the frame.
- An open stage shows all of its nodes, and a frame inside an open stage is always open. An open frame shows all
  of its inside. There are only two levels.
- A change of the realm keeps the open stages and frames open. Another pack starts as an overview.

## 4. Read the shapes

Press **Legend**. A panel opens at the top left of the map. It shows each shape and each line that the map draws,
with its name and one sentence. The map moves to the side, so the legend hides no box. Press **Legend** again to
close the panel. If the focus is in the panel, Escape closes it too. The page remembers if the legend is open.

| What you see | What it is |
| --- | --- |
| A box with a bold name and `role X` under it | An agent, or a reviewer, with the role it works in. |
| A box with a thinner edge, a lighter name and its kind under the name | A step that Odin does: `exec`, `grade`, `init`, `merge`, `pointer`, `publish` or `tasks`. The checks of a loop look the same. |
| A filled diamond with its name under it | A gate: a point where a person approves or rejects the work. |
| A solid frame called `<name> loop` | An open loop. Inside, from left to right: the implementer, the checks, and the reviewers. |
| A dashed frame called `<name> foreach over X` or `fanout over X` | An open `foreach` or `fanout`: it runs its body one time for each item of X. The body is inside. |
| One box with a plus sign and a second edge behind it | A closed frame (section 2). A dashed edge is a `foreach` or a `fanout`. A solid edge is a loop. |
| One box with a plus sign, a second edge behind it, a line of dashes and dots, and the word `stage` | A closed stage (section 2): the work up to a gate. |
| An outline of dashes and dots around a group of nodes, with a name and the word `stage` at its top left | An open stage. |
| A solid arrow, with `reviews`, `over` or `deviation from` | A reference from one node to another. |
| A solid arrow from the reviewers back to the implementer, with `up to 3 attempts` | The findings of the reviewers go back to the implementer. The number is the attempts of the loop. The arrow says `findings` when the graph gives no number. |
| A dashed arrow, `back to` or `reruns` | A way back: the work goes back to an earlier node. |
| A dotted arrow, with `(implied)` in its words | A link that the file does not write and the graph contract gives. |
| A box with a thick edge | The node that is picked. |

A node that reviews an earlier node is not in the row. The map draws it under the node that it reviews.

If a name is too long for its box, the box cuts it with an ellipsis. The whole name is in the fields.

## 5. Pick a node

1. Click a box. With the keyboard, press Tab until the box has the focus, then press Enter or Space.
2. Read the fields under the map.
3. To pick nothing, press Escape, or click empty space on the map.

The fields say what the node is and what each of its keys does.

- **The first line** has the id, the kind, and the lines of the file that the node spans. Under it, one sentence
  says what a node of this kind does.
- **Each key** that the file writes is a row: the key, its value, and one sentence that says what the key does.
  The rows are in the order of the file.
- **`role`** has rows of its own for what `factory.yaml` gives the role: `agent` and `model`, and `reasoning`,
  `images` and `inactivity` where they are set, and `options` as a map. If `factory.yaml` does not define the role, the row says so.
- **`input`** has one row for each entry. If an entry is an earlier node, the entry is a button: press it to pick
  that node. The row names the output of that node and says what that contract holds. If an entry is a built-in
  source, such as `brief` or `decisions`, the row says what the source gives.
- **`output`** says what the contract holds.
- **`prompt`** is a button (section 6).
- **Given by the contract, not written in the file** lists what the contract implies, such as the `attempts` of a
  loop.
- **A loop** also has a line with its checks.

The sentences about kinds, keys, sources and contracts come from Gungnir, which owns the graph contract. The page
writes its own words only about what it draws.

## 6. Read a prompt

1. Pick a node that has a `prompt` row: an agent, a reviewer or a loop.
2. Press the button in the `prompt` row. The side panel opens and shows the text of the prompt with line numbers,
   under the path of the prompt.
3. To go back to the graph file, press **Graph file** at the top of the side panel. The second button there has
   the path of the prompt that you opened last. Press it to show that prompt again.
4. To close the side panel, press **File** on the right of the map's row.

Notes:

- When the side panel shows the graph file, the lines of the picked node are marked and scrolled into view.
- If you pick another node while a prompt shows, the prompt stays. A pick does not open a closed side panel.
- If the graph editor cannot read a prompt, the side panel shows the reason. A prompt behind a symbolic link is
  not read.
- If you open another pack, the page forgets the prompt.
- A loop with `realm: leaf` has no prompt in the pack. Section 7 shows how to read its prompt.

## 7. Preview a realm

A loop with `realm: leaf` takes its checks and its implementer prompt from the realm of the leaf of each task. The
pack does not know which realm that is. The realm preview shows the graph with one realm.

1. Pick a realm in **Realm preview**. A notice appears under the top bar.
2. Read the notice. It names the realm. For each loop with `realm: leaf`, it gives the number and the names of the
   checks, such as `8 checks: static, unit, tdd, contract, deps, security, authz, integration`.
3. Press the button with the name of a loop in the notice. The page opens the frame that holds the loop, picks the
   loop, and moves the map to it.
4. Read the fields of the loop. The line with the checks names the checks of the realm.
5. Press the button in the `prompt` row to read the implementer prompt of that realm in the side panel.
6. To stop the preview, pick **None**.

What a realm changes and what it does not:

- With no realm picked, a loop with `realm: leaf` says that its checks and its prompt come from the realm of the
  leaf.
- If no loop of the graph has `realm: leaf`, the notice says that the preview changes only the machine part of the
  verdict (section 8).
- A change of the realm keeps your pick, your open frames, your scale and your place on the map.
- If the picker has no realm, a line says why: `factory.yaml` has no `realms` section, or the realms folder holds
  no realm.

## 8. Read the verdict

The verdict is under the fields. It has two parts. Each part says `accepted`, or `refused` with the text of the
check that refused, unchanged.

- **Contract.** What the checks of Gungnir say of the pack: the files of the pack, the schema of the graph, and
  the stage prompts that the graph names. If the contract refuses the graph, there is no map. The page shows the
  file and the refusal, and the machine part says that it was not checked.
- **This machine.** What the checks say that a run makes here before it starts: the limits of the pack and, in a
  git work tree, its commit state; that each prompt is in the pack and that `factory.yaml` defines each role; that
  a node that does work names a repo; the `sandbox` section that a `grade` node needs; the checks on the UI and
  `publish` nodes; and that the skills library has every skill that the graph names. With a realm picked, the
  part is called `This machine, with the realm <name>`. It then also checks the prompts of that realm, and that
  the realm offers a recipe for a leaf when a node takes its realm from the leaf.

Two accepted parts do not mean that a project accepts the graph. A run also checks what only a project or a run
has: its repos and leaves, the graph pin, the design input, acceptance, needs, the budget, the sandbox, the local
model and the agent of each role. The page says so under the verdict.

If a pack has a changed file that git tracks and that is not committed, the pack list shows the pack with a
refusal. The pack opens: you see its map, and the machine part is refused. A new file that git does not track is
not refused.

## 9. Edit the file and look again

1. Edit `graph.yaml`, a prompt or a realm in your editor.
2. Reload the page. The graph editor reads the pack, the list of packs and the realms again each time the page
   loads.
3. If you changed `factory.yaml`, stop the command and start it again. The graph editor reads `factory.yaml` one
   time, when it starts.

## 10. Watch a run

The page can show a run of Odin on the map of its pack. It only reads the run folder. It cannot approve, reject,
resume or stop a run. It serves this machine only.

1. Go to the project that holds the runs. Its runs are the folders of `.factory/runs/`.
2. Run `ygg graph` in one of these ways:

   ```zsh
   ygg graph                        # the project is the current folder
   ygg graph --project ~/my-app     # another project
   ygg graph --run <run id>         # open on one run
   ```

3. Open the address that the command prints. With `--run`, the address ends with `#run=<id>`, and the page opens
   on that run.

Notes on the command:

- With no argument, the command needs a `graphs` section in `factory.yaml` or a folder `.factory/runs`. Else it
  refuses.
- `--run` takes a run id, as `ygg view status` does. If the project has no such run, the command refuses.
- The page shows the pack that the run pinned. If the pack on disk changed since, a notice says so.

### The list of runs

When the project has runs, the list of the packs has a second list: the runs of the project. A run that runs is
first, then the runs that wait. Each entry has the run id, its graph and version, its state, and `live` when a
process holds the run. Press an entry to open the run. A folder that the page cannot read shows its error, and it
opens as the others do. A press on a pack leaves the run view.

### The top line

The top line gives these parts:

- The run id, its graph, and the state of the run: running, waiting for a person, paused, interrupted, unknown,
  failed or done. A line says why, such as the gate where the run waits.
- The time of the run. In brackets, the time that the run waited for a person, and the time it was stopped.
- The spend, with `about` before it when the figure is an estimate, and the time since the last event.
- `Stage: <name>, for <time>`, with the wait of that stage in brackets. If no stage holds the node that the run is
  at, the line says `Stage: <node id>`. A wait at a gate inside the tasks shows in the stage line of the tasks.
- The count of tasks: done, running, blocked and to do, of the total.
- When the page asks again (see below).

### Read the marks

Each box shows its state with a glyph and a word. The page never tells a state by colour alone. A closed frame and
a closed stage show the most urgent state of what they hold. The order is waiting, paused, failed, interrupted,
running.

| Glyph | State | What it means |
| --- | --- | --- |
| An open circle | `to do` | The run has not come to this yet. |
| A solid triangle | `running` | This runs now, and its time goes on. |
| A tick | `done` | This ended. |
| A cross | `failed` | This failed, and the run stopped. |
| Two bars | `paused` | The run is paused here. It goes on when it is resumed. |
| An hourglass | `waiting` | The run waits here for a person to decide. |
| Two arrows | `skipped` | The run passed over this: its `when` was false, or a task was given up. |
| A broken line | `interrupted` | The process that ran this stopped before it ended. |

After the state, a mark can say more, in this order:

1. `sent back N×`: a person sent the work back at a gate, or a node returned it, N times.
2. The time of the box.
3. The time that it waited for a person.
4. Other words, such as `attempt 2 of 3` for a loop, or `5 of 11` for a `foreach`.

When room is short, the page drops the wait first, then the time. A stage or a frame that is to do, with some of its
nodes done, adds `N of M done`. Then you can tell it from one that has not started. The legend has an entry for each
state (section 4).

### The tables in the side panel

- **Tasks.** One row for each task: its status (to do, running, done or blocked), its step, its attempt, its time,
  and why it is blocked. Press the task to show its states on the body of the `foreach`. With no task picked, the
  body shows the task that runs.
- **Items.** Pick a `fanout`. One row for each item: its state, attempt, time and note.
- **Runs of a node.** Pick a node. The panel lists its runs: attempt, start, time, result and note.
- **Running now.** One row for each session that runs: the task or item, the node, the role, the attempt, the time
  of the attempt, and the time of the task.
- **No place.** A name in the ledger that the page cannot put on the map is listed under the map, with its lines.
  The page drops no name.

If lines of the ledger do not parse, a notice gives their count. It says that the page leaves them out. Run
`ygg view metrics` to verify the ledger.

### A gate that waits

If the run waits at a gate, pick the gate. The side panel shows the text that a person reads there, with the name of
its file. The page shows the text and does not act on it: decide the gate with `ygg run approve` or `ygg run reject`, as
before.

### How often the page asks again

- While the run runs, the page asks every 3 seconds.
- While the run waits for a person, is paused or interrupted, or the page cannot tell, it asks every 15 seconds.
- While the run has failed, it also asks every 15 seconds, since `ygg run resume` can start it again.
- When the run is done, the page stops asking. The top line says so.
- The list of runs is asked again every 15 seconds while it shows.

Between two answers, the page counts each running time on, once a second, from its own clock. If an answer fails,
the page shows the error and keeps the last view.

### What the page does not show

- A transcript of a session.
- A log, such as the output of a check.
- The caps of the budget. The page shows the spend only.
- A file that a run keeps private: a `grade` folder, `grade.log`, the scenarios of a score, and `factory.env`.
- The pictures that a measured check keeps, and a judgement of a quiet stretch against the `inactivity` of a role.
  Backlog item B-311 holds these.

To watch your runs in one page, see [watch your runs](watch-your-runs.md).
