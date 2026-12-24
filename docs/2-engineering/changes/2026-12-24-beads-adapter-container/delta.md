---
title: "The beads adapter runs bd in a container and syncs delta"
status: accepted
date: 2026-12-25
related: ["proposal.md", "tasks.md", "../../../1-product/design/2026-12-22-tracker-adapters-design.md"]
---

## Requirements

Words used below. A **change** is the operation `add`, `update` or `delete`. A **read** is `get` or `list`. An entry **syncs** when its setting `sync` is `yes`, by itself or by default. The **scope folder** is the folder that `target.scope` names; it holds `.beads`. **Version 1** and **version 2** are versions of the tracker protocol. A change is **unsent** when it was made in the local copy and no push has succeeded since.

### The settings, in Gungnir and Odin

- **R1** (modified), in Gungnir `schema/factory.schema.json` and `schema.FactoryTracker`
  - Will read: an entry of `trackers` MAY hold `settings`, a map of text values for its adapter. A name MUST match `^[a-z][a-z0-9_]*$`, and a value MUST be text that is not empty. Any other name or value is refused when the config is loaded, with the file in the message; so `sync: true` is refused and `sync: yes` is text. Gungnir does not know what a setting means, with one exception (R2). A setting is never a credential. A `settings` key in a project's `umbrella.yaml` is refused as unknown, as today, so a repository can never name an image, a socket or an engine.
  - Reads now: an entry has no `settings`; the key is refused as unknown.
- **R2** (modified), in Gungnir `TrackerTarget`, `TrackerRequest` and `schema/tracker-protocol.schema.json`
  - Will read: the protocol has a version 2, because a setting must not be ignored and design §5.2 asks for a new version then. Version 2 is version 1 with two additions: the `target` of a request MAY hold `settings`, the map of the entry as the operator wrote it, and an answer MAY hold the fields of R3. A request or an answer of version 1 that holds one of them is refused by the schema, as today. `describe` is asked in version 1 alone, so every adapter can answer it, and its `versions` say what the adapter speaks. An answer carries the version of its request, or version 1 when the adapter does not speak that version.
  - Will read: an adapter that speaks version 2 MUST refuse a setting that it does not know, and a value that it does not take, with the error `invalid`. One setting has a meaning for `ygg` too: `run` with the value `container` says that the adapter starts containers. Gungnir names both words (`TrackerSettingRun`, `TrackerRunContainer`), so that Odin and an adapter cannot write them differently.
  - Reads now: version 1 is the only version, and `target` holds `scope` and `url`, and nothing else.
- **R3** (added), in Gungnir `TrackerAnswer` and `schema/tracker-protocol.schema.json`
  - Will read: an answer of version 2 MAY hold up to three texts of one line about the adapter's copy of the tracker. `not_sent`, in every answer, one with an error too: the copy holds a change that is unsent, and why. `stale`, in the answer to a read with no error: the adapter wanted to bring its copy up to date and could not, and why. `as_of`, in the answer to a read with no error: the time of the last pull, in RFC 3339 and UTC, when the adapter answered from its copy without a pull. An adapter with no copy of its own leaves all three out.
- **R4** (modified), in Gungnir `trackertest`
  - Will read: the suite sends version 2, with the settings, on every request but `describe` when the target it was given (`Seeded.Target`, `FaultPlan.Target`) holds settings, and version 1 otherwise. It then also requires that `describe` lists version 2. It gains four cases. `version-refused`: an adapter whose `describe` does not list version 2 answers `invalid` to an update of version 2, and changes nothing; an adapter that lists it gets the same case with a version that it does not list. `settings-refused`: a request with a setting that the adapter does not take gets `invalid`, and an update sent with it changes nothing; the setup names such settings through an optional interface, `SettingsSetup`. `not-sent`: under the new fault `FaultNotSent`, an update answers no error, holds `not_sent`, and the item is changed; a get after it holds `not_sent` too. `stale-read`: under the new fault `FaultStale`, a get answers the item and holds `stale`. The last three are `Skipped` when the setup cannot provoke them, so the setups of the other two adapters stay as they are. Those two adapters refuse a version that they do not know today, so they pass the first.
  - Reads now: the suite has 21 cases, none of these, and sends version 1 alone.
- **R5** (modified), in Odin `docs/architecture.md`, the part on `ygg backlog`
  - Will read: for an entry with settings, `ygg` sends every request but `describe` in version 2, with the entry's `settings` in its `target`. Before the first such request of a command it has the adapter's `describe`, and when `versions` does not hold 2 it refuses with exit code 2: `trackers: project "<name>": the adapter <command> does not speak version 2 of the tracker protocol, which settings need`. No other request is sent. This holds on every path, also for a kept update of a run, which is sent today without a `describe`; there the refusal is a warning, and the update stays kept. An entry without settings, or with an empty map, sends version 1 as today, byte for byte.
  - Will read: `ygg` reads no setting but `run` (R6). It never prints the settings and never writes them into a run's folder: `tracker-pending.json` holds no target, as today.
  - Reads now: every request has version 1, and the target holds the entry's `scope` and `url`.
- **R6** (modified), in Odin `docs/architecture.md`, the part on `ygg backlog`
  - Will read: when the entry's settings hold `run: container`, and only then, the adapter's environment gains one variable, `CONTAINER_HOST`, with the value of `sandbox.engine` of the same config. A `CONTAINER_HOST` in the environment of `ygg` is never passed on. Such an entry is refused, before the adapter runs, when the config has no `sandbox.engine` (`trackers: project "<name>" runs in a container, and the config names no sandbox.engine`), and when its `sandbox.mounts` is not empty (`trackers: project "<name>" runs in a container, which does not work with sandbox.mounts yet`), since the adapter mounts paths as the host has them.
  - Reads now: the adapter's environment holds `PATH`, `HOME`, `TMPDIR`, the locale variables and `YGG_TRACKER_TOKEN`.
- **R7** (added), in Odin `docs/architecture.md`, the parts on `ygg backlog` and `ygg run start --item`
  - Will read: `ygg` prints what R3 adds on its standard error, one line each, and changes neither its standard output nor its exit code: a warning with the reason for `not_sent` and for `stale`, and the age of the copy for `as_of`. It prints `not_sent` beside an error too. A change that was answered with no error and with `not_sent` is done: for a run, `ygg` saves the item's new state as for any update that succeeded, and it MUST NOT put the request into `tracker-pending.json`, since a request that is sent again asks for a move that was already made and is answered `moved`. A change that the adapter refused before it wrote (R16) was not made, so its request is kept and sent again as today.
  - Will read: an unsent change is kept in the database on this machine, with the adapter's mark (R14). It is sent by the next operation of any entry that syncs the same scope folder, a read too (R13), or by a person, with `bifrost-beads sync` (R19) or, for the company's tracker, `scripts/beads.sh sync`. The adapter's text names `bifrost-beads sync`.
  - Scenario: the last update of a run is made, and its push fails. The run ends as it would, its standard error holds the reason, and its folder holds no `tracker-pending.json`. The operator then runs `ygg backlog list` with the network back: the change is sent before the list is answered, and there is no warning. With the network still off, the list is answered and warns again that a change is not sent.

### The two ways to run bd

- **R8** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: the adapter speaks versions 1 and 2. It runs `bd` in the way that the setting `run` names, and takes these settings and no other:

    | Setting | Value | Default | Allowed |
    | --- | --- | --- | --- |
    | `run` | `host` or `container` | `host` | always |
    | `image` | the image that holds `bd` | none | with `container`, where it is required |
    | `name` | the word that a container's name starts with: lowercase letters, digits, `.`, `_` and `-`, a letter or digit first | `bifrost-beads` | with `container` |
    | `actor` | the name that `bd` records with a change, on one line | `agent` | with `container` |
    | `sync` | `yes` or `no` | `yes` with `container`, `no` with `host` | always |
    | `remote` | the address of the one remote that a sync may reach, as `bd` names it | none | when the entry syncs; required with `container` |
    | `pull_after` | how old the copy may be before a read pulls: a Go duration of zero or more, such as `5m`; `0s` pulls before each read | `5m` | when the entry syncs |
    | `socket` | the absolute path of the SSH agent's socket | none | when the entry syncs; required with `container` |
    | `fingerprint` | the fingerprint of the one key that the agent may hold, `SHA256:` first, as `ssh-keygen -lf <key>.pub` prints it | none | when the entry syncs with `container`, where it is required |

- **R9** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: the adapter MUST refuse, with the error `invalid` and before it runs any program, a setting that it does not know, a value that the table does not allow, a required setting that is missing, and a setting that contradicts another: `image`, `name` or `actor` with `host`, and `remote`, `pull_after`, `socket` or `fingerprint` in an entry that does not sync. The message names the setting and says what it takes. A `remote` MUST NOT hold a password (`user:word@`), a line break or another control character, and no message prints one.
  - Will read: places are judged after every link in them is resolved, and refused with `invalid` too:
    - A `socket`, or a scope folder of an entry with settings, whose path is not absolute, or holds `:` or a line break. An image that starts with `-`.
    - A `socket` that lies inside the scope folder, since every container has that folder, one of the plain shape too.
    - A scope folder that is `/`, the operator's home folder or a folder above it, or that holds the state folder of R14.
    - For an entry that syncs, a scope folder inside a git work tree: a folder that holds `.git`, or any folder below one, judged for the folder and for each link followed to it, as for a credential's command. The message: `<scope>: a tracker that syncs may only be in a folder outside every repository`. A committed file could otherwise choose where a sync pushes.
  - Scenario: `scope: /srv/tracker` and `socket: /srv/link/agent.sock`, where `/srv/link` is a link to `/srv/tracker`. The entry is refused and nothing has run.
- **R10** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: for a request of version 1 nothing changes. The adapter runs `bd` from `PATH` in the scope folder with today's environment and today's 30 seconds for each command, never syncs, starts no container, asks no agent, and writes no file of its own. The one difference is that `describe` answers `versions: [1, 2]`, and that the refusal of an unknown version names both.

### The one function

- **R11** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: one function starts every `bd` container, for the protocol and for the second face (R19). It takes the shape, plain or sync, and nothing outside it adds an argument of the container engine. Every container is new and has: `run --rm`, `--name <word>-bd-<random>`, `--cpus 1`, `--memory 1g`, `--userns=keep-id`, `--cap-drop=ALL`, `--security-opt=no-new-privileges`, `--pull=never`, the scope folder mounted at `/data` (`:z`) as its working folder, `--entrypoint bd`, `-i` when the command gets standard input (R19), and the variables `HOME=/tmp`, `BEADS_DIR=/data/.beads`, `BEADS_ACTOR`, `BD_DISABLE_METRICS=1` and `BD_NON_INTERACTIVE=1`. The plain shape adds `--network none`. The sync shape adds the socket mounted at `/agent.sock` and `SSH_AUTH_SOCK=/agent.sock`, and leaves the network on. Nothing else differs. Only `dolt pull`, `dolt push` and the first clone (R19) take the sync shape.
  - Will read: the function runs `podman` as an argument list, with no shell. The environment of `podman` holds `PATH`, `HOME`, `TMPDIR`, the locale variables, and `CONTAINER_HOST` as R6 hands it over; never `YGG_TRACKER_TOKEN` and never `SSH_AUTH_SOCK`.
  - Scenario: for each of `get`, `list`, `add`, `update` and `delete`, a test reads the arguments of every container that the operation started. Each container without `dolt pull` or `dolt push` has `--network none` and no socket.
- **R12** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: the adapter never reads, copies or mounts a key file, and no setting names one: it compares fingerprints, which proves which key the agent holds and not what that key may open. It reaches the agent only to ask which keys it holds (`ssh-add -l`), and gives the socket only to a container of the sync shape. With `host`, `socket` is optional; the adapter gives it to `bd` as `SSH_AUTH_SOCK`, for a pull and a push alone, and makes no check of the agent: the operator's own SSH setup is used there. Text that a sync of `bd` printed reaches an answer or a log as one line of at most 500 bytes, because an SSH client may name a key file in its error. In it, `[path]` stands for each word that holds `/` or starts with `~`, for each quoted text that holds `/`, and for the quoted text after the word `key`.

### Syncing

- **R13** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: an entry that syncs does so with `bd dolt pull` and `bd dolt push`. A change pulls first, then does its work, then pushes when the mark of R14 is there; that push sends an older unsent change too, also when the change itself is refused after its pull. A read that finds the mark pulls and pushes before it answers, however recent the copy is, since a push needs the remote's changes first. A read without the mark pulls only as R15 says. `describe` never syncs, and a request that is refused for its own content (an empty title, a comment without an id) is refused before a sync. A pull or a push has succeeded only when `bd` exits 0 and prints its own line `Pull complete.` or `Push complete.`, since `bd` also exits 0 when it has no remote.
  - Will read: when `remote` is set, the adapter asks the database for its remotes before the first pull or push of an operation (`bd dolt remote list`, in the plain shape), and does not sync unless there is exactly one and its address is exactly the setting. Otherwise the sync fails with `the database's remote is not the one that the setting remote names`, and the message prints neither address.
- **R14** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: an entry that syncs has a state folder for its scope folder, outside every folder that a container can write: `~/.local/state/bifrost/beads/<id>`, with the home folder of `HOME`. `XDG_STATE_HOME` is not read, whether it is set or not: a shell and a service may differ in it, and one database would then have two locks and two marks. A `HOME` that is not set or not absolute is refused. `<id>` is the first 32 hex digits of the SHA-256 of the scope folder's path with its links resolved, so two entries with one scope folder share one state. It holds up to six files: `lock`, the marks `not-sent`, `sending` and `held`, and the times `last-pull` and `last-sync`. It belongs to the operator alone (mode 0700). The adapter never follows a link there: `bifrost`, `beads` and `<id>` MUST be folders and the files regular files, and anything else is a sync that fails and changes nothing. A time is written to a new file that is then renamed.
  - Will read: one owner. The code that syncs is the only one that reads or writes these files, for the protocol and for the second face (R19). `scripts/beads.sh` keeps no mark, lock or time of its own (R21).
  - Will read: a change holds the lock (`flock`) alone from its pull to its push, and a read holds it alone while it syncs. The adapter makes the mark before the first command that writes. It writes the time to `last-pull` after a pull that succeeded and to `last-sync` after a push that succeeded.
  - Will read: a mark is never lost. `not-sent` says that a change may be unsent. A sync renames it to `sending` right before its push, and removes `sending` alone, after a push that succeeded. So a mark that is made while a sync runs stays for the next one, and a sync that fails or is killed leaves `sending`, which counts as the mark. `held` is the mark of something that writes for as long as it is open, such as a dashboard. No sync removes it; when it is released, `not-sent` is made first, so only a sync that begins after the last edit clears it.
  - Will read: while only `held` is there, a read syncs by the age of the copy alone (R15), and that sync pushes too. An answer that did not follow a sync that succeeded then holds `not_sent`, which says that edits may be unsent. Elsewhere in this delta, **the mark** is `not-sent` or `sending`.
  - Scenario: `mark` is called while a sync is in its push. The push succeeds, `sending` is gone, `not-sent` is there, and the next read sends it.
- **R15** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: a read wants a pull when the last pull is older than `pull_after`. A copy that has no record of a pull, a record that cannot be read, and a last pull that lies in the future (a clock that went back) all count as too old. A last pull that is exactly `pull_after` old does not. With `0s` every read wants a pull, whatever the clock says.
  - Will read: a read never needs the agent or the network unless it wants a pull or finds the mark. A sync that it wants and cannot have, for any reason, never fails it: the agent is not running, holds no key or another key, the lock is taken, the network is off, the remote is not the one named, or the copies disagree. The read then answers from the local copy. It says in `stale` why, and when the copy was last pulled or that it never was, when the last pull is too old; it holds `as_of` when the last pull is recent enough. After a pull that succeeded it holds neither. While the mark is there it holds `not_sent`.
  - Will read: once a read holds the lock, it looks at the mark and at `last-pull` again, and syncs only when one of them still asks for it. So a read that waited for another command's change does not sync a second time.
  - Scenario: the agent is stopped, nothing is unsent and the last pull is two minutes old. `list` answers from the local copy with `as_of`, and does not ask the agent.
  - Scenario: the agent is stopped and the last pull is ten minutes old. `list` starts no container of the sync shape, answers every item from the local copy, and `stale` says that the agent is not running.
  - Scenario: the last pull is two minutes old and a change is unsent. With the agent there, `get` pulls, pushes and answers with none of the three texts. With the agent stopped, it answers with `as_of` and `not_sent`.
  - Scenario: the state folder has no `last-pull`. `get` tries a pull. The same holds for a `last-pull` one hour in the future.
- **R16** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: a change whose pull fails, or that cannot take the lock, is refused with the error `unreachable`, and no command that writes has run. The message gives the reason. When `bd` cannot merge the two copies, it has undone the pull; the message then says that the two copies disagree and that a person must decide. The adapter never chooses a side and offers no command that discards one.
- **R17** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: when a change was made and its push fails, the adapter answers as for a change that succeeded, with `not_sent`: the reason, that the change is safe on this machine, that the next operation tries again, and that `bifrost-beads sync` sends it now. The mark stays. An operation that failed after a part of it was written pushes too, and answers its own error, with `not_sent` when that push fails. Nothing is lost by a push that fails: the change is in the local database until it is sent.

### Refusals and limits

- **R18** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: with `container`, the adapter checks in this order, and starts no container before the checks of its operation have passed: the scope folder holds `.beads` (`bootstrap` alone needs one that does not, R19); the engine answers and the image is there (`podman image exists`: 0 is yes, 1 is no, anything else is an engine that does not answer); and, before a sync, the agent. The check of the remote (R13) comes last, since it needs a container of the plain shape. The agent MUST run, and hold exactly one key, the one that `fingerprint` names. A check that fails refuses a change with `unreachable`, and its message says what is missing: `the image <image> is missing`, `the container engine does not answer`, `the SSH agent is not running`, `the SSH agent holds no key`, or `the SSH agent holds another key than the one the settings name`. A missing `podman` or `ssh-add` is named as such. A read is refused for the folder, the engine and the image alone (R15). The adapter never builds or pulls an image, never starts an agent and never loads a key.
  - Will read: an entry that syncs, or that runs containers, answers within 55 seconds, since `ygg` ends an adapter at 60. The time has these shares, and no phase gets more than its share:

    | Phase | Share |
    | --- | --- |
    | The lock | 14 s |
    | The checks: engine, image, agent and remote | 4 s |
    | The pull | 11 s |
    | The commands of `bd` that do the work, together | 12 s; 40 s in an entry that does not sync |
    | The push | 11 s |
    | The removal of late containers | 3 s |

    The numbers rest on the measurement with 30 items (a pull 4.9 s, a push 5.5 s, any other command 1.5 s, and four of those in an `add` or an `update`), each at least twice its measured time, until T001 confirms or changes them.
  - Will read: a change of an entry that syncs does not start its work with less than 23 seconds left for the work and the push, which is what is left when every phase before it used its whole share. Within the work, no command that writes starts with less than 3 seconds of the work's share left. A change that is stopped by either rule before its first write is refused with `unreachable`, and nothing was written; one that is stopped later is answered as R17 says for a part. A command that writes and is cut off is answered `unreachable`, with a message that the change may have been made; the mark stays. A push that is cut off is a push that failed (R17).
  - Will read: a container whose command runs past its share is removed at once, with no wait for it to stop (`podman rm -f -t 0 <name>`). When the removal itself fails or hangs, the adapter still answers in time, and its message names the container.

### The second face, the documents and the script

- **R19** (added), in Bifrost `docs/architecture.md` §bifrost-beads
  - Will read: with no argument, `bifrost-beads` speaks the protocol, as today. With a command it serves a person and their scripts. It takes the settings of R8 as repeated `--set NAME=VALUE`, through the same check, and the engine from `CONTAINER_HOST`; `run=container` without that variable is refused, so `podman` never picks an engine of its own. Every command takes `--scope DIR`:

    | Command | Does |
    | --- | --- |
    | `bd [--changes] [--wait SECONDS] -- ARGUMENT...` | Runs one `bd` command and never syncs. In a container it is the plain shape. With `--changes` it makes the mark `not-sent` and holds the lock, shared, while the command runs. When the lock is not free in time it goes on. It makes the mark again after the command in every case, since a sync may have begun before the command wrote |
    | `sync [--wait SECONDS]` | Checks as R18 does, then pulls and pushes under the lock, each for at most 60 seconds. On a failure or at the limit of the pull or the push it prints one line that starts with `not synced:` and exits 1 |
    | `bootstrap` | Makes the first copy of a tracker in a scope folder that has no `.beads`: runs `bd bootstrap --yes` once in the sync shape, as said below |
    | `status` | Prints the last pull, the last sync and whether a change is unsent, one line each, `held` named as such, and starts no program |
    | `mark [--hold \| --release]` | Makes the mark `not-sent`. With `--hold` it makes `held`, before something else is let to change the database; with `--release` it makes `not-sent` and then removes `held`, and does nothing when there is no `held` |

  - Will read: `bd` passes the output and the exit code of `bd` through, and passes its own standard input to `bd` only when an argument is `-` or ends in `=-`. `--wait` is 60 seconds by default. `sync` ends in time, since it holds the lock alone and every change of the factory waits for it; a container that runs past the limit is removed as in R18. `bd` and `bootstrap` have no time limit. Every refusal of the program itself, a bad command line and a check of R18 that fails included, is one line on standard error that starts with `bifrost-beads:` and the exit code 125, the code of `podman` for a container that it did not start; so a script can tell it from a code of `bd`. The program does not decide which `bd` commands change the tracker: the script says so with `--changes`.
  - Will read: `bootstrap` works in a new folder inside the scope folder, `.bootstrap-<random>`, which the container gets in place of the scope folder. There it writes `.beads/config.yaml` with the setting `remote`, as a quoted text from an encoder and never by joining strings. When `bd` exits 0 and `.beads/metadata.json` is there, it moves `.beads` into the scope folder and writes `last-pull` and `last-sync`. It removes the new folder in every case. So a first copy that fails, or is killed, leaves nothing that looks like a database, and can be tried again.
  - Will read: `sync` and `mark` are refused for an entry that does not sync, and `--changes` does nothing there.
  - Will read: `bd` refuses `dolt pull` and `dolt push` and names `sync`, so that neither runs outside the lock. It finds them behind global flags too: the word `dolt` where every argument before it is a flag or follows one, and `pull` or `push` as the next argument that is not a flag.
- **R20** (modified), in the yggdrasil umbrella: the tracker adapters design §5.2, §5.4 and §5.6, and a new page `docs/3-using/how-to/use-beads-as-a-tracker.md`
  - Will read: design §5.2 says what version 2 adds and that `ygg` sends it only for an entry with settings. §5.4 shows `settings` in an entry. In §5.6, beads needs from the operator either `bd` and its database, or an image that holds `bd` and the database folder, and a note says when the adapter syncs.
  - Will read: the how-to page sets up a tracker in either way: the entry with its settings; what the image must hold (`bd`, `git`, an SSH client and the pinned host key of the remote); the agent with one key; and what each refusal and each warning means, with the full `bifrost-beads sync` line that sends an unsent change. It says why a tracker that syncs lies outside every repository and why `remote` is a setting: a committed file must never choose where a sync pushes. It gives the limits: any process that reaches the socket can push; `ygg` refuses the container setup with `sandbox.mounts`; on a host that enforces SELinux a container cannot use the socket, so a sync fails; and the state folder is always below the home folder, whatever `XDG_STATE_HOME` says.
  - Reads now: the design has one version of the protocol, and §5.6 says that beads needs `bd` installed and its database set up. No page tells an operator how to set beads up.
- **R21** (modified), in the company umbrella: `scripts/beads.sh` and `docs/2-engineering/task-tracker.md`
  - Will read: the script starts every `bd` container through `bifrost-beads` (`bd`, `sync`, `bootstrap`), inside `ygg-engine.sh run`, and holds no `podman run` of `bd`. It finds the program as the other scripts find `ygg`: the variable `BIFROST_BEADS_CMD`, else `bifrost-beads` on `PATH`. When there is none it refuses with exit code 2, before anything starts, and prints the command that builds it from the umbrella's checkout of Bifrost. It keeps the image's build, the key, the agent, the dashboard, the list of the `bd` commands that only read, and its settings; it gives the address of its repository as `remote`.
  - Will read: there is one mark, and the program owns it. The script reads and writes no `lock`, `not-sent` or `last-sync` in the data folder: its `status` prints what `bifrost-beads status` says, `dashboard start --write` calls `mark --hold` before the dashboard starts, and `dashboard stop` calls `mark --release` after it ended. A dashboard that ended in another way, as at a reboot, is released by the next `status`, `sync` or `dashboard` command, which sees that it does not run. `setup` calls `bootstrap` on the data folder itself, so `status` shows the time of the first copy, as today. When it finds a `not-sent` that an earlier version left there, it calls `mark` first and then removes its old files, so an unsent change of before is still sent.
  - Will read: what an operator types, the exit codes and the lines `NOT SYNCED:` stay as they are. The script writes that line for a `sync` that failed, with exit code 1 or 125. It still asks for the agent before every command, a read included: that is its own rule and stricter than R15.
  - Reads now: the script holds the function that starts a `bd` container, the lock, the marks and the sync.

## Leaves

- engine/gungnir: R1 to R4
- engine/odin: R5 to R7
- integrations/bifrost: R8 to R19
- the yggdrasil umbrella: R20
- the company umbrella: R21

## Notes

No requirement is removed. Nothing here keeps a container running, uses a `bd` server, or changes `bifrost-backlog` or `bifrost-github`.

**To confirm by the founder (R7).** The proposal's decision on a failed push says that `ygg` keeps the change with its unsent updates. R7 keeps every other part of it: the change stands, the answer says that it was not sent, and a later operation sends it. The one point to confirm is that `ygg` warns and does not also keep the change itself. Its unsent updates are requests that the tracker did not take, sent again as they were; a change that was made would be asked for twice, and its move answered `moved`. Nothing is lost: the change is in the local database. It is sent by the next operation on that tracker, a read too, or by `bifrost-beads sync`, and until then every answer says so.

**The author's calls.** The proposal did not name these, and the founder may overrule each: the settings `fingerprint` (another key cannot be told without it or a key file), `actor` (the script sets it today) and `remote`; the three texts of R3; version 2 of the protocol, which design §5.2 asks for; the state folder at one fixed place, which does not follow `XDG_STATE_HOME`; the commands `bootstrap`, `status` and `mark`; and the refusal with `sandbox.mounts`, which is in the proposal's decisions.

**Until T009 is in use** the company's script and the adapter have a lock and a mark each. T009 says when an entry of a `factory.yaml` may name the company's database.
