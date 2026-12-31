---
title: Agent adapters spec: the session runner, the registry and options
status: draft
date: 2026-12-20
related: [../../1-product/design/2026-12-20-agent-adapters-design.md, ../plans/2026-12-20-agent-adapters/plan.md, ../backlog.md]
style: spec
---

# Agent adapters spec: the session runner, the registry and options

The engineering spec of the [agent adapters design](../../1-product/design/2026-12-20-agent-adapters-design.md). It
changes where code lives, not what a run does: every behaviour in §4 stays as it is. Where this spec differs from the
design, §7 says so.

> **From the switch on, parts of this spec no longer hold.** The change
> [model-endpoints](../changes/2026-12-29-model-endpoints/delta.md) (R3, R10 to R12) is built, and it holds when its
> pointers are on `main`. From then on:
>
> - A role names an agent and a model by its common name. `ygg` finds the endpoint that serves the step, and hands
>   the adapter this place: the protocol, the endpoint's own name for the model, its sizes, its efforts and whether
>   it reads pictures.
> - `RunsLocal`, `Hosts` and `Paid` of §3.3 end, and so does the model list in `Env`. A new field, `API`, says which
>   protocol the adapter speaks: `anthropic` for `claude-code`, `openai` for `opencode` and `pi`, none for
>   `scripted`. Only an endpoint of that protocol can serve the step.
> - A session gets the address of the gateway and a placeholder. The adapter MUST NOT put a credential in it, and
>   names no host for the firewall.
> - `opencode` takes the package `@openrouter/ai-sdk-provider` at `openrouter`, and `@ai-sdk/openai-compatible` at an
>   endpoint of the operator's own.
> - `opencode` and `pi` report tokens and no cost.
> - `images` and `price` are facts of the model at its endpoint, and a role that has one of them is refused. In the
>   table of §4.1, `opencode` reads images when the entry of the model has `images: true`, and its columns on
>   payment, local models and hosts end.

## 1. Summary

Three pieces, in this order. **The session runner** (`gleipnir/session`) runs one agent session in the sandbox and owns
the process, the silence guard, the transcript, the caps and the failure kinds; an adapter becomes a **driver** that
builds a command and reads its own event lines. **The registry** (`gungnir/agent` and `gleipnir/adapters`) lets Odin
and the schema ask an adapter what it can do, instead of switching on its name. **`options:`** moves the settings that
one adapter understands out of the common role.

## 2. Components

| Part | Where | Step |
| --- | --- | --- |
| Golden tests of both adapters, written before anything moves | gleipnir `opencode`, `claudecode` | 1 |
| `session.Run`, `Driver`, `Signal` | gleipnir `session` (new) | 1 |
| opencode as a driver | gleipnir `opencode` | 1 |
| claude-code as a driver | gleipnir `claudecode` | 2 |
| `agent.Spec`, `agent.Env`, the local-model helper, `agent.Hosts` | gungnir `agent` (new) | 3 |
| `schema.Adapters` and the loader taking it | gungnir `schema` | 3 |
| The specs and the list `adapters.All` | gleipnir `adapters` (new) | 3 |
| Odin asks the registry | odin `internal/agents`, `internal/engine/screens.go`, `internal/cli/doctor.go`, the ten `LoadFactory` callers | 3 |
| `options:` in the role, its validation, the editor view | gungnir `schema`, odin `internal/agents`, `internal/graphserve` | 4 |

## 3. Behaviour

### 3.1 The driver

```go
package session

// Driver is what an adapter supplies for one session.
type Driver interface {
	// Command is what the sandbox runs. The runner adds nothing to Env.
	Command(t gungnir.Task) (Command, error)
	// Observe is called once for each line of the session's standard output, in order.
	Observe(line []byte) Signal
	// Usage reads what a stream used so far; it is called on a stream that may end mid-line, and on failures.
	Usage(stream []byte) gungnir.Usage
	// Finish turns a whole stream into the result. On failure it returns a *gungnir.SessionError with its Kind and Usage.
	Finish(ctx context.Context, t gungnir.Task, stream []byte, exit int, stderr string) (gungnir.Result, error)
}

// Starter is optional. When a driver has it, the runner calls Start once, after the transcript opens and before the
// session's command, with the context bound by t.Timeout. opencode runs its `--version` probe there.
type Starter interface {
	Start(ctx context.Context, t gungnir.Task)
}

type Command struct {
	Argv  []string
	Env   map[string]string
	Stdin io.Reader
}

// Signal is what one output line meant. The zero Signal means nothing.
type Signal struct {
	Tokens    int64 // input plus output tokens this line adds, for the token cap
	Turn      bool  // the line ends one turn of the work, for the turn cap
	TurnCap   bool  // the driver's own reading says the session is at its turn cap now
	ToolStart bool  // a tool call began
	ToolEnd   bool  // a tool call ended
}

type Options struct {
	Name       string        // the adapter's name, the prefix of every error text
	Inactivity time.Duration // 0 turns the silence guard off
	MaxStream  int           // bytes of output kept and written; 0 means 16 MiB
}

func Run(ctx context.Context, t gungnir.Task, d Driver, o Options) (gungnir.Result, error)
```

### 3.2 What `Run` does, in this order

1. `t.Sandbox == nil` gives `gungnir.ErrNoSandbox`. A `t.Timeout` above zero bounds the context.
2. It calls `d.Command` first. A refused task returns its error and leaves no transcript file, as before.
3. It opens the transcript at `<TranscriptDir>/<node>-<attempt>.jsonl` (the path `transcriptPath` gives today) and
   keeps at most `MaxStream` bytes of stream and of transcript. The folder is created with mode 0750. A transcript open
   error is returned unwrapped. If the driver is a `Starter`, the runner then calls `Start`.
4. It calls `t.Sandbox.Run` with the standard output going to the stream buffer, the transcript and a line watcher,
   and standard error to its own buffer.
5. For each line the watcher calls `d.Observe`, then: it adds `Tokens`; when `t.MaxTokens > 0` and the sum passes it, it
   stops the session once (**token cap**); it counts `Turn`, and it stops the session once (**turn cap**) when
   `Signal.TurnCap` is set, or when `t.MaxTurns > 0` and the `Turn` count passes it; `ToolStart` and `ToolEnd` move an
   in-flight counter.
6. **The silence guard.** With `Inactivity > 0` a timer resets on every write to standard output. While the in-flight counter is
   above zero the timer is held, and it starts again, from the full limit, when the counter returns to zero. When the
   timer fires, the session is stopped and marked idle.
7. The failure order, which is the order opencode applies today and claude-code's subset of it: a token cap gives
   `FailureTokenLimit`; an idle stop with a live parent context gives `FailureAgent` with the text
   `<name>: no output for <limit>: the session was ended as stalled`; a turn-cap stop with a live parent context is not
   a failure; any other error from the sandbox gives `FailureInfra`, or `FailureAgent` when the parent context is done;
   output past `MaxStream` gives `FailureAgent`; then `d.Finish` decides.
8. On success it fills `TranscriptPath`; `Provider` and `CLIVersion` stay the driver's.

Every error text begins with the adapter's name, a colon and a space (`<name>:`), and is otherwise the text of today's adapters, character for character.

### 3.3 The registry

```go
package agent // gungnir/agent

type Spec struct {
	Name        string
	New         func(role schema.Role, env Env) (gungnir.Agent, error)
	ReadsImages func(role schema.Role) bool
	Paid        func(role schema.Role) bool     // bills a paid API
	RunsLocal   bool                            // may name a local/<name> model
	SandboxOnly bool                            // false only for scripted
	Hosts       func(role schema.Role) []string // firewall hosts; not asked for a local model
	Options     *jsonschema.Schema              // the shape of options:; nil means the adapter takes none
	Doctor      func(role schema.Role, env Env) []string // warnings for ygg doctor; may be nil
}

type Env struct {
	Privacy   string // factory.yaml's privacy
	Models    *schema.ModelList
	Getenv    func(string) string
	ConfigDir string
}

type Registry []Spec
func (r Registry) Find(name string) (Spec, bool)
func Hosts(r Registry, role schema.Role) []string // none for a local model, else the spec's
func ResolveLocal(role schema.Role, list *schema.ModelList) (Local, error) // base URL, context, output limit, price
```

`Doctor` returns each warning as `<what>: <message>`. The message holds the placeholder `{role}` for the role's name.
Odin prints each warning at the step that owns `<what>`: `price` where the price check ran, `env` at the start of the
sandbox check. An identical text prints once, so `ygg doctor`'s text is unchanged. `session.ParseInactivity`
(gleipnir) holds the rule odin had: a limit from 30 seconds to 1 hour.

`gleipnir/adapters.All` is the one list, in the order `claude-code`, `opencode`, `scripted`. Its tests assert the table
of §4.1.

### 3.4 The schema asks, and never names

```go
package schema

// Adapters is what the schema needs to know about the adapters.
type Adapters interface {
	Known(name string) bool
	Names() []string
	Paid(role Role) bool
	RunsLocal(name string) bool
	SandboxOnly(name string) bool
	CheckOptions(role Role) error
}

func LoadFactory(path string, ad Adapters) (*Factory, error)
func ParseFactory(file string, data []byte, ad Adapters) (*Factory, error)
```

`KnownAgent`, `PaidAPI` and `PaidModel` take an `Adapters`, or move to it: `PaysPerToken(ad)` and
`PaidModel(ad, agent, model)` take the adapters. `factory.schema.json` drops the `enum` of
agent names and the `script` rule, which Go checks through `Adapters`; the error text for an unknown agent is unchanged. `CheckOptions` arrived with `options:` (AA-T08), not with the
registry (AA-T05). The `script` rule left `factory.schema.json` at the same time, so until then a scripted role
without a script still loaded.
Odin reaches the loader through one helper, `cli.loadFactory(path)`, which passes `adapters.Registry`. Tests of the
schema pass a stub from `gungnir/schema/schematest`.

### 3.5 `options:`

`Role` gains `Options map[string]any` (`yaml:"options"`). `script` leaves the common role and becomes a key of the
scripted adapter's options. `CheckOptions` validates the block against the spec's `Options` schema: an unknown key, a
wrong type, or any `options:` on an adapter whose spec has none is an error that names the role and the key. The
common fields `model`, `reasoning`, `price`, `inactivity` and `images` do not move. The graph editor and the dashboard
show `options:` as a plain map. `GraphStoreRole` carries `options` for the editor.

## 4. What does not change

### 4.1 The capability table

| Adapter | Reads images | Paid | Local models | Sandbox only | Hosts (not local) |
| --- | --- | --- | --- | --- | --- |
| `claude-code` | always | no | no | yes | none: through the run's gateway |
| `opencode` | when the role sets `images: true` | yes | yes | yes | `openrouter.ai` |
| `scripted` | never | no | no | no | none |

### 4.2 Everything else

- The ledger events, the transcripts, the usage numbers and the exit codes of a run.
- The default silence limit: 5 minutes for opencode, none for claude-code unless the role sets `inactivity`.
- The error text of every failure, except the factory loader's text for a role that names an unknown agent, which is
  kept. A golden test asserts both.
- `ygg doctor`'s text, byte for byte.
- The guarded paths of Gleipnir (`sandbox/**`, `checks/**`, `scan/**`) and of Odin (`internal/engine/gates.go`,
  `land.go`, `internal/{gate,ledger,lock,shrink,testguard}/**`). No step edits one. A step that must stops at a
  guardrail for a person.

## 5. Tests

- **Golden tests, step 1, first.** For each adapter, the existing fake-sandbox tests write the result, the usage, the
  error text and the transcript of each case to `testdata/golden/<case>.json`: success, submit, token cap, turn cap,
  quota, transient crash, infra error, truncated output, compaction, a local model. They pass on the code before
  the move. Every later step leaves them byte for byte unchanged.
- **The runner**, with a fake driver and a fake sandbox: the guard fires after the limit; each output line resets it; a
  tool in flight holds it; it restarts from the full limit when the tool ends; the token cap and the turn cap stop the
  session once; the failure order of §3.2; the transcript has the stream; output past `MaxStream` fails the session.
- **The registry:** the table of §4.1; `Hosts` of a local model is empty; `ResolveLocal` gives what `fillLocal` gives
  today for the same model list.
- **The loader:** an unknown agent, a paid agent without a spend limit, a local model on an adapter that cannot run it,
  an adapter outside a sandbox, and each `options:` error, all with a stub `Adapters`.

## 6. Order

Four steps, stacked within a repo: (1) golden tests, `session`, opencode on it; (2) claude-code on it; (3) the registry,
the loader and Odin; (4) `options:`. The tasks and their repos are in the
[plan](../plans/2026-12-20-agent-adapters/plan.md).

## 7. Where this spec differs from the design

- **The schema names adapters too.** The design counted three name switches in Odin. Gungnir's `schema` has four more
  (`agents`, `PaidAPI`, `checkLocal`'s "only opencode runs a local model", and "only scripted runs outside a sandbox")
  and `factory.schema.json` lists the agent names in an `enum`. §3.4 replaces them with `Adapters`, and the loader's
  signature changes in ten places in Odin and nine tests. The design said Odin validates `options:`; it is the loader,
  through `Adapters`, so a bad block fails at the same moment as any other bad role.
- **`ygg doctor` names `claude-code` as well** (`doctor.go:313`, a warning when `ANTHROPIC_API_KEY` is set). It moves to
  the spec's `Doctor`.
- **The driver has four parts, not three:** `Usage` is separate from `Finish` because the runner needs the tokens used
  so far when it stops a session itself.
- **The design's tool-in-flight guard depends on an adapter's events.** Whether opencode names a tool call before it
  ends is read in step 1 (task AA-T03). Until then the guard, as built in `session`, is exercised by the fake driver.

### Decided while building (2026-12-20)

- **`Finish` takes a context.** Both adapters read the submitted draft through the sandbox after the stream ends, which
  needs a context. The runner passes the timeout-bound one, not the one it cancels at a cap.
- **An optional `Starter`.** opencode's `--version` probe must run inside the transcript and the timeout, not before.
- **`Signal.TurnCap`.** opencode's turn-cap rule is stateful: it ends a session at a step at or over the cap that called
  a tool, and lets a closing answer or a compaction run. A plain count of `Turn` signals cannot say that, so opencode's
  driver says when the cap is reached. claude-code sets neither: Claude Code stops at `--max-turns` itself.
- **`Command` runs before the transcript opens.** A refused task must leave no transcript file, as before.
- **The transcript path is `<node>-<attempt>.jsonl`.** It is the path `transcriptPath` gives today; the role was never
  in it.
- **The silence guard resets on every write to standard output**, as today's opencode guard did, not only on whole
  lines.
- **The transcript folder is created with mode 0750.** It was 0755; gosec refuses 0755 in new code.
- **A transcript open error is returned unwrapped.** Callers read its text today.
- **`Env.Privacy` is a string.** It is factory.yaml's `privacy` value, not a flag.
- **`Doctor` warnings are `<what>: <message>`.** Odin must print each at the step that owns it, once, to keep
  `ygg doctor`'s text unchanged. `session.ParseInactivity` holds the 30s to 1h rule odin had.
- **`CheckOptions` came with `options:`, and the `script` rule left the JSON schema with it.** A scripted role without
  a script therefore never loaded. `PaysPerToken(ad)` and `PaidModel(ad, agent, model)` take the adapters.
  `GraphStoreRole` carries `options` for the editor.
- **opencode never signals a tool start.** It prints a `tool_use` event only when a tool has ended: in 58 lab
  transcripts, 1,644 events, all `completed` or `error`, each printed 1 to 3 ms after the tool ended. opencode keeps the
  plain silence guard, so a long tool call there still needs the role's `inactivity`. Claude Code names a tool when it
  starts, so its guard holds while a tool runs.
- **The pins move together.** yggdrasil's `go.work` builds odin against the checked-out gungnir and gleipnir, so their
  pins move with odin's once AA-T07 lands.
- **`schema/pack.schema.json` still lists the agent names** for a pack's roles. It is left to the pi design.
