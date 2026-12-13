---
title: Tasks for a binding API contract and scenarios
status: accepted
date: 2026-12-12
related: [proposal.md, delta.md]
style: spec
---

# Tasks: a binding API contract, and scenarios that each task unblocks

The founder approved the proposal on 2026-12-11, with every recommended answer (the proposal's Decisions). The
process-library session (ouroboric-66) has reviewed it; its points are folded in.

**Where it stands (2026-12-13):** CS-T00 to CS-T19 are done and merged. **CS-T20, the paid run, is pending:** the
founder deferred it for lack of tokens, and it starts only with the founder's own yes and cap. One question is open
for the founder (backlog B-336): whether the contract gets an approval point of its own.

How every task works:

- It starts from its repository's `origin/main`.
- It writes its named test first and sees it fail.
- It runs the repository's whole suite and pre-commit.
- It ends with one pull request opened with `ouroboric/scripts/pr-open.sh`. A pin moves in its own task's pull
  request.
- Fixtures use "Example Studio" and the content smoke's `GET /api/version`.

Sizes: S is under 100 changed lines, M is 100 to 400. **Library** marks a task in the process-library session's
area. The founder answered Q9 as recommended: this change's builders build it, and that session reviews its pull
request before it merges (the steps, the loop and the schemas above all); the builder asks for that review when the
pull request opens and arms no auto-merge before it. **Shared** marks an Odin
task that changes a file that session also changes (`odin/internal/engine/loop.go`, `odin/internal/run/state.go`,
`odin/internal/run/sandbox.go`). No task needs a paid run but CS-T20.

```text
Stage 1, the contract
CS-T00 (fold, after approval)
CS-T01 ── CS-T02 ──┬── CS-T03 ──────────────┐
                   └── CS-T04 ──────────────┤
CS-T05 ─────────────────────────────────────┼── CS-T07 (smoke, stage 1)
CS-T06 ─────────────────────────────────────┘

Stage 2, the scenarios
CS-T02 ── CS-T10 ── CS-T11 ──┬── CS-T12 ─────────────────────────────┐
                             └──────────── CS-T15 ── CS-T16 ── CS-T17 ┼── CS-T18 ── CS-T19 ── CS-T20 (paid)
CS-T13 ── CS-T14 ─────────────────────────┘                          │
CS-T07 ──────────────────────────────────────────────────────────────┘
```

CS-T08 (Gleipnir's session tool, added 2026-12-12) depends on CS-T01, and CS-T04 merges after it. CS-T09, its twin
for the scenarios (added 2026-12-12), depends on CS-T10 and CS-T11 (for the step's inputs), and CS-T15, the first
Odin task to pin a Gungnir that lists `ygg.scenarios/v1`, merges after it. CS-T14 depends on CS-T10 too, for the
corpus its runner's parser reads. CS-T11c (added 2026-12-12) gives `scenarios-timeout` its field; CS-T16 and CS-T18
depend on it.

Stage 2 starts when CS-T07 passes, so the scenarios are built on a contract that is proved.

## Yggdrasil

- [x] **CS-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's approval, with the answers.
  - Accept: the v0 spec and the process library spec hold the delta, with the founder's answers to Q1 to Q9.
  - Test: the repository's pre-commit passes on the changed files (documents only).
- [ ] **CS-T20 The paid run.** Layer `yggdrasil`. Size S. Depends on: CS-T19, and the founder's own yes and cap.
  - Accept: the client gallery benchmark (B-342) runs on `voluspa/software-scenarios`. Its report gives, beside the
    last `software` run: the founder's grade as built, the scenarios run per task, the scenario failures each loop
    caught and how many attempts fixed them, the tasks given up as `contract-disputed`, and the minutes and dollars a
    task. The numbers go to this change and to B-336.
  - Deferred (2026-12-13): the founder put the paid run off to a later session. It waits for the founder's yes and
    cap; stage 2 stops at CS-T19 until then.

## Stage 1: the binding contract

- [x] **CS-T01 The contract's output.** Layer `gungnir`. Size M. Depends on: nothing. **Library.**
  - Accept: `ygg.contract/v1` (a schema and its Go type) holds one OpenAPI 3.1 document. The contract's own
    validation, the one a step runs with `check` and `submit` as the plan step does, refuses a document that does
    not parse, a path outside `/api/`, no `GET /api/healthz`, an operation with no `operationId` or a repeated one,
    and an error answer (4xx, 5xx) whose body has no reason code. No node kind is added. It returns the list of
    operation ids.
  - Test, first: one fixture for each refusal, through the same validation `check` uses; the content smoke's
    contract passes.
- [x] **CS-T02 Tasks build operations.** Layer `gungnir`. Size M. Depends on: CS-T01. **Library.**
  - Accept: a task of `ygg.plan/v1` and of `features.json` takes `operations`, a list of operation ids. It is an
    optional field of `ygg.plan/v1`, not a new version, so a plan of `plan` or of `change-plan` (yggdrasil#242) stays
    valid. `CheckReady`, given a binding contract, refuses an operation that no task
    builds or that two build, an id the contract lacks, and `operations` on a task outside the leaf that owns the
    contract. Given none, it refuses nothing new.
  - Test, first: each refusal; a plan with no binding contract, and one with `operations` but no binding contract,
    checks as before.
- [x] **CS-T03 The steps `contract` and `plan-bound`.** Layer `jormungandr`. Size M. Depends on: CS-T01, CS-T02.
  **Library.**
  - Accept: `steps/contract/` (input `spec`, `design`, `decisions`, `realm_rules`, `rejection`, `refusal`, `date`;
    output `ygg.contract/v1`) and `steps/plan-bound/`, a copy of `plan` whose prompt reads the contract, gives each API
    task its `operations` and no task contract text. Its prompt marks the sections it changes. `steps/plan/` does
    not change, since an edit would change `software`'s fingerprint.
  - Test, first: both manifests parse; `plan`'s prompt hash is unchanged; `plan-bound`'s prompt says "operations" and
    never asks for contract text; **a drift test** fails when `plan-bound`'s prompt or manifest differs from `plan`'s
    outside its named sections, as CO-T06's test does for `software-checks-once`.
- [x] **CS-T04 Odin binds the contract.** Layer `odin`. Size M. Depends on: CS-T01, CS-T02. **Shared.**
  - Accept:
    - Odin publishes the contract step's output, which its output contract has validated (CS-T01), to
      `docs/contract/openapi.yaml`. No node kind is added.
    - Readiness gets the contract.
    - `init` writes the contract to the API leaf's `leaf.contract` file and the web leaf's `leaf.contract_copy.path`
      and commits both, as `copyDesign` does.
    - Every leaf check of such a run gets `YGG_CONTRACT_SHA256` and the built operations (the done tasks' and the
      current task's) in `YGG_OPERATIONS`, the move's acceptance run included.
    - A task's prompt lists its operations.
    - A run with no contract node behaves as today.
  - Test, first: a scripted run with a contract step: both leaves hold the same bytes after `init`; the checks of
    task 1 see only task 1's operations and `getHealth`; a run of `software` sets neither variable.
- [x] **CS-T05 The Go realm follows a binding contract.** Layer `helheim-go`. Size S. Depends on: nothing.
  - Accept: with `YGG_CONTRACT_SHA256` set, `go-static.sh` fails an `openapi.yaml` of another hash with the kind
    `policy`; with `YGG_OPERATIONS` set, `go-authz.sh` asks a cross-tenant test only for those operations; the
    implementer prompt says: when the contract is binding, never change it, and answer `blocked` with what is wrong.
    Without the variables, nothing changes.
  - Test, first: each case with and without the variables.
- [x] **CS-T06 The web realm follows a binding contract.** Layer `midgard-react`. Size S. Depends on: nothing.
  - Accept: with `YGG_CONTRACT_SHA256` set, `web-contract.sh` fails a copy of another hash with the kind `policy`;
    with `YGG_OPERATIONS` set, `lib/probe.mjs` calls only those operations; the implementer prompt gets the same
    paragraph as CS-T05. Without the variables, nothing changes.
  - Test, first: `TestTheContractProbe` gains a case with a list that leaves out an operation with no route, which
    then passes; the copy check with and without the hash.
- [x] **CS-T07 The free proof of stage 1.** Layer `ouroboric` and `odin` (the kit). Size M. Depends on: CS-T03 to
  CS-T06.
  - Accept: `ygg-smoke-content.sh` can run one graph alone (`--graph`, `--library`) and pass when it ends done.
    The kit gains answers for `contract` and `plan-bound`. A run on a draft graph (a Voluspa branch, by `--library`)
    ends done, both leaves hold the contract, and a scripted implementer that edits `openapi.yaml` is refused by a
    check.
  - Test, first: the script's own tests for the new options; the kit's answers load
    (`TestTheContentSmokeFilesLoad`).
  - Done: [odin#175](https://github.com/ouroboric-dev/odin/pull/175) (the kit) and
    [ouroboric#124](https://github.com/ouroboric-dev/ouroboric/pull/124) (`--graph`, `--library`). The draft graph is
    `voluspa/software-contract`, on Voluspa branch `software-contract-draft` at `851cbab`: a test-only draft with no
    pull request, since `software-scenarios` (CS-T18) is the only new library graph. Its run ended done, both leaves
    held the contract, and a check refused the implementer's first attempt, which edited `openapi.yaml`.
- [x] **CS-T08 The session tool knows the contract.** Layer `gleipnir`. Size M. Depends on: CS-T01. **Library.**
  Added 2026-12-12: the proposal missed it. A step checks its drafts with Gleipnir's `ygg-submit` (`check`, `submit`),
  which holds its own copy of each contract's rules; Odin's pin guard refuses a Gleipnir that does not know a
  contract its Gungnir lists, so CS-T04 waits on this task.
  - Accept: `ygg-submit` reads `ygg.contract/v1` and refuses what `APIContract.Check` refuses, with the same reasons.
    It parses YAML with one pinned package with no dependencies, installed with the image and never fetched at run
    time (the founder approved the second import the sandbox tools may load, 2026-12-12). `check` and `submit` take
    the draft as a file (`openapi_file`), so a step never retypes the document into a JSON string. Gleipnir's
    Gungnir pin moves in this task's pull request.
  - Test, first: Gleipnir's agreement test runs Gungnir's contract fixtures through both readers, and they agree.
    The fixtures live in Gungnir (`schema/testdata/contracts/`), so a rule and its cases land together.

## Stage 2: the scenarios

- [x] **CS-T10 The scenarios' output and the plan check.** Layer `gungnir`. Size M. Depends on: CS-T02. **Library.**
  - Accept: `ygg.scenarios/v1` holds feature files. Its check refuses Gherkin that does not parse, a scenario with no
    id tag or no level tag (`@api`, `@browser`), a repeated id, and a step line that matches no pattern of a given
    list. This is the contract's own validation, run by `check` and `submit`, as for CS-T01. It returns each
    scenario's id, level and the operations its "I call" lines name. A task takes `scenarios`, a list of ids, an
    optional field of `ygg.plan/v1`. `CheckReady`, given scenarios, refuses a scenario no task names, an unknown id, a `@browser`
    scenario no web task names, and a scenario whose last naming task comes before a task that builds an operation
    it calls.
  - Test, first: one fixture for each refusal, in Gungnir's shared corpus `schema/testdata/scenarios/` (labelled
    `ok` and `bad` fixtures, with their reasons, as `schema/testdata/contracts/`).
  - The reader (chosen 2026-12-12 with the library session): a reader of the subset of Gherkin the generic steps
    use, in the standard library, not `cucumber/gherkin`, which would be Gungnir's first outside dependency and would
    need a third import in the sandbox for CS-T09. The subset is strictly inside Gherkin: every file it accepts is
    valid Gherkin, with the same scenarios, tags and steps under `@cucumber/gherkin`, the parser of the runner
    (CS-T14). Every construct outside the subset is refused by name, never skipped:
    - **Accepted:** one `Feature:` per file, with free description lines; at most one `Background:` before the first
      scenario, with no tags; `Scenario:` with its tags on the lines above it; steps with `Given`, `When`, `Then`,
      `And` and `But`; a doc string fenced with `"""` right after a step that ends in `with:` (the JSON of
      "I call *operation* with:"); comment lines; blank lines.
    - **Refused, by name:** `Scenario Outline` and `Examples`, `Rule`, data tables (a step's JSON goes in a doc
      string), a doc string fenced with backticks or with a content type, `*` as a step keyword, tags on `Feature`
      (each scenario carries its own level), and `# language:` (the steps are English). Also refused: a step ending
      in `with:` with no doc string after it, and a doc string after a step that does not end in `with:`.
    - **Read as Gherkin compiles it.** Each scenario's steps are the Background's steps first, then its own, as
      `@cucumber/gherkin` compiles them (its pickles), so an operation called only in the Background counts for every
      scenario in the plan check. A doc string's content is what Gherkin makes of it: its indentation stripped
      relative to the opening `"""`, and an escaped delimiter unescaped (or refused by name).
    - The corpus holds an operation called only in the Background, an indented doc string, and a doc string with an
      escaped delimiter.
  - Added in review (gungnir#90, with the library session, 2026-12-12):
    - Step patterns are Cucumber Expressions with literal text, `{string}` and `{int}` only, matched as
      `@cucumber/cucumber-expressions` matches them; any other parameter type, `( )`, `/` and `\` in a pattern are
      refused by name. The corpus holds `steps.txt`, one pattern per line (the format of the realm's file, CS-T11),
      and `expressions.json`, pattern and step text pairs with the arguments each match gives.
    - Given a binding contract too, `CheckReady` refuses a scenario whose "I call" names an operation the contract
      lacks.
    - The output's own check, with no list given, matches no step line. The list and the contract reach the
      scenarios step's `check` and `submit` through CS-T11, CS-T16 and CS-T09.
  - Done: [gungnir#90](https://github.com/ouroboric-dev/gungnir/pull/90).
- [x] **CS-T09 The session tool knows the scenarios.** Layer `gleipnir`. Size M. Depends on: CS-T10, CS-T11.
  **Library.**
  Added 2026-12-12, for the reason CS-T08 was: `ygg-submit` holds its own copy of each output's rules, and Odin's pin
  guard refuses a Gleipnir that does not know an output its Gungnir lists, so CS-T15 waits on this task.
  - Accept: `ygg-submit` reads `ygg.scenarios/v1` and refuses what Gungnir's scenarios check refuses, with the same
    reasons, by its own port of the same subset reader: no new import in the sandbox. `check` and `submit` take the
    feature files as files, as `openapi_file` does. Its scenarios rules also read the step patterns and the contract
    from the step's workspace, where the step's inputs `scenario_steps` and `contract` put them (as its design rules
    read `design/`), and refuse a step line no pattern matches and an "I call" of an operation the contract lacks;
    with either file absent, they skip that rule and say so in a note that names the missing file (Odin's check,
    CS-T16, is the authority). The port keeps which problems end the reading
    of a file and which do not, so both readers give the same list of problems. Gleipnir's Gungnir pin moves in this
    task's pull request.
  - Accept, added in the reviews of CS-T11 and CS-T12 (gungnir#94, jormungandr#31):
    - `check` and `submit` take `features_dir`, the folder the `scenarios` step writes (`out/scenarios`): every
      regular `*.feature` file in it, in name order, each named by its file name, is a file of the answer. An entry
      that is not a regular `.feature` file (a folder, a link, `Notes.Feature`) and an empty folder are refused by
      name, never skipped. Both `ygg-submit` and Gleipnir's `submit.Document`, through which Odin reads the accepted
      input again, learn it.
    - A patterns file that is there but holds no pattern is an error, as Gungnir's `ParseStepPatterns` says; only an
      absent file is skipped with a note.
    - The port follows Gungnir's `ReadAgainst(steps, operations)`, where either list may be empty, and the corpus
      rule that a fixture's own `contract.yaml` replaces `answer/contract.yaml`.
  - Test, first: Gleipnir's agreement test runs Gungnir's scenarios corpus (`schema/testdata/scenarios/`) through
    both readers, with and without the patterns and a contract, and they agree; `features_dir` refuses each wrong
    entry and an empty folder.
  - Built in gleipnir#63 (2026-12-12). The tool reads the patterns from `inputs/scenario_steps.txt` and the contract,
    as YAML, from `inputs/contract.yaml`, because the `scenarios` step runs in a scratch session, whose inputs live
    under `inputs/`; Odin writes both files (CS-T16). It merged before the library session's review ended, so a
    follow-up pull request carries that review's findings. `submit.Document` keeps following a link that stays under
    `out/`, as its file form does: it reads only an answer `ygg-submit` accepted, and `ygg-submit` refuses a linked
    folder.
  - Done: [gleipnir#63](https://github.com/ouroboric-dev/gleipnir/pull/63),
    [gleipnir#64](https://github.com/ouroboric-dev/gleipnir/pull/64).
- [x] **CS-T11 The loop, the realm and the stop.** Layer `gungnir`. Size M. Depends on: CS-T10. **Library.**
  - Accept: a loop part takes `scenarios: true`; the built-in source `scenarios`, for a loop and its reviewers only
    (the task's own feature files, CS-T16); a realm's `pack.yaml` takes `scenarios: {check, steps}`, the acceptance
    check that runs them and the file of its step patterns; the soft approval point `scenarios` (the soft list, the
    gate enums, and the delta's row in the docs); the implementer's `blocked` answer takes `contract: true`.
  - Corrected in the build (2026-12-12, with the library session): there is no built-in source `contract`. A node id
    may not be a source's name, and stage 1 made `contract` the contract node's id, whose output `plan-bound` reads
    (CS-T03, CS-T04, CS-T07); the scenarios step reads it the same way. Gungnir holds no mode table: the delta's row
    for `scenarios` goes into Odin's gate decision with Odin's first Gungnir pin past this task (CS-T15), because
    Odin's mode table test reads every gate Gungnir lists.
  - Added in review (gungnir#92): `scenarios.steps` must lie under `devcontainer/checks/`, resolved inside the realm
    (no link out of it), so YG-HV-01 guards the patterns; and a loop with `scenarios: true` must declare the input
    `scenarios`, so its implementer sees the scenarios it is checked by.
  - Accept, added in review of CS-T10 (no task handed the patterns to the step's checks): the built-in source
    `scenario_steps`, the step patterns file of the web leaf's realm (`pack.yaml` `scenarios.steps`), for the
    `scenarios` step only; and one check of a scenarios answer given the step patterns and the binding contract's
    operation ids, which refuses a step line no pattern matches and an "I call" of an operation the contract lacks.
    Odin runs it (CS-T16) and Gleipnir's port follows it (CS-T09).
  - Test, first: each field validates and is refused where it does not belong; the approval point is known and
    soft, a graph can name it, and a factory's `auto` for it is refused as for `plan`; the answer check refuses each
    of its two cases, with the corpus' `steps.txt`.
  - The pull request body says that it touches `gate.go`, a path the tree plan puts on Gungnir's guarded list, and
    that it adds a stop: a soft approval point, which tightens and loosens nothing.
  - Done: [gungnir#92](https://github.com/ouroboric-dev/gungnir/pull/92),
    [gungnir#94](https://github.com/ouroboric-dev/gungnir/pull/94), and
    [midgard-react#66](https://github.com/ouroboric-dev/midgard-react/pull/66) (the realm's `pack.yaml`).
- [x] **CS-T11c The scenarios' time limit.** Layer `gungnir`, then `jormungandr`. Size S. Depends on: CS-T11.
  **Library.**
  Added 2026-12-12, agreed with the library session: the graph parameter `scenarios-timeout` must set a field, and
  no field held it, so CS-T15 used a fixed 15m.
  - Accept: a loop node takes `scenarios_timeout`, a duration, only on a loop of the task's leaf with
    `scenarios: true`; a value of 0 or less is refused, as for `timeout`. Unset, it is `DefaultScenariosTimeout`
    (15m), one constant in Gungnir. (Built in gungnir#95: an earlier text let a written 0 mean the default, which let
    a node write the field and a param set it too, against "written or set, never both"; the review closed it.) A
    loop part's param may set it. Then `loops/implement-scenarios/loop.yaml` gains the param `scenarios-timeout`
    (duration, default 15m, `sets: scenarios_timeout`), and CS-T12's drift test allows that one param by name;
    a graph sets it through `tasks.implement.scenarios-timeout` (CS-T18).
  - Test, first: refused without `scenarios: true` and on a node that is not a loop; 0 or less refused; unset gives
    the default; a graph param reaches the field; a written value and a param that sets it are refused together.
  - Done: [gungnir#95](https://github.com/ouroboric-dev/gungnir/pull/95),
    [jormungandr#32](https://github.com/ouroboric-dev/jormungandr/pull/32).
- [x] **CS-T12 The step `scenarios` and the loop `implement-scenarios`.** Layer `jormungandr`. Size M. Depends on:
  CS-T03, CS-T10, CS-T11. **Library.**
  - Accept: `steps/scenarios/` (input `spec`, `contract`, `scenario_steps`, `design`, `ui-design`, `decisions`,
    `rejection`, `refusal`, `date`; output `ygg.scenarios/v1`), whose prompt carries the spike's rules: when a rule
    bites, exactly; the reason of an error, not only its status; setup through "I call"; labels and buttons as the UI
    design names them.
    `loops/implement-scenarios/`, a copy of `implement` with `scenarios: true` and the input `scenarios`.
    `implement` does not change.
  - Test, first: the manifests parse; `implement`'s manifest and the prompts' hashes are unchanged; **a drift test**
    fails when `implement-scenarios` differs from `implement` other than by `scenarios: true`, the input `scenarios`
    and its name.
  - Done: [jormungandr#31](https://github.com/ouroboric-dev/jormungandr/pull/31).
- [x] **CS-T12b The planner reads the scenarios.** Layer `jormungandr`. Size S. Depends on: CS-T03, CS-T12.
  **Library.**
  Added 2026-12-12, found by CS-T18's build: the plan check refuses a scenario no task names (CS-T10, run by Odin
  since CS-T16), and `plan-bound` never got the scenarios, so a run of `software-scenarios` stopped at the plan check
  with nothing the planner could fix. The proposal's "each task names the scenarios it unblocks" needs it.
  - Accept: `plan-bound` takes the input `feature-scenarios`, which a graph binds to its scenarios node
    (`bind: {feature-scenarios: write-scenarios}` in CS-T18; a graph with no scenarios node binds it to null). Its
    prompt gains one marked section on each task's `scenarios`: every id named, only ids that exist, a `@browser`
    scenario in a web task, and the last naming task after the builder of each operation the scenario calls.
  - Test, first: `plan-bound`'s drift test against `plan` allows that section and that input, by name, and nothing
    else; `plan` and every other prompt keep their hashes.
  - Done: [jormungandr#36](https://github.com/ouroboric-dev/jormungandr/pull/36).
- [x] **CS-T13 One product start for the acceptance runs.** Layer `midgard-react`. Size S. Depends on: nothing.
  - Accept: the part of `accept-e2e.sh` that starts the API and the web app moves to `lib/product.sh`, used by
    `accept-e2e.sh` with no change of behaviour. A start that fails gives one failure, "the product did not start",
    with the tail of each part's log.
  - Test, first: the acceptance run's existing tests pass unchanged; a product whose API does not build gives the
    one failure.
  - Done: [midgard-react#63](https://github.com/ouroboric-dev/midgard-react/pull/63).
- [x] **CS-T14 The scenario runner.** Layer `midgard-react`. Size M. Depends on: CS-T13, CS-T10.
  - Accept:
    - The acceptance image bakes playwright-bdd 9.2.1 at the image's Playwright version, and a config whose
      reporters write the result files (never `--reporter` on the command line: it stops them).
    - The generic steps (the spike's, and "I call", "the answer is", "I keep"); a step that checks for something
      absent waits for the page first. Their patterns go in the file `pack.yaml` names, under `devcontainer/checks/`,
      so the guarded path YG-HV-01 covers it: a looser pattern weakens every scenario check, so a change to it stops at
      the guardrail change, as a change to a check does.
    - `accept-scenarios.sh` copies the scenarios Odin gives, chooses them by the tags Odin gives, starts the product
      (CS-T13), sends `@api` steps and setup to the API's port and browser steps to the web port, and writes a typed
      result with one failure per failing scenario.
  - Test, first: on a fixture product, a passing scenario, a failing one (one failure naming the step), and a product
    that does not start (one failure, no scenario run); the image's versions match; it runs with no network.
  - Test, the third reader: every `ok` fixture of Gungnir's scenarios corpus (CS-T10) parses with
    `@cucumber/gherkin`, at the version playwright-bdd pins here, to the same pickles as Gungnir's reader says (each
    scenario's compiled steps, the Background's first: their tags, step texts and doc string content), and every fixture refused by name as outside the subset is either rejected by it or uses
    the construct named. Every pair of the corpus' `expressions.json` gives the same match and arguments under
    `@cucumber/cucumber-expressions` at the version playwright-bdd pins, and the realm's own patterns file uses only
    the syntax CS-T10 accepts. It runs in this repository's CI, where Node already is, so the sandbox gains no import,
    and a drift between the subset and the runner fails a test, not a run.
  - Done: [midgard-react#65](https://github.com/ouroboric-dev/midgard-react/pull/65),
    [midgard-react#66](https://github.com/ouroboric-dev/midgard-react/pull/66).
- [x] **CS-T15 The loop runs the scenarios that are due.** Layer `odin`. Size M. Depends on: CS-T04, CS-T11, CS-T14.
  **Shared.**
  - Accept:
    - Odin's gate decision holds the delta's row for `scenarios` (stop, stop, auto). Odin's mode table test reads
      every gate Gungnir lists, so the row lands with Odin's first Gungnir pin past CS-T11: this task, or an earlier
      Odin pull request that moves the pin, which then carries it.
    - For a loop with `scenarios: true`, Odin computes the scenarios that are due (the delta's rule).
    - After the leaf's rungs pass, it runs the realm's scenarios check, typed, in a snapshot sandbox of that realm,
      with the task's leaf at the attempt's commit and the other leaves at their recorded commits, within the
      graph's `scenarios-timeout`.
    - It gives the ids by tag, and each failure becomes a finding.
    - With none due, the rung is skipped with a note.
  - Test, first: in a scripted run of three tasks (the proposal's example), T001's loop runs S01 only, T002's runs S01
    and S02, a given-up task's scenario never runs; a failing scenario is one finding and uses an attempt; a
    `service` failure uses none; the mode table has the row of `scenarios`.
  - Settled in the build (2026-12-12): the rung runs last in the ladder, in one snapshot sandbox per loop, which
    each attempt exports at its own commit and which stops when the loop ends, so one runs at a time; the due ids
    keep the plan's order; the time limit is a fixed 15m behind one function until CS-T11c, which CS-T16 reads.
  - Done: [odin#179](https://github.com/ouroboric-dev/odin/pull/179).
- [x] **CS-T16 The input, the move and the record.** Layer `odin`. Size M. Depends on: CS-T15. **Shared.**
  - Accept:
    - The implementer's input `scenarios` holds the feature files its task names, in `.ygg-inputs/scenarios/`, and
      the ids that will run. The built-in source finds the scenarios by the node that writes `ygg.scenarios/v1`, never
      by a node id, as the contract's binding is found, so a graph may name that node anything. A graph with two such
      nodes, and a loop with `scenarios: true` or an input `scenarios` in a graph with none, are refused when the
      graph loads.
    - The `scenarios` step gets the web leaf's realm's step patterns as its input `scenario_steps`, and Odin's own
      check of its answer runs CS-T11's answer check with those patterns and the contract's operation ids, so a step
      line or an operation that is wrong is refused at the step that wrote it, not at the plan.
    - Odin publishes the scenarios to `docs/scenarios/` and stops at the `scenarios` approval point, whose page shows
      the contract beside the scenarios, and the step's closing summary (a file answer carries no notes, and a rule
      of the spec that the step left out matters to the approver) (its row in the gate decision lands with CS-T15).
    - The move's acceptance runs the scenarios check with the due ids.
    - `record.json` and the retro list the scenarios that never ran, and why.
  - Accept, added in the builds of CS-T09, CS-T15 and midgard-react#66 (2026-12-12):
    - The `scenarios` step's scratch workspace holds `inputs/scenario_steps.txt`, the realm's patterns file as it
      is, and `inputs/contract.yaml`, the contract's OpenAPI text as YAML: the files `ygg-submit` reads (CS-T09).
      Odin empties `inputs/` at every prompt (`inputFiles` in `prompt.go`), and a reseed runs `seedScratch` before
      the prompt, so both files are written after the prompt on every try, a reseed included, never in
      `seedScratch` as `design/` is. Tested on a retry.
    - The scenarios rung's time limit is the loop's `scenarios_timeout` (CS-T11c).
    - A graph whose loop has `scenarios: true` is refused at load when the realms it serves that have a leaf recipe
      (the realms Prepare already loads, not the project's leaves, which a kickstart run's `init` makes later) hold
      no `scenarios` block, or more than one (CS-T15 fails the node at the rung). Tested on an empty project too.
    - The move's `acceptance` finds `scenarios` through the realm's `scenarios` block, which no entry of `checks:`
      names (midgard-react#66), and gives it the due ids.
    - The implementer's input adds the feature files to the ids CS-T15 gives.
  - Test, first: a graph with two nodes that write `ygg.scenarios/v1`, one whose loop has `scenarios: true` with no
    such node, and one with an input `scenarios` and no such node, are each refused at load; a scripted `scenarios`
    answer with a step line no pattern matches, and one that calls an operation the contract lacks, are each refused
    at the `scenarios` step; a step that declares `scenario_steps` always gets the file; the input holds only the
    task's files and nothing is committed; the gate stops by mode, and its page holds the contract and the scenarios; a scenario of a given-up
    task is listed.
  - Built in odin#181 (2026-12-12), with one part no task held: readiness reads the plan against the scenarios
    (Gungnir's `WithScenarios`, beside `WithContract`), so the refusals of CS-T10 reach the planner. The record's
    list moved to CS-T16b, because the run record had no field for it.
  - Done: [odin#181](https://github.com/ouroboric-dev/odin/pull/181).
- [x] **CS-T16b The scenarios that never ran, in the record.** Layer `gungnir`, then `odin`. Size S. Depends on:
  CS-T16. **Library** (Gungnir's half).
  Added 2026-12-12, agreed with the library session.
  - Accept: the run record takes `scenarios_not_run`, a list of `{id, reason, task}`, with `reason` `given-up` (a
    naming task was given up; `task` is the first of them in plan order, and it wins) or `not-reached` (the loop of
    its last naming task had not run when the record was built; `task` is that task). Absent: the graph has no
    scenarios node; empty: no scenario is waiting or given up. The list is final only once the run is done, and its
    items follow the plan's order. Odin writes it on every run of a scenarios graph, each id once, and the retro
    says it in words, with a note that it is not final only when a `not-reached` item is there and the run is not
    done.
  - Built in gungnir#99 and odin#182.
  - Done: [gungnir#99](https://github.com/ouroboric-dev/gungnir/pull/99),
    [odin#182](https://github.com/ouroboric-dev/odin/pull/182).
- [x] **CS-T17 A disputed contract.** Layer `odin`. Size M. Depends on: CS-T11, CS-T16. **Shared.**
  - Accept: an implementer's `blocked` with `contract: true` escalates as `contract-disputed`. In step-by-step and
    key-points the run stops for a person; `ygg reject` with a ruling re-runs `contract` and `scenarios` with it as
    `rejection`, stops at `scenarios` with the change shown, rewrites both leaves' contract files, and starts the task
    again. In unattended mode the task is given up with that reason.
  - Test, first: each mode, in a scripted run.
  - Settled in the build and its review (odin#183, 2026-12-12):
    - Odin finds the nodes the ruling re-runs by their output and kind, never by id, and a blocked answer of the
      contract step during a ruling stops as it does outside one.
    - At the `scenarios` gate during a ruling, readiness reads the kept plan against the new contract and
      scenarios; while it finds problems, the gate stops in every mode and takes no approval, and a rejection runs
      both steps again with the ruling, the reason and the problems.
    - A graph with a binding contract and no `scenarios` gate stops at the loop's escalation once the steps have run
      again, with the change and the readiness problems on its page: a ruling never reaches the leaves unseen or
      unchecked (the run session's ruling in that review).
    - The first stop, the escalation `contract-disputed`, takes a ruling only (no approval, no `--overrule`). The stop
      after the steps have run again takes an approval while readiness finds no problems, or another ruling.
  - Done: [odin#183](https://github.com/ouroboric-dev/odin/pull/183).
- [x] **CS-T18 The graph `software-scenarios`.** Layer `voluspa`. Size S. Depends on: CS-T12, CS-T12b, CS-T16,
  CS-T17.
  **Library.**
  - Accept: `graphs/software-scenarios/graph.yaml` is a copy of `graphs/software` (the founder's answer to Q1) with
    the nodes of the proposal: `contract` after `spec-docs`, its publish node, the scenarios step and its gate
    `scenarios` after `ui-design` (the step's node id is not `scenarios`, the loop's built-in source, CS-T11),
    `plan-bound` in place of `plan` with `feature-scenarios` bound to the scenarios step (CS-T12b), the loop
    `implement-scenarios`, `acceptance: [accept, scenarios]` on
    `move`, and the parameter `scenarios-timeout` (default 15m), which sets `tasks.implement.scenarios-timeout`
    (CS-T11c). Its header says what it was copied
    from, at which commit, and why (B-336). `ygg run --graph voluspa/software-scenarios` finds it.
  - Test, first: it validates and loads; it differs from its source only in the listed nodes and its header; the
    existing graphs do not change.
  - Note: the content smoke's kit answers `plan-bound` by its node id, `plan` (CS-T07). Keep that id, or give the kit
    an answer for the new one in CS-T19.
  - Done: [voluspa#36](https://github.com/ouroboric-dev/voluspa/pull/36).
- [x] **CS-T19 The free proof of stage 2.** Layer `ouroboric` and `odin` (the kit). Size S. Depends on: CS-T07,
  CS-T18.
  - Accept: the kit gains answers for `scenarios`, with one `@api` and one `@browser` scenario for `GET /api/version`
    and the tasks that name them. On a real engine with scripted agents, the run on `voluspa/software-scenarios` ends
    done, each scenario runs from its last naming task. A second run whose web task calls the API without the `/api`
    prefix fails the browser scenario in that task's loop. The smoke prints the per-task minutes of the scenario rung.
  - Test, first: the kit's answers load and answer every session of the new graph.
  - Done: [odin#191](https://github.com/ouroboric-dev/odin/pull/191) (the kit) and
    [ouroboric#138](https://github.com/ouroboric-dev/ouroboric/pull/138) (the script). On scripted agents and a real
    engine, with `--library` at Voluspa 509648d, the run on `voluspa/software-scenarios` ended done, every scenario
    passed in a task's loop, and each first ran in its last naming task's loop (S01 in the API task's, S02 in the web
    task's). The variant `no-api-prefix` failed `@S02` in the web task's loop, whose next attempt fixed it. The scenario
    rung took about half a minute a task. Run A ran again at the script's final head (0ddfdb6) with the `ygg` built from
    odin 3b3ffb5, since the kit is byte-identical and the umbrella's Gungnir could not yet build the merged Odin; the
    variant ran at the script's 28da38a.
