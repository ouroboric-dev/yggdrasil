---
title: Tasks for a look a tool can wear
status: proposed
date: 2026-12-14
related: [proposal.md, delta.md]
style: spec
---

# Tasks: a look a tool can wear

How every task works: it starts from its repository's `origin/main`, in a worktree on a branch; it writes its test
first and sees it fail; it runs the repository's suite; it ends with one pull request, pushed with
`scripts/as-bot.sh` and opened with `scripts/pr-open.sh`. Fixtures use "Example Studio".

Sizes: S is under 100 changed lines, M is 100 to 400, L is more.

```text
TL-T01 (asgard) ── TL-T02 (yggdrasil, fold)
TL-T03 (the range, later)
```

## Asgard

- [x] **TL-T01 The tool's values and the Tool look.** Layer `asgard`. Size S. Depends on: nothing.
  - Done: the pull request of this branch.
  - Accept: `scripts/brand/foundations.json` offers 24, 32, 36, 44 and 48 px targets; a sharp corner set; a hairline
    depth; a precise motion; and a fourth look, `tool`, whose pick is 16 / 1.2 / 1.5 / compact / sharp / hairline /
    precise / text / 32 / standard. `docs/3-using/kickstart-guide.md` step 6e names four looks and says what a look
    is. No value is removed and no other look changes.
  - Test, first: in `scripts/tests/brand.test.sh`, the Tool look sets sharp, hairline, precise and 32 px at once; 24 px
    is offered and comes back as the chosen target; both fail before the change
    (`SHARD=pages bash scripts/tests/brand.test.sh`).
  - Evidence: the page built with the new defaults shows four looks and no candidates file
    (`scripts/brand.sh foundations-page DIR`), and `scripts/brand.sh check-page` passes.

## Yggdrasil

- [x] **TL-T02 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: TL-T01.
  - Done: the pull request of this branch.
  - Accept: brand tools spec §5.7 holds the delta's sentence and "two to five candidates"; §9 holds the 2026-12-14
    decision; backlog B-461 says what shipped and what is left open. The proposal and delta are `accepted` once the
    founder merges.
  - Test: the repository's pre-commit passes on the changed files (documents only).

## Later

- [ ] **TL-T03 The range, or the free value (B-461's other half).** Not in this change. A brand range a product picks
  inside (`--target-compact` 24, `--target` 32, `--target-touch` 44), or a free value per foundation checked against
  the same minimums. It changes the contract from a value to a range in `tokens.css`, the reference stylesheet and the
  checks, so it needs its own delta. The evidence is lesson 11 (2026-12-14) and the graph editor, which uses 32 and
  24 on one screen.
