---
title: Use beads as a tracker
status: draft
date: 2026-12-26
style: procedure
related: [../../1-product/design/2026-12-22-tracker-adapters-design.md,
  ../../2-engineering/changes/2026-12-24-beads-adapter-container/delta.md]
---

# Use beads as a tracker

`ygg backlog` and `ygg run --item` can use a [beads](https://github.com/steveyegge/beads) database. The adapter
`bifrost-beads` connects them.

## 1. Choose a way

| | Host way | Container way |
| --- | --- | --- |
| `bd` is | on `PATH` | in an image that you name |
| You need | `bd` | `podman`, an image and an SSH agent with one key |
| Setting `run` | `host` (default) | `container` |
| The adapter syncs | only with `sync: yes` | by default |

## 2. Prepare the project

1. Build the program from the Yggdrasil checkout:

   ```zsh
   go build -C integrations/bifrost -o "$(go env GOPATH)/bin/bifrost-beads" ./trackers/beads/cmd/bifrost-beads
   ```

2. Make sure that `$(go env GOPATH)/bin` is on your `PATH`.
3. Add the tracker to `umbrella.yaml`:

   ```yaml
   tracker:
     type: beads
     stages: {triage: [open], ready: [ready], active: [in_progress], review: [review], done: [closed], dropped: [dropped]}
   ```

4. After you make the database, do section 7. It creates the statuses of this map.

A new issue is `open`. If `open` means ready, each item that an agent adds is ready. Keep the two apart.

## 3. Put the database in its folder

The folder that `scope` names holds the database in `.beads`.

Use a folder that you own. The examples use `/srv/tracker` and `/srv/agent`. On most hosts you cannot write in `/srv`, so
put your own paths there.

WARNING: Put the folder of a tracker that syncs outside every Git repository. Other people change the files of a
repository, and `bd` reads settings from `.beads`. If the folder lies in a repository, choose another data folder. The
message names the folder of the repository.

WARNING: Set `remote` in `factory.yaml` only. A committed file must never choose where a sync pushes.

## 4. Set up the host way

WARNING: Back up the database before you upgrade `bd`. You cannot undo one of the upgrades.

1. Install `bd`.
2. Run `bd metrics off`. Set `DOLT_METRICS_DISABLED=1` for each `bd` command that you run yourself.
3. If the remote already holds a tracker, do section 6.2 after step 4. Do not run `bd init`.
4. Add this entry to `factory.yaml`. Keep `factory.yaml` outside the project.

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

5. If a sync needs an SSH agent, add the setting `socket` with the absolute path of its socket. `ygg` does not pass
   `SSH_AUTH_SOCK` to the adapter.
6. Before the first sync, make the host key of the remote known to `ssh`, for example in `~/.ssh/known_hosts`. Take the
   key from a source that you trust.
7. For a new tracker, do section 6.1.

Without `settings`, the adapter runs `bd` in the folder and never syncs.

## 5. Set up the container way

WARNING: Each process that can reach the agent socket can push with its key. Give the key access to the tracker only.

1. Make an empty folder, and write `known_hosts` in it: the pinned host key of the remote. Take the key from a source
   that you trust. GitHub publishes its keys.
2. Write `ssh.conf` in the folder:

   ```text
   Host *
     StrictHostKeyChecking yes
     BatchMode yes
     GlobalKnownHostsFile /etc/ssh/ssh_known_hosts
     UserKnownHostsFile /dev/null
     ControlMaster auto
     ControlPath /tmp/cm-%C
     ControlPersist 60
   ```

   The last three lines make the Git calls of one container share one SSH connection. In one test, a push took
   15.8 seconds without them and 9 seconds with them.
3. Write `Containerfile` in the folder. The checksum is for `amd64`:

   ```dockerfile
   FROM docker.io/library/debian:trixie-slim
   RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates git openssh-client
   ADD https://github.com/gastownhall/beads/releases/download/v1.4.2/beads_1.4.2_linux_amd64.tar.gz /tmp/bd.tar.gz
   RUN echo "14b7d8edd3c45a1799f45bdfdfcf1a57dd85a83ec05432d9bcc8f4eb434d676b  /tmp/bd.tar.gz" | sha256sum -c \
    && tar -xzf /tmp/bd.tar.gz -C /usr/local/bin bd && rm /tmp/bd.tar.gz
   COPY --chmod=644 known_hosts /etc/ssh/ssh_known_hosts
   COPY --chmod=644 ssh.conf /etc/ssh/ssh_config.d/00-ouroboric.conf
   ```

4. Build the image in the folder: `podman build -t localhost/acme-beads:bd1.4.2 .`. The adapter gives the file
   `00-ouroboric.conf` alone to `ssh`.
5. Make a key for the tracker only. Give it write access to the repository of the tracker.
6. Make a private folder for the socket: `mkdir -m 700 -p /srv/agent`.
7. Start an SSH agent for this key only: `ssh-agent -a /srv/agent/agent.sock`.
8. Load the key: `SSH_AUTH_SOCK=/srv/agent/agent.sock ssh-add PATH_TO_THE_KEY`.
9. Read the fingerprint with `ssh-keygen -lf PATH_TO_THE_PUBLIC_KEY`.
10. In `factory.yaml`, set `sandbox.engine` to the address of the engine, such as
    `unix:///run/user/1000/podman/podman.sock`. The socket of the engine must run:
    `systemctl --user start podman.socket`.
11. Do not set `sandbox.mounts`.
12. Add this entry to `factory.yaml`. Keep `factory.yaml` outside the project.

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

13. If the remote already holds a tracker, do section 6.2. For a new tracker, do section 6.1.

Each command of the container way uses a new container:

- The container has 1 CPU and 1 GB, and the adapter removes it at the end.
- Only a pull, a push and `bootstrap` get a network and the agent socket.
- No container runs a hook, and no container sends a usage event.
- Each container uses the Git settings and SSH settings of the image only.

`name` sets the start of each container name (default `bifrost-beads`). `actor` sets the name that `bd` records
(default `agent`).

## 6. Make the database

The repository of the tracker must have one commit before the first sync, for example a `README.md` file.

For the host way, if your entry in `factory.yaml` sets `socket`, add `--set socket=PATH` to each `bifrost-beads` line.

For the container way, set the engine first:

```zsh
export CONTAINER_HOST="unix://$XDG_RUNTIME_DIR/podman/podman.sock"
```

### 6.1 A new tracker

Do these steps if the remote holds no tracker and the folder has no `.beads`.

Host way:

```zsh
mkdir -p /srv/tracker && cd /srv/tracker
export GIT_DIR=/dev/null BEADS_DIR=/srv/tracker/.beads DOLT_METRICS_DISABLED=1
bd init --prefix shop --skip-agents --skip-hooks
bd dolt remote add origin git+ssh://git@github.com/acme/tracker.git
unset GIT_DIR BEADS_DIR
```

`GIT_DIR=/dev/null` stops `bd init` from making a Git repository in the folder. A sync refuses one.

Container way:

```zsh
mkdir -p /srv/tracker/.beads
bifrost-beads bd --scope /srv/tracker --set run=container --set image=localhost/acme-beads:bd1.4.2 --set sync=no -- init --prefix shop --skip-agents --skip-hooks
bifrost-beads bd --scope /srv/tracker --set run=container --set image=localhost/acme-beads:bd1.4.2 --set sync=no -- dolt remote add origin git+ssh://git@github.com/acme/tracker.git
```

Send a new database to the remote one time with `sync --first`. A plain `sync` never decides that a remote holds no
tracker.

Host way:

```zsh
bifrost-beads sync --first --scope /srv/tracker --set run=host --set sync=yes --set remote=git+ssh://git@github.com/acme/tracker.git
```

Container way:

```zsh
bifrost-beads sync --first --scope /srv/tracker --set run=container --set image=localhost/acme-beads:bd1.4.2 --set remote=git+ssh://git@github.com/acme/tracker.git --set socket=/srv/agent/agent.sock --set fingerprint=SHA256:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
```

If the remote holds a tracker, `sync --first` sends nothing. Then do section 6.2 in an empty folder.

### 6.2 A copy of an existing tracker

Do these steps if the remote holds a tracker and the folder has no `.beads`. `bootstrap` makes the copy.

Host way:

```zsh
mkdir -p /srv/tracker
bifrost-beads bootstrap --scope /srv/tracker --set run=host --set sync=yes --set remote=git+ssh://git@github.com/acme/tracker.git
```

Container way:

```zsh
mkdir -p /srv/tracker
bifrost-beads bootstrap --scope /srv/tracker --set run=container --set image=localhost/acme-beads:bd1.4.2 --set remote=git+ssh://git@github.com/acme/tracker.git --set socket=/srv/agent/agent.sock --set fingerprint=SHA256:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
```

`bootstrap` keeps the copy only if a sync can use it. A failed `bootstrap` leaves the folder without `.beads`.
You can run the command again. In the container way, the engine stops a `bootstrap` after 10 minutes.

## 7. Create the statuses and check the setup

For a new tracker, create the statuses of the map one time. These names are examples.

Host way, in the folder:

```zsh
bd config set status.custom ready:active,review:wip,dropped:done
```

Container way:

```zsh
bifrost-beads bd --scope /srv/tracker --set run=container --set image=localhost/acme-beads:bd1.4.2 --set sync=no -- config set status.custom ready:active,review:wip,dropped:done
```

Then do section 8. Then check the setup:

1. In the project, run `ygg backlog list`.
2. Run `ygg backlog add --title "Try the tracker"`.
3. Check that the item is at the remote.

A list reads the local copy. It pulls first if the copy is older than `pull_after` (5 minutes) or if a change is not
sent. A change pulls, writes and then pushes.

## 8. Send an unsent change

The next operation on the tracker sends an unsent change. To send it now, run the command for your way.

Host way:

```zsh
bifrost-beads sync --scope /srv/tracker --set run=host --set sync=yes --set remote=git+ssh://git@github.com/acme/tracker.git
```

Container way (export `CONTAINER_HOST` first, as in section 6):

```zsh
bifrost-beads sync --scope /srv/tracker --set run=container --set image=localhost/acme-beads:bd1.4.2 --set remote=git+ssh://git@github.com/acme/tracker.git --set socket=/srv/agent/agent.sock --set fingerprint=SHA256:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
```

## 9. What a message means

`<...>` stands for a name or a value. A message can have more text before or after the words in these tables.

### 9.1 Warnings

| Message | Meaning | Action |
| --- | --- | --- |
| `warning: a change is not sent to the tracker:` | The change is on this machine only. | Correct the cause in the message. Then do section 8. |
| `the change is safe on this machine; the next operation tries again, and bifrost-beads sync sends it now` | The push of your change failed. | Do section 8. |
| `an earlier change is safe on this machine and was not sent yet` | An older change is not sent. | Do section 8. |
| `edits may be unsent` | A program holds the tracker open for edits. | Close that program. Run `bifrost-beads mark --release` with your `--scope` and `--set` options. |
| `warning: the tracker's copy is not up to date:` | The adapter cannot sync. The answer is from the local copy. | Correct the cause in the message. |
| `the copy was last pulled <time>`, `the copy was never pulled` | This is the age of the local copy. | Correct the cause, then read again. |
| `when the copy was last pulled is not known` | The record of the last pull is not usable. | Do section 8. |
| `the answer is from the tracker's copy, last pulled <age> ago` | The copy is new enough. | No action is necessary. |

A read during a change can say that the change is not sent while the push is in progress.

### 9.2 Refusals of `ygg`

| Message | Action |
| --- | --- |
| `runs in a container, and the config names no sandbox.engine` | Set `sandbox.engine`. |
| `runs in a container, which does not work with sandbox.mounts yet` | Remove `sandbox.mounts`, or use the host way. The adapter mounts paths as the host has them. |
| `does not speak version <number> of the tracker protocol, which settings need` | Install a newer `bifrost-beads`. |
| `a run could change a factory.yaml inside the project` | Move `factory.yaml` out of the project. |

### 9.3 Settings and folders

| Message | Action |
| --- | --- |
| `the setting <name> is not known` | Correct the name. |
| `the setting <name> takes a value with no control character` | Correct the value. |
| `the setting <name> is missing; it takes <what>` | Add the setting. |
| `the setting run takes host or container` | Correct `run`. |
| `the setting <name> takes a value only with run: container` | Remove the setting, or set `run: container`. |
| `the setting image takes the name of an image, which does not start with -` | Correct `image`. |
| `the setting name takes lowercase letters, digits, ., _ and -, a letter or digit first` | Correct `name`. |
| `the setting actor takes a name on one line` | Correct `actor`. |
| `the setting sync takes yes or no` | Correct `sync`. |
| `the setting <name> takes a value only in an entry that syncs` | Remove the setting, or set `sync: yes`. |
| `the setting remote takes the address of the one remote, with :// and with no password, space, quote, \ or # in it` | Write `remote` as a URL, such as `git+ssh://git@host/path`. |
| `the setting pull_after takes a Go duration of zero or more, such as 5m` | Correct `pull_after`. |
| `the setting socket takes an absolute path with no : and no line break` | Correct `socket`. |
| `the setting fingerprint takes the fingerprint of the key, SHA256: first, as ssh-keygen -lf prints it` | Copy the fingerprint from `ssh-keygen -lf`. |
| `target.scope takes an absolute path with no : and no line break` | Correct `scope`. |
| `the setting socket lies inside the scope folder, which every container has` | Move the socket out of the folder. |
| `the scope folder may not be /, the home folder or a folder above it` | Choose another folder. |
| `the scope folder may not hold the state folder ~/.local/state/bifrost/beads` | Choose another folder. |
| `the scope folder may not lie inside the state folder ~/.local/state/bifrost/beads` | Choose another folder. |
| `the scope folder may not hold the SSH agent's socket that SSH_AUTH_SOCK names` | Choose another folder. |
| `the scope folder may not hold the engine's socket` | Choose another folder. |
| `a tracker that syncs may only be in a folder outside every repository, and <folder> holds a .git` | Choose another data folder, outside that folder. |
| `the scope folder's path cannot be resolved`, `the socket's path cannot be resolved` | Correct the path or its links. |
| `the home folder's path cannot be resolved`, `the state folder's path cannot be resolved` | Correct the path or its links. |
| `the engine's socket's path cannot be resolved`, `the path of SSH_AUTH_SOCK cannot be resolved` | Correct the path or its links. |
| `whether the folder lies in a repository cannot be told` | Make the folder and the folders above it readable. |
| `HOME is not set or is not an absolute path` | Set `HOME`. |
| `the state folder cannot be used` | Correct the folder that the message names. You must own it. |

### 9.4 Engine, image and agent

| Message | Action |
| --- | --- |
| `holds no .beads` | Do section 6, or correct `scope`. |
| `podman was not found on PATH`, `ssh-add was not found on PATH`, `bd was not found on PATH` | Install the program. |
| `the container engine does not answer` | Start the engine. Check `sandbox.engine` or `CONTAINER_HOST`. |
| `is missing` after `the image <image>` | Build or pull the image. |
| `the SSH agent is not running` | Start the agent at the path of `socket`. |
| `the SSH agent holds no key` | Load the key with `ssh-add`. |
| `the SSH agent holds another key than the one the settings name` | Keep one key in the agent: the key of `fingerprint`. |

### 9.5 The files of the database

The adapter checks these files before each sync of the container way. Each message starts with
`nothing is synced:`, except the last three rows. The change stays on this machine.

WARNING: Make a copy of the folder before you change or remove a file.

| Message | Action |
| --- | --- |
| `.beads/metadata.json is not there` | Restore the file from a backup of the folder. Do not write the file by hand. |
| `.beads/metadata.json sets <key>` | Remove the key. If a newer `bd` added the key, install a newer `bifrost-beads`. |
| `.beads/metadata.json cannot be read` | Restore the file from a backup. |
| `.beads/metadata.json has a key twice` | Keep one of the two keys. |
| `.beads/config.yaml sets <setting>` | Remove that setting, or give it a value that section 9.6 allows. |
| `.beads/config.yaml sets sync.remote` | Make `sync.remote` equal to `remote`, or remove the line. |
| `.beads/config.yaml holds a line that is no setting` | Correct the line. |
| `.beads/config.yaml holds a character that a sync does not read` | Remove the character. |
| `.beads/config.yaml cannot be read` | Make the file a readable regular file. |
| `.beads/.git is there` | Move the folder `.git` out of `.beads`. |
| `.beads/.env is there`, `.beads/redirect is there`, `.beads/config.local.yaml is there`, `.beads/config.json is there` | Remove the file. |
| `.beads/embeddeddolt/<database>/.dolt/config.json sets <key>` | Remove the key. |
| `.beads/embeddeddolt/<database>/.dolt/config.json cannot be read` | Make the file readable JSON, or remove it. |
| `.beads/embeddeddolt/<database>/.dolt/config.json has a key twice` | Remove the keys. |
| `.dolt/repo_state.json does not have exactly the remote origin` | Do section 9.8. The host way checks this file too. |
| `is a database with the name of the git cache` | Give the database folder another name. |
| `.beads/embeddeddolt cannot be read` | Make the folder readable. |
| `a link lies below .beads, so nothing is synced` | Remove the link that the message names. |
| `the git cache of the database is not as git writes it` | Remove the folder `git-remote-cache` that the message names. `bd` makes it again. |
| `the scope folder cannot be searched for the git cache of the database` | Make the named path readable, or remove it. Each sync fails until you do. |

After you change `remote`, remove the old `git-remote-cache` folder one time.

### 9.6 Settings of `config.yaml`

A sync runs only with these settings in `.beads/config.yaml`.

- `sync.remote`, equal to the setting `remote`.
- With a value of plain words: `issue-prefix`, `actor`, `agent.profile`, `create.require-description`,
  `hierarchy.max-depth`, `output.title-length`, `list.limit`, `validation.on-create`, `validation.on-close`,
  `validation.on-sync`, `dolt.auto-commit`, `import.auto`, `prime.max-memories`, `prime.max-memory-chars`,
  `prime.disabled` and `memories.budget-chars`.
- Only as `false`: `export.auto`, `export.git-add`, `backup.enabled`, `backup.git-push` and `dolt.auto-push`.

A plain value holds letters, digits, spaces and the characters `_ . @ + -`.

### 9.7 Sync and changes

| Message | Meaning | Action |
| --- | --- | --- |
| `the database's remote is not the one that the setting remote names` | The database has another remote, or a second one. | Do section 9.8. |
| `the database's remotes cannot be asked` | `bd` cannot list the remotes. | Correct the cause in the message. |
| `bd dolt remote list answered output this adapter cannot read` | The `bd` version is not tested. | Use `bd` 1.4.2. |
| `the pull failed`, `the push failed` | The remote refused, or the network failed. | Correct the cause in the message. Then do section 8. |
| `the remote holds no tracker data` | No database was sent to this remote. | For a new tracker, run `sync --first` (section 6.1). If not, check `remote`. |
| `run bifrost-beads sync --first again` | The first send failed. Another machine can be the cause. | Correct the cause before the semicolon. Then run `sync --first` again. |
| `the remote holds another tracker`, `no common ancestor` | The two databases have no history in common. | Do section 10. |
| `Notice:` | `bd` merged a change by itself. | Read the line. Check the item that it names. |
| `the remote is a Git repository with no commit` | The remote cannot take a database yet. | Add a commit, such as a `README.md`. Then run the command again. |
| `the remote already holds a tracker, so nothing was pushed` | `sync --first` is for a new tracker only. | Use `sync`. |
| `bd did not say that the pull is complete`, `bd did not say that the push is complete` | `bd` did not confirm the step. | Use `bd` 1.4.2. Then do section 8. |
| `too little time was left to send it` | The change is on this machine only. | Do section 8. |
| `a container could not be removed and may write still, so nothing was sent` | A container can still write. | Run `podman ps`, then `podman rm -f` with its name. Then do section 8. |
| `the database could not be moved into place` | `bootstrap` could not move `.beads`. | Correct the cause that follows. Then run `bootstrap` again. |
| `the engine stopped bootstrap at its limit of 10 minutes` | The copy took too long. | Check the network, then run `bootstrap` again. |
| `the pull did not end in time`, `the push did not end in time` | The network is slow, or the remote is large. | Do section 8. |
| `the push did not start` | The state folder is not writable. | Correct the folder. |
| `not synced:` | `bifrost-beads sync` did not finish. | Correct the cause that follows. Run the command again. |
| `a signal ended the sync` | A program or a person stopped `sync`. | Do section 8. |
| `this machine's copy and the tracker's disagree, so a person must decide` | `bd` cannot merge the two copies. | Do section 10. |
| `another command of the tracker is still running` | Another command holds the lock. | Wait, then try again. |
| `the lock cannot be taken` | The lock file is not usable. | Correct the state folder. |
| `too little time is left for the change` | The sync used too much time. | Try again. |
| `too little time is left for the rest of the change` | A part of the change can be there. | Run `ygg backlog list` before you try again. |
| `; a change may have been made`, `; a change was made` | The change is possibly or partly written. | Run `ygg backlog list` before you try again. |
| `bd did not answer in time` | A command of `bd` was too slow. | Try again. |
| `podman did not run`, `podman failed:` | The engine cannot run the container. | Correct the cause in the message. |
| `could not be removed` after `the container <name>` | A container can still write. | Run `podman rm -f` with the name. Then try again. |
| `the mark cannot be made` | The state folder is not writable. | Correct the folder. |

### 9.8 Correct the remote

Container way:

1. Export `CONTAINER_HOST` as in section 6.
2. List the remotes. The one remote has the name `origin`:

   ```zsh
   bifrost-beads bd --scope /srv/tracker --set run=container --set image=localhost/acme-beads:bd1.4.2 --set sync=no -- dolt remote list
   ```

3. For each wrong remote, run the same line, ending in `-- dolt remote remove NAME`.
4. If no remote stays, run the same line, ending in `-- dolt remote add origin` and the address of `remote`.

Host way: run `bd dolt remote list`, `remove` and `add` in the folder.

### 9.9 Messages of the command line

| Message | Action |
| --- | --- |
| `run=container needs CONTAINER_HOST, which names the engine` | Export `CONTAINER_HOST`. |
| `the commands are bd, sync, bootstrap, status, mark and version` | Use one of these commands. |
| `--set takes NAME=VALUE, each name once` | Correct the options. |
| `needs an entry that syncs` | Set `sync: yes`. |
| `runs outside the lock here; use bifrost-beads sync` | Use `bifrost-beads sync`. |
| `bootstrap runs outside the lock here; use bifrost-beads bootstrap` | Use `bifrost-beads bootstrap`. |
| `bd takes its arguments after --` | Put `--` before the command of `bd`. |
| `takes no argument after its flags` | Remove the extra words. |
| `mark takes --hold or --release, not both` | Use one of the two flags. |
| `--wait takes a number of seconds` | Give a number of zero or more. |
| `--limit takes a number of seconds` | Give a number from 0 to 86400, which is one day. |
| `version takes no argument` | Run `bifrost-beads version` alone. |
| `bd ran past its limit of <number> s and was ended; what it changed may stand` | Look with `bd ... -- list` or `show` before you run the command again. |
| `bootstrap needs an entry that syncs, with the setting remote` | Add `sync` and `remote`. |
| `before bd's command is not one this program knows` | Put the flag after the command of `bd`. |
| `has a .beads already` | Do not run `bootstrap`. |
| `bd made no database, and the scope folder is as it was` | Read the output of `bd`. Correct the cause. |
| `the copy that bd made is not one a sync runs with` | Correct the cause that follows. Then do section 6. |
| `the scope folder <folder> is not there` | Correct `--scope`, or make the folder. |

### 9.10 For a script

`bifrost-beads version` prints one line, `bifrost-beads 1`. The number is the number of the command line's interface. It
goes up when a script would need a newer program, or when a check of a sync gets stricter. The command takes no `--scope`, reads nothing and starts nothing.

`bd --limit SECONDS`, of at most one day, ends the command after that time. The engine and the program both end it. The
program removes the container. In the host way, it ends `bd` and what `bd` started. If standard input is a terminal, it
ends `bd` alone. Without `--limit`, or with `0`, `bd` has no time limit.

| Exit code | Meaning |
| --- | --- |
| `0` | The command succeeded. |
| `1` | From `sync`: the line `not synced:` says why. From `bd`: the code is `bd`'s own. |
| `120` | `bifrost-beads` refused. What you asked for did not start. |
| `124` | `bd` ran past `--limit` and was ended. A change may have been made. |
| `125` | `bifrost-beads` failed after the command started, or `podman` could not run the container. |
| `128` and more | A signal ended the command: `128` plus the number of the signal. |

`bd` passes through each other exit code of its own.

## 10. When the two copies disagree

WARNING: The database on this machine can hold changes that the remote does not have. Do not remove it.

1. Stop all runs that use this tracker.
2. Copy the folder of `scope` to a safe place.
3. Move `.beads` out of the folder.
4. Do section 6.2.
5. Read the items of the old copy with `bd`. In the container way, run
   `bifrost-beads bd --scope OLD_FOLDER --set run=container --set image=localhost/acme-beads:bd1.4.2 --set sync=no -- list`.
6. Add the changes that the new copy does not have.

## 11. Limits

- On a host that enforces SELinux, a container cannot use the agent socket, so a sync fails.
- The state folder is `~/.local/state/bifrost/beads`. `XDG_STATE_HOME` does not move it.
- The adapter is tested with `bd` 1.4.2.

## 12. The tracker of this repository

`umbrella.yaml` names the company's tracker, with its stage map. Only a person marks an item `ready`. The entry for your
`factory.yaml` and the two statuses that the map needs are on
[the company's page](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/2-engineering/task-tracker.md#use-the-tracker-with-ygg).
A run without `--item` does not use the tracker.
