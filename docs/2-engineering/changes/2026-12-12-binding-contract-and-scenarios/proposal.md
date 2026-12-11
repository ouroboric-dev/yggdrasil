---
title: A binding API contract, and scenarios that each task unblocks
status: accepted
date: 2026-12-12
related: [delta.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../specs/2026-12-09-process-library.md, ../2026-12-09-contract-input/proposal.md, ../2026-12-10-api-seam/proposal.md, ../2026-12-11-checks-run-once/proposal.md]
style: direction
---

# Change proposal: a binding API contract, and scenarios that each task unblocks

## Bottom line

Twice, the factory built a product that scored 0, and every check passed. The web app and the API disagreed on
an address. The tests that should have caught it were written by the same agent that wrote the code, and they
pretended to be the API instead of calling it. Nothing that the builder did not write checked what the product does.

This change adds a new way to build, as a **new graph** beside today's, so the two can be run on the same brief and
compared:

1. **The API's contract is written whole, before any code, and it binds.** A new step writes every request and
   answer of the API in one file. Tasks build it as written. A task that finds it wrong stops, and only a ruling
   changes it.
2. **Plain-English scenarios say what the product must do.** A second new step turns the contract, the spec and the
   screens into short Given/When/Then stories, such as "When I sign up with an email that is already in use, the
   page says 'Email already in use'". A tool called playwright-bdd runs them against the real product, through a real browser and real
   requests.
3. **Each task names the scenarios it unblocks.** A scenario starts to run with the last task that names it. From
   then on it runs for every task, so the product cannot quietly break again.

The founder chose the direction, the single contract, the timing and the tool (backlog B-336, 2026-12-10 and
2026-12-11). This proposal is the design. It asked nine questions, each with a recommended answer. The founder
approved every recommended answer on 2026-12-11 (Decisions, below).

**It is in two stages.** Stage 1 is the binding contract. Stage 2 is the scenarios. Each stage is proved for free
before the next starts. One paid run at the end measures the whole, with its own yes and cap.

**The process-library session has reviewed it.** The new steps, the new loop, the new graph and every change to
Gungnir's schemas are that session's area. Its review is folded in below. It asks that this change's builders build
those tasks, and that it reviews them before they merge (Q9).

## Decisions (the founder, 2026-12-11)

The founder merged this proposal (yggdrasil#250) and its review follow-up (yggdrasil#252), and said to go with Q9 as
recommended. The founder approved every recommended answer:

- **Q1: a copy of `software`.** The new graph `software-scenarios` copies `software`, so a comparison measures this
  change alone. It does not copy `software-checks-once`.
- **Q2: a new approval point `scenarios`, before the plan.** It stops in step-by-step and key-points and passes on
  its own in unattended runs. Its page shows the binding contract beside the scenarios. There is no gate `contract`
  of its own.
- **Q3: the scenarios step writes the setup**, in Gherkin, with the generic "I call *operation*" step. The factory
  owns no step code for one product.
- **Q4: the scenarios live in the project's `docs/scenarios/`**, never in a leaf.
- **Q5: a scenario starts to run in the loop of the last task that names it**, then in that task's move and every
  later task.
- **Q6: a task that finds the contract wrong stops.** In step-by-step and key-points a person writes a ruling, and
  the contract and scenarios steps run again with it. In an unattended run the task is given up with the reason
  `contract-disputed`.
- **Q7: `midgard-react` runs the scenarios**, in its acceptance image.
- **Q8: API scenarios, and the setup lines of browser scenarios, call the API directly.** Browser steps and the
  contract probe still go through the web port.
- **Q9: this change's builders build the tasks in the process library's area.** The library session reviews each of
  those pull requests before it merges, and none is armed for auto-merge before that review.

The delta holds these answers, and CS-T00 folds it into the v0 spec and the process library spec.

Two rulings followed on 2026-12-12, when the fold showed gaps (yggdrasil#254):

- **A contract dispute is its own escalation reason.** `contract-disputed` is given by an implementer's `blocked`
  answer with `contract: true`; without it, the answer stays `implementer-blocked`. The override
  `gates: { escalation: stop }` applies to it as to any escalation, so an unattended run stops when its config says so.
- **Adding the `scenarios` approval point is a `guardrail-change`.** It tightens, but it still changes the approval
  points. The founder's approval of this change is that approval, and the pull request that adds the point says it
  touches a guarded path and adds a stop.

## Why

- **The product scored 0 as built, twice.** In proof run 1 and in the rebuild of 2026-12-09, the web server and the
  API disagreed on the `/api` prefix (B-193). Every call from the browser reached no route.
- **The acceptance run passed every time.** It starts the real product at each pointer move
  (`midgard-react/devcontainer/checks/accept-e2e.sh`), then runs the web leaf's own Playwright specs. In the
  rebuild, all 8 specs that touch the API answer every call with a stand-in (`page.route`), so no request reached the
  real API (change `2026-12-10-api-seam`).
- **The contract probe is a floor, not a test of behaviour.** It calls each operation once with an empty body and
  checks the seam (`midgard-react/devcontainer/checks/lib/probe.mjs`). It cannot tell that a wrong PIN is refused.
- **The contract has no whole form before the code, so it drifts.** The spec's `interfaces` field is prose
  (`gungnir/schema/spec.go`). The plan gives each task a fragment of OpenAPI text (`contract` in
  `gungnir/schema/plan.schema.json`; `jormungandr/steps/plan/prompt.md`). The API implementer adds each fragment to
  `openapi.yaml` "in the same change" (`helheim-go/prompts/implementer.md`). In the rebuild, task T016 retyped the
  web leaf's copy and lost a rule (change `2026-12-09-contract-input`).
- **The spike showed that scenarios catch what the checks missed.** On a copy of the built client gallery, each of
  three playwright-bdd scenarios failed when the product broke its rule, the `/api` break included, and none was
  flaky in 10 runs
  (the spike ST-T01, plan `2026-12-11-scenario-tool-spike`, in
  [yggdrasil#249](https://github.com/ouroboric-dev/yggdrasil/pull/249); its report stays in the operator's folder).

## What changes, stage by stage

The new graph is `voluspa/graphs/software-scenarios`, a copy of `voluspa/graphs/software` (Q1) with the nodes below.
Its header comment says where it came from and why (B-336). `software` does not change.

```text
design ─► spec ─► conformance ─► [spec gate] ─► contract ─► ui-design ─► scenarios ─► [scenarios gate]
  ─► plan-bound ─► reuse review ─► ready (the plan check) ─► init ─► [plan gate]
  ─► for each task: implement ⇄ checks + scenarios ─► land ─► move (acceptance + scenarios) ─► grade ─► retro
```

### Stage 1: the binding contract

**The contract step** (new, `jormungandr/steps/contract`). It runs after the spec gate, so it builds on an approved
spec. It reads the spec, the design and the realms' rules, and returns one OpenAPI 3.1 document, as a new typed
output `ygg.contract/v1`. The output contract's own rules check it, with no new node kind:

- it parses as OpenAPI 3.1;
- every path starts with `/api/` (spec §9.3), and the template's `GET /api/healthz` is there;
- every operation has a unique `operationId`;
- every error answer carries a reason code, so a scenario can check the reason, not only the status (a lesson of the
  spike).

These rules are `ygg.contract/v1`'s validation. The step drafts its answer and runs `check`, then `submit`, as the
plan step does today (`jormungandr/steps/plan/prompt.md`), so a refusal reaches the step as a rule of its output
contract, while it drafts. Odin publishes the contract to the project's `docs/contract/openapi.yaml`.

**The plan step names operations, not fragments.** A new step, `jormungandr/steps/plan-bound`, is a copy of `plan`
with three changes: it reads the contract; each API task lists the `operations` it builds by `operationId`; and no
task carries contract text. The existing `plan` step does not change: editing it would change the fingerprint of
`software` (process library spec §3.8). A test fails when `plan-bound`'s prompt differs from `plan`'s outside its
named sections, as `software-checks-once` gets one against `software` (CO-T06), so a later change to `plan` is not
lost.

**The task fields are optional fields of `ygg.plan/v1`.** `operations`, and in stage 2 `scenarios`, are added to the
existing contract, not to a `v2`. A plan of `plan`, and of the change graph's `change-plan` (yggdrasil#242), stays
valid, because the readiness rules below apply only when the run has a binding contract.

**The plan check** (readiness, `gungnir/schema/ready.go`) refuses, when the run has a binding contract:

- an operation that no API task builds, or that two tasks build;
- an `operations` entry that the contract lacks, or one on a task outside the API leaf.

**Init puts the contract in both leaves.** It writes the contract as the API leaf's `openapi.yaml` (the file its realm
names in `leaf.contract`) and as the web leaf's copy (`contracts/api.openapi.yaml`, its `leaf.contract_copy.path`).
It commits both, as it commits the design input today (`odin/internal/engine/design.go`, `copyDesign`). There is one
contract: the two files are the same bytes, from one source. The web leaf's types are generated from its copy
(`npm run gen:api`), never typed by hand, as today.

**The checks follow the contract, only in this graph.** Odin gives the realm checks two inputs that only this graph
sets. Without them, every check behaves as today, so `software` is untouched:

- `YGG_CONTRACT_SHA256`, the contract's hash. With it, the API leaf's `openapi.yaml` and the web leaf's copy must
  have that hash. A change fails the check with the kind `policy`, as a protected file does today
  (`web-protected.sh`). This makes the contract binding.
- the built operations: the operations of done tasks and of the task being built. With them, the contract probe calls
  only those operations, and the API's authorisation rung asks for a cross-tenant test only for those
  (`helheim-go/devcontainer/checks/go-authz.sh`). Without the list, both would fail every early task: they read the
  whole `openapi.yaml`.

**A wrong contract stops the task.** The realms' implementer prompts gain one paragraph: when the contract is
binding, never change it. If the task cannot be built as written, answer `blocked` and say what is wrong. Q6 says
what happens next.

### Stage 2: the scenarios

**The scenarios step** (new, `jormungandr/steps/scenarios`). It runs after the UI design, so it knows each screen's
labels and buttons. It reads the spec, the contract, the design and the UI design, and returns the scenarios as a new
typed output `ygg.scenarios/v1`: feature files in Gherkin, each scenario with an id tag (`@S01`) and a level tag.
There are two levels:

- `@api` scenarios use only HTTP. They go straight to the API (Q8), so an API task can unblock one.
- `@browser` scenarios drive the web app through its port, as a person would. At least one web task must name each.

The output contract's validation checks every line against the factory's list of generic steps (below), through
the same `check` and `submit` as the contract. The step's prompt carries the
spike's lessons as rules: say exactly when a rule bites ("the sixth try", not "after five tries"), and check the
reason of an error, not only its status.

**The steps are the factory's, not the product's.** The spike needed 97 lines of TypeScript: 57 generic, 40 for
one product's setup. This design keeps only generic steps, which the factory owns once: "I open the home page",
"I choose X", "I enter X in Y", "the page says X", "no X control shows", and three for the API:
"I call *operation* with: *JSON*", "the answer is *status* *reason*" and "I keep *field* as *name*". The setup is
written with the API steps, in Gherkin, by the scenarios step (Q3). A step that checks that something is absent waits
for the page first, so a scenario writer cannot get that wrong (a lesson of the spike).

**The scenarios gate** (new soft approval point `scenarios`). The founder reads the scenarios in English and approves
them before the plan (Q2). This is where "after 5 wrong PINs" gets one meaning. The gate's page shows the contract
beside the scenarios: a binding contract must pass an approval point, and this one is the first after it is written.

**The new approval point tightens and loosens nothing.** It adds one stop; it removes none, and no existing stop
changes mode. `gungnir/gate.go`, where approval points are listed, will be on Gungnir's guarded list (the tree plan),
so the pull request that adds the point says that it touches a guarded path and adds a stop.

**The scenarios live in the project, never in a leaf** (Q4). Odin publishes them to `docs/scenarios/`. No implementer
can edit them, because no leaf holds them. Each implementer gets a read-only copy of the scenarios its task names, as
a new input `scenarios`, the way it gets the API contract today (`.ygg-inputs/`).

**Each task names the scenarios it unblocks** (a new task field, `scenarios`). The plan check also refuses:

- a scenario that no task names, and a task that names an unknown scenario;
- a `@browser` scenario that no web task names;
- a scenario whose last naming task comes before a task that builds an operation it calls. The generic
  "I call *operation*" step makes the operations of a scenario known, so the check is exact.

**The loop runs the scenarios that are due** (Q5). For a task, they are the scenarios whose naming tasks are all
done, and those for which this task is the last naming task left. They run as the last rung of the ladder, after the
leaf's own checks and before the reviewers:

- in their own sandbox, a fresh copy of the whole project: the task's leaf at the attempt's commit, the other leaf at
  the commit the project records for it;
- on the web realm's acceptance image, which has Go, Node, Playwright and the browser (Q7);
- with the product started as the acceptance run starts it (the API built and run on the sandbox's Postgres and S3,
  the web app built and served by the realm's own server).

**One finding per failing scenario, and one when the product does not start.** The runner reports each scenario as a
test, with the failing step and its error. If the product does not start, it reports one failure, "the product did
not start", and runs no scenario. A service that does not answer has the kind `service`, which the loop retries
without using an attempt (spec §9.5).

**The move runs them too.** The pointer move's acceptance adds the scenarios to `accept`, so no commit is recorded
with a due scenario failing. A scenario whose task was given up never runs; the run's record and the retro list it.

**It replaces two things.** It takes the place of the "journeys" that implementers would have written (an option of
the same discussion, never built) and of B-194's gate before the grade: the scenarios are that gate, at every task.

## What does not change

- The graph `software`, its steps (`plan` included), its loop and its prompts. Realm changes are switched on only by
  inputs this graph gives.
- The leaf's own checks, the implementer's own Playwright specs with their mock, and the acceptance run's oasdiff,
  probe and specs.
- Every approval point that exists, every sandbox rule and every write access. The change adds one approval point
  (`scenarios`) and one input folder; it removes none.
- The grade and its hidden suite. The scenarios are written by the factory from the spec; they never see a hidden
  test.

## What this does not do

- **It does not split the plan step's prompt into parts.** `plan-bound` is the second copy of `plan`, and the change
  graph (yggdrasil#242) adds a third, `change-plan`. Prompt parts that the plan's variants share would end the copies;
  they are worth a design of their own, later. Until then the drift tests keep the copies honest.
- **It does not version the plan's contract.** The new task fields are optional fields of `ygg.plan/v1`.

## A worked example: an email already in use

A client gallery lets a photographer sign up. The contract step writes, among other operations:

```yaml
paths:
  /api/auth/signup:
    post:
      operationId: signUp
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              required: [email, password]
              properties:
                email: {type: string, format: email}
                password: {type: string, minLength: 8}
      responses:
        "201": {description: The account is made and the session starts.}
        "409":
          description: The email is already in use.
          content:
            application/json:
              schema: {$ref: "#/components/schemas/Error"}
              example: {error: {code: email_taken, message: Email already in use}}
```

The scenarios step writes, from that contract and the sign-up screen of the UI design:

```gherkin
Feature: Sign up

  Background: a photographer already has an account
    Given I call "signUp" with:
      """
      {"email": "ana+{run}@example.com", "password": "a-long-password"}
      """
    Then the answer is 201

  @api @S01
  Scenario: The API refuses an email already in use, and says why
    When I call "signUp" with:
      """
      {"email": "ana+{run}@example.com", "password": "another-password"}
      """
    Then the answer is 409 "email_taken"

  @browser @S02
  Scenario: The sign-up form says the email is in use, and keeps it
    When I open the home page
    And I choose "Sign up"
    And I enter "ana+{run}@example.com" in "Email"
    And I enter "a-long-password" in "Password"
    And I choose "Create an account"
    Then the page says "Email already in use"
    And "Email" still holds "ana+{run}@example.com"
```

`{run}` is a value each run of a scenario makes, so no run meets an earlier run's email. The plan names them:

| Task | Leaf | Builds | Names | Its loop runs |
| --- | --- | --- | --- | --- |
| `gallery-T001` Sign up | API | `signUp` | S01, S02 | S01. S02 waits: T002 names it too. |
| `gallery-T002` The sign-up screen | web | | S02 | S01 (as a regression test) and S02 (as its gate) |
| `gallery-T003` Log in | API | `logIn` | S03 | S01, S02 and S03 |

At T001's move, the contract probe calls `getHealth` and `signUp`, not `logIn`, which no task has built yet. If
T002's web app called the API at a path without `/api`, as the rebuild's did, S02 would fail in T002's first
attempt, at `Then the page says "Email already in use"`. In the spike, the same kind of break made the page say
"Sign-up failed, check the details", and the scenario named the step and both texts.

## Open questions (answered: see Decisions)

Each has a recommended answer and what it costs. The founder approved each recommended answer.

- **Q1. Which graph does the new one copy?** Recommended: `software`. Then a run of the new graph differs from a run
  of `software` only by this change, so a comparison measures this change alone. The cost: if `software-checks-once`
  (B-380) proves better, a third graph that holds both is one more copy. The other way, copying
  `software-checks-once`, saves about 4.4 minutes a task, but that graph is not in Voluspa yet (its task CO-T06 is
  open), and a comparison would then measure two changes at once.
- **Q2. Do you approve the scenarios before the plan?** Recommended: yes, a new approval point `scenarios`. It stops
  in step-by-step and key-points, and passes on its own in unattended runs. The scenarios are the product's
  behaviour in English, so this is the one engineering document the founder can judge. The cost: one more stop a run.
  The other way: no stop, and the scenarios show on the plan gate's page.
  **Settled with the library session's review: the page shows the contract too.** A binding contract must pass an
  approval point, so the scenarios gate's page shows the contract beside the scenarios (the library session's pick,
  and the coordinator's). The other way: a soft gate of its own, `contract`, right after the contract step. It lets a
  person reject the contract before the scenarios are written from it, at the cost of a second stop that most founders
  cannot judge.
- **Q3. Who writes the setup of a scenario?** Recommended: the scenarios step, in Gherkin, with the generic
  "I call *operation*" step. The factory then owns no code per product, and the plan check knows which operations a
  scenario needs. The cost: setup lines read less like English than the spike's ("I call "createGallery" with…"
  against "a photographer has a gallery…"). The rule lines, which the founder reads, stay plain. The other way: the
  step writes TypeScript setup steps per product, which is product code that no check tests.
- **Q4. Where do the scenarios live?** Recommended: in the project's `docs/scenarios/`, never in a leaf. No
  implementer can edit them, because none has them, and an API task's scenarios do not live in the web leaf. The
  cost: an implementer cannot run them in its own session; it sees their results. The other way: in the web leaf's
  `e2e/`, protected by a list Odin passes to the realm's protected-files check.
- **Q5. When does a scenario start to run?** Recommended: in the loop of the last task that names it, so the agent
  that can fix it sees the failure, and then in that task's move and every later task. B-336 says "from the move of
  the last task", and "as a gate for the task that unblocked it"; this reading takes the second. The other way: only
  from that task's move, which gives the failure to the move's refusal, with 2 returns, instead of to the loop.
- **Q6. What happens when a task finds the contract wrong?** Recommended: the task stops. In step-by-step and
  key-points the run stops for a person, who writes a ruling in a sentence. Odin then runs the contract step and the
  scenarios step again with the ruling, shows what changed at the scenarios gate, writes the new contract into both
  leaves, and starts the task again. In an unattended run the task is given up with the reason `contract-disputed`,
  and the retro counts it. The cost: a stop for a person in attended runs. The other way: an agent rules, which keeps
  runs going but lets a model change a binding contract.
- **Q7. Which realm runs the scenarios?** Recommended: `midgard-react`, in its acceptance image, the only image with
  Go, Node, Playwright and a browser. playwright-bdd adds 43 MB (the spike). The cost: the scenario runner lives in
  the web realm, so a product with no web leaf has none; the spec step allows no such product today. The other way:
  a new image in the runtime realm `niflheim-local`, which has no image today.
- **Q8. Do API scenarios call the API directly or through the web app's port?** Recommended: directly, and so do the
  setup lines of browser scenarios. An API task can then unblock an API scenario, and a broken seam fails at the rule
  that breaks, not in the setup (a spike finding). The browser steps and the contract probe still go through the web
  port, so a seam like `/api` is still caught. The other way: everything through the web port, which is closer to a
  user, but makes a seam break look like a setup failure in every scenario.

- **Q9. Who builds the tasks in the process library's area?** These are the steps, the loop, the schemas and the
  graph: CS-T01 to CS-T03 and CS-T10 to CS-T12 and CS-T18. Recommended, as the library session asks: this change's
  builders (the run session's) build them, and the library session reviews each pull request before it merges, the
  steps, loop and schema ones above all. B-336 then does not wait on that session's capacity, and the session keeps
  the last word on its parts. The cost: builders new to those parts, so reviews may take longer. The other way: the
  library session builds them, which puts B-336 behind its own plan.

## Where today's code makes this hard

- **The loop's sandbox holds one leaf, and it is the implementer's own** (`odin/internal/run/sandbox.go`, `Runner`;
  `gleipnir/sandbox/config.go` mounts the leaf and its git dir). The web image has no Go. So the scenarios cannot run
  in the loop's sandbox. They need the snapshot sandbox of the acceptance run (`SnapshotRunner`), which:
  - needs a realm with an acceptance stack, and `helheim-go` has none: an API task's scenarios run on the web realm's
    image (Q7);
  - is started once per node, so each task's loop starts one more sandbox;
  - holds no `.git`, so the protected-files checks cannot run in it (they do not need to: they run in the leaf).
- **A check in the loop has a fixed 10-minute limit** (`ExecTimeout`, used in `odin/internal/engine/loop.go`,
  `captureSpec`). A build and start of the whole product, then the scenarios, may not fit. The scenario rung gets its
  own limit, a graph parameter (`scenarios-timeout`, default 15m).
- **The product start script cannot run in a sandbox.** `niflheim-local/templates/product/start.sh` runs Postgres and
  SeaweedFS as local programs, refuses root and never returns. The sandboxes give Postgres and S3 as services. The
  scenarios start the product as `accept-e2e.sh` does, from one shared part of that script.
- **The whole contract breaks two checks on early tasks.** The probe calls every operation of `openapi.yaml`, and the
  authorisation rung asks for a test for every operation with a path variable. Both need the built operations
  (stage 1).
- **Nothing keeps a file from an implementer today except lists baked into each realm image**
  (`midgard-react/devcontainer/checks/web-protected.sh`, `protected-common`, `helheim-go/devcontainer/checks/go-static.sh`).
  The API implementer is told to edit `openapi.yaml`. The contract's hash, given by Odin as the design input's is
  (`YGG_DESIGN_SHA256`), protects it without a new list.
- **The ladder stops at its first failing rung, and the acceptance and land checks are untyped**
  (`jormungandr/loop.go`; `runChecks` and `commandOn` in `odin/internal/engine/engine.go`). The scenario rung must
  run typed, as a loop rung does, to give one finding per scenario. At the move a failure stays one refusal, as today.
- **A step cannot change for one graph.** `plan` and `implement` are shared, and editing either would change the
  fingerprint of `software`. So the new graph needs copies, `plan-bound` and `implement-scenarios`, each with a drift
  test that fails when it differs from its source outside its named sections.

## How it is proved

**For free, at every task:** each pull request writes its test first, with scripted agents (`gleipnir/scripted`) and
the fake sandbox (`odin/internal/sandboxfake`). Among them:

- the plan check refuses each case above, one fixture each;
- in a scripted run, T001's loop runs S01 and not S02, T002's loop runs both, and a given-up task's scenario never
  runs and is listed;
- the probe and the authorisation rung, given a list, cover only it; given none, they cover all, as today;
- a change to the binding `openapi.yaml` fails a check of each leaf; with no hash, nothing changes;
- the runner, on a fixture product, gives one finding per failing scenario, and one finding when the product does not
  start.

**For free, end to end:** the content smoke kit (`odin/testdata/smoke-content/`, run by
`ouroboric/scripts/ygg-smoke-content.sh`) runs the real realms on a real container engine with scripted agents. It
gains answers for the new steps and a run of the new graph alone, since it compares two graphs today. Its brief's
`GET /api/version` gets one API scenario and one browser scenario. A second run has the web task call the API
without the `/api` prefix on purpose, and the browser scenario must fail in that task's loop.

**Paid, at the end, with the founder's own yes and cap (CS-T20):** the client gallery benchmark (B-342) on the new
graph, beside the last `software` run. It would show the grade as built (the founder's hand grade gave 0 twice), how
many scenario failures the loops caught and fixed, how many tasks were given up for a disputed contract, and the
minutes and dollars a task against the last run.

## Size

Stage 1: seven pull requests, in `gungnir` (2), `jormungandr`, `odin`, `helheim-go`, `midgard-react` and the smoke
kit. Stage 2: ten, in `gungnir` (2), `jormungandr`, `midgard-react` (2), `odin` (3), `voluspa` and the smoke kit. Plus
this folder, its fold, and the paid run. Most are S or M; none is L. `tasks.md` has them.

New cost a run: two agent steps (contract and scenarios) and their gate, and per task one more sandbox, a product
build and start, and a few seconds a scenario (the spike: 3.6 s for three). The free smoke measures the per-task
minutes before any paid run.

## Coordination with the process library

The process-library session (ouroboric-66) owns the levels this change adds to, and has reviewed this proposal. Its
area:

- the steps `contract`, `plan-bound` and `scenarios` in `jormungandr/steps/`, and the loop `implement-scenarios` in
  `jormungandr/loops/` (a copy of `implement` with the scenario rung and the `scenarios` input), each with its drift
  test;
- Gungnir's schemas: `ygg.contract/v1` and `ygg.scenarios/v1` with their validation, the optional task fields
  `operations` and `scenarios` of `ygg.plan/v1`, the readiness rules, the loop's scenario rung, the built-in sources
  `contract` and `scenarios`, and the approval point `scenarios` (`gungnir/gate.go`, a path the tree plan guards);
- the graph `voluspa/graphs/software-scenarios`.

**Who builds them (Q9, the founder's answer):** this change's builders, the run session's, build every task, those
in the library's area included. The library session reviews each of those pull requests before it merges: the steps, the
loop and the schemas above all. A builder asks that session for its review when the pull request opens, and does not
arm auto-merge on it before that review.

Odin's engine is shared with that session: `odin/internal/engine/loop.go`, `odin/internal/run/state.go` and
`odin/internal/run/sandbox.go`. That session hears of each change to them before its pull request opens, and the
later of two overlapping pull requests stacks on the earlier.
