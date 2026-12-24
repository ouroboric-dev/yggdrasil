# Yggdrasil docs

Yggdrasil is an open-source agentic factory by [Ouroboric](https://github.com/ouroboric-dev). It's
a Go orchestrator that turns a written brief into verified work: software first, and in time games,
art and research. It runs coding agents in
sandboxes, through loops and human approval points. Start with the [charter](1-product/charter.md) and
the [v0 design doc](1-product/design/2026-10-11-yggdrasil-v0-design.md).

| Folder | What's there |
| --- | --- |
| [`1-product/`](1-product/charter.md) | direction: vision, users, roadmap, design docs |
| [`2-engineering/`](2-engineering/specs/README.md) | living spec, specs, change proposals, plans, [backlog](2-engineering/backlog.md) (frozen: new tasks go to the company's task tracker) |
| [`3-using/`](3-using/README.md) | for operators (Diátaxis) and runbooks |
| [`4-ways-of-working/`](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) | [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) and the [docs standard](https://github.com/ouroboric-dev/ouroboric/blob/main/standards/docs.md) |
| [`5-research/`](5-research/curation.md) | research briefs and curated sources |
| [`6-journal/`](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/6-journal/README.md) | the journey: challenges, solutions, results |
| [`7-branding/`](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/7-branding/README.md) | story, identity, voice, prompts, assets |
| [`standards/`](../standards/README.md) | the rules this repo obeys, on top of [ouroboric's](https://github.com/ouroboric-dev/ouroboric/blob/main/standards/README.md) |

A run follows a graph from [Voluspa](https://github.com/ouroboric-dev/voluspa) and builds each leaf in a realm.
[Niflheim](https://github.com/ouroboric-dev/niflheim-local) holds the services a product runs on and the product
start.
How to name a graph is in [operations](3-using/operations/README.md#name-a-graph). How to create a realm is in
[Create a realm](3-using/how-to/create-a-realm.md). How to see a graph as a map is in
[See a graph](3-using/how-to/see-a-graph.md).

This repo follows its own [documentation standard](https://github.com/ouroboric-dev/ouroboric/blob/main/standards/docs.md).
Every product that Yggdrasil builds uses the same standard.
