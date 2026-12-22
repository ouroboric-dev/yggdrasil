---
title: "A place for the tracker in umbrella.yaml and factory.yaml delta"
status: draft
date: 2026-12-22
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: umbrella.yaml tracker block
  - Will read: schema/umbrella.schema.json gains one optional top-level property, tracker: an object with additionalProperties false and three properties. type is required and is a non-empty string (minLength 1); any word is allowed, not a fixed list, so "github", "gitlab" and "acme-jira" are all accepted and "" is refused. stages is required and follows the rules of schema/tracker-stages.schema.json: an object whose keys are only triage, ready, active, review, done and dropped, each an array of at least one non-empty string with no string twice (by a $ref to that schema or by the same keywords). moves is optional and is a boolean. Any other field inside tracker, such as token_env, command or url, is refused. The schema's $id and every other property stay as they are, and an unknown top-level field is still refused.
- **R2** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: umbrella.yaml tracker block
  - Will read: The Go type schema.Umbrella gains the field Tracker *UmbrellaTracker with the YAML tag `tracker,omitempty`. UmbrellaTracker has Type string (`type`), Stages gungnir.TrackerStages (`stages`) and Moves bool (`moves,omitempty`). schema.ParseUmbrella and schema.LoadUmbrella fill it. Example: the umbrella.yaml with owner: acme, visibility: private and the block
    tracker:
      type: github
      stages: {triage: [open], ready: ["ygg:ready"], done: ["closed:completed"], dropped: ["closed:not_planned"]}
      moves: false
    loads with no error; Tracker.Type is "github", Tracker.Stages[gungnir.TrackerStage("ready")] is ["ygg:ready"] (and the other three stages as written), and Tracker.Moves is false. The same file with moves: true gives Tracker.Moves true.
- **R3** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: umbrella.yaml tracker block
  - Will read: A tracker block that leaves out moves loads with Tracker.Moves false: moves is off unless the file says moves: true. The schema and the Go type agree: the schema sets no default other than false, and a test loads a block without moves and reads Moves == false.
- **R4** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: umbrella.yaml tracker block
  - Will read: schema.ParseUmbrella refuses, with a non-nil error that names the file, an umbrella.yaml whose tracker block: has no type; has type ""; has no stages; holds an unknown field (for example token_env: X); names an unknown stage in stages (for example in-progress: [open]); lists a stage with no states (ready: []); lists an empty state (ready: [""]); lists one state twice under one stage (ready: [a, a]); or lists one state under two stages (triage: [open], ready: [open]). The last is refused by calling gungnir.TrackerStages.Check on Tracker.Stages after the schema passes, since the schema cannot see across stages; its error names the state and both stages, as Check's message does (the state "open" is listed under both triage and ready). A test covers each of these cases.
- **R5** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: umbrella.yaml tracker block
  - Will read: Any umbrella.yaml may hold a tracker block, whether or not it sets root: true; ParseUmbrella adds no rule that ties tracker to root.
- **R6** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: umbrella.yaml tracker block
  - Will read: Umbrella.Save keeps the tracker block: saving an Umbrella whose Tracker is set writes a tracker key with type, stages and moves (when true), and LoadUmbrella of the written folder gives back an equal Tracker. Saving an Umbrella whose Tracker is nil writes no tracker key, so the file is byte for byte what Save writes today.
- **R7** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: umbrella.yaml tracker block
  - Will read: An umbrella.yaml with no tracker block loads exactly as it does today: Umbrella.Tracker is nil, every other field is as before, and every check and error message of ParseUmbrella is unchanged. The existing tests in schema/umbrella_test.go and schema/umbrella_realm_test.go pass unchanged.
- **R8** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: factory.yaml trackers list
  - Will read: schema/factory.schema.json gains one optional top-level property, trackers: an array of objects, each with additionalProperties false and the properties project, kind, command, scope, url and token_env. project, kind and command are required. kind is the one value "command" (enum ["command"]); "http", "Command" or "" are refused. project, command, scope and url are strings with minLength 1: each may be left out where optional, but is refused when present and empty. url's form is not checked: url: not-a-url is accepted. token_env is a string matching `^[A-Za-z_][A-Za-z0-9_]*$`. Any other field in an entry, such as token or type, is refused. The schema's $id and every other property stay as they are, and an unknown top-level field is still refused.
- **R9** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: factory.yaml trackers list
  - Will read: The Go type schema.Factory gains the field Trackers []FactoryTracker with the YAML tag `trackers`. FactoryTracker has Project (`project`), Kind (`kind`), Command (`command`), Scope (`scope`), URL (`url`) and TokenEnv (`token_env`), all strings; a field left out is "". schema.ParseFactory and schema.LoadFactory fill it, in the file's order. Example: a factory.yaml that loads today, with the list

    ```yaml
    trackers:
      - project: github.com/acme/shop
        kind: command
        command: bifrost-github
        scope: acme/shop
        url: https://api.github.com
        token_env: ACME_GITHUB_TOKEN
    ```

    added, loads with no error, and Trackers[0] has Project "github.com/acme/shop", Kind "command", Command "bifrost-github", Scope "acme/shop", URL `"https://api.github.com"` and TokenEnv "ACME_GITHUB_TOKEN". An entry with only project, kind and command loads with Scope, URL and TokenEnv "".
- **R10** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: factory.yaml trackers list
  - Will read: ParseFactory refuses, with a non-nil error that names the file: a trackers entry without project, without kind or without command; an entry whose kind is not "command"; an entry with an unknown field; an entry with project, command, scope or url set to ""; and an entry whose token_env does not match `^[A-Za-z_][A-Za-z0-9_]*$` (for example "", "1TOKEN", "ACME-TOKEN" or "ghp abc"). A test covers each case.
- **R11** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: factory.yaml trackers list
  - Will read: ParseFactory refuses a factory.yaml with two trackers entries whose project is the same exact text, with an error that names the file and the project, such as: trackers: project "github.com/acme/shop" is listed twice. Projects are compared as written, with no normalising: entries for "github.com/acme/shop" and "github.com/acme/shop.git", or for "github.com/acme/shop" and "GitHub.com/acme/shop", both load. Matching an entry to a project by its origin or folder is not Gungnir's (B-527).
- **R12** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: factory.yaml trackers list
  - Will read: token_env holds the name of an environment variable, never the credential. ParseFactory never reads the environment for it: a factory.yaml with token_env: ACME_GITHUB_TOKEN loads whether or not ACME_GITHUB_TOKEN is set, and no error or value of Factory holds the variable's value. token_env may name YGG_TRACKER_TOKEN itself: token_env: YGG_TRACKER_TOKEN loads.
- **R13** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: factory.yaml trackers list
  - Will read: A factory.yaml with no trackers list loads exactly as it does today, with the same checks and the same error messages, and Factory.Trackers is nil. Every existing test in schema/factory*_test.go passes unchanged.
- **R14** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: tracker adapter suite
  - Will read: Package gungnir (the leaf's main package) exports the constant TrackerTokenEnv = "YGG_TRACKER_TOKEN": the environment variable the adapter reads its credential from. In package trackertest, TokenEnv keeps its name and its value and is declared as TokenEnv = gungnir.TrackerTokenEnv. A test in package gungnir asserts TrackerTokenEnv == "YGG_TRACKER_TOKEN", and a test in package trackertest asserts TokenEnv == gungnir.TrackerTokenEnv. The conformance suite runs the adapter with the credential in YGG_TRACKER_TOKEN as before, and the existing trackertest tests pass unchanged.
- **R15** (modified), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities: tracker adapter suite
  - Will read: It runs an adapter program once for each request through the tracker protocol, with the credential in
      `YGG_TRACKER_TOKEN` (`TokenEnv`, which takes its value from `gungnir.TrackerTokenEnv`), and ends it after 60 seconds or a shorter `Config.Timeout`.
  - Reads now: It runs an adapter program once for each request through the tracker protocol, with the credential in
      `YGG_TRACKER_TOKEN` (`TokenEnv`), and ends it after 60 seconds or a shorter `Config.Timeout`.
- **R16** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities
  - Will read: docs/architecture.md gains one Responsibilities bullet, after the bullet on package trackertest, that says: a project's umbrella.yaml may hold an optional `tracker` block (`UmbrellaTracker`: `type`, any non-empty word; `stages`, the stage map, checked with `TrackerStages.Check`; `moves`, false when left out); the operator's factory.yaml may hold an optional `trackers` list (`FactoryTracker`), one entry for each project by the exact text of `project`, with `kind` (only `command`), `command`, and the optional `scope`, `url` and `token_env`, the name of the environment variable that holds the credential, never its value; and `TrackerTokenEnv` is `YGG_TRACKER_TOKEN`. The bullets on the tracker item and protocol and on trackertest keep the text the tests of docs_test.go look for, and those tests pass.
- **R17** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities
  - Will read: Each new behaviour comes with a test written first that fails on the parent commit for the reason the proposal gives. In particular: a test that parses an umbrella.yaml with a tracker block fails on the parent with the schema refusing the unknown field tracker, and a test that parses a factory.yaml with a trackers list fails on the parent with the schema refusing the unknown field trackers; both pass after the change.
- **R18** (added), in Gungnir architecture (engine/gungnir/docs/architecture.md) §Responsibilities
  - Will read: The change stays in engine/gungnir. schema/tracker-stages.schema.json, schema/tracker-item.schema.json, schema/tracker-protocol.schema.json and every schema file other than umbrella.schema.json and factory.schema.json keep their content and $id. TrackerStages.Check, Tracker, Board() and the tracker item and protocol types keep their behaviour. go.mod and go.sum gain no new module. Every test of the leaf that passed before the change passes after it under go test ./..., and go vet ./... is clean.

## Leaves

The leaves the change touches:

- engine/gungnir

## Notes

- Decisions applied: q1 (R1, type is any non-empty word), q2 (R8, R10, R12, token_env pattern `^[A-Za-z_][A-Za-z0-9_]*$`, may name YGG_TRACKER_TOKEN), q3 (R11, exact-text duplicate check), q4 (R8, R10, empty project/command/scope/url refused, url form not checked), q5 (R5, no root rule), q6 (R14, R15, R16, the name TrackerTokenEnv). The proposal's decisions of 2026-12-22 fix the two blocks (R1, R8), kind command only and token_env as a name (R8, R12), the exported constant (R14) and the one leaf (R18).
- The Go type names UmbrellaTracker and FactoryTracker are mine; the proposal names only the fields. The planner may pick other names if it keeps them consistent in code and docs.
- R6 (Save keeps the tracker block) is not a listed change, but Odin writes umbrella.yaml through Umbrella.Save; a Save that dropped the block would erase a team's tracker settings. With omitempty on a pointer field this costs nothing, and the nil case keeps today's output.
- Guardrail: engine/gungnir/guardrails.yaml guards schema/**. R1 and R8 edit schema/umbrella.schema.json and schema/factory.schema.json (and the Go files in schema/), so the run stops there for a person's approval. This is expected; do not plan around it.
- R16 and R15 follow the proposal's risk that a document listing the fields may need to follow; the docs_test.go checks on the trackertest bullet must still find `YGG_TRACKER_TOKEN` and the end sentence of the tracker item bullet.
