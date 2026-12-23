---
title: "Odin gets ygg backlog tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## ygg-backlog-T001: internal/backlog resolves a project's tracker config, entry and adapter environment

- **Acceptance criteria:**
  - [ ] Resolve refuses, before anything runs, a factory.yaml that is inside the project folder or below it, also when it is reached through a symbolic link. It also refuses a project whose umbrella.yaml has no tracker block, with a message that contains `has no tracker block in umbrella.yaml`.
  - [ ] MatchKey gives `github.com/acme/shop` for the origins `git@github.com:acme/shop.git`, `https://github.com/acme/shop.git`, `ssh://git@github.com/acme/shop` and `git://github.com/acme/shop/`. It gives the project's absolute, cleaned path when the project has no origin.
  - [ ] A project with no matching `trackers` entry, or a factory.yaml with no `trackers` list, is refused. The message shows the YAML entry to add, with the project's match key filled in.
  - [ ] The environment holds only PATH, HOME, TMPDIR, LANG, LANGUAGE and LC_* (each only when set), plus YGG_TRACKER_TOKEN with the value of the variable that token_env names. It never holds that variable under its own name. A token_env that is not set is refused with a message that names the variable and no value.
- **Named test:** internal/backlog/config_test.go: TestResolve (subtests factory_inside_project, factory_inside_via_symlink, no_tracker_block, origin_forms, folder_match, no_matching_entry, environment, token_env_unset)
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Create the new package `internal/backlog` with the new file `internal/backlog/config.go` and its test `internal/backlog/config_test.go`. Write the test first. It fails because the package does not exist.

Types and functions (all new):

- `type Refusal struct{ Msg string }` with `Error() string` returning Msg. Every refusal of this package (exit 2 in the CLI) is a `*Refusal`. Any other error is a failure (exit 1).
- `type Config struct { Project string; Tracker schema.UmbrellaTracker; Entry schema.FactoryTracker; Env []string; Token string }`. Project is the project folder's absolute, cleaned path. Env is the adapter's environment. Token is the credential value, or "" when the entry has no token_env. `schema` is `github.com/ouroboric-dev/gungnir/schema`.
- `func Resolve(ctx context.Context, projectDir, configPath string, environ []string, load func(string) (*schema.Factory, error)) (*Config, error)`. The CLI passes its `loadFactory` as load. Tests pass `func(p string) (*schema.Factory, error) { return schema.LoadFactory(p, adapters.All) }` (`github.com/ouroboric-dev/gleipnir/adapters`, already in go.mod).
- `func MatchKey(ctx context.Context, project string) string` and `func NormalizeRemote(url string) string`.

Resolve does these steps in this order. Each refusal happens before any adapter could run.

1. Make `projectDir` and `configPath` absolute (`filepath.Abs`), and resolve both with `filepath.EvalSymlinks`. When the resolved config path equals the resolved project path or lies below it (use `filepath.Rel`; inside means the result does not start with `..`), refuse with: `<config path>: a run could change a factory.yaml inside the project <project>; it must lie outside the project`.
2. Load umbrella.yaml with `schema.LoadUmbrella(project)`. A load error is a Refusal that carries the error. When `u.Tracker == nil`, refuse with `<project> has no tracker block in umbrella.yaml`.
3. Load factory.yaml with `load(configPath)`. A load error is a Refusal.
4. Find the entry of `f.Trackers` whose `Project` equals `MatchKey(ctx, project)` exactly. When none matches (also when Trackers is empty), refuse with this message, where `<key>` is the match key:

   ```text
   no entry of trackers in <config path> matches the project <key>; add one such as:
   trackers:
   - project: <key>
     kind: command
     command: <adapter program>
     scope: <board, repository or path>
     token_env: <variable that holds the credential>
   ```

5. Build Env from `environ` (KEY=VALUE strings). Keep PATH, HOME, TMPDIR, LANG, LANGUAGE and every variable whose name starts with `LC_`, each only when present. Drop everything else. When `Entry.TokenEnv` is not "": look the variable up in environ. When it is missing, refuse with `token_env names the variable <NAME>, which is not set` (never print a value). Otherwise append `gungnir.TrackerTokenEnv + "=" + value` and set Token to the value. When TokenEnv is "", add no YGG_TRACKER_TOKEN, even when environ holds one.

MatchKey: when `<project>/.git` exists (`os.Lstat`), run `git.Run(ctx, project, "config", "--get", "remote.origin.url")` (package `internal/git`). When that gives a non-empty URL, return `NormalizeRemote(url)`. Otherwise return the absolute, cleaned project path (`filepath.Abs` of the folder as given, without resolving links).
NormalizeRemote: drop a leading scheme `https://`, `http://`, `ssh://` or `git://`. Drop a user part up to and including the first `@` that comes before the host. When no scheme was present and the text has the `host:path` form (a `:` before the first `/`), turn that `:` into `/`. Then drop a trailing `/` and a trailing `.git` (in either order, so `shop.git/` gives `shop`). So `git@github.com:acme/shop.git`, `https://github.com/acme/shop.git`, `ssh://git@github.com/acme/shop` and `git://github.com/acme/shop/` all give `github.com/acme/shop`.

Tests build a project in `t.TempDir()` with an umbrella.yaml that has a tracker block (type `github`, stages triage: `[open],` ready: `[todo],` active: `[doing],` review: `[in-review],` done: `[closed],` dropped: `[wontfix]).` Copy a valid umbrella.yaml and factory.yaml from the existing tests in `internal/cli` that write them. The factory.yaml lives in a second temp folder. For origin tests, run `git init` and `git remote add origin <url>` in the project. Use made-up values such as `MY_TOKEN=fake-token-123`; no real secret. Every top-level test calls `t.Parallel()` first.

## ygg-backlog-T002: internal/backlog runs the adapter once per request, with a timeout, checked answers and redaction

- **Acceptance criteria:**
  - [ ] Do runs the entry's command with no arguments, without a shell, in the project folder, and with exactly Config.Env. It writes one JSON request with version 1 and `target` holding the entry's scope and url, and never the token or its variable's name.
  - [ ] An adapter still running after backlog.Timeout is stopped. The error names the program and contains `timed out after 60s` at the default limit.
  - [ ] A missing answer, an answer that is not one JSON object, an answer with another op or a version other than 1, or an item that fails TrackerWireItem.Check is a failure. Its message names the program and the op and says the answer is missing or does not parse.
  - [ ] An answer with each of the nine error kinds gives an *AnswerError whose text is `the tracker answered <kind>: <message>`. moved adds the current state, and unknown_state adds the listed states. A token value in the adapter's output is printed as `[REDACTED]`.
  - [ ] Describe refuses a tracker type other than the umbrella's, naming both types. Require refuses a missing ability with `the adapter cannot <ability> (describe says can.<ability> is false)`, and a nil can counts as all false.
- **Named test:** internal/backlog/adapter_test.go: TestDo (subtests request_and_target, no_credential_in_request, environment, missing_answer, bad_json, wrong_op, wrong_version, bad_item, error_kinds, redaction, describe_type_mismatch, require_ability) and TestDoTimeout
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-backlog-T001

### What the plan says

Add the new file `internal/backlog/adapter.go` and its test `internal/backlog/adapter_test.go`, in the package that `internal/backlog/config.go` started. Write the tests first. They fail because `Do` does not exist.

New API:

- `var Timeout = 60 * time.Second`: the fixed limit. Nothing in factory.yaml or a flag sets it. Only tests change it.
- `func (c *Config) Do(ctx context.Context, req gungnir.TrackerRequest) (gungnir.TrackerAnswer, error)`
- `func (c *Config) Describe(ctx context.Context) (gungnir.TrackerAnswer, error)`
- `func Require(can *gungnir.TrackerCan, ability string) error`, where ability is one of `add`, `delete`, `comment`, `edit`, `state`.
- `type AnswerError struct{ Err gungnir.TrackerError }` with `Error() string`.

Do:

1. Set `req.Version = gungnir.TrackerProtocolVersion` (1) and `req.Target = &gungnir.TrackerTarget{Scope: c.Entry.Scope, URL: c.Entry.URL}` (the empty fields are left out by their omitempty tags). Marshal req to JSON.
2. Start `exec.CommandContext(ctx2, c.Entry.Command)`, where ctx2 is `context.WithTimeout(ctx, Timeout)`. Pass no arguments and use no shell. Set `Dir = c.Project`, `Env = c.Env`, Stdin to the JSON bytes (closed after writing), Stdout to a buffer, and Stderr to `io.Discard`, so the adapter's standard error is never printed. Set `cmd.WaitDelay` (for example 2 s) so a child that holds the pipe cannot hang the command.
3. When ctx2 hit its deadline, return an error `the adapter <command> timed out after <n>s`, with `fmt.Sprintf("%gs", Timeout.Seconds())`, so the default prints `60s`.
4. When c.Token != "", replace every occurrence of c.Token in the output with `[REDACTED]` before anything else reads it.
5. Decode exactly one `gungnir.TrackerAnswer` from the output, using a `json.Decoder` and then checking that only white space follows. An empty output, a decode error, trailing data, `ans.Op != req.Op` or `ans.Version != 1` all give the failure `the answer of the adapter <command> to <op> is missing or does not parse: <detail>`. A non-zero exit with an answer that parses is judged by that answer. A non-zero exit with no answer is this failure.
6. When `ans.Error != nil`, return `&AnswerError{*ans.Error}`. Error() is `the tracker answered <kind>: <message>`. For `moved` it appends `; the item is now in <state>`. For `unknown_state` with States it appends `; the tracker's states: <s1>, <s2>`.
7. Check `ans.Item` (when not nil) and each of `ans.Items` with `TrackerWireItem.Check()`. A fault is the failure of step 5, with the item's key and the fault as detail.

These errors are failures (exit 1), never a `*Refusal`.

Describe sends `{Op: describe}` through Do. When `ans.Tracker != c.Tracker.Type`, it returns `&Refusal{"the adapter <command> serves the tracker <ans.Tracker>, but umbrella.yaml's tracker block says <type>"}`.
Require returns nil when the ability's field of can is true. Otherwise (and always when can is nil) it returns `&Refusal{"the adapter cannot <ability> (describe says can.<ability> is false)"}`.

Tests: write a fake adapter as an executable `#!/bin/sh` script in `t.TempDir()`. It copies its standard input to a file, writes `env` to a second file, and prints a canned answer that the test wrote. Build the Config by hand: Project is a temp folder, and Env is `PATH=<os PATH>`, `YGG_TRACKER_TOKEN=fake-token-123`. Cover a request with a scope and url, a request whose JSON does not contain `fake-token-123` or the token_env name, each of the nine kinds from `gungnir.AllTrackerErrorKinds()`, and an answer whose message holds `fake-token-123` and comes back as `[REDACTED]`. TestDoTimeout uses a script that runs `sleep 5`. It sets `Timeout = 200 * time.Millisecond`, restores it with `t.Cleanup`, and checks that the error contains `timed out after 0.2s`. TestDoTimeout does not call t.Parallel and has a `// serial: it changes the package value Timeout` line. Every other test calls `t.Parallel()` first.

## ygg-backlog-T003: ygg backlog list and get work end to end

- **Acceptance criteria:**
  - [ ] `ygg help` shows the `ygg backlog    list` and `ygg backlog    get` lines after the `ygg view` lines. command-schema.txt has `backlog list` and `backlog get`, the README shows both lines, and the command-schema and docs tests pass. `ygg backlog` alone, or with an unknown word, prints the group usage and exits 2.
  - [ ] `list` sends describe and then list with the states of triage, ready, active and review. It prints one `<key>\t<stage>\t<state>\t<title>` line per item. `--stage done` sends and shows only done items. An unknown `--stage` exits 2 and names the six stages. `--json` prints an array of items with `stage`, or `[]`.
  - [ ] `list` leaves out an item whose state the stage map does not name, prints `left out <n> items whose state the stage map does not name` to stderr, and exits 0.
  - [ ] `get <key>` prints the key, title, stage, state, url and body, or one JSON object with `--json`. An item whose state the map does not name exits 1 with the key and the state, and prints no item.
  - [ ] A describe answer with another tracker type exits 2 and sends only describe. An adapter error answer exits 1. A refusal from Resolve exits 2 and runs no adapter. No file is written in the project folder.
- **Named test:** internal/cli/backlog_test.go: TestBacklogList and TestBacklogGet
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-backlog-T002

### What the plan says

Add the command group `ygg backlog` with the subcommands `list` and `get`. Write the tests first in the new file `internal/cli/backlog_test.go`. They fail because `ygg backlog` does not exist.

Files to change:

- `internal/cli/cli.go`: in `const usage`, add these two lines right after the last `ygg view` line (` ygg view       board ... `) and before ` ygg graph `, exactly:

` ygg backlog    list   [--stage <stage>]... [--json] [--project <dir>] [--config <factory.yaml>] `
` ygg backlog    get    <key> [--json] [--project <dir>] [--config <factory.yaml>] `
In `MainWithInput`, add `"backlog": c.backlogGroup` to the `cmds` map. Give the `command` struct a field `environ func() []string`. Nil means `os.Environ`. In `flags`, add `stages []string` (every --stage given) and the other backlog flags as later tasks need them.

- `internal/cli/groups.go`: add `func (c *command) backlogGroup(args []string) int` that calls `c.group("backlog", args, map[...]{"list": c.backlogList, "get": c.backlogGet}, nil)`. With no subcommand or an unknown word, group prints the group's usage to stderr and exits 2.
- `internal/cli/testdata/command-schema.txt`: add the lines `backlog list` and `backlog get`, each once. Change no other line.
- `README.md` (the leaf's): in the command tree after the `ygg view` lines, add the two usage lines without the leading two spaces. Add a paragraph that says `ygg backlog` works on the items of the project's tracker through the adapter program that factory.yaml names, and that it is not `ygg view board`, which shows a run's own tasks.
- New file `internal/cli/backlog.go`:
  - Use `c.parse("backlog list", args, 0, ...)` and `c.parse("backlog get", args, 1, ...)`. Define `--config` (default `factory.yaml`) and `--json`. `--project` (default `.`) comes from parse. `--stage` is repeatable: `fs.Func` appends to `f.stages`. A parse failure exits 2.
  - `func (c *command) backlogConfig(f *flags) (*backlog.Config, int)` calls `backlog.Resolve(c.ctx, f.project, f.config, env, loadFactory)`, where env is `c.environ()` or `os.Environ()`.
  - `func (c *command) backlogFail(err error) int`: a `*backlog.Refusal` (errors.As) prints `ygg backlog: <msg>` to stderr and returns ExitRefused (2). Any other error prints `ygg backlog: <err>` and returns ExitFailed (1).
  - Order for every command: check the flags (no adapter runs), then backlogConfig, then `cfg.Describe` (refuses another tracker type, so no other request is sent), then the request.
  - list: check each --stage against `gungnir.AllTrackerStages()`. Another word exits 2 with `--stage <word> is not a stage; the stages are triage, ready, active, review, done, dropped`. The stages shown are the given ones, or triage, ready, active and review when none is given. Send `{Op: list, States: every state of cfg.Tracker.Stages[s] for the stages shown, in stage order}`. Give each item its stage with `cfg.Tracker.Stages.Apply(item)`. Drop an item whose Apply fails, count it, and never show it as ready or any other stage. Also drop an item whose stage is not among those shown. Without --json, print `<key>\t<stage>\t<state>\t<title>` per item (Key is the wire item's `Key`). With --json, print a JSON array of `gungnir.TrackerItem` (`[]` when empty, never `null`). When n > 0, print `left out <n> items whose state the stage map does not name` to stderr. Exit 0.
  - get: send `{Op: get, Key: key}`. Apply the stage map. When Apply fails, exit 1 with `the item <key> is in the state <state>, which the stage map does not name`, and print no item. Without --json, print `key: <key>`, `title: <title>`, `stage: <stage>`, `state: <state>`, then `url: <url>` when the url is set, then a blank line and the body. With --json, print one `gungnir.TrackerItem` object.
  - Print only what the package returns: the package already redacts the token. Write no file anywhere.

Tests (each top-level test calls `t.Parallel()` first): use a helper `fakeAdapter(t, answers map[string]string) (command, dir string)`. It writes an executable `#!/bin/sh` script that saves each request as `req-<n>.json` and its environment as `env-<n>` in dir, then prints `answers[op]` (pick the op from the request with `sed` or `grep`). Use a helper that builds a project temp folder with an umbrella.yaml tracker block (stages triage: `[open],` ready: `[todo],` active: `[doing],` review: `[in-review],` done: `[closed],` dropped: `[wontfix];` type `github`) and a factory.yaml in another temp folder whose trackers entry matches the project by folder, with scope `acme/shop`, url `https://tracker.example`, token_env `MY_TOKEN`. Run commands as `c := &command{ctx, in, out, err, environ: func() []string { return []string{"PATH=" + os.Getenv("PATH"), "MY_TOKEN=fake-token-123", "OTHER_SECRET=x"} }}` and `c.backlogGroup(args)`. Check: the recorded requests (describe first, then list with the right states and target), the printed lines, the exit codes, a project folder unchanged after the command, and `go test ./internal/cli -run 'CommandSchema|TheDocs|TheReadme'` passing.

## ygg-backlog-T004: ygg backlog add and update file and change items

- **Acceptance criteria:**
  - [ ] `ygg help`, command-schema.txt (`backlog add`, `backlog update`) and the README gain the add and update lines exactly as given, and the command-tree and docs tests pass.
  - [ ] `add --title T` sends describe and then add, with title T, body "" (or the --body-file text, `-` reading stdin), the first triage state and a new id. It prints only the new key. A missing or empty title, an unreadable body file (the message names the path), or a stage map with no triage state exits 2 and sends no add.
  - [ ] `update K --stage ready` sends the first ready state with no `expected`, also when `moves` is false. `--state` sends the word as given. --title, --body-file and --comment (with a new id) are sent only when given. Success prints `updated K`.
  - [ ] `update` with both --state and --stage, or with nothing to change, exits 2 and runs no adapter. An unknown stage, or one with no state in the map, exits 2.
  - [ ] When describe's `can` lacks the ability (add; comment; edit for title or body; state for --state or --stage; a nil can counts as all false), the command exits 2 with `the adapter cannot <ability> (describe says can.<ability> is false)` and sends only describe.
- **Named test:** internal/cli/backlog_test.go: TestBacklogAdd and TestBacklogUpdate
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** ygg-backlog-T003

### What the plan says

Add `ygg backlog add` and `ygg backlog update`. Write the tests first in `internal/cli/backlog_test.go`, reusing its `fakeAdapter` and project helpers. They fail because the subcommands do not exist.

Files to change:

- `internal/cli/cli.go`: in `const usage`, add right after the `ygg backlog    get` line, exactly:

` ygg backlog    add    --title <title> [--body-file <file>] [--project <dir>] [--config <factory.yaml>] `
` ygg backlog    update <key> [--title <title>] [--body-file <file>] [--state <state> | --stage <stage>] [--comment <text>] [--project <dir>] [--config <factory.yaml>] `
Add to `flags` what is missing: `title`, `bodyFile`, `comment` and one string each for the backlog `--state` and `--stage` (a single value for update).

- `internal/cli/groups.go`: add `"add": c.backlogAdd, "update": c.backlogUpdate` to backlogGroup's map.
- `internal/cli/testdata/command-schema.txt`: add `backlog add` and `backlog update`, each once, after `backlog get`. Change no other line.
- `README.md`: add the two lines (without the leading two spaces) to the command tree after the `ygg backlog get` line.
- `internal/cli/backlog.go`: add `backlogAdd`, `backlogUpdate` and a helper `readBody(path string) (string, error)`. `-` reads all of `c.in`; any other value is a file path. A read error exits 2 with `--body-file <path>: <error>`.

add (`c.parse("backlog add", args, 0, ...)`): when --title is missing or empty after trimming, exit 2 before anything else. Read the body ("" with no --body-file). Resolve the config. Take the state with `cfg.Tracker.Stages.State(gungnir.TrackerStage("triage"))`; an error exits 2 (a Refusal) and sends no add. Then Describe, then `backlog.Require(ans.Can, "add")`, then send `{Op: add, Title, Body: &body, State, ID: newID()}`. `newID()` returns `ygg-` plus 16 hex characters from `crypto/rand`, new for each command. Print `<item.Key>` alone on one line and exit 0. An answer with no item is a failure (exit 1).

update (`c.parse("backlog update", args, 1, ...)`): first, when both --state and --stage are given, exit 2 with `--state and --stage exclude each other; give one`. When none of --title, --body-file, --state, --stage and --comment is given (use `f.set`), exit 2 with `nothing to update: give --title, --body-file, --state, --stage or --comment`. Neither case runs an adapter. Read the body when --body-file is given. Resolve the config. For --stage, check the word against the six stages and take `cfg.Tracker.Stages.State(...)`; an unknown stage or a stage with no state exits 2. Describe, then Require in this order for what is asked: `comment` for --comment, `edit` for --title or --body-file, `state` for --state or --stage. Build one request `{Op: update, Key}` and set only what is named: Title, Body (pointer), State (the --state word as given, or the stage's first state), and Comment with ID `newID()`. Never set Expected. Ignore `cfg.Tracker.Moves`. On success print `updated <key>`.

Errors go through `backlogFail` (Refusal exits 2, other errors exit 1). Tests (`t.Parallel()` first) check the recorded requests: add's state is `open` and body is `""` without --body-file. Two adds give two different ids. `--body-file -` takes stdin. update --stage ready sends `todo` with no `expected` key when the umbrella has `moves: false` and when it has no moves. The refusals send nothing (no `req-*` file) or only describe. For a describe answer with `can` all false, add, update --comment, --title, --body-file, --state and --stage each name the right ability.

## ygg-backlog-T005: ygg backlog delete asks before it deletes

- **Acceptance criteria:**
  - [ ] `ygg help`, command-schema.txt (`backlog delete`) and the README gain the delete line exactly as given, and the command-tree and docs tests pass.
  - [ ] `delete K --yes` asks nothing, sends describe and then delete with key K, and prints `deleted K`.
  - [ ] Without --yes and with a terminal on stdin, it prints ` delete K from the tracker? type yes to confirm: ` and deletes only on the line `yes`. Any other line, or end of input, prints `not deleted`, runs no adapter and exits 2.
  - [ ] Without --yes and with stdin that is not a terminal, it asks nothing, runs no adapter, exits 2, and the message says to give --yes.
  - [ ] When describe says `can.delete` is false, it exits 2 with `the adapter cannot delete (describe says can.delete is false)` and sends no delete. An `unsupported` error answer to a delete that was sent exits 1 with `the tracker answered unsupported: ...`.
- **Named test:** internal/cli/backlog_test.go: TestBacklogDelete
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** ygg-backlog-T004

### What the plan says

Add `ygg backlog delete`. Write the test first in `internal/cli/backlog_test.go`, reusing its helpers. It fails because the subcommand does not exist.

Files to change:

- `internal/cli/cli.go`: in `const usage`, add right after the `ygg backlog    update` line, exactly:

` ygg backlog    delete <key> [--yes] [--project <dir>] [--config <factory.yaml>] `
Add a `yes bool` to `flags` if it has none.

- `internal/cli/groups.go`: add `"delete": c.backlogDelete` to backlogGroup's map.
- `internal/cli/testdata/command-schema.txt`: add `backlog delete` once, after `backlog update`. Change no other line.
- `README.md`: add the line (without the leading two spaces) after the `ygg backlog update` line.
- `internal/cli/backlog.go`: add `backlogDelete` (`c.parse("backlog delete", args, 1, ...)`, with `--yes` and `--config`).

Behaviour: without --yes, confirm before anything else runs. When `isTerminal(c.in)` (the function in `internal/cli/models_setup.go`) is false, exit 2 with `ygg backlog: delete <key>: standard input is not a terminal; give --yes to delete without a question`. On a terminal, print ` delete <key> from the tracker? type yes to confirm: ` to stdout and read one line from c.in with bufio. Delete only when the line, without its line end, is exactly `yes`. Otherwise (another word, or EOF) print `not deleted` and return 2. With --yes, ask nothing. Then resolve the config, Describe, `backlog.Require(ans.Can, "delete")`, and send `{Op: delete, Key: key}`. On success print `deleted <key>`. Errors go through `backlogFail`. No other code path in Odin sends delete.

Tests (`t.Parallel()` first) use a `strings.Reader` for non-terminal input, and a small reader type with `IsTerminal() bool { return true }` around `strings.NewReader("yes\n")`, `"no\n"` or `""` for the terminal. Check that no `req-*` file exists when the person does not confirm or stdin is not a terminal. Check that `--yes` records describe then delete. Check the can.delete refusal, and that an `unsupported` answer to delete exits 1 and prints `the tracker answered unsupported:`.

## ygg-backlog-T006: The architecture page describes ygg backlog

- **Acceptance criteria:**
  - [ ] docs/architecture.md, in §Responsibilities, has a paragraph that lists the five `ygg backlog` commands and contains `ygg backlog`, `YGG_TRACKER_TOKEN` and `trackers`.
  - [ ] The paragraph names both sources of the tracker config, the 60-second limit, the adapter's environment, the refusal of a factory.yaml inside the project, and that `ygg backlog` is not `ygg view board`.
  - [ ] TestTheArchitectureDescribesYggBacklog and every other test of internal/cli/docs_test.go pass.
- **Named test:** internal/cli/docs_test.go: TestTheArchitectureDescribesYggBacklog
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** ygg-backlog-T005

### What the plan says

Write the test first: add `TestTheArchitectureDescribesYggBacklog` to `internal/cli/docs_test.go`. It calls `t.Parallel()` first, reads `docs/architecture.md` as the other tests there do, and checks that the page contains `ygg backlog list`, `ygg backlog get`, `ygg backlog add`, `ygg backlog update`, `ygg backlog delete`, `YGG_TRACKER_TOKEN`, `trackers`, `umbrella.yaml` and `60`. It fails because the page has no such paragraph.

Then add one paragraph to `docs/architecture.md`, in §Responsibilities, right after the paragraph that starts with `` `ygg view board` (package `internal/tracker`) ``. Change no other paragraph. It says:

- `ygg backlog` (package `internal/backlog`, commands in `internal/cli/backlog.go`) works on the items of the project's own tracker with five commands: `ygg backlog list`, `ygg backlog get`, `ygg backlog add`, `ygg backlog update` and `ygg backlog delete`.
- The tracker config comes from two places: the `tracker` block of the project's umbrella.yaml (type, stage map, `moves`), and the operator's entry in the `trackers` list of factory.yaml, matched by the project's `origin` remote or, with no origin, by its absolute folder path, which gives `command`, `scope`, `url` and `token_env`.
- `ygg` runs the adapter program once for each request, without a shell, in the project folder, with a fixed 60-second limit. Its environment holds only `PATH`, `HOME`, `TMPDIR`, the locale variables and `YGG_TRACKER_TOKEN`, which is set to the variable that `token_env` names.
- It refuses a factory.yaml inside the project, since a run could change it.
- `ygg backlog` is not `ygg view board`, which shows a run's own tasks.
- Exit codes: 0 done, 1 the adapter failed, 2 refused.
