---
title: "Find a held run lock on btrfs, where /proc/locks shows another device number delta"
status: draft
date: 2026-12-22
related: ["proposal.md"]
---

## Requirements

- **R1** (modified), in engine/odin internal/lock/lock.go, doc comment of HeldOrUnknown
  - Will read: HeldOrUnknown is Held with a second answer: known is false when /proc/locks cannot be opened, and held is then false. A lock file that is not there is not held, and that is known. It stats path and never opens it. A FLOCK line of /proc/locks whose device and inode both match the stat of path is held. A FLOCK line whose inode matches but whose device differs (a btrfs subvolume: stat gives 0:3c, /proc/locks shows 00:23) is decided by its holder: HeldOrUnknown takes the pid of the line (its fifth field, such as 4242 in `1: FLOCK  ADVISORY  WRITE 4242 00:23:12345 0 EOF`), stats each entry of that process's open files (`/proc/<pid>/fd/<n>`, following the link, never opening it), and the lock is held when one entry's device and inode both equal those of the stat of path. When no line is held this way and the open files of a holder of such a line cannot be read (the process is gone, it belongs to another user, /proc is mounted with hidepid), the answer is held false and known false. When every such holder's open files were read and none is the lock file, the answer is held false and known true.
  - Reads now: HeldOrUnknown is Held with a second answer: known is false when /proc/locks cannot be opened, and held is then false. A lock file that is not there is not held, and that is known. It stats path and never opens it.
- **R2** (added), in engine/odin internal/lock (HeldOrUnknown, Held)
  - Will read: With `procLocks` pointing at a fake file holding one line `1: FLOCK  ADVISORY  WRITE <pid> <dev>:<ino> 0 EOF`, where `<ino>` is the lock file's inode, `<dev>` is a device other than the one stat gives for it, and `<pid>` is a process that has the lock file open (the test's own process, after `Take`), HeldOrUnknown returns held true, known true, and Held returns true. This test fails on the parent commit, where HeldOrUnknown returns false, true.
- **R3** (added), in engine/odin internal/lock (HeldOrUnknown, Held)
  - Will read: With the same fake line as in R2, but `<pid>` naming a process whose open files Odin can read and none of which is the lock file (for example the test's own process when it has not taken or opened the lock file), HeldOrUnknown returns held false, known true, and Held returns false.
- **R4** (added), in engine/odin internal/lock (HeldOrUnknown, Held)
  - Will read: With the same fake line as in R2, but `<pid>` naming a process whose open files cannot be read (a pid that names no running process, or one whose `/proc/<pid>/fd` gives a permission error), HeldOrUnknown returns held false, known false, and Held returns false. Callers then fall back as they do when /proc/locks cannot be opened: `run.Locked` and the run view use run.json's status, and `ygg runs rm` at levels `run` and `clone` refuses the run as one whose lock cannot be read.
- **R5** (added), in engine/odin internal/lock (HeldOrUnknown, Held)
  - Will read: An inode number alone never makes a lock held. With a fake line whose inode equals the lock file's inode and whose device differs from stat's, and whose holder has open only another file with that inode number on another device, or no file with that inode at all, HeldOrUnknown returns held false and Held returns false. The holder's open file counts only when both its device and its inode equal the stat of the lock file.
- **R6** (added), in engine/odin internal/lock (HeldOrUnknown, Held)
  - Will read: A FLOCK line whose device and inode match the stat of the lock file is held, as now: with a fake line `1: FLOCK  ADVISORY  WRITE <pid> <dev>:<ino> 0 EOF` built from the lock file's own stat, HeldOrUnknown returns held true, known true, whatever process `<pid>` names. Lines of other inodes, and lines that are not FLOCK lines (such as `1: -> FLOCK ...` waiter lines and POSIX lines), are ignored as now.
- **R7** (added), in engine/odin internal/lock (Held, HeldOrUnknown, Take)
  - Will read: Checking a lock stays free of side effects: Held and HeldOrUnknown never take the lock, never open the lock file and never create it or its directory. They read /proc/locks and stat paths only. The existing tests of internal/lock pass unchanged, among them TestHeldNeitherLocksNorCreates (a `Take` right after `Held`, 100 times, never fails) and TestHeldOrUnknownAgreesWithHeld. Take, ErrHeld and the release function behave as now.
- **R8** (added), in engine/odin internal/lock (HeldOrUnknown)
  - Will read: A lock file that is not there gives held false, known true, as now. A /proc/locks that cannot be opened (procLocks pointing at a file that is not there) gives held false, known false, as now.
- **R9** (added), in engine/odin internal/lock and its callers (run.Locked in internal/run/state.go, internal/runclean/held.go, internal/runview/read.go, bumpRunning in internal/cli/bump_report.go)
  - Will read: Held keeps the signature `func Held(path string) bool` and HeldOrUnknown keeps `func HeldOrUnknown(path string) (held, known bool)`. The callers do not change. Through them, on a btrfs subvolume where a live `ygg approve` process drives a run: `ygg status` shows the run as running, without the words "no ygg process holds it: interrupted"; the dashboard's run view gives `live: true`; `ygg doctor`'s cleaning leaves the run's sandbox containers alone; and `ygg runs rm` refuses the run as running and removes neither its folder nor its containers. A person checks this on a btrfs subvolume (such as CachyOS's default layout).
- **R10** (added), in engine/odin README.md, Usage, the `ygg runs rm` paragraph (the sentence that mentions `/proc/locks`)
  - Will read: Right after the words "and a run whose lock cannot be read (no `/proc/locks`: the sweep cannot tell a live run from a stopped one).", the README adds one sentence and nothing more: "On a filesystem whose device numbers in `/proc/locks` differ from those stat gives, such as a btrfs subvolume, ygg finds the lock's holder through the process that has the lock file open."
- **R11** (added), in engine/odin go.mod and test suite
  - Will read: Only the leaf engine/odin changes, and go.mod and go.sum gain no module. `go test ./internal/lock/ ./internal/run/ ./internal/runclean/ ./internal/runview/ ./internal/cli/` and the whole suite of engine/odin (`go test ./...`) pass.

## Leaves

The leaves the change touches:

- engine/odin

## Notes

- R4 follows the owner's decision owner-q1: when the device differs and the holder's open files cannot be read, the answer is not held and not known, never a known not held.
- R10 follows the owner's decision owner-q2: one sentence in the README paragraph that mentions /proc/locks, nothing more.
- R1 to R3 follow the proposal's decision of 2026-12-22 to decide by the holder's pid and its open files, with no lock attempt; R5 follows its decision that an inode number alone never makes a lock held.
- No spec section describes the /proc/locks check (v0 spec §4.5 is the merge gate; the run-cleaning spec §4 says only that a lock is a flock). So the requirements point at the package internal/lock's documented contract and at the README.
- The lock code is under engine/odin's guardrails.yaml (`internal/{gate,ledger,lock,shrink,testguard}/**`), so the run stops at that path for a person to approve it.
- The tests of R3 to R5 may need the root of /proc for the holder's open files to be replaceable in tests (like procLocks), so that they do not depend on the machine. The planner decides this; it changes no exported signature.
- Known limits the proposal names and the delta does not fix: if the process that took the flock ended and a forked child keeps the file open, or ygg runs in another pid namespace than the holder, the pid may name no process (R4: not known) or another one (not held unless that process has the lock file open).
- None of the given realm rules files names engine/odin; the delta follows the leaf's own AGENTS.md (go test, go vet) and adds no dependency, so it conflicts with no realm rule.
