---
title: "Stop a timed-out podman call with SIGTERM before SIGKILL tasks"
status: draft
date: 2026-12-20
related: ["proposal.md"]
---

## podman-graceful-stop-T001: Stop timed-out engine tool calls with SIGTERM, then SIGKILL after a grace period

- **Acceptance criteria:**
  - [ ] A fake podman that ignores SIGTERM for 200 ms and then exits gets SIGTERM and never SIGKILL when the call's context ends, and the call returns an error that names the call.
  - [ ] A fake podman that ignores SIGTERM and never exits gets SIGTERM first, and SIGKILL only after StopGrace has passed.
  - [ ] The signals go to the client's whole process group: a child of the fake gets SIGTERM too.
  - [ ] New sets StopGrace to 30 seconds; a StopGrace of zero or less behaves as 30 seconds; a test sets a short value.
  - [ ] Down with a hung podman and Up with a hung devcontainer use the same order of signals.
- **Named test:** sandbox/driver_test.go TestCommandStopsWithSIGTERMBeforeSIGKILL
- **Layer:** engine/gleipnir
- **Size:** M
- **Depends on:** nothing

### What the plan says

In sandbox/driver.go change the Driver struct and the method Driver.command, and the constructor New. Add the exported field StopGrace time.Duration to Driver, with a comment like its neighbours: how long a call that timed out may run after SIGTERM before SIGKILL; 30 seconds by default. New sets StopGrace: 30 * time.Second. Add an unexported method stopGrace() on Driver that returns 30 seconds when StopGrace <= 0, else StopGrace. In Driver.command keep Setpgid: true and replace cmd.Cancel with a function that sends syscall.SIGTERM to the group (syscall.Kill(-cmd.Process.Pid, syscall.SIGTERM)). Set cmd.WaitDelay to d.stopGrace() + 5*time.Second. Go's os/exec sends SIGKILL to the client alone when WaitDelay ends and Cancel was called; that is too late for the group and wrong in order, so do not rely on it for the group: in Cancel, after the SIGTERM, start a goroutine with a time.AfterFunc(d.stopGrace(), ...) that sends syscall.SIGKILL to the group (-pid), and stop that timer when the process has exited (wrap the wait: cmd.Cancel runs only on context end, so keep a done channel closed after cmd.Wait returns; the simplest way is a small helper runCmd used by run that starts the command, then calls Wait and closes the channel). A client that exits after SIGTERM must never get SIGKILL, including a late kill of a reused pid: check the done channel before the kill and send it only when the client has not exited. Cancel returns the SIGTERM error as os/exec requires; keep the error text of run unchanged: the error still names the tool and its arguments and wraps the context error. Check every caller of d.command in sandbox/*.go (grep for d.command and exec.CommandContext) and make each of them go through the same stop code, so the devcontainer CLI and the compose provider get the rule too. A call that does not time out behaves as before: same output, same exit codes, same 125 handling. Do not change ReadyTimeout, UpTimeout, DownTimeout. Tests: in sandbox/driver_test.go (existing stub-tool helpers there write shell scripts: reuse them) add TestCommandStopsWithSIGTERMBeforeSIGKILL with two stubs: one that traps TERM, sleeps 200 ms and exits, one that traps TERM and loops for ever. Each stub appends the name of the signal it gets to a log file, and the second also logs when it is killed (a parent shell can record by the exit status 137). Set d.StopGrace to 500 ms for the test. Check the order and the timing. Then run the whole package: tests that pinned a quick kill, or stubs that ignore TERM (Up hang at driver_test.go around lines 484 to 640), may need a short StopGrace set in the test.

## podman-graceful-stop-T002: Stop a timed-out podman exec with SIGTERM, then SIGKILL after the grace period

- **Acceptance criteria:**
  - [ ] When the context of Exec ends and the fake podman ignores SIGTERM for a moment and then exits, it gets SIGTERM and never SIGKILL, and Exec returns the context's error.
  - [ ] When the fake podman never exits, it gets SIGTERM first and SIGKILL only after StopGrace.
  - [ ] After the command ends, Exec still stops what the command started in the container (killAll runs), and a command that ends on its own behaves as before.
  - [ ] The exit status 125 still reads as an infrastructure failure.
- **Named test:** sandbox/driver_test.go TestExecStopsWithSIGTERMBeforeSIGKILL
- **Layer:** engine/gleipnir
- **Size:** S
- **Depends on:** podman-graceful-stop-T001

### What the plan says

In sandbox/driver.go change Driver.Exec. It builds its podman client with exec.CommandContext(ctx, d.Podman, args...) and WaitDelay 5 seconds, so a context end sends SIGKILL to the client at once. Give it the same stop rule as Driver.command from the previous task: on context end send SIGTERM to the client (cmd.Process, not a group: Exec sets no process group and keeps none), then SIGKILL after d.stopGrace() only if the client has not exited; set WaitDelay to d.stopGrace() + 5*time.Second. Reuse the helper written in the previous task for the timer and the done channel; do not copy it. Keep the rest unchanged: emptyHome before it, stdin and stdout wiring, killAll(env) after the client ends, ctx.Err() returned when the context ended, the error for killAll, and the podmanFailed (125) handling. Test in sandbox/driver_test.go: add TestExecStopsWithSIGTERMBeforeSIGKILL with the two fake podman stubs of the previous task (one traps TERM, sleeps, exits; one never exits), a context with a short timeout and d.StopGrace of 500 ms, and check the signal log and that Exec returns context.DeadlineExceeded. The stub must also answer the emptyHome and killAll calls: follow how the existing Exec tests in sandbox/driver_test.go build their stub.
