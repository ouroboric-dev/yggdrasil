---
title: Delta for a binding API contract and scenarios
status: accepted
date: 2026-12-12
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../specs/2026-12-09-process-library.md]
style: spec
---

# Delta: v0 spec §4.2, §7.1, §9.3, §9.5, §13 and §18; process library spec §3.12

This delta holds the proposal's recommended answers. The founder approved every one of them on 2026-12-11 (the
proposal's Decisions), and the v0 spec and the process library spec hold this delta since CS-T00 folded it. Each
rule below applies only to a run of a graph that holds a binding contract: the graph `software-scenarios`. A run of
`software` keeps every rule as it is.

## v0 spec §4.2 The web realm graph

**Added**, after the list of stages:

> **The graph `software-scenarios`** (since 2026-12-11, backlog B-336; change
> [binding-contract-and-scenarios](../changes/2026-12-12-binding-contract-and-scenarios/proposal.md)) is a copy of
> `software` with a binding contract and scenarios. Its stages, beyond `software`'s:
>
> - **contract** (agent, after the `spec` approval point): writes the API's whole contract, one OpenAPI 3.1 document,
>   as the contract `ygg.contract/v1`. The contract's own validation, which the step runs with `check` and `submit`
>   as it drafts, MUST refuse a document that does not parse, that has a path outside `/api/`, that lacks the API
>   template's `GET /api/healthz`, that has an operation without an `operationId` or two with the same one, or that
>   has an error answer without a reason code. Odin publishes it to the project's `docs/contract/openapi.yaml`.
> - **scenarios** (agent, after `ui-design`): writes the product's scenarios as the contract `ygg.scenarios/v1`:
>   Gherkin feature files in which each scenario has one id tag (`@S01`) and one level tag, `@api` (HTTP only) or
>   `@browser` (through the web app). The contract's own validation, run the same way, MUST refuse a scenario that
>   does not parse, that lacks either tag, or that has a step line the runner's list of generic steps does not match.
>   A scenario's setup is written with the generic API steps, in Gherkin; the factory holds no step code for one
>   product. Odin publishes the scenarios to the project's `docs/scenarios/`, and no leaf holds them. The `scenarios`
>   approval point follows (§7.1).
> - **plan-bound** (agent, in place of `plan`): each task of the API leaf lists the `operations` it builds by
>   `operationId`; each task lists the `scenarios` it unblocks; no task carries contract text. `operations` and
>   `scenarios` are optional fields of `ygg.plan/v1`; a plan without them stays valid.
>
> **The binding contract.** Readiness MUST refuse an operation that no task builds or that two tasks build, an
> `operations` entry the contract lacks or on a task outside the API leaf, a scenario that no task names, a task that
> names an unknown scenario, a `@browser` scenario that no web task names, and a scenario whose last naming task, in
> build order, comes before a task that builds an operation the scenario calls. `init` MUST write the contract as the
> API leaf's `leaf.contract` file and as the web leaf's `leaf.contract_copy.path`, and commit both. Odin MUST give each
> leaf check the contract's hash as `YGG_CONTRACT_SHA256`, and the operations of the done tasks and of the task being
> built. A leaf whose contract file or copy does not have that hash MUST fail the check with a failure of the kind
> `policy`. An implementer that finds the contract wrong MUST answer `blocked`; it MUST NOT change the contract.
>
> **The scenarios that are due.** For a task, they are the scenarios whose naming tasks are all done, and those for
> which the task is the last naming task not done. A scenario whose naming task was given up MUST NOT run, and the
> run's record MUST list it.

## v0 spec §7.1 The approval points

**Added**, a row after `ui`:

> | `scenarios` | scenarios and the binding contract ready, before planning (graphs with scenarios) | stop | stop | auto |

**Added**, after the table's paragraph on hard approval points:

> **The scenarios gate** (since 2026-12-11, change
> [binding-contract-and-scenarios](../changes/2026-12-12-binding-contract-and-scenarios/proposal.md)). The `scenarios`
> approval point's page MUST show the binding contract beside the scenarios: the contract binds every task, so it
> passes an approval point, and this is the first after it is written. The point adds a stop and changes no other: it
> tightens and loosens nothing. Adding it is still a change to approval points, so it is a `guardrail-change`: the
> founder's approval of the change is that approval (2026-12-12), and the pull request that adds it MUST say that it
> touches a guarded path and adds a stop.
>
> **A disputed contract.** When an implementer of a graph with a binding contract answers `blocked` with
> `contract: true` (the escalation `contract-disputed`, §7.3), the escalation MUST stop for a person in step-by-step and key-points. The person's ruling MUST run the
> `contract` and `scenarios` stages again with the ruling as `rejection`, and the `scenarios` approval point MUST show
> what changed. Odin then writes the new contract into both leaves and starts the task again. In unattended mode the
> task is given up with the reason `contract-disputed`, unless the override `gates: { escalation: stop }` (§7.2) stops
> the run, as for any escalation.
>
> §7.3, **added** after `reviewer-blocked`: `contract-disputed` (since 2026-12-12) is raised instead of
> `implementer-blocked` when, in a graph with a binding contract, the implementer's `blocked` answer says
> `contract: true`. Its record MUST carry what the implementer says is wrong. A `blocked` answer without
> `contract: true` stays `implementer-blocked`. Its ruling is §7.1's.

## v0 spec §9.3 Infrastructure target

**Modified**, the bullet on the API's paths.

Was:

> - Every path of the API's contract MUST start with `/api/`, and the API MUST serve each operation at that path, its
>   health route at `/api/healthz` included: the path of the contract, the path the browser asks for and the API's
>   route are one string (change [2026-12-10-api-seam](../changes/2026-12-10-api-seam/proposal.md)). The API MUST answer
>   404 to a path it has no route for. The acceptance run calls every operation of the contract through the web leaf
>   and fails one that gets an answer the contract does not declare, or the answer of a path with no route.

Becomes:

> - Every path of the API's contract MUST start with `/api/`, and the API MUST serve each operation at that path, its
>   health route at `/api/healthz` included: the path of the contract, the path the browser asks for and the API's
>   route are one string (change [2026-12-10-api-seam](../changes/2026-12-10-api-seam/proposal.md)). The API MUST answer
>   404 to a path it has no route for. The acceptance run calls every operation of the contract through the web leaf
>   and fails one that gets an answer the contract does not declare, or the answer of a path with no route. In a run
>   with a binding contract (§4.2), it calls only the operations of the done tasks and of the task that moves.

## v0 spec §9.5 The check ladder

**Modified**, rung 4, the authorisation harness (quoted without its list markers).

Was:

> **two-tenant authorisation harness**: every OpenAPI route that takes a resource ID MUST have a
> registered test. In that test, user B requests user A's resource and gets 403/404. The tests
> include "a client of gallery A can't open gallery B";

Becomes:

> **two-tenant authorisation harness**: every OpenAPI route that takes a resource ID MUST have a
> registered test. In that test, user B requests user A's resource and gets 403/404. The tests
> include "a client of gallery A can't open gallery B". In a run with a binding contract (§4.2), the routes are those
> of the operations Odin gives the check;

**Added**, at the end of rung 5, after its sentences on the store (quoted without the rung's indent). The rung's
own sentences stay as they are.

> In a graph with scenarios (§4.2), the scenarios that are due run after the leaf's rungs and before the reviewers,
> with playwright-bdd:
>
> - in a snapshot sandbox of the project, on the acceptance stack of the realm that runs them (`midgard-react`'s
>   acceptance image), with the task's leaf at the attempt's commit and every other leaf at the commit the project
>   records for it;
> - against the whole product, started as the acceptance run starts it; `@api` scenarios and every setup line go to
>   the API's own port, and `@browser` steps go through the web leaf's port;
> - typed: one failure per failing scenario, with its id, the failing step and the error; one failure and no
>   scenario when the product does not start; the kind `service` when a service does not answer;
> - within the graph's `scenarios-timeout` (default 15m), not the ladder's fixed limit.
>
> The implementer reads the scenarios its task names, as the input `scenarios`, and no leaf holds them. The pointer
> move's acceptance run runs the same scenarios.

## v0 spec §13 Testing the factory

**Added**, to the unit tests' list:

> - readiness with a binding contract: each refusal of §4.2 has a fixture;
> - the scenarios that are due: a scenario runs from the loop of its last naming task, never before, and never when a
>   naming task was given up;
> - a leaf check given `YGG_CONTRACT_SHA256` fails a changed contract or copy; without it, it does not look.

## v0 spec §18 Decision log

**Added**, four rows:

| Decision | Chosen | Main alternatives |
| --- | --- | --- |
| A binding contract and scenarios (2026-12-11, the founder: every recommended answer of Q1 to Q9; backlog B-336) | a new graph, `software-scenarios`, a copy of `software` (Q1): the whole OpenAPI contract before any code, binding; Gherkin scenarios run by playwright-bdd against the whole product, each due from the loop of the last task that names it (Q5); one finding per scenario | the contract grows task by task; implementer-written journeys; Karate or Robot Framework; a gate before the grade only; a copy of `software-checks-once` |
| The scenarios gate and a disputed contract (2026-12-11, the founder; binding contract Q2, Q6) | a soft approval point `scenarios` before the plan, whose page shows the contract beside the scenarios; a task that finds the contract wrong stops for a person, whose ruling runs the contract and scenarios stages again; unattended, the task is given up as `contract-disputed` | no stop, the scenarios on the plan gate's page; a gate `contract` of its own; an agent that rules |
| The scenarios' form and place (2026-12-11, the founder; binding contract Q3, Q4, Q7, Q8) | the scenarios step writes the setup in Gherkin with the factory's generic API steps; the scenarios live in the project's `docs/scenarios/`, never in a leaf; they run on `midgard-react`'s acceptance image; `@api` scenarios and setup lines call the API directly, browser steps go through the web port | TypeScript setup steps for each product; the web leaf's `e2e/`, protected by a list; a new image in `niflheim-local`; everything through the web port |
| Who builds the process library's parts of B-336 (2026-12-11, the founder; binding contract Q9) | this change's builders build the steps, the loop, the schemas and the graph; the process-library session reviews each pull request before it merges, and none is armed for auto-merge before that review | the process-library session builds them |

## Process library spec §3.12 `software` as parts

**Added**, after the list, and a line for the change in the list of changes after slice 1, at the top:

> - **Since 2026-12-11 (change 2026-12-12-binding-contract-and-scenarios):** Jormungandr also holds the steps
>   `contract`, `plan-bound` and `scenarios`, and the loop `implement-scenarios`, a copy of `implement` that runs the
>   scenarios that are due as its last rung and declares the input `scenarios`. Voluspa holds the graph
>   `software-scenarios`, a copy of `software` that uses them. `plan`, `implement` and `software` do not change, so
>   `software`'s fingerprint stays (§3.8). `plan-bound` is a copy of `plan`, and `implement-scenarios` of
>   `implement`: each MUST have a test that fails when it differs from its source outside its named sections. The
>   change's builders build these parts, and the process-library session reviews each pull request before it merges
>   (the founder, Q9).
