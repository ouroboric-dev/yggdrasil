---
title: "Published views pass the umbrella's Markdown lint proposal"
status: draft
date: 2026-12-22
related: []
---

## Why

Odin renders the documents a run publishes (proposal.md, delta.md, tasks.md and the other views) from the agents' typed JSON. Today the renderer makes each field safe to read: no field can start a heading, front matter or an open fence. It does not make the Markdown pass the umbrella's markdownlint. Phase 2 of ygg-run-prs.sh now lints these files and refuses to publish them. On every run of the tracker plan (B-525, B-526, B-537) it refused, on MD007, MD032, MD034, MD038 and MD052 findings in tasks.md and delta.md, and an agent repaired each file by hand. The repair belongs in the renderer, so that a run's views pass the lint whatever the strings hold, and no person or agent has to fix them.

## What changes

- A view that Odin renders (proposal.md, delta.md, tasks.md, plan.md, and the design, spec, reuse review and UI views) passes the umbrella's markdownlint, with its pinned version and the umbrella's .markdownlint.yaml, whatever text the typed fields hold.
- A list in a view has a blank line before it and after it (MD032), even when a field's text puts a list right after a line of prose.
- A list in a view, including a list inside a field's text, uses one consistent indentation for each level (MD007).
- A bare URL in a field's text appears as code in the view, not as a bare URL (MD034).
- A bracketed pattern in a field's text, which markdownlint would read as a reference link with no definition, appears as code in the view (MD052).
- A code span whose text holds a backtick, or starts or ends with a space, is written so that it passes MD038, for example with a longer run of backticks around it.
- A sample of YAML or code in a field appears in a fenced code block in the view.
- The renderer changes only the Markdown layout. Every word, character and value of each field still reads the same in the view.

## What does not change

- The .json records a run publishes beside its views (proposal.json, delta.json, plan.json and the others) stay byte for byte as they are today.
- Every field still reads as its own text in a view: no field can start a heading, front matter, a heading's underline or an HTML block, and a fence a field leaves open is still closed at its end.
- Each view keeps its front matter (title, status draft, date, related), its sections, its headings and their order.
- The prompts and gate files that Odin builds with the same escaping rule keep their current text. This change is about the published views only.
- No file under a path in odin's guardrails.yaml changes, internal/engine/gates.go included.
- Which files a publish node writes, and where it writes them (the change folder or the docs folder), stays the same.
- ygg-run-prs.sh keeps its phase 2 lint and its refusal. This change edits no other leaf, no library, no realm and not the umbrella.
- Odin gains no new module dependency.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- A test in odin, written before the fix, renders views from the failing strings of the B-525, B-526 and B-537 runs and fails on markdownlint findings MD007, MD032, MD034, MD038 or MD052.
- After the fix, that same test passes, and the views it renders show no findings when the umbrella's pinned markdownlint-cli2 runs on them with the umbrella's .markdownlint.yaml.
- For each test input, the words of every field in the rendered view match the field's text in the JSON once Markdown layout is set aside.
- The published .json records of a run are identical before and after the change for the same agent output.
- The existing tests of the views and of the escaping rule still pass, apart from golden files whose only differences are layout changes this proposal lists.
- A run of the tracker plan's kind publishes tasks.md and delta.md that phase 2 of ygg-run-prs.sh accepts without a hand repair.

## Risks

- The escaping rule that the views use is shared with every prompt and every gate file, including internal/engine/gates.go, which guardrails.yaml guards. A change to the shared rule would change prompts and approval files too. The fix should stay in the views, or it may stop the run for a person.
- The golden files in internal/views/testdata (tasks.md.golden, delta.md.golden and the others) pin today's layout. They will change, and a reviewer must check that each difference is layout only.
- Turning text into code (a bare URL, a bracketed pattern) or adding fences may change the words a reader sees if done wrongly, for example by escaping a backtick that was already in the text. The words must stay the same.
- Some fields are meant to hold Markdown, such as lists or links. Making a pattern code can turn a link a person wrote on purpose into plain code.
- A test that calls markdownlint needs the pinned markdownlint-cli2, which is a Node tool. Odin's tests may not have it, and adding it may count as a new dependency.
- Telling YAML or code apart from prose in a field, without a fence, is a guess. A wrong guess fences prose or leaves code unfenced.
- The fix may cover the five rules seen so far and miss another rule that a new string breaks later.

## Decisions

- **Decided 2026-12-22:** Fix the layout in Odin's renderer of views, in the leaf odin, and not in a prompt or in ygg-run-prs.sh.
  The request says Odin renders these files from the agent's JSON, so the repair belongs there, in code, and only the leaf odin may change.
- **Decided 2026-12-22:** Change only the layout of the Markdown, never the words, and leave the .json records as they are.
  The request states this as the limit of the fix.
- **Decided 2026-12-22:** Write the failing test first, with the failing strings of the B-525, B-526 and B-537 runs.
  The request asks for it, and the rules of the change ask to see the test fail for the reason the item gives.

## Open questions

- **q1:** Should the test run the real markdownlint-cli2 at the umbrella's pinned version, which needs Node in odin's test setup, or should odin check the five rules (MD007, MD032, MD034, MD038, MD052) itself? The first may count as a new dependency, which the rules forbid unless the item asks.
  (Who can answer: The founder, as owner of odin and the backlog.)
- **q2:** Where are the exact failing strings of the B-525, B-526 and B-537 runs? The committed .md files in docs/2-engineering/changes were repaired by hand. Are the published .json records there the agents' original output, so the test can render from them?
  (Who can answer: The founder, or whoever repaired those runs.)
- **q3:** How should the renderer decide that a field holds a sample of YAML or code that it must fence, when the field does not fence it? Or is only the contract field of a task, which is already fenced, meant here?
  (Who can answer: The founder.)
- **q4:** Should a bracketed pattern that is a valid Markdown link stay a link, or does every bracketed pattern without a link definition become code?
  (Who can answer: The founder.)
- **q5:** The request names tasks.md and delta.md. Should the guarantee cover every view Odin renders (design, spec, plan, reuse review, UI, proposal), as this proposal assumes, or only the change documents?
  (Who can answer: The founder.)
- **q6:** The item also asked whether the planner's node should lint its own documents and repair them in its session. Is that dropped now that the renderer fixes the layout?
  (Who can answer: The founder.)

## Notes

- ygg-run-prs.sh is not in the copy of the project (scripts/ holds only sync-submodules.sh), so this proposal relies on the request for its phase 2 lint.
- Today the views are rendered from templates in odin's internal/views, and every field goes through one shared escaping rule (internal/mdsafe) that prompts and gate files also use. guardrails.yaml guards internal/engine/gates.go, which uses that rule, but not internal/views or internal/mdsafe.
- The umbrella pins markdownlint-cli2 v0.23.3 in .pre-commit-config.yaml. Its .markdownlint.yaml enables the defaults, with MD013 and MD041 off and MD010, MD024, MD025 and MD033 tuned.
