---
title: "Published views pass the umbrella's Markdown lint tasks"
status: draft
date: 2026-12-22
related: ["delta.md", "proposal.md"]
---

## views-pass-markdown-lint-T001: Views lay out lists for MD032 and MD007, checked by a Go test over the tracker records

- **Acceptance criteria:**
  - [ ] TestTrackerViewsPassMarkdownLint renders proposal.md, delta.md, plan.md and tasks.md from each of the three tracker records and every golden fixture's view, and reports no MD032 or MD007 finding; on the parent commit it fails, naming each finding as `<view>:<line>: <rule>`.
  - [ ] A field "The adapter needs:\n- type\n- stages" renders as the prose line, a blank line, the two items, and a blank line before what follows; a field "- a\n    - b" renders "- b" two spaces deeper than "- a".
  - [ ] TestAViewKeepsTheWordsOfEveryField passes: for every string field of every test input, the field's text with whitespace, backticks and fence lines set aside appears in the view with the same set aside.
  - [ ] TestAViewCannotBeBrokenByAField, TestEachViewMatchesItsGoldenFile (with goldens written anew, layout-only differences) and the tests of internal/mdsafe pass, and no file of internal/mdsafe, internal/engine or go.mod changes.
- **Named test:** internal/views/lint_test.go: TestTrackerViewsPassMarkdownLint
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Odin renders views from typed JSON in internal/views. Phase 2 of the umbrella's publish lints them with markdownlint and refuses lists without blank lines around them (MD032) and nested lists with uneven indentation (MD007). This task adds a view layout step for lists, a Go checker of those two rules, and the regression test. Later tasks add more rules to the same step and the same test.

Test first (all new files in internal/views):

1. Copy the agents' original records into `internal/views/testdata/tracker/<change>/` : delta.json, plan.json and proposal.json of each of docs/2-engineering/changes/2026-12-22-tracker-item-protocol, 2026-12-22-tracker-adapter-conformance and 2026-12-22-tracker-config-blocks. Those folders sit in the umbrella; the copies are the leaf's only source. Copy them byte for byte.
2. New file internal/views/lint_test.go holds a checker written in Go, in the test, with no Node and no new module: func lint(view string, md []byte, rules []string) []string returns findings as `<view>:<line>: <rule>` (for example "tasks.md:42: MD032"). It skips the front matter and the lines inside fenced code blocks. This task gives it two rules, as markdownlint v0.23.3 reads them with defaults:
   - MD032: a list (a run of items, a marker "-", "*", "+" or "1."/"1)" then a space, after at most 3 spaces more than the enclosing content column) has a blank line, or the start of the document or of its parent item, before its first item, and a blank line or the end of the document after its last item and its continuation lines.
   - MD007: an item of an unordered list whose parents are all unordered items is indented exactly 2 spaces more than its parent item's marker, and a top-level unordered item starts at column 0.
3. TestTrackerViewsPassMarkdownLint renders, from each tracker folder, proposal.md (Render with schema.ContractProposal), delta.md (schema.ContractDelta), plan.md (schema.ContractPlan) and tasks.md (Tasks), with a fixed Front, and the views of every fixture TestEachViewMatchesItsGoldenFile uses. It runs lint on each with a package-level list var lintRules = []string{"MD032", "MD007"} and fails with every finding, each on its own line. Later tasks add rules to lintRules.
4. TestAViewKeepsTheWordsOfEveryField: for the same inputs, walk every string field of the document (reflect) and check that the field's text, with all whitespace, all backticks, fence lines and the backslash mdsafe.Cell puts before a pipe removed, is a substring of the view with the same removed. Report the field's path and the view.

Then the fix:

- New file internal/views/shape.go: func shape(s string) string, the view layout of one field. It changes only whitespace and line breaks in this task. Outside fences (follow fences as mdsafe does: three or more backticks or tildes after at most three spaces):
  - A list item line that follows a non-blank line that is not part of a list gets a blank line before it.
  - A non-blank line that is not a list item and is indented less than the content column of the list item above it, directly after a list's line, gets a blank line before it.
  - Unordered list items are re-indented: a top-level item at column 0, each nested level 2 spaces more than its parent item's marker; a nested item under an ordered item at its parent's content column. Continuation lines of an item move with the item.
  - Inside a fence nothing changes.
- internal/views/views.go: route every field through shape before mdsafe. Change the template functions: "text" (text), "item" (a new func that returns mdsafe.Item(shape(s), indent)), "bullets" (a new func that shapes each item, then calls mdsafe.Bullets), "after" and decided (shape the field, not the prefix). "line", "cell" and "fenced" stay as they are in this task. The name shape avoids the existing template function "layout" (a recipe's layout), which stays.
- If lint finds a finding in a template's own lines (a list of the template right after a line, or without a blank line after it), change that template (internal/views/*.md.tmpl) to add the blank line. Front matter, sections, headings and their order stay.
- Run go test ./internal/views -run TestEachViewMatchesItsGoldenFile -update and check that each difference in testdata/*.golden is a blank line around a list or a list's indentation.
- docs/architecture.md, the bullet that ends "Prompts, views and gate files share this one rule (`internal/mdsafe`)." (near line 764): add after it "A view then passes one more step, the view layout, in `internal/views` and not in `internal/mdsafe`: it changes only the Markdown layout of the rendered view, so that the view passes the umbrella's markdownlint. Prompts and gate files never pass through the view layout, so their text stays as it is today."

Limits: do not change internal/mdsafe, internal/engine (publish.go writes the same .json records and the same paths), go.mod or any .markdownlint* file. A field's words never change; shape adds or removes only spaces and blank lines.

## views-pass-markdown-lint-T002: Bare URLs and undefined reference patterns render as code spans (MD034, MD052)

- **Acceptance criteria:**
  - [ ] TestTrackerViewsPassMarkdownLint, with "MD034" and "MD052" added to lintRules, passes; before the task it fails on those rules for the tracker records.
  - [ ] The prose "calls <https://api.github.com> for the issues" renders "calls `https://api.github.com` for the issues"; <https://example.com>, [docs](https://example.com) and a URL already in a code span stay as they are.
  - [ ] The prose "names match `^[A-Za-z_][A-Za-z0-9_]*$` only" renders "names match `^[A-Za-z_][A-Za-z0-9_]*$` only"; an inline link, and a reference link whose definition is in the same field, stay links.
  - [ ] TestAViewKeepsTheWordsOfEveryField, TestAViewCannotBeBrokenByAField and TestEachViewMatchesItsGoldenFile (goldens written anew, layout-only differences) pass.
- **Named test:** internal/views/lint_test.go: TestTrackerViewsPassMarkdownLint
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** views-pass-markdown-lint-T001

### What the plan says

The view layout step is func shape(s string) string in internal/views/shape.go, run on every field before mdsafe by the template functions of internal/views/views.go. The checker is lint in internal/views/lint_test.go, and TestTrackerViewsPassMarkdownLint checks the rules in lintRules. This task makes bare URLs (MD034) and bracketed patterns that markdownlint reads as a reference with no definition (MD052) into code spans.

Test first:

- Add "MD034" and "MD052" to lintRules and teach lint the two rules, as markdownlint v0.23.3 reads them, outside code spans, fences and the front matter:
  - MD034: a bare http:// or https:// URL (or an email address) in text that is not in an autolink <...>, not the target of an inline link, and not in a code span.
  - MD052: a full or collapsed reference `[text][label]` or `[label][]`, or a shortcut [label] that is not followed by ( or [, whose label has no definition "[label]: ..." in the document. Labels compare case-insensitively with whitespace collapsed. A bracket preceded by a backslash is not a reference.
- Add table cases in a new test TestShapeMakesURLsAndReferencesCode in internal/views/shape_test.go for the examples in the criteria, for `"see [docs][d]\n\n[d]: https://example.com"` (unchanged), and for a URL inside `code` (unchanged).

Then the fix, in shape.go: a func inline(s string) string, called by shape on every line outside fences, that:

- Leaves code spans as they are: a run of N backticks up to the next run of exactly N backticks.
- Leaves autolinks <scheme:...>, inline links [text](target) and reference links whose label has a definition in the same field.
- Makes a bare URL a code span: the URL from http:// or https:// to the first space or end of line, with trailing . , ; : ) left outside the span.
- Makes a bracketed pattern with no definition a code span: the whole run of non-space characters that contains the bracket, for example `^[A-Za-z_][A-Za-z0-9_]*$`.
- Writes a code span with the backtick rule mdsafe.Fenced uses for fences: a run of backticks longer than any run in the text (one backtick when it has none).

Also apply inline in the "line" and "cell" template functions of views.go (a new func that shapes, then calls mdsafe.Line or mdsafe.Cell), so a URL in a heading or a table cell becomes code too. "fenced" (a task's contract) stays as it is.

Run go test ./internal/views -run TestEachViewMatchesItsGoldenFile -update and check each difference in testdata/*.golden is a URL or bracketed pattern made a code span.

Limits: the words of a field never change; inline adds backticks only. It never escapes or removes a backtick the field already held. Do not change internal/mdsafe, internal/engine or go.mod.

## views-pass-markdown-lint-T003: Code spans pass MD038 and indented samples render in fences

- **Acceptance criteria:**
  - [ ] TestTrackerViewsPassMarkdownLint, with "MD038" added to lintRules, passes; before the task it fails on MD038 for the tracker records.
  - [ ] The field text ``` `Tracker *UmbrellaTracker `yaml:\"tracker\"`` ``` renders as the one code span ``` `` Tracker *UmbrellaTracker `yaml:\"tracker\"` `` ```.
  - [ ] Two or more consecutive lines indented at least four spaces deeper than the line before them render in a fence longer than any backtick run inside, keeping their relative indentation; a single indented line, prose, a list and a sample already fenced are not fenced again, and a task's contract stays fenced as today.
  - [ ] TestAViewKeepsTheWordsOfEveryField, TestAViewCannotBeBrokenByAField and TestEachViewMatchesItsGoldenFile (goldens written anew, layout-only differences) pass.
- **Named test:** internal/views/lint_test.go: TestTrackerViewsPassMarkdownLint
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** views-pass-markdown-lint-T002

### What the plan says

The view layout step is func shape(s string) string in internal/views/shape.go (with inline for the text of a line), run on every field before mdsafe by internal/views/views.go. The checker is lint in internal/views/lint_test.go, and TestTrackerViewsPassMarkdownLint checks the rules in lintRules. This task makes code spans pass MD038 and fences indented samples.

Test first:

- Add "MD038" to lintRules and teach lint the rule as markdownlint v0.23.3 reads it: a code span whose text starts or ends with a space, unless it is padded with exactly one space on each side and the text is not all spaces. A run of backticks that a field's agent meant to nest inside a span (the struct tag of the tracker records) ends the span early, so lint must read spans as CommonMark does: a run of N backticks closes only at the next run of exactly N.
- Add cases to internal/views/shape_test.go, in a new test TestShapeWritesCodeSpansAndFencesSamples: the struct tag of the criteria; a span "` a `" (left padded once on each side, it passes); a YAML sample "Config:\n    tracker:\n      kind: github" (fenced, "tracker:" and "  kind: github" keep their relative indentation); one indented line (not fenced); a sample already in ``` (unchanged).

Then the fix, in shape.go:

- Code spans: when the text of a code span holds a backtick, or starts or ends with a space, write it again with a run of backticks longer than any run inside it, and one space of padding on a side where the text starts or ends with a backtick. To find such spans, read the backticks of a line as the field meant them: when a single-backtick span's text would end right before more backticks that close the line's opening (as in the struct tag ``` `Tracker *UmbrellaTracker `yaml:\"tracker\"`` ```), treat the outer pair as one span whose text holds the inner backticks. Never remove, add or escape a backtick inside the text: only the delimiters change. A line whose backticks cannot be paired is left as it is.
- Samples: outside fences, a run of two or more consecutive non-blank lines, each indented at least four spaces (or a tab) deeper than the non-blank line before the run, whose first line is not a list item, becomes a fenced code block: a blank line, a fence of backticks longer than any run inside (at least three), the lines with the common indentation removed, the closing fence, a blank line. The first line of a field never starts a sample. Run this before the list layout of shape, and never re-shape the lines inside the new fence. mdsafe then sees the fence as closed and does not guard the lines in it.
- The contract of a task still goes through "fenced" (mdsafe.Fenced) unchanged.

Run go test ./internal/views -run TestEachViewMatchesItsGoldenFile -update and check each difference in testdata/*.golden is a code span's backticks or a fence around an indented sample.

Limits: the words never change. Do not change internal/mdsafe, internal/engine or go.mod.

## views-pass-markdown-lint-T004: The lint test also runs markdownlint-cli2 v0.23.3 when it is on PATH

- **Acceptance criteria:**
  - [ ] TestMarkdownlintStepSaysWhyItSkips passes: with no markdownlint-cli2 on PATH, with another version, or with no config two folders above the leaf root, the step returns a skip message that names which.
  - [ ] When markdownlint-cli2 v0.23.3 is on PATH and ../../.markdownlint.yaml above the leaf root exists, TestTrackerViewsPassMarkdownLint runs it with that config on every rendered view and fails on any finding, with the tool's output.
  - [ ] When the tool step skips, the subtest calls t.Skip with the message, and the Go checker of MD007, MD032, MD034, MD038 and MD052 still runs and passes.
  - [ ] go.mod gains no module, and the leaf gets no .markdownlint* file.
- **Named test:** internal/views/lint_test.go: TestMarkdownlintStepSaysWhyItSkips
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** views-pass-markdown-lint-T003

### What the plan says

TestTrackerViewsPassMarkdownLint in internal/views/lint_test.go renders the views of the tracker records and the golden fixtures and checks five rules with a Go checker (lint). This task adds a second step that runs the umbrella's pinned tool when it is there.

Test first: TestMarkdownlintStepSaysWhyItSkips calls a new func markdownlintReady(lookPath func(string) (string, error), version func(path string) (string, error), config string) (tool string, skip string), with fakes: a lookPath that fails gives a skip message saying markdownlint-cli2 is not on PATH; a version "0.22.0" gives a message naming the version found and v0.23.3; a config path that does not exist gives a message naming that path; all three good give the tool's path and "".

Then:

- The real version func runs the tool with os/exec and no arguments, reads the first line of its combined output ("markdownlint-cli2 v0.23.3 (markdownlint v...)"), ignores the exit status, and returns the version after "v".
- The config is the umbrella's .markdownlint.yaml two folders above the leaf root: from the package folder internal/views that is filepath.Join("..", "..", "..", "..", ".markdownlint.yaml"), made absolute.
- In TestTrackerViewsPassMarkdownLint, add a subtest "markdownlint-cli2": write every rendered view to t.TempDir() under a name `<change>-<view>` (for example item-protocol-tasks.md), call markdownlintReady with exec.LookPath, and t.Skip(skip) when skip is not "". Otherwise run the tool with `--config <config>` and the files, and fail with its output when it exits non-zero. The Go checker runs whether or not the tool step skips.

Limits: no new module in go.mod, no Node package, no .markdownlint* file in the leaf, no change outside internal/views.
