---
title: Delta for the reviewers of one attempt side by side
status: proposed
date: 2026-12-10
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: v0 spec §6.1, §6.2, §7.4, §9.5 and §18

The founder chose the direction on 2026-12-10. This delta is not folded into the v0 spec yet (SB-T00).

## §6.1 How it works

**Modified**, the second item.

Was:

> Each run gets one rootless container per leaf, plus the runtime realm's services for the needs of the leaf's realm
> and of the realms of the leaves it consumes (§9.3, §9.4), via compose.

Becomes:

> Each run gets one rootless container per leaf, plus the runtime realm's services for the needs of the leaf's realm
> and of the realms of the leaves it consumes (§9.3, §9.4), via compose. Each reviewer of a loop gets a sandbox of
> its own on the leaf (§9.5): the leaf and its git directory mounted read-only, the factory layer with no stack and
> no service, and the run's model APIs as its only egress. Odin MUST start it the first time the reviewer is asked,
> MAY keep it for the reviewer's later rounds on that leaf, and MUST stop it as it stops the leaf's.

## §6.2 Hardening

**Modified**, the item on mounts.

Was:

> **Mounts:** the sandbox MUST mount only the leaf working tree, plus its git directory read-only (§3.3).

Becomes:

> **Mounts:** the sandbox MUST mount only the leaf working tree, plus its git directory read-only (§3.3). A
> reviewer's sandbox MUST mount the working tree read-only too, and the driver MUST refuse to start one that does
> not.

## §7.4 Budget cap

**Added**, a paragraph after the one on `max_tokens`:

**Reviewers side by side** (since 2026-12-10). The meter MUST be asked before each session, as for any session. A
loop's reviewers MAY run at the same time only while every cap that is set is under 80% used. Past that, they MUST
run one after another. Sessions that run at the same time MUST share the turns the caps still allow: the turns
given to one, added to those given to the others still running, MUST NOT pass what the caps allow. Below the 80%
line, the reviewers of one round together MAY pass a dollar or token cap by what they spend beyond what was left.

## §9.5 The check ladder

**Modified**, item 6, the sentences after "vendored and invoked explicitly".

Was:

> In an attempt whose checks all pass, every reviewer of the loop MUST look, whatever a reviewer before it found
> (since 2026-12-08), and the loop passes when no blocking finding is open after the last. A reviewer whose answer
> cannot be used, or that answers `blocked`, twice in a row, ends the round (§4.6, §7.3).

Becomes:

> In an attempt whose checks all pass, every reviewer of the loop MUST look, whatever a reviewer before it found
> (since 2026-12-08), and the loop passes when no blocking finding is open after the last. The reviewers that have
> not answered the attempt are asked at the same time (since 2026-12-10; §7.4 says when they are asked in order),
> each in its own sandbox (§6.1). Their reports MUST be taken in the order above, whatever order they come in. A
> reviewer whose answer cannot be used, or that answers `blocked`, twice in a row, ends the round (§4.6, §7.3).
> The other reviewers' answers in that round are still taken. The first reviewer, in that order, that ended the
> round decides the loop's outcome, and its escalation MUST name it.

## §18 Decision log

**Added**, a row:

| Decision | Chosen | Main alternatives |
| --- | --- | --- |
| The reviewers of one attempt side by side (2026-12-10, the founder) | asked at the same time, each in a read-only sandbox of its own; reports taken in the graph's order; one after another past 80% of a cap | one after another, as before; three sessions in the leaf's sandbox, with its emptied HOME and its kill-all loosened |
