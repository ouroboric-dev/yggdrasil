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
	Finish(t gungnir.Task, stream []byte, exit int, stderr string) (gungnir.Result, error)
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
2. It opens the transcript at `<TranscriptDir>/<role>-<node>-<attempt>.jsonl` (the path `transcriptPath` gives today),
   and keeps at most `MaxStream` bytes of stream and of transcript.
3. It calls `d.Command`, then `t.Sandbox.Run` with the standard output going to the stream buffer, the transcript and
   a line watcher, and standard error to its own buffer.
4. For each line the watcher calls `d.Observe`, then: it adds `Tokens`; when `t.MaxTokens > 0` and the sum passes it, it
   stops the session once (**token cap**); it counts `Turn`, and when `t.MaxTurns > 0` and the count passes it, stops the
   session once (**turn cap**); `ToolStart` and `ToolEnd` move an in-flight counter.
5. **The silence guard.** With `Inactivity > 0` a timer resets on every output line. While the in-flight counter is
   above zero the timer is held, and it starts again, from the full limit, when the counter returns to zero. When the
   timer fires, the session is stopped and marked idle.
6. The failure order, which is the order opencode applies today and claude-code's subset of it: a token cap gives
   `FailureTokenLimit`; an idle stop with a live parent context gives `FailureAgent` with the text
   `<name>: no output for <limit>: the session was ended as stalled`; a turn-cap stop with a live parent context is not
   a failure; any other error from the sandbox gives `FailureInfra`, or `FailureAgent` when the parent context is done;
   output past `MaxStream` gives `FailureAgent`; then `d.Finish` decides.
7. On success it fills `TranscriptPath`; `Provider` and `CLIVersion` stay the driver's.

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
	Privacy   bool
	Models    *schema.ModelList
	Getenv    func(string) string
	ConfigDir string
}

type Registry []Spec
func (r Registry) Find(name string) (Spec, bool)
func Hosts(r Registry, role schema.Role) []string // none for a local model, else the spec's
func ResolveLocal(role schema.Role, list *schema.ModelList) (Local, error) // base URL, context, output limit, price
```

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

`KnownAgent`, `PaidAPI` and `PaidModel` take an `Adapters`, or move to it. `factory.schema.json` drops the `enum` of
agent names and the `script` rule, which Go checks through `Adapters`; the error text for an unknown agent is unchanged.
Odin reaches the loader through one helper, `cli.loadFactory(path)`, which passes `adapters.Registry`. Tests of the
schema pass a stub from `gungnir/schema/schematest`.

### 3.5 `options:`

`Role` gains `Options map[string]any` (`yaml:"options"`). `script` leaves the common role and becomes a key of the
scripted adapter's options. `CheckOptions` validates the block against the spec's `Options` schema: an unknown key, a
wrong type, or any `options:` on an adapter whose spec has none is an error that names the role and the key. The
common fields `model`, `reasoning`, `price`, `inactivity` and `images` do not move. The graph editor and the dashboard
show `options:` as a plain map.

## 4. What does not change

### 4.1 The capability table

| Adapter | Reads images | Paid | Local models | Sandbox only | Hosts (not local) |
| --- | --- | --- | --- | --- | --- |
| `claude-code` | always | no | no | yes | `api.anthropic.com` |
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
