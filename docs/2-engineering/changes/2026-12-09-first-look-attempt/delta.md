---
title: Delta for a first look on the last attempt
status: accepted
date: 2026-12-09
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: v0 spec §4.2, §7.3 and §18

The founder chose the rule on 2026-12-09. The bound of a loop's attempts is stated in §4.2, not in §4.6. This delta
is not folded into the v0 spec yet (FL-T00).

## §4.2 The web realm graph, implement ⇄ check ladder

**Modified**, the last sentence of the item's first paragraph.

Was:

> After N attempts (default 3), the loop escalates (§7.3).

Becomes:

> After N attempts (default 3), the loop escalates (§7.3), unless the reviewers' first look came on the last of
> them; then it gets one attempt more, once (§7.3).

## §7.3 Exhausted loops

**Added**, a paragraph after the one on `check-unavailable`:

**A first look on the last attempt** (since 2026-12-09).

- When an attempt's checks all pass, it is the last within the loop's bound, no reviewer's report was taken for an
  earlier attempt of the loop, and a blocking finding is open after the last reviewer, the loop MUST NOT escalate
  with `attempts-exhausted`. It MUST get one attempt more.
- A loop MUST get that attempt at most once. The loop's state MUST keep the attempt of the reviewers' first look and
  the attempt given beyond the bound, and a rejection or a reopening (§4.5) MUST keep both.
- When the extra attempt ends with a blocking finding, the loop escalates with `attempts-exhausted`, and its detail
  MUST say that its last attempt was one more than the bound, and why.
- `ygg retry` gives a loop a new state (above): the retried loop may get the extra attempt once.

## §18 Decision log

**Added**, a row:

| Decision | Chosen | Main alternatives |
| --- | --- | --- |
| A first look on the last attempt (2026-12-09, the founder; B-310) | the loop gets one attempt more, once, when the reviewers' first look comes on its last attempt and they raise a blocking finding; a rejection or a reopening keeps it used | the attempts that failed a check counted on their own cap |
