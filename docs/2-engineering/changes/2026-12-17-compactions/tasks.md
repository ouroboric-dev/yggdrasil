---
title: Tasks for Odin counts compactions
status: proposed
date: 2026-12-17
related: [proposal.md, delta.md]
style: spec
---

# Tasks: Odin counts compactions

How every task works: it starts from its repository's `origin/main`, in a worktree on a branch; it writes its test
first and sees it fail; it runs the repository's suite; it ends with one pull request, pushed with
`scripts/as-bot.sh` and opened with `scripts/pr-open.sh`. Fixtures use "Example Studio".

Sizes: S is under 100 changed lines, M is 100 to 400, L is more.

```text
CP-T00 (spike, LX-T16) ── CP-T01 (gungnir) ── CP-T02 (gleipnir) ── CP-T03 (odin) ── CP-T04 (yggdrasil, fold)
```

Nothing below starts before the founder approves this change. The spike found the marker (gleipnir#70).

## CP-T01 (gungnir, S): the field

- [ ] Test: a result with `compactions: 2` round-trips through JSON; a result without it encodes to the same bytes as before.
- [ ] Add `Compactions int` to the usage with `omitempty`; the ledger's usage event carries it.

## CP-T02 (gleipnir, M): the adapters

- [ ] Test: the scripted adapter reports the `compactions` of a step; opencode's stream with a marker (a scrubbed fixture from
  LX-T16) counts it and counts no extra turn; a stream without one reports zero.
- [ ] Count it in the opencode adapter by the marker the spike found (a synthetic `text` event with `metadata.compaction_continue`, one event after the summary step); the other adapters report none.

## CP-T03 (odin, M): metrics, compare and the record

- [ ] Test: `ygg metrics --json` has `compactions` for a session, a node and a run; `--compare` prints the row and omits it when
  both are zero; an old ledger reads as before.
- [ ] Implement them; keep the field in the run record.

## CP-T04 (yggdrasil, S): fold the delta

- [ ] Fold `delta.md` into the v0 spec and archive this change.
