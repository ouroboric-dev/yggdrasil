---
title: Use beads as a tracker
status: draft
date: 2026-12-26
style: procedure
related: [../../1-product/design/2026-12-22-tracker-adapters-design.md,
  ../../2-engineering/changes/2026-12-24-beads-adapter-container/delta.md]
---

# Use beads as a tracker

`ygg backlog` and `ygg run --item` can work on a [beads](https://github.com/steveyegge/beads) database through
`bifrost-beads`. The adapter runs `bd` in one of two ways, which you choose in your `factory.yaml`: on the host, where
`bd` is already installed, or in a container, where it is not. Either way, you can let the adapter keep the remote
current with a pull before each read of an old copy and a push after each change; a plain read answers from the local
copy, with no network at all.

## 1. Choose a way

| | The host way | The container way |
| --- | --- | --- |
| **`bd` lives** | on `PATH` | inside an image you name |
| **Needs installed on the host** | `bd` | a container engine (`CONTAINER_HOST`) |
| **A sync reaches the remote with** | your own SSH agent | an SSH agent's socket you name, through the container |
| **`run` setting** | `host` (the default) | `container` |

Pick the host way when `bd` is already on the machine that runs `ygg`. Pick the container way when it is not, or when
you want every `bd` command walled off from the host: no network of its own, no git or ssh configuration but the
image's, and a socket that only a pull and a push ever see.

## 2. Add the tracker to your project

In the project's `umbrella.yaml`, committed, say that it uses beads and map its statuses to stages. A new bd issue is
`open`, so give `ready` a status of its own that a person promotes an issue to; `open` cannot mean both triage and
ready, or everything an agent adds would count as ready:

```yaml
tracker:
  type: beads
  stages: {triage: [open], ready: [ready], active: [in_progress], review: [review], done: [closed], dropped: [dropped]}
```

`ready`, `review` and `dropped` above are custom bd statuses, named here only as examples; bd ships with one closed
status, `closed`, and knows no name for `dropped` on its own.

## 3. Set up the host way

1. Install `bd` and set up its database once, outside the adapter: the adapter never runs `bd init` and never upgrades
   or migrates it. Back up the database before an upgrade; one of bd's upgrades cannot be undone.
2. Add an entry to your `factory.yaml`, private, naming the folder that holds the database as `scope`:

   ```yaml
   trackers:
     - project: github.com/acme/shop
       kind: command
       command: bifrost-beads
       scope: /srv/tracker
       settings:
         run: host
         sync: yes
         remote: git+ssh://git@github.com/acme/tracker.git
   ```

   With no `settings` at all, the adapter runs `bd` from `PATH` in the scope folder and never syncs: today's behavior.
   `sync: yes` here makes a read pull when its copy is older than `pull_after` (5 minutes by default) and a change pull
   first and push after. `remote` is the address of the one remote a sync may reach, written as `bd dolt remote list`
   prints it (`git+ssh://` for SSH); the adapter checks it before every sync and never syncs to another. Put it in
   `factory.yaml`, never in a file the project commits: a committed file must never choose where a sync pushes.
3. Point `socket` at your SSH agent's socket, for example `$SSH_AUTH_SOCK`, if the host's own agent is not the one `bd`
   would otherwise use. The adapter passes it to `bd` as `SSH_AUTH_SOCK` for a pull and a push alone, and does not
   check the agent itself; on the host, that check is yours.
4. Turn bd's own anonymous usage metrics off once, since the adapter does not: `bd metrics off` in the database.

## 4. Set up the container way

1. Build, or have, an image that holds `bd`, `git`, an SSH client, and the pinned host key of the remote you sync to,
   so a connection is refused the first time it would meet an unknown key, not accepted and remembered. The company's
   own image for this is built from a `Containerfile` that starts from the task-tracker dashboard's image and adds
   exactly those three things, plus an `ssh_config` that accepts only that pinned key, asks nothing interactively, and
   reuses one connection for all the git calls of a single container.
2. Make sure a container engine answers at the address `CONTAINER_HOST` names (`podman`, through `ygg-engine.sh` for
   the company's own runs). The adapter checks that the engine answers and has the image before it starts a
   container, and never builds or pulls one itself.
3. Add an entry to `factory.yaml`:

   ```yaml
   trackers:
     - project: github.com/acme/shop
       kind: command
       command: bifrost-beads
       scope: /srv/tracker
       settings:
         run: container
         image: localhost/acme-beads:bd1.4.2
         remote: git+ssh://git@github.com/acme/tracker.git
         socket: /srv/agent/agent.sock
         fingerprint: SHA256:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
   ```

   `image` is required and has no default. `socket` is the absolute path of the SSH agent's socket that a sync
   container may reach, outside the scope folder and with no link to it either; `fingerprint` is the one key that
   agent may hold, `SHA256:` first, read with `ssh-add -l`. Both are required, since the container way always syncs
   unless you set `sync: no`. `name` sets what a container's name starts with (default `bifrost-beads`) and `actor`
   is the name `bd` records with a change (default `agent`); neither needs changing to try this out.
4. Each container the adapter starts for this entry is new, is removed when its command ends, has at most 1 CPU and
   1 GB, runs with no extra capability, as the operator's own user, and with none of the engine's proxy variables. Only
   the two containers of a pull and a push get a network and the agent's socket; every other `bd` command runs with
   neither. Every container, of either kind, runs no hook — neither git's nor bd's — sees no git repository or
   configuration but the image's own, reaches a remote over `ssh` alone, and sends no usage event: one list of
   settings, the same whether or not it has a network. The adapter passes the container's engine only `PATH`, `HOME`,
   `TMPDIR`, the locale variables and `CONTAINER_HOST` of its own environment, and no other variable.
5. There is no database yet? Run `bifrost-beads bootstrap --scope /srv/tracker --set run=container --set image=... [the
   rest of the settings above]` once. It makes the first copy in a folder of its own inside the scope folder, and only
   moves it into place once `bd` made it whole; a bootstrap that fails or is killed leaves nothing that looks like a
   database, so it is safe to run again.

## 5. Check it

Run `ygg backlog list` (or `ygg backlog get <key>`) against the project. A read with the container way starts a
container with no network, unless its local copy is older than `pull_after` or holds a change that was not sent, in
which case it pulls first. `ygg backlog add --title "..."` makes a new item, which a sync then pushes.

If a sync fails partway, nothing is lost: the change stays in the local database, marked, until it is sent. Send it by
hand with:

```zsh
bifrost-beads sync --scope /srv/tracker --set run=container --set image=... [the rest of the entry's settings]
```

The answer's `not_sent` field, when it is there, says why the last push did not reach the remote, that the change is
safe on this machine, and that the next operation — this command included — tries again.

## 6. What a message means

| Refusal or warning | Means | What to do |
| --- | --- | --- |
| `unreachable`, "the image `<image>` is missing" | The engine does not have the image | Build or pull it outside the adapter, then retry |
| `unreachable`, "the container engine does not answer" | `CONTAINER_HOST` is wrong, or the engine is not running | Start the engine, or check `CONTAINER_HOST` |
| `unreachable`, "the SSH agent is not running" | `ssh-add -l` cannot reach an agent at `socket` | Start an agent and point `socket` at its real path |
| `unreachable`, "the SSH agent holds no key" | The agent is up but empty | `ssh-add` the key |
| `unreachable`, "the SSH agent holds another key than the one the settings name" | The agent holds a key, but not `fingerprint` | Load the right key, or update `fingerprint` |
| `unreachable`, a person must decide | `bd` could not merge the local and remote copies | Open the database by hand and resolve it; the adapter never chooses a side |
| `invalid`, an unknown or disallowed setting | The entry's `settings` has a typo, a value `run: container` does not allow, or is missing one it requires | Fix the entry; nothing ran |
| a message naming a file or folder under `.beads` | The adapter found something there that `bd` does not write on its own (an extra file in the git cache, a link, an unknown key in the database's own Dolt config) | Look at what is named; remove or change it by hand, then retry. `bd` makes its own cache again |
| `not_sent: "..."` on an answer that otherwise succeeded | A change was made locally but the push failed | Nothing is lost; retry any operation on this tracker, or run `bifrost-beads sync` to send it now |
| `stale`, with the age of the copy | A read answered from the local copy because it could not sync (no agent, no network, or sync is off) | Expected when `sync: no`; otherwise check the agent and the engine |

## Limits

- Anything that can reach the agent's socket can push to the remote with that key: scope the socket, and the agent
  behind it, to what this tracker should be able to do.
- `ygg` refuses the container way outright with `sandbox.mounts`: a sandboxed run's container cannot also start a `bd`
  container of its own, so a tracker entry with `run: container` is only for the operator's own machine, never for a
  realm running inside the sandbox.
- A host that enforces SELinux will not let a container reach a socket mounted from the host in the way the adapter
  mounts it, so a sync fails there; this is a limit of the host's policy, not of the adapter.
- The state folder that tracks the lock, the marks and the last pull and sync for a scope folder is always under the
  operator's own home folder (`~/.local/state/bifrost/beads/<id>`), whatever `XDG_STATE_HOME` says.
- The scope folder must lie outside every git repository and outside the state folder itself; `ygg` checks this after
  resolving every link on the way to it.

Once this task tracker adapters design and this delta pass their first try against the company's own throwaway
tracker, the result is recorded on Bifrost's architecture page beside the `bd` version tried.
