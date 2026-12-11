---
title: Interface standards
status: accepted
date: 2026-12-11
related: [README.md, ../docs/1-product/design/2026-12-11-tree-and-standards-design.md]
style: spec
---

# Interface standards

## YG-IF-01 (MUST) Interfaces live only in gungnir

Tightens: none

The contract types and schemas that two or more leaves share are defined in `gungnir`, and nowhere else. A leaf
that needs one imports it from `gungnir`. An interface change is one pull request in `gungnir` plus the affected
leaves.
