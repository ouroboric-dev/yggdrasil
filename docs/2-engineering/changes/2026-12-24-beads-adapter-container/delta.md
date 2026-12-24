---
title: "The beads adapter runs bd in a container and syncs delta"
status: accepted
date: 2026-12-25
related: ["proposal.md", "tasks.md", "../../../1-product/design/2026-12-22-tracker-adapters-design.md"]
---

## Requirements

Words used below. A **change** is the operation `add`, `update` or `delete`. A **read** is `get` or `list`. An entry **syncs** when its setting `sync` is `yes`, by itself or by default. The **scope folder** is the folder that `target.scope` names; it holds `.beads`.

### The settings, in Gungnir and Odin

- **R1** (modified), in Gungnir `schema/factory.schema.json` and `schema.FactoryTracker`
  - Will read: an entry of `trackers` MAY hold `settings`, a map of text values for its adapter. A name MUST match `^[a-z][a-z0-9_]*$`, and a value MUST be text that is not empty. Any other name or value is refused when the config is loaded, with the file in the message; so `sync: true` is refused and `sync: yes` is text. Gungnir does not know what a setting means, with one exception (R2). A setting is never a credential. A `settings` key in a project's `umbrella.yaml` is refused as unknown, as today, so a repository can never name an image, a socket or an engine.
  - Reads now: an entry has no `settings`; the key is refused as unknown.
- **R2** (modified), in Gungnir `TrackerTarget` and `schema/tracker-protocol.schema.json`
  - Will read: the `target` of a request MAY hold `settings`, the map of the entry as the operator wrote it. The protocol stays version 1. An adapter that takes no settings ignores them; one that takes settings MUST refuse a name or a value that it does not know with the error `invalid`. One setting has a meaning for `ygg` too: `run` with the value `container` says that the adapter starts containers. Gungnir names both words (`TrackerSettingRun`, `TrackerRunContainer`), so that Odin and an adapter cannot write them differently.
  - Reads now: `target` holds `scope` and `url`, and nothing else.
- **R3** (added), in Gungnir `TrackerAnswer` and `schema/tracker-protocol.schema.json`
  - Will read: an answer with no error MAY hold one line of text about the tracker's copy. `not_sent`, in the answer to a change: the change was made on this machine and did not reach the tracker's remote, and why. `stale`, in the answer to a read: the adapter wanted to bring its copy up to date and could not, and why. `as_of`, in the answer to a read: the time of the last pull, in RFC 3339 and UTC, when the adapter answered from its copy without a pull. An answer to another operation, and an answer with an error, MUST NOT hold them. An adapter with no copy of its own leaves all three out.
- **R4** (modified), in Gungnir `trackertest`
  - Will read: the suite passes the settings of `Seeded.Target` and of `FaultPlan.Target` on every request, unchanged. It gains three cases. `settings-refused`: a request with a setting that the adapter does not take gets `invalid`, and an update sent with it changes nothing; the setup names such settings through an optional interface, `SettingsSetup`. `not-sent`: under the new fault `FaultNotSent`, an update answers no error, holds `not_sent`, and the item is changed. `stale-read`: under the new fault `FaultStale`, a get answers the item and holds `stale`. Each case is `Skipped` when the setup cannot provoke it, so the setups of the other two adapters stay as they are.
  - Reads now: the suite has 21 cases and none of these.
- **R5** (modified), in Odin `docs/architecture.md`, the part on `ygg backlog`
  - Will read: `ygg` passes the entry's `settings` in the `target` of every request, `describe` included, and reads none of them but `run` (R6). It never prints them and never writes them into a run's folder: `tracker-pending.json` holds no target, as today.
  - Reads now: the target holds the entry's `scope` and `url`.
- **R6** (modified), in Odin `docs/architecture.md`, the part on `ygg backlog`
  - Will read: when the entry's settings hold `run: container`, and only then, the adapter's environment gains one variable, `CONTAINER_HOST`, with the value of `sandbox.engine` of the same config. A `CONTAINER_HOST` in the environment of `ygg` is never passed on. Such an entry is refused, before the adapter runs, when the config has no `sandbox.engine` (`trackers: project "<name>" runs in a container, and the config names no sandbox.engine`), and when its `sandbox.mounts` is not empty (`trackers: project "<name>" runs in a container, which does not work with sandbox.mounts yet`), since the adapter mounts paths as the host has them.
  - Reads now: the adapter's environment holds `PATH`, `HOME`, `TMPDIR`, the locale variables and `YGG_TRACKER_TOKEN`.
- **R7** (added), in Odin `docs/architecture.md`, the parts on `ygg backlog` and `ygg run start --item`
  - Will read: `ygg` prints what R3 adds on its standard error, one line each, and changes neither its standard output nor its exit code: a warning with the reason for `not_sent` and for `stale`, and the age of the copy for `as_of`. A change that was answered with `not_sent` is done. For a run, `ygg` saves the item's new state as for any update that succeeded, and it MUST NOT put the request into `tracker-pending.json`: a request that is sent again asks for a move that was already made and is answered `moved`. The change is kept in the database on this machine, with the adapter's mark (R14), and the next change of any `ygg` command sends it. A change that the adapter refuses (R16) was not made, so its request is kept and sent again as today.
  - Scenario: a run moves its item with the network off after the pull. The run goes on, its standard error holds `not sent`, the run's folder holds no `tracker-pending.json`, and the next moment of the run sends both changes.

### The two ways to run bd

- **R8** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: the adapter runs `bd` in the way that the setting `run` names, and takes these settings and no other:

    | Setting | Value | Default | Allowed |
    | --- | --- | --- | --- |
    | `run` | `host` or `container` | `host` | always |
    | `image` | the image that holds `bd` | none | with `container`, where it is required |
    | `name` | the word that a container's name starts with: lowercase letters, digits, `.`, `_` and `-`, a letter or digit first | `bifrost-beads` | with `container` |
    | `actor` | the name that `bd` records with a change, on one line | `agent` | with `container` |
    | `sync` | `yes` or `no` | `yes` with `container`, `no` with `host` | always |
    | `pull_after` | how old the copy may be before a read pulls: a Go duration of zero or more, such as `5m`; `0s` pulls before each read | `5m` | when the entry syncs |
    | `socket` | the absolute path of the SSH agent's socket | none | when the entry syncs; required with `container` |
    | `fingerprint` | the fingerprint of the one key that the agent may hold, `SHA256:` first, as `ssh-keygen -lf <key>.pub` prints it | none | when the entry syncs with `container`, where it is required |

- **R9** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: the adapter MUST refuse, with the error `invalid` and before it runs any program, a setting that it does not know, a value that the table does not allow, a required setting that is missing, and a setting that contradicts another: `image`, `name` or `actor` with `host`, and `pull_after`, `socket` or `fingerprint` in an entry that does not sync. The message names the setting and says what it takes. `describe` checks the settings too, when the request holds some, so `ygg` refuses a bad entry before it asks for anything else.
  - Will read: with `container`, the scope folder and the socket MUST be absolute paths without `:` or a line break, and the image MUST NOT start with `-`.
- **R10** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: for a request with no settings nothing changes. The adapter runs `bd` from `PATH` in the scope folder with today's environment and today's 30 seconds for each command, never syncs, starts no container, asks no agent, writes no file of its own, and answers with none of the fields of R3. Every test that the adapter has today passes unchanged.

### The one function

- **R11** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: one function starts every `bd` container, for the protocol and for the second face (R19). It takes the shape, plain or sync, and nothing outside it adds an argument of the container engine. Every container is new and has: `run --rm`, `--name <word>-bd-<random>`, `--cpus 1`, `--memory 1g`, `--userns=keep-id`, `--cap-drop=ALL`, `--security-opt=no-new-privileges`, `--pull=never`, the scope folder mounted at `/data` (`:z`) as its working folder, `--entrypoint bd`, and the variables `HOME=/tmp`, `BEADS_DIR=/data/.beads`, `BEADS_ACTOR`, `BD_DISABLE_METRICS=1` and `BD_NON_INTERACTIVE=1`. The plain shape adds `--network none`. The sync shape adds the socket mounted at `/agent.sock` and `SSH_AUTH_SOCK=/agent.sock`, and leaves the network on. Nothing else differs. Only `dolt pull`, `dolt push` and the first clone (R19) take the sync shape.
  - Will read: the function runs `podman` as an argument list, with no shell. The environment of `podman` holds `PATH`, `HOME`, `TMPDIR`, the locale variables, and `CONTAINER_HOST` as R6 hands it over; never `YGG_TRACKER_TOKEN` and never `SSH_AUTH_SOCK`.
  - Scenario: for each of `get`, `list`, `add`, `update` and `delete`, a test reads the arguments of every container that the operation started. Each container without `dolt pull` or `dolt push` has `--network none` and no socket.
- **R12** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: the adapter never reads, copies or mounts a key file, and no setting names one: it compares fingerprints. It reaches the agent only to ask which keys it holds (`ssh-add -l`), and gives the socket only to a container of the sync shape. With `host`, `socket` is optional; the adapter gives it to `bd` as `SSH_AUTH_SOCK`, for a pull and a push alone. Text that a sync of `bd` printed reaches an answer or a log as one line of at most 500 bytes, in which each absolute path is replaced by `[path]`, because an SSH client may name a key file in its error.

### Syncing

- **R13** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: an entry that syncs does so with `bd dolt pull` and `bd dolt push`. A change pulls first, then does its work, then pushes when the mark of R14 is there. A read pulls first only as R15 says, and never pushes. `describe` never syncs, and a request that is refused for its own content (an empty title, a comment without an id) is refused before a sync. A pull or a push has succeeded only when `bd` exits 0 and prints its own line `Pull complete.` or `Push complete.`, since `bd` also exits 0 when it has no remote.
- **R14** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: an entry that syncs keeps four files in the scope folder, beside `.beads`: `lock`, `not-sent`, `last-pull` and `last-sync`. Three of them have the names and the meaning that `scripts/beads.sh` gives them today, so a person's script and the factory work on one database at the same time. A change holds the lock (`flock`) alone from its pull to its push. The adapter makes the mark `not-sent` before the first command that writes, and removes it only after a push that succeeded, while it still holds the lock. It writes the time to `last-pull` after a pull that succeeded and to `last-sync` after a push that succeeded.
- **R15** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: a read wants a pull when the last pull is older than `pull_after`. A copy that has no record of a pull, a record that cannot be read, and a last pull that lies in the future (a clock that went back) all count as too old. A last pull that is exactly `pull_after` old does not.
  - Will read: a read never needs the agent or the network unless it wants a pull. A pull that it wants and cannot have, for any reason, never fails it: the agent is not running, holds no key or another key, the lock is taken, the network is off, or the copies disagree. The read then answers from the local copy and says in `stale` why, and when the copy was last pulled or that it never was. When the last pull is recent enough, the answer holds `as_of`. After a pull, it holds neither.
  - Scenario: the agent is stopped and the last pull is two minutes old. `list` answers from the local copy with `as_of`, and does not ask the agent.
  - Scenario: the agent is stopped and the last pull is ten minutes old. `list` starts no container of the sync shape, answers every item from the local copy, and `stale` says that the agent is not running.
  - Scenario: the scope folder has no `last-pull`. `get` tries a pull. The same holds for a `last-pull` one hour in the future.
- **R16** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: a change whose pull fails is refused with the error `unreachable`, and no command that writes has run. The message gives the reason. When `bd` cannot merge the two copies, it has undone the pull; the message then says that the two copies disagree and that a person must decide. The adapter never chooses a side and offers no command that discards one.
- **R17** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: when a change was made and its push fails, the adapter answers as for a change that succeeded, with `not_sent` and the reason. The mark stays, so the next change sends it, also when that change itself is refused after its pull. An operation that failed after a part of it was written pushes too, and answers its own error.

### Refusals and limits

- **R18** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: with `container`, the adapter checks in this order, and starts no container before the checks of its operation have passed: the scope folder holds `.beads`; the engine answers and the image is there (`podman image exists`: 0 is yes, 1 is no, anything else is an engine that does not answer); and, before a sync, the agent. The agent MUST run, and hold exactly one key, the one that `fingerprint` names. A check that fails refuses a change with `unreachable`, and its message says what is missing: `the image <image> is missing`, `the container engine does not answer`, `the SSH agent is not running`, `the SSH agent holds no key`, or `the SSH agent holds another key than the one the settings name`. A missing `podman` or `ssh-add` is named as such. A read is refused for the folder, the engine and the image alone (R15). The adapter never builds or pulls an image, never starts an agent and never loads a key.
  - Will read: an entry that syncs, or that runs containers, ends each operation within 50 seconds, so that it answers before `ygg` stops it at 60. Within that, the lock gets at most 20, a pull at most 20, any other command of `bd` at most 30, and the push what is left. A container whose command runs past its time is removed by its name before the adapter answers. A push that has no time left is a push that failed (R17). A command that writes and is cut off is answered `unreachable`, with a message that the change may have been made; the mark stays.

### The second face, the documents and the script

- **R19** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: with no argument, `bifrost-beads` speaks the protocol, as today. With a command it serves a person's script. It takes the settings of R8 as repeated `--set name=value`, through the same check, and the engine from `CONTAINER_HOST`:

    | Command | Does |
    | --- | --- |
    | `bifrost-beads bd --scope DIR [--set NAME=VALUE]... [--changes] [--wait SECONDS] -- ARGUMENT...` | Runs one `bd` command and never syncs. In a container it is the plain shape. With `--changes` it takes the lock, shared, and makes the mark `not-sent` first; when the lock is not free in time it goes on |
    | `bifrost-beads sync --scope DIR [--set NAME=VALUE]... [--wait SECONDS]` | Checks as R18 does, then pulls and pushes under the lock. On a failure it prints one line that starts with `not synced:` and exits 1 |
    | `bifrost-beads bootstrap --scope DIR [--set NAME=VALUE]...` | Runs `bd bootstrap --yes` once in the sync shape: the first clone of a tracker into a folder that already holds `.beads/config.yaml` |

  - Will read: `bd` passes the output and the exit code of `bd` through, and passes its own standard input to `bd` only when an argument is `-` or ends in `=-`. The commands have no time limit of their own but `--wait` (60 seconds by default). Every refusal of the program itself, a bad command line included, is one line on standard error that starts with `bifrost-beads:` and the exit code 125, the code of `podman` for a container that it did not start; so a script can tell it from a code of `bd`. The program does not decide which `bd` commands change the tracker: the script says so with `--changes`. `bd` refuses `dolt pull` and `dolt push` and names `sync`.
- **R20** (modified), in the yggdrasil umbrella: the tracker adapters design §5.4 and §5.6, and a new page `docs/3-using/how-to/use-beads-as-a-tracker.md`
  - Will read: design §5.4 shows `settings` in an entry. In §5.6, beads needs from the operator either `bd` and its database, or an image that holds `bd` and the database folder, and a note says when the adapter syncs. The how-to page sets up a tracker in either way: the entry with its settings; what the image must hold (`bd`, `git`, an SSH client and the pinned host key of the remote); the agent with one key; and what each refusal and each warning means. It says that any process that reaches the socket can push, that two entries may name one scope folder, that `ygg` refuses the container setup with `sandbox.mounts`, and that in a scope folder inside a git repository the four files of R14 belong in its `.gitignore`.
  - Reads now: §5.6 says that beads needs `bd` installed and its database set up. No page tells an operator how to set beads up.
- **R21** (modified), in the company umbrella: `scripts/beads.sh` and `docs/2-engineering/task-tracker.md`
  - Will read: the script starts every `bd` container through `bifrost-beads` (`bd`, `sync`, `bootstrap`), inside `ygg-engine.sh run`, and holds no `podman run` of `bd`. It finds the program as the other scripts find `ygg`: the variable `BIFROST_BEADS_CMD`, else `bifrost-beads` on `PATH`. When there is none it refuses with exit code 2, before anything starts, and prints the command that builds it from the umbrella's checkout of Bifrost. It keeps the image's build, the key, the agent, the dashboard, the list of the `bd` commands that only read, and its settings. What an operator types, the exit codes and the lines `NOT SYNCED:` stay as they are. The script still asks for the agent before every command, a read included: that is its own rule and stricter than R15.
  - Reads now: the script holds the function that starts a `bd` container, the lock, the marks and the sync.

## Leaves

- engine/gungnir: R1 to R4
- engine/odin: R5 to R7
- integrations/bifrost: R8 to R19
- the yggdrasil umbrella: R20
- the company umbrella: R21

## Notes

No requirement is removed. Nothing here keeps a container running, uses a `bd` server, or changes `bifrost-backlog` or `bifrost-github`.

**To confirm by the founder, R7.** The proposal's decision on a failed push says that `ygg` keeps the change with its unsent updates. The unsent updates of `ygg` are requests that the tracker did not take, one for each run, sent again as they were. A change that stands on this machine does not fit that: sent again, its move is answered `moved`, and a change made by hand with `ygg backlog` has no run to be kept in. R7 keeps what the decision is for, that the change stands, that the operator is told and that a later operation sends it, and leaves the keeping to the database and its mark.
