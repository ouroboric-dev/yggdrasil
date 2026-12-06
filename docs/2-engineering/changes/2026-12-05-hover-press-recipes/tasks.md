---
title: Tasks for hover and press on every pressable part
status: accepted
date: 2026-12-05
related: [proposal.md, delta.md]
style: spec
---

# Tasks: hover and press on every pressable part

Each task is one branch and one pull request, with its failing test first. They merge in this order.

- [x] **HP-T01 Spec.** Apply `delta.md` to the brand tools spec. Test: the repo's Markdown lint.
      Done: [yggdrasil#155](https://github.com/ouroboric-dev/yggdrasil/pull/155).
- [x] **HP-T02 Reference and playground (asgard).** Links and navigation links answer hover and press. Test:
      `brand.test.sh`, a real pointer on each pressable part of the reference and the playground, with and without
      reduced motion, and on a link that wraps inside a sentence. Size S.
      Done: [asgard#53](https://github.com/ouroboric-dev/asgard/pull/53).
- [x] **HP-T03 Base components (midgard-react).** The recipes, `/styleguide` and the fidelity check hold the same; the
      fixture design inputs are made again with the brand tools. Tests: the components and fidelity tests. Depends on
      HP-T02. Size M.
      Done: [midgard-react#34](https://github.com/ouroboric-dev/midgard-react/pull/34).
- [x] **HP-T04 Fixture copy (odin).** The copy of the first fixture and its hash. Test: `internal/design`. Depends on
      HP-T03. Size S.
      Done: [odin#59](https://github.com/ouroboric-dev/odin/pull/59).
