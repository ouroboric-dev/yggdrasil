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
moves a key or changes a quote (design §7.4, anti-goals §3.3).

## What was tried

Two ways, on a copy of the real file (239 lines, 22 nodes at the top level, one `foreach`, one `fanout`,
a loop with three reviewers, long comment blocks, flow lists such as `input: [brief, decisions, rejection, date]`).

1. **Node tree.** Decode into a `yaml.Node` with `go.yaml.in/yaml/v3` (v3.0.5), change the tree, encode it.
2. **Text edits.** Read the line and column of each node from the node tree, change the text at that
   place, and write the rest of the lines as they were.

Five edits, on real targets:

1. A scalar: `max_turns: 30` becomes `25` on the node `design`.
2. A flow-list item: `earlier_ui` added to `input: [...]` of the node `design`.
3. A reviewer added: a copy of `simplicity` under the id `security` (same prompt file), after `quality`.
4. A reviewer removed: `simplicity`.
5. A node moved one place: `plan-docs` and `reuse-docs` swapped. `schema.ParseGraph` accepts this swap.

Every result was parsed with `schema.ParseGraph`. All twelve results below are accepted, and so is the
original. "Unintended" means a changed line that the edit did not mean to change.

## Results

| Way | Edit | Changed lines | Unintended |
| --- | --- | --- | --- |
| 1 | no edit, indent 2 | 0 | 0 |
| 1 | no edit, indent 4 (the default) | 442 | 442 |
| 1 | 1 scalar | 2 | 0 |
| 1 | 2 flow-list item | 2 | 0 |
| 1 | 3 reviewer added | 8 | 0 |
| 1 | 4 reviewer removed | 8 | 0 |
| 1 | 5 node moved | 8 | 0 |
| 2 | 1 to 5 | 2, 2, 8, 8, 8 | 0 |

The two ways wrote byte-identical files for all five edits (`cmp` found no difference). So the diffs
below are the same for both ways. They are shown once under each way, as the brief asks.

## Way 1: the node tree

### Round trip with no edit

With the encoder's indent set to 2 (`SetIndent(2)`), the output is byte-identical to the file. This includes
the comments, the flow lists, the quotes, the key order, the long lines and the last newline. The diff is empty.

The default indent is 4. With `SetIndent(4)` the diff is 442 changed lines, all re-indentation, so the
indent must be 2. The file's block lists sit two columns inside their key (`nodes:` then a `- id:` line two columns in), and
the library at indent 2 writes them the same way.

```text
$ diff orig.yaml w1-noedit-i2.yaml
$
$ diff orig.yaml w1-noedit-i4.yaml | grep -c '^[<>]'
442
```

The first hunk of the indent 4 diff, to show its kind (the diff is one hunk):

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

### Edit 1: scalar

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

Unintended changed lines: 0.

### Edit 2: flow-list item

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

Unintended changed lines: 0. The list stays a flow list.

### Edit 3: reviewer added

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

Unintended changed lines: 0. The new node is a copy of the tree, so it has no indent to get wrong.

### Edit 4: reviewer removed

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

Unintended changed lines: 0.

### Edit 5: node moved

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

Unintended changed lines: 0. A swap of two neighbours is accepted by `ParseGraph`; no refusal to show.

### Comments move with their node

The two swapped nodes above carry no comments. A second probe swapped `ui-gate` (which has a three-line
comment above it) and `ui-docs`. The comment moved with `ui-gate`, and no other line changed. `ParseGraph`
accepted it.

### Where way 1 does change other lines

The real file has no blank lines, no trailing spaces and no oddly spaced comments, so the clean round trip
is a property of this file. A probe with one blank line, a double-quoted scalar and a comment with extra spaces
before it showed:

```diff
@@ -25,7 +25,6 @@
     max_turns: 30
     timeout: 20m
-
   - id: design-gate
@@ -54,7 +53,7 @@
-    kind: gate   # the gate  
+    kind: gate # the gate  
     gate: spec
```

- A blank line is lost.
- The spaces before a line comment shrink to one.
- The double quote on `prompt: "prompts/spec.md"` was kept, so quotes are safe.

The file's own comments say a person edits it, so a blank line may appear later. Way 1 would remove it on
the next save, and that save would show up as an unintended line.

## Way 2: text edits at the lines and columns of the node tree

A node has a start line and column but no end. The program found the end of a block as the last line of
its last descendant, and the start as the first line of its head comment. For a flow list it found the `]`
by counting from the last item's column and length.

All five results are byte-identical to way 1's, so the diffs are as above. Each result was written, parsed
with `schema.ParseGraph` and accepted. The changed-line counts are 2, 2, 8, 8 and 8, with 0 unintended.

| Edit | What the program did |
| --- | --- |
| 1 | Replaced the value at its column on one line. |
| 2 | Inserted `, earlier_ui` before the `]`. |
| 3 | Copied the lines of `simplicity`, changed the id on the first, inserted them after the last line of `quality`. |
| 4 | Removed the lines of `simplicity`. |
| 5 | Exchanged the two line ranges. |

Way 2 diffs, in the same order:

```diff
@@ -23,7 +23,7 @@
-    max_turns: 30
+    max_turns: 25
@@ -21,7 +21,7 @@
-    input: [brief, decisions, rejection, date]
+    input: [brief, decisions, rejection, date, earlier_ui]
@@ -197,6 +197,14 @@
+          - id: security
+            role: reviewer
+            prompt: prompts/reviewer-simplicity.md
+            input: [task, change, open_findings, check_results, rejection]
+            output: ygg.review/v1
+            skills: [ponytail-review]
+            max_turns: 20
+            timeout: 10m
@@ -182,14 +182,6 @@
-          - id: simplicity
-          ... (7 lines of the removed block, as in way 1 edit 4, left out)
@@ -141,14 +141,14 @@
-  - id: plan-docs
-  ... (3 lines, as in way 1 edit 5, left out)
```

The context lines are left out of this block. They are the same as in way 1, and `cmp` shows the files
are byte-identical.

What way 2 needs that way 1 does not:

- It must work out the end of a block, the start of a head comment, and where a flow list closes.
- A new block must be indented by hand. The copy in edit 3 had the right indent only because it was copied
  from a sibling at the same depth.
- A flow list that is long or spans lines needs more code. The spike did not try one.
- It has more cases to test, and a bug in them gives an unintended change in the file.

## Surprises

- Way 1 at indent 2 reproduces this file exactly. The expectation was a handful of changed lines.
- The default indent of 4 is the whole problem for way 1 on this file: 442 lines.
- Comments followed the right node in both probes, also the long ones above a node.
- Long lines were not re-wrapped. The last newline was kept. Quotes were kept.
- Blank lines and the spacing before a line comment are lost. The real file has neither, today.
- The scratch programs are not committed; the commands are in the appendix.

## Recommendation

Slice 2 uses **way 1, the node tree, with the encoder's indent set to 2**. It gives 0 unintended lines on the
five edits and on the empty round trip, it writes new blocks with correct indent without extra code, and it
needs the least code to test.

Way 1 still needs:

1. **A check before any change is written.** Round-trip the file as read, with indent 2, and compare the bytes.
   If they differ (for example a blank line was added by hand), the editor says so and does not save, or shows
   the diff the save would make and asks. This keeps "leave every other byte" a checked claim, not a hope.
2. **A check after each edit.** Parse the result with `schema.ParseGraph`, and show the diff of the file to
   the operator before the write. The diff must hold only the lines of the edit.
3. **A test with the real file.** The five edits of this note, each with its expected diff, run in the test
   suite. A test with a blank line, a quote and a spaced comment, which states what is lost, is a second one.
4. **No reindent code.** None of the five edits needs to reindent text. If a later edit does, for example
   moving a node into the `foreach` body from the top level, the tree handles it, but a test must prove it.

Way 2 is the fallback, if the check in 1 fails often. Its block-end and flow-list code is the cost.

## Appendix: commands

The programs are in a scratch folder and are not committed. `main.go` decodes with `yaml.Unmarshal` into a
`yaml.Node`, encodes with `yaml.NewEncoder` and `SetIndent`, and holds the five edits for both ways.
`probe.go` and `probe2.go` hold the two probes. A Go module with a `replace` directive points at the local
`gungnir` source.

```text
cp voluspa/software/graph.yaml orig.yaml
go run .                  # writes w1-*.yaml and w2-*.yaml, prints one ParseGraph line each
go run . probe            # swaps ui-gate and ui-docs
go run . probe2           # blank line, quote and spaced comment
diff -u orig.yaml w1-edit1.yaml
cmp w1-edit1.yaml w2-edit1.yaml
```
