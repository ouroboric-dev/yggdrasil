# Operations

This folder contains the runbooks to operate Yggdrasil: install, upgrade, `ygg doctor` and recovery. It
fills as v0 becomes usable.

The paid proof runs, in order, with their commands and what to write down, are in [Proof runs](proof-runs.md).

The local model server, from its setup to troubleshooting, is in [Local models](local-models.md).

How to connect OpenRouter and servers of your own, and what an operator does at the switch to endpoints, is in
[Endpoints](endpoints.md). The pages here are for a `ygg` from after that switch.

The gateways that hold the credentials of the models outside the sandboxes are below, under
[The gateways](#the-gateways). The first run with a Claude subscription through one is in
[The first real run through the gateway](gateway-first-run.md).

The checklist for a finished realm is in [realm-readiness.md](../../2-engineering/realm-readiness.md). How to
make a new realm is in [Create a realm](../how-to/create-a-realm.md).

## Name a graph

A run names the graph it follows. A graph is a folder in [Voluspa](https://github.com/ouroboric-dev/voluspa), such
as `software`, with a `graph.yaml` and the stage prompts. It holds no stack and no leaf recipe; the realms hold
those.

- `ygg run --graph <name|dir>`: a bare name is found in the `graphs` store, the folder that `graphs.dir` of
  `factory.yaml` names. A path is used as it is.
- The graph pin: when `--graph` is a name, the first run of a project writes `graph:` and `graph_version:` at
  the top of its `umbrella.yaml`. A path pins nothing. A later run of another graph, or of another version, is
  refused. A project that still pins a realm at the top is refused, with the way to pin a graph.
- A library graph: `ygg run --graph <library>/<graph>`, such as `voluspa/software`, where the first half is a
  library of the `libraries` section of `factory.yaml` (`<name>: { dir: <absolute path> }`). The graph is built from
  the parts of the libraries. A library's `dir` is the top of its git repository; a sub-folder of a repository is
  refused. The steps are in [Build a process from parts](../how-to/build-a-process-from-parts.md).
  - `--set <name>=<value>` (repeatable) gives a value to a parameter of the graph. The `params` section of
    `factory.yaml` (`<library>/<graph>: {<name>: <value>}`) gives the next value, then the default of the graph.
    Both apply to a library graph only.
  - `--library <name>=<dir>` (repeatable) reads that library from the folder as it is: nothing is pinned for it, and
    the record of the run says `local: true`.
  - The library pins: the first run that reads a library with no pin commits `umbrella.yaml` with the commit of the
    library folder's `HEAD`, under `libraries:`. Later runs read the libraries at those commits. A run in flight
    reads its own copy of the graph, so a new pin touches no run that has started.
  - `ygg library pin <library> [<commit>]` moves the pin (default: the folder's `HEAD`) in a commit of `umbrella.yaml`
    alone, and prints the old and the new commit.
  - A project pins a graph pack or libraries, not both: a library run in a project with a `graph:` pin is refused.
- Every leaf pins its own realm in `umbrella.yaml`, and the realm of a leaf comes from that pin alone. There is no
  lead realm and no `ygg run --realm`.
- The runtime pin: a project pins one runtime realm, such as `niflheim-local`, with `runtime` and `runtime_version`
  at the top of its `umbrella.yaml`. `init` records it from the leaves file, and the run starts the services for the
  `needs` of the leaves' realms from it.
- `--realm` is for `ygg sandbox build` only, which builds the stack of each realm it names (or `--all`).

### The UI design in three stages

A run of the `software` graph whose spec names a leaf of a UI realm designs the screens in three stages before the
UI gate. A run with no UI realm skips all three and the gate.

1. `ui-outline` (role `planner`) lists the screens: each one's id, address and flows, and the components it uses.
2. `ui-recipes` (role `planner`) writes one recipe for each component the outline names.
3. `ui-design` runs one session for each screen, in the role `designer`. Each session sees its own screen, the
   recipes of its components and the screen it replaces from an earlier design, and nothing of the other new
   screens. Odin joins the answers into one design in the outline's order and checks the whole. A screen the join
   refuses is asked again alone, with the reason, up to `attempts` (3) in one run of the stage.

`ui.md`, the prototype pages and the gate are the same as for a design made in one piece.

**`parallel`.** The `ui-design` node of `graph.yaml` sets `parallel: 1`: one screen at a time. To run N screens
together, copy the `software` graph folder, change the number in the copy's `graph.yaml`, and give the copy's path
to `ygg run --graph`. Higher values finish sooner and use about the same tokens, but the provider sees N requests
at once. A provider that rate-limits answers
some of them with an error, and each failed session counts as a failed attempt of its screen. A local model server
serves one request at a time (see [Local models](local-models.md)), so `parallel` above 1 gains nothing there. The
token, turn and dollar caps are checked before each session starts. When a cap is reached no new session starts,
the sessions already running finish, and their usage counts. Start with 1 and raise it only after a run showed
that your provider and caps allow more.

**Resume.** A resume of a stopped run asks only the screens that have no kept answer; the others are not run again,
and cost nothing. This holds for a stop of any kind: a cap, a failed session or a screen that was blocked.

- A screen whose session answers that it is blocked stops the run at `external-input`, and the stop names the screen
  and gives its reason. Give what the screen lacks, as the reason says, then `ygg run resume`: the blocked screen is asked again and the screens already answered are kept.
- A session ended for silence (no output for 5 minutes by default for an `opencode` or a `pi` role; a `claude-code` role has
  no guard unless its `inactivity` is set; `inactivity` in `factory.yaml` sets this time, from 30s to 1h) or for a cap on its tokens or turns fails that screen only, and it
  is asked again alone within `attempts`.
- A rejection at the UI gate is different: it runs all three stages again, from `ui-outline`, with the reason as
  the `rejection` the stages read. The kept answers belong to the design that was rejected, so none is reused.

**What the UI gate shows.** `ygg run review <run-id> <gate>` serves the prototype of every screen, in light and dark at
390, 820 and 1280 pixels, with a verdict and a reason for each screen and for the whole design. When the product has
an earlier UI design, the page also lists the components whose recipe is kept or changed and the screens that
replace an earlier screen. It shows the joined design, so the gate looks the same whatever `parallel` was. A saved
choice approves nothing: run `ygg run approve` or `ygg run reject` after it.

### Run the content smoke run

`ygg-smoke-realms.sh --graph software --brief <brief> --tag h15` (in `ouroboric/scripts`) runs the content smoke
run on the real realms.

- The first time, and whenever the images are gone, add `--build`: it builds the sandbox image of every realm.
- An unattended content run stops at `version-t1-contract-gate` (B-072), with exit code 3. It needs `ygg run approve`.
- Approve and resume need the engine environment (`CONTAINER_HOST`, the devcontainer CLI on `PATH`, the empty
  registry auth). Run them under `ygg-engine.sh`, from the folder that holds your `ouroboric` and `yggdrasil`
  clones side by side:

```zsh
cd yggdrasil/engine/odin
../../../ouroboric/scripts/ygg-engine.sh run --folder $WORK/content -- \
  go run ./cmd/ygg run approve <run-id> <gate> --seen <code> --project <project> --note "..."
../../../ouroboric/scripts/ygg-engine.sh run --folder $WORK/content -- \
  go run ./cmd/ygg run resume <run-id> --project <project>
```

- `--folder` is the folder that holds `factory.yaml`.
- `<project>` is the project folder, the one the smoke script prints as `smoke-realms: made <project>`. The run
  lives there. Odin's `--project` defaults to `.`, so without it the commands do not find the run.
- With `ygg` on `PATH`, `ygg run approve …` replaces `go run ./cmd/ygg run approve …`.

The `ygg run resume` and `ygg run approve` lines that `ygg` prints on a stop do not carry this environment (B-096).

## Choose an agent for a role

Each role in `factory.yaml` names an `agent`. The agents are `claude-code`, `opencode`, `pi` and `scripted` (a script
for tests and smoke runs). Roles are independent: one run may use a different agent for each role, such as
`claude-code` for the planner, `pi` for the implementer and `opencode` for the reviewer.

`pi` is the agent of the [pi coding agent](https://pi.dev). It runs only in a sandbox, as `opencode` does. Name it on a
role, with a model that one of your endpoints has:

```yaml
roles:
  implementer: { agent: pi, model: qwen3.8-27b }
  reviewer: { agent: pi, model: glimmer-1.5-30b, reasoning: low }
```

The name of a model does not say where it is. `endpoints` has each model with its sizes and price, and `--serve` or `serve`
says which endpoint serves a step. See [Endpoints](endpoints.md).

What a `pi` role reads from its settings and from `factory.yaml`:

- `model`. The name below `models` of an endpoint. The session reaches it through a gateway, as `opencode` does. It gets
  no key, and the sandbox's firewall opens no host for it.
- `inactivity`. A `pi` session that prints nothing for 5 minutes is ended and fails that attempt. Set `inactivity` on the
  role, from `30s` to `1h`, to change the time. An endpoint can have its own `inactivity`, which then counts for the
  sessions there. Neither `pi` nor `opencode` has a wait of its own for a server: `inactivity` alone counts. `opencode`
  prints a part of an answer, and a tool call, only when it is complete. So its `inactivity` must be longer than the longest
  answer of a slow server and longer than the longest tool call. For both agents, a server with one slot adds the time of the
  requests in front. See
  [Set how long a server may be silent](endpoints.md#set-how-long-a-server-may-be-silent). `pi` still tries a failed request
  three times. `pi` names a tool call when the call starts, so while a tool runs, such as
  a long build or test, the guard is held and does not end the session; it counts again, from the full time, when the
  last tool ends. A tool call that never returns is stopped by the task's time limit, not by this guard.
- `reasoning`. `low`, `medium`, `high` or `off`, and only a word that `efforts` has in the entry of the model. Without it,
  the role gets the highest effort of the entry. An entry with no `efforts` sends none.
- `privacy: strict`, set once in `factory.yaml` and not on the role. At `openrouter`, `pi` asks OpenRouter to deny data collection, to use only zero-data-retention
  providers and not to fall back to another provider. An endpoint of your own needs `private: true` in a strict run.

`images: true` and `price` stand with the model at its endpoint. `ygg` refuses them on a role.

`pi` takes no `options:` key.

## A run stops at `finding-disputed`

A reviewer raised a finding, and the implementer said with a check and a test that the reviewer is wrong. The run
stops with exit code 3 when no check of the loop can settle the dispute, or when the attempts ran out with a
disputed blocker that no check settled. This is not `attempts-exhausted`.

- Read the gate file or `ygg view status`: it shows both sides, the reviewer's claim and location and the implementer's
  evidence.
- You rule for the implementer with `ygg run approve <run-id> <gate> --seen <code> --note "..."`, then `ygg run resume`. The finding stays
  open in the ledger until B-113 is built.
- You rule for the reviewer by sending the work back with guidance (`ygg run reject`).
- Both commands need the code of the stop, `--seen <code>`: see [Answer an approval point](../how-to/answer-an-approval-point.md).
- A dispute that a check settled does not stop the run. The finding is `overruled`, and `ygg view status` lists it with
  both sides and the check run, so you can audit it afterwards.

## A run gives up a task

A task's loop gives up when its attempts run out, or when its reviewer's answer cannot be read. What the run does
then depends on its mode.

- A `key-points` or `step-by-step` run stops at that loop, with exit code 3. Read the gate file and rule on it
  with `ygg run approve` or `ygg run reject --reason "..."`. `ygg` prints which of the two the stop takes.
- An `unattended` run gives the task up and goes on. The task is blocked, with the reason, and each task that
  depends on it is blocked too. The task's work is kept on the ref `refs/ygg/<run-id>/blocked/<task>` of its leaf,
  and the leaf's `main` is as it was before the task. The run builds the other tasks and ends with exit code 5.
  It lists the given-up tasks first, and `ygg view status` shows each one on a `blocked:` line.

### Stop an unattended run at a loop that gave up

Put this line in `factory.yaml` before the run starts:

```yaml
gates: { escalation: stop }
```

An unattended run then stops at a loop that gave up, as a run of the other modes does: exit code 3, a gate file,
and the run waits for `ygg run approve` or `ygg run reject`. It gives no task up at a loop. The line changes nothing in
the other modes, which stop there without it.

- Set it for a paid run that a person watches. You are there to rule on the loop at once. Without the line the
  run goes on, and it pays for every task that it can still build before you see what went wrong.
- Leave it out for a run that nobody watches, such as a benchmark run. That run must never wait for a person. It
  ends with exit code 5, and you take up the given-up tasks afterwards.
- At that stop you rule with `ygg run approve` or `ygg run reject`, not with `ygg run retry`: the task is not blocked, and
  `ygg run retry` refuses it. A rejection gives the loop its attempts again, with your reason.
- An approval of work whose own check still fails is refused later, at the merge gate.
- The proof-run script writes the line with `--escalation-stop` (see [Proof runs](proof-runs.md)).

### Take up a given-up task

`ygg run retry <run-id> <task>` takes up again a task that the run gave up. `<task>` is the id on a `blocked:` line of
`ygg view status`. Repair the cause first when it is outside the task, such as a service that was down: the retry
builds the task as the plan has it.

```zsh
ygg view status <run-id> --project <project>
ygg run retry <run-id> <task> --reason "..." --project <project>
```

The command goes on with the run, so it starts sessions and costs money. It needs the credentials and the engine
environment, as `ygg run resume` does: run it under `ygg-engine.sh`, as shown in "Run the content smoke run".

What it does:

- The task is to do again, and so is each task that was blocked only because of it. A task that also depends on
  another blocked task stays blocked, and its reason names that task.
- The run builds the tasks that are to do, in the plan's order. It builds no done task again.
- `--reason` is one line of text. The task's implementer reads it, and the reviewers read it as the operator's
  ruling. Say why the task is taken up again and what to do this time. Without `--reason` they get none.
- The task's loop has its attempts again, with no finding open. The new attempt starts from the leaf's `main`.
  It does not go on from the given-up work, which stays on `refs/ygg/<run-id>/blocked/<task>`. A task that is
  given up a second time keeps that work on `blocked/<task>-2`.
- A run that had ended with exit code 5 runs its nodes after the tasks again: the grade and the retrospective.
  What they wrote before is kept in `earlier/<n>/` of the run folder.
- A run that waits at an approval point still waits there. The retried task is built after the task in hand.
- The ledger records `task_retried`. `ygg view metrics` counts the retry as an intervention: it is one of the
  rejections, with the kind `retry`.

What it refuses, with exit code 2 and no change to the run:

- The run is running. Wait for it to end, or stop it.
- The task is not blocked.
- The task is blocked only because a task that it depends on is blocked. The message names the task to take up,
  and the retry of that task takes this one with it.
- The run cannot be resumed. A realm that changed since the run started is refused as on a resume, and a retry
  does not pass that refusal: the work needs a new run (B-260).

## The gateways

A run has a gateway for each endpoint that its steps use: a container that holds the credential outside the sandboxes. A
session gets the gateway's address and a placeholder, never the credential. This holds for `claude-code`, `opencode` and
`pi`.

- **The placeholder.** It is cut out of what a session hands back and out of its error before `ygg` records them. The
  transcript is what the agent wrote and is left as it is, so it can hold the placeholder, which no gateway takes after
  the session. The gateway's address may be recorded: it is a fixed name inside the run's network.
- **Build the image once**, and again after an update of `ygg`: `ygg sandbox build`. `ygg doctor` says whether it is
  there.
- **Models.** A `claude-code` role names `sonnet`, `opus`, `claude-sonnet-5`, `claude-sonnet-5-5` or
  `claude-opus-5-5`. `ygg` refuses another before the run starts.
- **A realm may not open the host of an endpoint** in the hosts of its sandbox. This holds for `api.anthropic.com`,
  `openrouter.ai` and the host of each other endpoint in your `factory.yaml`, also when no step uses that endpoint. A run
  refuses such a realm, and `ygg doctor` warns of it.
- **A service** may not have the name of such a host, or a name that begins with `ygg-gateway`.

### What to do about a message

These messages are of a session of Claude Code, or of any gateway. The messages of the other endpoints are in
[Endpoints](endpoints.md#when-something-fails).

A message of a fault of the factory spends no attempt. Where the leaf holds uncommitted work of the session, the
message says so: leave it there until the resume.

| The message says | What to do |
| --- | --- |
| `the provider rejected the token (401), twice` | Make a new token with `claude setup-token`, put it where the message says, and run the command that ends the message |
| `the provider answers this session 401` or `403` | Read the error type in brackets. Check the account and the role's model. Then resume. Do not replace the token for this alone |
| `the provider still answers 429 (anthropic-ratelimit-unified-status: ...)`, exit code 4 | Wait, then `ygg run resume`. A quota is used up only when the message says so |
| `the gateway of NAME refused ...` with `This build will refuse it again` | Do not resume with this build. Update `ygg`, or file the line, and resume with the new build |
| `the gateway of NAME refused ...` without it | Resume. If it comes again, file the line |
| `the gateway of NAME ended N times in M minutes`, or `the run's gateway did not start` | Run `ygg doctor`, then the command that the message gives |
| `the gateway of NAME ended while the session ran`, `the connection to the provider broke`, or `did not report the session's end in time` | `ygg` tries again by itself. When the tries are used up, check the network and the engine, then resume |
| `a request with an unknown placeholder came while the session ran` | Resume. If it comes again, file it |
| `the gateway of NAME refused ... and the session still succeeded or went on` (a warning) | Nothing now. If sessions need what was refused, update `ygg` or file the line |
| `the gateway's image ... is not there` | `ygg sandbox build`, with the flags that the message gives |

`gateway.jsonl`, in the run's folder, holds what the gateway refused and counted. It holds no text of a session and no
token. `ygg doctor` names a gateway or a network of a sandbox that a killed `ygg` left, and `ygg run clean --apply` removes it.

### When the pin of Claude Code moves

The gateway passes only what a recording of that version showed. Whoever moves the pin records again, with
`scripts/ygg-gateway-record.sh`: first `--stand-in`, at no cost, then `--provider`, which uses the subscription and
which only a person starts. Until the lists name the new version, the test `TestTheListsNameThePinnedVersion` of
Gleipnir fails. The steps are in [the scripts' page](../../../scripts/README.md#when-the-pin-of-claude-code-moves).
OpenCode and pi have [steps of their own](../../../scripts/README.md#when-the-pin-of-opencode-or-pi-moves).
