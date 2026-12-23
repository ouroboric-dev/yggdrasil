---
title: Charter
status: accepted
date: 2026-10-12
related: [users.md, roadmap.md, design/2026-10-11-yggdrasil-v0-design.md, ../5-research/2026-12-23-operator-journey-audit.md]
style: direction
---

# Yggdrasil product charter

This charter sets direction for Yggdrasil, the agentic factory, within the
[Ouroboric charter](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/1-company/charter.md).
Every Yggdrasil design doc must conform to it; a design doc that doesn't stops for a human. It was
written retroactively on 2026-10-11 from the founding brainstorming sessions (the product kickstart).
Amended on 2026-10-17 to admit the **Asgard realm**, which kickstarts companies and products. It
takes over the direction of the superseded
[Asgard product charter](https://github.com/ouroboric-dev/asgard/blob/main/docs/1-product/charter.md).
Amended again on 2026-10-17 (founder): Yggdrasil is **the agentic factory**, since its nine realms
make more than software (see
[the realms](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/7-branding/story/naming-and-mythology.md#the-realms)).
Amended on 2026-10-18 (founder) to admit **Ginnungagap**, the realm whose domain is realms. It stands
outside the nine domain realms and creates realm leaves through `ygg run`, checked against a realm
readiness checklist (see the
[Ginnungagap and Voluspa design doc](design/2026-10-18-ginnungagap-design.md)).
Amended on 2026-12-23 (founder), from the decisions that the
[operator-journey audit](../5-research/2026-12-23-operator-journey-audit.md) records (section 5, decisions 1 and 2).
The charter now says what Yggdrasil is made of and when to use it. **Asgard is again a product of its own**, beside
Yggdrasil, with its own charter: this reverses the first amendment of 2026-10-17. The words "Asgard realm" in the
design docs written before this date mean Asgard.

## Vision

Anyone can assemble a trustworthy agentic factory for their own use case: agents build, humans
steer.

## Mission

Build an open, modular agentic factory that measurably improves with every run, and document every
lesson of building it, so anyone can run, adapt and trust their own.

## What Yggdrasil is made of

Yggdrasil ships three parts. The docs and the roadmap name each one as what it is:

1. **The engine.** It runs graphs, runs agents in sandboxes, stops at approval points and measures. It is general: it
   holds no operator's process.
2. **The reference factory.** Ouroboric's own graphs, realms, skills and standards. It is specialised on purpose,
   because tight guardrails are the reason to use a factory. It is a reference, never a requirement.
3. **The authoring path.** How an operator writes, pins and in time shares their own graphs, steps, realms, checks,
   skills and standards, for themselves, for a company or for one project.

Beside these stands **direction help**: [Asgard](https://github.com/ouroboric-dev/asgard), which helps an operator
define a company, a product, a brand and a design system. The factory reads what Asgard produces and builds with
more character for it. Each works without the other.

## Principles

Yggdrasil follows the [Ouroboric principles](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/1-company/charter.md#principles).
It adds three product-specific principles:

1. **No lock-in.** Models, agent tools, sandboxes, state stores, remotes and trackers are swappable.
   State lives in files and git, where every agent can read it.
2. **Modular by contract.** A factory is built from components that honour the Gungnir contract.
   Specialised factories are assembled, not rewritten.
3. **Guardrails are part of the product.** Sandboxing, approval points and the escape-attempt suite
   are features, tested like any other, and never weakened by the factory's own changes.

## Users and problems

Yggdrasil serves four groups (details in [users](users.md)). The operator comes first: someone who codifies their
own way of building software and wants agents to follow it, without giving up control, safety or the ability to
measure what they get. Then founders, who define a company or a product with Asgard, including people who have never
used a terminal; readers following the journey; and other factory builders comparing approaches.

An operator uses Yggdrasil for either of two reasons:

- **A software lifecycle they control.** A clear, well-defined process where the software follows their standards and
  best practices, with full control over where a human is in the loop and over the level of determinism.
- **Measured comparison.** To evaluate skills, agents, harnesses and whole development processes against each other,
  and find what works by measurement and not by feel.

It addresses three problems: agents left alone drift, grade their own work and break things in ways
that compound; frameworks hide the parts worth understanding; and there is little shared, measurable
ground for comparing factories. A fourth problem, that new ventures start building before they settle direction,
legal ground and brand, is Asgard's to address.

## North-star measures

- **Hidden acceptance score per unit of cost** (tokens, turns, dollars) on the benchmark set.
- **Human interventions per feature**, trending down without quality trending down.
- **First-pass rate**: features that pass their checks on the first attempt.
- **Escaped defects**: hidden tests failing where visible tests passed, trending to zero.

## Boundaries

- **Learning first** (from the Ouroboric charter); we measure success by shipping products and
  benchmarking.
- **Open source.** AGPL-3.0 for the factory code, MIT for templates copied into the products it builds.
  Products may be public or private, and hosted anywhere, at each operator's choice.
- **Narrow first.** Grow from specific realms and extract what is truly shared; no "one factory for
  everything" up front. The reference factory's realms and graphs stay specialised; an operator who needs another
  shape writes their own. The build realms come in this order: web SaaS, then games, then mobile. Ginnungagap makes
  new realms from what the existing realms truly share, once the web realms have run with real agents.
- **Direction is human.** The factory drafts and checks; people decide, and charter approval stops for a human in
  every mode.
- **The factory states what it needs of a project, and no more.** It needs the project's context and its standards.
  An umbrella repository is the recommended way to give them, and the reference; it is not a requirement.
- **Cost-conscious.** Start on a Claude subscription and free tiers; hard budget caps on every run.
- **Language and runtime:** Go; local first, cloud-ready through swappable interfaces.
