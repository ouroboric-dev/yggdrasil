---
title: "Published views pass the umbrella's Markdown lint delta"
status: draft
date: 2026-12-22
related: ["proposal.md"]
---

## Requirements

- **R1** (modified), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on how a prompt is built
  - Will read: Prompts, views and gate files share this one rule (`internal/mdsafe`). A view then passes one more step, the view layout, in `internal/views` and not in `internal/mdsafe`: it changes only the Markdown layout of the rendered view, so that the view passes the umbrella's markdownlint. Prompts and gate files never pass through the view layout, so their text stays as it is today.
  - Reads now: Prompts, views and gate files share this
      one rule (`internal/mdsafe`).
- **R2** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: Every view Odin renders passes the umbrella's markdownlint, whatever text the typed fields hold: proposal.md, delta.md, tasks.md, plan.md, and the design, spec, reuse review and UI views. "Passes" means: markdownlint-cli2 v0.23.3, run with the umbrella's `.markdownlint.yaml` (defaults on, MD013 and MD041 off, MD010, MD024, MD025 and MD033 tuned), reports no finding on the file. Example: the views rendered from the `.json` records of the B-525, B-526 and B-537 runs report no MD007, MD032, MD034, MD038 or MD052 finding.
- **R3** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: A list in a view has a blank line before its first item and after its last item (MD032). This holds when a field's text puts a list right after a line of prose. Example: a field with the text "The adapter needs:\n- type\n- stages" renders as "The adapter needs:", a blank line, then the two items, then a blank line before whatever follows.
- **R4** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: Every list in a view, including a list inside a field's text, indents each nested level of an unordered list by the same amount: two spaces more than its parent item, as MD007 asks with the umbrella's settings. Example: a field's items "- a\n    - b" render with "- b" two spaces deeper than "- a" within the view's list, not four.
- **R5** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: A bare URL in a field's text renders as a code span in the view (MD034). Example: the prose "calls <https://api.github.com> for the issues" renders as "calls `https://api.github.com` for the issues". A URL already inside a code span or a fence, an autolink such as <https://example.com>, and the target of a valid inline link such as [docs](https://example.com) stay as they are.
- **R6** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: A bracketed pattern in a field's text that markdownlint would read as a reference link with no definition renders as a code span (MD052). The code span holds the whole run of non-space characters that contains the bracket. Example: the prose "names match `^[A-Za-z_][A-Za-z0-9_]*$` only" renders as "names match `^[A-Za-z_][A-Za-z0-9_]*$` only". A valid Markdown link, inline or with its definition in the same field, stays a link. Text already inside a code span or a fence stays as it is.
- **R7** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: A code span in a view never breaks MD038. When a code span's text holds a backtick, or starts or ends with a space, the view writes it with a run of backticks longer than any run inside it, with one space of padding where the text starts or ends with a backtick. Example: the field text ``` `Tracker *UmbrellaTracker `yaml:\"tracker\"`` ``` (a struct tag from the tracker runs) renders as one code span, ``` `` Tracker *UmbrellaTracker `yaml:\"tracker\"` `` ```, whose text reads Tracker *UmbrellaTracker `yaml:"tracker"`.
- **R8** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: A block of two or more consecutive lines that a field's text sets off by indentation from the lines around it (a sample of YAML or code) renders as a fenced code block in the view. The fence is a run of backticks longer than any run inside the block, and the block's lines keep their indentation relative to each other. A single indented line and ordinary prose are never fenced. A sample the field already fences stays in its own fence, and a task's contract stays fenced as today.
- **R9** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: The view layout changes only the Markdown layout, never the words. For every field of every test input: once backticks, fence lines, blank lines, list indentation and other whitespace are set aside, the field's text as it is in the JSON appears in the rendered view unchanged, character for character. The layout step never escapes a backtick that the field's text already held.
- **R10** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: The view layout keeps every guarantee of the shared rule: no line of a field can start a heading, front matter, a heading's underline or an HTML block, and a fence a field leaves open is closed at the field's end. Each view keeps its front matter (title, status: draft, date, related, each a quoted scalar), its sections, its headings and their order. The existing test TestAViewCannotBeBrokenByAField still passes.
- **R11** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: The `.json` records a publish writes beside its views (proposal.json, delta.json, plan.json and the others) are byte for byte the same as before the change, for the same agent output. A publish node writes the same files to the same paths (the change folder or the docs folder) as before.
- **R12** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on how a prompt is built
  - Will read: The text of every prompt and every gate file Odin builds stays as it is today: `internal/mdsafe` keeps its behaviour, and its existing tests pass unchanged. No file under a path in odin's `guardrails.yaml` changes, `internal/engine/gates.go` included. Odin's `go.mod` gains no new module dependency.
- **R13** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: A test in `internal/views`, committed before the fix, renders views from the failing strings of the B-525, B-526 and B-537 runs and checks them for MD007, MD032, MD034, MD038 and MD052 with a checker written in Go in the test, with no Node and no new dependency. Its inputs are the agents' original `.json` records in `docs/2-engineering/changes/2026-12-22-tracker-item-protocol`, `2026-12-22-tracker-adapter-conformance` and `2026-12-22-tracker-config-blocks`, copied into `internal/views/testdata`, or their failing strings copied there. On the parent commit the test fails, naming each finding by view, line and rule (for example "tasks.md:42: MD032"). After the fix it passes.
- **R14** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: When `markdownlint-cli2` is on PATH, reports version 0.23.3, and the umbrella's `.markdownlint.yaml` is found two folders above the leaf's root (the leaf sits at engine/odin), the same test also runs the tool on each rendered view with that config and fails on any finding. When the tool is missing, has another version, or the config is not found, that part of the test calls t.Skip with a message that says which, and the Go checker of the five rules still runs. The leaf gets no `.markdownlint*` file of its own.
- **R15** (added), in odin architecture (engine/odin/docs/architecture.md), §Responsibilities, the bullet on publish and views
  - Will read: The golden files in `internal/views/testdata` (tasks.md.golden, delta.md.golden and the others) are written anew, and each difference from today's golden file is one of the layout changes of R3 to R8: a blank line around a list, a list's indentation, a URL or a bracketed pattern made a code span, a code span's backticks, or a fence around an indented sample. TestEachViewMatchesItsGoldenFile passes with them.

## Leaves

The leaves the change touches:

- engine/odin

## Notes

- Every requirement sits in engine/odin/docs/architecture.md, §Responsibilities: no other spec covers the Markdown layout of the views. R1 modifies the sentence on the shared rule (lines 763-764); R2 to R11 and R13 to R15 sit beside the bullet on publish and views (the one that names internal/views); R12 beside the bullet on prompts.
- Decision q1 gives R13 and R14: the Go test checks the five rules itself, and runs markdownlint-cli2 only when it is on PATH. Decision q2 gives R13's inputs and the examples of R5, R6 and R7. Decision q3 gives R8. Decision q4 gives R5's and R6's exceptions for valid links. Decision q5 gives R2's list of views. Decision q6: no prompt change and no planner self-repair are in this delta.
- R2 asks the full markdownlint to pass, as the proposal's first change does, but the automatic check covers only the five rules unless markdownlint-cli2 v0.23.3 is on PATH (decision q1). A reviewer can run the tool by hand on the goldens to confirm the other rules.
- The success criterion that phase 2 of ygg-run-prs.sh accepts a tracker-like run's tasks.md and delta.md is covered by R2 and R13: ygg-run-prs.sh is not in the project copy, and no requirement edits it.
- The leaf of the change is engine/odin, which is not built in any of the given realms; its own AGENTS.md applies. No realm rule given here conflicts with the delta.
