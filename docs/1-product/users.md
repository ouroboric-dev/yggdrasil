---
title: Users
status: accepted
date: 2026-12-23
related: [charter.md, ../5-research/2026-12-23-operator-journey-audit.md]
---

# Users

Yggdrasil is for the operator: someone who writes down their own way of building software and wants agents to
follow it. The other three kinds of user come after the operator.

This page was rewritten on 2026-12-23 from the founder's decisions that the
[operator-journey audit](../5-research/2026-12-23-operator-journey-audit.md) records (section 5, decision 1).

## The operator

An operator runs their own Yggdrasil instance to build products. They are a technical lead or a solo builder with
strong opinions about how software is built. They do not adopt someone else's process as it is: they codify their own
house rules, as graphs, checks and standards, and then trust the factory to hold them.

The first operator is the project's author. Ouroboric's own process is the reference: an operator may start from
it, change it, write their own, and in time share what works for them.

An operator works alone on a standalone project, or on a project inside a company. Inside a company, the company's
rules bind the project, and only the person who owns a rule loosens it.

### When to use Yggdrasil

Use it for either of two reasons:

- **A software lifecycle you control.** A clear, well-defined process where the software follows your standards and
  best practices, giving full control over where to have a human in the loop and the level of determinism needed.
- **Measured comparison.** You want to evaluate skills, agents, harnesses and whole development processes against
  each other, and find what works for you by measurement and not by feel.

### When not to use it

- For a one-off script.
- For exploratory work that has no checks to pass.
- When you want an agent to work with you directly in your editor.

## The other users

- **Founders:** people who define a company or a product (its charter, brand, design system and roadmap) before it is
  built. They do this with [Asgard](https://github.com/ouroboric-dev/asgard), a product of its own beside Yggdrasil,
  and the factory reads what they decide. The first is a self-employed photographer who has never used a terminal,
  with an operator assisting. The founder approves direction; the operator runs the factory.
- **Readers:** people following the journey through the journal and, later, blog posts.
- **Other factory builders:** people comparing factories through the shared benchmark format.
