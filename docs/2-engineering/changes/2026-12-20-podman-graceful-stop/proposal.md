---
title: "Stop a timed-out podman call with SIGTERM before SIGKILL proposal"
status: draft
date: 2026-12-20
related: []
---

## Why

Podman keeps each container's lock in shared memory, and nobody releases it when its holder dies. Gleipnir now kills a podman client with SIGKILL as soon as a call's time ends. If that client holds a container lock, the lock stays held. Every later call that needs the container then waits for ever. This was seen twice on 2026-12-20: container lists and version calls timed out for over 30 minutes, and only a machine restart cleared it. The cause is reasoned, not proved: no dump of the holder was taken. The same wedge is reported upstream (podman issue 29646). The change gives a podman client the chance to exit on its own and release its lock.

## What changes

- When the time of a podman call ends, or its context is cancelled, Gleipnir first sends the client SIGTERM, to the client's whole process group as it does now.
- Gleipnir waits a grace period of 30 seconds after SIGTERM. It sends SIGKILL only if the client is still running when the period ends.
- A client that exits after SIGTERM is never sent SIGKILL.
- The grace period is 30 seconds by default, and the operator can change it.
- This holds for every podman call of the sandbox driver: the calls made for starting, checking and removing a sandbox, and the call that runs a command in the container.
- The same rule holds for the other tools the driver starts the same way (the devcontainer CLI and the compose provider), because they share the stop code and start podman clients of their own.
- New tests, written first, use a fake podman that ignores SIGTERM for a moment and then exits, and a fake podman that never exits. They pin the order of the signals and that a client that exits on SIGTERM never gets SIGKILL.
- The proposal records whether the engine should run one sandbox removal at a time (see Decisions and q1).

## What does not change

- A call whose time ends still ends with an error that names the call, and a command run in the sandbox still returns the context's error when its context ends.
- The existing time limits stay as they are: one minute to wait for the firewall, two minutes for each start attempt, and two minutes for a removal. The grace period is added to what a stuck call can take after its limit, and no limit is changed.
- A call that does not time out behaves as before, including its output, exit codes and the 125 exit status that reads as an infrastructure failure.
- Removing a sandbox still removes the pod first, then finds the containers by label, then removes them and the networks, and still reports what it could not remove.
- After a command run in the sandbox ends, Gleipnir still stops what the command started inside the container.
- The sandbox's hardening rules, the proof that the network is closed, the empty registry auth and the engine address on every call do not change.
- No guardrail, sandbox setting, policy, ruleset or security test is weakened.
- No other leaf changes: gungnir, jormungandr and odin, and the Sandbox contract they call, stay as they are. No module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/gleipnir

## Success criteria

- A test with a fake podman that ignores SIGTERM for a moment and then exits shows the order of signals: SIGTERM first, and no SIGKILL.
- A test with a fake podman that never exits shows SIGTERM first and SIGKILL only after the grace period.
- Those tests failed before the change, because the old code sent SIGKILL at once.
- A fake podman that exits on SIGTERM is never sent SIGKILL in any call path of the driver.
- With no setting from the operator, the grace period is 30 seconds, and a person can set another value.
- The existing tests of the leaf still pass.
- Whether to add a lock for removals is decided and written in this proposal.
- A person has run the new podman release check named in q3, or has recorded that it was not run.

## Risks

- All of the leaf's sandbox code lives under the path its guardrails.yaml guards (sandbox/**). A change there stops the run for a person, and this proposal does not plan around that stop.
- The cause is reasoned, not proved. SIGTERM may not release the lock, for example if podman does not clean up on SIGTERM, and the wedge could still happen. The change then helps less than hoped.
- A stuck call now takes up to 30 seconds longer to end. Down, which runs at the end of a run, could take longer in the worst case, and the engine may wait longer on a hung podman.
- Existing tests that pin the old quick SIGKILL, or that use stub tools which ignore SIGTERM, may fail or slow down and need to change with the new order.
- Child processes in the group (devcontainer starts podman-compose) get SIGTERM too and may stop in a different order than before.
- The wedge may also come from concurrent calls that did not die at all. The change then does not fix it.

## Decisions

- **Decided 2026-12-20:** The change touches only the leaf engine/gleipnir.
  The request names one module and the problem's code is in it, so it can be done there alone.
- **Decided 2026-12-20:** The grace period is 30 seconds by default and the operator can change it.
  The request sets the 30 seconds and says it is the operator's to change.
- **Decided 2026-12-20:** A call that ends is stopped with SIGTERM and killed only after the grace period, and the new tests pin that order.
  The request asks for exactly this order and for tests that show it.
- **Decided 2026-12-20:** This change does not add a lock that makes the engine run one sandbox removal at a time.
  The signal fix targets the reasoned cause directly, while a lock adds a new way to wait for ever (a stale lock) and changes how runs wait for each other, with no proof that concurrency alone causes the wedge. The question stays open in q1 for a person to reverse.

## Open questions

- **q1:** Should the engine also run one sandbox removal at a time, with a lock file in the factory folder? The proposal says no for now. Several runs end together and each removal runs a pod removal, a list and a container removal in turn. If yes, how long may a run wait for the lock, and what clears a lock left by a dead run?
  (Who can answer: The owner of Yggdrasil's engine)
- **q2:** How does the operator change the grace period: a setting in the sandbox configuration the operator already writes, or a field of the driver that code sets? The request only says it is the operator's to change.
  (Who can answer: The owner of Yggdrasil's engine)
- **q3:** Who checks whether the wedge happens on a newer podman release without the kills, and when? The request asks for this check, but it needs a real machine and cannot be done from this copy of the project. Is it part of this change, or a follow-up?
  (Who can answer: The operator who runs the WSL machine)
- **q4:** Because sandbox/** is guarded, who approves the stop for a change there?
  (Who can answer: The owner named in the leaf's guardrails)

## Notes

- Read in the copy: the driver's shared command helper sets its own process group and cancels with SIGKILL of the whole group, with a 5 second wait delay. The call that runs a command in the container does not use that helper: it uses the default cancel, which is SIGKILL of the client alone, and a 5 second wait delay.
- Read in the copy: Down has a two minute limit set by DownTimeout, and runs its steps one after another. Nothing in the copy runs removals one at a time across runs.
- Not found in the copy: any existing grace period or SIGTERM step, or any setting for them. Not checked: the podman source, issue 29646 and any newer podman release; the request's account of them is taken as written.
- Found on the way and not part of this change: the pod-removal and container-removal calls pass a 2 second stop timeout to podman (-t 2). It is podman's own timeout for stopping a container, and is not changed here.
