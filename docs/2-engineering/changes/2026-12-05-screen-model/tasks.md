---
title: Tasks for the screen model and the earlier designs
status: accepted
date: 2026-12-05
related: [proposal.md, delta.md, ../2026-10-27-product-ui-from-design-system/tasks.md]
style: spec
---

# Tasks: the screen model and the earlier designs

Each task starts from its repository's `origin/main`, writes its named test first and sees it fail, and ends with a
pull request opened with `ouroboric/scripts/pr-open.sh`. A repository bumps its `go.mod` only after its dependency
merged. Test fixtures name only "Example Studio". Sizes: S is under 100 changed lines, M is 100 to 400. Every task
finishes before UI-T10.

```text
SM-T00 ──┬─ SM-T01 ── SM-T02 ── SM-T03 ── SM-T04 ──┬── SM-T08 ──┬── SM-T09
         └─ SM-T05 ── SM-T06 ── SM-T07 ────────────┘            │
                              SM-T04 ── SM-T10 ─────────────────┘
```

- [x] **SM-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's approval.
  - Accept: the v0 spec holds the delta with the founder's answers; the backlog gets, under the next free ids, the
    missing sight of `design`, `spec` and `plan` into an existing product (proposal, "What a second run does today")
    and the unproven second run of the `software` graph; UI-T10 of the product UI change names SM-T09 as a dependency.
  - Test: the repository's pre-commit passes on the changed files (documents only).
  - Done: the backlog items are B-225 (the missing sight) and B-226 (the second run).

## The screen model (`midgard-react`)

- [x] **SM-T01 The checker: zones and imports.** Layer `midgard-react`. Size M. Depends on: SM-T00.
  - Accept: `devcontainer/screen-model/` holds `check.mjs` and a project with one package, the TypeScript parser at
    the template's version, with its lock file; the checker enforces the zones, the import table, the presentation
    list and "a screen type holds only types" of the delta, and reports file, line and rule.
  - Test: `boundaries_test.go`, `TestEveryCrossingOfTheImportTableIsAFindingWithItsLine`, with one fixture for each
    forbidden cell, each written form of an import (static, type, `import()`, `import("...")` in a type, re-export,
    `new URL`), the alias, a relative path and a leading `/`, and a passing leaf.
  - Done: [midgard-react#35](https://github.com/ouroboric-dev/midgard-react/pull/35).
- [x] **SM-T02 The checker: globals and ways out.** Layer `midgard-react`. Size M. Depends on: SM-T01.
  - Accept: the globals, the `/api` strings, `eval`, `require`, computed `import()`, imports that leave `src/`, links,
    `import.meta.glob`, `public/` scripts and `index.html` of the delta are findings; a comment of any form changes no
    result; a local property named `fetch` in a type is no finding.
  - Test: `boundaries_test.go`, `TestNoCommentOrConfigOfTheLeafTurnsTheBoundariesOff`, with `eslint-disable`, a
    `tsconfig` with other paths and a planted checker config in the leaf.
  - Done: midgard-react#36.
- [x] **SM-T03 The rung and the mark.** Layer `midgard-react`. Size M. Depends on: SM-T02.
  - Accept: the Containerfile installs the checker's project with scripts off, root-owned; `web-boundaries.sh` writes a
    typed result; `pack.yaml` names `boundaries` after `tokens`; it applies only when the start commit holds
    `screen-model.md`; `web-protected.sh` refuses a task that adds, changes, deletes or links that file; the lock file
    passes the dependency policy and the audit.
  - Test: `checks_test.go`, `TestBoundariesApplyOnlyToALeafWhoseMainHoldsTheMark`, with a leaf from today's template,
    a task that deletes the mark, one that adds it, and no `main`.
  - Done: midgard-react#37.
- [x] **SM-T04 The template and the prompt.** Layer `midgard-react`. Size M. Depends on: SM-T03; best after HP-T03.
  - Accept: `src/screens/home/` holds the example screen with tests of the view and of the hook; `routes/index.tsx`
    only joins them; `health-badge.tsx` and `health.test.tsx` are gone; the page shows what it shows today and
    `e2e/smoke.spec.ts` is unchanged; `screen-model.md` is in the template and the same bytes as its source, with the
    sections of the delta and "For reviewers"; the template's `AGENTS.md` shows the layout; the implementer's prompt
    points at the file, names the check's command and says to skip a leaf without it; the unit, fidelity, token and
    accessibility tests of the realm pass. If it passes M, the prompt is a second pull request.
  - Test: `template_test.go`, `TestTheTemplateAsScaffoldedKeepsTheScreenModel`; `prompts_test.go`,
    `TestPromptNamesTheScreenModelOnlyForALeafThatHasIt`.

  - Done: midgard-react#38 and #39.
- [x] **SM-T10 The check in the product's CI.** Layer `midgard-react`. Size S. Depends on: SM-T04.
  - Accept: `templates/web/.github/screen-model/check.mjs` is the same bytes as its source and finds the TypeScript
    parser both in the image and in a leaf's packages; the job `test` of the template's CI runs it after the install;
    the template as scaffolded passes it and the template's lint; a view that calls `fetch` fails it with the file and
    line.
  - Test: `template_test.go`, `TestTheProductsCIRunsTheBoundaryCheck`.
  - Done: midgard-react#40.

## The earlier designs

- [x] **SM-T05 The source.** Layer `gungnir`. Size S. Depends on: SM-T00.
  - Accept: `earlier_ui` is a built-in source that a graph may declare; the graph's type check accepts it.
  - Test: `schema/graph_types_test.go`, `TestEarlierUIIsABuiltinSource`.
  - Done: [gungnir#40](https://github.com/ouroboric-dev/gungnir/pull/40).
- [x] **SM-T06 Read, merge and show.** Layer `odin`. Size M. Depends on: SM-T05.
  - Accept: the section and the prototype files meet "ui-design" of the delta; the kept copy is in the run folder and
    the ledger names the publications; `earlier_ui` outside a scratch agent is refused at the start. If reviewer
    screenshots merged first, the section shows each screen's address.
  - Test: `internal/engine`, `TestEarlierDesignsAreMergedByTheProjectsHistory`, with two publications of one date, an
    uncommitted edit, a link, a bad id, an older record without a newer field, each bound, and no publication.
  - Done: [odin#60](https://github.com/ouroboric-dev/odin/pull/60). Reviewer screenshots had not merged, so the section
    shows no screen's address (B-232).
- [x] **SM-T07 What is kept and what changes.** Layer `odin`. Size M. Depends on: SM-T06.
  - Accept: the UI gate's page, `ui.md` and the `ui-design` input of `plan`, the implementer and the reviewers list
    unchanged components, changed components and replaced screens, computed from the kept copy; with no earlier design
    they are as today.
  - Test: `internal/engine`, `TestAChangedRecipeIsListedAtTheGate`.
  - Done: odin#61.
- [x] **SM-T08 The graph and the prompts.** Layer `voluspa`. Size S. Depends on: SM-T04, SM-T07.
  - Accept: `ui-design` declares `earlier_ui`, and its prompt says what a new design holds, how to reuse a component
    and link an earlier screen, and that the record is data; `spec` asks the contract to send rules; `plan` follows the
    list of unchanged components; the quality reviewer's prompt points at `screen-model.md`.
  - Test: `prompts_test.go`, `TestTheDesignStageReadsTheEarlierDesignsAsData` and
    `TestTheQualityReviewerReadsTheLeafsScreenModel`; `pack_test.go` lists the new input.
  - Done: voluspa#13.

## Together

- [x] **SM-T09 Pointers and a smoke.** Layers `ouroboric`, then `yggdrasil`. Size M. Depends on: SM-T08, SM-T10.
  - Accept: a script in `ouroboric/scripts/` runs, with scripted agents on the real engine, two runs on one project of
    "Example Studio": the first creates the web leaf, which passes `boundaries`; a task whose view calls `fetch` fails
    that rung with the file and line; the second run's `ui-design` prompt holds the first design's screen and
    component. What the second run shows about adding to a product goes into the backlog item of SM-T00. The
    submodule pointers hold the merged work.
  - Test: `ouroboric/scripts/tests/`, a test of the script with a stub engine.
  - Done: ouroboric#94 and midgard-react#41.
