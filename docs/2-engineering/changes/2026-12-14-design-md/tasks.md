---
title: Tasks for the brand writes its own document
status: proposed
date: 2026-12-14
related: [proposal.md, delta.md]
style: spec
---

# Tasks: the brand writes its own document

How every task works: it starts from its repository's `origin/main`, in a worktree on a branch; it writes its test
first and sees it fail; it runs the repository's suite; it ends with one pull request, pushed with
`scripts/as-bot.sh` and opened with `scripts/pr-open.sh`. Fixtures use "Example Studio".

Sizes: S is under 100 changed lines, M is 100 to 400, L is more.

```text
DM-T01 (asgard) ── DM-T02 (yggdrasil, fold)
```

## Asgard

- [ ] **DM-T01 The writer.** Layer `asgard`. Size M. Depends on: nothing.
  - Done: the pull request of this branch.
  - Accept: `brand.sh design-md DIR` writes `docs/7-branding/DESIGN.md` in shape C — the front matter `brand-copy`
    reads (name, description, the four groups) and the canonical sections with five empty Named Rules — and refuses
    unset template values, an old token shape, a README without a title, a non-company folder and an existing
    document, each with code 2 and the finding named. It writes nothing else, and opens no connection.
  - Test, first: the tools shard block of `scripts/tests/brand.test.sh` (B-463), which fails before the change
    (`SHARD=tools bash scripts/tests/brand.test.sh`).
  - Evidence: the acceptance run — the writer's document as `brand-copy --source`, the product's copy passing
    `brand-copy --check`.

## Yggdrasil

- [ ] **DM-T02 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: DM-T01.
  - Done: the pull request of this branch.
  - Accept: brand tools spec §3.2 holds the `design-md` line; backlog B-463 says what shipped. The proposal and
    delta are `accepted` once the founder merges.
  - Test: the repository's pre-commit passes on the changed files (documents only).
