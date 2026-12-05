---
title: Tasks for hover and press on every pressable part
status: accepted
date: 2026-12-05
related: [proposal.md, delta.md]
style: spec
---

# Tasks: hover and press on every pressable part

Each task is one branch and one pull request, with its failing test first. They merge in this order.

- [ ] **HP-T01 Spec.** Apply `delta.md` to the brand tools spec. Test: the repo's Markdown lint.
- [ ] **HP-T02 Reference and playground (asgard).** Links and navigation links answer hover and press. Test:
      `brand.test.sh`, a real pointer on each pressable part of the reference and the playground, with and without
      reduced motion, and on a link that wraps inside a sentence. Size S.
- [ ] **HP-T03 Base components (midgard-react).** The recipes, `/styleguide` and the fidelity check hold the same; the
      fixture design inputs are made again with the brand tools. Tests: the components and fidelity tests. Depends on
      HP-T02. Size M.
- [ ] **HP-T04 Fixture copy (odin).** The copy of the first fixture and its hash. Test: `internal/design`. Depends on
      HP-T03. Size S.
