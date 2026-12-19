---
title: Delta for guardrail-change in Odin
status: implemented
date: 2026-12-19
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: v0 spec §7.1, §7.2 and §15.4

Each rule below holds when this change is built. They apply to a repo that has a `guardrails.yaml`; a repo with
none, and no baseline above it, guards nothing (the tree design's §10, rule 6).

## v0 spec §7.1 Approval points

**Modified.** The sentence "It is active from self-hosting stage 1 (§15.4)." becomes:

> It is active. Odin MUST stop at it, in every mode, when a task's work would land a change to a path that the
> repo's `guardrails.yaml` guards.

**Added**, after that paragraph:

> **What the stop compares.** Before a task's work lands in a leaf (`merge.Land`), and before a pointer moves in its
> parent (`pointer.Move`), Odin MUST compare every path that the landing changes with the repo's list. Added,
> changed and deleted paths count, and so do both sides of a rename. Odin MUST read the list as it stood at the
> task's start commit, never the task's own, and `guardrails.yaml` itself MUST always be guarded, whether or not it
> lists itself. Removing or emptying it MUST stop. A move of a submodule's pointer matches a guarded path that
> names the submodule.
>
> **What the person sees.** The gate file MUST name each changed guarded path with the `why` of the entry that
> matched it. A path that two entries match is named once, with both reasons.
>
> **Odin's pins.** A commit that Odin made to pin a graph or a library MUST NOT stop, and only such a commit. It is
> one that changes `umbrella.yaml` alone, and in it only the graph, the graph version or a library pin. Odin MUST
> decide this from the parsed file before and after. A commit that changes any other key, any other file, or a
> pin and anything else, MUST stop.

## v0 spec §7.2 Mechanics

**Added**, to the list:

> - **A guardrail waiver.** `ygg approve` at `guardrail-change` waives the stop for the next land or move of that
>   node, and for nothing after it. A waiver is its own record: an approval at `shrink-guard` MUST NOT excuse a
>   guardrail stop, and one at `guardrail-change` MUST NOT excuse a shrink. A run saved before this change MUST
>   resume as before.

## v0 spec §15.4 Self-hosting

**Modified.** "`guardrail-change` is a hard approval point. It reads each repo's `guardrails.yaml`, with the
baselines of the umbrellas above it." becomes:

> `guardrail-change` is a hard approval point. Odin reads each repo's `guardrails.yaml` (the baselines of the
> umbrellas above it are the change `guardrail-baseline`'s).

The rule "The security suite MUST NOT shrink without `guardrail-change`." is unchanged and not yet enforced; it is
the change `guardrail-baseline`'s.
