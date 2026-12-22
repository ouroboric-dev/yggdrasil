---
title: "Find a held run lock on btrfs, where /proc/locks shows another device number proposal"
status: draft
date: 2026-12-22
related: []
---

## Why

Odin tells a live run from an ended one by asking whether a process holds the run's lock file. Today it stats the file, builds a device and inode id from the stat, and looks for that id among the FLOCK lines of /proc/locks. On a btrfs subvolume the stat gives one device number (0:3c) and /proc/locks shows another (00:23) for the same file. So a lock that a live ygg holds is never found. On 2026-12-22, on CachyOS (btrfs with subvolumes by default), `ygg status` said "running (no ygg process holds it: interrupted)" and the dashboard showed `live: false` for a run that a `ygg approve` process was driving. This is not only a wrong label. Every check that skips a live run asks the same question, so `ygg doctor`'s cleaning and `ygg runs rm` can treat a live run as ended and remove its sandbox containers.

## What changes

- On a filesystem where /proc/locks shows a device number other than the one stat gives (such as a btrfs subvolume), a lock that a live process holds is reported as held.
- `ygg status` shows a live run on btrfs as running, without "no ygg process holds it: interrupted".
- The dashboard shows `live: true` for a live run on btrfs.
- The checks that skip a live run (`ygg doctor`'s cleaning, `ygg runs rm`, and the others that read the run's or the project's runs lock) see a live run on btrfs as live, and leave its folder and its sandbox containers alone.
- When the device numbers differ, Odin decides by the holder: it takes the holder's pid from the /proc/locks line and checks whether that process has the lock file itself open. A line of another file that only shares the inode number is not taken as held.

## What does not change

- A /proc/locks line whose device and inode match the stat of the lock file is held, as now.
- Checking a lock stays free of side effects: it never takes the lock, never opens the lock file to lock it, and never creates it. A `Take` right after a check never fails because of the check.
- A lock file that is not there is not held, and that answer is known.
- When /proc/locks cannot be opened, the answer is "not held" and "not known", as now; the callers' fallbacks (run.json's status, the refusal in `ygg runs rm` of a run whose lock cannot be read) are unchanged.
- Taking and releasing a lock (`Take`, `ErrHeld`, the release function) behave as now.
- The callers' interfaces do not change: `Held` and `HeldOrUnknown` keep their signatures, and `ygg status`, the dashboard and the cleaning checks read them as before.
- Only the leaf `engine/odin` changes, and no module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- A new test with a fake /proc/locks (the `procLocks` variable) fails before the change and passes after it.
- With a fake /proc/locks line whose device differs from stat's and whose holder pid has the lock file open, the lock is held.
- With the same line but no process holding the file open, the lock is not held.
- With a line of another file that has the same inode number, the lock is not held.
- With a line whose device matches stat's, the lock is still held.
- The existing lock tests, including the one that a `Take` right after a check always succeeds, pass unchanged.
- On a btrfs subvolume, `ygg status` shows a run driven by a live `ygg approve` as running and not interrupted.
- The whole test suite of `engine/odin` passes.

## Risks

- The lock code is under the leaf's guardrails.yaml (`internal/{gate,ledger,lock,shrink,testguard}/**`), so this change stops the run for a person to approve the guarded path.
- The pid in /proc/locks is the process that took the flock. If that process ended and a child it forked still has the file open, the pid may name no process or another one, and the lock could be reported as not held.
- A process of another user, or a system with /proc mounted with hidepid, may not let Odin read the holder's open files. Then the answer for a mismatched device is not clear (see q1).
- If ygg runs inside another pid namespace than the holder, the pid in /proc/locks may not name the holder as Odin sees it.
- A false "held" would keep `ygg doctor` and `ygg runs rm` from cleaning an ended run; a false "not held" lets them remove a live run's containers. Both must be covered by the tests.
- The callers that replace the lock check in their tests (runclean, runview) are not affected, but a test that pins the old matching by device id would need to keep passing.

## Decisions

- **Decided 2026-12-22:** When the device number in /proc/locks differs from stat's, decide by the holder's pid: check whether that process has the lock file open, comparing the file it has open with the lock file. Do not use a non-blocking lock attempt.
  The request asks to choose between the two and to keep the check free of side effects on the lock. A lock attempt takes the lock for a moment, so another process's `Take` could fail with ErrHeld, which the existing test forbids. The holder's open file gives the same device number as the lock file's stat, so it matches whatever /proc/locks shows.
- **Decided 2026-12-22:** An inode number alone never makes a lock held.
  The request says inodes repeat across filesystems, and a false "held" would only trade this fault for another.

## Open questions

- **q1:** When the device differs and the holder's open files cannot be read (another user, hidepid, the process ended), should the answer be "not held" (known) or "not known", so that callers fall back to run.json's status and `ygg runs rm` refuses?
  (Who can answer: The owner of odin.)
- **q2:** Should the README's section on `ygg runs rm` and the lock (which mentions /proc/locks) say anything about filesystems whose device numbers differ, or stay as it is?
  (Who can answer: The owner of odin.)

## Notes

- The current check is in `internal/lock/lock.go` of `engine/odin`. Its callers are `run.Locked` (internal/run/state.go), the cleaning probe (internal/runclean/held.go), the dashboard's run view (internal/runview/read.go) and `bumpRunning` (internal/cli/bump_report.go).
- The leaf's guardrails.yaml guards `internal/lock/**`. The change cannot avoid that path, so the run will stop there for a person; the proposal does not plan around it.
- I could not check the btrfs device numbers in the copy; the values 0:3c and 00:23 come from the request.
