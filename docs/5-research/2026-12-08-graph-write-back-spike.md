---
title: Graph write-back spike
status: draft
date: 2026-12-08
related: [../2-engineering/specs/2026-12-08-graph-editor.md, ../1-product/design/2026-12-08-graph-editor-design.md]
style: research
---

# Graph write-back spike

Task GE-T02 of the graph editor. It answers spec §8: which way of writing `voluspa/software/graph.yaml`
back changes only the lines the operator touched. The editor fails its purpose if a save loses a comment,
a blank line, moves a key or changes a quote (design §7.4, anti-goals §3.3).

## What was tried

Two ways, on a copy of the real file (239 lines, 22 nodes at the top level, one `foreach`, one `fanout`,
a loop with three reviewers, long comment blocks, flow lists such as `input: [brief, decisions, rejection, date]`).

1. **Node tree.** Decode into a `yaml.Node` with `go.yaml.in/yaml/v3` (v3.0.5), change the tree, encode it.
2. **Text edits.** Read the line and column of each node from the node tree, change the text at that
   place, and write the other lines as they were.

Five edits, on real targets:

1. A scalar: `max_turns: 30` becomes `25` on the node `design`.
2. A flow-list item: `earlier_ui` added to `input: [...]` of the node `design`.
3. A reviewer added: a copy of `simplicity` under the id `security` (same prompt file), after `quality`.
   A sixth run, 3f, adds the same reviewer built fresh, not copied.
4. A reviewer removed: `simplicity`.
5. A node moved one place: `plan-docs` and `reuse-docs` swapped. `schema.ParseGraph` accepts this swap.

The real file is tidy: no blank lines, no trailing spaces, comments with one space. The tool's main input is
not tidy. People write these files by hand (design §3.2, §5.3), so the same edits were also run on nine
variants of the file, made by a program from the real one (ten inputs with the real file):

- `orig`: the real file (not a variant).
- `hard`: one blank line, a double-quoted scalar, extra spaces before a line comment.
- `blank-above`: a blank line above each top-level node (above its comment, if it has one), 21 of them.
- `blank-between`: a blank line between each top-level node's comment and the node.
- `flush`: the top-level list flush with `nodes:`.
- `flow-2-lines`: the `design` input list on two lines.
- `trailing-spaces`: two spaces after `max_turns: 30` and after the closing `]` of the `design` input.
- `crlf`: CRLF line ends. `no-last-newline`: no newline at the end. `doc-start`: a `---` first line.

Every result was parsed with `schema.ParseGraph`. "Changed lines" is what `diff` shows as removed plus added,
so one changed value counts 2. "Unintended" is the changed lines minus the lines the edit means to change
(0 for no edit, 2, 2, 8, 8, 8 for edits 1 to 5; edit 3f is 8).
Edits 6 and 7 probe a comment set apart from its node; they are in "What a move or a removal does not do cleanly".

## Results

Unintended changed lines. Way 1 uses encoder indent 2. Way 2 uses the move that keeps the gap between the two
nodes (the first version refused some moves; see below).

| Input | Way 1, no edit | Way 1, edits 1 to 5 | Way 2, no edit | Way 2, edits 1 to 5 |
| --- | --- | --- | --- | --- |
| `orig` | 0 | 0, 0, 0, 0, 0 | 0 | 0, 0, 0, 0, 0 |
| `hard` | 3 | 3, 3, 3, 3, 3 | 0 | 0, 0, 0, 0, 0 |
| `blank-above` | 21 | 21, 21, 21, 21, 21 | 0 | 0, 0, 0, 0, 0 |
| `blank-between` | 40 | 40, 40, 40, 40, 40 | 0 | 0, 0, 0, 0, 0 |
| `flush` | 442 | 440, 440, 442, 426, 434 | 0 | 0, 0, 0, 0, 0 |
| `flow-2-lines` | 3 | 3, 1, 3, 3, 3 | 0 | 0, 0, 0, 0, 0 |
| `trailing-spaces` | 4 | 2, 2, 4, 4, 4 | 0 | 0, 0, 0, 0, 0 |
| `crlf` | 508 | 506, 506, 508, 492, 500 | 0 | 0, 0, 0, 0, 0 |
| `no-last-newline` | 2 | 2, 2, 2, 2, 2 | 0 | 0, 0, 0, 0, 0 |
| `doc-start` | 1 | 1, 1, 1, 1, 1 | 0 | 0, 0, 0, 0, 0 |

- The fresh reviewer (3f) gave the same numbers as the copied one (3) on all ten inputs, in both ways. For way 1
  the new node must be given flow style on `input` and `skills`; I set it. Without that they print as block
  lists. That was not measured.
- Every output, and every input, is accepted by `ParseGraph`. The one exception is two moves that the first
  version of way 2 refused to write (below).
- For way 2, the decoded data of every output equals the decoded data of way 1's output for the same edit.
- With the default encoder indent of 4 and no edit, way 1 changes 442 lines of the real file, and 432 to 508 on the
  ten inputs (`flush` the least, `crlf` the most).
- The two ways wrote byte-identical files on the real file, for all five edits.

What each unintended line is, in way 1:

- `hard`: the blank line is dropped (1 line), the spaces before the comment shrink (2 lines: removed, added).
- `blank-above`: all 21 blank lines are dropped.
- `blank-between`: the comment above each node moves inside the node, under `- id:`, and is re-indented. This
  moves a comment: a different kind of change from a lost blank line.
- `flush`: every line is re-indented. `crlf`: all 239 lines are removed (the CR is lost) and 269 are added, 508 in
  all. The 30 extra lines are blank lines the library puts inside the comment blocks.
- `flow-2-lines`: the list is joined on one line. `trailing-spaces`: the spaces are stripped.
- `no-last-newline`: a newline is added. `doc-start`: the `---` line is dropped.

## The diffs on the real file

The two ways wrote the same bytes here, so each diff below is that of both ways. They were produced by
`diff -u orig/in.yaml orig/way1-indent-2-editN.yaml`, and `cmp` of that file with `orig/way2-strict-move-editN.yaml`
found no difference.

### Way 1, round trip with no edit

With the encoder's indent set to 2 (`SetIndent(2)`), the output is byte-identical to the file. The diff is
empty. The file's block lists sit two columns inside their key (`nodes:` then a `- id:` line two columns in),
and the library at indent 2 writes them the same way. At indent 4 the diff is one hunk of 442 changed lines,
all re-indentation:

```diff
@@ -16,224 +16,224 @@
 version: 0.1.0
 schema: 2
 nodes:
-  - id: design
-    kind: agent
-    role: planner
+    - id: design
+      kind: agent
+      role: planner
 ... (436 changed lines left out of 442)
```

### Edit 1: scalar (way 1 and way 2)

```diff
@@ -23,7 +23,7 @@
     scratch: true
     input: [brief, decisions, rejection, date]
     output: ygg.design/v1
-    max_turns: 30
+    max_turns: 25
     timeout: 20m
   - id: design-gate
     kind: gate
```

### Edit 2: flow-list item (way 1 and way 2)

```diff
@@ -21,7 +21,7 @@
     role: planner
     prompt: prompts/design.md
     scratch: true
-    input: [brief, decisions, rejection, date]
+    input: [brief, decisions, rejection, date, earlier_ui]
     output: ygg.design/v1
     max_turns: 30
     timeout: 20m
```

### Edit 3: reviewer added (way 1 and way 2)

```diff
@@ -197,6 +197,14 @@
             output: ygg.review/v1
             max_turns: 20
             timeout: 10m
+          - id: security
+            role: reviewer
+            prompt: prompts/reviewer-simplicity.md
+            input: [task, change, open_findings, check_results, rejection]
+            output: ygg.review/v1
+            skills: [ponytail-review]
+            max_turns: 20
+            timeout: 10m
       - id: feature-gate
         kind: gate
         gate: feature
```

### Edit 4: reviewer removed (way 1 and way 2)

```diff
@@ -182,14 +182,6 @@
             output: ygg.review/v1
             max_turns: 20
             timeout: 10m
-          - id: simplicity
-            role: reviewer
-            prompt: prompts/reviewer-simplicity.md
-            input: [task, change, open_findings, check_results, rejection]
-            output: ygg.review/v1
-            skills: [ponytail-review]
-            max_turns: 20
-            timeout: 10m
           - id: quality
             role: reviewer
             prompt: prompts/reviewer-quality.md
```

### Edit 5: node moved (way 1 and way 2)

```diff
@@ -141,14 +141,14 @@
     skills: [ponytail-review]
     max_turns: 15
     timeout: 10m
-  - id: plan-docs
-    kind: publish
-    from: plan
-    to: docs
   - id: reuse-docs
     kind: publish
     from: reuse-review
     to: docs
+  - id: plan-docs
+    kind: publish
+    from: plan
+    to: docs
   - id: ready
     kind: tasks
     from: plan
```

## The diffs on a hand-written file

Way 1, edit 1 (`max_turns` 30 to 25), on `hard`: `hard/in.yaml` against `hard/way1-indent-2-edit1.yaml`. The
edit is 2 lines; the other 3 are not meant. Way 2 on the same file gives the edit-1 diff above and nothing else.

```diff
@@ -23,9 +23,8 @@
     scratch: true
     input: [brief, decisions, rejection, date]
     output: ygg.design/v1
-    max_turns: 30
+    max_turns: 25
     timeout: 20m
-
   - id: design-gate
     kind: gate
     gate: design
@@ -54,7 +53,7 @@
     # F2: the rehearsal's conformance reviewer ran out its 10-minute session on a ~62 KB review.
     timeout: 20m
   - id: spec-gate
-    kind: gate   # the gate  
+    kind: gate # the gate  
     gate: spec
     reruns: spec
     deviation_from: conformance
```

The quote on `prompt: "prompts/spec.md"` was kept by the library.

## Way 2: how it works, and where it needs more

A node has a start line and column but no end. The program found the end of a block as the last line of its
last descendant, and the start as the first line of the comment lines right above the node. For a flow list it
found the `]` by counting from the last item's column and length. A new block's indent came from a sibling's
`-` column. The numbers above need none of this to be true of the whole file, only of the edited nodes.

| Edit | What the program did |
| --- | --- |
| 1 | Replaced the value at its column on one line. |
| 2 | Inserted `, earlier_ui` before the `]`. It kept a two-line list as two lines. |
| 3 | Copied the lines of `simplicity`, changed the id on the first, inserted them after the last line of `quality`. |
| 3f | Wrote the eight lines of the new reviewer at the sibling's indent. |
| 4 | Removed the lines of `simplicity`. |
| 5 | Exchanged the two line ranges, and kept the lines between them where they are. |

### Where way 2 failed first

My first move code refused when there was a gap between the two nodes. On `blank-above` it wrote nothing for
edit 5 (and for the swap of `ui-gate` and `ui-docs`):

```text
blank-above | 2 | 5 | NO OUTPUT: gap between nodes (lines 162 to 162)
```

That was a guard I had written, not a limit of the text. The fix is to keep the lines between the two ranges
(the gap) where they are, and exchange only the two blocks. With it, edit 5 gave 8 changed lines and 0 unintended
on all ten inputs. It takes a few more lines of code.

### What a move or a removal does not do cleanly

The swap of `ui-gate` and `ui-docs` (edit 6) and the removal of `ui-gate` (edit 7) were run on `orig`,
`blank-above` and `blank-between`. In `orig` the three-line comment above `ui-gate` is part of its block, and
moves or goes with it, in both ways.

- In `blank-above`, the swap changed 10 lines in way 2 and 29 in way 1. The 2 extra lines of way 2 are the blank
  lines, which stay in their places (the diff shows them as moved).
- In `blank-between` a blank line separates the comment from `ui-gate`. Way 1 pushes the comment inside the
  node, so it moves or goes with the node (swap 48 changed lines, removal 40, mostly its own 40). Way 2 as
  first written treats the comment as free text: the swap leaves it where it was, above `ui-docs` (8 lines), and
  the removal leaves it, now above the next node (4 lines).
- Option c below (a comment directly above a node, set apart by blank lines only, belongs to it) was tried on the
  text. It is one branch of one function, about a dozen lines. On `orig`, `blank-above` and `blank-between` the swap
  carried the comment and the removal took it, with 8 changed lines each (`blank-between`), and `ParseGraph`
  accepted every output. It was not run on other shapes.

### Not tried

- A multi-line block scalar, a quoted last item in a flow list, anchors or tags in the edited nodes.
- A flow list that does not fit the pattern "last item, then `]`" (a trailing comma, a comment before `]`).
- Moving a node into another body or out of it. Design §5.3 says the page does not do that.
- A comment between two reviewers when a reviewer is removed or added.
- Option b of the open decision (a refusal needs no program to measure).
- A comment attached to the end of a block (the foot of a node).

## Surprises

- Way 1 at indent 2 reproduces the real file exactly. That makes the empty round trip look safe. It is a
  property of this file. Each of the nine variants I tried broke it.
- One blank line is enough for a diff in a save that did not touch it.
- With a blank line between a comment and its node, way 1 moves the comment into the node.
- A flush-left list, or CRLF, rewrites the whole file in way 1.
- My first move code refused on a gap, which I took at first for a limit of way 2.
- Long lines were not re-wrapped. Quotes were kept. The last newline was kept (until the file lacked one).

## Recommendation

Slice 2 uses **way 2, edits made on the text** at the lines and columns the node tree gives.

Why. Design §7.4 says comments, blank lines, key order, quoting and flow lists stay as they were, and §3.3 calls a
save that changes lines the operator did not touch a failure, even if it runs. On the real file the two ways
tie. On every hand-written variant, way 1 changes lines the operator did not touch (1 to 508 on the nine
variants), and way 2 changed none. Hand-written files are the tool's main input, so the tie on the real file does
not decide it.

Why not "way 1, with a check that refuses a file whose round trip differs". That check makes a format rule of
the tool's own: one blank line, one aligned comment or a two-line flow list would lock the operator out of a
graph that `ygg run` accepts. The other behaviour, show the diff and ask, is the noisy save with a consent step.
Way 2 needs neither.

What way 2 needs in slice 2:

1. **Code for each edit kind.** The spike has five (the scalar, the flow-list item, the reviewer, the removal and
   the move). Each new kind of edit (a new node, a node in another body) needs its own
   text edit and its own test. A new block takes its indent from a sibling and its flow style from the tool.
2. **The gap-aware move** above, so a move across blank lines works.
3. **A check on every result, before the write.** Parse it with `ParseGraph`. Decode it and compare the data with
   the old data plus the intended change. Check that the diff against the file as read holds only the lines of
   the edit. If a check fails, the tool writes nothing and says which check failed.
4. **Tests on hand-written files.** The nine variants of this note are the first set: each edit on each, with
   its expected diff (CRLF and `---` lines too).

The limit of way 2: it must find the start and the end of a block on the text. For the shapes in "Not tried" it
may not, and the tool then refuses that edit (it never guesses), says so, and leaves the file as it was.

### Open decision

A comment set apart from its node by a blank line: is it the node's comment? The file does not say, and the
tool cannot know: the comment above `ui-outline` in the real file describes three nodes, not one. The question
arises when the operator moves the node and when the operator removes it. A person decides which of three
behaviours the tool has. The note does not choose.

- **a. The comment stays where it is** (way 2 as first written). Nothing is refused and nothing is lost. After a
  move the comment may sit above another node. After a removal it stays above the next node and describes a
  node that is gone. The operator sees this in the diff before the write.
- **b. The tool refuses the move or the removal** and says why. Nothing can go wrong in the file, but it is a format
  rule of the tool's own on a file `ygg run` accepts: the operator must make that edit by hand. It is the same
  kind of rule as the check this note holds against way 1, at the scope of one edit.
- **c. The comment moves with the node, and goes with it on removal.** It costs that dozen lines and a wrong
  guess: a comment that heads a group, set apart by a blank line, is carried off by one node, or deleted with it.
  A deleted comment is a lost comment (design §3.3). The diff before the write shows it.

## Appendix: commands

The programs are in a scratch folder and are not committed. `main.go` holds the two ways, the nine variants,
the five edits, edit 3f, the swap of `ui-gate` (6) and the removal of `ui-gate` (7), with option c as 6c and 7c.
`go.mod` points at the local `gungnir` source with a `replace` directive. The program writes to the folder it is
given, here `$OUT`: `$OUT/<variant>/in.yaml`, `$OUT/<variant>/way<N>-...-edit<E>.yaml` and the table on stdout.

```text
cp voluspa/software/graph.yaml orig.yaml
OUT=$(mktemp -d)
go run . "$OUT" > "$OUT/results.txt"    # one line per variant, way and edit
diff -u "$OUT/hard/in.yaml" "$OUT/hard/way1-indent-2-edit1.yaml"
cmp "$OUT/orig/way1-indent-2-edit1.yaml" "$OUT/orig/way2-strict-move-edit1.yaml"
```
