---
title: "A test pins the ygg command tree to a data file tasks"
status: draft
date: 2026-12-22
related: ["delta.md", "proposal.md"]
---

## pin-ygg-command-tree-T001: Command-schema data file and the test that compares it with ygg help

- **Acceptance criteria:**
  - [ ] `go test -run '^TestCommandSchema' ./internal/cli/` passes: the commands read from the real `ygg help` output equal the 49 lines of internal/cli/testdata/command-schema.txt.
  - [ ] With the line `models preset` removed from the file text, `commandSchemaProblems` returns a message containing `"models preset"`; with `ygg view frobnicate <run-id>` added to the help text, it returns a message containing `"view frobnicate"`; a file text with a line twice gives a message naming that line.
  - [ ] The real `ygg run rm` line gives only `run rm`: no `run run`, `run clone` or `run forget`.
  - [ ] internal/cli/cli.go, go.mod, go.sum and every existing test and golden file are unchanged; `go test ./internal/cli/` passes.
- **Named test:** internal/cli/command_schema_test.go TestCommandSchemaFailsOnMissingLine (written first), with TestCommandSchemaMatchesHelp, TestCommandSchemaFailsOnExtraHelpCommand and TestCommandSchemaRunRmFlagValues
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Pin the ygg command tree. Add two files only, both under internal/cli: `internal/cli/testdata/command-schema.txt` (new) and `internal/cli/command_schema_test.go` (new, package `cli`). Change nothing else: not `internal/cli/cli.go` (its `usage` const stays byte for byte), not the alias table, not any existing test (including `gpu_gone_test.go`), not `testdata/golden/doctor-output.txt`, not go.mod or go.sum. Add no dependency: use the standard library only.

## The data file

`internal/cli/testdata/command-schema.txt` holds one command per line: the command's full path after `ygg`, words separated by one space, no leading or trailing space, no blank line, no comment, no marker, each line once, and the file ends with a newline. It holds exactly these 49 lines, in this order:

```text
init
doctor
doctor --host
doctor --gpu
doctor --models
doctor --project
doctor --config
doctor --root
project init
project sync
project deps bump
project guardrails
library pin
run start
run resume
run approve
run reject
run retry
run review
run grade
run score
run record
run report
run rm
run clean
view status
view metrics
view board
graph
dashboard serve
dashboard url
dashboard rotate-key
dashboard workspace add
dashboard workspace list
dashboard workspace remove
dashboard workspace reindex
models setup
models start
models stop
models status
models load
models template
models clean
models preset
models server
models sources
models image
models build
sandbox build
```

Old names and hidden commands (`resume`, `pin`, `starter`, `status`, `metrics`, `runs rm`, `workspace add`, `deps bump`, `bridge`, `gpu`) are not in it.

## The function

In `command_schema_test.go`, write `func commandSchemaProblems(help, schema string) []string`. It reads the commands from the help text, reads the lines of the schema text, and returns every failure message (empty when all agree). Sort the messages so the output is stable.

Reading the help text:

- Only lines that start with ` ygg ` (two spaces) count. The `usage:` line and the `exit codes:` lines do not.
- After `ygg`, the first word is the group (`init`, `doctor`, `run`, ...).
- Tokenize the rest so that a `[...]`, `(...)` or `<...>` group, nested or not, is one token, with any trailing text such as `...` attached.
- Split the rest at each `|` that is outside brackets, parentheses and angle brackets.
- In each part: skip leading bracket tokens whose content starts with `-` (group flags such as `[--models <file>] [--folder <dir>]`). A bracket token holding one bare word, as in `run [start]`, gives that word (`run start`). Then take the leading bare words: words that do not start with `-`, `<`, `[` or `(`; stop at the first word that does.
- The first part's bare words give the subcommand path. A later part whose bare words are not empty continues the first part's path minus its last word: `dashboard workspace add <name> <dir> | list | remove <name> | reindex <name>` gives `dashboard workspace add`, `list`, `remove`, `reindex` under `dashboard workspace`; `models [--models <file>] [--folder <dir>] start | stop | ...` gives `models start`, `models stop`, and so on.
- A part with no bare word gives no command: `view board [--project <dir>] | --all [--projects <file>]` gives only `view board`.
- A line whose first part has no bare word gives the group alone (`init`, `graph`, `doctor`).
- Words inside brackets, flag values such as `forget|run|clone` and `<name|dir>`, and the trailing `(advanced)` are never commands.
- On the `doctor` line only, each flag (a word starting with `--`, inside or outside brackets) also gives `doctor <flag>`: `doctor --host`, `doctor --gpu`, `doctor --models`, `doctor --project`, `doctor --config`, `doctor --root`. Flags of other lines give nothing.
- A command seen on several lines (`run report`, `view metrics`) counts once.

Messages, each with the command in double quotes:

- A help command not in the file: `ygg help shows "<cmd>", which testdata/command-schema.txt lacks`.
- A file line not in the help: `testdata/command-schema.txt has "<cmd>", which ygg help lacks`.
- A file line seen more than once: `testdata/command-schema.txt has "<cmd>" twice`.
Report every such command, not only the first.

  ## The tests

Each top-level test calls `t.Parallel()` as its first statement. Get the real help text with the existing helper `runYgg("help")` from `groups_test.go` (it calls `Main` with the argument `help` and returns the standard output); fail if the exit code is not 0. Read the file with `os.ReadFile("testdata/command-schema.txt")`.

- `TestCommandSchemaFailsOnMissingLine` (write it first, and see it fail before the file holds its 49 lines): the real file with the line `models preset` removed gives a message containing `"models preset"`.
- `TestCommandSchemaMatchesHelp`: the real help and the real file give no message; on failure, print every message with `t.Error`.
- `TestCommandSchemaFailsOnExtraHelpCommand`: the real help with the line `ygg view frobnicate <run-id>` added gives a message containing `"view frobnicate"`; the real file with a line doubled gives a message naming that line.
- `TestCommandSchemaRunRmFlagValues`: reading the real `ygg run rm` line alone (as a help text of that one line) gives only `run rm`, and no `run run`, `run clone` or `run forget`.

Run `go test ./internal/cli/` and `go vet ./internal/cli/`; all tests that passed before still pass.
