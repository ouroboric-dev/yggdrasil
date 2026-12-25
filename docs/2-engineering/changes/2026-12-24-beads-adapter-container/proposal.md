---
title: "The beads adapter runs bd in a container and syncs proposal"
status: accepted
date: 2026-12-24
related: ["../../../1-product/design/2026-12-22-tracker-adapters-design.md", "../../backlog.md"]
---

## Why

The tracker adapters design (2026-12-22) gives the factory three adapters, and `bifrost-beads` is merged. It supports one setup: a `bd` program on the operator's machine. It looks for `bd` on `PATH`, runs it in the folder that the entry's `scope` names, and never syncs, so the tracker's remote is only as current as the last sync that someone ran by hand.

Ouroboric now uses beads as its task tracker, with `bd` in a container: nothing of beads is installed on the host, a `bd` container has no network, and only a sync reaches the remote, with a key that the container never holds. The adapter cannot reach that setup. An operator who installs `bd` on the host has the second gap: the factory changes an item and the remote does not learn of it.

This proposal makes the adapter support both setups, and makes it keep the remote current in both.

## What changes

- Bifrost: `bifrost-beads` runs `bd` in one of two ways, which the operator's entry chooses. `host` is today's way and the default: `bd` on `PATH`. `container` is new: the adapter starts a container of an image that the operator names, with the database folder mounted and nothing else of the host.
- Bifrost: one function starts every `bd` container, in one of two shapes. The plain shape has no network. The sync shape has a network and the socket of an SSH agent. Nothing else differs between them. Each container is new, is removed when its command ends, has at most 1 CPU and 1 GB, and carries a name that starts with a fixed word, `bifrost-beads` unless the entry names another.
- Bifrost: the adapter syncs, with `bd`'s own commands. It pulls before an operation that changes the tracker and pushes after it. A read answers from the local copy, and syncs first only when that copy is older than a few minutes or holds a change that was not sent. In the container setup a sync runs in a container of the sync shape, and no other command does. In the host setup `bd` syncs as the operator's own git would.
- Bifrost: the adapter refuses, changing nothing, when the image is missing or the engine does not answer. It refuses a change also when the agent is not running, holds no key or holds another key than the one the settings name. A read needs the agent only for a sync, and answers from the local copy, with a warning, when it cannot have one. The message says what is missing. The adapter never builds an image, never starts an agent, and never reads, copies or mounts a key file.
- Bifrost: `bifrost-beads` gains a second face for a person's scripts: it runs one `bd` command, or one sync, through that same function. A script that wraps `bd` for people calls it and starts no `bd` container of its own.
- Gungnir and Odin: an entry of `trackers` in `factory.yaml` gains settings for its adapter, and `ygg` hands them to the adapter with each request, in a version 2 of the tracker protocol that it uses for such an entry alone. The settings of beads are the way to run `bd`, the image, the word that container names start with, the agent's socket and the fingerprint of its key, whether to sync, the one remote that a sync may reach, the age at which a read pulls, and the name that `bd` records with a change.
- Odin: the adapter's environment gains what it needs to reach the engine, and only for an entry whose settings ask for a container.
- Documents: the tracker adapters design (§5.6, the beads column and its notes), Bifrost's architecture page, and a how-to page for an operator who sets up beads as a tracker, in either setup.
- The company umbrella: `scripts/beads.sh` starts its `bd` containers through the adapter's program. It keeps what is the operator's: the image's build, the key, the agent and the dashboard.

## What does not change

- The other two adapters, the tracker protocol's operations, and `ygg backlog` and `ygg run --item` as an operator types them.
- An operator whose entry has no settings: `bd` on `PATH`, as today, with no sync.
- The `bd` versions the adapter names as tested. A `bd` server is still untried and is not part of this change.
- The scope of a tracker is the operator's choice. Several projects may name the same database folder, which is how a company has one tracker for all its repositories.
- No container is kept running. Whether to keep one for the commands with no network is a later step, taken only if the measured start of a container makes the factory slow.
- The items of `backlog.md` stay where they are. Moving them to another tracker is its own piece of work.
- The company's scripts that read `backlog.md` and `B-nnn` ids. They are retired in a later change, once `ygg backlog` reaches the company's tracker.

## Leaves

The leaves the change expects to touch:

- integrations/bifrost
- engine/gungnir
- engine/odin
- the yggdrasil umbrella (documents)
- the company umbrella (`scripts/beads.sh`, its test and its page)

## Success criteria

- With an entry that asks for a container, `ygg backlog list` answers from a tracker whose `bd` exists only in an image, and no beads program is on the host.
- `ygg backlog add` is followed by a push, and a second machine that pulls sees the item.
- Of the containers one operation starts, only those that sync have a network and the agent's socket. A test pins this for every operation of the protocol.
- With the agent stopped, every change of an entry that syncs is refused before a container starts, and the message names the agent. A read still answers from the local copy; when it wanted a pull, it carries a warning that names the agent.
- `scripts/beads.sh` and the adapter start a `bd` container through the same function: the script holds no `podman run` of `bd`.
- With an entry that has no settings, the adapter's conformance suite passes as it does today.
- No output, log or error of the adapter holds the contents of a key or the path of a key file.

## Risks

- Any process that reaches the agent's socket can push to the tracker's repository. The socket goes only to sync containers, never to a factory sandbox. The damage of a misuse is bounded: the key reaches one repository, and git history undoes a push.
- During a sync, third-party code runs with a network and can sign. It runs in a new container that holds nothing of earlier commands, which is why no container is kept running in this change.
- A pull costs about five seconds (see Measured), so the adapter does not pull before every read. A read may then show a copy that is a few minutes old. The answer says how old the copy is when it was not pulled.
- Two machines that change the same item before either syncs: `bd` keeps the later change, and undoes a pull that it cannot merge. The adapter then refuses and says that a person decides. It never discards a side.
- The company's script comes to need the adapter's program built, as its other scripts need `ygg` built.
- The adapter gains reach to the container engine. Its environment stays explicit: the engine's address for a container, and no other variable more than today. The socket's path is a setting. The adapter keeps its mark of an unsent change in the operator's home folder, out of reach of the containers.
- beads moves fast and one of its upgrades cannot be undone. An image pins `bd`, and the adapter still names the versions it was tested with.

## Decisions

- **Decided 2026-12-24:** the adapter supports `bd` on the host and `bd` in a container.
  The founder's choice: an operator may use either.
- **Decided 2026-12-24:** the adapter starts the container itself, and stays narrow.
  The founder's choice: the logic belongs to the adapter, so that `ygg` with its adapters is enough. Narrow means it runs `bd` and syncs; the image, the key and the agent stay the operator's.
- **Decided 2026-12-24:** the script and the adapter start a `bd` container through the same code.
  The founder's choice: one function, so the two cannot drift.
- **Decided 2026-12-24:** a container's name starts with a fixed word that the operator may change.
  The founder's choice: the containers can be found, and a later step may keep one without a change of config.
- **Decided 2026-12-24:** a network and the agent's socket go only to a new container that syncs.
  The founder's choice among three ways: it is the only one in which nothing but the sync has them, and it adds one switch to one function.
- **Decided 2026-12-24:** no container is kept running in this change.
  The founder's choice: build the simple form, measure, and keep one only if the factory needs the speed.
- **Decided 2026-12-24:** the scope of a tracker is the operator's. For Ouroboric it is one tracker for the company.
  The founder's choice.
- **Decided 2026-12-25:** an adapter's settings reach it from the operator's file. An entry of `trackers` in `factory.yaml` gains a `settings` map of text values, which `ygg` passes in each request's `target`.
  Was q1, accepted by the founder. A repository can never name an image, a socket or an engine.
- **Decided 2026-12-25:** the adapter pulls before each change, and before a read only when the last pull is older than five minutes; the limit is a setting. A failed pull refuses a change, and lets a read answer from the local copy with a warning that it may be stale.
  Was q2, accepted by the founder. A copy with no record of a pull, and a last pull in the future, count as too old.
- **Decided 2026-12-25:** when a push fails after a change, the change stands on this machine, the adapter's answer says that it was not sent, `ygg` keeps it with its unsent updates, and a later operation sends it. The host setup does not sync by default; the container setup does.
  Was q3, accepted by the founder. The delta (R7) has one point for the founder to confirm: `ygg` warns, and the local database keeps the change.
- **Decided 2026-12-25:** the adapter learns the engine's address from `sandbox.engine` of the same config, handed over by `ygg`.
  Was q4, accepted by the founder. The operator names the engine once.
- **Decided 2026-12-25:** the company's script finds the adapter's program as it finds `ygg`, and refuses with the build command when it is missing.
  Was q5, accepted by the founder.
- **Decided 2026-12-25:** a sync uses one shared SSH connection for the git calls of its container.
  The founder's choice, after the measurement: without it a push with one change took 15.8 s, and twice that does not fit into the adapter's time. The connection ends with its container.
- **Decided 2026-12-25:** an entry that asks for a container is refused when the config sets `sandbox.mounts`.
  The author's call, which the founder may overrule. The cost: a host whose engine needs a path map, such as WSL, cannot use the container setup yet.

## Open questions

None. The five questions (q1 to q5) were settled on 2026-12-25; see Decisions.

## Measured

On 2026-12-25, on one machine, with `bd` 1.4.2, a tracker of about 30 items, and a new container for each line (1 CPU, 1 GB):

| Operation | Time |
| --- | --- |
| A container that does nothing | 0.9 s |
| `list`, `show` | 1.3 to 1.5 s |
| A pull | 4.9 s |
| A push with nothing new | 5.5 s |
| A query of the remote over SSH, with no `bd` | 2.5 s |

So a new container for each operation is fast enough, and no container needs to be kept running. A pull before every read is not: it would add about five seconds to each. A tracker of a few hundred items is measured below.

### A tracker of 320 items

On 2026-12-25, with `bd` 1.4.2 and a new container for each line (1 CPU, 1 GB): a throwaway tracker of 320 items of about 1 KB, 106 of them with a comment. The lines with no remote ran on a tracker that was made by hand with `bd init`. The lines over the network ran over SSH against a throwaway private repository, with a tracker of about 325 items. Times in seconds. The runs are few, so the longest is no more than the longest seen.

| Line | Median | Longest | Runs |
| --- | --- | --- | --- |
| A container that does nothing | 0.32 | 0.33 | 5 |
| `list --all --limit 0` | 0.76 | 0.77 | 5 |
| `show` | 0.71 | 0.75 | 5 |
| `comments` (read) | 0.51 | 0.56 | 5 |
| `create` | 0.88 | 0.89 | 5 |
| `update --status` | 0.73 | 0.74 | 5 |
| `update --title --description` | 0.72 | 0.74 | 5 |
| `comments add` | 0.72 | 0.73 | 5 |
| `delete` | 0.78 | 0.80 | 5 |
| A pull with one change, one SSH connection for each call | 4.43 | 6.28 | 5 |
| A pull with nothing new, one SSH connection for each call | 4.11 | 4.78 | 3 |
| A pull, one shared connection | 3.64 | 4.14 | 2 |
| A push with one change, one SSH connection for each call | 15.76 | 15.91 | 5 |
| A push with nothing new, one SSH connection for each call | 4.31 | 4.56 | 3 |
| A push with one change, one shared connection | 8.95 | 9.52 | 3 |
| A query of the remote over SSH, with no `bd` | 1.54 | 1.60 | 5 |
| `podman image exists` | 0.01 | 0.01 | 5 |
| `ssh-add -l` | under 0.01 | under 0.01 | 5 |
| `bd dolt remote list` | 0.43 | 0.43 | 5 |
| The three checks together | 0.56 | 0.59 | 5 |
| `podman rm -f -t 0` of a running container | 0.37 | 0.52 | 5 |

The database folder, `.beads`, was 19.6 MB after the 320 items were made, and 25 MB after about 30 more changes.

A push with one change opens 8 connections and one with nothing new opens 2 (counted with `GIT_TRACE` against a local stand-in for SSH). That is why the shared connection halves a push.

The sum for each operation of the protocol, from the medians above, with the shared connection and the checks (0.56). The pull that was timed with the shared connection had nothing new.

| Operation | Commands besides the checks | Sum |
| --- | --- | --- |
| `describe` | no container | 0 |
| `get`, recent copy | `show` | 0.72 (the image check alone) |
| `list`, recent copy | `list` | 0.77 (the image check alone) |
| `get`, old copy | pull, `show` | 4.91 |
| `list`, old copy | pull, `list` | 4.96 |
| `get`, unsent change | pull, push, `show` | 13.86 |
| `add` | pull, `list`, `create`, `update`, `show`, push | 16.23 |
| `update` of the state | pull, `show`, `update`, push | 14.59 |
| `update` of the state with a comment | pull, `show`, `update`, `comments`, `comments add`, push | 15.82 |
| `delete` | pull, `show`, `delete`, push | 14.64 |

What else was seen:

- `bd dolt remote list` prints one line for each remote: its name, spaces and its address. With none it prints `No remotes configured.` and exits 0.
- A push goes to the address of that list, also when `sync.remote` in `.beads/config.yaml` names another one. With `sync.remote` set and no remote in the list, a push prints `No remote is configured` and exits 0.
- `bd` rewrites some addresses. After `bd bootstrap`, an address that starts with `git+ssh://` is unchanged. One that starts with `ssh://` reads `git+ssh://` in `config.yaml` and in the list (both seen over the network). The form `user@host:path` reads `git+ssh://user@host/path` (seen with a local stand-in). A `file://` address stays in `config.yaml` and reads `git+file://` in the list.
- No folder that `bd init` or `bd bootstrap` made holds a `.git`. `bd` keeps bare `repo.git` folders deep below `.beads`, which R9 does not look for.
- A container that was killed in the middle of a pull left no container and no held lock, only temporary files below `.beads`. The copy held the old items or all the new ones, so a pull that was killed may have applied. The next pull completed. This was tried 9 times with a local remote and once over the network.
- `bd` cannot push to a repository that has no branch.

## Notes

Built outside the factory, by agent sessions with pull requests a person approves, test first. The order of work: the same measurement on a tracker of a few hundred items first; then Gungnir, Odin, Bifrost, the documents, and the company's script last. The dashboard of the company's setup is a container that is already kept running, with no network; running commands inside it is one way to the later step, and is not part of this change.
