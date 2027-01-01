---
title: Answer an approval point
status: draft
date: 2026-12-31
style: procedure
related: [change-several-repositories.md, watch-your-runs.md, ../../2-engineering/changes/2026-12-28-a-run-that-waits/proposal.md]
---

# Answer an approval point

A run stops at an approval point and waits for you. `ygg` prints the commands that answer the stop, and writes them in
the gate file. Each one has `--seen <code>`, the code of that stop.

1. Read the gate file, in the folder that `ygg` names, and the documents that it names.
2. Copy the command that `ygg` printed, up to the `[` or the `--reason`.
3. Add your words, and run it:

   ```zsh
   ygg run approve <run-id> <gate> --seen <code> --note "..."
   ygg run reject <run-id> <gate> --seen <code> --reason "..."
   ```

   You can leave out the note of an approval.

`--seen` says which stop your answer is for. `ygg` takes the answer only while the run waits at that stop, and only
while what the stop showed is unchanged. Without the code, with another one, or after a change, it refuses the answer
with exit code 2 and changes nothing. So a command that you send twice counts once. The code says which stop you
answer, not who you are.

If you no longer have the command, run `ygg view status <run-id>`. Its lines `waiting:` and `seen:` have the gate and
the code. Read the stop before you answer it.

- **Something changed.** `ygg` names what changed. Run `ygg run resume <run-id>`, read the stop again, and answer with
  the new code. If `resume` refuses, put back what it names, and send your answer again.
- **The run stopped before you updated `ygg`.** It takes no answer until you run `ygg run resume <run-id>`.

## Let a run wait for your answer

A run that waits keeps your credentials in memory after it stops. You can then answer from another terminal, or through
a program that has no token. `ygg` does not ask for the credentials again. This works on Linux. On
another system no run waits.

> **Caution:** Any program of your user can answer a run that waits, and needs no credential to do it. End the wait when
> you no longer need it.

1. Start the run in a terminal. With no terminal, add `--wait`.
2. If the command of a credential asks you something, answer within 5 minutes.
3. When the run stops, read the line that says until when `ygg` waits. It has the command that ends the wait.
4. Read the stop, and answer it with the steps above.

`ygg run`, `ygg run resume`, `approve`, `reject` and `retry` each leave a process that waits, when their standard input
is a terminal or they have `--wait`. With `--no-wait` they leave none. The exit code at a stop is 3, as always.

### How long it waits

- It waits 12 hours from each stop. After an answer that `ygg` takes, the time starts again at the next stop.
- `wait:` in your `factory.yaml` sets another time, for example `wait: 1h`. With `wait: 0`, no run waits. The run uses
  the file that it used last.
- Once a run waits, it waits at each later stop, whoever answers. It ends at the time, with `ygg run stop`, or with an
  answer that has `--no-wait`. It also ends when the run is done, failed or paused, or its folder is removed.

### See and follow it

- `ygg view status <run-id>` has a line `waits:` with the time. The run stays `stopped`. The run page says so too.
- The command that answers prints what the run does, up to the next stop.
- `ygg view status <run-id> --watch` prints the status again until the run stops running.
- You can close the terminal. The run goes on, and so does the wait. This was tried with a closed terminal window on
  Linux with systemd, with `KillUserProcesses=no`. The end of an SSH session was not tried.
- Ctrl-C in the command that started the run, or that answered it, stops the work while the run works. The wait can end
  with it. It does not end a run that already waits. To go on, run `ygg run resume <run-id>`.
- Ctrl-C before the process takes your answer takes the answer back. Nothing is done with it.

### Stop it

1. Run `ygg run stop <run-id>`.
2. If the output says that the work was stopped, run `ygg run resume <run-id>` to go on with it.

`ygg run stop` ends the process that stays for the run, also while it works. It stops no other command: it names the
process that works on the run, and you stop that one with Ctrl-C where it runs.

### If something is different

- **You updated `ygg`, or the config now needs another credential.** This is also so when an endpoint of the run has another
  address, another kind or another source of its credential in the config. The command that answers asks for the credentials
  itself, and takes the place of the process that waited.
- **You run `resume` or `retry`.** The command asks for the credentials again, and takes the place of the process. If it
  cannot get them, the process goes on waiting.
- **`ygg` refuses your answer.** The process goes on waiting.
- **The waiting process ended.** `ygg` says that your answer was not taken, or that it may have been taken. Run
  `ygg view status <run-id>` before you send it again.
- **Your system ends your programs when you log out,** for example systemd with `KillUserProcesses=yes`. Do not count
  on a wait after you log out. Answer before you log out, or answer later and unlock your credentials again.
- **Your system or your tool ended the process** with the window or session that started it. If the run was working,
  run `ygg run resume <run-id>`. Answer as before. `ygg` asks for the credentials again.

## Keep a script from leaving a process

A script that starts or answers a run from a terminal would leave a process that waits.

1. Give each such `ygg` command `/dev/null` as its standard input.
2. Do not give it `--wait`.

```zsh
ygg run approve <run-id> <gate> --seen <code> </dev/null
```

Such a command starts no wait where there was none, and ends no wait. The scripts of Yggdrasil do this.
