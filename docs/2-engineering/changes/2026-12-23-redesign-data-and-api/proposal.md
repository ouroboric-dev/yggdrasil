---
title: "Redesign that changes data and API: proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

A person has a product that runs: a web app, an API and stored data. Their next version changes what it does, not only
how it looks. `redesign` cannot build it: the data model, the routes and the client calls stay as the code has them
([redesign graph](../2026-12-23-redesign-graph/proposal.md)). The first product that needs this is a private photo
gallery whose next brief adds chapters, a portfolio type and analytics, and drops self sign-up and password reset.

## Goals

- `redesign` changes stored data and the API of an existing API leaf, where the approved proposal asks.
- The product keeps passing its acceptance run after every pointer move.
- The change is proven with scripted agents before any paid run.

## Non-goals

- A new leaf, a removed leaf, a rewired one, or another realm or realm version.
- Carrying stored data from the old shape to the new one as a checked promise.
- Keeping a screen unchanged: a redesign still marks every screen redesigned or removed.
- Any change to Gungnir, Odin or Gleipnir.

## What changes

Three prompts of `jormungandr`, their tests, and one smoke. No contract changes: the spec, plan and proposal schemas
hold what is needed.

- **`redesign-spec`.** The rule "stay as the code has them" holds for all that the proposal does not ask to change. For
  what it does ask, the spec states the data model and the operations before and after. A data change is a new
  migration file. It lists each operation and each stored item that goes.
- **`redesign-plan`.** It orders API work so that each pointer move is accepted, as below.
- **`redesign-conformance`.** A change of data or of an operation that the proposal does not ask for is a deviation,
  and so is stored data dropped without the proposal saying so.

### The order: add, move, remove

A pointer move of the API runs the web realm's acceptance check. That check refuses an API that removes or changes
anything the web app's copy of the contract still has. It also runs the web app's end-to-end tests, as they then are,
against the new API. So a plan has three stages:

1. **Add.** API tasks add operations, fields and tables. What the web app uses stays and behaves as before.
2. **Move.** Web tasks copy the new contract and move to it, screen by screen.
3. **Remove.** API tasks remove what no screen uses.

A change of an operation's shape or behaviour is an added operation and a removed one, not an edit in place.

## What stays refused

| Case | How it stops |
| --- | --- |
| A change the proposal does not ask for | Conformance reports a deviation, and a person decides at the spec gate |
| A new or rewired leaf, or another realm version | `init` refuses the leaves file |
| An operation removed while the web app still uses it | The acceptance run refuses the pointer move |
| A public operation with no entry in `authz.json` | The authorisation check fails |
| An edit of an existing migration | A rule of the leaf's `AGENTS.md` and its reviewers only; no check was found |
| Forms, accounts or data on a product with no API leaf | `redesign-spec` blocks, as today |

## How the inputs reach the run

- **The brief.** `ygg run --brief` reaches the proposal. The proposal is what the person approves, so it lists every
  change of behaviour and data. The same brief is also given as a resource file (`--resources`), which `proposal`,
  `redesign-spec` and `redesign-plan` read for exact words and values. It asks for nothing that the proposal does not.
- **Logo and glyphs.** They are files of the design input folder. Odin copies the whole folder into the web leaf's
  `design/`. A prototype shows the logo and a placeholder only, so other glyphs are first seen in the built app.

## Proof before any paid run

A smoke with scripted agents on a real engine, on a product that has an API leaf and stored data:

- the redesign adds a table by a new migration and adds an operation, moves the web app to it, then removes an old
  operation and its use;
- the run ends done, with every check and every pointer move passing;
- a second case removes first, and the pointer move is refused.

The leaves' checks, `oasdiff`, `sqlc` and the acceptance run are the real ones. The prompts are not exercised: no real
model has run this.

## Fallback

If the smoke shows that this does not work without an engine change, we stop. The gallery is then built afresh with
`software` in a new project. Its first version never went to production, so no data is lost.

## Steps

1. `engine/jormungandr`: the three prompts, tests first.
2. yggdrasil: the pointer move and the smoke. `voluspa` re-pins `jormungandr`.

## Success criteria

- The smoke above passes, both cases.
- A redesign whose proposal asks for no data or API change gives a spec that keeps them, as today.
- The tests of the three prompts fail before their change.

## Risks

- **Order.** Only the plan prompt asks for add, move, remove. A plan in another order is found at a pointer move, after
  the task is paid for.
- **Size.** One spec session and one plan session carry the whole next version. The first version was 9 screens and 27
  tasks. The next looks like about 20 screens.
- **Never done.** No run or smoke is known that changed the contract of an API leaf that the run did not create.

## Approaches

| | How | Trade-off |
| --- | --- | --- |
| **A** (recommended) | Widen `redesign`'s three prompts | Small. The order rests on the prompt. |
| B | A new graph for data and API changes, then `redesign` | Two runs and two sets of approvals; the screens still move with the API |
| C | Build afresh with `software` | No work on the factory. The built product is thrown away. |

## Open choices

| Choice | Options | Recommendation |
| --- | --- | --- |
| Where the brief's detail lives | proposal plus the brief as a resource; or the brief as a new input of the steps | Resource: no step changes its inputs, and the approval stays on the proposal |
| Enforcing the order | prompt only; or a new Odin check of the plan | Prompt only. Add a check if a run shows the need |
| One run or two | one; or photographer side, then family side | One. A second redesign redraws every screen again |
| Dropping stored data | allowed when the proposal says so; or never | Allowed, and listed in the spec |
| Editing an old migration | rule only; or a new `helheim-go` check | Rule only for now; a backlog item |
