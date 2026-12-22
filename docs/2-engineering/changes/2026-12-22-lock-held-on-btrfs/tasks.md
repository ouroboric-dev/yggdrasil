---
title: "Find a held run lock on btrfs, where /proc/locks shows another device number tasks"
status: draft
date: 2026-12-22
related: ["delta.md", "proposal.md"]
---

## lock-held-on-btrfs-T001: HeldOrUnknown finds a lock's holder by its pid when /proc/locks shows another device

- **Acceptance criteria:**
  - [ ] With a fake /proc/locks line holding the lock file's inode under another device and the test's own pid, after Take, HeldOrUnknown returns true, true and Held returns true; the same test returns false, true on the parent commit.
  - [ ] With the same line but a holder whose readable open files do not include the lock file (no Take, or only a file with the same inode on another device), HeldOrUnknown returns false, true and Held returns false.
  - [ ] With the same line but a pid whose fd folder cannot be read (no such process, or a permission error), HeldOrUnknown returns false, false and Held returns false.
  - [ ] A line whose device and inode match the lock file's stat is held whatever its pid; a missing lock file gives false, true; a missing /proc/locks gives false, false; TestHeldNeitherLocksNorCreates and TestHeldOrUnknownAgreesWithHeld pass unchanged.
  - [ ] README.md has the one new sentence of this task right after the /proc/locks sentence, and `go test ./internal/lock/ ./internal/run/ ./internal/runclean/ ./internal/runview/ ./internal/cli/` and `go test ./...` pass with go.mod and go.sum unchanged.
- **Named test:** internal/lock/lock_test.go: TestHeldOrUnknownFindsHolderOnOtherDevice (with TestHeldOrUnknownHolderWithoutLockFile, TestHeldOrUnknownHolderUnreadable, TestHeldOrUnknownSameInodeOtherDevice)
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Change `HeldOrUnknown` in `internal/lock/lock.go`. Keep the signatures `func Held(path string) bool` and `func HeldOrUnknown(path string) (held, known bool)`; no caller changes (run.Locked in internal/run/state.go, internal/runclean/held.go, internal/runview/read.go, bumpRunning in internal/cli/bump_report.go). Add no module to go.mod or go.sum.

Why: on a btrfs subvolume, stat gives the lock file device 0:3c while /proc/locks shows 00:23 for the same file, so a lock a live ygg holds is never found, `ygg status` says "no ygg process holds it: interrupted", and cleaning can remove a live run's containers.

Add beside `procLocks` a package variable `procRoot = "/proc"` with a comment that tests point it at a fake folder. The holder's open files are the entries of `<procRoot>/<pid>/fd`.

New behaviour of HeldOrUnknown, in order:

1. Stat path (syscall.Stat, never open it). Not there: return false, true (as now).
2. Open procLocks. Cannot open: return false, false (as now).
3. Scan lines. Only lines with at least 6 fields and fields[1] == "FLOCK" count; `1: -> FLOCK ...` waiter lines and POSIX lines are ignored (as now). fields[4] is the pid, fields[5] is `<major>:<minor>:<inode>`.
   - If fields[5] equals the id built from the stat (device and inode both match, as now): return true, true at once, whatever the pid.
   - Else if the inode part (after the last colon) equals st.Ino in decimal but the device differs: remember the pid as a candidate holder. Parse the pid as a positive decimal integer; a pid that does not parse makes that line unreadable (see 5).
   - Other inodes: ignore.
4. After the scan, for each candidate pid: read the entries of `<procRoot>/<pid>/fd` (os.ReadDir). For each entry, syscall.Stat the entry path `<procRoot>/<pid>/fd/<n>` (Stat follows the link; never open it). An entry whose Stat fails is skipped. If one entry's Dev and Ino both equal st.Dev and st.Ino: return true, true. An inode number alone never counts: the device must match too.
5. If no candidate matched and the fd folder of at least one candidate could not be read (os.ReadDir fails: no such process, permission error, hidepid) or its pid did not parse: return false, false. This follows the owner's decision: never a known not held when a holder cannot be checked.
6. Otherwise return false, true.

HeldOrUnknown and Held never take the lock, never open the lock file, and never create it or its directory. They only read /proc/locks, read fd folders and stat paths. Take, ErrHeld and the release function do not change.

Update the doc comment of HeldOrUnknown to say this contract: known is false when /proc/locks cannot be opened, and held is then false; a lock file that is not there is not held, and that is known; it stats path and never opens it; a FLOCK line whose device and inode both match the stat is held; a FLOCK line whose inode matches but whose device differs (a btrfs subvolume: stat gives 0:3c, /proc/locks shows 00:23) is decided by its holder: the pid of the line (its fifth field, such as 4242 in `1: FLOCK  ADVISORY  WRITE 4242 00:23:12345 0 EOF`), whose open files /proc/\<pid\>/fd/\<n\> are stat'ed (following the link, never opened), and the lock is held when one has the device and inode of path; when no line is held this way and the open files of such a holder cannot be read, held false and known false; when every such holder's files were read and none is the lock file, held false and known true.

Tests, written first, in `internal/lock/lock_test.go` (new tests; existing tests stay unchanged). Each saves and restores procLocks and procRoot. Build a fake line `1: FLOCK  ADVISORY  WRITE <pid> <dev>:<ino> 0 EOF` where `<ino>` is the lock file's st.Ino and `<dev>` is a device other than the stat's (for example take the stat's major:minor in %02x:%02x form and use a different pair such as major+1).

- TestHeldOrUnknownFindsHolderOnOtherDevice: Take a lock in t.TempDir(), write the fake line with os.Getpid(), procRoot left as "/proc". Want true, true, and Held true. Fails on the parent commit (false, true).
- TestHeldOrUnknownHolderWithoutLockFile: create the lock file with os.WriteFile (no Take, not held open), same line with os.Getpid(). Want false, true; Held false.
- TestHeldOrUnknownHolderUnreadable: same line with a pid whose fd folder is missing: point procRoot at a t.TempDir() with no `<pid>` folder. Want false, false; Held false.
- TestHeldOrUnknownSameInodeOtherDevice: procRoot at a t.TempDir() with `<pid>/fd/3` a symlink to a file that is not the lock file (another file, so its device or inode differs), and the line's pid that pid. Want false, true; Held false. Also a case with an empty fd folder: false, true.
- TestHeldOrUnknownSameDeviceAnyPid: a line built from the lock file's own stat with a pid that names no process (with procRoot at an empty temp folder). Want true, true. A waiter line `1: -> FLOCK  ADVISORY  WRITE <pid> <dev>:<ino> 0 EOF` and a POSIX line for the same id are ignored: false, true.

README.md, Usage, the `ygg runs rm` paragraph: right after the words "and a run whose lock cannot be read (no `/proc/locks`: the sweep cannot tell a live run from a stopped one)." add exactly this one sentence and nothing more: "On a filesystem whose device numbers in `/proc/locks` differ from those stat gives, such as a btrfs subvolume, ygg finds the lock's holder through the process that has the lock file open."

Run `go test ./internal/lock/ ./internal/run/ ./internal/runclean/ ./internal/runview/ ./internal/cli/` and `go vet ./internal/lock/`.
