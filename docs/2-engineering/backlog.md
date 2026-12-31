---
title: Engineering backlog
status: accepted
date: 2026-10-16
related: [plans/README.md, changes/README.md, plans/2026-10-15-yggdrasil-v0-phase-2/tasks.md]
---

# Engineering backlog

Small defects and gaps that a review found and the team chose not to fix yet. Nothing here blocks a
phase, with one exception: [B-061](#b-061-since-odin-15-the-first-tasks-acceptance-run-sees-the-other-new-leaf-without-its-template)
blocks real runs of the client gallery, and Phase 5c's real runs, until it is fixed. Each other item is graded
**Minor** by its effect on a person using the factory.

## This file is frozen

Since 2026-12-24 the company's tasks are in its task tracker, Beads. Do not add an item here: file each new task, defect
and follow-up in the tracker, with `scripts/beads.sh` of the company umbrella
([the page](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/2-engineering/task-tracker.md)). The items below
stay valid, with their `B-nnn` ids, until they are moved to the tracker. That move is planned and has no date.

## How to use this file

- Pick an item when you touch the code it names, or when a phase has room.
- An item that changes behavior the spec states MUST go through a [change proposal](changes/README.md).
- Fix an item with a failing test first. Then move it to [Done](#done) with the pull request's link.
- Add no new item: [this file is frozen](#this-file-is-frozen). Never reuse a number.
- Each item says whether the reviewer **proved** it with a probe or only **reasoned** about it.

Code locations are pinned to the commits named in each section, because lines move. Search by the
function name if a line has moved.

## Open

Source of items B-001 to B-014: the final review of Phase 2 (2026-10-16), one fresh reviewer over
`gungnir` `e5ee578..8631647` and `odin` `6bd481d..5076219`. The review found no Critical issue and
six Important issues. All six were fixed before merge. These fourteen were left.

Odin line numbers are at `odin` `5076219`. Gungnir line numbers are at `gungnir` `8631647`.

### B-001: `.factory/` can be committed by an operator

- **Where:** `internal/run/run.go` (`Start`, `record`). Run records live in `<project>/.factory/`.
- **Problem:** `.factory/` sits untracked in the project umbrella. It holds ledgers, transcripts,
  locks and each exec node's `HOME` (`.factory/runs/<id>/home`, which collects toolchain caches).
  Odin's own commits use pathspecs, so Odin never adds it. An operator's `git add -A` in the project
  adds all of it.
- **Why it matters:** decision 19 has the operator push the tree. Ledgers and caches would leave the
  machine in an ordinary commit.
- **Fix:** at the first run, add `.factory/` to the project's `.git/info/exclude`. That file is local
  and is not a commit, so it is not a write to the operator's history. Test: after `Start`,
  `git check-ignore .factory/runs` succeeds in the project.
- **Status:** reasoned.

### B-002: commits onto a detached HEAD

- **Where:** `internal/remote/local.go` (`Create`), `internal/pointer/pointer.go` (`Move`).
- **Problem:** a sub-project checked out by `git submodule update` is on a detached HEAD. Leaf
  creation and pointer moves commit in that umbrella, on the detached HEAD.
- **Why it matters:** the operator's next `git submodule update` in the root checks out the recorded
  commit and orphans the commits Odin made.
- **Fix:** refuse, or warn loudly, when an umbrella that Odin commits to has no branch checked out.
- **Status:** reasoned.

### B-003: `Local.Create` can fail halfway and leave the project hard to recover

- **Where:** `internal/remote/local.go` (`Create`, the `submodule add` and `absorbgitdirs` steps, then
  `Save` and the commit).
- **Problem:** if a step after `submodule add` fails, the gitlink and `.gitmodules` stay staged in the
  project and `.git/modules/<path>` exists. A retry is refused ("exists"). Every pointer move is
  refused too ("staged changes Odin didn't make"). The error does not say how to undo it.
  `submodule add` also stages all of `.gitmodules`, so a person's unstaged edits to it are committed.
- **Fix:** on failure after `submodule add`, run `git rm --cached -f`, restore `.gitmodules`, and
  remove the module directory. At least, print those steps in the error.
- **Status:** reasoned.

### B-005: `Prepare` writes before it takes the project lock

- **Where:** `internal/run/run.go` (`Prepare` calls `findProject`, which calls `tree.Resolve`).
- **Problem:** `Resolve` runs `git submodule update --init` before `Start` takes the locks. The
  comment on `Prepare` says "It writes nothing". Two starts at once can collide on `index.lock`.
- **Fix:** move the checkouts after the locks are taken, or change the comment and accept the race.
- **Status:** reasoned. Phase 5a (2026-10-17) leaves `Prepare` as it was; still open. Phase 5b (2026-10-18) leaves it as it was too.

### B-006: a parent project's graph can bypass a sub-project's locks

- **Where:** `internal/run/run.go` (`LockFile`, `RunsLock`).
- **Problem:** lock names are keyed by the path from the project. A parent project's graph can name a
  leaf inside a sub-project (`repo: projects/sub/repos/app`). That run and a run in the sub-project
  use different `runs.lock`, `repo-*.lock` and pointer locks for the same leaf and umbrella.
- **Fix:** key the leaf and umbrella locks by the canonical git dir. Or refuse a repo path that
  crosses a child umbrella with its own `.factory/`.
- **Status:** reasoned. Phase 5a (2026-10-17) leaves the lock names as they were; still open. Phase 5b (2026-10-18) leaves them as they were too.

### B-007: submodule names are not validated

- **Where:** `internal/tree/tree.go` (`submodule`, where `name` comes from `.gitmodules`).
- **Problem:** Odin builds `GitDir` as `<parent git dir>/modules/<name>` from the name in
  `.gitmodules`. A name with `..` points outside `.git/modules`. Git itself refuses such names, but
  Odin uses the derived path directly.
- **Fix:** apply git's `check_submodule_name` rule before building the path.
- **Status:** reasoned.

### B-008: `ParseUmbrella` can accept a child inside a child

- **Where:** `schema/umbrella.go` in `gungnir` (the sorted-neighbour check in `ParseUmbrella`).
- **Problem:** the check compares each path only with the one before it in sorted order. The
  characters `-` and `.` sort before `/`. So `a` (umbrella), `a-b` and `a/b` parse without an error.
- **Fix:** compare each path with every earlier path, or sort by path segments. This is a `gungnir`
  change: it needs its own pull request, then a new pin in `odin`.
- **Status:** proved.

### B-009: `pointer.Move` turns the shrink guard off when `git show` fails

- **Where:** `internal/pointer/pointer.go` (`Move`, the `git show HEAD:<file>` call).
- **Problem:** the code ignores the error. A file that is new in the move has no previous rows, which
  is correct. But any other failure also reads as zero rows, so the guard passes.
- **Fix:** tell "the path is not in HEAD" apart from other errors, for example with
  `git cat-file -e HEAD:<file>`. Return the other errors.
- **Status:** reasoned.

### B-011: `doctor` reports a live run's half-written ledger line as an error

- **Where:** `internal/cli/doctor.go` (`ledger.Verify` at line 67 runs before the `run.Locked` check
  at line 71).
- **Problem:** while a run appends to its ledger, `doctor` can read a torn last line and print ERROR.
- **Why it is here:** it was a Phase 1 deferred minor. Phase 2 decision 16 did not list it.
- **Fix:** skip the verify, or print WARN instead, when `run.Locked(dir)` is true.
- **Status:** reasoned.

### B-013: `lock.Held` can miss a held lock on some filesystems

- **Where:** `internal/lock/lock.go` (`Held`).
- **Problem:** `/proc/locks` prints the superblock's device number. On btrfs, `stat` reports the
  subvolume's anonymous device, and overlayfs with `xino` has a similar mismatch. The ids then never
  match, and `Held` returns false for a held lock.
- **Effect:** `status` and `doctor` call a live run "interrupted; ygg resume". The resume is still
  refused by `flock`, so the only harm is a misleading line.
- **Fix:** match on the inode number alone, then confirm through the listed pid's `fdinfo` or fd
  links.
- **Status:** reasoned. Not reproduced on this machine.

### B-014: one engine test always waits five seconds

- **Where:** `internal/engine/engine_test.go` (`TestRunJSONRecordsTheRunningExecProcess`, the `peek`
  script).
- **Problem:** the wait loop looks for `../.factory/...`, but the command runs in `repos/app`, so the
  path is one level short. The loop never matches and sleeps its full five seconds. The `cat` that
  follows uses the right path, so the test still checks the right file.
- **Fix:** change `../.factory` to `../../.factory` in the wait loop.
- **Status:** proved.

Source of items B-015 to B-031: the final review of Phase 3 (2026-10-16), one fresh Opus reviewer over `gungnir` `8631647..768edab`, `havamal` `0940ffe..e7b4e47`, `gleipnir` `968aee0..7653026` and `odin` `5076219..e10a881`. It found one Critical and five Important issues, all fixed before merge; these are the Minor ones, plus two follow-ups the fixer noted (B-030, B-031). Line numbers are not recorded: search by name.

### B-022: opencode may download unpinned language servers

- **Where:** `gleipnir/opencode/opencode.go`.
- **Problem:** `OPENCODE_DISABLE_LSP_DOWNLOAD` is not set, so opencode can fetch language servers through an allowed registry.
- **Fix:** Set it. Test: `TestTheOpencodeSessionDisablesLSPDownloads`.
- **Status:** reasoned.

### B-023: the factory layer does not pin npm's transitive dependencies or apt packages

- **Where:** `gleipnir/sandbox/images.go, assets/Containerfile`.
- **Problem:** The image tag claims to hash every input, but those inputs are not pinned.
- **Fix:** Pin them (lockfile, snapshot repos). Test: `TestTheFactoryLayerPinsEveryPackage`.
- **Status:** reasoned.

### B-024: IPv6 is never opened and a missing `ip6tables` is skipped

- **Where:** `gleipnir/sandbox/assets/egress.sh`.
- **Problem:** Decision 5 says IPv4 and IPv6; a missing `ip6tables` should fail closed.
- **Fix:** Fail closed without `ip6tables`; open IPv6 for listed hosts. Test: `TestEgressFailsWithoutIp6tables`.
- **Status:** reasoned.

### B-025: DNS and shared-CDN addresses leave exfiltration channels (accepted risk)

- **Where:** `gleipnir/sandbox/assets/egress.sh`.
- **Problem:** DNS to the resolver and 443 to shared CDN addresses can carry data out.
- **Fix:** Record as an accepted risk of decision 5, or tighten with a DNS allowlist.
- **Status:** reasoned. Phase 5b (2026-10-18): the work container's DNS is now answered by the firewall's
  sidecar (dnsmasq) from the allowed hosts and the services, and nothing else. This closes the channel to the
  container's own resolver. Two gaps remain, from Phase 5b's final review: `server=/<service>/` forwards a
  service name's whole subtree to the podman resolver (M-3), and an address refresh leaves the old addresses
  answerable for a moment (M-2; see B-048).

### B-026: `CheckEvals` trusts the recorded gain and pass flag

- **Where:** `havamal/eval.go`.
- **Problem:** It does not recompute them from the arm counts.
- **Fix:** Recompute. Test: `TestCheckEvalsRecomputesTheGain`.
- **Status:** reasoned.

### B-027: an unreadable directory in a leaf wedges checkpoint and resume

- **Where:** `odin/internal/leaf/leaf.go`.
- **Problem:** `checkNested` aborts with a plain error instead of a policy stop.
- **Fix:** Return a policy violation. Test: `TestAnUnreadableDirectoryInTheLeafIsAPolicyViolation`.
- **Status:** reasoned.

### B-029: the escape test accepts ExitStopped

- **Where:** `odin/internal/cli/sandbox_e2e_test.go`.
- **Problem:** The hostile `devcontainer.json` may never reach `main`, and the `features.json` probe checks a path the agent could not reach anyway.
- **Fix:** Tighten `TestSandboxEscapes`: assert the merge landed and check probe 5's output.
- **Status:** reasoned.

### B-030: an inline `gitleaks:allow` comment hides a finding

- **Where:** `gleipnir/scan`.
- **Problem:** gitleaks 8.30.1 has no flag to turn the comment off.
- **Fix:** Check for the comment in the file list, or move to a gitleaks version with a switch.
- **Status:** reasoned.

### B-031: `/tmp` and `/go` survive between commands

- **Where:** `gleipnir/sandbox`.
- **Problem:** Only HOME and the XDG folders are emptied before each command (final review I4).
- **Fix:** Empty them too, or mount them as tmpfs.
- **Status:** reasoned.

### B-034: minor findings of Phase 4's final review

- **Where:** the list is in `.superpowers/sdd/tasks-2026-10-16-yggdrasil-v0-phase-4/final-review/review.md`
  (M1 to M10); it is kept there until the founder consolidates the ledgers.
- **Problem:** M1 `run.json` saved late after `Spend`; M2 a result that fails `Validate` counts zero usage;
  M3 a session with no turns left gets no turn bound; M4 a cut-short journal line merges with the next append;
  M5 a severity downgrade lets a loop pass without proof; M6 approving a read-only violation keeps the ignored
  file; M7 a check's log and a gate file can be overwritten; M8 `Tidy` resets to HEAD, not to the checkpoint;
  M9 `Retrier.Do` treats a failed `infra` result with no error as a success; M10 the day's dollar cap counts
  subscription estimates.
- **Fix:** each finding's Fix line in that file.
- **Status:** reasoned. M3 and M5 are fixed (the cleanup before Phase 5): M3 a session the caps leave no
  turns for doesn't start, [odin#10](https://github.com/ouroboric-dev/odin/pull/10); M5 an open finding
  keeps its highest severity, [jormungandr#6](https://github.com/ouroboric-dev/jormungandr/pull/6). M1, M2,
  M4 and M6 to M10 are open.

Source of items B-035 to B-039: the
[Asgard v0 design doc §10](../1-product/design/2026-10-17-asgard-v0-design.md#10-what-yggdrasil-needs-later)
(accepted 2026-10-17). They are not review findings: they are what Yggdrasil must support before the
`kickstart` graph (named Ginnungagap until 2026-10-18) can run on Odin. None is Yggdrasil v0 work. Pick them up with the Asgard realm's
graph, or earlier when a phase touches the code they name.

### B-037: gate nodes assume an operator at a terminal

- **Where:** `odin` gate nodes, `ygg approve` and `ygg reject`.
- **Problem:** In the Asgard realm the founder approves direction (`charter`, `brand`, readiness), and
  the founder may never use a terminal. The design doc's v0 answer is a merge of a pull request in the
  GitHub web page from the founder's own account.
- **Fix:** Let a gate be approved by a recorded action outside the CLI, such as a merged pull request,
  and record who approved it in the ledger.
- **Status:** requirement. Phase 5a (2026-10-17) still stops at a gate for an operator at a terminal; open
  (Phase 5b/5c or later). Phase 5b (2026-10-18) adds no change here.

### B-039: the factory runs on WSL2 only

- **Where:** `gleipnir/sandbox` (the Podman socket and the bind-mount path), `ygg doctor`.
- **Problem:** The photographer may run the factory on a shared MacBook with Podman. Yggdrasil v0
  targets WSL2, with the instance tree bind-mounted under `/mnt/wsl`.
- **Fix:** Support the Podman machine on macOS: its socket, its mount paths, and `ygg doctor` checks.
- **Status:** requirement. Phase 5a (2026-10-17) still runs on WSL2 only; open (Phase 5b/5c or later). Phase 5b (2026-10-18) adds no change here.

### B-040: admin actions on repos need the founder at a computer

- **Where:** `ouroboric/scripts` (`create-repo.sh`, `setup-repo.sh`), `ouroboric/.github/workflows`, the
  pr-bot's permissions.
- **Problem:** Creating and renaming a repo needs an admin token that the founder types into a terminal
  (`create-repo.sh`, `setup-repo.sh`). From the phone the founder can't run them, and the agents must never
  hold Administration rights: the same permission changes and deletes rulesets, including the rule that a
  push needs someone else's approval.
- **Fix (decided 2026-10-17, variant A):** a `workflow_dispatch` workflow in `ouroboric` that creates a repo
  (`create-repo.sh`, then `setup-repo.sh`), renames one, or adds one to the pr-bot, and does nothing else (no
  delete, no weaker ruleset). Its admin credential (a small separate GitHub App with Administration write,
  so it does not expire) is a secret of an environment that only `main` may use and that names the founder
  as required reviewer. The pr-bot gets `Actions: write` on `ouroboric` only, so an agent starts a run and
  the founder approves it with one tap in GitHub mobile. The founder adds the workflow file (the bot can't
  push workflows); the script changes go in an `ouroboric` PR with tests.
- **Update (2026-10-18, change `repo-bootstrap`):** the workflow runs `new-repo.sh --org ouroboric-dev`,
  which replaces `create-repo.sh` then `setup-repo.sh`. The App also needs Contents and Workflows write,
  because the first push holds `.github/workflows/lint.yml`.
- **Status:** requirement (the founder follows up later).

Source of item B-041: the final review of Phase 5a (2026-10-17), one fresh Opus reviewer over `gungnir`,
`gleipnir`, `jormungandr` and `odin` on the Phase 5a branches, and a scoped re-review of its fix wave. The
review found one Critical and six Important findings; all were fixed before merge. The Minor findings are
left. The two reports are in the SDD workspace (`final-review/review.md` and `re-review.md`).

### B-041: minor findings of Phase 5a's final review

- **Where:** as listed; `odin` is `internal/...`, `gungnir` is `schema/...`, `gleipnir` is `sandbox/...`.
- **Problem and fix, one line each (all Minor; M-1 to M-12 are from the review, N-1 to N-6 from the re-review):**
  - M-5 a `publish` target at or under a leaf writes into the leaf before the umbrella's `git add` fails: refuse it at prepare.
  - M-6 `run/sandbox.go` keys a scratch sandbox `scratch/<node>`, which can also be a leaf path: use a key a repo path cannot be. Phase 5b adds the snapshot sandbox's `snapshot/<node>` key, which has the same problem: fix both.
  - M-9 `engine/returns.go` logs `node_returned` before `run.json` is saved: save first, or tolerate the duplicate on resume.
  - M-10 `plan/expand.go`: an expanded id that clashes with a graph node id fails the foreach node instead of sending the plan back: check it in the tasks node.
  - M-11 (unverified) `cli/cli.go` (`blockedTasks`) prints a task's `Why` to the terminal as is: strip control characters.
  - M-12 `schema/tasks.go` recognises only backtick fences, so a heading inside a `~~~` fence reads as a task. **Moot
    (2026-10-25):** since the typed-boundaries change no odin code calls `ParseTasks`; Odin takes the tasks from the
    plan's typed output (B-176).
  - N-2 `run.Unexpand` leaves state keyed by the old task node ids: a new plan that reuses a task id inherits it (for example, a node that spent its returns).
  - N-3 test gaps: the I-1 test would also pass if `main` were reset to the run's base; gleipnir's render passes every test if it stops calling `literalEnv`; no test covers an Odin failure on the pointer path or a Tidy failure not being sent back.
  - N-4 if a task's pointer has moved and a later loop of the same task gives up, `mainBack` moves `main` below the commit the umbrella points at (the current graph shapes cannot do it).
  - N-6 (before Phase 5a) compose still expands `$` in rendered volume paths and labels.
  - M-13 (from the pre-5b cleanup's review) a `run.json` written before `new_leaves` existed loads with an empty record: a leaf an older run created before a crash never gets its template, and the run can still finish `done`. Bump the `run.json` schema or fail the resume.
  - M-14 a `new_leaves` entry stays after a failed create and could send the template into a repository someone later puts at that path: drop the entry when the create fails.
  - M-15 `engine/publish.go` leaves the `<scratch>/.publish` staging folder after the scan: remove it.
  - M-16 (defence in depth) `os.OpenRoot` follows a symlink at `out/` itself and links between folders inside the root if something swaps them while Odin reads; the driver kills every process after each exec today, so nothing can. It becomes Important if a later phase leaves a process running.
- **Status:** reasoned (M-11 unverified).

Source of items B-042 to B-047: the Phase 5b plan (2026-10-17), where each was left out on purpose.

### B-042: the docs rung has no Vale prose rules

- **Problem:** the docs rung checks structure and links but not prose style.
- **Fix:** add Vale with the factory's rules to `docs.sh` in both realms. **Status:** requirement.

### B-043: the scripts both realms copy

- **Problem:** `helheim-go` and `midgard-react` each hold a copy of `docs.sh` and other shared scripts, and they drift.
- **Fix:** one home for them (a realm both depend on, or a vendored directory with a drift check). **Status:** requirement.
- **Interim fix (2026-10-18):** helheim-go's copy is the source. midgard-react's `docs.sh` is the same file byte
  for byte (midgard-react #9), and `check-repos.sh --check shared` fails when a realm's copy differs (ouroboric #48).
  The readiness assessments of 2026-10-18 find RR-09 met in both realms.
- **Not run in CI (2026-10-19):** nothing runs `check-repos.sh --check shared` on a schedule or on a change. See
  [B-068](#b-068-nothing-in-ci-runs-check-repossh---check-shared).
- **Full fix:** Ginnungagap's shared base stage (Ginnungagap design §7). Every realm's Containerfile starts from
  it, so the shared check scripts have one source. **Status:** narrowed to the full fix.

### B-044: packages in the stack images are not pinned

- **Problem:** the images pin their bases and downloads but install apt packages (and Chromium through
  `playwright install --with-deps`, with no hash) at whatever version the mirror serves.
- **Fix:** pin apt packages by version, and the browser download by hash. **Status:** requirement.
- **Readiness (2026-10-18):** this is midgard-react RR-14 (`partial`). The web stage installs `ca-certificates`,
  `curl` and `git` with `apt-get` at the mirror's version, and `playwright install --with-deps chromium` adds
  Chromium's system libraries the same way. `npm install -g` names exact versions of Prism and Playwright, but
  their own dependencies have no lock file. The realm's own CI (`.github/workflows/ci.yml`, step `apt`) installs
  six packages with `apt-get` at the mirror's version too. helheim-go's stack installs no packages: RR-14 is
  `met` there.

### B-045: TypeScript is held at 5.9 by `openapi-typescript`

- **Problem:** `openapi-typescript` 7 asks for TypeScript 5, so the web template cannot move to 6.
- **Fix:** move when `openapi-typescript` supports it. **Status:** requirement.

### B-046: no initializer agent customizes a leaf's `AGENTS.md`

- **Problem:** a new leaf starts with the template's `AGENTS.md` and only the first task may change it.
- **Fix:** an initializer agent in the realm's graph. **Status:** requirement.

### B-047: an implementer cannot read the project's design documents

- **Problem:** a task states what it needs, and the design documents live outside the leaf.
- **Fix:** a way for a task to name the documents it needs and have them copied into the scratch input. **Status:** requirement.
- **Note (2026-10-19):** Phase 5c did not change this. The real-agent run (v0-H17) is the place to watch it: see
  whether an implementer of the smoke task misses a document the brief cites.

Source of item B-048: the final review of Phase 5b (2026-10-18), one fresh Opus reviewer over the six repos and
two scoped re-reviews of its fix wave. The review found 2 Critical and 6 Important findings. The Critical ones
and the Important ones were fixed before merge (helheim-go #3, midgard-react #7, odin #14). The reports are in the
SDD workspace (`final-review/review.md`, `re-review.md`, `re-review2.md`).

### B-048: config protection is a path list, and minors of Phase 5b's final review

- **Where:** as listed; `odin` is `internal/...`, `gleipnir` is `sandbox/...`.
- **Problem and fix, one line each:**
  - The parked Important finding (config protection is a path list) is B-049.
  - **Fixed (odin #15, 2026-10-18).** M-1 `run/sandbox.go`: the snapshot takes each other leaf at its working copy's `HEAD`, not the commit the
    umbrella records, and skips a leaf that is not checked out silently: use the gitlink, refuse an absent leaf.
  - M-2 `egress.sh`: on a refresh, old addresses leave the rules before dnsmasq gets the HUP: keep both for a cycle.
  - M-3 `egress.sh`: `server=/<service>/` forwards a service name's subtree to the podman resolver: write the
    resolved addresses into the hosts file and drop the `server=` lines.
  - M-4 `sandbox/stackbuild.go`: the Containerfile parser does not know `# escape=` or heredocs, so an unpinned
    `FROM` can hide: refuse parser directives and `<<`.
  - M-5 `engine/conformance.go`: `os.OpenRoot` follows a symlinked `out`: open the root at the scratch dir.
  - M-6 `web-tdd.sh`: only `.ts`/`.tsx` under `src/` count as code: count `.js`, `.jsx`, `.mjs` and code outside `src/`.
  - M-7 see B-044 (Chromium download with no hash).
  - M-8 `ponytail-review/SKILL.md`: a `shortcut:` comment the task's own diff adds turns a finding into a
    decision: say in `reviewer-simplicity.md` that it does not count.
  - M-9 `accept-e2e.sh` reports an oasdiff parse error as a broken contract; `web-e2e.sh` runs `mktemp -d`
    before the busy-port check and leaks the folder; a `snapshot/<node>` sandbox keeps its Postgres and
    SeaweedFS up until `Advance` returns, and the database's state carries over between attempts.
  - Residual (re-review 2): the scripts honour a `YGG_CHECKS_PATH` override that the engine never sets; keep it
    out of the images or drop it once the stubs have another seam.
- **Status:** reasoned.

### B-049: the check ladder protects its lint and build configs by a list of paths, which is incomplete

- **Where:** `helheim-go/devcontainer/checks/go-static.sh`, `go-tdd.sh` and `.golangci.yml`;
  `midgard-react/devcontainer/checks/web-protected.sh`. Found by Phase 5b's final review (2026-10-18), parked
  after two fix rounds (`final-review/re-review.md`, `re-review2.md` in the SDD workspace).
- **Problem:** the agent can edit the config files the ladder reads, and the checks refuse changes to a list of
  paths. The list is incomplete: a Go config replaced by a symlink, or hidden by `.gitignore`, passes; ESLint 10
  obeys an added `src/eslint.config.js`; a handwritten `internal/store/querier.go` with a forged sqlc header
  gets no test, lint or sqlc check (the lint path list skips it).
- **Why it matters:** rung 1 (and the TDD check) can be turned green by an agent that tampers with its own
  config. The reviewers still read the diff, which is the only net left.
- **Fix:** run the linters with configs baked into `/opt/ygg/checks`, where the agent cannot write, and pass them
  explicitly (`golangci-lint --config`, `eslint --no-config-lookup -c`, and so on); recompute sqlc's output path
  from the generator (`sqlc diff`) instead of a path list. Test: each of the three bypasses above fails its rung.
- **Status:** fixed (helheim-go #4, midgard-react #8, 2026-10-18). Each ladder now uses the lint and build configs
  baked into `/opt/ygg/checks/config` and passes them explicitly; the template copies are pinned to them by a test.
  helheim-go decides what sqlc owns by regenerating from the base commit's `sqlc.yaml` (`sqlc-owned.sh`) and
  comparing bytes. Open consequence: in midgard-react an edit to a tool config is now ignored, not refused, and the
  template's `AGENTS.md` does not say so. Not run: the image build and `web-e2e.sh`/`accept-e2e.sh` end to end.
  (Was: proved, the re-reviewer reproduced the symlink, `.gitignore` and `src/eslint.config.js` cases.)

Source of items B-050 and B-051: the founder's runs v0-H14 and v0-H15 on a real engine (2026-10-18).

### B-050: a realm is loaded from its working folder, so ignored build output breaks the run

- **Where:** `odin/internal/realm/realm.go` (the loader that refuses a symlink in a realm), `midgard-react/templates/web`.
- **Problem:** the loader reads whatever is in the realm's folder. `npm ci` in a template leaves `node_modules`
  (242 MB, full of `.bin` symlinks) and `dist`, both git-ignored. v0-H15 stopped at once: `…/templates/web/node_modules/.bin/acorn is a symlink; a realm holds its own files and folders`.
  Anyone who builds a template in place breaks every run until they clean up by hand.
- **Fix:** load a realm from its committed files (`git ls-tree` and `git cat-file`, as the snapshot export does)
  when the realm folder is a git repository, so ignored and untracked files are not part of it; keep the symlink
  refusal for the committed files. Test: a realm folder with an ignored `node_modules/.bin/x` symlink loads, and a committed symlink is still refused.
  Until then, the tests of a template must build in a copy (v0-T225's build test does; the in-place `vitest` runs of v0-T224 did not).
- **Status:** fixed (odin #15, 2026-10-18). A realm folder that is a git repository is hashed from `HEAD`; a
  committed symlink is still refused. Added with it: a tracked file that differs from `HEAD` is refused, because a
  run reads the folder but the hash is of the commit. Not tested: a realm that is a submodule (`.git` is a file).
  (Was: proved, v0-H15 stopped on it.)

### B-051: the first `devcontainer up` of a run hangs about half the time, cause unknown

- **Where:** `gleipnir/sandbox/driver.go` (`Up`), the devcontainer CLI 0.89.0 on rootless Podman 5.7.1, WSL2.
- **Problem:** `devcontainer up` hangs after `podman compose up -d` has started the containers, until
  `UpTimeout` kills it. First seen in the sandbox spike (item 1: "the next `devcontainer up` succeeded in
  seconds"). In v0-H14 `TestSandboxBuildsARealmsStackAndStartsALeafOnIt` hung in at least 5 of 9 runs; the other two engine
  tests, which start later in the same process, never did. Gleipnir #10 limits the damage (an attempt gets two
  minutes, then `Down` and one retry; the retried run passed).
- **What was observed at a hang:** both containers were `Up`, and the engine's event log held both `start`
  events, but the `podman events --filter event=start` process the CLI had started was still waiting
  (`futex_do_wait`) and the CLI sat in `epoll_wait`, using no CPU. No memory pressure (8 GB free, PSI 0), no OOM kill; WSL2 distros share one VM, so the
  machine's "2 GB" setting is not a limit. Twenty trials of starting `podman events` and a container together
  missed no event, so a plain subscribe race is not it.
- **Not known:** whether the CLI does not read the events or podman does not write them (the bytes-written
  probe was armed after the hang). Next step: catch a hang with `/proc/<pid>/io` (`wchar`) of the events process
  and the unread bytes of its stdout pipe, and try a newer devcontainer CLI or `--docker-compose-path` with `podman compose` itself.
- **What the CLI does (read from the 0.89.0 source, 2026-10-18):** `devcontainer up` starts
  `podman events --format json --filter event=start` before the compose build, then waits for one `start` event
  whose container carries the compose project and service labels (the labels come from the event's
  `Actor.Attributes`, or from an inspect of the container). Nothing else ends that wait: if the event is not
  delivered or not matched, the CLI waits until `UpTimeout`.
- **Session of 2026-10-18 (time-box of two hours, used about 1.5):** `ouroboric/scripts/ygg-events-watch.sh`
  (ouroboric #44) samples the events process from before the run. 23 trials of `TestSandboxBuildsARealmsStackAndStartsALeafOnIt`:
  one hang (trial 1 of the first batch, 140 s: the 120 s wait, `Down`, a retry that took 2 s), 22 passes of about 15 s.
  - At the hang the events process sat in `futex_do_wait` for 118 s with `unread=0` (nothing waiting in its stdout).
    So the CLI had left no bytes unread: either podman delivered nothing, or the CLI read the lines and did not
    accept them (not matched, or an inspect that threw: its `catch` only calls `console.error`). `/proc/PID/io` does not
    exist on this kernel, so `wchar` could not tell the two apart.
  - Ruled out: a plain subscribe race (earlier, 20 trials); an engine that was idle for 15 min (one cold trial: 16 s);
    an events stream that was idle for 13 min before the next container start (an independent subscriber got both
    `start` events 5 s after the trial began).
  - The rate was about 1 in 23 here, against about 5 in 9 in v0-H14. What differed in H14 is not known; the hang may
    need the full run of the three engine tests, or a first build of the images.
- **Next step:** catch another hang with a second, independent subscriber running (`podman events` with a time
  stamp per line, as in this session) so that its log shows whether podman delivered the events; run the CLI with
  `--log-level trace` (it then logs `startEventSeen#data`); try a newer devcontainer CLI. Try the first run after
  building the images, and the three engine tests together.
- **Status:** proved (a hang, not its cause); not reproduced at the H14 rate on 2026-10-18. The retry of gleipnir #10
  still limits it to a two-minute delay.

Source of items B-052 to B-054: the base-CI rollout ([change](changes/2026-10-18-base-ci-rollout/proposal.md)),
its tooling review and its final steps (2026-10-18). Lines are at `ouroboric` `7508c77`.

### B-052: a global git URL rewrite can send the repo scripts' pushes over SSH, around the token

- **Where:** `ouroboric/scripts/new-repo.sh` (the credential-helper push), `ouroboric/scripts/as-bot.sh`, and
  `ouroboric/scripts/rollout-ci.sh` (`cred_git`).
- **Problem:** the founder's global git config has `url.git@github.com:.insteadOf https://github.com/`. A script
  that pushes to `https://github.com/…` with the token in a credential helper then goes over SSH with whatever key
  ssh-agent holds, and may prompt for a passphrase on `/dev/tty`, which `exec </dev/null` does not stop.
  - `rollout-ci.sh` overrides `insteadOf` for its org (`-c url.$GIT/$RC_ORG/.insteadOf=$GIT/$RC_ORG/`), so its
    pushes keep to the token. It does not override `pushInsteadOf`, which git applies to push URLs first.
  - `new-repo.sh` overrides neither. `as-bot.sh` overrides `insteadOf` but not `pushInsteadOf`.
- **Fix:** give every git call that carries the token both overrides for the org's base URL (`insteadOf` and
  `pushInsteadOf`), in one shared helper if the scripts can share it. Test: a `GIT_CONFIG_GLOBAL` that rewrites the
  base URL, once with `insteadOf` and once with `pushInsteadOf`, to a wrong path; the push must still land in the
  right bare repo. `rollout-ci.test.sh` has the `insteadOf` case to copy.
- **Status:** proved for `insteadOf` (the tooling review: `git ls-remote --get-url` returned the `git@` URL on the
  founder's machine). Reasoned for `pushInsteadOf`, which no config uses today.

### B-053: `md-same-text.py` copies the plan tools' fence pattern, and nothing catches a drift

- **Where:** `ouroboric/scripts/md-same-text.py` (the copy of the fence regex) and `ouroboric/scripts/plan-blocks.py:16`.
- **Problem:** md-same-text proves a Markdown change is formatting only. For plan code, it compares blocks as the plan
  tools find them, with a copy of their regex (`` ^(`{3,4})(\w*)\n(.*?)\n\1$ ``). The copy is needed because
  `plan-blocks.py` has a hyphen and cannot be imported. If one of the two changes alone, md-same-text checks blocks the
  plan tools do not see, and a change to plan code can pass as formatting, which is the gap the rollout found once.
  Also untested: that a bare plan fence given `text` (the one allowed info change) still reads `same`.
- **Fix:** a test in `md-same-text.test.sh` that the pattern in both files is the same string; or move the pattern
  into a module both import (`plan_fence.py`). Add the `text` case for a plan-style block.
- **Status:** reasoned (the follow-up's review, ouroboric #53).

### B-054: `huldra` has no base CI

- **Where:** the private repo `huldra` (the hidden benchmark suite).
- **Problem:** the rollout covered the ten public non-realm repos. Agents must never read `huldra`, so it was left out,
  and it still has only the gitleaks pre-commit hook, with no `lint` check and nothing required.
- **Fix (founder only):** in a clone, on a branch, run `scripts/add-ci.sh --org ouroboric-dev --ci reuse,markdown,shell,actions,yaml --upgrade .`
  and fix what the hooks flag. Push the branch and open the pull request with the founder's own token, not with
  `rollout-ci.sh push`: that opens pull requests as the pr-bot, which must never have access to `huldra`. After the
  merge, run `scripts/rollout-ci.sh --org ouroboric-dev protect huldra`, which uses the founder's token only.
- **Status:** open, by design.

Source of items B-055 to B-062: the realm readiness assessments of 2026-10-18 (`readiness/2026-10-18-*.md`),
over `helheim-go` `60731f6`, `midgard-react` `26ca85e` and `asgard` `3e614b4`. Each item names the realm and the
checklist item ([realm-readiness.md](realm-readiness.md)).

### B-056: the leaf templates carry no "Built with Ouroboric" notice

- **Where:** `helheim-go/templates/api`, `midgard-react/templates/web`. Readiness: helheim-go and midgard-react,
  RR-18.
- **Problem:** each template has the MIT `LICENSE`, but no file carries the notice that the
  [licence map](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/1-company/legal/README.md) promises:
  "Templates include a 'Built with Ouroboric' notice by default". `grep -ri 'built with ouroboric'` finds it in
  neither template.
- **Fix:** add the notice where a product shows it (for example the template's `README.md` or the web app's
  footer), and a template test that finds it. **Status:** proved (the grep).

### B-057: helheim-go's own CI skips the tests that need sqlc and golangci-lint

- **Where:** `helheim-go/.github/workflows/ci.yml` (the plain `golang` image). Readiness: helheim-go, RR-04.
- **Problem:** five tests of the check ladder skip in CI, because the image has neither tool:
  `TestTDDExemptsOnlyWhatSqlcGeneratesAndCountsItsSQLAsCode`, `TestSqlcOwnedListsOnlyFilesThatAreByteForByteWhatSqlcGenerates`,
  `TestStaticLintsWithTheBakedConfigAndSkipsOnlyVerifiedSqlcOutput`, `TestStaticLintsWhatTheLeafTriedToHide` and
  `TestTheUnchangedTemplatePassesStaticAndTDDAndItsSqlcOutputIsOwned`. The run on `main` (39166450363) shows
  `--- SKIP` for each. They pass on a machine with sqlc 1.31.1 and golangci-lint 2.14.0, the stack's pins.
- **Why it matters:** these tests guard B-049's fix (the sqlc and lint bypasses). The required check `test` passes
  without them, so a change that breaks that fix can merge.
- **Fix:** run the realm CI in the built stack image, or install sqlc and golangci-lint at the stack's pins and
  hashes in the job. Then make the five tests fail, not skip, when `YGG_REQUIRE_TEMPLATES` (or a new variable) is
  set. **Status:** proved (the CI log).
- **Amended (2026-10-19, the realm-readiness final review):** one of the five, `TestTheUnchangedTemplatePassesStaticAndTDDAndItsSqlcOutputIsOwned`,
  is a template test (`-run Template` matches it). It skips in CI through `needTools` (`checks_test.go`), which
  ignores `YGG_REQUIRE_TEMPLATES`. So the change's delta §9.4 ("the template tests MUST NOT skip") is not met in
  helheim-go until this item lands. Also, helheim-go's `docs/architecture.md` does not say that five tests skip in
  CI: it says only that `YGG_REQUIRE_TEMPLATES` makes the template tests fail instead of skipping. Say it there.

### B-058: helheim-go's product CI has no SeaweedFS, and its test does not check the steps

- **Where:** `helheim-go/templates/api/.github/workflows/ci.yml`, `helheim-go/ci_test.go` (`TestTemplateCI`).
  Readiness: helheim-go, RR-18.
- **Problem and fix, one line each:**
  - The pack gives the leaf Postgres and SeaweedFS. The product CI starts only Postgres, because a GitHub service
    container cannot take SeaweedFS's `command`. Today's template has no S3 test, so nothing fails yet. A product
    that adds S3 integration tests fails in CI. Fix: start SeaweedFS in a step (`docker run` with the pinned digest
    and its command), or say in the template's `AGENTS.md` that S3 tests stay out of the product CI.
  - `TestTemplateCI` checks the image, the services, the pins and the permissions, but not the step commands.
    midgard-react's test checks each `run:` line. Inside the realm, `templates/api/.github/` is not under rung 1, so
    the test is the only guard: a change that drops the lint or the integration step passes. Fix: check each step's
    command, as midgard-react's test does.
  - **Widened (2026-10-19, the realm-readiness final review):** align `TestTemplateCI` with midgard-react's test in
    these gaps:
    - It does not read govulncheck's version from the Containerfile (the Containerfile pins `v1.8.0`, and the
      template's `ci.yml` repeats it).
    - The Postgres env and `YGG_DATABASE_URL` are literals checked with `strings.Contains`. Read them as whole lines
      from `pack.yaml` and `go-integration.sh`.
    - The `uses:` regex misses `-   uses:` (more than one space after the dash), and the pin regex is not anchored
      to the value.
    - It checks no triggers, no `timeout-minutes` and no step commands.
    - The hash is not tied to the `sha256sum -c` line.
- **Status:** reasoned.

### B-059: two base images were pinned when they were less than two weeks old, and no check reads an image's age

- **Where:** `midgard-react/devcontainer/Containerfile` and both realms' CI (`node@sha256:efd0ab57…`);
  `helheim-go` and `midgard-react` (`golang:1.26.9-bookworm@sha256:d9c68c2c…`). Readiness: midgard-react, RR-13.
- **Problem:** the registry gives the Node image's creation time as 2026-10-06. Phase 3's plan (2026-10-16) took
  it from spike B and says it was more than two weeks old when pinned. It was at most 10 days old then, and 11 days
  old when midgard-react pinned it on 2026-10-17. The Go image was made on 2026-10-08 and pinned at 9 days old, under the founder's waiver (Phase 5b
  plan, decision 12), because 1.26.9 fixes standard-library vulnerabilities. Both are older than two weeks from
  2026-10-22. The checklist asks for each digest's age, and no script reads it: the assessment read the image
  config from the registry by hand.
- **Amended (2026-10-19):** the Node digest was first pinned in the sandbox spike
  (`docs/5-research/2026-10-12-sandbox-spike.md`, the `FROM` line at about line 489), at about 6 days old, not in
  Phase 3.
- **Fix:** a script in `ouroboric/scripts`, with a test, that prints each digest's creation time from its registry
  and fails under two weeks unless a waiver is named. RR-13 then runs it. **Status:** proved (the registry's
  creation times).

### B-060: asgard is not a realm leaf yet

- **Where:** the `asgard` repo, `yggdrasil/.gitmodules`, `ouroboric/scripts/check-repos.sh` (the lists).
  Readiness: asgard, RR-04, RR-05, RR-07, RR-08, RR-10 and RR-22.
- **Problem:** asgard is still a product umbrella. It has no `pack.yaml` (RR-08, RR-22) and no `ci.yml` (RR-04).
  Its `AGENTS.md` has its own invariants and links the company's, not the `yggdrasil` umbrella's (RR-05: the agents
  check passes because `check-repos.sh` lists asgard as an umbrella). It holds a charter in `docs/1-product/` and
  has no `docs/architecture.md` (RR-07). It is not a submodule of the umbrella (RR-10).
- **Why it is so:** this is the plan, not drift. The Asgard v0 design (§5.2) makes asgard a leaf and waits to wire
  it in until Yggdrasil v0 ships. Asgard v0 (roadmap step 2) builds the pack, with no stack and document checks.
- **Fix:** in Asgard v0, the pack and a `ci.yml` with a job `test`; the leaf layout of the docs standard; an
  `AGENTS.md` that links the `yggdrasil` invariants (decide where Asgard's three principles go, because a leaf must
  not define its own); a decision whether its document checks use the shared `docs.sh` (then asgard joins
  `REALMS` in `check-repos.sh`, and RR-09 applies); then the wiring pull request (submodule, and asgard moved to
  `LEAVES` in `check-repos.sh`). **Status:** requirement.

### B-061: since odin #15, the first task's acceptance run sees the other new leaf without its template

- **Where:** `odin/internal/engine/init.go` (`initLeaf`, `mainToTemplate`), `odin/internal/run/sandbox.go`
  (`snapshotSources`, `recordedCommit`). Readiness: helheim-go and midgard-react, RR-21.
- **Problem:** `initLeaf` creates a leaf with its first commit (the pack's `first_commit`, here only `LICENSE`),
  and the project's umbrella records that commit. Then it commits the template and moves the leaf's `main` to it,
  but the umbrella's gitlink stays on the first commit. Since odin #15 (B-048 M-1), a snapshot takes each other leaf at its
  gitlink. So the acceptance run of the first task's pointer move sees the other leaf as `LICENSE` alone.
- **Proved:** the content smoke run (v0-H15's mode) at odin `6829cfb`, gleipnir `f362ea2`, helheim-go `60731f6` and
  midgard-react `26ca85e`, on 2026-10-18. Task 1 (the API leaf) passed its loop and its landing. Its pointer move
  failed: `accept: the web leaf has no repos/web/contracts/api.openapi.yaml`. The snapshot's `repos/web` held only
  `LICENSE`, and the umbrella's gitlink for `repos/web` was the first commit, `454b811`. The run gave up both tasks
  (exit 5).
- **Control (v0-H15):** v0-H15 ran on 2026-10-18 at 09:37 UTC, before odin #15 (`6829cfb`) merged at 11:28 UTC.
  In its project (`~/ygg-it/content/smoke-realms-20261018-113734`), `repos/web` was also recorded at its first
  commit (`d2a944d`) when `version-t1-move` ran, and that move's `accept` passed (exit 0). So the change is odin
  #15's, not the realms'.
- **Why it matters:** it fails any run whose first pointer move runs an acceptance check that reads another new
  leaf. The client gallery's order is such a run: the API task is first, and midgard-react's `accept-e2e.sh` reads
  the web leaf beside the API leaf. **It blocks real runs of the gallery, and Phase 5c's real runs, until it is
  fixed.**
- **Fix:** when `initLeaf` moves `main` to the template, move the umbrella's gitlink to it too; or let the snapshot
  take a leaf that this run created, and that has had no pointer move yet, at its `main`. Test: the content smoke
  run passes, and a unit test of `snapshotSources` on a new leaf finds its template. **Status:** proved.

### B-062: the build realms' packs give no reason for each egress host

- **Where:** `helheim-go/pack.yaml` and `midgard-react/pack.yaml` (`sandbox.egress`). Readiness: helheim-go and
  midgard-react, RR-19.
- **Problem:** each pack lists its egress hosts and nothing else. The reason for each host is only in the check
  scripts that use it, so a person who reviews the list, or a later change to it, must find the reasons again.
  The founder judged both lists minimal (2026-10-19).
- **Fix:** a reason per host. Gungnir's schema (`schema/pack.go` at `cb1dc0e`) has `egress` as a plain list of host
  names, and it decodes a pack with `KnownFields(true)`, so a reason field would be refused. Write each reason as a
  YAML comment beside its host in `pack.yaml`, or add a reason field to the schema in Gungnir first (a schema
  change) if the reasons should be checked. **Status:** requirement.

Source of items B-063 to B-070: the final review of the realm-readiness plan (2026-10-19), one fresh reviewer
over the checklist, the three assessments, `helheim-go` and `midgard-react`. Each item is a realm-side fix that this
documentation pass does not make. B-055, B-057, B-058, B-059 and B-043 were widened by the same review. The code
facts were read at each realm's `main` after Phase 5c's first commits.

### B-064: no test pins either realm's own root `ci.yml` to its stack

- **Where:** `helheim-go/.github/workflows/ci.yml` (the Go image) and `midgard-react/.github/workflows/ci.yml` (the
  Node image, and `go-version: 1.26.9`). Their tests read the template's `ci.yml`, not these.
- **Problem:** a digest bump in a Containerfile leaves the realm's own CI on the old image, and nothing fails.
- **Fix:** a test in each realm that the root `ci.yml` image (and midgard-react's Go version) equals the
  Containerfile's. **Status:** reasoned.

### B-065: midgard-react skips tests without honouring `YGG_REQUIRE_TEMPLATES`

- **Where:** `midgard-react/checks_test.go` (`realLeaf`, `skipOffline`) and `e2e_test.go` (`needPython`).
- **Problem:** each skips when its tool or network is missing, and none checks `YGG_REQUIRE_TEMPLATES`. If `python3`
  is ever dropped from the root `ci.yml`, the e2e tests skip and `test` stays green.
- **Fix:** fail, not skip, when `YGG_REQUIRE_TEMPLATES` is set. Test: run with the variable set and the tool absent.
  **Status:** reasoned.

### B-067: the realms' base CI never actionlints the templates' workflows

- **Where:** `helheim-go` and `midgard-react`, `.pre-commit-config.yaml` (the `actionlint` hook, which has
  no `files:` of its own and so takes the hook's default, `^\.github/workflows/`), `templates/*/.github/workflows/ci.yml`.
- **Problem:** the default matches only the realm's own `.github/workflows/`, so the template workflows that every
  product receives are not linted.
- **Fix:** set the hook's `files` to `^(templates/[^/]+/)?\.github/workflows/`, and fix what it then flags.
  **Status:** reasoned.

### B-068: nothing in CI runs `check-repos.sh --check shared`

- **Where:** `ouroboric/scripts/check-repos.sh`, the CI of `ouroboric` and `yggdrasil`.
- **Problem:** the `shared` check (RR-09, ouroboric #48) runs only when a person runs it. A realm's copy of `docs.sh`
  can drift without a failing check. This is the interim fix of B-043.
- **Fix:** run it in the `yggdrasil` CI over the submodules, or on a schedule. **Status:** reasoned.

### B-069: a documentation pass in each build realm

- **Where:** `helheim-go` and `midgard-react`: `README.md`, `docs/architecture.md`, `prompts/implementer.md`.
- **Problem and fix, one line each:**
  - Both READMEs ("The required check `test`…", line 16 and 17) and both `docs/architecture.md` pages call `test`
    "the required check". `lint` is required too.
  - Both READMEs say "so `gitleaks` checks each commit". The pre-commit config runs six tools (gitleaks, reuse, markdownlint, shellcheck, actionlint, yamllint): say so.
  - Neither implementer prompt names `.github/` as refused.
  - helheim-go's `docs/architecture.md` lacks the B-055 caveat that midgard-react's has (its line about the
    leaf's tool configs, which the ladder ignores).
- **Status:** proved (the greps).

Source of items B-071 to B-089: Phase 5c (2026-10-19), the task reviews and the final review. The reports are in the
SDD workspace (`.superpowers/sdd/tasks-2026-10-18-yggdrasil-v0-phase-5c/`). Each is **Open**, except B-071, B-072, B-073, B-074 and B-080, now in [Done](#done). The pull requests are
gungnir#14, gleipnir#12, helheim-go#8, midgard-react#13, mimir#4, odin#17 and #18, ouroboric#59.

### B-075: the indexes are built from the leaves' working copies, not from their pointers

- **Where:** `odin/internal/routing`.
- **Problem:** the wiring and impact indexes read the files on disk. A leaf with uncommitted or newer commits
  than the umbrella's pointer gives an index for a tree no one can check out.
- **Fix:** read the files at the commit the umbrella records (`git ls-tree`, `git cat-file`, as the snapshot export does).
- **Status:** reasoned.

### B-076: `ygg routing build|bench` does not exist

- **Where:** `odin/internal/cli`.
- **Problem:** the indexes are built and benched inside a run. A person cannot build or bench them by hand.
- **Fix:** add the two verbs, with the same shrink guard and the same exit codes as the run.
- **Status:** requirement.

### B-077: the first routing bench of a project has no author

- **Where:** `odin/internal/routing` (the bench).
- **Problem:** the bench needs questions with known answers. The first run of a project has none, so the bench
  compares two empty lists and passes.
- **Fix:** a first-run rule: the bench writes the questions from the extracted graph and a person confirms them; until then routing does not ship.
- **Status:** proved (the engine bench is two `[]` questions).

### B-079: the real version floors of the two policy files

- **Where:** `helheim-go` (`go-deps.sh`), `midgard-react` (`web-deps.sh`, the policy file).
- **Problem:** the floors in the policy files were written to test the rungs. A real policy needs the lines the
  factory supports today.
- **Fix:** the founder names the minimum minor of each pinned toolchain package; set them and add a test per floor.
- **Status:** requirement.

### B-081: `oasdiff` is not proven against 1.33.0 on the host

- **Where:** `odin/internal/gate` (the `oasdiff diff --fail-on-diff` mapping), the realm images.
- **Problem:** the exit codes and output were modelled on the real output of an older run, and the stand-in
  in the tests copies them. The realm images do not pin `oasdiff`.
- **Fix:** pin `oasdiff` in both realm images, and run the gate tests once against the real binary in CI.
- **Status:** reasoned.

### B-082: `govulncheck` and `osv-scanner` were not run for the policy rungs

- **Where:** `helheim-go/devcontainer/checks/go-deps.sh`, `midgard-react/devcontainer/checks/web-deps.sh`.
- **Problem:** the tests use stubs for both tools. Nothing has run the real ones on a real module.
- **Fix:** one test per realm that runs the real tool against a known-vulnerable fixture, behind `YGG_REQUIRE_TEMPLATES`.
- **Status:** reasoned.

### B-085: gleipnir's grader, minors

- **Where:** `gleipnir/sandbox/grade.go`, `driver.go`.
- **Problem and fix, one line each:**
  - Output of the grader is buffered in host memory without a bound (as B-021 was for sessions): bound it. **Done** for
    its stdout (gleipnir#19, 32 MiB); its stderr is still unbounded.
  - `TestGradeNeverMountsAnythingButTheThreePaths` misses `--flag=value` spellings: use an allow-list of flags.
  - The grader does not pass `--pull=never`: pass it.
- **Status:** reasoned.

### B-086: odin's Phase 5c minors

- **Where:** `odin/internal/{task,score,engine,routing,gate,deps,cli}`.
- **Problem and fix, one line each:**
  - `grader.suite_dir` is not checked to lie outside the project: refuse a suite folder inside it.
  - `hostExec` is duplicated in two packages: one copy.
  - A run without a `Judged` entry skip the contract check silently: fail closed when the task has a `pointer-contract` gate before the pointer.
  - The refusal "run the gate again" names no such command: rewind to the gate and judge again.
  - An empty contract file reads as no contract (`Old == nil`): treat it as a change.
  - The docs say "refusal before building", but a `bad_manifest` can follow `grade_started`: say so.
  - A refused pointer move leaves a thinned index on disk: restore it.
  - A bare-repo-shaped folder (`HEAD`, `objects`, `refs`, `config`) planted under `node_modules` passes `checkNested`.
  - A product-caused FIFO or over-cap file after the ladder ends as exit 1, not a failing verdict.
  - The vacuous `none` answers of the routing bench are not checked against a real leaf.
  - Tests ignore the errors of `os.WriteFile` and `os.Symlink`, and the `LimitReader` and `SameFile` branches have no test.
  - A leftover `.impact-*.tmp` stays after a kill, a FIFO can hang the open, `chmod` ignores the umask and the directory is not synced.
- **Status:** reasoned (from the reviews).

### B-087: realm scripts' minors

- **Where:** `helheim-go`, `midgard-react`, `mimir`.
- **Problem and fix, one line each:**
  - The user's or global npm config (`~/.npmrc`, the environment) can change what `npm audit` reports, in `web-deps.sh` and `web-security.sh`: run with `--userconfig` and `--globalconfig` pointing at an empty file.
  - The error "no package-lock.json" is misleading when the cause is a bad path.
  - `mimir`'s `check-task.sh` and the smoke notes have loose test assertions.
- **Status:** reasoned.

### B-088: the Phase 5c scripts in `ouroboric`, minors

- **Where:** `ouroboric/scripts/ygg-smoke-grade.sh`, `ygg-smoke-real.sh`, `ygg-cost.sh` and their test.
- **Problem and fix, one line each:**
  - The credentials check accepts `NAME=abc def` and `NAME=""`: use a strict pattern.
  - `score.json` is searched only in the case folder: search the run folder.
  - A mount of the parent folder is not flagged: flag it.
  - The default paths do not exist in every workspace: say so in the usage line.
  - Two runs in one second share a folder: add the process id.
  - Weak assertions: "the first doctor is not preceded by `loaded:`" (line 1 is the args line); the `bash -x` test has no positive control; the count of two source lines does not prove both are in subshells.
  - `ygg-cost.sh` fails on a number that arrives as a string.
- **Status:** reasoned.

### B-089: the plan tools, kept in the workspace

- **Where:** `.superpowers/sdd/tasks-2026-10-18-yggdrasil-v0-phase-5c/tools/{check.py,shrun.py}`.
- **Problem:** the checker that applies a plan's blocks to fresh clones lives only in the workspace.
- **Fix:** move both into `ouroboric/scripts` with tests and a pull request (as `plan-*` were).
- **Status:** requirement.

Source of items B-090 to B-093: the final review, the re-review and the task reviews of the protected-configs
change (2026-10-19), over `helheim-go` `7ab0751` and `midgard-react` `62d3de6` (after the fix wave, helheim-go #10 and
midgard-react #16). Line numbers are at those commits.

### B-090: the protected-path rungs trust the leaf's `.git`

- **Where:** `helheim-go/devcontainer/checks/go-static.sh` (the `git merge-base HEAD refs/heads/main` at line 24 and
  the `git diff`, `git ls-files` calls at lines 61 to 68); `midgard-react/devcontainer/checks/web-protected.sh` (line
  14 and lines 51 to 58).
- **Problem:** both rungs ask the leaf's own git what changed. A task can run `git branch -f main HEAD`, so the
  merge-base is the task's own commit and its changes are hidden. It can also run
  `git update-index --assume-unchanged <file>` on a tracked config, so `git diff` skips it. Every rung stays green.
- **Fixed in part:** the tag variant (`git tag main HEAD`) no longer hides a change from the protected step: it reads
  `refs/heads/main`, and a tag with no branch fails closed (helheim-go #10, midgard-react #16). The other rungs still
  read a plain `main`: see B-093.
- **Why it matters:** the protection is only as strong as the `.git` that the agent can write. Only the reviewers
  would see it.
- **Fix:** the factory passes in the task's base commit, so no branch in the leaf is read, and the rung compares the
  tree, not the index flags. Test: a leaf where `main` was moved, and one with an assumed-unchanged config, must be
  refused.
- **Status:** reasoned.

### B-092: minor findings of the protected-configs reviews

- **Where:** `helheim-go` `7ab0751` and `midgard-react` `62d3de6`, as each finding says.
- **Problem:**
  - `templates/api/AGENTS.md` line 38 (helheim-go), `templates/web/AGENTS.md` lines 39 and 40 (midgard-react) and
    both `prompts/implementer.md` (helheim-go lines 55 and 56, midgard-react line 51) name broader patterns
    (`.yamllint*`, `.gitleaks*`) than the exact names that `protected-common` refuses (`.yamllint`,
    `.yamllint.yaml`, `.yamllint.yml`, `.gitleaks.toml`, `.gitleaksignore`).
  - helheim-go `checks_test.go` line 848: the comment on `commonProtected` says the test reads the file for its
    cases. It reads the file only to compare it with this list.
  - midgard-react: no test makes `ls-files` alone fail. `set -e` still fails closed, so this is only a gap in the
    tests.
  - midgard-react: the refusal test is heavy, about 112 s at `-parallel 4`; its CI job takes about 5 to 6 minutes of
    the 15 allowed.
  - midgard-react `web-protected.sh` line 63: when `main` has no `package.json`,
    `git show "$base:package.json" | scripts` fails under `pipefail` and `set -e` ends the rung with no message.
    This predates the change.
  - `go-static.sh` line 65 and `web-protected.sh` line 55: the `-gt 0` test on `globs` is always true, because the
    stack's own names are always added. It is harmless, and misleading to read.
  - helheim-go's Go protected step (`go-static.sh`, from line 14) runs after `go mod download && go mod verify`
    (line 9), while delta §9.5 says the refusal comes "before it installs or runs anything". This predates the
    change. No leaf code runs there, and the downloads are checked against the checksum database.
  - delta §9.5 says every rung refuses a protected change, but in helheim-go only rung 1 (`go-static.sh`) does. It has
    no effect today: jormungandr reruns the ladder from rung 1 on every attempt and stops at the first failure
    (`jormungandr/loop.go:177-200`).
- **Fix:** one line per finding, as above.
- **Status:** reasoned.
- **Done 2026-10-22** ([helheim-go#13](https://github.com/ouroboric-dev/helheim-go/pull/13),
  [midgard-react#20](https://github.com/ouroboric-dev/midgard-react/pull/20)): the exact names in the AGENTS.md and
  prompt text, the `commonProtected` comment, the always-true `-gt 0` tests, the `ls-files` test gap, and the missing
  `package.json` message. **Still open:** the weight of midgard-react's refusal test, the download order in
  helheim-go's `go-static.sh`, the "only rung 1 refuses" point, and `docs/architecture.md` line 36 of helheim-go
  (`.golangci.*`).

Source of items B-094 to B-103: the voluspa change (2026-10-19, [proposal](changes/2026-10-19-voluspa/proposal.md)):
its proposal's Backlog, the real runs H02 and H03, and the reviews of `odin`, `gungnir` and `gleipnir`.

### B-094: a schema version in every pack

- **Where:** `gungnir` (the pack schema), every `pack.yaml` in the realms.
- **Problem:** a graph states the Gungnir schema version it needs (`schema` in `graph.yaml`). A realm pack does not.
- **Fix:** add the integer `schema` to realm packs too, once a second schema version exists.
- **Status:** requirement.

### B-095: the routing threshold in the project

- **Where:** `umbrella.yaml`, beside `.ygg/routing-bench.yaml`.
- **Problem:** the routing threshold is not a setting of the project.
- **Fix:** put it in `umbrella.yaml`, once a project writes its own bench (5c plan question 8).
- **Status:** requirement.

### B-096: ygg's resume and approve hints don't carry the engine environment

- **Where:** `odin/internal/cli` (the stop hint), `ouroboric/scripts/ygg-smoke-realms.sh`.
- **Problem:** after a stop, ygg prints `run: ygg resume <id>` or `ygg approve …`. On the founder's machine, run from
  a plain shell, that failed in 334 ms at the move's sandbox (`devcontainer up … exit status 1`). Only
  `ygg-engine.sh run --folder DIR -- ygg …` sets `CONTAINER_HOST`, the devcontainer CLI on `PATH`, and the empty
  registry auth (H02, 2026-10-19).
- **Fix:** two parts. The smoke scripts print the wrapped commands when a run stops. Odin's stop hint names the
  engine wrapper when `factory.yaml` has a sandbox section.
- **Status:** proved (H02).

### B-098: odin review leftovers (voluspa-F1 re-review, parked)

- **Where:** `odin/internal/cli/doctor.go:104`, `odin/internal/realm/subfolder_test.go:115`, `hashLimited`,
  `initAhead`.
- **Problem:**
  - two comment lines are over 120 columns (`doctor.go:104`, `subfolder_test.go:115`);
  - `hashLimited`'s "not a git repository" match runs on the whole error string, which includes `(in <dir>)`, so a
    folder path holding that phrase would turn a refusal into a disk hash (contrived);
  - no test covers `initAhead`'s fallback for a resume whose nodes don't expand. The code returns false (strict).
- **Fix:** wrap the two comments; match git's stderr only; add the test.
- **Status:** reasoned.

### B-099: gungnir's `schema.Node.Realm` comment says "empty is the graph pack"

- **Where:** `gungnir` `schema.Node.Realm`.
- **Problem:** Odin's `NodeRealm` takes an empty `Realm` to mean the leaf's pinned realm, as the plan says. The
  comment on `RealmFrom` (`schema/graph.go:~52`, "the graph pack's (the default)") is wrong in the same way. For
  checks, an empty value means the realm of the node's repo.
- **Fix:** correct both comments, or rename the fields for clarity.
- **Status:** proved (the reading of both).

### B-100: gleipnir `BuildFactory` has no unit test of its failure paths

- **Where:** `gleipnir` `BuildFactory`.
- **Problem:** for example, when the stack build fails, no layer is built; no test says so. Deferred at T002.
  `git` from apt is unpinned in that image, which belongs to B-023 and B-044, not to this item.
- **Fix:** a unit test per failure path.
- **Status:** requirement.

### B-101: "lead realm" and "no graph in v0" wording left in the merged repos

- **Where:**
  - `helheim-go`: `pack_test.go:122` ("the lead realm's graph holds the pointer-contract gate…"); `pack_test.go:20`
    and `docs/architecture.md:22` ("has no graph in v0");
  - `odin`: `testdata/realms/helheim-toy/pack.yaml:1` ("never lead a run");
  - `gungnir`: `docs/architecture.md:23`;
  - `ouroboric`: `scripts/ygg-engine.sh:16,60`; `scripts/ygg-smoke-realms.sh`.
- **Problem:**
  - there is no lead realm any more, and "has no graph in v0" is now a MUST NOT (§9.4) in the helheim-go lines;
  - gungnir's line says a build realm's pack "may have no graph", which is weaker than §9.4, and the line is 142
    columns wide;
  - `ygg-engine.sh` still says the bind mount "is there";
  - the message of `ygg-smoke-realms.sh` for a missing `factory.yaml` names only the smoke-realms example, not
    smoke-content's, which `--graph software` needs;
  - the T012 and T017 greps covered only `.go` files of `odin`, `gungnir` and `gleipnir`.
- **Fix:** reword each line; grep every file type in every repo.
- **Status:** proved (the final review's reading).

### B-102: the journal entry overstates two things

- **Where:** `ouroboric` `docs/6-journal/2026-10-19-one-graph-for-every-run.md:50,60`.
- **Problem:**
  - "on the same project" is wrong: H02 and H03 ran in different projects with the same brief;
  - "The run's behaviour did not change" is not quite right: the scratch sandboxes' image and egress changed, as
    decided.
- **Fix:** correct both sentences.
- **Status:** proved (the final review's reading).

### B-103: guards nobody owns since the move

- **Where:** `midgard-react` CI, `voluspa` `software/`, the smoke scripts, `odin` realm checks.
- **Problem:**
  - (a) midgard-react's CI no longer catches a version bump that Voluspa's `spec.md` does not follow (it hard-codes
    `midgard-react` 0.1.0). Only odin's umbrella-only real-realms test compares the two, and odin's CI skips it;
  - (b) no test checks that `software/graph.yaml`'s `name` and `version` equal `pack.yaml`'s. The pin and `run.json`
    use the pack's version;
  - (c) a missing `mountpoint` binary makes the smoke scripts exit 127, not 2;
  - (d) a realm's `routing:` block is silently ignored. Should a pack check refuse it?
- **Fix:** give each guard an owner and a test; decide (d).
- **Status:** reasoned.

Source of items B-104 to B-111: the real-agent smoke (v0-H17) and the reviewer experiments of 2026-10-20
(gleipnir pull requests 14 to 16, odin pull requests 21 to 23, and the journal entry
`2026-10-20-choosing-the-reviewer-model`). The smoke passed in the end (run 20261020-205528-86a693, reward 1.0).
These are what it left; B-112 to B-115 came from the fixes of B-104 and B-105. B-112 is now in [Done](#done).

### B-113: the operator cannot overrule a disputed finding

- **Where:** `odin` (`ygg approve` for `finding-disputed`), `jormungandr` (`Book.Overrule`).
- **Problem:** after a `finding-disputed` stop, `ygg approve` lets the run go on, but the finding stays open in the
  ledger. The operator's ruling for the implementer is not recorded as an overrule, and the next reviewer pass may
  raise it again.
- **Fix:** let `ygg approve` on `finding-disputed` call `Book.Overrule` with the operator's note as the evidence. A
  change proposal first.
- **Status:** reasoned.

### B-116: grade each piece of software, and the project from the pieces

- **Where:** Phase 6 (`ygg grade`, `ygg report`, the Harbor bridge), `gleipnir/sandbox/grade.go`.
- **Problem:** a grade today is one score for one project. A product of several leaves and realms (frontend, backend,
  infra) can be strong in one and weak in another: a sharp, responsive frontend, a slow and wrong backend. One
  number hides which leaf failed, and the proof runs cannot show which realm or model is good at what.
- **Fix:** design a grade per leaf (its own suite or rubric, run against that leaf) and a project grade that
  combines them. Open questions: how a leaf is graded alone (it needs its dependencies stood up), how qualities no
  suite can test (beautiful, responsive) are judged, the weights of the combination, and how the project grade stays
  compatible with a benchmark that gives one reward per task. It belongs in the Phase 6 plan.
- **Status:** requirement (the founder, 2026-10-21).
- **Phase 6 half done:** 2026-10-23: the metrics and the report group tasks, usage and gave-up work by leaf, with one
  reward per task (the plan's decision 13; [odin#36](https://github.com/ouroboric-dev/odin/pull/36), merged). **Still open:** a grade per leaf from a suite of its own, and the weights. Both wait for question 10
  of the Phase 6 plan (B-140) and for a per-leaf suite in `huldra`.
- **Gallery-runtime change (2026-10-23):** unchanged, except that a leaf now starts alone from its release (`.ygg/release/<leaf>/run.sh`), which a per-leaf suite would need. The per-leaf suite in `huldra` is still the founder's.

### B-119: a run does not refuse an unpriced model with no cost until the first session

- **Where:** `odin` (run start), `gleipnir` (the price check).
- **Problem:** gleipnir refuses a session that has tokens, cost 0 and no price, but only when the session
  ends. B-107 only warns early, in `ygg doctor`. The B-107 builder suggested a refusal at run start.
- **Fix:** refuse at run start when a role's model has no price and its adapter reports no cost.
- **Status:** reasoned.

### B-120: how far a session can pass its `max_tokens` is not measured

- **Where:** `gleipnir/claudecode`, `gleipnir/opencode`.
- **Problem:** the adapters count usage as the tool's stream arrives. opencode reports usage only at the end of a
  step, so the stop comes after the step that crossed the limit, and one step can be large (18.5k tokens in one
  session). Whether claude-code prints per-message usage mid-message was not checked against the real tool.
- **Fix:** one short real session per adapter with a low `max_tokens`; record how many tokens past the limit each
  stopped. If one overshoots by a lot, say so in the spec's §7.4 or find a finer signal.
- **Status:** reasoned.

Source of items B-121 to B-132: the task and final reviews of B-073, B-074 (odin#29), B-108, B-109, B-110 and
B-111 (ouroboric#68), 2026-10-21, in the SDD workspace `.superpowers/sdd/tasks-2026-10-21-pre-6-hardening-b/`.
Code locations are at odin `471d535` and ouroboric `0f6b3fa`.

### B-121: the `ygg doctor` that `ygg status` points to may read another config

- **Where:** `odin/internal/cli/cli.go` (`bumpLines`), `odin/internal/cli/doctor.go` (`checkSandbox`).
- **Problem:** status says `Run: ygg doctor --project <p>` without `--config`, and doctor reads `factory.yaml` in the
  current folder. Run from a folder whose `factory.yaml` has no sandbox section, doctor counts the bump's
  containers as settled and offers `git -C <product> diff` while a container of the bump's sandbox may still run.
  With no `factory.yaml` there, doctor repeats "Once the engine answers, run: ygg doctor" though the cause is the config.
- **Fix:** status passes the config it read (`--config <path>`). Doctor says when it has no config to judge the
  sandbox by. Test: status's pointer names the config; doctor with no config offers no git.
- **Status:** reasoned (final review of odin#29).

### B-122: `ygg status` shows a bump only inside the status of some run

- **Where:** `odin/internal/cli/cli.go` (`status`, `bumpLines`), `odin/internal/cli/bump_report.go` (`bumpRunning`).
- **Problem:** status needs a run id, so a project with bumps and no runs cannot show a bump at all, and
  `ygg status <bump id>` refuses with a run-state error. A live run holds the runs lock, so while a run advances
  status hides every bump line. B-074 is met by doctor; status is a partial answer.
- **Fix:** `ygg status <bump id>` reports a bump; status with no run lists unfinished bumps; tell a bump's lock from a run's.
- **Status:** reasoned.

### B-123: a leftover container's run label is not checked as an id

- **Where:** `odin/internal/cli/bump_report.go` (`isBump`), `odin/internal/cli/doctor.go` (the run path, `run.Dir`).
- **Problem:** gleipnir lists containers by the presence of the `ygg.run` label. An empty or `..` label joins to an
  existing folder (`.factory/deps` or `.factory/runs`), so doctor would take the container for this project's and stop
  it. No ygg code writes such a label, and the sandbox cannot reach the engine.
- **Fix:** require `run.ValidID(label)` on both paths, in one change. Test: a container labelled `..` is not stopped.
- **Status:** reasoned.

### B-124: minors of `ygg init`'s `.gitignore` (B-073)

- **Where:** `odin/internal/engine/init.go` (`ignoreFactory`), `odin/internal/run/run.go` (`pinGraph`).
- **Problem:** (a) both refusals print `(<nil>)` when `git status` works and the file is dirty. (b) init refuses a
  dirty `.gitignore` even when the committed file already has `.factory/` and there is nothing to commit. (c) only
  the exact line `.factory/` counts, so `/.factory/` or `.factory` gets a second, harmless line.
- **Fix:** print the error only when there is one; check `HEAD:.gitignore` before the dirty check. Test each.
- **Status:** proved (the reviews read the code).

### B-125: a product whose `.git` a bump changed has no way back

- **Where:** `odin/internal/cli/bump_report.go`, `odin/internal/leaf` (`Reset`, `restoreGitFile`).
- **Problem:** when the leaf guard fails, doctor says `do not run git in <dir>` and nothing more. Nothing gives the
  operator the way to restore the `.git` file that the bump code exists to protect.
- **Fix:** a verb or a doctor line that names the restore (`leaf` already has the code). Test: a changed `.git` is restored.
- **Status:** reasoned.

### B-126: doctor's product lookup can check out a submodule

- **Where:** `odin/internal/cli/bump_report.go` (`guardProduct`), `odin/internal/tree` (`Resolve`, `child`).
- **Problem:** `guardProduct` uses `tree.Resolve`, whose checkout mode runs `git submodule update --init` in the
  umbrella when the product's module folder is missing. A diagnostic could then write. It cannot happen for a product
  the bump opened, which `deps.go` resolved the same way.
- **Fix:** a lookup that never checks out (a `tree.Walk`-like path). Test: doctor on a missing module writes nothing.
- **Status:** reasoned.

### B-127: one doctor finding prints on two lines

- **Where:** `odin/internal/cli/bump_report.go` (`nextForProduct`).
- **Problem:** the git advice holds a `\n`, so its "Then, once the product is as you want it, remove …" line has no
  level or subject. Anything that reads doctor line by line misreads it.
- **Fix:** one line per finding, or a level on each line. Test: every doctor line starts with a level.
- **Status:** proved (the final fix-wave review).

### B-128: odin writes a leaf's first-commit files without the execute bit

- **Where:** `odin/internal/remote/local.go` (`os.WriteFile(…, 0o644)` for every first-commit file), `gungnir`
  (`Repo.Files` carries no mode).
- **Problem:** a file a pack lists in `first_commit` lands in the leaf as 0644, even when the template's file is
  executable. It does not bite the realms today: helheim-go and midgard-react list only `LICENSE`, and the rest of
  a template goes through `copyTemplate` (`odin/internal/engine/init.go`), which keeps the execute bit, so the B-078
  run scripts reach a new leaf executable. It bites a pack that lists a script in `first_commit`: the smoke's
  `--from-leaf` does, and works around it by running `sh ./start.sh` when the file is not executable.
- **Fix:** carry the mode in `gungnir.Repo.Files` and write it in `firstCommit` (a gungnir change). Cheap guard
  until then: a test that no realm's `first_commit` file is executable.
- **Status:** proved (read at odin `471d535`).

### B-129: the real-agent smoke names its work folder by the second

- **Where:** `ouroboric/scripts/ygg-smoke-real.sh` (`smoke-real-<time>`).
- **Problem:** two runs in one second share a folder; the test sleeps one second per run (about a minute in all).
- **Fix:** add a random part, or make the folder with `mktemp -d`. Then drop the sleeps.
- **Status:** proved (the test's sleeps).

### B-130: the smoke asks for a Claude token when no role uses Claude

- **Where:** `ouroboric/scripts/ygg-smoke-real.sh` (the credentials check).
- **Problem:** the check needs `CLAUDE_CODE_OAUTH_TOKEN` and `OPENROUTER_API_KEY` whatever the roles are. With
  `--implementer opencode:…` no role uses Claude, but a machine without the token is refused.
- **Fix:** ask for the credentials of the agents the config names. Test: an all-opencode config needs only the key.
- **Status:** reasoned.

### B-131: the reviewer bench copies the engine's answer request

- **Where:** `ouroboric/scripts/ygg-reviewer-bench.sh` (the answer request, from jormungandr `prompt.go` at `ec8f18c`).
- **Problem:** the text is a copy; a change in jormungandr would make the bench ask for something else and nothing
  would say so. The bench's failure paths (a timeout, an `error` event, a step with no numbers, a non-empty `--out`,
  a missing brief) are not tested. The bench omits a reviewer's skills and task block, which the smoke has none of.
- **Fix:** warn when jormungandr's `prompt.go` no longer holds the first line of `ReportFormat`; add the tests.
- **Status:** proved (compared at `ec8f18c`).

### B-132: `ygg-repair-path.sh` is written for one loop and one finding

- **Where:** `ouroboric/scripts/ygg-repair-path.sh`.
- **Problem:** it keys findings by id alone, so in a graph with two loops two findings with one id merge; it ignores
  a `finding_reopened` after a close; with a check finding and a reviewer finding both closed it names the first raised,
  where B-109 wants the reviewer's. The smoke has one loop and two attempts, so none of this bites B-109.
- **Fix:** key by node and id, follow reopen, prefer `source == "review"`. Test each with a made-up ledger.
- **Status:** reasoned.

### B-133: OpenCode is pinned at 1.18.32

- **Where:** `gleipnir/sandbox/images.go` (`OpenCode = "1.18.32"`), `gleipnir/opencode` (the adapter's flags).
- **Problem:** the pin dates from Phase 3 (2026-10-16). The Phase 0 spike (v0-T003) proved the strict OpenRouter
  settings on 1.18.32 (released 2026-09-21). npm's latest is 1.19.3 (2026-10-16); Homebrew ships 2.0.32, which is
  what the founder's `PATH` has. v2 changes the CLI (`run --standalone`, a background service), and 1.18.32 rejects
  `--standalone`. Nothing has checked the privacy settings or the reviewer's behaviour on a newer version.
- **Fix:** step 1, a bump to 1.19.x once it is two weeks old: re-run the T003 privacy capture and the reviewer bench
  on P0 to P4. Step 2, v2: a short spike with the same two checks and the adapter's flags, then decide. The reviewer
  bench reads the pin from `images.go`, so it follows a bump.
- **Status:** proved (versions read on 2026-10-21; `opencode run --standalone` on 1.18.32 prints its help and runs
  nothing).

### B-135: an escalation from the contract folder rules stops an unattended run

- **Where:** `odin/internal/gate` (`Decide`), `odin/internal/engine` (`reachGate`).
- **Problem:** the folder rules of odin#30 set `Escalate`, and `Decide` returns `Stop` for it before it looks at the
  mode. An unattended run that edits a YAML file in a contract folder stops and waits, where a contract change it
  can judge now blocks only the task (B-072).
- **Fix:** decide with the founder whether an unattended run should block the task and go on for this escalation
  too. Measure first how often the proof runs hit it (the root-contract rule keeps the Go template quiet).
- **Status:** reasoned.

### B-136: the Qwen reviewer misses faults nobody planted

- **Where:** the reviewer role (`openrouter/qwen/qwen3.8-27b`, odin's smoke pack `prompts/review.md`).
- **Problem:** on the product a Qwen implementer built (run 20261021-225348-f4bd10), the Qwen reviewer reported no
  finding, though the public suite failed 3 of 6: no field labelled Email on `/`, and 501 where the brief says 401
  for `DELETE /api/notes/1` without a session. On the planted faults it caught 8 of 8 (P4) and 6 of 6 (P1 to P3). Its
  recall on faults nobody planted is unmeasured, and the loop trusts its "no findings".
- **Fix:** measure it: run the reviewer bench on products with organic faults (this one, kept in
  `~/ygg-it/smoke-real-20261022-005348`, as a leaf), and decide whether the reviewer prompt asks it to try the
  brief's routes and forms, or a second check (the suite's public scenarios as a loop check) carries that.
- **Status:** proved (one run).

### B-137: the implementer commits its curl cookie jars into the leaf

- **Where:** the smoke pack's template and implementer prompt (`odin/testdata/smoke-grade`), the reviewer prompt.
- **Problem:** in three of the 2026-10-22 smokes the Sonnet implementer committed two files, `a` and `b`, the curl
  cookie jars of its own checks, each with a session id. The reviewer did not flag them. Harmless in the smoke; in a
  real product they are stray files, and a cookie jar of a real service holds a credential.
- **Fix:** the template ships a `.gitignore`, or the implementer prompt says where scratch files go; and a check (a
  stray-file rung, or the secret scan) refuses them. Test: a leaf with a cookie jar fails the check.
- **Status:** proved (runs 20261021-220441-84e852, 20261021-220651-618061).

Code locations of B-140 to B-157 are pinned to gungnir `7497ecc` ([gungnir#20](https://github.com/ouroboric-dev/gungnir/pull/20), merged), odin `2b9dcb7` ([odin#36](https://github.com/ouroboric-dev/odin/pull/36) and [odin#37](https://github.com/ouroboric-dev/odin/pull/37), merged) and ouroboric `9077261` ([ouroboric#77](https://github.com/ouroboric-dev/ouroboric/pull/77), merged).

### B-142: the factory writes no `routing_lookup`, so the routing metric reads 0 lookups

- **Where:** `odin/internal/metrics/grade.go` (`Routing`, `routing()`, which says "the factory does not write them yet"), `gungnir` (`EventRoutingLookup`). Nothing in `odin/internal/engine` writes the event.
- **Problem:** spec §8.1 says "Odin injects a short routing summary into each session's context", and its usage line (about line 521) says "the ledger counts routing lookups vs grep per session". The factory builds no summary and writes no `routing_lookup` line, so `ygg metrics` and the report show 0 lookups whatever the agent did.
- **Fix:** write the summary in a session and one `routing_lookup` line for each lookup, then let the metric count them. A change proposal first, since it builds spec §8.1.
- **Status:** reasoned (the code writes no such line; the plan names it).

### B-143: the metrics find a loop's reviewers by the node-id convention `<loop>-<reviewer>`

- **Where:** `odin/internal/metrics` (the veto rate and the reviewer sessions), `voluspa/software/graph.yaml`.
- **Problem:** a loop's reviewer sessions are found by the node id `<loop>-<reviewer>`, because the ledger line carries no loop name. A graph pack whose reviewers are named another way reads as having no reviewers, and nothing fails.
- **Fix:** a test in each graph pack that pins the convention (every reviewer node's id starts with its loop's id), or a loop name in the session line. Test: a pack that breaks the convention fails.
- **Status:** reasoned.

### B-144: a run's metrics trust a ledger with no anchor in `run.json`

- **Where:** `odin/internal/ledger/ledger.go` (`Verify`), called at `odin/internal/metrics/collect.go:27`; `loadRecord` in
  `odin/internal/metrics/record.go`.
- **Problem:** the metrics refuse a ledger that has lines but no ledger anchor in `run.json`. Today `Verify` with a zero anchor only checks the chain, so a cut ledger plus a `run.json` without its anchor gives numbers.
- **Fix:** refuse that case. Test: a ledger with lines and a zero anchor is refused.
- **Status:** reasoned (v0-T273 review, odin#36, merged).

### B-145: the metrics count any line with usage as a session, except the run totals

- **Where:** `odin/internal/metrics/collect.go` (`sessionUsage`).
- **Problem:** `sessionUsage` is a deny-list: it skips `run_finished`, `run_paused` and `run_failed` and counts any other line that carries usage. A future event that carries usage (a summary, say) would be counted a second time, and only a cross-check warning would show it.
- **Fix:** count a session only from `node_finished` and `node_failed` (an allow-list). Test: an event with usage that is not a session's end is not counted.
- **Status:** reasoned (v0-T273 review, odin#36, merged).

### B-146: a session line carries no task id

- **Where:** `odin/internal/tracker/local.go` (`place`, the prefix match at about line 63), `odin/internal/metrics/tasks.go` (`taskOf`), `odin/internal/engine/session.go`.
- **Problem:** per-task usage and the board's task of a node rely on the `<slug>-` node prefix, so a task `T1` and a task `T1-implement` collide.
- **Fix:** `gungnir.Event` already has `Task` (`ygg.task.id`, `event.go:124`) and `Collect` prefers `e.Task`, but the engine does not set it on session lines: set it in `odin/internal/engine/session.go`. Test: two tasks whose ids share a prefix stay apart.
- **Status:** reasoned (the odin PR1 and PR2 whole-branch reviews, odin#36 and odin#37, merged).

### B-147: minors of the metrics: a refused re-grade, the veto rate, `Collect` reads twice

- **Where:** `odin/internal/metrics`.
- **Problem:** (a) a re-grade that was refused after a `score.json` exists is not shown beside the old score. (b) a gate rejection that restarts a loop's attempts at 1 merges two rounds in the veto rate. (c) `Collect` verifies the ledger and then reads it again.
- **Fix:** show the refused re-grade; key the rounds by the gate; verify and parse in one pass. Test each.
- **Status:** reasoned (v0-T276 review and the odin PR1 fix re-review, odin#36, merged).

### B-148: the spend journal accepts a `billed_usd` above `cost_usd`

- **Where:** `odin/internal/budget/journal.go` (`finite()`, about line 186).
- **Problem:** a negative `billed_usd` is refused since odin#36, but one above `cost_usd` is not, and a billed part should not exceed the cost. An estimated cost may be lower than a real bill, so look at what the adapters report before refusing.
- **Fix:** refuse it. Test: a line with `billed_usd` above `cost_usd` is refused.
- **Status:** reasoned (v0-T289 review).

### B-149: the Harbor adapter gives the factory 5 seconds from SIGTERM to SIGKILL

- **Where:** `bench/harbor/ygg_harbor/agent.py` (`_stop`).
- **Problem:** `_stop` (`agent.py:249`) waits 5 s between SIGTERM and SIGKILL. (`grace`, at `agent.py:121`, is a different wait: 5 s after the run is done and 0 otherwise.) The review estimated a sandbox's teardown at more than that: `rm -f -t 2` in `gleipnir/sandbox/driver.go` on a `sleep infinity` PID 1 (`sandbox/config.go`) costs about 2 s per sandbox. So a budget or timeout stop can orphan containers. `ygg bridge` prints its work folder to stderr since odin#37, which helps to find them.
- **Fix:** give SIGTERM its own grace (about 60 s is the review's estimate, not measured). Check: a stop leaves no container. That needs a container engine, so it is a manual check.
- **Status:** reasoned (the odin PR2 whole-branch review, odin#37, merged).

### B-150: minors of the board and the bridge

- **Where:** `odin/internal/tracker/local.go` (`place`, `oneLine`, `WriteBoard`, `maxWhy`), `odin/internal/cli/board.go`, `odin/internal/cli` (`bridge`).
- **Problem:** (a) a run killed without a ledger line keeps its doing task In progress, though `ygg status` says interrupted. (b) the card keeps only the first line of a reason, and the brief says it keeps all of it. (c) the bridge's exit codes are treated as a severity order.
- **Fix:** settle the board from the run's state; keep the whole reason; compare the codes by name. Test each.
- **Status:** reasoned (the odin PR2 whole-branch review, odin#37, merged).

### B-151: `ygg status --watch` reads the whole ledger on every tick

- **Where:** `odin/internal/cli/cli.go` (`status`, about line 299).
- **Problem:** each tick re-reads the whole ledger, which grows with the run.
- **Fix:** read the tail since the last tick. Test: a tick reads only the new lines.
- **Status:** reasoned (v0-T284 review, odin#37, merged).

### B-152: `ygg status` prints an escalation's reason and an overruled finding raw

- **Where:** `odin/internal/cli/cli.go` (`printStatus`, about line 341).
- **Problem:** the board cleans agent text (control characters, headings, fences); `ygg status` still prints an escalation's reason and an overruled finding's claim and proof as they are.
- **Fix:** clean them as the board does. Test: a control character in a reason is not printed.
- **Status:** reasoned (the odin PR2 fix re-review, odin#37, merged).

### B-153: `ygg metrics --json` keeps C1 and bidi characters of agent text

- **Where:** `odin/internal/cli` (`metrics`).
- **Problem:** `encoding/json` escapes C0 characters only, so C1 and bidirectional controls in agent text reach the output.
- **Fix:** decide whether JSON keeps the exact text, and if not, clean it. Test: the choice.
- **Status:** reasoned (the odin PR1 whole-branch review, odin#36, merged).

### B-154: two refusals of `ygg report`

- **Where:** (a) `odin/internal/cli/report.go`; (b) `odin/internal/run/state.go:214`.
- **Problem:** (a) `ygg report --commit` on an unchanged run exits 2. The message "nothing to commit" is git's, passed through `c.refuse`. (b) `ygg report` on a `ygg.run/v2` run refuses with "can't be resumed", though `ygg metrics` reads it.
- **Fix:** (a) say "already committed" and exit 0, or keep 2 and document it. (b) read the run without the resume check. Test each.
- **Status:** reasoned (the odin PR1 whole-branch review, odin#36, merged).

### B-155: journal-check misses a `factory-change` tag over two lines

- **Where:** `ouroboric/scripts/journal-check.sh`.
- **Problem:** a `factory-change` tag in a flow list that spans two lines is not seen, and the check does not compare the README's Tags column.
- **Fix:** extend the parser (it uses stdlib regexes, `journal-check.sh` about lines 61 to 67) to join a flow list over lines, and add a tags group to the `ROW` regex so the column is compared. Test: a two-line flow list is found.
- **Status:** proved (the ouroboric whole-branch review, ouroboric#77, merged).

### B-156: three smoke scripts source the credentials file with stderr visible

- **Where:** `ouroboric/scripts/ygg-smoke-loop.sh:71`, `ygg-smoke-real.sh:284` and `299`, `ygg-smoke-realms.sh:77` and `90`.
- **Problem:** a bad line in the credentials file is echoed by the shell. All three scripts pipe `( … ) 2>&1 | tee "$out"`, so the echoed line is kept in the run file in all three. Each sources the file a second time in its report step.
- **Fix:** source it with stderr discarded, as `ygg-proof-run.sh:342` does (`2>/dev/null`). Test: a bad line is not echoed or kept.
- **Status:** reasoned (v0-T291 review, ouroboric#77, merged).

### B-157: `ygg-proof-run.sh`: ygg's SIGHUP handling can cancel a later `grade` or `report`

- **Where:** `ouroboric/scripts/ygg-proof-run.sh`.
- **Problem:** after a hang-up the script survives and notes the code, but ygg's own SIGHUP handling can cancel a `grade` or `report` that runs after it.
- **Fix:** `trap '' HUP` is already at `ygg-proof-run.sh:426`, and it cannot stop a Go program that re-enables SIGHUP with `signal.Notify` (`odin/cmd/ygg/main.go`). Either run `grade` and `report` under `setsid`, or have odin ignore SIGHUP in those commands. Decide which first. Test: a hang-up during the run does not cancel the grade.
- **Status:** reasoned (the ouroboric fix re-review, ouroboric#77, merged).

### B-159: the acceptance run does not build or start the release, so no check runs `release.sh`

- **Where:** `midgard-react` and `helheim-go` (the acceptance run, `templates/*/release.sh`), `odin/internal/engine` (the acceptance node), the [gallery-runtime proposal](changes/2026-10-22-gallery-runtime/proposal.md) ("Not in this change").
- **Problem:** the acceptance run builds and starts the leaves from source. Odin builds the release only at export (`ygg grade`, `ygg bridge`), so a `release.sh` an agent broke is first seen by the grade, and the ladder never exercises it. The template's own tests run it (RR-24); a product's `release.sh` is in the leaf and unprotected.
- **Fix:** have the acceptance run build the release and start `OUT/run.sh`, or add a rung that runs `release.sh` on the leaf. Decide which; the first needs a change proposal for spec §9.4. Test: a leaf whose `release.sh` fails fails the acceptance run.
- **Status:** reasoned (the proposal names it and defers it).

### B-160: the development sandbox's SeaweedFS accepts anonymous requests

- **Where:** `niflheim-local/pack.yaml` (the `s3` service, `command: [server, -s3, -dir=/data]`).
- **Problem:** the sandbox's store runs with no S3 identities, so it accepts a request with no signature. The product start gives the grading copy's SeaweedFS an identity (spec §9.3, "In the grader"), so a bug that only an unsigned request hides (an API that never signs) passes the ladder and fails the grade.
- **Fix:** give the sandbox's store an identity file and the leaves' environment its key pair, as the product start does, and check in the realm's tests that an unsigned request is refused. Test: the sandbox's `s3` refuses an unsigned PUT.
- **Status:** reasoned (the proposal names it and defers it).

### B-161: object versioning on SeaweedFS is off in the product

- **Where:** `niflheim-local/templates/product/start.sh`, `helheim-go/prompts/implementer.md:54` and `helheim-go/templates/api/AGENTS.md:32` (they already tell the API to create its bucket "with versioning on when the store supports it").
- **Problem:** found by the founder's smoke (T30, 2026-10-23, proposal question 7). `start.sh` never enables bucket versioning and the API owns the bucket (spec §9.3). Two points stay open: nobody checked whether SeaweedFS 4.45 accepts `PutBucketVersioning`, and nothing writes the deviation in the run's report when the store does not.
- **Fix:** probe `PutBucketVersioning` on SeaweedFS 4.45; if it accepts the call, add a check that a bucket made by the API reports its versioning status; if not, make the report name the deviation. Test: a bucket made by the API reports its versioning status, or the report names the deviation.
- **Status:** proved (T30 read `start.sh`).

### B-162: a cloud flavor of Niflheim

- **Where:** a new realm (`niflheim-vercel`, say), [realm-leaf-naming](changes/2026-10-17-realm-leaf-naming/), the [gallery-runtime proposal](changes/2026-10-22-gallery-runtime/proposal.md) ("Not in this change").
- **Problem:** `niflheim-local` is one machine with no cloud: it starts Postgres and SeaweedFS in the sandbox and in the grader. Production (Vercel, Neon, R2) and operations have no realm, and a project pins at most one runtime realm.
- **Fix:** design the cloud flavor: what it provides, how a project pins two runtimes (or one that holds both), and what stays outside v0. Needs a design and a change proposal.
- **Status:** requirement (the charter's Niflheim).

### B-163: the changes README's archive rule, which no change follows yet

- **Where:** [changes/README.md](changes/README.md), every folder under `changes/`.
- **Problem:** the README says a merged change moves to `archive/` after its delta is folded into `../system/`. No change did that: each folded its delta into the dated v0 spec and stayed in `changes/`, and `changes/archive/` does not exist, while `system/` holds only its README. The README states a rule that nothing follows.
- **Fix:** either move every merged change to `archive/` and the living spec into `system/` (a piece of work of its own), or change the README to say what the changes do. Test: none; the docs check passes after the move.
- **Status:** proved (the folder listing, `system/README.md`).

### B-164: `ygg-smoke-real.sh` can die of SIGPIPE on a leaf with many odd files

- **Where:** `ouroboric/scripts/ygg-smoke-real.sh:128`.
- **Problem:** `odd="$(cd "$leaf" && find . -name .git -prune -o ! -type f ! -type d -print | head -n 1)"` stops `find` when `head` exits. Under `pipefail` a leaf with many odd files dies of SIGPIPE (exit 141, no message). [ouroboric#80](https://github.com/ouroboric-dev/ouroboric/pull/80) fixed the same class in `ygg-smoke-runtime.sh`.
- **Fix:** read the first line without closing the pipe early (`sed -n 1p` reads to the end), or collect the list and take the first line. Test: a leaf with 100 odd files fails with the message, not 141.
- **Status:** reasoned (T30, 2026-10-23).

### B-165: `check-repos.sh --check services` reads the first `postgresql-<major>` in a comment

- **Where:** `ouroboric/scripts/check-repos.sh:110`.
- **Problem:** the check takes the first `postgresql-<major>` match in `mimir`'s Dockerfile, comments included. A comment that names `postgresql-18` before the install line makes it read the wrong token.
- **Fix:** anchor the match on the install line (`apt-get install` and the package argument). Test: a Dockerfile with a comment naming another major before the install line still reads the install line's.
- **Status:** reasoned (T30, 2026-10-23).

### B-166: `ygg-smoke-runtime.sh` can test a stale stack image

- **Where:** `ouroboric/scripts/ygg-smoke-runtime.sh:62` (`stack()`, the newest `localhost/ygg-stack-<realm>` image), `~/ygg-it/factory.yaml` (no `realms:`).
- **Problem:** the smoke defaults to the newest `localhost/ygg-stack-<realm>` image, which can be an old build: T30 found a Go 1.26.9 image after the 1.26.10 bump. The founder's `~/ygg-it/factory.yaml` has no `realms:`, so a rebuild needs a copy of it with `realms.dir`. Nothing says how the smoke learns that the stack is current.
- **Fix:** have the smoke compare the image to the realm's stack (the realm's stack hash, or run `ygg sandbox build` first) and refuse a stale one, and say in the runbook which config the rebuild takes. Test: a stale image is refused with the message.
- **Status:** proved (T30, 2026-10-23).

### B-167: gleipnir's `Down` runs `pod rm` while a service container is still stopping

- **Where:** `gleipnir/sandbox/driver.go` (`Down`: `rm -f -t 2 --depend` at `:365`, then `removePod`, `pod rm` at `:388`).
- **Problem:** found by the T23 real-engine probe (3 of 3 runs). `Down` ran `pod rm` while the `postgres_1` service container was still stopping, so the pod removal raced the container's stop and could fail. The sandbox then leaves a pod or a container behind.
- **Fix:** wait for the containers `rm` removed to be gone (or retry `pod rm` with `-f`) before removing the pod. Test: after `Down` of a sandbox with services, no container, pod or anonymous volume of the run is left.
- **Status:** proved (the T23 real-engine probe, 3/3).
- **Seen again** in the typed-boundaries change (2026-10-25), at gleipnir `97f2aba` (the same lines): after run 1's t001
  review (`podman pod rm`, exit 125) and at the teardown of both content smokes ("cannot remove container … as it is
  running"). The pods were left empty (`Created`), and `ygg doctor` removed them; nothing failed.

### B-168: gleipnir's `Down` removes containers without `-v`, so anonymous volumes stay

- **Where:** `gleipnir/sandbox/driver.go:365` (`rm -f -t 2 --depend`, no `-v`).
- **Problem:** an image that declares a `VOLUME` (Postgres does) gets an anonymous volume per container, and `rm` without `-v` leaves it. Each sandbox with services leaves a volume behind. The volumes were removed by hand twice during the gallery-runtime change.
- **Fix:** add `-v` to the `rm`. Test: after `Down` of a sandbox with a Postgres service, `podman volume ls` holds no volume of the run.
- **Status:** proved (the T23 real-engine probe, 3/3; the volumes were removed by hand twice).

### B-169: one release sandbox builds every leaf's release, so a `release.sh` can write into another leaf's folder

- **Where:** `odin/internal/run/release.go` (`sandboxReleaser`); the cost is named in `odin/docs/architecture.md:129-131`.
- **Problem:** Odin builds all the releases in one sandbox. A leaf's `release.sh` can write into another leaf's release folder, and the bounds and the file-type checks do not catch it.
- **Fix:** build each leaf's release in a sandbox of its own realm, one per leaf. Test: a `release.sh` that writes into another leaf's `OUT` fails the grade.
- **Status:** accepted for v0 (the T23 review recommended it for later); a per-leaf-realm release comes later.

Code locations of B-159 to B-169 are at ouroboric `9bdcb66` (B-164 to B-166), niflheim-local `8f21bf0` (B-160, B-161), gleipnir `6b6f83e` (B-167, B-168) and odin `9c44e89` (B-169). Those of B-171 to B-174 are at yggdrasil `96e7f35` (B-171) and odin `7f03ece` (B-172 to B-174).

### B-172: `ygg doctor` shows 0 for "this run" when a run is continued

- **Where:** `odin/internal/cli/doctor.go:281` passes an empty `gungnir.Usage{}` to `describeCaps` for the run.
- **Problem:** on `ygg-proof-run.sh --continue`, the doctor's budget line says "this run 0 of … tokens, 0 of … turns"
  while `ygg status` shows the run's real use (run 1: 20,093 tokens, 3 turns). The cap is enforced on the real
  figures; only the doctor's line is wrong, and it misleads an operator deciding whether to continue.
- **Fix:** with a run named, read its usage from the ledger as `ygg status` does. Test: a doctor on a stopped run
  with use prints that use.
- **Status:** seen in run 1.

### B-173: a diff that keeps failing logs one event per reviewer per attempt

- **Where:** `odin/internal/engine/change.go` (`changeBlock`, the `loop_attempt` "change not computed" event).
- **Problem:** when the task's diff cannot be computed, each of the three reviewers logs the same event in each
  attempt. It is only noise in the ledger.
- **Fix:** log it once per attempt. Found by the scoped re-review of review-diff T01.
- **Status:** minor; parked.

### B-174: a large binary file early in a diff uses up the read budget

- **Where:** `odin/internal/engine/change.go` (`maxPatchRead`, with `--text`).
- **Problem:** with `--text`, a large binary file early in the patch counts against the 800 KB read bound, so later
  files are named only through the stat (the section says so).
- **Fix:** skip a binary piece's bytes without keeping them, or read the patch file by file. Found by the scoped
  re-review of review-diff T01.
- **Status:** minor; parked.

Code locations of B-177 and B-179 to B-187 are at odin `c00e7ae`, gungnir `973a971`, gleipnir `97f2aba`, havamal
`144be35`, voluspa `f5ece16`, ouroboric `d8495dc` and yggdrasil `0ecd047`. They were found while building the
[typed-boundaries change](changes/2026-10-24-typed-boundaries/proposal.md).

### B-177: a fresh project's first contract always stops at `contract-gate`

- **Where:** `odin/internal/routing/contract.go:147` (`Escalate`, `Inferred`: "looks like a contract by its name only;
  the index does not list it").
- **Problem:** the impact index is written by the first pointer move, so the first task that adds `openapi.yaml`
  meets an index that does not list it, and the gate escalates. Every content smoke of the change stopped there
  once, at t001, and every proof run will.
- **Fix:** decide with the founder whether a contract added by a task of the approved plan, in the leaf the plan
  names, passes as `extracted`, or whether the stop stays and the runbook names it. Test: the chosen behaviour on a
  fresh project's first contract.
- **Status:** proved (every content smoke of the change, 2026-10-25).

### B-179: change mode has no typed source of the product's current spec and plan

- **Where:** `gungnir/schema/graph_types.go:13-24` (the built-in sources); `voluspa/software/graph.yaml` (the spec
  and plan nodes' `input:`).
- **Problem:** a session sees only its declared inputs, and none carries the product's current spec or plan. The
  spec and plan prompts' change-mode lines ("if an earlier spec or plan is there, change only what is new") were
  dropped, because they sent agents to look for files they cannot see. A change run re-plans from scratch. Run 1
  builds a new product, so it is unaffected.
- **Fix:** a built-in source (such as `current`) or the published outputs as inputs, typed; then the change-mode
  lines come back. Test: a change run's spec session gets the current spec as an input.
- **Status:** reasoned (the controller's ruling while building the planning prompts).

### B-180: `ygg-check-result` needs Node in every realm's CI

- **Where:** `gleipnir/sandbox/assets/ygg-check-result.mjs`; the CI of `gleipnir` and `helheim-go` installs Node
  only for these tests ([gleipnir#23](https://github.com/ouroboric-dev/gleipnir/pull/23),
  [helheim-go#16](https://github.com/ouroboric-dev/helheim-go/pull/16)).
- **Problem:** the converter is a Node script, because the work image's tools stage has Node and no Go toolchain.
  A Go realm's CI then needs Node only to test its check scripts.
- **Fix:** possibly a Go converter. The founder decided on 2026-10-24 to keep Node for now. Test: the converter's
  fixtures pass on both, or on the one that replaces the other.
- **Status:** parked (the founder's decision).

### B-181: no `ygg version` names odin's commit and its components' commits

- **Where:** `odin/internal/version/version.go` (`Describe`); `ouroboric/scripts/ygg-smoke-real.sh:250` ("odin
  commit unknown").
- **Problem:** under `go.work`, the build's VCS stamp names the umbrella (`0ecd047`, `modified=true` in the T32
  rebuild), not odin, and the components show as `local`. Nothing tells an operator which odin and which components
  a `ygg` on `PATH` was built from.
- **Fix:** a `ygg version` that prints odin's commit and each component's, from the build info and the workspace's
  modules. Test: a build from a workspace prints each module's commit.
- **Status:** proved (the T32 rebuild, 2026-10-25).

### B-182: a run that fails before the retrospective gets none

- **Where:** `voluspa/software/graph.yaml` (`grade`, then `retro`, the last nodes); the engine's walk of the graph.
- **Problem:** the retrospective is an ordinary node after the grade, so a run that fails before it, the grade
  included, gets no retrospective. Its `record.json` is still written. The failed runs are the ones a retrospective
  could explain best.
- **Fix:** a retrospective on failed runs, as a decision with the founder: a node kind that runs at a run's end
  whatever happened, or a `ygg retro RUN`. Test: a run that fails at t001 still gets a retrospective.
- **Status:** reasoned (the controller's ruling for the retro node, 2026-10-25).

### B-183: the retrospective's copy of the ledger is not bounded

- **Where:** `odin/internal/engine/scratch.go:169` (`copyLedger`).
- **Problem:** the scratch retrospective gets a whole copy of the run's ledger. The transcripts' copy is bounded
  (2,000 files, 64 MiB); the ledger's is bounded only by the run's own caps.
- **Fix:** bound it if runs grow. Test: a ledger over the bound is copied up to it, and the prompt says so.
- **Status:** minor; parked.

### B-184: a private skill's `SKILL.md` is read twice, for its hash and for the prompt

- **Where:** `odin/internal/run/fingerprint.go:111-135` (`LoadSkills`: `havamal.Select` hashes the skills, then
  `libs.Load` reads them again for the prompt).
- **Problem:** Odin hashes a private skill's `SKILL.md` and then reads the file again for the prompt. A write between
  the two reads escapes the check that a session's skill did not change during the run (spec §4.4).
- **Fix:** havamal returns the bytes it hashed, and the prompt uses them. Test: a skill changed between the reads
  fails the session.
- **Status:** reasoned (the T21 review); minor.

### B-185: the scripted-agent tests never read their prompts

- **Where:** `gleipnir/scripted/scripted.go` (the scripted adapter replays its answers whatever the prompt says);
  `odin/internal/run/testpack_brief_test.go` (the guard over odin's test packs).
- **Problem:** a test pack whose prompt promised "the brief below" while its node declared no `brief` passed every
  scripted test, and a real smoke's implementer answered `blocked` ("no brief"). A prompt that names its inputs in
  backticks is now checked at run start; one that names an input in prose, such as "the brief below", is caught only
  in odin's test packs, by the guard test.
- **Fix:** a scripted answer that can assert on its prompt (a section it needs), or a lint of prose references in
  the packs. Test: a pack whose prompt names an input in prose that its node does not declare fails.
- **Status:** proved (the T32 smoke 1, 2026-10-25).

### B-187: a realm's prompts and a late skill are hashed at their first read, not at run start

- **Where:** `odin/internal/run/fingerprint.go:13-16` (`ReadPrompt`: a realm's prompt is hashed when a task's loop
  expands) and `:105-108` (`LoadSkills`: a skill the run did not hash at start is hashed on its first load).
- **Problem:** the run start hashes the graph pack's prompts and the skills the graph names. A realm's implementer
  prompt, and a skill first loaded later, get their hash only at their first read, so a change between run start and
  that read is not caught: the run uses the changed file, and the record's setup describes it, not the files the run
  started with.
- **Fix:** hash the prompts of the realms a run can reach, and every skill a session can load, at run start. Test: a
  realm prompt changed after run start and before its loop expands fails the session.
- **Status:** reasoned (the T31 review).

### B-188: a refusal carries only the failing check's log path, and a run whose returns are used up fails

- **Where:** `odin/internal/engine/returns.go` (`sendBack`: the refusal the target gets is the failure's first line,
  `check accept failed: exit status 1 (output: <log path>)`, and `s.Returns[n.ID] >= n.Returns` fails the node);
  `odin/internal/engine/gates.go` (`runAgainFrom`, which resets the returns, is reached only from a pending gate).
- **Problem:** in proof run 1 (`20261025-113131-8e9cb7`) T020's pointer move failed its acceptance check three times
  with the same error: the web leaf's copy of the API contract lacked an enum the API has. The check's log said
  exactly what to do (copy `repos/api/openapi.yaml` to `repos/web/contracts/api.openapi.yaml`, run `npm run gen:api`,
  fix what it breaks), but the implementer got only the log's path, which it cannot read, so attempts 5 and 6
  changed tests only. After two returns the third refusal failed the run. No factory path was left: a resume re-runs
  the move on the same work, a rejection needs a pending gate, and a leaf edited by hand is discarded by a resume.
  The operator edited `run.json` back to the contract gate to reject it (the run's stops journal, entry 19). T001
  hit the same blind spot (entry 5).
- **Fix:** the refusal carries the failing check's message (the log's tail, bounded), not only its path; and a node
  whose returns are used up stops at a gate that offers a rejection (which resets the returns) instead of failing
  the run. Test: a move whose acceptance check fails sends its message to the implementer; a third failure stops at
  a rejectable gate.
- **Status:** proved (proof run 1, T020, 2026-10-26).

### B-189: the web leaf keeps its own copy of the API contract, so the two drift

- **Where:** `midgard-react` (the web template's `contracts/api.openapi.yaml` and `npm run gen:api`); the `accept`
  check that compares that copy with `repos/api/openapi.yaml`.
- **Problem:** the contract is defined in the API leaf, but the web leaf holds a copy that an agent writes. In proof
  run 1 T020 wrote its own copy by hand instead of copying the API's, the copy lacked the API's
  `security_question_id` enum, and the run failed at the move (B-188). The acceptance check detects the drift only
  at the pointer move, after a task's whole loop has run. With more consumers, or contracts between other leaves,
  each copy is a place to drift. And the consumer cannot even re-sync by hand: the check's advice says to copy
  `repos/api/openapi.yaml`, but the web leaf's sandbox has no `repos/api`, so the implementer (rightly, as it may not
  leave its leaf) answered blocked (stops journal, entry 20).
- **Fix:** one source for each contract, which consumers depend on instead of copying: as a decision with the
  founder. Candidates: the factory (not the agent) syncs the producer's contract into the consumer at the pointer it
  depends on, and the generated client is never edited by hand; or the producer publishes a versioned contract
  package the consumer pins; or a schema language with dependency management (protobuf with buf, TypeSpec). The
  breaking-change check stays at the producer. Test: a web task cannot change its copy of the contract; the copy is
  always the API's at the pinned pointer.
- **Status:** proved (proof run 1, T020, 2026-10-26); the founder asked for it.

### B-190: the web realm's checks name their typed results after their scripts, not their checks

- **Where:** `midgard-react/devcontainer/checks/lib/result.sh:101` (`--check "$(basename "$0" .sh)"`, so `web-tdd`,
  `web-contract`); `midgard-react/pack.yaml:12-13` (the checks are `tdd`, `contract`).
- **Problem:** Odin refuses a result whose name is not its check's: "the check's result contradicts its name (check
  tdd, the result says web-tdd)". So a web check that fails is reported as "the check wrote no valid result (a fault
  of the realm, not of the task)", and the implementer never sees the check's verdict. In proof run 1, T020 lost two
  attempts to it (`check-contract-result`, `check-tdd-result`) while the logs held real verdicts ("the new tests
  pass on the commit the task started from").
- **Fix:** the result takes the check's name from `pack.yaml` (or Odin passes it, as `YGG_CHECK_NAME`), not the
  script's file name. Test: a failing web check's finding carries its verdict, under the check's name.
- **Status:** proved (proof run 1, T020, 2026-10-26).

### B-191: a landing stays on the leaf's main when its pointer move is refused

- **Where:** `voluspa/software/graph.yaml` (each task's `land`, then `move` with `back_to: implement`);
  `midgard-react/devcontainer/checks/web-tdd.sh` (`base="$(git merge-base HEAD refs/heads/main)"`).
- **Problem:** in proof run 1 T020 landed three times (its work merged into the web leaf's `main`) and each pointer
  move was then refused. The refusal sends the task back to implement, but its landings stay on `main`. The TDD
  check then takes `main`, which already holds the task's own earlier attempts, as "the commit the task started
  from", so every test of that work "tests nothing new", and the next landing is refused for it.
- **Fix:** a refused move undoes the task's landing on the leaf's `main` (back to the commit before the task), or the
  TDD base is the commit the task started from (the leaf's pointer before the task), kept in the run's state. Test:
  a task whose move is refused once and whose tests are unchanged passes the TDD check on its next landing.
- **Status:** proved (proof run 1, T020, 2026-10-26).

### B-192: the reviewers' grep and glob were broken for a whole run

- **Where:** the reviewer's sandbox (opencode in gleipnir's work image): its grep and glob tools call ripgrep.
- **Problem:** in proof run 1 (`20261025-113131-8e9cb7`) "ripgrep execution failed" appears 952 times in 185
  transcripts, from T001 to the retrospective, under OpenRouter's reviewer and the local one alike. Reviewers fell
  back to listing and reading whole folders. Reviews took more turns, and from T013 the local reviewer often ran out
  of its 20 turns before submitting (`output_refused` after exactly 20 turns, an escalation at T017). The run's
  retrospective found it; the operator's journal had blamed the turn cap and the reasoning effort.
- **Fix:** a working `rg` in the reviewer's sandbox, and a smoke check at sandbox start that fails loudly when a
  tool the agent is given cannot run. Test: a reviewer session's grep finds a known string in the leaf.
- **Status:** proved (proof run 1's retrospective and transcripts, 2026-10-26).

### B-193: the web template strips `/api`, but nothing tells the API leaf

- **Where:** `midgard-react/templates/web/serve.mjs:143-148` (forwards `/api/...` to `API_URL` without the `/api`
  prefix); `helheim-go/templates/api/internal/httpapi/server.go:24-25` (the template serves `/healthz` at the root);
  `helheim-go/prompts/implementer.md` (says nothing about the prefix).
- **Problem:** in proof run 1 the plan's contract put every API path under `/api` (the brief: "every API call goes
  to /api/..."), and the API leaf registered its routes with the prefix (`POST /api/auth/signup`). The web server
  strips it, so through port 3000 every API call reached the API as `/auth/...` and answered 404; only `/api/healthz`
  worked, as `/healthz`. Sign-up, and so the whole product, failed in the browser, though every leaf's checks passed:
  the web leaf's tests mock the API, and nothing ran the two leaves together. Very likely why the run's grade was 0
  (0 of 29); proved by hand on the graded build: `/api/api/auth/security-questions` answers, and a one-line change
  to `serve.mjs` that keeps the prefix makes sign-up work.
- **Fix:** one rule for the prefix, stated where both realms read it: either the web server forwards the path
  unchanged, or the Go realm's prompt and template say routes are served without `/api` and the plan's contract
  paths are written that way. Test: the runtime smoke (`ygg-smoke-runtime.sh`) makes a request to a template route
  under `/api` through port 3000.
- **Status:** proved (proof run 1's product, by hand, 2026-10-26); seen again in the rebuild of 2026-12-09, where
  it made the product score 0 (the source of B-336 to B-343). The fix is open: the `/api` rule and a contract probe
  in the acceptance run ([yggdrasil#226](https://github.com/ouroboric-dev/yggdrasil/pull/226),
  [helheim-go#24](https://github.com/ouroboric-dev/helheim-go/pull/24),
  [midgard-react#57](https://github.com/ouroboric-dev/midgard-react/pull/57),
  [ouroboric#109](https://github.com/ouroboric-dev/ouroboric/pull/109); change `2026-12-10-api-seam`).

### B-194: no gate runs the product as a whole before the grade

- **Where:** `voluspa/software/graph.yaml` (each task's checks run per leaf; the next whole-product step is `grade`).
- **Problem:** in proof run 1 every task landed and moved with every check passing, and the release scored 0: the
  leaves did not work together (B-193). Nothing between the per-leaf checks and the hidden grade brings both leaves
  up the way `start.sh` does. The run's retrospective proposes the gate.
- **Fix:** a product-level check, as a decision with the founder: bring the product up from `start.sh` (as the
  runtime smoke does) and run the spec's acceptance scenarios against it, after each pointer move or at least before
  the release; record why the grade node fails when it does. Test: a product whose web server and API disagree on a
  path fails the gate before the grade.
- **Status:** proved (proof run 1, 2026-10-26). A gate now exists, the acceptance run of a pointer move
  (`accept-e2e.sh`), and the rebuild of 2026-12-09 passed it 27 times with the product broken: the leaf's specs
  stub the API. The contract probe (B-193's fix) is its floor; the founder's direction for the rest is B-336.

### B-195: the factory has no frontend design step, so the UI comes out barebones

- **Where:** `voluspa/software/prompts/design.md` and `spec.md` (no screens, layout, visual design or user flows: the
  spec's sections are components, interfaces and contracts, data model, acceptance criteria, security);
  `midgard-react/prompts/implementer.md` (only every state, and "follow the style of the code that is there").
- **Problem:** proof run 1's product works, but the founder judged its UI and UX "very basic and barebones ... not
  something I would consider as a final version" (2/10 for the product). Nothing in the graph decides what the
  screens look like or how a user moves through them: each web task builds its page from the criteria and the
  template's plain components, and no reviewer or check looks at the result as a user would.
- **Fix:** as a design decision with the founder. **The main way: the company's own design language from Asgard.**
  The founder's vision: a company is set up first with its business records (charter, brand, design language, and
  so on, Asgard's kickstart), and every product's design is fed from them, so all the products of one company share
  a consistent, familiar look and feel. Asgard v0's design already plans the files: the company umbrella holds the
  brand as design tokens (JSON and CSS) with light and dark palettes, SVG logos with a favicon, a voice guide and
  imagery guidelines, "ready for the web realm", which reads the brand from the umbrella
  ([Asgard v0 design](../1-product/design/2026-10-17-asgard-v0-design.md), §3.4 item 4 and §5.1). **Optional:
  the user gives the same inputs ad hoc** for a product with no Asgard company behind it (a brief's own palette,
  fonts, references), in the same shape, so the rest of the graph does not care where they came from. Then a part
  of the graph only UI realms need (the founder's idea), starting at the spec phase: a UI design stage (screens,
  flows, layout, built from the design language) whose output the web tasks and a UI reviewer read; the design
  language applied through `midgard-react`'s template (tokens, base components); visual checks (screenshots against
  the design, accessibility) next to B-194's product gate.
- **Status:** the founder's review of proof run 1's product, 2026-10-26. Proposed fix: change
  2026-10-27-product-ui-from-design-system.

### B-196: the factory writes its own names and files into the products it builds

- **Where:** Odin's init and pointer moves (`umbrella.yaml`, `REPOS.md`, `docs/leaves.yaml` and `.ygg/` at the top
  of a product's repos), the realm templates and prompts (realm names in `AGENTS.md`, code comments, scripts), and
  the graph's documents (the spec and plan name `ygg`, realms and checks).
- **Problem:** the founder's rule (2026-10-26): for an end user, no Ouroboric name (Ouroboric, Yggdrasil, Asgard,
  the components, the realms) may appear in the user's files; configuration the tools need lives in `.ouroboric/`
  at the repository's root, and only there. Proof run 1's client gallery, pushed to its owner's organisation,
  breaks it in 12 of 18 files of the umbrella, 36 of 94 of the API and 14 of 74 of the web app.
- **Fix:** Odin writes its files under `.ouroboric/` (the instance tree, the leaves, the impact index, the release
  folder); realm templates and prompts name no factory part in what they write; a leak check (the names outside
  `.ouroboric/`) in every product's check ladder. Asgard's company template already follows the rule and tests it
  (ouroboric-dev/asgard#12). Test: a run's product repos hold no factory name outside `.ouroboric/`.
- **Status:** proved (proof run 1's product, counted 2026-10-26); the founder's rule.

Source of items B-197 to B-205: the first real company kickstart, with Asgard done by hand (the Asgard v0 design's
acceptance run, §9), 2026-10-26 and 2026-10-27. The company is not named here: its findings reach Ouroboric
anonymised. Each item is graded **Minor**. What the run already built is in asgard#12 to #17 and #19.

### B-197: the journey relies on GitHub features that the Free plan lacks for private repos

- **Where:** the Asgard v0 design §6.2 (approval by merging a pull request on a protected `main`, push protection
  for secrets), the company template's CI.
- **Problem:** on GitHub's Free plan, a private repository in an organisation has no branch protection, no rulesets,
  no secret scanning or push protection, and no Pages. Approval by merge is then a convention, not enforced, and the
  company's `checks` report on a pull request but can't block its merge.
- **Fix:** a script that reads an organisation's plan and settings and says what the journey loses without each
  feature; the journey states what each plan allows; a short guide for creating the organisation, which GitHub's
  API can't do.
- **Status:** proved (HTTP 403 on branch protection and rulesets, empty `security_and_analysis`, 2026-10-26).

### B-198: step 4's name screening checks the domain, not the GitHub handle's rules

- **Where:** the Asgard v0 design §6.1 (step 4, Name), the journey's name checks.
- **Problem:** a GitHub organisation's name can't hold a dot, so a company named after its domain (`name.tld`)
  gets a different handle (`name-tld`). The run created the organisation before step 1, because the name was known.
- **Fix:** the name checks include the GitHub handle's rules and availability; the journey allows the organisation
  to come first when the founder already has the name.
- **Status:** proved (the run's organisation, 2026-10-26).

### B-199: a product built before its company has no way into the company

- **Where:** the Asgard v0 design's order (company kickstart, then product kickstart, then build).
- **Problem:** the run's product was built first, from a brief, with no company charter or brand. The company
  kickstart has no step to take it in.
- **Fix:** an import step that writes the product's charter from its design doc, checks it against the new
  company charter, and records the product in the company's portfolio.
- **Status:** proved (the run's order, 2026-10-26).

### B-200: publishing a factory-built product to a company's organisation is done by hand

- **Where:** a product's umbrella and leaves after a run; `umbrella.yaml` and `.gitmodules`.
- **Problem:** the operator created the repositories, rewrote the umbrella's owner and submodule URLs, scanned the
  histories for secrets, pushed, and checked a recursive clone, all by hand.
- **Fix:** a script that does those steps with the organisation's settings and fails on a leak or a broken clone.
- **Status:** proved (done by hand, 2026-10-26).

### B-201: creating a company's repository around `new-company.sh` is done by hand

- **Where:** `asgard/scripts/new-company.sh`.
- **Problem:** the script scaffolds a folder and stops. Creating the private repository in the founder's
  organisation, the first commit, the secret scan and the push were done by hand.
- **Fix:** a step that does them in the founder's organisation, as her account, with no Ouroboric identity.
- **Status:** proved (done by hand, 2026-10-26).

### B-202: the founder can't see the pages she reviews

- **Where:** `asgard/scripts/company-site.sh`, the Asgard v0 design §6.2.
- **Problem:** the company's docs render as pages on 127.0.0.1 only. The founder never runs a command, so she can't
  open them, and the brand board (step 6) has the same problem. A private repository on the Free plan gets no Pages,
  and Pages on paid plans below Enterprise Cloud are public.
- **Fix:** a private preview per pull request, with access control, on an account the founder owns, chosen with its
  cost in view; the pull request links the rendered page.
- **Status:** reasoned (the operator chose localhost for now, 2026-10-26).

### B-203: bringing template changes into an existing company is done by hand

- **Where:** `asgard/scripts/new-company.sh`, a company's `.ouroboric/company.yaml` (`template:`).
- **Problem:** each template change was brought in by scaffolding afresh beside the repository, comparing, copying,
  and updating the pin. Twice the pin named a pull request's commit, which needed a second change after the merge.
- **Fix:** a script that compares a company with a fresh scaffold, applies what the founder hasn't changed, flags
  what she has, and records a merged commit as the pin.
- **Status:** proved (done by hand three times, 2026-10-26).

### B-204: the company template keeps its own copy of the base CI's lint pieces

- **Where:** `asgard/templates/company/core/.pre-commit-config.yaml`, `.markdownlint.yaml`, `.yamllint.yaml`;
  `ouroboric/scripts/templates/ci/`.
- **Problem:** a bump of a base CI piece needs a second change in the template. `company-checks.test.sh` catches the
  drift, but doesn't fix it.
- **Fix:** the template takes the pieces from the base CI when it scaffolds, or `add-ci.sh` can write them without
  its own workflow and comments.
- **Status:** reasoned.

### B-205: the company's docs rung leaves out prose rules and required sections

- **Where:** `asgard/templates/company/core/.ouroboric/checks/docs-check.py`; the docs standard §6.
- **Problem:** the docs standard's docs rung checks prose per writing style (Vale) and the required sections per
  document. The company's check does neither.
- **Fix:** add both, with the styles' rules, test first.
- **Status:** reasoned.

Source of items B-206 to B-215: the local models plan (`plans/2026-10-25-local-models/`) and its setup change, from
their task and whole-branch reviews and from proof run 1 (`20261025-113131-8e9cb7`), whose reviewer ran on the local
model from T012. Pinned to `gungnir` `5935d57`, `gleipnir` `d1a5eb7`, `odin` `abf44b9`, `voluspa` `fc84ff0` and
`ouroboric` `bfeae79`.

### B-213: no runbook sets up the engine on a new machine

- **Where:** `docs/3-using/operations/`.
- **Problem:** the Podman machine, the WSL bind mount (`/mnt/wsl/ygg-bind`, gone after a WSL restart), the
  devcontainer CLI and the `XDG_RUNTIME_DIR` fix are set up by hand. The local models guide names this gap.
- **Fix:** an install runbook, or a script beside `ygg-gpu.sh` that checks and sets them up.
- **Status:** proved (each was hit on the founder's machine, 2026-10-25 to 27).

Source of item B-216: the change proposal for B-209 (`changes/2026-10-27-firewall-resolvers/`), pinned to
`gleipnir` `d1a5eb7`.

### B-216: a container on an internal network has a DNS-only channel out

- **Where:** the sandbox's `services` network and the model server's network (internal, `gleipnir/sandbox/config.go`);
  aardvark-dns, which serves each network's names.
- **Problem:** on an internal network, aardvark-dns still forwards names it does not own to the host's resolver. A
  service container, or the model server, has no route out but can send data out in DNS queries, and read answers.
  The work container is not affected: its DNS goes to the firewall's dnsmasq, which answers only the allowed names.
- **Fix:** find a netavark or aardvark-dns setting that stops forwarding on an internal network while the
  network's own names still resolve, and prove it on the real engine; else state the residual risk in the spec.
- **Status:** reasoned (B-209's integration test proves the forwarding, not its use as a channel).

### B-217: a product's theme does not come from its company's design tokens

- **Where:** `midgard-react/templates/web/src/index.css` (only `@import "tailwindcss"`) and `components.json`
  (shadcn/ui with `baseColor: neutral`); the company's `docs/7-branding/identity/tokens.json`.
- **Problem:** a company sets its palette, typefaces and foundations at the kickstart's brand stop, and the docs
  standard says the identity is an input to the build, but a new web product starts on stock Tailwind and a neutral
  theme. Nothing maps the company's tokens to the product's theme variables, and no check notices a product that
  ignores them. It is part of why products look generic (B-195).
- **Fix:** read the token contract (change 2026-10-27-asgard-design-system, brand tools spec §5.5): generate the
  product's theme (Tailwind theme and shadcn/ui variables) from the company's `tokens.json` and `fonts.css`, and add a
  check that the theme matches the tokens. Test: a product scaffolded for a company with a set palette shows that
  palette and its typefaces.
- **Status:** proved (the template, read 2026-10-27); readiness item RB-25 in the change.

Source of items B-218 to B-220: the reviews of gleipnir#28 and ouroboric#92, pinned to `gleipnir` `acdc891` and
`ouroboric` `a2573b3`.

### B-218: `removePod` reads any failure of `podman pod exists` as "no pod"

- **Where:** `gleipnir/sandbox/driver.go` `removePod`; doctor's `RemovePod` in `leftover.go`.
- **Problem:** a transient engine error from `podman pod exists` counts as "no pod". A sandbox with a service down then
  takes the `rm --depend` path that B-206 avoids. `network rm -f` and `ygg doctor` catch what is left.
- **Fix:** treat only exit 1 as "no pod", test first.
- **Status:** reasoned (the whole-branch review of gleipnir#28).

### B-219: the libpod `rm --depend` bug behind B-206 is not reported upstream

- **Where:** podman (libpod 5.7.1), `rm --depend`.
- **Problem:** `rm --depend` mishandles the dependency diamond a service makes. gleipnir works around it, and the
  bug stays open for every other user.
- **Fix:** report it with the reproduction. The founder decides; it is an outside action.
- **Status:** proved (B-206's reproduction).

### B-220: a single-word `YGG_CMD` that resolves to nothing says it is used unchecked

- **Where:** `ouroboric/scripts/ygg-build-facts.sh` (`ygg_guard`).
- **Problem:** the message is "is not one executable file: it is used without checking", not "not found". Callers
  fail later, so nothing runs unchecked, but the message misleads.
- **Fix:** say "not found".
- **Status:** reasoned (the whole-branch review of ouroboric#92).

Source of items B-221 to B-223: LM-T07's review, the review of gleipnir#32 and the turn-cap change's T5, pinned to
`gleipnir` `cef721e`, `voluspa` `fc84ff0` and `ouroboric` `a2573b3`.

### B-221: the model server's container runs as root

- **Where:** `gleipnir/sandbox/assets/Containerfile.models` (no `USER`); `ouroboric/scripts/ygg-models.sh` (`start`).
- **Problem:** the model server runs as root in its container. Under rootless Podman, root in the container is the
  operator's user, and the container runs with `--cap-drop=ALL` and `no-new-privileges`, so the risk is small. Another
  user may not read the weights or the GPU devices.
- **Fix:** prove a non-root user on the real engine with the GPU (it needs a restart of the shared server), then set
  it.
- **Status:** reasoned (LM-T07's review; split from B-215).

### B-222: the model gate has no idle timeout for keep-alive connections

- **Where:** `gleipnir/sandbox/assets/modelgate/main.go` (the `http.Server` in `main`).
- **Problem:** a keep-alive connection that finished a request stays open with no limit. Every refusal closes its
  connection, so only successful requests leave one open.
- **Fix:** set `IdleTimeout`, test first.
- **Status:** reasoned (gleipnir#32's review).

### B-223: the turn cap's value for the loop reviewers is not measured

- **Where:** `voluspa/software/graph.yaml` (the loop reviewers' `max_turns: 20`).
- **Problem:** B-207's change tells a session its turn budget and repairs a capped one with its notes, but the cap
  itself is the old guess. Proof run 1's local reviewer used 20 to 22 turns against it.
- **Fix:** run the reviewer bench (`ouroboric/scripts/ygg-reviewer-bench.sh`, `--dry-run` first; it costs money) on
  the local model after the turn-cap change, and set the value from it, in a voluspa change.
- **Status:** reasoned (the turn-cap proposal's T5).

### B-224: a company's design system is copied into each product, not depended on

- **Where:** v0 spec §4.1 (the design input); change 2026-10-27-product-ui-from-design-system.
- **Problem:** a company's repository holds the source of its design system, and each product keeps a copy of one
  version of its identity folder, treated as if it were a dependency. It has no version or release of its own, no
  update step and no way to see which products are behind. Two copies sit in each product.
- **Fix:** make the design system a real dependency: published from the company's repository with a version, pinned
  by each product, and updated like any other dependency, with the UI checks run on the new version.
- **Status:** reasoned (the founder, 2026-12-05, accepting the copy for now).

Source of items B-225 and B-226: the screen model change
([proposal](changes/2026-12-05-screen-model/proposal.md#what-a-second-run-does-today), SM-T00), read in `odin` at
`8c5d59b`. Nothing was run.

### B-225: `design`, `spec` and `plan` do not see the product that exists

- **Where:** `voluspa/software/graph.yaml` (the inputs of `design`, `spec` and `plan`); `odin/internal/run`.
- **Problem:** no planning node reads the existing code, an earlier spec or the existing API: the graph gives
  `design` the brief and the decisions, `spec` the design, and `plan` the new documents. So a second spec is written as
  if the product were new, unless the brief says otherwise. A task's contract is written without sight of the routes
  that exist, and the web implementer is told to copy it exactly into the leaf; both contract rungs list breaking
  changes without failing on them. The screen model change closes the gap for `ui-design` only (`earlier_ui`).
- **Fix:** a change proposal of its own, after the proof run UI-T10 and before anyone relies on a run that adds a
  feature to a product (the founder, 2026-12-05). SM-T09's smoke adds here what its second run shows.
- **Seen in the smoke** (SM-T09, scripted agents on the real engine, 2026-12-06): the second run's `design` and `spec`
  prompts name nothing of the existing product, so a second spec is written as if the product were new; only `ui-design`
  sees the first run (its input `earlier_ui`, and the gate page `ui.md` shows "Compared with the earlier designs").
  The second run kept the web leaf, wrote two specs and two designs, and rewrote `docs/leaves.yaml` in two commits.
- **Status:** reasoned (the code and the graph, read).

### B-226: a second run of the `software` graph on one project is unproven

- **Where:** `odin/internal/run` (`tree_test.go` runs a second time on the toy graph only; `publication`,
  `writeFeatures`, `publishUI`, `copyDocument`, `copyDesign`).
- **Problem:** no test was found that runs the `software` graph twice on one project. By the code, a second run writes
  over `docs/leaves.yaml` and `.factory/features.json`; a UI design with the same date and slug writes over the earlier
  folder, and its extra pages stay. A different design input replaces each UI leaf's `design/`, and no test of that
  across two runs was found.
- **Fix:** a test, with scripted agents, that runs the `software` graph twice on one project and states what the
  second run keeps, replaces and refuses; fix what it shows. SM-T09's smoke is a first run of it.
- **Seen in the smoke** (SM-T09, 2026-12-06): a second run overwrote `.factory/features.json` and rewrote
  `docs/leaves.yaml`; the web leaf was kept. The test the fix asks for is still to write.
- **Status:** reasoned (the code, read).

Source of item B-227: the reviewer screenshots change
([proposal](changes/2026-12-05-reviewer-screenshots/proposal.md#which-models-read-images), RS-T00), checked on
2026-12-05 against the versions that `gleipnir` pins. No session was run.

### B-227: a local model cannot review screens, because it gets no images

- **Where:** `gleipnir/opencode` (`ConfigJSON`, the configuration of a `local/<name>` model); the example model list
  and the model server (change [local models](plans/2026-10-25-local-models/plan.md)).
- **Problem:** the local configuration declares no input modalities, and OpenCode then replaces an image with the text
  "this model does not support image input" (read in OpenCode 1.18.32's bundled code). The example model list loads no
  projector file (`mmproj`). So a UI product's spec-compliance and quality reviewers, which get pictures of the screens
  (v0 spec §5, §9.5), cannot be local models.
- **Fix:** a change of its own, after the reviewer screenshots change (the founder, 2026-12-05: local images later):
  the example list loads the projector (the example's Hugging Face repository holds `mmproj-F16.gguf`, 928 MB), a
  `local/` role with `images: true` declares image input, and a session proves that an attached picture reaches the
  model, with the GPU memory it takes measured.
- **Status:** reasoned (the binary and the example list, read).

Source of item B-228: a rehearsal of the OpenCode adapter against a stand-in model server on the loopback address,
2026-12-06, at `gleipnir` `963c158`.

### B-228: OpenCode's step limit does not stop a model that keeps calling tools

- **Where:** `gleipnir/opencode/opencode.go` (`finishConfig` sets `agent.build.steps`; the turn-limit comment in
  `Run`) and `gleipnir/docs/architecture.md` (the `turn-limit` bullet).
- **Problem:** both say that at its step limit OpenCode runs one last step with the tools turned off. In the rehearsal,
  with `steps: 2` and a stand-in that answered every request with a tool call, OpenCode made 751 requests in about
  60 s, and the tools were still offered. So `max_turns` does not bound such a session, and what it spends on a model
  that is paid for.
- **Fix:** the adapter ends a session that goes over its turn cap itself, test first against a stand-in, and both
  texts say what OpenCode does. The founder decided on 2026-12-06 to fix it before the proof run UI-T10.
- **Status:** proved (reproduced against a stand-in, not a real model); fix in progress.
- **Still open after the fix** (gleipnir#36, read 2026-12-06): `sandbox/driver.go` drops a failed in-container kill after
  the context ends; Claude Code's `--max-turns` was not tried against a stand-in; cache reads and the title request
  count against no cap; an agent the model starts from a shell is not stopped. Text that still says "tools turned off":
  `docs/2-engineering/changes/2026-10-27-turn-cap/proposal.md` (line 20) and a comment in `jormungandr` `prompt.go`
  ("last step has no tools"). `odin`'s turn-limit repair may get no notes after a capped session.

Source of items B-229 to B-232: found while building the changes of 2026-12-05; read at `midgard-react` `01d710f`,
`odin` `c625c10` and `asgard` `42fafb5`.

### B-229: a product created from the web template fails `reuse lint`

- **Where:** `midgard-react/templates/web` (a `LICENSE`, and no `REUSE.toml`, `LICENSES/` or file headers).
- **Problem:** `reuse lint` on a fresh export of the template finds licence information in none of its 44 files, so a
  product created from it starts non-compliant.
- **Fix:** the template, or the step that creates the leaf, declares the licence of every file, those of the design
  copy at `design/` included (its fonts keep their own licences); a test runs `reuse lint` on a created leaf.
- **Status:** proved for the template (`reuse lint` run on an export of it); a leaf created by a run was not linted.

### B-230: `ygg bridge` has no `--design`

- **Where:** `odin/internal/cli/bridge.go` (`bridge`'s flags and the arguments it gives `run`).
- **Problem:** `ygg run` takes `--design DIR`, and the `software` graph pack declares `design_input`. `ygg bridge`
  accepts only `--config`, `--graph`, `--work` and the common flags, and passes no design input on, so by the code a
  bridge run of the `software` graph is refused at start.
- **Fix:** `ygg bridge` takes `--design` and passes it to the run, with a test; `bench/harbor` gives it.
- **Status:** reasoned (the code, read).

### B-231: the company board tool overwrites a filled-in email signature with placeholders

- **Where:** Asgard's `scripts/brand/design.py` (`applications_md`).
- **Problem:** each time the board is made, it writes `applications/email-signature.html` again with `Your name`,
  `Your role` and `example.com`. What a person filled in by hand there is lost.
- **Fix:** keep what a person filled in: take the values from an input of the company's repository, or do not
  overwrite a signature that no longer holds the placeholders; test first.
- **Status:** reasoned (the code, read).

### B-232: the earlier designs will not show a screen's address or its failure states

- **Where:** `odin/internal/engine/earlierui.go` (`parseEarlier` reads named fields only); changes
  [screen model](changes/2026-12-05-screen-model/tasks.md) (SM-T06) and
  [reviewer screenshots](changes/2026-12-05-reviewer-screenshots/tasks.md).
- **Problem:** the reviewer screenshots change adds `address` and `states` to a screen of `ygg.ui/v1`. SM-T06 merged
  first and ignores fields it does not know, and no task of the screenshots change names the `earlier_ui` list. So a
  later `ui-design` would not see where an earlier screen lives or which failures it shows.
- **Fix:** once the schema has the fields, the `earlier_ui` section shows each screen's address and failure states; a
  record without them still reads. Test first.
- **Status:** reasoned (the code and both changes' tasks, read).

### B-234: the capture rung and the mock: examples come only from the plan, and real Prism is not run in tests

- **Where:** `midgard-react` (the capture rung and its mock of the API); `gleipnir/scripted` (the scripted implementer);
  change [reviewer screenshots](changes/2026-12-05-reviewer-screenshots/tasks.md) (RS-T08, RS-T13).
- **Problem:** the mock answers the success example of the contract only if the plan supplies examples. The scripted
  implementer does not write the plan's examples into the leaf's contract, so a scripted run does not exercise that
  path. The tests use a stub of Prism, and the real Prism is not run in them.
- **Fix:** have the scripted implementer write the plan's examples into the contract, and add one test, or one smoke
  step, that runs the real Prism. Test first.
- **Status:** reasoned (the rung, the mock and the scripted adapter, read).

Source of items B-237 to B-240: the change
[the UI design laid out, measured and reviewed](changes/2026-12-07-ui-design-quality/proposal.md) and its trial
(2026-12-07) on the design of run `20261207-000919-168588`.

### B-237: the designer session cannot see a picture of its own page

- **Where:** the `ui-screen` sessions of the UI design stage: `odin` (the fanout and what it gives a session that is
  asked again) and `gleipnir` (the session's sandbox); the change above, "Not in this change" and the founder's Q5.
- **Problem:** a screen session writes markup and never sees it drawn. When the measured check or the review sends
  it back, it gets words only. A picture needs a browser in the session's sandbox and a designer model that reads
  images.
- **Fix:** give a session that is asked again the pictures of its last answer, or let it draw its page in its
  sandbox, and require a `designer` model that reads images. It changes behavior the spec states, so it goes through
  a change proposal. Decide after the runs of UI-Q08 and UI-Q11 show what words alone do.
  The run of UI-Q08 (2026-12-08): words alone repaired all 4 screens that the measured check sent back, 3 with one
  more session and 1 with two.
- **Status:** reasoned (the founder's decision of 2026-12-07: words, not pictures, in that change).

### B-239: the check tool of a screen session cannot read the outline and the recipes

- **Where:** `gleipnir` `sandbox/assets/ygg-submit.mjs` (the rules it skips for a `ygg.ui-screen/v1`); `odin`
  `internal/engine/scratch.go` (`seedScratch`: what a screen session's workspace holds).
- **Problem:** the outline and the recipes reach a screen session only in its prompt, not as files. So `check` and
  `submit` accept a screen's answer that the engine then refuses: a link to a screen the outline does not hold, a
  listed product component with no recipe, a part its recipe lacks, and a state or a component that is not the
  outline's for that screen. The session learns it only after it ended, and the screen costs one more session.
- **Fix:** Odin writes the kept `ygg.ui-outline/v1` and `ygg.ui-recipes/v1` as JSON at fixed paths of the workspace
  of a node whose output is `ygg.ui-screen/v1`, in a folder that `inputFiles` does not empty; the tool reads them,
  each a regular file of at most 4 MiB, and applies the same rules, with parity fixtures. Test first. Decide after
  the run of UI-Q08 shows how often these refusals happen.
  The run of UI-Q08 (2026-12-08) had none of them in 9 screens and 15 sessions.
- **Status:** reasoned ([gleipnir#49](https://github.com/ouroboric-dev/gleipnir/pull/49) closed the rules that need
  only the design input, and lists these as the ones left).

### B-240: the test that runs the real graph and realms skips in CI

- **Where:** `odin` `internal/cli/realms_content_test.go`
  (`TestTheRealRealmsBuildAProductFromABriefWithScriptedAgents`); the three proofs of the process library in
  `internal/cli/process_proof_test.go` (criteria 1, 2 and 9), which skip the same way; the CI of `odin`, `voluspa` and
  `midgard-react`.
- **Problem:** the test runs only when the other repos lie beside `odin`, so it skips in CI. Nobody saw it break as
  the graph gained the UI stages, the capture rung and the measured check
  ([odin#90](https://github.com/ouroboric-dev/odin/pull/90) repaired it). On 2026-12-07 two pull requests that each
  passed CI failed it together: one counted the drawings of a run, the other added a drawing for each shell. A local
  run of the merged branches found it. A change of the graph or of a realm's pack that breaks Odin is also seen only
  by hand.
- **Fix:** run the test in CI beside the other repos at their `main`: in `odin`'s CI, and in the CI of `voluspa` and
  of each realm against `odin`'s `main`. It needs read access to the other repos from a workflow, which is a change
  of the workflows that a human pushes. The founder chose this fix over B-350's `embed.FS` (2026-12-10): it also runs
  the comparison of `voluspa/software` from libraries with the legacy pack, field by field.
- **Status:** proved (the failure of the merged branches, before the fix in odin#90).

### B-242: a person cannot see where a run is on its graph

- **Where:** the graph editor (`ygg graph`), design doc
  [§8](../1-product/design/2026-12-08-graph-editor-design.md#8-later-not-now), "A run on the map"; `odin`
  `internal/run` (what a run writes under `<project>/.factory/runs/<run id>/`).
- **Problem:** a run's progress is text only: `ygg status <run> --watch`, `ygg board` and `ygg metrics <run>`. On
  2026-12-07 the founder followed a run of 40 minutes from a phone and had to ask a session for its state, which
  the session read from the ledger with a script. What was hard to see, the most useful first:
  - the stage the run is in, and for how long;
  - a `fanout` as a table of its items, each with its attempt and its pass or its count of faults;
  - the spend against the cap of `budget.per_run`;
  - the kept pictures as they arrive;
  - a long quiet stretch that is a session at work, not a hang.
- **Fix:** a fourth slice of the graph editor, **watch**, with its own spec. `ygg graph --run <run id>` opens the
  page on the graph the run pinned, with the run's state on the map. It changes nothing: no edit, no approval, no
  rejection, no resume.
  - **The seam stays.** Odin builds one typed document of Gungnir, a run's view, from `run.json` and
    `ledger.jsonl`; the page draws it and holds no rule. The ledger's node ids are session keys, not graph nodes: a
    `fanout` item (`ui-screen-<screen id>`), a shell drawn alone (`<outline id>--shell-<name>`), a task's node
    after the plan expands a `foreach`, a loop's reviewer. Odin names those keys, so Odin maps each to its node of
    the graph, and the page never parses a key.
  - **The map.** A node is waiting, running, done, failed or paused; a loop shows its attempt; a gate that waits
    shows the text a person reads at it. A `fanout` and an expanded `foreach` open as a table of their items in
    the side panel, with attempt, result and open findings. A node the page has no place for is listed, never
    dropped.
  - **Beside the map.** The stage and the time in it; the spend against the cap, from the figures `ygg metrics`
    gives; the kept pictures of a measured check; the time since the last event against the role's `inactivity`.
  - **The graph is the run's.** The page loads the pack `run.json` pins, and says so when the pack on disk no
    longer matches the run's hash.
  - **A live run.** The page asks the server again on a timer; no new dependency. A half-written last line of
    the ledger is not an error ([B-011](#b-011-doctor-reports-a-live-runs-half-written-ledger-line-as-an-error)).
  - **What the server never reads:** a `grade` folder, `grade.log`, a score's scenarios, and `factory.env`.
  - **A fixture.** A scripted run that stops at a gate with a `fanout` drawn, made by the test, with no brand of a
    real company in it.
- **Open, for the founder:** the page serves on this machine only, so it does not reach a phone. `ygg review` has
  `--export <file>` for an owner on another device; the same flag here gives one picture of the run at a moment,
  not a live view. A live view on another device means a server that other machines reach, which is a security
  decision this item does not take.
- **Order:** after slice 1 (see) of the graph editor. It does not wait for slices 2 and 3.
- **Status:** reasoned (the run of 2026-12-07; no probe). Taken over on 2026-12-09 by the design
  [a run on the map](../1-product/design/2026-12-09-graph-editor-watch-design.md), which settles the open question
  for its first version: this machine only.
  Slice 4 (watch) took it over: spec
  [a run on the map](specs/2026-12-09-graph-editor-watch.md). What it leaves out is B-311.
  Done on 2026-12-09: slice 4 is merged (odin#120 to #129) and the founder's check passed (criterion 16).

### B-243: a refusal of a node with two unknown keys does not say the same words twice

- **Where:** `gungnir` `schema/contract.go` (`pointers`: the sentences of a validation are sorted, the words inside
  one sentence are the validator's); `schema/graph.go` (`ParseGraph`).
- **Problem:** the JSON Schema validator lists a node's unknown keys in the order of a Go map: `additional
  properties 'colour', 'shape' not allowed` in one call and `'shape', 'colour'` in the next. A graph node is tried
  against each kind's branch, and each branch draws its own order, so one refusal holds many such sentences. The
  same `graph.yaml` gave 20 different refusals in 20 calls of `ParseGraph` in one process. One unknown key is
  stable. So a refusal of `ygg run` is not the same text twice, a test cannot compare it whole, and the graph
  editor's verdict, which shows the refusal unchanged, changes when the page asks again.
- **Fix:** in `pointers`, sort the names inside an "additional properties" sentence before the sentences are
  sorted (or build that sentence from the validator's own list of names, sorted). Test first: a node with two
  unknown keys gives the same refusal in 50 calls.
- **Status:** proved (a `grade` node with `colour: red` and `shape: round`: 20 refusals in 20 calls, task GE-T04
  of the graph editor's plan).

### B-244: the tests of the graph editor's layout do not run in CI

- **Where:** `odin` `.github/workflows/ci.yml` (the job runs in a Go image with no Node);
  `internal/graphserve/layout_test.go` (`TestLayout`, `TestLargeViewMadeAgain`); the tests of
  `internal/gate/uireview` that run a script in Node skip in the same way.
- **Problem:** the layout is a JavaScript file, and its tests run it in Node and skip where Node is not
  installed. CI has no Node, so a change to `layout.js`, to its checker or to the generated view passes the
  required check untested. The tests run only on a machine that has Node.
- **Fix:** give the CI job a pinned Node (an image that holds both, or a setup step with a pinned action), and
  make the tests fail, not skip, when CI is set and Node is missing. Decide with the founder first: it adds a
  tool to the required check.
- **Status:** reasoned (the review of task GE-T10 of the graph editor's plan read `ci.yml`; no CI run was
  read).

### B-245: an id the graph contract accepts can break the view contract

- **Where:** `gungnir` `schema/graph.schema.json` (`$defs/id` has a pattern and no length);
  `schema/graph-view.schema.json` (a node's `id` and a ref's ends have `maxLength` 200).
- **Problem:** `ParseGraph` accepts a node id of 201 characters. The view of that graph does not validate
  (`/nodes/0/id maxLength: got 201, want 200`), so the graph editor's model returns an error for a graph a run
  accepts. No real graph has such an id.
- **Fix:** give `$defs/id` of the graph schema, and the other schemas that hold an id, the same limit as the view
  (or a shorter one), with a test for an id at the limit and one over it.
- **Status:** proved (a probe in the review of task GE-T04: a 201-character id is accepted by `ParseGraph` and
  refused by the view schema).

Source of items B-241, B-253 and B-254: the paid dry run of UI-Q08 (2026-12-08, run `20261207-233144-8fdffa`) of
the change [the UI design laid out, measured and reviewed](changes/2026-12-07-ui-design-quality/proposal.md).

### B-241: doctor warns that a scripted role reads no images when its script says it does

- **Where:** `odin` `internal/cli/doctor.go` (the warning of a role that declares the input screens);
  `internal/engine/screens.go` (`ReadsImages`, what doctor asks, and `readsImages`, what a run asks).
- **Problem:** a run asks the adapter itself, and a scripted adapter whose script says `images: true` reads images.
  Doctor asks `ReadsImages`, which reads `factory.yaml` only and answers no for every scripted role. So doctor warns
  that "a run with a user interface is refused" for a config that the run accepts. On 2026-12-08 the dry run's
  config had that warning, and the run was not refused.
- **Fix:** for a scripted role, doctor reads the `images` of the script the role names, or says that it cannot tell
  when the script is not readable. Test first.
- **Status:** proved (the doctor output and the run of 2026-12-08).

### B-254: a link that stands alone is lower than the measured check asks

- **Where:** `asgard` `scripts/brand/recipes.css` (`.ds-link`: it sets no height); `odin`
  `internal/uimeasure/rules.js` (`low-link`: a link that stands alone, not in a line of text, under 24 pixels);
  `voluspa` `software/prompts/ui-screen.md`.
- **Problem:** a `ds-link` alone in a `ds-row` or a `ds-stack` is as high as its line of text, 21 pixels with the
  reference stylesheet. In the run of UI-Q08, 3 of the 4 screens that were asked again had this fault in their first
  answer (`forgot`, `reset`, `gallery`), and `gallery` still had it in its second. Each was one more session: 2.5 to
  10 minutes and about $0.12. The session cannot see the height; it finds a fix by trial.
- **Fix:** the recipe gives a link that stands alone the height the rule asks (a `ds-link` that is a child of a
  `ds-row` or a `ds-stack`), so the fault cannot be written. A sentence in the prompt is the weaker fix. It changes
  the brand reference, so every design input is made again after it.
- **Status:** proved (the manifests of the run's kept pictures).

Source of items B-246 to B-252 and B-255: the retro of that run's design stage (2026-12-08), from its transcripts and
its ledger. The stage cost $2.17 in 59 minutes over 17 sessions: $1.10 for output (321,521 of its 367,279 output tokens
were reasoning), $0.68 for cache reads (each step reads the whole session again), $0.39 for new input. The 6 sessions
that asked a screen again cost $0.94 and 27 minutes. A session with no refused check took 5 steps, about 50 seconds
and $0.04.

### B-255: a screen that is asked again starts from nothing

- **Where:** `odin` `internal/engine` (the fanout: the workspace and the prompt of a screen session that is asked
  again); `voluspa` `software/prompts/ui-screen.md`.
- **Problem:** the session that answers again gets the findings in words and an empty `out/`. It reads the
  stylesheet again and writes the whole screen again. `reset` cost $0.035 the first time and $0.097 the second, for
  one link; `forgot` $0.041 and $0.097. A whole new answer can also bring a new fault: the second answer of
  `gallery` kept its fault and added a line that was too long.
- **Fix:** Odin puts the last answer in the workspace as the draft, and the prompt of a session that is asked again
  says to change what the findings name and nothing else. Test first.
- **Status:** proved (the transcripts of the run).

### B-246: the measured check speaks only after the session ended

- **Where:** `odin` `internal/engine` (the measured step of the fanout, the render sandbox); `gleipnir`
  `sandbox/assets/ygg-submit.mjs` (`check` reads the static rules only).
- **Problem:** a session checks its draft as often as it likes, and the tool cannot draw it. A fault that only a
  drawing shows (a low link, two controls too near, a long line) costs a whole new session: 2.5 to 10 minutes and
  $0.10 to $0.30, where one more step of the same session is seconds and about a cent.
- **Fix:** to decide in a change proposal, with
  [B-237](#b-237-the-designer-session-cannot-see-a-picture-of-its-own-page): the session's `check` asks Odin to draw
  the draft in the render sandbox and gets the findings back, a bounded number of times. The session's sandbox has no
  browser and no way out, so the request goes through a file or the tool's own channel, which is the design question.
- **Status:** reasoned (the run's times and costs).

### B-247: a boolean attribute with no value refuses a prototype

- **Where:** `gungnir` `schema/ui_prototype.go` (the markup is read as well-formed XHTML); `gleipnir`
  `sandbox/assets/ygg-submit.mjs` (the same rule in the session's tool).
- **Problem:** the model writes `required`, `checked` and `hidden` as HTML does, with no value. It was the reason
  of 8 of the 14 checks that a session's tool refused, in 7 of the 17 sessions. Each costs two steps or more.
- **Fix:** both readers take a bare attribute when it is one of HTML's boolean attributes, and read it as
  `name=""`. Any other bare attribute is still refused. Parity fixtures for the two readers. Test first.
- **Status:** proved (the transcripts of the run).

### B-248: a prototype is markup inside a JSON string

- **Where:** `gungnir` `schema` (`ygg.ui-screen/v1`: `prototype` and each state's `prototype` are strings);
  `gleipnir` `sandbox/assets/ygg-submit.mjs`; `voluspa` `software/prompts/ui-screen.md`.
- **Problem:** the session writes a page of markup with every quote and every line end escaped. 4 of the 14
  refused checks were a broken JSON document, each right after an edit of the markup. Two sessions wrote their
  pages as `.html` files and a script of their own to join them into the answer.
- **Fix:** the session writes each page as a file (`out/<state>.html`) and a short JSON that names them; `submit`
  joins them into the contract's document, which stays as it is for Odin. It changes what a session is asked to
  write, so it goes through a change proposal.
- **Status:** proved (the refusals and the two sessions' own scripts).

### B-249: most of the design stage's output is reasoning

- **Where:** `factory.yaml` (`reasoning: low` on the roles `planner` and `designer`); `gleipnir`
  `opencode/opencode.go` (the role's `reasoning` becomes the provider's `effort`).
- **Problem:** with `reasoning: low`, 321,521 of the stage's 367,279 output tokens were reasoning: about $0.96 of
  $2.17, and most of the minutes. One session of `gallery` reasoned for 32,000 tokens, reached the limit of one
  answer and ended with nothing written: 4 minutes and $0.11 for a refused output.
- **Fix:** first measure, for it may cost quality: one screen with reasoning off and one with `low`, same input (a
  paid probe of a few cents, with the founder's yes). Then decide the roles' setting, and whether a step gets a
  bound on its reasoning that leaves room to write.
- **Status:** proved for the numbers (the transcripts' usage lines); the fix is reasoned.

### B-250: a paragraph with a class can pass the line limit

- **Where:** `asgard` `scripts/brand/` (the reference stylesheet limits the line of `.ds-page` paragraphs that
  have no class); `odin` `internal/uimeasure/rules.js` (`long-line`, 65 characters).
- **Problem:** `p.ds-message` is a paragraph with a class, so the limit does not reach it. At 1280 pixels a message
  ran to 69 characters and the measured check sent the screen back.
- **Fix:** the recipe of `ds-message` (and of any recipe that holds running text) takes the same limit, so the
  fault cannot be written. Like [B-254](#b-254-a-link-that-stands-alone-is-lower-than-the-measured-check-asks):
  where the stylesheet can make a measured fault impossible, it does.
- **Status:** proved (the manifest of the second answer of `gallery`).

### B-251: the engine check does not see a disk that is nearly full

- **Where:** `ouroboric` `scripts/ygg-engine.sh` (`check`, `env`).
- **Problem:** on 2026-12-07 the Windows drive that holds the Podman machine had 9 GB free. An image build ended
  with "server probably quit: unexpected EOF", the machine's file system gave I/O errors, and the machine had to be
  made again, which also dropped its images. `check` had passed. After a WSL restart there is also no
  `/run/user/<uid>`, and `check` fails until the shell sets `XDG_RUNTIME_DIR` by hand.
- **Fix:** `check` reads the free space where the engine keeps its data and warns under a bound (10 GB), and
  `sandbox build` is not started under it. `env` and `check` make a private runtime folder when the usual one is
  missing. Each with a test.
- **Status:** proved (the failed build and the recovery of 2026-12-07).

### B-252: the smoke of the design stage on the real engine is made by hand

- **Where:** `ouroboric` `scripts/` (`ygg-smoke-captures.sh` is the model); `odin` (every test of the render
  sandbox uses the fake engine).
- **Problem:** before the paid run, a scripted run on the real engine proved the render sandbox, the realm's
  browser and the rules, for free. It was a folder of files written for that night. It did not run the measuring
  script on its export, so a fault of that script
  ([ouroboric#100](https://github.com/ouroboric-dev/ouroboric/pull/100): 86 false findings) showed only on the
  paid run's export.
- **Fix:** `ygg-smoke-ui-design.sh`, with a test: the scripted answers of the Example Studio fixture, the real
  engine, to the UI gate; then the export, the measuring script on it, and the kept pictures counted. Run it
  before a paid run whenever the engine, an image or the rules changed.
- **Status:** proved (the smoke of 2026-12-07 and what it missed).

### B-253: only the graph says how many sessions of a fanout run together

- **Where:** `gungnir` `schema/graph.go` (`parallel` of a `fanout` node, 1 when unset); `voluspa`
  `software/graph.yaml` (`ui-design`: `parallel: 1`, "until a run shows that more is safe"); `factory.yaml`, which
  has no say.
- **Problem:** the run of UI-Q08 drew 9 screens one after another. Their first answers took 18 minutes and the
  paid part 59. Nothing in the run depended on the order: a screen's checks read the outline, the recipes and its
  own answer. How many sessions a provider takes at once differs for each operator (a rate limit, a budget, a local
  model server with one slot), and the graph's author cannot know it.
- **Fix:** the founder's direction (2026-12-08): a setting, for graphs and users differ. A proposal to decide in a
  change proposal, for it changes what the spec says of `factory.yaml`: the graph's `parallel` is the most its
  structure allows; a role in `factory.yaml` sets the most its provider takes (`parallel`, beside `inactivity`);
  Odin runs the lower of the two. Open: what applies when `factory.yaml` says nothing (the graph's number, or 1).
  Two facts for the proposal: the render sandbox draws one page at a time, so the measured check stays serial; the
  cap is checked before each session, so the overshoot grows from about one session to about one for each slot.
- **Status:** reasoned (the run's times; no run with `parallel` above 1 yet).

Source of items B-256 to B-270: the build that followed the dry run of UI-Q08 (2026-12-08), three runs on the same
approved design: `20261207-233144-8fdffa`, `20261208-070124-7f8dff` and `20261208-072415-eecfb4`. The first two each
gave up their first API task and, with it, the eleven tasks that depend on it: the whole API leaf. The third, in
key-points mode with an operator who decided each stop, landed six of 27 tasks in four and a half hours for about
$6 billed (the reviews; the implementer ran on a subscription): 37 implementer sessions and 70 reviews, six
escalations and four contract gates. B-262 to B-267 are what made it slow, and B-268 to B-270 are from its next
three tasks. Three reviewer sessions reached their cap of 20 turns and were asked again, which is more evidence
for B-223.

### B-256: the spec and the plan are written without the realms' rules

- **Where:** `voluspa` `software/graph.yaml` (the inputs of `spec` and `plan`: no realm) and `prompts/spec.md`,
  `prompts/plan.md` (a few realm facts copied in by hand: the ports, `start.sh`, the forwarding); `helheim-go` and
  `midgard-react` `templates/*/AGENTS.md` (the rules a leaf's agents follow); `gungnir` `schema/graph_types.go` (the
  sources a node may read).
- **Problem:** the spec said the API "checks that the bucket exists". The plan made of it, in the first API task,
  "the bucket is provisioned by the runtime; the API creates nothing". The Go realm's rule, in the leaf's
  `AGENTS.md`, says "At start the API makes the bucket `S3_BUCKET` when it is missing". The implementer followed the
  realm and said a person must decide. The spec-compliance reviewer held the task's words for three attempts, and
  the task was given up (run `20261208-070124-7f8dff`, $0.28). Neither author had seen the rule, and nothing
  compares a plan with the rules of the realms its tasks are built in.
- **Fix:** accepted 2026-12-08 ([change](changes/2026-12-08-given-up-tasks/proposal.md), tasks GU-T01 to
  GU-T04b and GU-T09). The spec's and the plan's authors read the rules of the realms they may use, as an input
  that Odin fills from the realms (`realm_rules`, not copied into prompts), and their prompts say a task never says
  otherwise and does not repeat them. Where a task and the leaf's rules still disagree, the leaf's rules win: the
  reviewer writes a note, not a finding, and a person's ruling reaches the reviewers.
- **Status:** proved (the three texts, and the ledger of that run).

### B-257: an unattended run gives up a whole leaf on one finding that a person had to decide

- **Where:** `odin` `internal/engine/loop.go` and `stages.go` (`blocksTasks`, `blockTask`, `skipBlocked`); spec §7.3.
- **Problem:** in unattended mode a loop that runs out of attempts blocks its task and every task that depends on
  it, and the run goes on. The first task of a leaf is the base of the others, so one open finding there gives up
  the leaf: twice in one day, 12 of 27 tasks, the first time on a fault of the factory's own image (B-259), the
  second on two instructions that contradict each other (B-256). The run then builds the other leaf against
  nothing and pays for its reviews. Only the operator who watches the ledger sees it in time.
- **Fix:** accepted 2026-12-08 ([change](changes/2026-12-08-given-up-tasks/proposal.md), task GU-T05). An
  unattended run stops at a loop that gave up when the config says `gates: { escalation: stop }`, and not by a
  rule of its own. A given-up task can be taken up later (B-258), so that going on costs nothing that is lost.
- **Status:** proved (both runs' ledgers; the third run, in key-points mode, stops at the same point for a
  decision).

### B-258: a task that was given up cannot be tried again in its run

- **Where:** `odin` `internal/engine/stages.go` (`setTask`: a blocked task stays blocked; `blockTask` keeps the
  work on `refs/ygg/<run>/blocked/<task>` and moves the position past the task); `internal/cli` (no command).
- **Problem:** once the cause of a given-up task is repaired (an image, a rule, a decision), the run has no way to
  take the task up again. A new run starts at the design and pays for it again, or needs a replay made by hand
  (B-260). A resume also refuses a realm that changed, so a repaired realm ends the run in any case.
- **Fix:** accepted 2026-12-08 ([change](changes/2026-12-08-given-up-tasks/proposal.md), tasks GU-T06 to
  GU-T08). `ygg retry <run> <task> [--reason TEXT]` makes the task, and the tasks blocked only because of it, to do
  again, and the run builds them from the leaf's `main`. A realm that changed is still refused: such a run needs a
  new run, which B-260 makes cheap.
- **Status:** proved (the code; the three runs).

### B-259: a known vulnerability in a realm's toolchain shows only on the first paid task

- **Where:** `helheim-go` `devcontainer/Containerfile` (the pinned Go image) and its `deps` check; `odin`
  `ygg doctor` and `ygg sandbox build`.
- **Problem:** GO-2026-6859 is in the standard library of Go 1.26.10, the image the realm pinned. It was published
  after the image was built. The `deps` check then refuses every Go task, and no product code can repair a
  toolchain: the first API task was given up after three attempts and the leaf with it (run
  `20261207-233144-8fdffa`). It happened before with 1.26.9 (GO-2026-6809). Nothing looks at the realm's own
  toolchain before a run spends money. The fix was a new pin
  ([helheim-go#17](https://github.com/ouroboric-dev/helheim-go/pull/17)), one day before the two weeks of RR-13.
- **Fix:** `ygg doctor` (or `ygg sandbox build`) runs the realm's `deps` check on the realm's own template in the
  built image, and warns before a run. A scheduled job in the realm's repository does the same on `main`, so the
  pin is moved before a run meets it.
- **Status:** proved (the scan of the given-up task's code: 1.26.10 reports it, 1.26.11 reports nothing).

### B-260: a run's accepted answers are replayed by hand

- **Where:** `gleipnir` `scripted/`; `odin` (no command); `ouroboric` `scripts/` (no script).
- **Problem:** to build again on the design the founder approved, without paying for it again, the run's kept
  outputs were turned into a script of the scripted agent by a program written that morning: every role scripted
  up to the first task, a pause there, the config changed, a resume. It worked: the joined UI design was the same
  file, byte for byte, in five minutes at no cost. Two things had to be found out: an answer may hold 262,144
  bytes and the plan was larger, so it had to be a submitted document; and the UI gate stops again, for a design
  that a person has approved already.
- **Fix:** a command or a script, with a test: from a run and a node, a new run that takes the earlier run's
  accepted outputs up to that node and starts the real roles there. It is the base of changing an approved
  product in steps: the founder asked (2026-12-08) whether the factory suits that.
- **Status:** proved (the replay of 2026-12-08, by hand).

### B-261: the refusal of a pointer move names a log the implementer cannot read

- **Where:** `odin` `internal/engine/engine.go` (`check %s failed: %v (output: %s)`, a path of the run's `logs/`
  on the host); the `refusal` input of the implementer.
- **Problem:** the acceptance check of the first API task failed: the product's start waited 60 seconds for the
  API, whose last line was "checking the bucket ygg-store: status 404" (the consequence of B-256). The task went
  back to its loop with the refusal "check accept failed: exit status 1", followed by the path of the log on the
  host. The implementer's sandbox does not hold that path. Its answer: "I made no code changes this attempt, because I
  couldn't read the acceptance log the refusal points to." The attempt and the reviews after it were paid for
  nothing (run `20261208-072415-eecfb4`).
- **Fix:** the refusal carries the end of the check's output (the last lines, cut to a size, as data), as a loop's
  check results do, and not only the path.
- **Status:** proved (the ledger and the log of that run).

### B-262: a person's reason stays in a loop's later attempts and hides the open findings

- **Where:** `odin` `internal/engine/inputs.go` (the `rejection` source: "A person sent the last attempt back at an
  approval point, and this is why"); `internal/engine/loop.go` (`dropLoopReasons`: the reason goes only when the
  loop passes).
- **Problem:** at the first stop of the second task the operator sent the work back with a reason that named one
  fault, a line that did not compile. The next attempt repaired it. Two attempts later the implementer was still
  told that the last attempt was sent back for that fault, found it repaired, changed no code and left eight open
  findings (run `20261208-072415-eecfb4`, attempt 6 of T002). The attempt and its reviews were paid for nothing.
  An operator who knows this writes a reason that stays true in every attempt ("fix every finding that is open"),
  which tells the implementer nothing.
- **Fix:** accepted 2026-12-08 ([review loop](changes/2026-12-08-review-loop/proposal.md), step 6, task RL-T04). The
  reason names the attempt before which it was given; a later attempt reads it as an earlier ruling and is told that
  the open findings are its work. It stays until the loop passes.
- **Status:** proved (the code, and the implementer's answer of that attempt in the ledger).

### B-263: three reviewers in sequence use up the three attempts

- **Where:** `voluspa` `software/graph.yaml` (the task loop: `attempts: 3`, the reviewers `spec-compliance`,
  `simplicity`, `quality`); `jormungandr` `loop.go` (the round ends at the first reviewer with a blocking finding).
- **Problem:** a reviewer looks for the first time only after the reviewers before it have passed, and each first
  look that finds something costs an attempt. With a failed check first, the third attempt is the first one the
  simplicity or the quality reviewer sees, and no attempt is left for what it finds. Four of the first seven tasks
  ended their three attempts that way and stopped for a person (T002, T004 twice, T007). In unattended mode each
  would have been given up, and its dependents with it (B-257).
- **Fix:** accepted 2026-12-08 ([review loop](changes/2026-12-08-review-loop/proposal.md), step 1, tasks RL-T01 and
  RL-T02). Every reviewer looks at each attempt that passes its checks, so the implementer gets every finding at
  once.
- **Status:** proved (the ledger of run `20261208-072415-eecfb4`: the attempts of T002, T004 and T007).

### B-264: the simplicity review does not end by itself

- **Where:** `voluspa` `software/prompts/reviewer-simplicity.md` and the skill `ponytail-review`; `gungnir`
  (the severities of a finding).
- **Problem:** in each round the simplicity reviewer raised new findings on what the last repair left: 4, 2 and 2
  on T002; 7, 2 and 1 on T004. The last one on T004 was a struct field that the repair of the round before had
  left written and not read: three lines, no change of behaviour, severity major, so it blocked the task at its
  seventh attempt and a person approved the work as it was. Each round is an implementer session and up to three
  reviews. Nothing says when a change is simple enough.
- **Fix:** accepted 2026-12-08 ([review loop](changes/2026-12-08-review-loop/proposal.md), steps 2 and 3, tasks RL-T03,
  RL-T05 and RL-T06). A finding first raised on a later look blocks only as a blocker or within three lines of a
  line that changed since; dead code whose removal changes no behaviour is minor.
- **Status:** proved (the ledger and the gate file `gates/client-gallery-lite-t004-implement-7.md` of that run).

### B-265: an escalation's gate file lists as open the findings the last attempt repaired

- **Where:** `odin` `internal/engine/escalation.go` (`stopEscalation`: "Findings still open" is the loop's book).
- **Problem:** a finding is closed when its reviewer looks again. When the attempts run out on an earlier
  reviewer's finding, the later reviewers do not look, so their findings stay in the book as open although the
  last attempt repaired them. At the second stop of T002 the file listed nine findings; six were repaired. The
  person who decides reads the code to learn which are real.
- **Fix:** accepted 2026-12-08 ([review loop](changes/2026-12-08-review-loop/proposal.md), step 7, task RL-T07). The gate
  file lists each finding with the attempt its source last looked at, and those not looked at since under their
  own heading.
- **Status:** observed (the gate file `gates/client-gallery-lite-t002-implement-6.md` of that run against the
  code of attempt 5; no test).

### B-266: key-points stops at every task that adds the contract its own plan gave

- **Where:** `odin` `internal/routing/contract.go` (the verdict "changes a contract that ... read by extracted
  edges"); `internal/gate/decide.go` (pointer-contract); spec §7.3.
- **Problem:** the plan gives an API task its `contract` text: the operations to add to `openapi.yaml`. The web
  leaf reads that file, so each such task fails the contract verdict and key-points stops for a person: four of
  the first six tasks. Each time the operator compared the operations added with the task's contract text; they
  were the same, nothing was removed, and the answer was yes. The stop is for a contract that changes outside the
  spec; here the change is the plan's own.
- **Fix:** accepted 2026-12-08 ([review loop](changes/2026-12-08-review-loop/proposal.md), step 4, task RL-T08). The gate
  passes by itself when the operations added are those of the task's contract text, none is removed and `oasdiff`
  reports no breaking change; anything else stops as now.
- **Status:** proved (the four gate files of that run and the comparisons in the run's journal).

### B-267: the implementer cannot run the tests on Postgres that the plan asks for

- **Where:** `helheim-go` `pack.yaml` (the `integration` check has Postgres and the store; the implementer's
  session has neither), `templates/api/AGENTS.md` and `prompts/implementer.md`.
- **Problem:** the plan says an API task's tests use real Postgres and the real store. The implementer has neither
  in its session, writes tests on fakes in memory, and says so. A reviewer then asks for the real tests: on T002,
  T003, T004 and T007, an attempt each time. The tests it then writes without running them fail later: one did
  not compile (T002), one failed on a database that was not empty, at the merge gate (T004).
- **Fix:** accepted 2026-12-08 ([review loop](changes/2026-12-08-review-loop/proposal.md), step 9, tasks RL-T09 and
  RL-T10). A probe finds out whether the implementer's session reaches the services; the prompt then gives the
  command that runs, or that compiles, the tests behind the `integration` tag.
- **Status:** proved (the ledger of that run: the four findings, and the two failures).

### B-268: a check that fails for the sandbox's own reason costs the implementer an attempt

- **Where:** `odin` `internal/engine/loop.go` (`Check`); `helheim-go` `pack.yaml` (`needs: [postgres, s3]`) and
  `devcontainer/checks/` (the `integration` check); the services of a check's sandbox.
- **Problem:** in the fifth attempt of T008 the `integration` check could not find its database: "lookup postgres
  on 10.89.1.1:53 ... i/o timeout", in five tests. The five failures went to the implementer as blocking findings
  to fix. It could not: "all five fail with `lookup postgres`". The sixth attempt was lost, the loop ran out and
  stopped for a person. The check passed on the next run with no change to the code.
- **Fix:** accepted 2026-12-08 ([review loop](changes/2026-12-08-review-loop/proposal.md), step 5, tasks RL-T14a to
  RL-T14d, and the probe RL-T11). A check says with a failure of the kind `service` that a service did not answer;
  Odin runs it once more, then the loop stops with `check-unavailable` and no attempt is used.
  The probe found the cause of this lookup failure: B-292.
- **Status:** proved (`logs/client-gallery-lite-t008-implement-5-integration.log` of run
  `20261208-072415-eecfb4`, and the implementer's answer of attempt 6).

### B-269: a task's contract text and its own words can disagree

- **Where:** `voluspa` `software/prompts/plan.md` and `prompts/reuse-review.md`; `prompts/reviewer-spec.md`.
- **Problem:** T009's contract text gave the photo items of one route `favourite` and no `size_bytes`, and those
  of the next route `size_bytes` and no `favourite`. The task's text said the second route answers "the same body"
  as the first. The implementer made one body with both fields. The spec reviewer held for three attempts that it
  matched neither list, and wrote that the difference "needs to be resolved deliberately": a person's work, raised
  as a finding against the implementer, who could not close it. Kin of B-256: there the plan disagreed with a
  realm, here with itself.
- **Fix:** accepted 2026-12-08 ([review loop](changes/2026-12-08-review-loop/proposal.md), step 8, tasks RL-T03, RL-T15a
  and RL-T15b). The task's contract text wins over its words, as a note and not a finding; the plan writes a shared
  body once, and the reuse review compares each task's words with its contract text.
- **Status:** proved (the plan's task, and the gate file `gates/client-gallery-lite-t009-implement-3.md`).

### B-270: an approval at an escalation skips the reviewers that had not looked

- **Where:** `odin` `internal/engine/escalation.go` (`decideText`: "The work goes on as it is"); `jormungandr`
  `loop.go`.
- **Problem:** the reviewers look in sequence, so a loop that stops on the first reviewer's finding has never
  shown the work to the others. When the operator approves, the work lands without them. T009 (the client's
  password step, the limit of attempts, the authorisation) landed with no simplicity and no quality review; the
  operator read the code to make up for it. The gate file does not say which reviewers have not looked.
- **Fix:** accepted 2026-12-08 ([review loop](changes/2026-12-08-review-loop/proposal.md), steps 1 and 7, tasks RL-T01
  and RL-T07). With every reviewer looking at each attempt that passes its checks the case is left only after a
  failed check; the gate file then names the reviewers that have not seen the last attempt.
- **Status:** proved (the ledger of that run: three spec reviews of T009, no other).

Source of items B-271 to B-291: the build of slice 1 (see) of the graph editor
([spec](specs/2026-12-08-graph-editor.md)), 2026-12-08: the task reviews and the final review of the whole branch,
read at `odin` `36d7372` (pull request odin#100, with `gungnir` `19f9281` and `gleipnir` `72e5d04`). Each item is one
the reviews saw and chose not to fix in that slice. B-243, B-244 and B-245 are the three the build already wrote
down. Line numbers are not recorded: search by name.

### B-271: the store document cannot say that the command named a pack

- **Where:** `gungnir` `schema/graph-store.schema.json` and `schema/graph_view.go` (the store document has no such
  field); `odin` `internal/graphserve/server.go` (`@open`), `internal/graphserve/page/page.js` (`start`).
- **Problem:** the page cannot know whether `ygg graph` named a pack, so on every load it asks for `@open`. When no
  pack was named, the server answers 404 and the browser's console shows one error on each load. The same 404 also
  means "the named folder is gone, or has no `pack.yaml`". After the named pack is removed, a reload says "No pack is
  open" and drops the named entry without a word of why.
- **Fix:** add a flag to the store document (for example, `named`: true when the command named a folder). The page
  asks for `@open` only when the flag is set, and says that the named folder is gone when the view answers 404 with
  the flag set. It changes a contract of Gungnir, so a version of the contract and a change in Odin go together. Test
  first: a store with no named pack gives no request for `@open`.
- **Status:** proved (a headless browser's console, task GE-T11; the final review read the two 404 meanings in the
  code).

### B-272: a pack named on the command line is listed twice

- **Where:** `odin` `internal/graphserve/page/page.js` (`packItem`: the entry `@open` and the entries of the store);
  `internal/cli/graph.go`.
- **Problem:** `ygg graph <name>` and `ygg graph <folder in graphs.dir>` give the page the named pack twice in the
  pack list: once as the folder the command named ("The folder the command named") and once by its name from the
  store. The final review saw both in the drawn page.
- **Fix:** decide with B-271. When the named folder is one of the store's entries (same folder), the page shows one
  entry and marks it as the named one. Test first, on a pack named by name and by folder.
- **Status:** proved (the final review saw the drawn page; the command of the founder's own check,
  `ygg graph software`, shows it).

### B-273: the realm preview lists graph packs as realms, and a realm that does not load is left out

- **Where:** `odin` `internal/graphserve/store.go` (`listRealms`); `gungnir` `schema/graph_view.go`
  (`GraphStoreRealm` has no `error` field).
- **Problem:** two faults of the realm list.
  - With `realms.dir` equal to `graphs.dir`, a setup that `ygg doctor` knows (`sameFolder` in `checkGraphs`), every
    graph pack is listed as a realm, with no checks.
  - A realm that `realm.Load` refuses is left out of the list with no word of why, while a broken pack is listed with
    its error. A person who picks a realm for the preview cannot find the one that is broken.
- **Fix:** in `listRealms`, skip a folder that holds a graph when the two folders are the same. Give
  `GraphStoreRealm` an optional `error` and list a realm that does not load with its error, as the packs are. The
  second part changes a contract of Gungnir. Test first, for both.
- **Status:** proved (the probes of tasks GE-T08 and GE-T12; the final review read `store.go`).

### B-274: a view by name loads every pack once more

- **Where:** `odin` `internal/graphserve/server.go` (the handler of `api/view`), `internal/graphserve/store.go`
  (`Store`, `View`).
- **Problem:** a view asked by name with a realm lists the whole store, which runs `realm.Load` on each pack and each
  realm, to find one name, and then loads the found pack again. The cost is N+1 loads a request, each with git
  processes in a work tree: about 5 ms for each pack, 12 ms in a work tree (task GE-T09's review). It is fine for
  the size of Voluspa. It grows with `graphs.dir` and `realms.dir`.
- **Fix:** find the entry by name with a lookup of one entry (the rule of the listing stays the same), and load only
  the pack and the realm the request names. Do it with B-275, which gives the rule one home. Test first: a view asks
  for no other pack.
- **Status:** reasoned (the final review read the two calls; the times are from the review of task GE-T09).

### B-275: two listing rules for the packs of `graphs.dir`

- **Where:** `odin` `internal/cli/doctor.go` (`checkGraphs`) and `internal/graphserve/store.go` (`listPacks`);
  `internal/realm`.
- **Problem:** `ygg doctor` and the graph editor's store each decide which folders of `graphs.dir` are packs, and what
  an entry with an error is. `TestTheStoreListsWhatDoctorChecks` in `internal/cli` pins the two to the same answers,
  with one difference the spec asks for (the store keeps a pack with no graph; doctor reports it). A test keeps them
  alike. It does not make them one rule. A third caller would be a third copy.
- **Fix:** one function in `internal/realm` that lists the entries of a folder of packs with their loaded realm or
  their error, and each caller makes its own report of them. Test first: the existing pin test stays and passes.
- **Status:** reasoned (the two functions, side by side).

### B-276: `graphmap` gives plain errors, and the server tells 404 from 422 by other means

- **Where:** `odin` `internal/graphmap` (`Build`) and `internal/graphserve/server.go` (the status of a view).
- **Problem:** `Build` returns errors made with `fmt.Errorf`. The server must say "no such folder or no `pack.yaml`"
  (404) from "a pack that is there and gives no view" (422). It does it from the store's entry and from
  `errors.Is(err, fs.ErrNotExist)`. Some causes of 422 give the same words as a bug: `Build`'s own "does not
  validate", a permission error, an `Open` that is a file. A person cannot tell a pack fault from a tool fault.
- **Fix:** a typed error in `graphmap` (for example, a kind with the values "not found", "not a regular file", "not
  mapped" and "invalid view"), tested with `errors.As`; the server maps the kinds to its statuses. Test first.
- **Status:** reasoned (task GE-T09's review; the final review kept it for the backlog).

### B-277: the graph editor's server repeats the shape of the server of `uireview`

- **Where:** `odin` `internal/graphserve/server.go` and `internal/gate/uireview` (its server): the host check, the
  key in the address, the four headers, the policy, the `405` and the method list.
- **Problem:** the two servers share about 60 lines of the same shape, copied. A fix of a security rule in one (the
  host check, a header, the policy) is easy to leave out of the other. A third local server would be a third copy.
- **Fix:** one internal package for the local read-only server's shell (host check, key, headers, methods), used by
  both. Decide when a third server comes, or when one of the two has to change its security rule. Test first: the
  tests of both servers stay and pass, and one table of hostile requests runs against the shared part.
- **Status:** reasoned (task GE-T09's review).

### B-278: the layout lays arrows apart only up to three between one pair of nodes

- **Where:** `odin` `internal/graphserve/page/layout.js` (the way around that a later arrow between a stacked pair
  takes) and its checker in `internal/graphserve/testdata/layout/run.js`.
- **Problem:** the first arrow between one pair keeps its route, and each later one goes around the right on its own
  upright line, up to three. From the fourth, the ends clamp at one corner point, and the way around reaches the
  next column. From the fifth, it enters the next column's box. Also, an elbow into a gate shares its last segment
  with a way around. So from the fourth arrow two arrows lie on one another and a person reads one. No known graph
  has four arrows between one pair.
- **Fix:** give each further arrow its own upright line with room kept by the number of arrows between that pair
  (the checker already holds "no two arrows have the same points"; extend its fixtures to five arrows and to a gate).
  Do it when a graph needs it, or when the layout is next changed for another reason.
- **Status:** reasoned (task GE-T10's reviews; no real graph has it).

### B-279: the top bar breaks under about 790 px of width, and the map does not fit again on a resize

- **Where:** `odin` `internal/graphserve/page/page.css` (the bar), `internal/graphserve/page/page.js` (`drawMap`, the
  start scale, `fit`).
- **Problem:** two faults of a narrow or a resized window.
  - Under about 790 px of width the bar's parts overflow. It is a desktop tool, so the final review left it.
  - The map is not fitted again when the window is resized. By design, a map is never fitted by itself (a new view
    starts at 100%, top left, so that the first screen can be read), so this is a choice, not an accident: after a
    resize the person presses Fit.
- **Fix:** let the bar wrap or drop its secondary parts under the width it needs, with a test that reads the
  stylesheet's rule and a look in a browser at 600 px. For the resize, decide whether to refit when the map was
  fitted before the resize (and only then).
- **Status:** proved for the bar (width measured in headless Chrome, task GE-T11); reasoned for the resize.

### B-280: the colour mode a person chose is lost on each new run of the command with the default port

- **Where:** `odin` `internal/cli/graph.go` (`--port 0`: the address is new on each run);
  `internal/graphserve/page/page.js` (the mode is kept in the browser's storage for the page's address).
- **Problem:** the browser keeps the choice per address, and the address has a new port each time with `--port 0`.
  A person who chose light or dark mode meets the system's mode again at the next command. A fixed `--port` keeps the
  choice.
- **Fix:** decide first: a default port for the graph editor (the same problem and a better answer than telling the
  person to give `--port`), or a stored choice the command writes to a file in the user's own config and the page
  asks for from the server (a write, which slice 1 does not have). The first is smaller. Test first on whichever is
  chosen.
- **Status:** proved (task GE-T11's review: the mode is kept per address and port; the way to keep it is written in
  the founder's guide for the hand check).

### B-281: the pack list stays open after a pack is picked

- **Where:** `odin` `internal/graphserve/page/page.js` (`packItem`, the list panel) and `page.css`.
- **Problem:** after a pack is picked from the list, the list panel stays open beside the map, so the map has its full
  width only after the person closes the "Packs" toggle as well.
- **Fix:** close the list when a pack is picked, and keep the toggle for opening it again. Decide at the founder's hand
  check whether it is a fault: some people want the list to stay. Test first.
- **Status:** proved (seen in the page; the ledger put it in the founder's guide for the hand check).

### B-282: the page has gaps for a person who uses a keyboard or a screen reader

- **Where:** `odin` `internal/graphserve/page/page.js` (`drawMap`, `pick`, the toggles, `#fields`) and `page.css` (the
  gate's outline).
- **Problem:** three gaps in a map that otherwise reaches every box by Tab and names each box whole.
  - A box and a toggle do not say that they are picked or pressed (no `aria-pressed`).
  - `#fields` changes when a pick changes it, and nothing announces it (no live region on it).
  - A gate's focus outline has no bottom side, because its id's ground covers it. The same ground nicks a
    neighbour's outline and the edge of a picked loop.
  - No screen reader was tried, and no browser but headless Chrome 127 (the focus mark is a CSS outline on an SVG
    shape, which another browser may draw differently).
- **Fix:** set `aria-pressed` on the picked box and on each toggle, make `#fields` a polite live region with a short
  sentence for a pick, draw the gate's outline above its ground, and try the page with a screen reader and in
  Firefox and Safari. Add the first three to the page's tests as checks of the script's text (as `startFaults` does)
  and of the stylesheet's rule.
- **Status:** reasoned (the reviews of tasks GE-T11 and GE-T12; they could not try a screen reader).

### B-283: arrow labels and captions overlap a box or another label in two fixtures

- **Where:** `odin` `internal/graphserve/page/page.js` (the label placement: `labels`, `spot`) and the fixtures
  `gate-after-reviewer` and `odd` (in `internal/graphserve/testdata`).
- **Problem:** in `gate-after-reviewer` the words of the dotted arrow sit on the solid arrow. In `odd` two labels sit
  on a box. A frame's caption has no ground, so arrows and labels do not avoid it. The final review left the
  decision of what is hard to read to the founder's check.
- **Fix:** let the label engine treat a frame's caption and a box as places a label cannot take, and try more
  spots before it gives up (and then say it, with a small mark, not draw over). Test first with a browser (B-284):
  no label's rectangle meets a box's or another label's in the fixtures.
- **Status:** proved for the two fixtures (the reviews of task GE-T12, drawn in headless Chrome).

### B-284: the page's tests use no browser

- **Where:** `odin` `internal/graphserve/page_test.go`, `internal/graphserve/style_test.go` (the checks of
  `page.js`, `pick.js` and `page.css`).
- **Problem:** the tests read the text of the three scripts and of the stylesheet. They hold the guardrails (no
  markup from text, no inline code, no address set by the script, contrast) and the layout's and the pick's logic in
  Node. They do not hold what the page draws. `TestPageDrawsTheMap` holds of the drawing only that three strings are
  in the file. The label engine has no check. `startFaults` reads the text of four functions and holds no
  behaviour: a helper that opens a panel would pass. The drawing is checked by hand only, in headless Chrome, by the
  reviewers.
- **Fix:** a test that draws each fixture in a headless browser and checks what it can measure: every box has a
  rectangle, no two labels meet, a pick marks the right lines, a closed panel stays closed. It needs a browser in the
  CI image, as B-244 needs Node, so decide the two together with the founder: both add a tool to the required check.
- **Status:** reasoned (the reviews of tasks GE-T11 and GE-T12, and the final review).

### B-285: `page.js` does three jobs

- **Where:** `odin` `internal/graphserve/page/page.js` (about 940 lines).
- **Problem:** one file holds the page's frame (the store, the panels, the verdict), the map's drawing, and the
  placement of labels. The reviewers read it in three passes. Slice 2 adds editing to the same file. A change of one
  job has to be tested against the other two.
- **Fix:** split it into three scripts (the frame, the map, the labels), each held by the same script checks as the
  others (`markupFaults`, `reachFaults`, the policy's list of scripts). Do it before slice 2 adds to it, with the test
  of B-284 in place first.
- **Status:** reasoned (the review of task GE-T12; the final review kept it for the backlog).

### B-286: the sizes of a box are written in `layout.js` and again in `page.js` and `page.css`

- **Where:** `odin` `internal/graphserve/page/layout.js` (`BOX_W` 176, `BOX_H` 48, a gate's 28, the space of 32),
  `internal/graphserve/page/page.js` (`CORRIDOR` 92, the literal 176 in `drawPlain`, `under` plus 11, `MAP_PAD` 16)
  and `page.css` (the padding of `#map`).
- **Problem:** a change to a size in the layout must be made again by hand in the page, and nothing fails if it is
  missed: a label then sits on a box.
- **Fix:** `YggLayout` gives its sizes out (a `sizes` object that the page reads), and `MAP_PAD` is read from the
  stylesheet or moved into the script. Test first: a size the layout changes shows in the page's constants. Do it
  with the next change to the layout.
- **Status:** reasoned (the review of task GE-T12).

### B-287: the model refuses an explicit key that it could map, and some of its guards have no test

- **Where:** `odin` `internal/graphmap` (the lines of a node: `lines.go`, `blockEnd`).
- **Problem:** the model gives no wrong line, so a construct it cannot map exactly is an error. Two of those errors
  are stricter than needed or lack a test.
  - A quoted value that ends with `? #"` is refused as an explicit key (`?` at the start of a line). The error is
    clear and the line is never wrong, but the pack is refused for nothing.
  - No test holds the refusal of an explicit key inside a reviewer or a body node. Two internal guards (for example,
    "cannot find the dash") are reachable (`? nodes` followed by `: - id: a`) and have no test.
- **Fix:** read a scalar's end before it decides the key is explicit, and add the missing cases to the table of
  refusals. Test first.
- **Status:** proved (a probe in the re-review of task GE-T04).

### B-288: not all of the checks the graph editor shares with a run have a same-words test, and some code is twice

- **Where:** `odin` `internal/run/graphchecks.go` (`GraphChecks`, `checkNode`, `checkBody` in `internal/run/run.go`);
  `internal/engine/init.go` (the check for a leaf recipe).
- **Problem:** the verdict of the page must say the words of a run's refusal. `GraphChecks` moved the checks that
  need no project out of `Prepare`, and the tests hold some of them with a same-words case. Not all of them:
  `checkEarlierUI`, a node's own prompt, a body agent's prompt, the role of a reviewer or of a top-level node, a
  private library that cannot be opened, and the other refusals of `checkPublish` have none. All are
  single-sourced today, so the words cannot differ yet. Two more:
  - the walk over the sessions of a graph is written in `GraphChecks` and in `checkNode`/`checkBody`; a new node kind
    that works outside a repo and has sessions would need both changed;
  - `internal/engine/init.go` has its own "no leaf recipe" check, with other words than `plan.Recipe.CanProvide`, which
    the realm preview uses. Both agree for every pack `LoadPack` accepts.
- **Fix:** add a same-words case for each check that has none (a table in the test of the package, named by the
  check), make the walk one function that both call, and let `init.go` call `CanProvide`. Test first, each with a
  refusal in the old words.
- **Status:** reasoned (the reviews of task GE-T05; the final review kept them for the backlog).

### B-289: gaps in the graph view schema's own tests

- **Where:** `gungnir` `schema/graph-view.schema.json`, `schema/graph_view.go` (`Check`) and their tests.
- **Problem:** three small gaps found in the review of task GE-T03, never closed.
  - No test holds the schema's list of node kinds to the `NodeKind` constants of the graph schema, so a new kind
    added to one can be left out of the other.
  - `end_line >= line` of a node, and "nodes is empty when the contract refuses", are neither enforced by `Check` nor
    tested.
  - The verdict test edits its fixture with a string replacement that depends on the fixture's spacing.
- **Fix:** a test that reads both lists and compares them, a rule in `Check` for the two documented facts with a
  case each, and a fixture built in code. Test first.
- **Status:** reasoned (the review of task GE-T03).

### B-290: small gaps in the tests and the tool of the page's assets

- **Where:** `ouroboric` `scripts/tokens-copy.sh` and `scripts/tests/tokens-copy.test.sh`; `odin`
  `internal/graphserve/SOURCES.md` and the tests in `internal/graphserve/assets_test.go`.
- **Problem:** four gaps found in the reviews of tasks GE-T06 and GE-T07, none a fault today.
  - The test of `tokens-copy.sh` builds `bash -c` strings by interpolation, and does not assert the message for a
    doubled token.
  - The script writes the file in place, not through a temporary file and a rename: a stop in the middle leaves a
    half-written file.
  - The rows of `SOURCES.md` are found by substring, so if a row holds two hashes the last one wins.
- **Fix:** pass the arguments to `bash -c` as arguments, assert the message, write through a temporary file in the same
  folder and rename it, and match the rows of `SOURCES.md` by their whole first column. Do it when a file of the
  two is next changed.
- **Status:** reasoned (the reviews of tasks GE-T06 and GE-T07).

### B-291: notes for slice 2 (change): packs with a change, and `|+` blocks

- **Where:** `odin` `internal/graphserve/store.go` (`listPacks` loads each pack with `realm.Load`);
  `internal/graphmap` (the end line of a node with a `|+` or `>+` block scalar); spec §9.
- **Problem:** two facts slice 2 must meet, written down so that the slice's spec starts from them.
  - The store lists a pack through `realm.Load`, as `ygg doctor` does, so a pack with a change that is not committed
    is an entry with an error. When the page edits a file, each pack that was edited shows so until it is committed.
  - Under a `|+` or `>+` block scalar, the blank lines after the text are part of the value and outside the node's
    lines. A change that writes a node's lines must keep them.
- **Fix:** none now. In the spec of slice 2, decide whether the store lists by the contract (`schema.LoadPack`)
  instead of by `realm.Load`, with the machine part still saying a run would refuse the pack; and add a test of a
  `|+` block that is edited and keeps its blank lines.
- **Status:** reasoned (the reviews of tasks GE-T04 and GE-T09, and the plan of slice 2).

Source of item B-292: the probe RL-T11 of the [review loop](changes/2026-12-08-review-loop/tasks.md), 2026-12-08, read
at `gleipnir` `72e5d04`. The measurements are in
[probe-resolver.md](changes/2026-12-08-review-loop/probe-resolver.md).

### B-292: the firewall's `dnsmasq` gets its own question back, and a service's name is not answered for 40 seconds

- **Where:** `gleipnir` `sandbox/assets/egress.sh` (`base`: the redirect of port 53 with its two `--uid-owner`
  exceptions; `dns_conf`: `cache-size=0` and a `server=/<service>/<resolver>` line for each service).
- **Problem:** `dnsmasq` forwards each question about a service to the engine's resolver from a random port. A
  lookup of a program in the work container leaves a tracked flow "from its port to the resolver: redirected to
  `dnsmasq`" for 30 to 120 seconds. When `dnsmasq`'s random port is the port of such a flow, its own question is
  redirected back to it: the exception for its user is a NAT rule, and NAT rules are asked for a new flow only. The
  question never reaches the resolver. For about 40 seconds `dnsmasq` then answers nobody who asks the same question
  from a new port. Go's resolver asks from a new port at each try and fails after 10 seconds with `lookup postgres
  on <resolver>:53: read udp ...: i/o timeout`; a program that uses the C library asks again from the same port and
  is answered. It is the failure of B-268. In a sandbox that did nothing else, a loop of one lookup of `postgres`
  and `s3` a second lost 110 of 1,200 lookups, the first after 17 seconds; the engine's resolver, asked directly,
  answered 1,200 of 1,200. The same match the other way (a program's question on a flow of `dnsmasq`, which is not
  redirected) would reach the engine's resolver past the list of names, as in B-216; that was reasoned, not seen.
- **Fix:** it changes a guardrail, so it needs the founder's approval, through a
  [change proposal](changes/README.md) if the spec's text of §6.2 changes. `dnsmasq` answers the services' names
  itself: `egress.sh` already resolves each service at the start and at every refresh, so it writes those addresses
  beside the allowed hosts' and drops the `server=` lines. `dnsmasq` then asks nobody. If forwarding must stay,
  give it one fixed port for its questions (`query-port`), which no other program can then use. Test first:
  gleipnir's integration test of the services looks a service's name up with Go's resolver once a second for two
  minutes, and no lookup takes a second. Until then the kind `service` of B-268 covers the check, and the Go
  implementer's prompt (RL-T10) says that such a failure in its own session is the sandbox's.
- **Status:** proved (three free runs of `ouroboric/scripts/ygg-probe-services.sh` on the real engine; the sockets
  and tracked flows of the firewall container; the steps inside `dnsmasq` are reasoned from the measurements).

### B-293: a UI outline with no flow joins into a design that Odin refuses

- **Where:** `odin` `internal/engine/uijoin.go` (`joinUI`: `u.Flows` stays nil when the outline has no flow, or
  when each of its flows reaches a screen the project already has); `gungnir` `schema/ui.go` (`Flows`, written with
  `omitzero`); `schema/ui.schema.json` (`flows` is required).
- **Problem:** `ygg.ui-outline/v1` takes an empty `flows`, and a product with one screen has none. The joined
  `ygg.ui/v1` then has no `flows` key, and the node fails: `node ui-design: the joined design is not a valid
  ygg.ui/v1: ygg.ui/v1: (document) missing property 'flows'`. No session can repair it: the outline was valid,
  and no screen is at fault. The same holds for an outline whose only flows start or end at `#existing-<id>`, which
  the join leaves out. `Components` is written the same way, so an outline with no component of its own should be
  checked with it.
- **Fix:** the join writes an empty list for a design with no flow (and no component). Test first: an engine test
  of the fan-out with an outline of one screen and `"flows": []`. Then the fixture of the give-up smoke
  (`ouroboric/scripts/testdata/smoke-giveup/script.yaml`) drops its flow from the screen to itself.
- **Status:** proved (run `20261208-212226-abddbd` of `ygg-smoke-giveup.sh`, a free scripted run on the real
  engine, 2026-12-08).

### B-294: the screen smoke and the capture smoke script a session the graph no longer has

- **Where:** `ouroboric` `scripts/testdata/smoke-screens/first.yaml` and `second.yaml`,
  `scripts/testdata/smoke-captures/script.yaml` (each has a step `ui-design` and none for `ui-outline`,
  `ui-recipes` and `ui-screen-<id>`); `voluspa/software/graph.yaml` (the three stages of the UI design, since
  [voluspa#15](https://github.com/ouroboric-dev/voluspa/pull/15)).
- **Problem:** `ygg-smoke-screens.sh` and `ygg-smoke-captures.sh` answer the UI design as one session. The graph
  now asks an outline, the recipes and one session for each screen, and the scripted adapter has no answer for
  them, so both smokes should fail at `ui-outline`. Their tests pass, because a stub stands in for `ygg`.
- **Fix:** write the three stages in the three files, as `scripts/testdata/smoke-giveup/script.yaml` has them (its
  status screen came from the screen smoke), and run both smokes on the real engine. A test of each fixture
  against the graph's node names would have caught it: the scripts' tests could read the nodes of the graph they
  are given.
- **Status:** reasoned (the files and the graph were read; neither smoke was run).

Source of items B-295 to B-297: the proof RL-T12 of the [review loop](changes/2026-12-08-review-loop/tasks.md),
2026-12-08, a free scripted run of `ouroboric/scripts/ygg-smoke-review-loop.sh` on the real engine (run
`20261208-223932-3aeccd`), read at `odin` `78ca614` and `jormungandr` `b8e74bf`.

### B-295: a check of a merge or of a pointer move has no kind, so a service that is down is the work's failure

- **Where:** `odin` `internal/engine/engine.go` (`runChecksWith`: the leaf's checks that a merge node and a pointer
  move run again, and the move's acceptance checks, all from `internal/engine/land.go`, go through it, and it reads
  the command's exit code only); `internal/engine/loop.go` (`Check` and `unanswered`: the typed path, which a
  loop's ladder alone has).
- **Problem:** a check that failed only because a service did not answer judged nothing (spec §9.5). That rule
  holds in a loop's ladder alone. In the proof's run each task of the Go leaf ran `integration` three times: in its
  loop, at its merge and at its move. The last two do not read the check's `ygg.check/v1`. With the database
  stopped there, or with the lookup fault of B-292, the check is `check integration failed`: the work goes back to
  the task's loop with that failure as its reason, and an implementer is asked to repair work that nothing judged.
  The acceptance check of a move is run the same way.
- **Fix:** run these checks typed, as the ladder does. A result whose failures are all of the kind `service` is
  asked once more; a second one stops the run with `check-unavailable`, and nothing goes back to the loop. Test
  first: an engine test with a scripted check of a merge node that reports the kind `service` twice.
- **Status:** reasoned (the code was read; the proof stopped the database during a loop's ladder only).

### B-296: a finding kept as minor by the rule of the later look is shown without the severity its reviewer gave

- **Where:** `odin` `internal/engine/escalation.go` (`listFindings`: the gate file of a loop that gave up),
  `internal/cli/cli.go` (`ygg status`) and `internal/report/report.go` (the run's report), which print a finding's
  `Severity` where they list one; `jormungandr` `book.go` (`Record.Given`); `odin` `internal/engine/loop.go`
  (`givenNote`, the one place that writes it).
- **Problem:** a finding first raised on a later look, outside what changed since the reviewer's last look, is kept
  as `minor` (spec §4.6). The severity the reviewer gave is in the book's record and in the note of the ledger's
  `finding_raised` line (`given major, kept as minor ...`), and nowhere a person reads: the gate file, `ygg status`
  and the report print `minor`. A person who decides at a stop cannot see that a reviewer called it a major.
- **Fix:** print the given severity beside the kept one in the three places, as `minor, given major`. Test first:
  the engine test of the fourth case of RL-T06 reads the gate file and the report.
- **Status:** reasoned (the code was read; the proof's run had no later look that raised a finding).

### B-297: on a host without `oasdiff` no contract change passes its gate by itself, and nothing says so

- **Where:** `odin` `internal/engine/contract.go` (`contractDiffer = routing.HostOasdiff()`: the `oasdiff` on the
  PATH of the host that runs `ygg`, or none); `internal/routing/inspec.go` (`InApprovedSpec`: with none the answer
  is `no oasdiff on the host to report whether the change breaks a client`); `internal/routing/contract.go`
  (`judgeOne`: with none, a contract the index does not list escalates); `ygg doctor` and
  `docs/3-using/operations/README.md`, which do not name `oasdiff`.
- **Problem:** the rule of RL-T08 (spec §3.4: a contract change that the task's contract text gives passes its
  gate by itself) asks `oasdiff` last, and takes a host without it as a doubt. The realms' images hold `oasdiff`
  1.33.0; the host is not asked to. The machine of the proof runs had none on its PATH: there every contract
  change of a task stops for a person or, unattended, gives the task up, as before RL-T08, and the reason is one
  line of a gate file. The escalation of B-177 is the same gap: with `oasdiff` on the host, a fresh project's
  first contract change is a `fail` with the evidence `oasdiff`, which the task's contract text can open; without
  it, it is an escalation, which nothing opens. The proof ran with the release 1.33.0 that the Go realm's
  `devcontainer/Containerfile` pins, checked against the hash pinned there, first on its PATH.
- **Fix:** `ygg doctor` and the start of a run say when the host has no `oasdiff`, with the version the realms pin,
  and the operations page lists it among what the host needs; or Odin runs the comparison in the realm's image,
  where the version is pinned (B-081), and the host needs none. Test first: a doctor test on a PATH with no
  `oasdiff`.
- **Status:** proved for the missing program (the machine's PATH, and `ygg-smoke-review-loop.sh` refuses to start
  without it); the gate's answer without it is reasoned from the code and from the second run of GU-T08, which
  escalated on a fresh project's first contract change (run `20261208-212528-572987`).

Source of items B-298 to B-308: the build of tasks GE-T15 to GE-T20 of the graph editor
([plan](plans/2026-12-08-graph-editor-see/tasks.md)), the words and the prompts in the page
([gungnir#58](https://github.com/ouroboric-dev/gungnir/pull/58),
[odin#118](https://github.com/ouroboric-dev/odin/pull/118)): the task reviews, the whole-branch review of GE-T16 to
GE-T20, the review of its last fix wave, and the screenshots of the build, read at `odin` `d5dceb9`. Each
item is one the reviews saw and chose not to fix in that build. Line numbers are not recorded: search by name.

### B-298: the reader of a pack's files checks a file and then opens it, in two steps

- **Where:** `odin` `internal/graphmap/graphmap.go` (`ReadFile`, `checkFile`; `GraphText` reads the graph file through
  them); `internal/graphserve/prompt.go` (the route `api/prompt`).
- **Problem:** `ReadFile` looks at each part of a path with `Lstat`, through an `os.Root`, and only then opens the
  file by its name. A file swapped between the two steps for a link to another file of the same folder is followed
  inside the root; one swapped for a pipe blocks the request, which waits for a writer. A link that leaves the folder
  is still refused, so the read cannot leave the pack or the realm. The graph editor is a local tool and the pack is the
  operator's own, so only the operator can make the swap. The whole-branch review kept it for the backlog.
- **Fix:** open once, with `O_NOFOLLOW` and `O_NONBLOCK`, and `Stat` the open file: it must be a regular file (and the
  same one that `Lstat` saw, with `os.SameFile`). The limit of 1 MiB on the bytes read stays. Test first: a pipe put
  in place of the file after the check does not block the request.
- **Status:** reasoned (the review of task GE-T16 and the whole-branch review read the two steps; no one made the
  swap).

### B-299: the tests of the prompt route share one pack, and the second client does not hold a `200`

- **Where:** `odin` `internal/graphserve/server_test.go` (`TestPromptNeverReadsBehindALink` and its subtests;
  `TestPromptOfANode`) and `internal/graphserve/client_test.go` (the second client).
- **Problem:** two gaps of test shape.
  - The subtests of `TestPromptNeverReadsBehindALink` change one shared pack in order: the `prompts` folder is
    removed, then built again with one file. Each subtest depends on the ones before it, so none can run alone.
  - The second client (a test through the listening server) calls `api/prompt` only for two `404` answers. No `200`
    goes through the real server, so nothing holds the content type `text/plain; charset=utf-8` on that path.
    `TestPromptOfANode` holds it through the handler.
- **Fix:** a fresh `promptServer` for each subtest, and one `200` of a node's prompt in the second client, with its
  content type. Test first: each subtest runs alone with `-run`.
- **Status:** reasoned (the review of task GE-T16; the whole-branch review kept both for the backlog).

### B-300: the rule of which prompt a session gets is written twice, and one prompt path is read in two ways

- **Where:** `odin` `internal/graphserve/prompt.go` (the choice of a node's, a reviewer's and a leaf loop's prompt),
  `internal/plan/expand.go` and `internal/engine/prompt.go` (the same choice in a run); `internal/run` (the pre-run
  check of a prompt).
- **Problem:** two faults.
  - The route repeats the rule that a run applies: a node's and a reviewer's prompt come from the pack, a leaf loop's
    from `Leaf.Implementer` of the realm. No test ties the copies. The page shows "the prompt a run gives" (spec
    criterion 11) because the code was read, and a change to one copy would not fail a test. The literal `"leaf"` that
    stood in the route was replaced by `schema.RealmLeaf` in the last fix wave.
  - A prompt written `prompt: ./x.md` passes the pre-run check of a run and is refused when the run reads it, while
    the route serves it. The two rules of a run differ, and the difference is older than these tasks. The page can show
    a prompt that the run then refuses.
- **Fix:** none now for the second fault: decide first which of the two rules of a run is the right one, and then
  make the route follow it. For the first, a test that takes a table of sessions (a node, a reviewer, a leaf loop with
  and without a realm) and asks the route and the run's own function the same question. The test is the smallest
  change; one function that both call is the larger one.
- **Status:** reasoned (the whole-branch review read the three copies and the `./x.md` case; it did not run the run
  that refuses it).

### B-301: the page says some things to nobody who uses a screen reader

- **Where:** `odin` `internal/graphserve/page/page.js` (`showPrompt`, the legend's toggle in `setLegend`, the close
  button of a frame), `page.html` (`#prompt-note`, the realm notice with `role="status"`) and `page.css`
  (`main[data-map="none"]`).
- **Problem:** four gaps, all in the part that GE-T17 to GE-T20 added to the page. B-282 holds the same kind of gap
  for the first slice and the check with a real screen reader.
  - A prompt that opens, or is refused, says nothing: no live region holds it. The area is hidden when its text is
    set, so the fix is not one attribute.
  - The realm notice holds buttons inside `role="status"`, a region that is read out whole when it changes.
  - The legend's toggle says `aria-expanded="true"` while `main[data-map="none"]` hides the legend: it is wrong for a
    screen reader until a map comes back.
  - The close button of a frame is named "Close ..." and carries `aria-expanded="true"`, and the closed box says
    "closed" and carries `aria-expanded="false"`: the state is said twice.
  - With a reviewer of an earlier stage written after a later stage's nodes, the Tab key reaches it inside the later
    stage; order the boxes of an open stage together (the whole-branch review of GE-T22 and GE-T23, the fixture
    `crossing.json`; no voluspa pack has it).
- **Fix:** do it with B-282, in one pass with a screen reader. A live region for the prompt's state that is not the
  hidden area; the buttons of the notice outside the status region; `aria-expanded` set from whether the legend is
  seen; one wording of the state of a frame. Test first, as checks of the script's text and of the stylesheet, as in
  B-282.
- **Status:** reasoned (the reviews of tasks GE-T17, GE-T19 and GE-T20 and the whole-branch review; no screen reader
  was tried).

### B-302: some guards and tests of the page hold less than they say

- **Where:** `odin` `internal/graphserve/page_test.go` (the guards of the page: `TestPageHoldsTheLegend`, the
  legend-room guard `TestPageLegendLeavesTheMapRoom`, the checks of the functions of `page.js`);
  `internal/graphserve/testdata/pick/realm.js`.
- **Problem:** four gaps.
  - No test holds `forgetPrompt` in `openPack`, the `asked` guard (an answer for an old request is dropped), or the
    `#graph-text` check in `reveal`. The behaviour holds in the probes of the reviews, so a change that removes any of
    the three passes the tests.
  - `TestPageHoldsTheLegend` searches `page.js` for literal source strings such as `draw('g', 'node ' + look)`, so it
    fails on a harmless change of the text and passes on a change of the behaviour.
  - The legend-room guard does not hold the compensation of the close (the scroll that keeps the map where it was),
    `zoomBy` and `roomFor`.
  - `testdata/pick/realm.js` still says "the line beside the picker", which is no longer where the line is: since the
    last fix wave the realm line is a row under the bar.
- **Fix:** three checks with `jsFunc` for the first, a check of the legend's markup and its arrow looks by what
  `pick.js` gives (as `arrowLook` now does) for the second, a case of the guard for each of the third, and the
  message corrected for the fourth. Test first, each with a mutant that removes the thing.
- **Status:** reasoned (the reviews of tasks GE-T17 and GE-T19 and the review of the last fix wave).

### B-303: the legend moves the map and takes room in a small window

- **Where:** `odin` `internal/graphserve/page/page.js` (the legend's toggle, `mapView`, the scroll that the close
  compensates) and `page.css` (`main[data-legend="open"]`, the side panel).
- **Problem:** three things, found in the review of the last fix wave.
  - Opening the legend and then closing it leaves the map 328 px aside: the close compensates by scroll, the open
    does not. A person who looks at a map, opens the legend and closes it again meets the map moved.
  - With the legend and the side panel both open in a window about 1024 px wide, the part of the map that is seen is
    about 286 px wide. The review of the fix wave measured 286 px at 1024 with static loads.
  - The realm line is right-aligned and starts left of the picker (the review's own words, for the hand check).
- **Fix:** none now. Decide first what the legend does in a small window: a legend that closes the side panel, a
  panel that can be left out, or a legend that does not take room from the map. For the first thing, make the open
  compensate as the close does. Test first on the compensation.
- **Status:** proved (the review of the last fix wave, measured in headless Chrome at 1280 and 1024 px); the realm line
  only seen, not decided.

### B-304: the zoom and the scroll of the two levels have four edges

- **Where:** `odin` `internal/graphserve/page/page.js` (`setScale`, `roomFor`, the caption of an open frame, the close
  button of a frame in `drawMap`).
- **Problem:** four edges of the open and closed frames of the map's second level, none of which a normal map meets.
  - Closing a frame when the map has shrunk below 25% changes the scale, since `setScale` raises it to the new fit.
    The review worked it out by arithmetic with the file panel open and did not run it.
  - After a close near the end of the map `roomFor` leaves scroll room that the map no longer has. A change of realm
    or the loading of a font removes it, and the map then jumps.
  - The caption of a narrow open frame is cut by the close sign ("fanout over ..."). The name is whole in the fields.
  - The close button of a frame is 24 px at 100% and about 7 px at a 30% fit, too small to press.
  - With Fit off, a box of the top row, such as `tasks`, moves 16 px down when a stage opens, since a row is as tall
    as its tallest box and an open stage's column is taller (the whole-branch review of GE-T22 and GE-T23; the map
    itself no longer moves).
- **Fix:** keep the scale when a close makes the map smaller than the fit; give `roomFor` the room of the drawn map
  only; end the caption with an ellipsis before the sign; give the button a floor of size, or draw it at the same
  size at any zoom. Do the last with the keyboard and screen reader gaps of B-282 and B-301. Test first for the
  first two, in the layout's and the pick's checkers or in a browser (B-284).
- **Status:** reasoned (the review of task GE-T20, which gave the sizes of the last item; the first was not run).

### B-305: small duplication and long lines in the layout, the pick and the page

- **Where:** `odin` `internal/graphserve/page/layout.js` (the list of the frame kinds; `heldBy`, its list `known`),
  `page/pick.js` (the same list), `page/page.js` (the same list in the drawing of a frame; the choice between the
  realm line and the empty sentence), `page/pick.js` (`realmWords`); and the long lines of `page.js`, `pick.js` and
  `internal/graphserve/store.go`.
- **Problem:** four small things.
  - The kinds of frame are listed three times (`layout.js`, `pick.js`, `page.js`). A new kind added to one is left
    out of the others.
  - `heldBy` in `layout.js` has its own `known`, which repeats the kinds that `cell()` decides. The checker catches a
    drift on a fixture that has the kind, and on no other.
  - `page.js` chooses between the realm line and the empty sentence (`words.empty ? '' : words.line`), a choice that
    `realmWords` could make and return as the one text to show. The last fix wave moved the realm line to a row under
    the bar, and its report does not say whether this choice moved too.
  - A few lines of `page.js`, `pick.js` and `store.go` are longer than 120 columns.
- **Fix:** one list of the kinds, given out by `layout.js` or `pick.js` and read by the others; `known` taken from
  `cell()`'s own table; `realmWords` returning the text to show; the long lines wrapped. Do it with the next change to
  one of the three scripts (B-285 splits `page.js`; B-286 gives the layout's sizes out the same way). Test first: a
  kind added to the one list shows in the other two.
- **Status:** reasoned (the reviews of tasks GE-T18 and GE-T20 and the whole-branch review).

### B-306: the fields area takes 40% of the window, and `input` shows its names twice

- **Where:** `odin` `internal/graphserve/page/page.css` (`#fields`, `height: 40vh`) and
  `internal/graphserve/page/pick.js` (`rows`, the rows of an `input` node).
- **Problem:** two things in the fields of a pick.
  - `#fields` was made 40vh high, from 30vh, in GE-T17 and was not asked for. It takes height from the map in a short
    window. The whole-branch review left the judgement to the hand check.
  - For an `input` node the fields show the list as the file writes it, and then one row for each entry, so each name
    shows twice. The screenshots of task GE-T17 show it.
  - With Fit on, a pick that fills the fields shrinks the map's area, and the fitted map can run past it. Decide at
    the hand check whether a change of the fields refits (the review of task GE-T22).
- **Fix:** none now for the first: the founder decides the height at the hand check. For the second, show the rows
  and drop the raw list, or show the list as the file writes it and drop the rows; decide which one the person needs.
  Test first on the rows of an `input` node.
- **Status:** proved for the second (the screenshots of task GE-T17); reasoned for the first (the review of task
  GE-T17).

### B-307: the view route reads every prompt of the pack, follows links and has no size limit

- **Where:** `odin` `internal/graphmap/graphmap.go` (`Build`, which runs the check) and the handler of `api/view` in
  `internal/graphserve` (`store.go`, the view); `gungnir` `schema/graph_types.go` (`CheckPrompts`).
- **Problem:** `api/view` builds the view with `graphmap.Build`, which runs Gungnir's `CheckPrompts`. The check reads
  every prompt file of the pack with `os.ReadFile`. It follows a symbolic link and has no limit of size. A prompt that
  is a link to a very large file, or to a device, stalls the view of that pack. No byte of the file is served. It is
  older than the tasks GE-T15 to GE-T20 (slice 1). The new route `api/prompt` does not do it: it never calls `Build`,
  and `TestPromptOpensNoOtherPrompt` proves it with a pipe. `graphmap.ReadFile`, which refuses a link at any part of
  a path and reads at most 1 MiB, now makes the fix cheap.
- **Fix:** two ways, and neither is chosen. In `gungnir`: make `CheckPrompts` read each prompt as `graphmap.ReadFile`
  does (a link refused, 1 MiB at most), which changes the contract's check for every caller. Or in `odin`: change how
  the model calls the check, so that the prompts are read by `graphmap.ReadFile` and the check does not open them.
  Decide first which repo owns the rule (a run's pre-run check reads the same files). Test first: a prompt that is a
  link to a pipe gives a refusal of the view, and does not block it.
- **Status:** proved (the review of task GE-T16 made the probe on the code before its fix: with a prompt that was a
  link to a file outside the pack, `graphmap.Build` refused with words that came from that file); the route's own part
  is held by `TestPromptOpensNoOtherPrompt`.

### B-308: three sentences of Gungnir's words about the graph are a little off

- **Where:** `gungnir` `schema/about.go` (the sentences of `max_turns` and `decisions`) and `schema/about_test.go`
  (the comment above `TestAboutHoldsEveryNameAndNoOther`); `schema/agent.go` and `schema/graph_types.go` (the words
  the sentences should agree with).
- **Problem:** three small items of the review of task GE-T15, never closed.
  - The sentence of `max_turns` says the session "ends as failed", where `agent.go` says a turn-limit failure and that
    Odin asks once more with the session's notes.
  - The sentence of `decisions` says "and the answers ... so far", where `graph_types.go` says "the operator's gate
    decisions".
  - The comment above `TestAboutHoldsEveryNameAndNoOther` does not start with the test's name.
  The page shows these sentences to a person who reads them to learn what a key does.
- **Fix:** write the two sentences with the words of `agent.go` and `graph_types.go` (keep the 200-character limit the
  test holds) and start the comment with the name of the test. It changes a sentence of a contract, so a version of
  Gungnir goes with it. Test first: the sentence test holds the words that were wrong.
- **Status:** reasoned (the review of task GE-T15 read the sentences beside the code).

Source of items B-309 and B-310: the first stop of the rebuild after the review-loop change (run
`20261209-014714-8f75c8`, 2026-12-09, task T004 of the client gallery; the task `RL-T13` of
[the change](changes/2026-12-08-review-loop/tasks.md)). Lines are at `helheim-go` `f37b179` and `jormungandr`
`d071ce9`.

### B-309: the `authz` check does not say that a cross-tenant test must run without a build tag

- **Where:** `helheim-go` `devcontainer/checks/lib/authz/main.go` (the finding's words, `missing %s: no passing test
  %s`) and `devcontainer/checks/go-authz.sh`; the rule of the cross-tenant test in `templates/api/AGENTS.md` and in
  `prompts/implementer.md` ("Cross-tenant test"); the sentence of `prompts/implementer.md` on the tests behind the
  tag `integration`.
- **Problem:** the check counts a test `TestCrossTenant<OperationId>` only when it passes in a run with no build tag.
  Neither rule says so, and the finding says only "no passing test". The implementer prompt now says that a task
  about data comes with a test behind the tag `integration` (task RL-T10), which pulls the other way. In the run the
  implementer wrote both cross-tenant tests of the task behind the tag. Attempt 1 failed the check. In attempt 2 the
  implementer ran the tests with the tag, saw them pass, and changed nothing (50 seconds, 7 turns). Attempt 3 moved
  them to a file with no tag. Two of the loop's three attempts went to it, and the reviewers first looked at the last
  attempt (item B-310).
- **Fix:** say it in the three places. The finding names the cause when the test is there and is behind a tag: the
  check knows the test's name, so it can look for it in the files that a tag leaves out. The rule in `AGENTS.md` and
  the prompt's item say that a cross-tenant test carries no build tag, and how such a test runs with no database.
  Test first: a leaf whose cross-tenant test is behind the tag gives a finding that says so; the prompt test and the
  template's test hold the sentence.
- **Status:** proved (the run: `logs/client-gallery-lite-t004-implement-1-authz.log` and `-2-authz.log` hold the two
  `missing` lines, and the implementer's answers of attempts 2 and 3 say what it did).

### B-310: when checks use up the attempts, the reviewers' first look is at the last one, and any major ends the loop

- **Where:** `jormungandr` `loop.go` (`ladder`, and `ReasonExhausted`); the v0 spec §4.6 (the loop).
- **Problem:** a reviewer looks at an attempt only when its checks pass. When the first attempts fail a check, the
  reviewers' first look comes late. In the run, attempts 1 and 2 of the task failed `authz` (item B-309) and the
  three reviewers first looked at attempt 3, the last. One of them raised a major finding, which was real and small
  (three helpers copied from another package), and the loop stopped with `attempts-exhausted` for a person. The
  implementer never had an attempt to answer a reviewer. The change of 2026-12-08 bounds a reviewer's later look; it
  does nothing for a first look that comes on the last attempt.
- **Fix:** a rule, so it needs a change proposal. One way: when the last attempt is the first whose checks pass, and
  its reviewers raise a blocking finding, the loop gets one attempt more, once. Another way: count the attempts that
  failed a check apart from the attempts that a reviewer sent back. Decide with the numbers of this run (how many
  loops end this way). Test first: a scripted loop whose first two attempts fail a check and whose third gets one
  major finding goes on to a fourth attempt and passes.
- **Status:** proved once (the run: the gate file `client-gallery-lite-t004-implement-3.md` and the ledger's lines
  of that loop); how often it happens is not counted yet.

Source of item B-315: tasks PL-T11 and PL-T11b of the [process library](plans/2026-12-09-process-library-run/plan.md)
(2026-12-10), odin#141 and odin#142. The founder chose, on 2026-12-10, to file it here rather than fix it in PL-T11b.

Odin locations are at `odin` `56cc721` (the head of odin#142).

### B-315: Odin's other git calls can run a command from the config of a repo Odin does not write

- **Where:** every `odin` git call on a repo whose `.git/config` Odin does not write. The survey of PL-T11b lists
  them:
  - `internal/snapshot` (`exportOne`, which keeps its own ls-tree and cat-file loop);
  - `internal/run` (`sandbox.go`: `leafAt`, `RecordedFile`, `recordedCommit`; `release.go`: `releaseSpecOf`);
  - `internal/engine` (`earlierui.go`, `contract.go`, `change.go`, `laterlook.go`, `publish.go`, `init.go`);
  - `internal/metrics/size.go`, `internal/leaf/leaf.go`, `internal/pointer/pointer.go`;
  - `internal/cli` (`deps.go`, `report.go`);
  - `internal/tree/tree.go` (`child`);
  - the realm dirty check, `internal/realm/committed.go` (`git status`).
  - the library dirty check, `internal/library/library.go` (`Changes`, a `git status` on an unpinned library folder,
    called by `internal/run/process.go` for each library a run reaches).
- **Problem:** two ways in, both from the repo's own config:
  - **A lazy fetch.** A repo set up as a partial clone makes `cat-file`, `ls-tree -l`, `show`, `diff`, `switch` and
    `reset --hard` fetch missing objects on demand. The fetch runs `remote.<name>.uploadpack`, `core.sshCommand`
    or an `ext::` command named in that config, and a repo-local `protocol.<x>.allow=always` brings a transport
    back even though Odin passes `-c protocol.allow=never`. PL-T11 and PL-T11b closed this for libraries and realms
    only, through `git.Foreign`: `GIT_ALLOW_PROTOCOL=_`, `GIT_NO_LAZY_FETCH=1`, and the refusal of a repo whose
    config sets `extensions.partialClone`, `remote.<name>.promisor` or `remote.<name>.partialclonefilter`.
  - **A clean filter.** `status`, `add -A`, `diff`, `switch` and `reset --hard` run `filter.<x>.clean` (or
    `smudge`, or `process`) for a path that a committed `.gitattributes` maps to `filter=<x>`. This is not a fetch
    and the environment layer does not stop it. The realm dirty check is the case that matters most, because a realm
    is read from a repo the operator points at: a stale file stamp is enough to make `git status` run the filter.
    That `git status` also runs git inside a checked-out submodule before the reader refuses the submodule.
  - `tree.child` runs `submodule update --init` with a `submodule.<name>.url` already in the umbrella's config, which
    skips `CheckURL`; the clone itself allows only https, ssh and file.
  - Leaves and projects are usually made by the factory, so the risk there is lower than for realms and libraries.
- **Fix, to settle in a change proposal:**
  1. Every call in the list goes through `git.Foreign`'s environment layer and partial-clone refusal; the snapshot
     export uses `Foreign.Tree` and `Foreign.ReadBlobs` instead of its own loop.
  2. The realm dirty check runs no git command on the work tree: drop `git status`, compare each committed file's
     bytes and exec bit with the file on disk inside the `ReadBlobs` callback (a missing or non-regular file
     differs), and catch staged-only paths with `diff-index --cached --name-only -z HEAD -- <spec>`. It is stricter
     for eol, ident and filter conversions, which is right, because the run reads the bytes on disk. It also stops
     the descent into a submodule.
  3. For leaves and projects, decide whether to turn filters off (for example by refusing a `.gitattributes` with a
     `filter=` line, or by reading config and passing empty `filter.<x>.*` values for each name) or to accept the
     risk for repos the factory made.
  4. `tree.child` checks a preset `submodule.<name>.url` with `CheckURL`.
  5. Tests first: the PL-T11b probes (a blob:none clone with a planted uploadpack, `ext::` and `fd::`; a committed
     `* filter=evil` with a repo-local `filter.evil.clean` and a stale file stamp) against each call site. Also pin a
     realm hash value in a test (an executable file, and `a/b` beside `a.b`), so the change of the dirty check
     cannot move a hash.
- **Status:** proved for the realm dirty check (the clean-filter probe of the PL-T11b review, 2026-12-10) and for
  library and realm reads before PL-T11 (the lazy-fetch probes); reasoned for the other call sites (the survey in
  PL-T11b's report).

Source of items B-316 to B-318: the build of slice 1 of the
[process library](plans/2026-12-09-process-library-run/plan.md) (2026-12-10, ruling P10 of PL-T17a) and the review of
[yggdrasil#210](https://github.com/ouroboric-dev/yggdrasil/pull/210) (the contract-input change; the founder accepted
its questions Q4 and Q5).

### B-316: a loop part's `implementer: STEP` is refused; the spec does not say what the step gives the loop node

- **Where:** `gungnir` `process/expand.go` (the method `loop` of `expander`, called by `loopUse`; the refusal "a
  loop whose implementer is a step is not resolved yet"); the process library spec §3.3 (a loop's `implementer`).
- **Problem:** the spec lets a loop name a step reference as its implementer, and slice 1 refuses it, because the
  spec does not say what the step gives the loop node: its prompt, its skills, its limits, and how the step's input
  and output relate to the loop's own.
- **Fix:** a spec change first: say which fields of the step the loop node takes (prompt, skills, limits), and how the
  step's `input` and `output` meet the loop's. Then resolve it, test first: a loop whose implementer is a step
  resolves to a loop node with those fields.
- **Decision (founder, 2026-12-10):** it stays refused until a graph needs it; the first need is likely a comparison
  of implementer prompts by runs, as B-318 does for reviewers. When it is built: the step gives the loop node its
  prompt, skills and limits; the loop keeps its own `input` and `output`; a step whose `output` is not the loop's
  implementer output is refused, and so is a step with `read_only` or `scratch`, since an implementer writes (the
  same rule as B-351).
- **Status:** decided (deferred until a need).

### B-317: refuse two contract owners at `ready` (contract-input Q4)

- **Where:** the readiness check (`ready`) of Odin; the leaves file's `leaf.contract_copy` and `leaf.contract`; the
  [contract-input change](changes/2026-12-09-contract-input/tasks.md), follow-ups.
- **Problem:** "No input, with a reason" brings back the original problem: the loop works blind, and only the
  acceptance run catches the copy, after the money is spent. It cannot happen with `software` today.
- **Fix:** the readiness check refuses a leaves file in which a leaf that keeps a copy (`leaf.contract_copy`) consumes
  two leaves that own a contract (`leaf.contract`), before any task runs. The process library already checks `serves`
  at that point. Test first: such a leaves file is refused at `ready`, naming the leaf and the two owners.
- **Status:** reasoned (founder accepted it in the review of yggdrasil#210, Q4).

### B-318: give the reviewers the contract, compared by runs (contract-input Q5)

- **Where:** a loop part of the process library (its reviewers' `input`); the
  [contract-input change](changes/2026-12-09-contract-input/tasks.md), follow-ups.
- **Problem:** next to problem 5 of the rebuild (reviewers pull against each other): the fight of the simplicity and
  quality reviewers in T016 was about this rule, the client-side check of an 8-character password, and the contract
  is the natural referee for it.
- **Fix:** once the process library lands, compare by runs a loop whose reviewers get `api_contract` with one whose
  reviewers do not.
- **Status:** reasoned (founder accepted it in the review of yggdrasil#210, Q5).

Source of items B-350 to B-368: the final review of process library slice 1 (2026-12-10), the whole-slice review of the
[process library](plans/2026-12-09-process-library-run/plan.md) at gungnir `b2ffdd2`, odin `e2d4200`, jormungandr
`388d1ef` and voluspa `25c50c7`. Its fixes (the hash guards, the reviewer order and attempts bounds of the implement
loop, and the `(<nil>)` tail of the pin refusal) went in the fix wave; these are the items it left open.

### B-350: voluspa's CI could run the proof that `software` from libraries equals the legacy pack (a choice)

- **Where:** `jormungandr` (`library.yaml`, `steps/`, `loops/`), `voluspa` (`graphs/software`, `software/`), the proof
  of criterion 1 in `odin` `internal/cli/process_proof_test.go`.
- **Problem:** the proofs of criteria 1, 2 and 9 skip in odin's CI, because the sibling repos are not beside it (item
  B-240). The fix wave added a hash guard in each repo that keeps the 12 prompts equal, but nothing in CI compares the
  node fields of `graphs/software` and the step manifests with `software/graph.yaml`. The legacy pack stays until
  slice 3 retires it.
- **The choice put to the founder:** (a) keep the hash guards and wait for slice 3, which removes the second copy;
  or (b) have `jormungandr` export its library as an `embed.FS` (`library.yaml`, `steps/`, `loops/`), so that a test in
  `voluspa` imports it, runs `process.Resolve` of `voluspa/software` against `os.DirFS(".")` and compares the result
  field by field with `software/graph.yaml` and its prompts. (b) runs criterion 1 in voluspa's CI with no sibling
  checkout, at the price of an exported Go package in a repo that holds only parts today and a new module edge from
  `voluspa` to `jormungandr`. (b) is the reviewer's pick if the legacy pack lives for more than one slice.
- **Decision (founder, 2026-12-10):** neither (b) nor a wait. Keep the hash guards, and close the gap with B-240: once
  `odin`'s CI checks the sibling repos out at their `main`, the proofs of criteria 1, 2 and 9 run there, including the
  field-by-field comparison that the hash guards do not make. (b) is dropped: it adds a lasting module edge from
  `voluspa` to `jormungandr` to guard a copy that slice 3 deletes.
- **Status:** decided (done with B-240).

### B-351: may a `step`, `loop` or `steps` parameter swap in a part with other `read_only`, `scratch` or `when`? (a question)

- **Where:** `gungnir` `process/params.go` (`useGiven`, and the gate check that only covers kind `graph`),
  `process/expand.go` (the copy of `ReadOnly`, `Scratch` and `When` from the step a value names); the process library
  spec §3.5 and §5.
- **Problem:** spec §3.5 lists `scratch`, `read_only` and `when` among what no parameter may set, yet a parameter of
  kind `step` can. Say a graph exposes `review: {kind: step, default: jormungandr/reuse-review, sets: reuse.step}`;
  `--set review=mine/x`, where `mine/x` has no `scratch`, turns a scratch session into one that works in a leaf. No
  first-party graph exposes such a parameter and the operator controls every library, so it is not an escalation
  today. Reviewers are safe: `reviewerStep` forbids all three.
- **Question for the founder:** should a reference keep its default's `scratch`, `read_only` and `when`, refusing any
  other value as `keepsGates` does for gates; or may a reference change them, and the spec says so in one sentence?
  The answer decides the check; a spec ruling comes first.
- **Decision (founder, 2026-12-10):** a reference keeps its default's `scratch`, `read_only` and `when`; any other
  value is refused, as `keepsGates` refuses fewer gates. Spec §3.5 already lists the three among what no parameter
  sets, so the code comes in line with the spec: the spec gains one sentence under "Part references keep the gates",
  and the check is tested first (a `step` value with another `scratch` is refused, naming the parameter, the value
  and the default). An author who wants a variant that writes includes it in a graph of their own.
- **Status:** decided.

### B-352: a refusal after the library pin commit leaves the pin with no run

- **Where:** `odin` `internal/run/run.go` (`pinLibraries` at about line 1147, then `openSandbox`, `openGrader` and
  `Design.Write`); `pinGraph` has the same order.
- **Problem:** each refusal after the pin removes the run folder but cannot undo the commit. On the first library run
  of a project with the container engine down, the run is refused and the project holds a commit "Pin the libraries
  …". Spec §3.9 says the libraries are pinned "after the run starts". The result is harmless, since the pins are the
  heads just read, and the legacy graph pin behaves the same.
- **Fix:** move `pinGraph` and `pinLibraries` to just before `r.begin`. Test first: a run refused by `openSandbox`
  leaves `umbrella.yaml` and the commit count as they were.
- **Status:** reasoned (final review of process library slice 1, finding M3).

### B-353: a refusal of the first check of a process pack names a file that the refusal deletes, and no part

- **Where:** `odin` `internal/run/run.go` (`checkNode` messages start with `graphPath`, at about line 331),
  `internal/run/process.go` (`prepareProcess`, which removes the run folder on a `Prepare` error).
- **Problem:** the first library run on a `factory.yaml` with no agent for a role that a step names (for example
  `designer` or `retrospective`) gives `/proj/.factory/runs/<id>/process/graph.yaml: node ui-screen: …`, a file that no
  longer exists, and not `jormungandr/ui-screen`. The node id and the rule are named; the part is not. The global
  constraint is "refusals name the part and the rule".
- **Fix:** in `prepareProcess`, on a `Prepare` error, replace the pack's path with `the resolved graph <ref>`, and
  append `node X comes from <chain>` from `Record.Sources` for each node id the message names. Test first: a
  `factory.yaml` with no `designer` agent refuses naming `jormungandr/ui-screen`.
- **Status:** reasoned (final review of process library slice 1, finding M4; build task PL-T12 M6).

### B-354: limits and formats that two modules share are kept in step by comments, not tests

- **Where:** the limits in `odin` `internal/library/library.go`, `internal/realm/realm.go` and `gungnir`
  `process/read.go`; the hash format in `gungnir` `schema/hashtree.go` (`schema.HashTree`) and in `odin`
  `internal/realm` (`hashFolder`); the prompt-input rule in `gungnir` `CheckPrompts` and in `odin`
  `internal/run/promptinputs.go` (ruling P6).
- **Problem:** someone raises the realm limit or changes the realm hash format, and the library reader and the record's
  part hashes silently differ from the format the spec names. Odin never calls `HashTree`. No test pins a realm hash
  value, and the fixture of `HashTree` has no file `a.txt` beside a folder `a`, and no root `.git`.
- **Fix:** one `odin` test that asserts `library.MaxFiles == process.MaxLibraryFiles` and the same for each limit, and
  one golden test that hashes a fixture (an executable file, `a.txt` beside folder `a`, `a/b` against `a.b`, a root
  `.git`) with both `schema.HashTree(os.DirFS(d), ".")` and `realm.Hash(d)`, and pins the value.
- **Status:** reasoned (final review of process library slice 1, finding M6; build items PL-T01 M6 and PL-T11b M2).

### B-355: criteria 5 and 6 are proved in layers, not end to end

- **Where:** `gungnir` `process/params_test.go`, `schema/process_test.go`; `odin` `internal/run/process_test.go` (the
  `libraryPair` fixture).
- **Problem:** the layers and the fingerprint's invariances are tested apart, on hand-built records. No test resolves
  the same graph with factory `4` and with `--set 4` and compares fingerprints, and none commits an unrelated file to
  a library and compares. A later change that records the factory value as another Go type (for example `uint64`) would
  split the fingerprints with no red test.
- **Fix:** two short tests in `odin` `internal/run/process_test.go`, one for each criterion, on `libraryPair`.
- **Status:** reasoned (final review of process library slice 1, finding M7).

### B-356: `processValue` has two canonical forms that no producer uses

- **Where:** `gungnir` `schema/process.go` (`processValue`, at about line 46), `process/params.go` (the duration text
  of the resolver), `Process.Check`.
- **Problem:** `processValue` writes a `time.Duration` as `"10m0s"`, but the resolver records `"10m"`, and it writes a
  non-string element of a `[]any` as `""`. Another producer of `ygg.process/v1` (the slice-3 editor, or a test helper
  such as the one in `schema/process_test.go`) that records a `time.Duration` gets a different fingerprint from the
  resolver's for the same value.
- **Fix:** write `schema.Duration` and `time.Duration` in the resolver's unit form, with one shared `duration`
  function, and refuse a non-string list element in `Check`. Test first: the two types give the same bytes as the
  text form.
- **Status:** reasoned (final review of process library slice 1, finding M8; build item PL-T04 F3).

### B-357: Odin reads and buffers the whole library repo, not only the library

- **Where:** `odin` `internal/library/library.go` (`Tree(ctx, commit, "", …)`), `internal/git/tree.go` (`ls-tree`
  output held whole before the count check).
- **Problem:** every path of the repo is read. If `jormungandr` gains a symlink in `testdata/` or a submodule, every
  library run is refused, though no part touches it. All blobs of the repo, up to 64 MiB, are read on each run. The
  spec is met as it stands.
- **Fix:** read only `library.yaml` and the level folders it lists (pathspecs), and stream `ls-tree` with the count
  check on each record. Test first: a library repo with a symlink outside its levels resolves.
- **Status:** reasoned (final review of process library slice 1, finding M9; build item PL-T11).

### B-358: `ygg pin` does not check that the folder's `library.yaml` name is the key it pins

- **Where:** `odin` `internal/run/process.go` (`PinLibrary`, at about line 453).
- **Problem:** `ygg pin mine` where `/abs/mine/library.yaml` says `name: other` commits the pin, and the next run that
  reaches `mine` refuses. Spec §3.9 says the key MUST equal the manifest's name. A pinned library that no graph
  reaches, and is misnamed, is not refused either.
- **Fix:** `library.Open` at the commit, read `library.yaml` and compare its name with the key, before the commit.
  Test first: the pin of a misnamed folder is refused and commits nothing.
- **Status:** reasoned (final review of process library slice 1, finding M10; build items PL-T12 M1).

### B-359: `input_names` collisions pass `ParseGraph`

- **Where:** `gungnir` `schema/graph.go` (`checkInputNames`); the resolver's `distinctNames` in `process/`.
- **Problem:** the resolver refuses two inputs that share a prompt name, but a hand-written schema 2 graph can still
  write them.
- **Fix:** move the rule into `checkInputNames`. Test first: such a graph is refused by `ParseGraph`.
- **Status:** reasoned (final review of process library slice 1, triage of PL-T03 M2).

### B-360: seven copies of the rule "a clean, absolute directory that is not the root"

- **Where:** `gungnir` `schema/factory.go` (six copies) and `schema/models.go` (one).
- **Problem:** the same check is written inline seven times, so a change of the rule goes in one place and not the
  others.
- **Fix:** one helper that the seven call, with its own test.
- **Status:** reasoned (final review of process library slice 1, triage of PL-T05).

### B-361: the container drift test drops `nodes` and the outer keys of a schema copy

- **Where:** `gungnir` `schema` (the copy of the container schema, and its drift test).
- **Problem:** the drift test covers only part of the schema copy, so a change of `nodes` or an outer key in one of the
  two does not turn it red.
- **Fix:** complete the drift test to cover `nodes` and the outer keys.
- **Status:** reasoned (final review of process library slice 1, triage of PL-T02 M2).

### B-362: a graph use with no id and a bad reference names an empty node

- **Where:** `gungnir` `process/expand.go` and `schema` (the refusal of a bad `graph` reference in a use).
- **Problem:** the refusal for a use with no `id` names the node as `""`, which says nothing. Spec §3.7 wants the part
  and the rule named.
- **Fix:** name the use by its reference (or its position) when it has no id. Test first.
- **Status:** reasoned (final review of process library slice 1, triage of PL-T02 M3).

### B-363: a bad input of the top graph loses the detail of `ParseGraph`

- **Where:** `gungnir` `process/read.go` (reading the top graph).
- **Problem:** when the top graph has a bad input, the resolver's message omits the detail that `ParseGraph` gives.
- **Fix:** carry `ParseGraph`'s message in the refusal. Test first: the detail shows.
- **Status:** reasoned (final review of process library slice 1, triage of PL-T07 F2).

### B-364: `--library` reads a local folder twice, with two copies of the walk rule

- **Where:** `gungnir` `process/read.go` and `schema/hashtree.go` (`HashTree`, which has an unbounded `ReadFile`);
  `odin` `internal/library` (the local read of `--library`).
- **Problem:** for `--library` only, a file may change between the read and the hash, and `HashTree` reads any size.
- **Fix:** one bounded walker that reads each file once and hashes what it read.
- **Status:** reasoned (final review of process library slice 1, triage of PL-T06 M2).

### B-365: the resolver has no limit on the flat graph's node count

- **Where:** `gungnir` `process/expand.go` (includes with ids).
- **Problem:** the nodes of nested includes with ids grow as 2 to the power of the depth. The resolver has no bound on
  the flat graph, so a library can make it build a graph too big to use before any check refuses it.
- **Fix:** refuse a flat graph above a node limit (for example 5000), naming the include chain. Test first.
- **Status:** reasoned (final review of process library slice 1, triage of PL-T07 F5).

### B-366: the fd test of `hashLimited` cannot stop git if the fix regresses

- **Where:** `odin` `internal/realm/realm.go` (`hashLimited`) and its fd test in `realm_test.go`.
- **Problem:** the function takes no context, so the test cannot kill a git process that a regression leaves running.
- **Fix:** give `hashLimited` a context, and let the test cancel it.
- **Status:** reasoned (final review of process library slice 1, triage of PL-T11b M1).

### B-367: the reviewer branch of `promptFor` is untested

- **Where:** `odin` `internal/engine/prompt.go` (`promptFor`, its reviewer branch).
- **Problem:** the two lines for a reviewer have no test.
- **Fix:** add the test with the first loop that includes a graph with an id.
- **Status:** reasoned (final review of process library slice 1, triage of PL-T10 M1).

### B-368: `uibuild` writes `.ygg-inputs/<node id>/`, so an included `ui-design` gives other paths

- **Where:** `odin` `internal/engine` (the `.ygg-inputs/<node id>/` folders, `prompt.go` and `screens.go`); the prompt of
  `jormungandr/ui-screen`.
- **Problem:** a graph that includes `ui-design` with an id gives the implementer paths such as `ui--ui-design`. They
  are consistent, but they are not the name the prompt says.
- **Fix:** decide whether the path uses the node's own name or its flat id, and test an include with an id.
- **Status:** reasoned (final review of process library slice 1, triage of PL-T10 M2).

Source of items B-319 to B-335: the rebuild after the review-loop change (run `20261209-014714-8f75c8`,
2026-12-09 to 2026-12-10, the 27 tasks of the client gallery; the task `RL-T13` of
[the change](changes/2026-12-08-review-loop/tasks.md)). The run finished all 27 tasks with 25 stops; each stop is
journaled with a verdict outside the repos. Lines are at `odin` `24f7967`, `gleipnir` `378d137`, `midgard-react`
`1155da9`, `helheim-go` `2d4f58a` and `jormungandr` `10d78d7`.

Seen again in the run, with no new item: B-119 (an unpriced model ran a whole session before the refusal), B-240 (the
real-realms test broke on `odin` `main` after odin#140 and CI skipped it), B-292 and B-295 (the sandbox's name lookups
failed `integration` in T006, T010, T011 and T012, at the loop, the merge and the move), and B-020 (a session stopped
by hand left no usage in the ledger). Fixed during the run: B-261 by odin#135 (a refusal carries the end of the
check's output), B-310 by the first-look-attempt change (odin#137, jormungandr#19), and the reviewers' turn cap by
the configurable-turns change (yggdrasil#220; in the run, 17 of 213 reviewer sessions were refused at 20 turns).

### B-320: a contract that `oasdiff` cannot load reaches the implementer as "the script exited before it reached a tool"

- **Where:** `helheim-go` `devcontainer/checks/go-contract.sh` (`set -e`; the two `oasdiff` calls after the lint
  stage) and `devcontainer/checks/lib/result.sh:65-67` (the message for a script that staged nothing).
- **Problem:** in T007 the implementer wrote `description: 900` (a number where a string goes) in `openapi.yaml`.
  `vacuum` passed it; `oasdiff` could not load the file, the script printed "BREAKING" by mistake and died with
  `oasdiff`'s code 102. The finding said only "the script exited 102 before it reached a tool", which is wrong: two
  tools had run. Attempts 2 and 3 changed nothing and called it a fault of the harness. The task took 5 attempts and
  a person's ruling that named the line.
- **Fix:** stage `oasdiff` as the script stages `vacuum` and `sqlc`, so its error is the finding; and before
  `oasdiff`, check that the file loads as OpenAPI and name the line when it does not. Test first: a leaf whose
  contract has `description: 900` gives a finding that names that line.
- **Status:** proved (the run: `logs/client-gallery-lite-t007-implement-1-contract.log`).

### B-321: a made-up test secret that looks random stops the run, and approving it costs the attempt

- **Where:** the secret scan before a commit (`odin` `internal/engine/engine.go`, the hard stop
  `real-secrets-or-user-data`); the rule on test values in `helheim-go` and `midgard-react` (`prompts/implementer.md`
  and the template's `AGENTS.md`).
- **Problem:** the scan stopped the run twice on values that the tests made up: a gallery secret of 43 characters in
  a Go test's fake database (T009), and the contract's own example gallery secret in a web unit test and an e2e test
  (T026). The prompts say that a test uses made-up values; a value made up to look like the product's secret looks
  random, and random is what the scan stops. Approving the stop puts the leaf back to its last checkpoint: the work is
  lost and the attempt is used.
- **Fix:** say in both realms' rules that a test secret is made up so that it looks made up, with an example
  (`strings.Repeat("s", 43)`, `"s".repeat(43)`), and that the contract's examples are not copied into tests. A
  change of the scan itself (an allow-list for such patterns, or for values that the committed contract already
  holds) weakens a guardrail and needs the founder.
- **Status:** proved (stops 4 and 25 of the run; the values were read with their characters hidden).

### B-322: a test inside a loop's check that fails on a name lookup is the work's failure

- **Where:** the Go realm's `integration` check and the typed results of its tests; `odin` `internal/engine/loop.go`
  (the ladder's reading of a result). B-295 is the same fault at a merge and a move, and B-292 is its cause.
- **Problem:** the kind `service` (RL-T14) covers a check that cannot reach its service itself. When the check
  reaches the database and a test inside it then fails with `lookup postgres on 10.89.1.1:53: i/o timeout`, the
  failure is the test's, so the work's. In the run it cost T011 two attempts and T012 two more (3 and 16 tests
  failed, with no code change between), and each lost attempt is a new round of review.
- **Fix:** have the check classify a test failure whose error is a lookup or connection failure of a named service
  as the kind `service`, so the loop asks once more and uses no attempt. Fixing B-292 removes the cause. Test first:
  a typed result with one test failed on `lookup postgres ... i/o timeout` is read as `service`.
- **Status:** proved (the run's logs of T011 and T012, attempts 3 to 5).

### B-323: `ygg doctor` passes when a sandbox mount is gone, and the sandbox then times out twice

- **Where:** `odin` `internal/cli` (the doctor's sandbox checks; `cfg.Sandbox.Mounts` is read in `deps.go:108` and
  `models.go:135` but not checked); `ouroboric/scripts/ygg-engine.sh check`, which does check it.
- **Problem:** after a restart of the PC the bind mount that `sandbox.mounts` names was gone. `ygg doctor` said all
  was well; the web sandbox's compose waited for `postgres` and the start failed after 2 minutes, twice, and the run
  failed (stop 8).
- **Fix:** the doctor, and the start of a sandbox, check that each mount's host folder is mounted where the engine
  sees it, and say which one is missing. Test first: a config whose mount's engine path is an empty folder fails the
  doctor with that path.
- **Status:** proved (stop 8 of the run).

### B-324: a review request carries more pictures than the provider takes

- **Where:** `odin` (what a reviewer of a task with screens is given) and `gleipnir` `opencode` (the request); the
  provider routing of the reviewer's model.
- **Problem:** T016's screens check kept 24 pictures, and each review of the task sent all 24. OpenRouter sent the
  spec review to a provider that takes at most 8 images a request; it refused three times and the loop stopped twice
  (stops 13 and 14). Earlier reviews with 24 pictures had gone to other providers. The founder then blocked that
  provider by hand.
- **Fix:** keep a request inside the provider's limit: send the pictures over several turns, or fewer (one width and
  mode a state, the rest on request), or require a provider that takes them (a provider order in the role). Test
  first: a reviewer given 24 pictures with a limit of 8 sends no request with more than 8.
- **Status:** proved (the run's ledger at T016, 21:40 to 22:00 on 2026-12-09).

### B-325: a pointer move refused with no returns left fails the run instead of giving the task up

- **Where:** `odin` `internal/engine/land.go` (the move's returns to the loop) and `engine.go` (`blockTask`).
- **Problem:** when a move's acceptance refuses the task after both returns are used, the node fails and the run
  stops with exit 1. `ygg resume` starts the move again, but neither resume nor `retry` can send the task back to
  its implementer with a reason. At T016 that was the only way left to give the implementer the fix, so I stopped the
  run by hand and added a feature gate (stops 15 to 17).
- **Fix:** give the task up (`blockTask`, as a loop that gave up does), so the rest of the run goes on and `retry`
  can reach the task with a reason. It changes behavior the spec states, so it goes through a change proposal. Test
  first: an engine test whose move is refused three times ends with the task blocked and the run going on.
- **Status:** reasoned (the code was read; the run came within one refusal of it at T016 and T023).

### B-326: a person's ruling at a `reviewer-unreadable` stop cannot reach the implementer

- **Where:** `odin` `internal/engine/gates.go:556` (a rejection there asks the reviewers again on the same attempt)
  and `escalation.go:212`.
- **Problem:** a reviewer that could not answer stops the loop for a person. Rejecting asks the reviewers again, and
  the reason goes to the reviewers only. At T016 the person also had the fix of a failed move for the implementer
  (stop 14), and there was no way to send it: the ruling had to ask a reviewer to raise it as a finding.
- **Fix:** let a ruling at that stop carry a note for the implementer, which goes to the next attempt as a person's
  reason does. Test first: a ruling with a note at a `reviewer-unreadable` stop reaches the next implementer prompt.
- **Status:** proved (stops 14 and 15 of the run).

### B-327: a reviewer session that stalls or is refused by the provider stops the run for a person

- **Where:** `odin` `internal/engine/loop.go` (a reviewer session that ends with no answer) and the escalation
  `reviewer-unreadable`.
- **Problem:** 6 of the run's stops were a reviewer that gave no answer (stalls, a provider's refusal, the engine),
  with nothing wrong with the work. Each waited for a person, and the person's only answer was "ask again". Stop 20
  waited three hours. 14 reviewer sessions in all were ended as stalled.
- **Fix:** ask a reviewer that gave no answer once more in a fresh session, on its own, before the stop; count it in
  the ledger. Test first: a scripted reviewer that stalls twice and answers the third time ends with no stop.
- **Status:** proved (stops 7, 10, 13, 14, 18 and 20 of the run).

### B-328: the inactivity guard sees only the events between steps, so a slow step looks like a stall

- **Where:** `gleipnir` `opencode/opencode.go:80` (`Inactivity`, default 5 minutes), which reads opencode's events,
  and opencode prints one event a step.
- **Problem:** a step's silence is its tokens over the provider's speed. In the run, review steps had p50 182,
  p90 3,760 and p99 9,117 tokens; a provider at 4 tokens a second makes a third of the steps pass 3 minutes, and the
  first step of a review is a big one. Most "stalls" with 0 or 1 events were slow work, not hangs. A guard of 5
  minutes covers about 14,000 tokens a step at 47 tokens a second, and nothing at 4.
- **Fix:** read opencode's streamed part updates as output, so a step that streams is not silent. Test first: a
  scripted session that streams parts for 6 minutes inside one step is not ended.
- **Status:** proved (the run's 1,440 review steps, measured on 2026-12-10 at 00:25 UTC).

### B-329: the ledger does not say which provider served a session, at what quantization and speed

- **Where:** `gleipnir` `opencode` (the session's usage) and the ledger's `node_finished` line; `gungnir` (the
  usage's fields).
- **Problem:** OpenRouter picks a provider for each request. In the run the providers that the founder blocked or
  allowed (one that takes 8 images, one at 4 tokens a second) changed the reviews' cost, speed and failures, and the
  ledger cannot show which session went where. Benchmarks of a model are then a mix of providers.
- **Fix:** record the provider, its quantization when the response gives it, and the tokens a second of each session.
  It changes a contract, so a version of Gungnir goes with it.
- **Status:** reasoned.

### B-330: a reviewer session ran 24 minutes past its limits

- **Where:** `odin` `internal/engine/loop.go:441` (the reviewer's `timeout`), `gleipnir` `opencode` (the inactivity
  guard).
- **Problem:** at T013 the spec reviewer's session ended after 24.5 minutes with "context canceled" (ledger seq
  1456), though the reviewer's limit is 10 minutes and its inactivity guard 5. Why neither ended it is not known; the
  engine was failing that morning (stop 7), so a `podman exec` before opencode is a likely place. Separately, the
  fixed 10-minute limit ended two healthy reviews (T014, T017); with turns now set per step (yggdrasil#220), the
  time limit should follow.
- **Fix:** find which call held the session (bound every engine call before the agent starts by the same deadline);
  and make the reviewer's time limit a step parameter beside its turns. Test first for the first part: a scripted
  engine call that hangs is ended by the session's deadline.
- **Status:** proved once (seq 1456); the cause is open. The second part is done: each step's time limit is a
  parameter, and the reviewers' default is 15m (jormungandr#24, voluspa#28, odin#151; change
  `2026-12-10-configurable-timeouts`).

### B-331: the acceptance run keeps no output of the app it starts, and a server that dies uses the task's returns

- **Where:** `midgard-react` `devcontainer/checks/accept-e2e.sh` (the web app and the API it starts for Playwright);
  `odin` `internal/engine/land.go` (a refusal sends the task back).
- **Problem:** three moves were refused because the web app's server died under the tests (T017 once, T023 twice):
  13 to 23 tests passed, then every page load was refused. The log held only connection errors; the server's own
  output was not kept, so the cause took a reproduction by hand (`serve.mjs` died when a page was closed mid-load,
  fixed in midgard-react#55). Each refusal used one of the task's two returns and a round of review, and the third
  would have failed the run (B-325).
- **Fix:** keep the app's and the API's output in the check's log, and say "the app exited (code or signal)" when it
  did; a server that exits under the tests is a fault of the realm, reported as one, and does not send the task
  back. Test first: an acceptance run whose app exits mid-suite reports the exit and is not a refusal of the task.
- **Status:** proved (the run's acceptance logs of T017 and T023; the reproduction of midgard-react#55).

### B-332: the screens check takes pictures of error states and calls them the success state

- **Where:** `midgard-react` `devcontainer/checks/web-screens.sh` and `web-screens-build.sh` (the build against Prism
  on the leaf's copy of the contract). Next to B-234.
- **Problem:** the gallery's pictures showed "Gallery not found" from T020 or earlier, and the client gallery's
  showed its not-found page (T023, T026; the run's retrospective names seven tasks): the page got a 404 from the mock.
  The mock's log is not kept, so the cause is open (a path that Prism does not match, or Prism choosing the 404).
  The reviewers judged the run's main screens from code alone, and spent turns finding out why each picture showed
  an error.
- **Fix:** keep the mock's log; a picture of a screen asked with no state that shows an error or not-found state is
  a finding of the check, not a picture; and seed the mock, or route the app's calls, so the success state renders.
  Test first: a screen whose call gets a 404 from the mock gives a finding.
- **Status:** proved (the run's pictures `gallery._.light.1280.built.png` of T022 and T023, and T026's). One cause
  found 2026-12-10: the check's stand-in answers carried `/api` paths and never matched; fixed in
  [midgard-react#57](https://github.com/ouroboric-dev/midgard-react/pull/57). Whether it is the only cause waits for
  a run.

### B-333: the run's cap is not checked against the key's own limit at the provider

- **Where:** `odin` `internal/cli` (`ygg doctor`, and the run's start); the factory's budget (`budget.usd`).
- **Problem:** the OpenRouter key had its own monthly limit of $15, apart from the account's balance and from the
  run's cap of $30. At $15.01 a reviewer's request was refused and the run paused for 3 hours 14 minutes (stop 23).
  Nothing before the run could have said so.
- **Fix:** where the provider tells it (OpenRouter's key endpoint gives the limit and what is left, without the
  key's value), the doctor and the run's start compare what is left with the run's cap still free, and warn when it
  is lower. The key itself is never printed. Test first: a fake key endpoint with $1 left warns for a run whose cap
  has $10 free.
- **Status:** proved (stop 23 of the run).

### B-334: `api/run` answers 500 for a run.json that has no status

- **Where:** `odin` `internal/graphserve/server.go:126` (`api/run`) and the run view built for it.
- **Problem:** a `run.json` of schema `ygg.run/v3` that parses and has no `status` gives a 500, not a 422: the view
  fails its own schema check. The test of the run-state readers got its 422 from an unknown key only. It is on
  `main`.
- **Fix:** read a run.json with no status as unreadable (422 with the reason). Test first: `api/run` on
  `{"schema":"ygg.run/v3"}` answers 422.
- **Status:** proved (a probe in the build of the run-state readers, odin#138).

### B-335: models for the reviewer role are chosen on a benchmark that is too short

- **Where:** the reviewer benchmark (`ouroboric/scripts`); the role's settings in `factory.yaml` (`reasoning`).
- **Problem:** a model that passed the benchmark (20 of 20 planted faults, 3 to 4 steps a session) was switched in
  at T014 and thought 2.5 times more a step than the model before, and took twice the steps, on the run's real
  reviews: its first two reviews passed the 10-minute limit or stalled (stop 10), and the founder switched back. The
  effort setting made no measurable difference to it.
- **Fix:** benchmark reviewers on replays of real reviews (this run's T011 to T014 are recorded), and give the role
  a thinking budget in tokens (`reasoning.max_tokens`) beside the effort. Test first, for the budget: the adapter
  passes the budget to the provider's request.
- **Status:** proved (stop 10 of the run; the effort probe of 2026-12-09).

Source of items B-336 to B-343: the founder's grade of the rebuild after the review-loop change (run
`20261209-014714-8f75c8`), by hand, on 2026-12-10 and 2026-12-11. The run's grade node skipped itself ("graded:
skipped, no grader in factory.yaml"), so the founder used the product on a copy started by `start.sh` on the host.
As built it scored 0: every API call from the browser was a 404 (B-193). With a one-line fix to the copy's
`serve.mjs`, the founder graded the tasks graph 10/10 for its outcome ("everything worked flawlessly and the design
was respected") and 2/10 for its efficiency ("too much time and cost for this project"). Most of the feedback is on
the design and UI graphs. The founder's full text is kept with the run's journal, outside the repos.

### B-336: an up-front, binding API contract, and Given/When/Then scenarios that each task unblocks

- **Where:** the spec stage of the `software` graph (a new step), the plan's tasks (`features.json`), the task
  loop's checks, and the realms that run a product whole (`midgard-react` `accept-e2e.sh`, `niflheim-local`).
- **Problem:** nothing written by someone other than the implementer checks what the product does. The web leaf's
  Playwright specs are the implementer's own, and in this run all 8 that touch the API stub it with `page.route`.
  The API contract grows task by task from fragments in the plan, so it has no full form before the code (no API
  docs) and drifts (T016).
- **Proposal (the founder, 2026-12-10 and 2026-12-11):**
  1. A new step in the spec stage writes the whole OpenAPI contract before any code. **It is binding:** tasks build
     it as written; a task that finds it wrong stops, and a ruling changes the contract and its scenarios together.
  2. A step turns the contract, the other specs and the design into behaviour scenarios in Given/When/Then form. The
     tooling and the step's exact inputs are open.
  3. Each task names the scenarios it unblocks. A scenario runs from the move of the last task that names it, so no
     scenario runs while it is expected to fail; from then on the task loop runs it, as a gate for the task that
     unblocked it and as a regression test for every later one.
- **To settle in a design:** two levels (API scenarios over HTTP, which an API task can unblock; browser scenarios
  through port 3000); the loop's sandbox must start the whole product, the other leaf at its current main;
  implementers read the scenarios but may not edit them; the plan check refuses a scenario that no task unblocks; the
  step that writes them belongs to the process library (tell the library session first). It replaces the
  implementer-written "journeys" (a second option of the same discussion) and B-194's gate before the grade.
- **Decided 2026-12-11 (the founder):** one contract only: the OpenAPI file the step writes is the contract, Odin
  puts it in the API leaf as its `openapi.yaml`, and the web leaf's types come from it, never retyped. Tasks name the
  operations they build, so the contract probe (B-193's fix) and the scenarios cover only the operations of done tasks.
  The scenarios use an existing, standard tool, not one of our own, and one that is independent of the product's
  language (they drive the running product through the browser and HTTP); the candidates are Karate, Gherkin through
  playwright-bdd, and Robot Framework, to settle with a short spike. They run in the loop beside the leaf's checks,
  in their own sandbox; a product that does not start gives one finding, not one a scenario.
- **Tool (the founder, 2026-12-11, after the spike ST-T01):** playwright-bdd, Cucumber's Gherkin run by Playwright.
  In the spike, both it and Karate ran the three scenarios on a copy of the built client gallery, and each scenario
  failed when the product broke its rule, with no flaky result in 10 runs. playwright-bdd won on four counts:
  - every step reads as an English sentence (`When I enter "0000" in "Download PIN"`), while Karate's browser lines are
    mostly code;
  - Playwright finds a field by its label and a button by its role, as the design names them, while Karate needed an
    XPath helper;
  - it ran the three scenarios in 3.6 s, against 7.1 to 7.6 s for Karate;
  - it adds 43 MB to the Node, Playwright and browser the web realm already has, while Karate needs Java and a full
    Chromium (393 MB).

  Its cost: the factory owns about 100 lines of TypeScript steps, 57 of them generic and 40 of them setup steps for
  one product. Both tools write JUnit XML and Cucumber JSON per scenario, choose scenarios by tag, run with no network
  and have open licences.
- **Learned in the spike, for the design:**
  - a scenario must say exactly when a rule bites: "a wrong PIN 5 times, then too many attempts" failed on a product
    that blocks from the sixth try, and the brief allowed both readings;
  - a status code alone can pass for the wrong reason, so a scenario checks the reason too (a 403 for
    `downloads_off`, not any 403);
  - a check that something is absent passes at once unless the step waits for the page first;
  - passing `--reporter=list` to playwright-bdd on the command line silently stops the result files.
- **Status:** built through its free proof; **the paid run is pending.** The change
  `changes/2026-12-12-binding-contract-and-scenarios/` is done through CS-T19 (2026-12-13): the graph
  `voluspa/software-scenarios` runs the binding contract and the scenarios, and the content smoke proves it on
  scripted agents. Left:
  - **CS-T20, the paid run** (the client gallery benchmark on `software-scenarios`), deferred by the founder on
    2026-12-13 for lack of tokens. It starts only with the founder's own yes and dollar cap.
  - **An open question for the founder:** the contract has no approval point of its own. The `scenarios` gate shows
    it, but a rejection there runs only the scenarios step again; the contract changes only through an implementer's
    dispute and a ruling (CS-T17). Giving `contract` its own gate is the founder's call.
  - B-459 and B-460, found in the build.

### B-337: a grade for each step of a graph

- **Where:** the process library's step definitions (`jormungandr`), the run record, `ygg metrics`.
- **Problem:** the run has one grade, at the end, and this time none (no grader). The founder could judge the tasks
  graph and the design graphs apart, and on two axes (outcome and efficiency), but the factory has no place for
  either: a step does not say how it is graded.
- **Proposal (the founder, 2026-12-11):** a step says how it is graded when it is defined. The founder asks for help
  with what a grade is for each kind of step. A first sketch: the tasks graph's outcome is its scenarios passed
  (B-336), its efficiency the cost and the time a task; a design step's grade is a rubric and a person's score.
- **Status:** reasoned (the founder's grade, 2026-12-11).

### B-338: a deep dive on the tasks graph's efficiency

- **Where:** the `software` graph's task loop; the run record (`by_role`, `loops`, `time`).
- **Problem:** the founder graded efficiency 2/10. The run took 35 h 15 (18 h 30 working), $20.86 billed plus the
  implementer's $27.82 at list price, 3.6 implementer attempts and 7.3 reviews a task (RL-T13's table). Many backlog
  items cut part of it (B-320 to B-327, B-292, B-295, B-310), but nobody has looked for the gaps no item names.
- **Fix:** a deep dive on this run's ledger and transcripts: where time and tokens go per step, per check and per
  review, which work is repeated, and what a task would cost with each open item fixed. Its result is new items and
  an order for the open ones.
- **Status:** reasoned (the founder's grade, 2026-12-11).

### B-339: the design and UI graphs make a product the founder would not ship

- **Where:** the design and UI steps of the `software` graph (`ui-outline`, `ui-recipes`, `ui-screen-*`), the
  reference stylesheet and recipes in `midgard-react`, and the design spec.
- **Problem:** the founder's design feedback, all from the design, none from the build:
  - the log-in and sign-up links appear twice (header and page), in opposite orders and as a link next to a button;
  - no toggle for the theme (light or dark) or the language in the header;
  - the gallery page: uploads say "Uploaded" in place of a check mark; thumbnails of different sizes break the
    grid (wanted: one frame size, the photo fitted inside it); file names are noise on cards and progress rows, and
    the progress rows stay after the uploads finish (wanted: a small picture, then gone); one long page holds
    everything (wanted: tabs for the gallery, its settings and its analytics, with sharing and delete under
    settings and client activity under analytics); a separate card for the gallery's name and link (wanted: an edit
    button beside each, which becomes save);
  - the gallery list shows names only (wanted: a big cover in a frame, then a publish-state icon, the name, the
    photo count and the publish date);
  - the client gallery looks like the photographer's page; it must be made for the client. The founder pointed to
    an existing client-gallery product as the model (the link is kept with the run's journal).
  - password fields have no reveal button, and sign-up and password change ask for no confirmation (see B-341).
- **Fix:** research first: skills and agents for design and frontend work (the founder named
  [impeccable](https://github.com/pbakaus/impeccable) and the design agents of
  [agency-agents](https://github.com/msitarzewski/agency-agents)), then a change proposal for the design graphs.
  The founder is not a designer and expects the research to bring the expertise.
- **Status:** reasoned (the founder's grade, 2026-12-11). The research is done; its proposals are B-388 to B-393,
  and the founder's reference for the gallery list is in B-390.

### B-340: the runtime realm has no mail service, so a product's emails go nowhere a person reads

- **Where:** `niflheim-local` (`pack.yaml`: Postgres and SeaweedFS only; `templates/product/start.sh`); the built
  API writes each message to `DATA_DIR/outbox/outbox.jsonl` when `SMTP_URL` is unset.
- **Problem:** the founder asked for a password reset and "didn't receive any emails". The messages were in the
  outbox file, which a person testing the product does not know about.
- **Fix:** a mail catcher in the runtime realm (an SMTP server with a page that lists the messages), and
  `start.sh` gives the API its `SMTP_URL`; or, smaller, the product start names the outbox file. Test: the runtime
  smoke sends a reset and finds the message.
- **Status:** proved (the founder's test, 2026-12-10; the outbox file of the grading copy).

### B-341: a form's message hides the cause when the answer is one it does not expect

- **Where:** the web implementer's prompt and recipes (`midgard-react`); the built product's sign-up and reset
  screens.
- **Problem:** with every API call a 404 (B-193), sign-up said "Sign-up failed, check the details" and reset gave a
  generic message: the founder took it for an email already in use, and could neither sign up nor log in. A message
  for an unexpected answer that says nothing of it costs the user, and the grader, the cause.
- **Fix:** a rule for the web realm: an answer the screen does not handle says that something went wrong on our side
  and to try again, never "check the details"; and the standard parts of an auth form (a reveal button on a
  password field; a confirmation on sign-up and password change, or the reveal alone, to settle in B-339).
- **Status:** proved (the founder's test, 2026-12-10).

### B-342: keep the client gallery as a benchmark project

- **Where:** `mimir` (the benchmark tasks); this run's brief, replayed design and spec, and the founder's grade.
- **Problem:** the founder wants this project kept to compare later graphs and versions of the factory. Its brief
  and replay exist only in the operator's folders.
- **Fix:** store the brief, the approved design and spec for replay, the founder's grade and the measures of this run
  (RL-T13's table) as a benchmark project; a grader for it waits for B-336's scenarios or a person.
- **Status:** reasoned (the founder's grade, 2026-12-11).

### B-343: the founder's feature requests for the client gallery's next version

- **Where:** the client gallery's brief (B-342).
- **Problem:** four requests from the grade, for the product, not the factory:
  1. the home page needs a purpose: who it is for and why it exists;
  2. a client link the photographer can choose, by default from the gallery's name, with special characters made
     safe (`/g/<client-name>`);
  3. download sizes the photographer chooses in the sharing settings: high resolution (the original, or 3600 px) and
     web size (2048, 1024 or 640 px);
  4. a publish button: an unpublished gallery's link shows a "gallery being built, contact the photographer" page,
     with a warning to the photographer; a published one works as now, and photos added later appear with no new
     publish.
- **Fix:** a second version of the brief, after B-339's research, so the design graphs get these with the rest.
- **Status:** reasoned (the founder's grade, 2026-12-11).

Source of items B-380 to B-387: the deep dive on the tasks graph's efficiency (B-338), 2026-12-11, over the ledger,
the check logs and the transcripts of run `20261209-014714-8f75c8`. The report is kept with the run's journal, outside
the repos. Its summary: 41 working minutes and $0.77 billed a task; the reviewers are 98% of the money and 58% of the
working time. Its top levers: the reviewers side by side (accepted, `2026-12-10-reviewers-side-by-side`, −11 minutes a
task); retrying a stalled reviewer (B-327, B-328, B-330); B-380; B-381; a thinking budget (B-335). With the top ones and
the contract-input change, an estimate of half the time and half the money a task. The savings overlap.

### B-380: land and the pointer move run every check again on the commit the loop just passed

- **Where:** the `software` graph's `-land` and `-move` nodes (`voluspa`, and its parts in `jormungandr`); Odin's
  merge and move (`odin` `internal/engine`).
- **Problem:** land merged the loop's last checked commit 33 times out of 33, and the move moved the pointer to that
  same commit 27 times out of 27. Both ran every per-leaf check again: 64.7 and 54 minutes, about 4.4 minutes a task.
  The repeats found no fault of the work, only 4 name-lookup failures, each of which sent a task back for an attempt
  (T006, T011, T012 twice: 51 minutes, $2.09).
- **Fix:** Odin records the checks that passed on a commit in the loop. Land skips them when it merges that commit
  unchanged (a fast-forward) and runs them only when `main` moved. The move runs only what is new there: `accept` and
  the contract gate. Test first: a task whose land is a fast-forward runs no per-leaf check, and one whose `main` moved
  runs them all. The merge gate of the v0 spec (§4.5, "re-run the checks on the result") is kept: a fast-forward's
  result is the checked commit.
- **Status:** proved (the run's ledger: each `-land`'s commit against the loop's, and each `pointer_moved`).

### B-381: a reviewer whose last look was clean reads the whole work again on every later attempt

- **Where:** the task loop's round (`jormungandr` `loop.go`, `review.go`); the reviewer's `change` input.
- **Problem:** every reviewer looks at every attempt that passes its checks, as a full session (11.8 reads a session;
  63% of all reads repeat a file an earlier session of the same task read). The deep dive counts 71 looks by a
  reviewer whose previous look raised nothing: 185 minutes and $6.41, 31% of the reviewer bill.
- **But the looks catch regressions.** With the stricter count (the previous look raised or reopened nothing), 53
  looks came after a clean one, and 18 of them (34%) found something: 24 findings, 7 major, 15 of them reopens of a
  finding an earlier attempt had fixed, all but one fixed again. After a look that had findings, 52 looks found
  something new only 4 times. Skipping the clean reviewer would have let these through.
- **Fix (the founder asked to discuss it in detail, 2026-12-11; recommended, not decided):** do not skip. A reviewer
  whose last look was clean reviews only the change since that look, with its own earlier findings and notes and a
  smaller turn cap; a regression is inside that change. Before switching, replay the 18 recorded cases (B-335's replay
  bench) and check the change-only review still catches them. The saving is less than $0.24 a task, perhaps half.
- **Status:** proved (the run's ledger and transcripts; the 53/18 count from `finding_raised` and `finding_reopened`
  against each reviewer's sessions).

### B-382: each web check makes its own clean install of the leaf's packages

- **Where:** `midgard-react` `devcontainer/checks/*.sh` (`npm ci` in static, unit, tdd, contract, deps, security, e2e,
  a11y and accept).
- **Problem:** 716 clean installs in the run, 6 to 8 seconds each: 77 minutes, 2.8 minutes a task. Each check
  reinstalls because the agent can write `node_modules`, and a tool it left there must not run (a guardrail).
- **Fix:** one clean install per check run of an attempt, into a folder the agent cannot write, which the checks share
  read-only. The guardrail stays: nothing the agent wrote runs. Test first: a planted file in the leaf's
  `node_modules` is not run by any check, and the install happens once.
- **Status:** proved (the check logs, `added 293 packages in 6s`).

### B-383: a loop's checks run one after another

- **Where:** Odin's check ladder (`odin` `internal/engine`), the realms' check lists.
- **Problem:** an attempt's checks took 171 minutes in the run one after another; the longest check of each attempt
  adds up to 53. Integration (about 54 seconds) and a11y (about 25 seconds) are the long ones.
- **Fix, a choice:** run the checks of one rung side by side in the leaf's sandbox, and keep the rungs in order.
  Measure the gain against the machine's CPUs first. B-336's scenarios run beside the checks in the same way (the
  founder, 2026-12-11). Test first: two checks of one rung overlap in time, and a failed rung still stops the next.
- **Status:** reasoned (the run's ledger).

### B-384: an implementer that finds a failure is not its own still spends an attempt

- **Where:** the implementer's prompt and its tools (`ygg_submit`); the loop's attempt count.
- **Problem:** 10 implementer sessions ended with "I changed no code", for name-lookup failures it could not
  reproduce (T004, T006, T007 twice, T010, T011 twice, T012 and others). Each used an attempt, and the checks ran
  again on the same commit. B-322 asks the check to tell a lookup failure apart; this is the implementer's side.
- **Fix:** the implementer may answer "the failure is the sandbox's" with the evidence, as it can answer "blocked".
  Odin runs the failed checks again once without using an attempt, and stops for a person if they fail the same way.
  Test first: a no-change answer with that verdict leaves the attempt count unchanged.
- **Status:** proved (the run's ledger: `-implement` sessions that end on the same commit as before).

### B-385: the web TDD rule fails later attempts, and its message does not say how to pass

- **Where:** `midgard-react` `devcontainer/checks/web-tdd.sh` (the base is the commit the task started from); Odin's
  reset of a leaf to its checkpoint after a ruling.
- **Problem:** 8 extra attempts across T016, T017, T021 and T023, none of them a first attempt. Each time the task's
  diff held app code with no unit test, or a test that already passed at the start commit. It looks as if the task's
  tests left its diff after the reset that follows a ruling.
- **Fix:** first find why the tests left the diff; then say in the message what passes the rule on a fix-up attempt.
  The rule stays.
- **Status:** reasoned (the check logs `client-gallery-lite-t016-implement-5-tdd.log`, `-6-tdd.log` and others).

### B-386: the implementer makes the mistakes the reviewers then find

- **Where:** the implementer's prompt and the leaf's `AGENTS.md`; the reviewers' prompts.
- **Problem:** 16 extra attempts came from review findings: 208 minutes of thrown-away attempts and 145 of repeated
  reviews. Among the 31 major and blocker review findings, three themes recur by a keyword match: screens that differ
  from the prototype in text or order (5, T016 and T017), failure paths with no test (3, T012 and T014), helpers copied
  between packages (2, T002 and T004). The evidence is thin; most findings are specific to their task.
- **Fix, to measure:** give the implementer the reviewers' checklists in its prompt and the leaf's shared helpers as an
  input; compare first-attempt pass rates on a replay. Test: the replay's review findings a task fall.
- **Status:** reasoned (a keyword match over the run's 31 major and blocker review findings).

### B-387: the three reviewers of one attempt each send the same prompt with no cache hit (optional)

- **Where:** the reviewer's prompt order (`gleipnir` `opencode` adapter; the reviewer prompts).
- **Problem:** each reviewer session's first step is a 27,300-token prompt (median) with no cache hit: 6.46 M tokens,
  about $2.7 in the run, most of it the same change and inputs for all three.
- **Fix:** put the shared part (the change and the inputs) first and the reviewer's own instructions last, so the
  provider's cache serves the shared part to the later sessions. It matters less once the reviewers run side by side.
  Measure before building.
- **Status:** reasoned (the transcripts' first `step_finish`).

Source of items B-388 to B-393: the research for the design and UI graphs (B-339), 2026-12-11: the factory's design
steps and the run's pictures, [impeccable](https://github.com/pbakaus/impeccable) (Apache-2.0),
[agency-agents](https://github.com/msitarzewski/agency-agents) (MIT), Anthropic's frontend-design skill, and papers on
critique loops and heuristic reviews. The report is kept outside the repos. Its finding: the screens are clean but
generic because the design stages cannot do better, not because of the model (the run's designer was Opus). The
founder's 11 complaints trace to five causes: no judge of the design before the founder (UI-Q10 is not built), too few
components, no knowledge of the product's category or each screen's audience, prompts that reward a literal and
minimal page, and screens designed one at a time. The founder's open questions from it (languages, publish state,
theme choices, frame shape, tabs or addresses, references, the reviewer's power, rules from rejections, the icon set,
the budget) were answered on 2026-12-11:

- **Languages:** the factory is language-agnostic and written in English; each product takes its languages from its
  company's settings (B-394).
- **Publish state:** yes, in the brief's next version (B-343).
- **Theme:** a two-way switch with a sun and a moon, in the header. It follows the device by default and shows the
  mode in use as if the person had chosen it.
- **Frames:** 3:2 in both grids, the photo fitted inside, never cropped.
- **Tabs:** each tab has its own address.
- **References:** the founder's gold standard for the category is one leading product, named in the company's own
  records, not here.
- **The reviewer:** it may hold a screen, at most twice; then the founder decides at the UI gate. The measured rules
  gate.
- **Rules from rejections:** two scopes (B-391).
- **Budget:** about $1-3 more a product is accepted, on a vision model that is not the designer's.
- **The icon set:** open, explained to the founder.

Items that change the design prompts touch the legacy pack's mirror: tell the library session first.

### B-388: the design system has no tabs, switch, icons, photo frame, password reveal or inline edit

- **Where:** the company design system's reference generator, `midgard-react` `templates/web` (8 base components;
  `src/components/ui/icon.tsx` is an empty frame), the screen-model allow list, Gungnir's prototype check, the
  implementer's `AGENTS.md`.
- **Problem:** the founder's complaints ask for parts the vocabulary lacks: tabs (one long gallery page), a theme
  switch in the header, a password field with a reveal button, an icon set (a check mark for a finished upload, status
  icons), a media frame with a fixed ratio and the photo fitted inside (uneven grid), a status badge, an inline edit
  beside a value, an upload row with a thumbnail that leaves when done.
- **Fix:** add them, with Radix Tabs (already allowed under `@radix-ui/*`); the frame's ratio is a token. The largest of
  the design items, across four repos. The icons are the company's set, not one the factory picks: the icon set change
  (2026-12-11) fixed the contract. A product names an icon of the minimum list (check, lock, sun, moon, heart, trash,
  pencil, upload, download, eye, eye-off, search, menu, close, plus, chevron-left, chevron-right, chevron-down, user,
  settings, image, link, share, calendar, star, alert, info) and draws it from the company's
  `design/icons/<name>.svg` (the identity's `icons/` folder) in `currentColor`; `tokens.json`'s `icons` names the set,
  its path, version, style, folder and licence. The template's `icon.tsx` reads that folder. The change product-icons
  (`changes/2026-12-11-product-icons/`) built it: a prototype names an icon with an empty `<svg data-icon>`, Odin draws
  the company's file there, the template's `<Icon name>` draws it in the product, and the checks compare the two by
  name and refuse icon libraries.
- **Status:** icons done (the change product-icons, 2026-12-11, proven by the content smoke on the real engine); the
  rest is reasoned (the research, §5.3): tabs, the theme switch, the photo frame, the password reveal, the status
  badge, the inline edit and the upload row.

### B-389: build the design review (UI-Q10) with a wider rubric, and a review of all screens together

- **Where:** the `ui-design` graph part (`voluspa`), the design-review step of the product UI change (UI-Q10, not
  built), a `design-reviewer` role in `factory.yaml`.
- **Problem:** the only judge of a screen before the founder is the measured check of spacing; the later reviewers
  check the build against the prototype, so a weak prototype is built faithfully. Nobody looks at the screens and the
  header together, which is how the duplicated log-in and sign-up links passed.
- **Fix:** `ui-review` per screen on a model that reads images and is not the designer's, with a rubric in order:
  company rules, the category pack, Nielsen's heuristics, the craft floor; pass or hold, at most 2 holds. Then
  `ui-set-review` once per product on a contact sheet of every screen and shell: the same action in different forms
  or orders, one component for two audiences, a missing standard affordance. Both advise; deterministic rules gate
  (B-392): studies measure many false positives in model heuristic reviews. A paid dry run with the founder's yes.
  Guess: $1-3 more a product.
- **Status:** reasoned (the research, §3.4, §3.7, §5.5).

### B-390: a screen does not say who it is for, and the design knows nothing of the product's category

- **Where:** `ui-outline`'s prompt and output; a new input, the category pack.
- **Problem:** the photographer's admin grid and the client's gallery use one component and look alike; the gallery
  list is a list of links because the brief said "a link named with its name", read as the layout. Nothing tells the
  design what a client photo gallery usually looks like.
- **Fix:** each screen of the outline names its audience (owner, end client, visitor) and its mode (operate,
  experience, persuade; impeccable's idea). A category pack per kind of product, a short file of conventions (here: a
  cover-led gallery list, a full-width cover for the client, a uniform grid of fixed frames, a heart on each photo,
  sections as tabs) and 3 to 6 reference screens the founder approves, described in words. The founder's reference
  for the gallery list (2026-12-11): each gallery is a large cover photo in a three-column grid, with under it a lock
  icon when it is protected, the name, a status dot (published or draft), the photo count and the date; above the grid
  a search, filters (status, category, event date, expiry, starred) and a "new" button. Pictures of other products
  stay on the founder's machine.
- **Status:** reasoned (the research, §3.5, §5.2; the founder's reference screenshot, kept outside the repos).

### B-391: a design the founder rejects teaches the factory nothing

- **Where:** the company design system (beside `tokens.json`); the UI gate.
- **Problem:** the founder's 11 complaints are taste that the next product will not inherit. One person's taste
  predicts their verdicts better than general practice (the research's sources).
- **Fix:** a file of company design rules, each with a reason and a date, read by the design steps and the reviewers;
  seeded from the 11 complaints ("a password field has a reveal button", "an action appears once a page", "media
  never shows its file name", "status is an icon with an accessible name", "an edit sits beside what it edits", "pages
  for the end client let the work lead"). At the UI gate, a rejection's reason may be proposed as a rule, which the
  founder approves.
- **Decided 2026-12-11 (the founder), two scopes.** For the company whose product it is: yes, by default. Its rules live
  in the company's own records, and the founder's feedback on this product is already kept there. For the factory:
  ask each time whether a rule should also become a default for the next products of any company.
- **Status:** reasoned (the research, §5.2; the founder's decision on scopes).

### B-392: no measured rule catches what the founder saw

- **Where:** Odin's `uimeasure` (`odin/internal/uimeasure/rules.js`); the design input's placeholders.
- **Problem:** the measured rules see spacing only, and one placeholder picture of one shape hides an uneven grid.
- **Fix:** rules with no token cost: tiles of a grid that differ in height or image box, a repeated tile's image with
  no fixed ratio, the same action in the header and the page, a known pair (log in, sign up) in different orders or
  forms across pages, a page over about three screens with more than three sections, a visible file name, a password
  field with no reveal, a browser-default button, and axe on the prototypes. Placeholders of three shapes, and a media
  grid's sample uses at least two. Each threshold is a guess, settled from runs; a rule that refuses a design the
  founder likes is loosened.
- **Status:** reasoned (the research, §5.6).

### B-393: the design prompts reward a literal, minimal page

- **Where:** `voluspa/software/prompts/ui-outline.md`, `ui-recipes.md`, `ui-screen.md` and their mirrors in
  `jormungandr/steps/`.
- **Problem:** "do not add a screen or an action the spec has no use for", "work fast" and the word caps make the
  design treat a standard affordance (a password reveal, a theme switch) as a new feature and the brief's words as a
  layout.
- **Fix:** small changes inside the 8 KB limit: the category's standard affordances and the company rules are not new
  features; a brief's fixed words are labels and behaviour, not layout; a screen holds at most 3 jobs, more go to tabs;
  the shell's and a screen's actions do not repeat; an edit sits beside what it edits; for media the picture is the
  label; recipes list lifecycle states (queued, in progress, done, failed, leaving). Adapted excerpts of impeccable's
  references go in the workspace with their licence notice.
- **Status:** reasoned (the research, §5.4).

### B-394: a product's brief can break its company's rules, and nothing notices

- **Where:** the `design` and `spec` steps' inputs (`jormungandr/steps/design`, `spec`); the company's records that
  Asgard sets up (its `AGENTS.md` invariants, charter and settings).
- **Problem:** the company behind the client gallery has the invariant "every text a client reads exists in
  Portuguese and in English" in its own `AGENTS.md`. The product's brief put translations out of scope, the design and
  spec followed the brief, and the founder found no language switch. The factory is language-agnostic and written in
  English; the products it builds take their languages from their company's settings (the founder, 2026-12-11). Today
  no step reads them.
- **Fix:** the design and spec steps get the company's rules and settings as an input (languages first); the
  conformance review refuses a spec that breaks one, or the brief's conflict stops for the founder. Test first: a
  brief that rules out a language the company requires gives a finding.
- **Status:** proved (the founder's grade, 2026-12-11; the company's `AGENTS.md`, invariant 9).

### B-395: the web template never links the company's favicon, so a product has none

- **Where:** `midgard-react` `templates/web/index.html` (no `<link rel="icon">`) and the build; the design input,
  which carries `logo/favicon.svg` and `favicon.ico` into `.factory/design/` and the web leaf's `design/logo/`.
- **Problem:** the founder's browser showed no favicon on the built product, though the company's identity has one.
  The files reached the leaf; nothing served or linked them. The source of truth is the company's identity (its
  `logo/` folder): a product holds a copy made from it, never its own version (the founder, 2026-12-11).
- **Fix:** the template links the favicon and serves the copy from the leaf's design input; the copy is refreshed
  from the company's identity at each run and never edited in the leaf. Test first: the built `index.html` names an
  icon that the served bundle has, and it is byte for byte the design input's.
- **Status:** proved (the run's web leaf: `design/logo/favicon.svg` present, `index.html` without an icon link).

Source of items B-396 to B-398: the first company to choose its icon set at step 6f (2026-12-11), after the icon set
change ([proposal](changes/2026-12-11-icon-set/proposal.md)) merged. The company was made from an older template, so
its brand check and template files were brought up to date by hand before the choice.

### B-396: no tool brings a newer company template into a company made from an older one

- **Where:** `asgard` `scripts/new-company.sh` (it makes a company, nothing updates one); the kickstart guide's "When
  something goes wrong" ("bring the new template into her repository in one pull request").
- **Problem:** the guide asks for the update but names no tool. The operator compares the template with the company by
  hand, tells the company's own content from the template's machinery, copies `.ouroboric/checks/`, adds new files
  (`identity/icons/README.md`) with their placeholders (`{{DATE}}`, `{{COMPANY}}`) filled by hand, adds new
  `tokens.json` keys (`icons`) without reformatting the file, and sets `.ouroboric/company.yaml`'s `template` by hand.
  Each step can be missed, and a missed key or placeholder shows up only in a later check.
- **Fix:** `new-company.sh --update DIR` (or a `template-update.sh`): it copies the template's machinery
  (`.ouroboric/`), adds files the company lacks with their placeholders filled from `company.yaml`, adds missing
  `tokens.json` keys with their template value and leaves the rest of the file byte for byte, never touches a file the
  company wrote, records the new `template`, and prints what it changed and what a person must do (for example "step
  6f: choose the icon set"). Test first: a fixture company from an older template gains the new files and keys and
  keeps its own content byte for byte.
- **Status:** proved (the update of 2026-12-11, done by hand).

### B-397: `brand.sh icons-fetch` reformats the company's `tokens.json`

- **Where:** `asgard` `scripts/brand/iconfetch.py` (it writes `tokens.json` back with `json.dumps`).
- **Problem:** writing the `icons` key rewrote the whole file: a one-line `"languages": ["pt", "en", "de"]` became
  five lines. The company's pull request then carries changes nobody made, and a reviewer must tell them apart.
- **Fix:** change only the `icons` value and `components.icons`, keeping the rest of the file's text as it was (the
  same rule B-396 needs). Test first: `icons-fetch` on a fixture with compact arrays changes only those two values.
- **Status:** proved (the company's diff of 2026-12-11, restored by hand).

### B-398: making the board again overwrites the company's email signature with placeholders

- **Where:** `asgard` `scripts/brand/design.py` (the applications `email-signature.html` and `signature-logo@2x.png`,
  written when `brand.sh board` runs).
- **Problem:** `brand.sh board` writes the signature from the template's placeholders ("Your name", "Your role",
  `example.com`) and a generated logo, over the company's real signature. It happened at two remakes (2026-12-05 and
  2026-12-11), and each time the files were restored by hand from `main`. A remake that is not checked would ship the
  placeholders.
- **Fix:** the signature's text (name, role, address) comes from the company's identity (a `signature` entry in
  `tokens.json` or the applications' README), and the board writes the placeholders only when that entry is absent.
  Test first: a fixture with a signature entry keeps its name and address after `brand.sh board`.
- **Status:** proved (twice, in the company's history).

### B-400: the graph editor cannot approve or reject a gate

- **Where:** `odin` `internal/graphserve` (the server: GET routes only, and the page's policy), `page/page.js` and
  `page/watch.js` (the waiting band); `internal/cli` (`ygg approve`, `ygg reject`); `odin` `PRODUCT.md` ("The page
  only reads", under Current constraints).
- **Problem:** a run that waits at a gate shows an orange band with the commands that answer it, with the run's id
  and the gate filled in (`ygg approve <run-id> <gate>` and `ygg reject <run-id> <gate> --reason "..."`). The
  operator copies a command into a terminal. The page shows both commands at every stop, though a hard stop that a
  node raised takes no rejection, and a loop whose reviewer could not be read takes no approval: the command then
  refuses and changes nothing. The band also does not say that a `ui` gate wants `ygg review` first.
- **Proposal (the founder, 2026-12-12):** real buttons on the band, Approve and Reject; Reject asks for the reason.
- **Fix, to settle in a design:** this is a feature, not a fault, and it crosses a product constraint.
  1. **The constraint.** `PRODUCT.md` says the page only reads. Approving writes the run. Decide first, in
     `PRODUCT.md`, that the page may answer a gate; the editing of packs already plans to lift the same constraint.
  2. **The process.** `ygg approve` approves and then advances the run until its next stop, which can take hours of
     sessions. The server must not run that itself, or Ctrl-C on `ygg graph` would stop the run. The likely way is a
     child process, `ygg approve` or `ygg reject` as the terminal runs them, that outlives the server; the page goes
     on watching the run as it does now.
  3. **The route.** A POST route that checks the key in the address and the request's origin, and a policy that lets
     the page send it. A page that can only read is no risk to a person who learns the key; a page that answers a
     gate drives the factory.
  4. **What applies.** The server asks the engine (`engine.Approvable`, `engine.Rejectable`) which answers the stop
     takes, so the page shows only buttons that work, and sends a `ui` gate to `ygg review` first.
  5. **The interaction.** Reject opens a one-line reason field inside the band, with Send back and Cancel, not a
     modal: the gate's file stays in view, and `--reason` is one line (`singleLine`). What the band shows between the
     click and the run's next state needs a decision.
  6. **The commands stay**, smaller, for what the buttons do not do: a decisions file, `--note`, `--overrule`.
- **Status:** reasoned (the polish of the run view on `odin` branch `learn/impeccable-graph`, which added the band
  and its commands; the founder's request, 2026-12-12).

### B-401: remove EX-2026-001 and EX-2026-003 once golang:1.26.12-bookworm is 14 days old

- **Where:** `standards/urd/exceptions.yaml` (EX-2026-001 and EX-2026-003, rule RR-13, both expire 2026-12-22).
- **Problem:** the exception covers `helheim-go`, `odin` and `gleipnir` while the Go image is under 14 days old. From
  2026-12-23 an expired exception fails yggdrasil's `lint` (`check-standards`) until the record goes.
- **Fix:** delete both records once `golang:1.26.12-bookworm` is 14 days old. The removal pull request passes.
  Then move `ouroboric`'s pointer to yggdrasil past the removal. The pointer waits for it on purpose (tree step 2,
  ruling P17): every yggdrasil commit from `eb75173` holds EX-2026-001, and `ouroboric`'s children check would fail
  on it from 2026-12-23 (B-404). `ouroboric` pins `fcabdd2`, which predates the record.
- **Status:** open.

### B-402: `new-repo.sh` writes no `## Standards` chain, so `standards` is not a default piece of the base CI

- **Where:** `ouroboric` `scripts/new-repo.sh`; the org config's default `ci` list;
  `scripts/templates/ci/README.md` (it says the piece waits for this).
- **Problem:** a new repo has no `AGENTS.md` with its `## Standards` chain, so the `standards` hook would fail on it.
  The piece is added by hand with `add-ci.sh --add standards`.
- **Fix:** `new-repo.sh` writes an `AGENTS.md` with its `## Standards` chain; then `standards` joins the org config's
  default `ci` list.
- **Status:** closed (2026-12-31, ou-0mo.4.8): `check-layers` replaced `check-standards` and needs no
  `## Standards` chain. `new-repo.sh` writes `hierarchy.yaml` and the hook for a repo with a parent, and the piece
  `standards` is removed.

### B-403: yggdrasil's `umbrella.yaml` lists only `engine/*`, so the children check skips `libraries/` and `realms/`

- **Where:** `umbrella.yaml`; `ouroboric` `check-standards` (the children check); the tree design, sections 6.3 and 14.
- **Problem:** the children check reads the pins of the leaves that `umbrella.yaml` lists. Only `engine/*` is listed,
  so the pins of `libraries/` and `realms/` are never checked.
- **Fix:** list every leaf by its nested path (design section 6.3). That needs a realm for the libraries (design
  section 14, open).
- **Status:** closed (2026-12-31, ou-0mo.4.8): the layers check takes the repos below from
  `.gitmodules`, not from `umbrella.yaml`, so it checks `libraries/` and `realms/` and their pinned commits.
  `umbrella.yaml` itself is unchanged.

### B-404: the children check runs a child umbrella's exceptions as the child, so the parent's CI fails on them

- **Where:** `ouroboric` `check-standards` (the children check, `check_exceptions` called with `repo` = the child).
- **Problem:** a child umbrella's expired exception is an error in the parent's CI. The founder's rule is "the owner
  fails, the others warn": the parent should warn. It bites only if a release pins a yggdrasil commit that holds an
  expired exception.
- **Fix:** the children check runs a child's exceptions so that an expired one is a warning in the parent, and an
  error only in the child's own CI. Test first: a parent with a child whose exception has expired passes with a
  warning.
- **Status:** closed (2026-12-31, ou-0mo.4.8): in the layers check, an expired exception of a repo
  below is a warning for the layer above, and an error in that repo's own `lint`.

### B-405: `check-standards` says a repo has no chain, but not which chain it wants

- **Where:** `ouroboric` `scripts/check_standards.py` (`ChainError(self_repo, "AGENTS.md has no ## Standards chain")`).
- **Problem:** a repo whose `AGENTS.md` lacks the `## Standards` section gets only "AGENTS.md has no ## Standards
  chain". The check knows the chain it expects (it derives it from the tree), but the person or agent fixing the file
  has to work it out from other repos. Found in the rollout (tree step 2, Task 7), on `.github`, `asgard`, `mimir`
  and `ouroboric-packages`.
- **Fix:** the message names the expected chain, in order, as the section's numbered list would hold it. Test first:
  a repo with no section gets a message that names each level of its chain. Release it as `v0.1.1`, and move the
  piece's `rev` in each repo.
- **Status:** closed (2026-12-31, ou-0mo.4.8): the script is removed. The layers check reads no
  `## Standards` chain, and its message on the link names the layer that it wants.

### B-406: the change graph's project copy refuses a project with a committed symbolic link

- **Where:** `odin` `internal/run/project.go` (`ExportProject`, CG-T09) over `internal/snapshot` (`Export`).
- **Problem:** the input `project` copies the committed files with the export the grade uses, which refuses every
  link so that no check follows one out of a snapshot. A project with a committed link therefore cannot be planned by
  the change graph: its planner nodes fail, naming the link. **Reasoned** (CG-T09, 2026-12-12); no project has a
  committed link today.
- **Fix:** when a project needs it, a second export mode for the copy that writes each link as a link (`os.Root`,
  never followed) and counts it as one file, used only by `ExportProject`; the grade's and acceptance's export keep
  refusing links, with their test unchanged.
- **Status:** open.

### B-407: the engine leaves keep lint exclusions for code written before their realm

- **Where:** `gungnir`, `odin`, `gleipnir` and `jormungandr`, each leaf's `.golangci.yml` (CG-T07, 2026-12-13).
- **Problem:** `nidavellir-go`'s `static` check runs golangci-lint with the realm's config, which the engine leaves'
  own CI never ran: 252 findings at the baseline (mostly errcheck and gosec). Each leaf keeps the realm's config with
  narrow exclusions for what it holds today, so the factory's tasks are held to the full config only for new findings.
  **Reasoned**; the founder chose this over fixing every finding first (2026-12-13).
- **Drift:** the leaves' own CI still runs no golangci-lint. Code merged by other pull requests reaches main
  unchecked: SF-T03 (gungnir#103) added `starter/starter_test.go` with 5 gosec findings after the config was written,
  and needed gungnir#106. Odin's #189 needed the same, in odin#193. **Observed** (2026-12-13).
- **Narrowness left to do** (CG-T07 reviews):
  - odin's errcheck callee pattern applies in every file, so a new unchecked `.Write` or `.Close` passes, and G104 does
    not always catch it (for example an `f.Write` in `internal/run/state.go`). Pin `.Write(Byte)?` to the 8 files that
    have it today.
  - The errorlint rules in gungnir, gleipnir and odin match only the message, so a new `%v` in a listed file passes.
    Pin them by `source:`.
- **Fix:**
  - Each leaf's CI runs golangci-lint with its own `.golangci.yml`, so drift fails at review.
  - Remove the exclusions leaf by leaf, fixing the findings, until each leaf's config is the realm's.
- **Status:** open.

### B-408: the engine's modules are pinned by pseudo-version, not by tag

- **Where:** `gungnir`, `odin`, `gleipnir`, `jormungandr`, `havamal` (`go.mod`); `nidavellir-go`
  `devcontainer/checks/config/deps-policy.json` (the allowance).
- **Problem:** no engine module has a tag, so siblings pin each other by pseudo-version. The realm's `deps` check
  allows that under `github.com/ouroboric-dev/` only, a declared loosening of its "tagged releases only" rule
  (CG-T07, the founder 2026-12-13).
- **Fix:** tag engine releases (`v0.x`), pin tags, and remove the allowance.
- **Status:** open.

### B-409: nidavellir-go's baseline runs the rungs without the sandbox's limits

- **Where:** `nidavellir-go` `scripts/baseline.sh` (CG-T07).
- **Problem:** the baseline runs each rung in the realm's image on the engine's default network, with no egress
  filter, no `cap-drop ALL` or `no-new-privileges`, and the leaf at `/leaf` rather than at `/u/<path>` with a gitfile.
  A leaf whose tests need a host outside `pack.yaml`'s egress, or a capability, passes the baseline and fails in a
  task's sandbox. The npm registry was such a gap; it was found by reasoning, not by the baseline. **Reasoned**
  (CG-T07 review, 2026-12-13).
- **Fix:** run the rungs through the sandbox driver (gleipnir), or reproduce its network and its limits in the
  baseline.
- **Status:** open.

### B-410: change-plan's tasks are not checked against the delta's leaves

- **Where:** `jormungandr` `change-plan/prompt.md`; `odin` `internal/engine/stages.go` (`planLeaves`).
- **Problem:** the prompt says the delta's leaves "are the only layers a task may name". The plan's `ready` has no
  `leaves:`, so `planLeaves` accepts any leaf the umbrella lists. The prompt promises a check that does not exist.
  **Reasoned** (change graph final review, 2026-12-13).
- **Fix:** check it in readiness when the plan's input is a delta, or soften the prompt.
- **Status:** open.

### B-411: nidavellir-go reports a failed module download as tampering, and module downloads through its sandbox are unproven

- **Where:** `nidavellir-go` `accept-go.sh` and `go-static.sh`.
- **Problem:** a failed `go mod download` reads "the module cache does not match go.sum". The smoke's fixture leaf
  has no `require`, and the baseline runs without the sandbox (B-409), so no download through the realm's sandbox
  has been proven. **Reasoned** (final review).
- **Fix:** tell a network failure apart from a mismatch; give the smoke's fixture leaf one tagged requirement.
- **Status:** open.

### B-412: two stale facts about the project copy

- **Where:** `gungnir` `schema/graph_types.go:43`; `odin` `snapshot.Size`.
- **Problem:** the `SourceProject` comment still says `inputs/project/`, a guarded file. Spec section 8 rejected
  that location because Odin empties `inputs/` every time it builds a prompt, so a maintainer could "fix" Odin to
  match the comment. Odin's `snapshot.Size` check ignores Export's 32 MiB per-file limit, so the refusal names the
  256 MiB grade limit instead. **Reasoned** (CG-T09 review, final review).
- **Fix:** correct the comment; make the size refusal name the limit that applies.
- **Status:** open.

### B-413: RR-13's image age is declared but nothing checks it

- **Where:** `standards/realms.md` (RR-13, "Checked: auto"), `standards/hvergelmir/baseline.yaml`
  (`images: {min_age_days: 14}`); gungnir `schema/guardrails.go` (`ImageRule`).
- **Problem:** gungnir parses `min_age_days`, but no code reads it: not check-standards, not Odin, not a realm test.
  An image younger than two weeks passes every check, and an exception for RR-13 covers a deviation that no check
  would find. **Reasoned** (the Go 1.26.12 survey, 2026-12-16).
- **Fix:** a check that reads each pinned image's creation date (from the registry, by digest) and refuses one younger
  than `min_age_days` unless an unexpired RR-13 exception covers the repo; or mark RR-13 "Checked: human".
- **Status:** open.

### B-450: a contract with very many keys in one mapping costs host CPU in two readers

- **Where:** `gungnir` `schema/api_contract.go` (the duplicate-key check, at `f9f3a7c`); `gleipnir`
  `sandbox/assets/ygg-submit.mjs` (its port, gleipnir#61).
- **Problem:** both readers compare every key of a mapping with every other, so the check is quadratic. The
  process-library session measured a mapping of 100,000 keys: 15.6 s in Gungnir, which is host CPU on Odin's side for
  each kept output, and 23.5 s in `ygg-submit`. The contract's 1 MiB limit bounds it, but not to a cost that is small.
  **Proved** by probe (2026-12-12, gleipnir#61's review).
- **Fix:** a per-mapping key cap in Gungnir's contract check (a few thousand is far beyond any real contract), or a
  map-based duplicate check; then the same in the port, with a fixture in Gungnir's corpus.

### B-451: an agent's output limit is reached before the contract's own size limit

- **Where:** `odin` (the kept output's limit `maxOutput`, 1 MiB, the JSON wrapper included); `gungnir`
  `MaxAPIContractBytes` (1 MiB of contract text).
- **Problem:** the step submits the contract as `{"openapi": "<text>"}`. JSON escaping and the wrapper make the output
  larger than the text, so a contract near 1 MiB is refused as output, with Odin's message, before `Check` runs and
  says what is wrong. **Reasoned** (CS-T04's builder, 2026-12-12); no contract that large is expected soon.
- **Fix:** pick one limit and make the other follow it: lower `MaxAPIContractBytes` so the escaped output always fits,
  or let the contract's output use a larger cap. Test with a contract at the limit.

### B-452: the session tool refuses a long quoted description that Gungnir accepts, and names column 0

- **Where:** `gleipnir` `sandbox/assets/ygg-submit.mjs` (the go-yaml scanner emulation, its rescan cap of 100
  indents or 4 MiB, gleipnir#61).
- **Problem:** a double-quoted scalar, such as a `description`, continued on lines indented less than its key is
  accepted by Gungnir's reader. Past the rescan cap, `ygg-submit` refuses it instead, so the two readers disagree, and
  its reason says "column 0", which points at no line the agent wrote. A step that drafts a long description can
  be refused by `check` while Odin would accept the same output. **Reasoned** (CS-T08's review, 2026-12-12); no
  contract in a run has hit it yet.
- **Fix:** indent every such continuation line in one scan, so there is no cap to pass; or, at the least, name the
  line in the reason. Test with a fixture in Gungnir's corpus (`schema/testdata/contracts/`) past the old cap, so
  both readers run it.

### B-453: the content smoke's `software` run has a spare API attempt that nothing counts

- **Where:** `odin` `testdata/smoke-content/script.yaml` (the API task's second attempt, odin#175).
- **Problem:** CS-T07 gave the kit's API implementer a second attempt, for the bound graph, where a check refuses the
  first. In `software` and `voluspa/software` the first attempt passes, so the second goes unused; but if the first
  ever fails there, the run no longer ends, the second attempt passes, and the smoke still says PASS. Nothing asserts
  one API attempt in those graphs. **Reasoned** (CS-T07's review, 2026-12-12).
- **Fix:** the smoke, or a kit test, asserts that a graph with no contract node runs the API task once.

### B-454: odin's CI never compares the kit with the realms' templates

- **Where:** `odin` `internal/cli/smoke_content_test.go` (the comparison of the kit's edits with the realm templates).
- **Problem:** the comparison skips when the realms are not beside odin, which is always so in odin's own CI. So the
  guard against drift from `helheim-go`'s and `midgard-react`'s templates runs only on a machine with the umbrella.
  **Reasoned** (CS-T07's review, 2026-12-12).
- **Fix:** run it in CI with the realms checked out at the umbrella's pins, or a yggdrasil CI job that runs the test
  with every leaf linked.

### B-455: a realm's `product.start` and template paths can lead out of the realm through a link

- **Where:** `gungnir` `schema/pack.go` (`LoadPack`, the checks of `product.start` and the leaf template).
- **Problem:** they check a path with `Lstat` on its last part only, so a folder on the way that is a link to
  somewhere outside the realm passes. gungnir#94 closed the same gap for `scenarios.steps` with `regularUnlinked`
  (`EvalSymlinks` on the realm and the file, and the resolved path must equal the written one). **Reasoned** (the
  review of CS-T11's follow-up, 2026-12-12); no realm has such a link.
- **Fix:** check those paths with `regularUnlinked` too, with a test of a linked parent folder for each.

### B-456: Jormungandr's copy of the web realm's step patterns has no drift guard

- **Where:** `jormungandr` `testdata/scenarios/steps.txt`, a byte copy of `midgard-react`
  `devcontainer/checks/scenarios/steps.txt` (CS-T12, jormungandr#31), which the `scenarios` prompt's tests read.
- **Problem:** a change to the realm's patterns (a guarded path, YG-HV-01) does not fail any test in Jormungandr, so
  the prompt's list of steps and its example can drift from the realm. At run time the step reads the realm's real
  file and Odin checks against it, so a drift costs a refused answer, not a wrong run. **Reasoned** (CS-T12's review,
  2026-12-12).
- **Fix:** a yggdrasil CI job, or a cross-repo check at the umbrella's pins, that compares the two files; or a line in
  the guardrail-change checklist of `midgard-react`.

### B-457: an inline `max_tokens: 0` lets a graph param set the field too

- **Where:** `gungnir` `process/params.go` (`setFields`), which decides whether a node wrote a field by its value.
- **Problem:** rule P7 says a field is written or set, never both. A node that writes `max_tokens: 0` counts as not
  writing it, so a graph param that sets the same field is accepted and wins. gungnir#95 closed the same gap for
  `scenarios_timeout` by refusing a written 0. **Reasoned** (the review of gungnir#95, 2026-12-12); no graph writes
  `max_tokens: 0`.
- **Fix:** decide "written" by the keys the node wrote, as `checkParams` does for loop parts, or refuse a written 0
  for `max_tokens`, with a test of an inline 0 plus a param.

### B-458: the plan check's "use one of" can list nothing

- **Where:** `gungnir` `schema/ready.go:194`, the problem for a task's `operations` entry the binding contract lacks,
  which lists `listIDs(buildable)` (`:214`), the contract's operations without the health route.
- **Problem:** when the contract's only other operation is the one dropped, the message ends "use one of " with
  nothing after it. Seen in CS-T17's test, where a ruling's contract drops `getVersion`, the one operation a task
  builds. **Reasoned** (the review of odin#183, 2026-12-12); the planner still gets the task and the operation.
- **Fix:** when the list is empty, say that the contract has no operation a task builds, and test it.

### B-459: a bind's target is not checked against what the input takes

- **Where:** `gungnir`'s graph resolver (`process.Resolve`), which binds a step's input to a node by name.
- **Problem:** the resolver takes any node as a bind's target. `plan-bound`'s `feature-scenarios` bound to a node
  that writes another contract (`conformance`, say) resolves, and the planner gets the wrong files. Only
  `software-scenarios`' own test (`TestThePlanReadsTheScenarios`, voluspa#36) catches it, for that one graph.
  **Reasoned** (the review of voluspa#36, 2026-12-13).
- **Fix:** a step input declares the contract it takes, and the resolver refuses a bind to a node whose output is
  another; a test of a wrong bind, and of a null bind where a writer exists if that should be refused too.

### B-460: two content-smoke checks have no test that pins them

- **Where:** `ouroboric` `scripts/ygg-smoke-content.sh`, the scenario checks CS-T19 added (ouroboric#138), and its test
  `scripts/tests/ygg-smoke-content.test.sh`.
- **Problem:** the code is right, but two mutations stay green: dropping the `$2 == "scenarios: exit 0"` filter (an
  id that appears only in a failing rung's "ran" note still counts as passed), and dropping the spaces in the id
  match `*" $id "*` (S1 would match beside S10). **Reasoned** (the review of ouroboric#138, 2026-12-13).
- **Fix:** two stub cases in the test: an id named only by a failing rung, and ids S1 and S10 side by side; each
  fails on its mutation.

### B-461: the foundations candidates offer no look a tool can wear

- **Where:** `asgard` `scripts/brand/foundations.json:36-39` (touch size: 36, 44, 48 px; the default pick is 48,
  `:46`), the looks there, and `scripts/brand/foundationspage.py` (each foundation offers only its preset radios).
- **Problem:** every candidate is a consumer page's: large targets, round corners, lifted cards. A tool's page needs
  24–32 px controls and a flat, hairline depth; the closest the page comes is "compact" spacing, which changes nothing
  else. There is also no way to enter a value of your own, so a brand that knows its numbers must edit `tokens.json`
  by hand. The learner picked the page's own "Playful" look first, then rebuilt the page with three custom looks
  (smaller targets, 0/2/4 px corners, hairline elevation) to get "sober and pragmatic". **Proved** (lesson 7,
  2026-12-13).
- **Fix:** a "tool" look (24/32 px targets, 2/4 px corners, flat cards with a hairline overlay shadow), or a per-mode
  range; a free-value path for each foundation, checked against the same minimums; and one place that says a look is
  a named set of answers, not a theme. Which shape Asgard wants is chapter 2's first settle.
- **Settled 2026-12-14:** grow the defaults. Asgard now offers 24 and 32 px targets, a sharp corner set, a hairline
  depth and a precise motion, and a fourth look, **Tool**; the kickstart guide and the brand tools spec say a look is
  a named set of ten answers ([change proposal](../changes/2026-12-14-tool-look/proposal.md)). **Still open:** the
  per-mode range or the free-value path. In lesson 11 the founder asked for 8 or 10 candidates per foundation ("3 is
  too low and 4 barely moves the bar"); a menu of near-identical values is not the answer, a range a product picks
  inside is — the graph editor needs 32 and 24 on one screen.

### B-462: a brand Asgard did not create cannot be adopted

- **Where:** every choice page's guard (`scripts/brand/foundationspage.py:196`, `iconspage.py:165`, `palette.py`,
  `typepage.py`, `fonts.py`, `reference.py`, `playground.py`: "not a company folder: no .ouroboric/checks/brand.py"),
  and `templates/company/core/.ouroboric/checks/brand.py:1158` (a check that needs a git repository).
  `iconspage.look` (`iconspage.py:125-145`) reads one token shape only.
- **Problem:** the pages work only on a folder Asgard itself made. Ouroboric's brand predates Asgard's icon step,
  tali-photo's predates it too, and neither can re-enter the flow to fill a gap: copying `brand.py` in by hand is the
  only door, and the icon check then refuses outside a git repository. An adopted brand also renders wrong: `look()`
  reads `type.scale.sizes` (a flat map of numbers), while the brand's own tokens hold `type.scale.<role>.size` (a
  record per role), so the icons page draws at 16/20 px defaults. **Proved** (lessons 7 and 8, 2026-12-13).
- **Fix:** an adopt path: `brand.sh adopt DIR` copies the checks (and nothing else), validates the existing
  `tokens.json` and names what is missing, then the pages open on the folder; the icon check accepts a folder without
  git, or the adopt step initialises one. `look()` and the pages take both token shapes, with a test built from
  Ouroboric's file. Acceptance: the flow opens on Ouroboric's brand and on tali-photo's, and draws them at their own
  sizes.

### B-463: Asgard writes no brand DESIGN.md, so a company's agents never see its brand

- **Where:** `asgard` `scripts/brand.sh reference DIR` / `scripts/brand/reference.py` (the reference page, step 6g) and
  `scripts/brand/design.py` (the brand's documents). No command writes `docs/7-branding/DESIGN.md`.
- **Problem:** a company ends the flow with `tokens.json`, `tokens.css`, icons, a voice and a reference page.
  impeccable's map reads only a project's own `DESIGN.md` header; a link is text, and a `## Brand` section maps the
  same as a header block (lesson 9, where Ouroboric chose shape C). So every product's agent starts without the
  brand's tokens and rules — the graph viewer's drift, repeated in every company. **Proved** (lesson 9, 2026-12-13:
  odin's map against the brand's tokens).
- **Fix:** the reference step (or `brand.sh design-md DIR`) writes `docs/7-branding/DESIGN.md` in shape C: the token
  header plus a `## Brand` section with the canonical sections the brand can fill. A product then runs `brand-copy`
  (ouroboric#143) to place the two blocks in its own `DESIGN.md`, and `check-brand` keeps them fresh.
- **Shipped 2026-12-14:** `brand.sh design-md DIR` writes the document in shape C — the token header `brand-copy`
  reads (name, description, the four groups) and the canonical sections, their five Named Rules left empty for the
  brand — and refuses unset template values, an old token shape, a README without a title, a non-company folder and
  an existing document ([change proposal](changes/2026-12-14-design-md/proposal.md); asgard and yggdrasil pull
  requests pending). The document has no `## Brand` wrapper: `brand-copy` demotes the sections under
  `## Brand: <name>` itself. Moves to Done with the pull requests' links.

### B-464: the focus check ignores accent fills, so a passing ring can vanish on a button

- **Where:** `asgard` `scripts/brand/foundationspage.py:135-141` (`warnings`: the focus colour is tested against `bg`
  and `surface` only, in both modes).
- **Problem:** contrast is measured against what sits next to the ring. A brand that sets an accent ring and fills
  its main buttons with the accent gets accent-on-accent: the ring passes the page's check and is invisible on every
  primary button. The learner found it on the waiting band's orange fill and moved Ouroboric's ring to on-accent
  (lesson 7). **Proved** (lesson 7, 2026-12-13: the rendered comparison).
- **Fix:** test the ring against every colour a component can fill with (accent, on-accent, surface, and the status
  colours when they are fills), in both modes; name the failing pair, as the page already does for `bg`/`surface`.
- **Shipped 2026-12-15:** all three copies of the loop test every fill — the foundations page's `warnings`, the
  playground's checks and the template `brand.py` `foundations()` (the template also `ok`/`warn`/`crit` when the
  palette sets them; the pages' palettes carry no status colours) — naming `focus:<mode>:<fill>`, with the page's
  keep-it box and the company check's accepted exceptions as the founder's override. Tests first in the
  company-checks and pages/playground shards; the playground-apply fixtures now keep the focus pairs explicitly.
  Moves to Done with the pull requests' links.

### B-465: no Asgard page has a light/dark switch, and the icon page always draws a light sample

- **Where:** `asgard` `scripts/brand/choicepage.py:25` and `foundationspage.py:31` (the `prefers-color-scheme` media
  query, OS only), `iconspage.py:225,289` (a light panel beside every dark one), `reference.py:44`.
- **Problem:** a founder on a dark-set machine cannot see the light side, and a founder who works in the dark is shown
  a white panel on every icon choice; the page follows the OS only, so a light-sensitive founder must change the whole
  desktop to read a page. The learner is dark-mode only and asked for this (lesson 7; the icons page needed a patch
  script to hide the light samples, lesson 8). **Proved** (lessons 7 and 8, 2026-12-13).
- **Fix:** one mode switch in the shared page chrome (light / dark / system), kept across pages and saved with the
  choice; the icons page draws the chosen mode, with the other one click away.
- **Shipped 2026-12-15:** one switch in the shared chrome (`choicepage.skeleton`): Light / Dark / System buttons
  setting `data-theme` (`"light"` / `"dark"`, absent for system), kept in the browser under `brand-theme` (applied
  before the first paint) and saved with the choice as `theme` in `<step>.json` — `serve` keeps only the three
  values. The forced-dark rule joins both CSS copies (the chrome in `choicepage.py`, the foundations sample in
  `foundationspage.py`), spelled as a product's `tokens.css` spells it. The icons pages draw the chosen mode only,
  both panels remaining in the page but hidden by CSS; the playground's own Light/dark button is gone, its sample
  following the shared switch; the reference page's logo follows a forced mode too, and it has no switch (it saves
  nothing). Tests first in the choice, pages and playground shards. Moves to Done with the pull requests' links.

### B-466: the foundations summary lists only rule breaks, under a sample no laptop screen shows whole

- **Where:** `asgard` `scripts/brand/foundationspage.py:226` (the summary card: "Anything that breaks a rule is
  listed"; the sample above it runs to about 1100 px).
- **Problem:** at the end of the flow a founder sees only the breaks, not the choices she made, and the card sits
  under a sample taller than a 900 px window, so the summary is off-screen until she scrolls past everything.
  **Proved** (lesson 7, 2026-12-13).
- **Fix:** list every foundation's chosen step in words, then the breaks with their "keep it" boxes; bring the card
  to the top of the sample, or make it sticky.
- **Shipped 2026-12-15:** the summary card names every foundation as chosen (`<ul id="chosen">`, filled from the
  page's own data — the checked candidate's name beside the foundation's), then the breaks with their keep-it
  boxes, unchanged. Placement is the sticky half of the fix, chosen in the flow (lesson 16): the card stays where
  it is in the page and sticks while it is read, rather than moving above the sample — it is a step card, and the
  step sequence that presents it last is worth more than the scroll it saves. Tests first in the pages shard.
  Moves to Done with the pull requests' links.

### B-467: the minimum icon list is a consumer page's, so a tool cannot name its own controls

- **Where:** `asgard` `scripts/brand/icon-sets.json` (`minimum`: 27 icons, among them heart, star, share, image and
  calendar), read by `icons.py`, `iconfetch.py` and `iconspage.py`.
- **Problem:** a tool's smallest set needs minus, fit, monitor, pause and a file, and the list has none of them.
  Ouroboric added five by hand (lesson 8). **Proved** (lesson 8, 2026-12-13).
- **Fix:** decide the list per mode (a tool's minimum beside a consumer page's), or add the tool icons to the shared
  minimum; name them by role, not by the set's own name (see B-468).
- **Shipped 2026-12-15:** the second shape — the five tool icons (`minus`, `fit`, `monitor`, `pause`, `file`, by
  role) join the one shared minimum, 27 → 32. Per-mode lists were not chosen: nothing in the flow knows a
  company's mode today, and the shared list needs no new knowledge. The list's single source is the template
  check's `ICON_MINIMUM` (the catalogue is pinned from it; the fixture and brand-checks copies updated to match,
  and the pin refuses any set that cannot resolve a role in every style — each catalogue set gained the `names`
  entries the five roles need). Fetch writes all 32, the depth page draws all 32, the company icon check requires
  all 32. Gungnir's `schema.IconNames` copy (B-470) still holds 27 until that item lands; naming by role for
  added icons is B-468. Moves to Done with the pull requests' links.

### B-468: an added icon keeps the set's own name, so a set change breaks the product's names

- **Where:** `asgard` `scripts/brand/iconfetch.py:117` (`add`: writes `{name}.svg` under the name the founder typed,
  the set's own name) and `scripts/brand/icons.py` (`member`, whose `names` map covers only the minimum list's
  roles).
- **Problem:** Lucide calls the monitor `monitor`, Carbon calls it `screen`; a product that names
  `data-icon="monitor"` breaks when the company moves to Carbon, though the role is the same. The minimum list has a
  role map; added icons do not. **Proved** (lesson 8, 2026-12-13).
- **Fix:** `icons-add` takes a role and resolves it through the set's name map (or writes a role map beside the
  files), as `icons-fetch` does for the minimum list; a test of the same role in two sets.
- **Shipped 2026-12-15:** the second shape — a role map beside the files. `icons-add DIR ROLE [NAME]` files the icon
  under ROLE, reading the set's own NAME when the founder gives it, else resolving ROLE through the set's names map,
  and records ROLE → that name in `roles.json` beside the files. A re-fetch keeps an added icon by role (the new
  set's names map, else the recorded name), else drops it as before. Tests first: the same role added in two sets
  ends under the one role name, and a fetch to another set keeps it. Moves to Done with the pull requests' links.

### B-469: icons-fetch rewrites the whole tokens.json, and a second fetch replaces the icons entry whole

- **Where:** `asgard` `scripts/brand/iconfetch.py:40-43` (`write_tokens`: a `json.dump` of the loaded file) and
  `:74-112` (`fetch`: `tokens["icons"] = {...}` and `tokens["components"]["icons"] = style`).
- **Problem:** the fetch rewrites the file in its own formatting and order, so a one-line change becomes a whole-file
  diff; a second fetch replaces `icons` whole, so anything a person added inside it (Ouroboric's icon sizes) is lost,
  and had to be moved out by hand. **Proved** (lesson 8, 2026-12-13).
- **Fix:** edit the two keys in place and write back with the file's own indentation, or a key-by-key update that
  keeps unknown keys; a test that fetches twice and compares everything but the named keys.
- **Shipped 2026-12-15:** both halves, in load/dump form — the known seven `icons` keys are updated in place
  (`{**current, **known}`) so keys a person added inside `icons` survive, and `tokens.json` is written back at the
  file's own indentation (the first nested line's leading whitespace, else 2). The lesson's shape box abstained;
  this is the backlog scope. Tests first: a person's `sizes` key and a hand-written top-level key survive a second
  fetch, a four-space file stays four-space, and fetching twice compares equal but the two named keys. A first
  fetch is unchanged (the exact seven-key entry). Moves to Done with the pull requests' links.

### B-470: a prototype may name only the 27 minimum icons, so a tool's added icons cannot be used

- **Where:** `yggdrasil` `engine/gungnir/schema/ui_prototype.go:113-114` (`IconNames`, "a copy" of the minimum list)
  and `ui_prototype_icons_test.go:10` (the test pins the 27 names); `PrototypeContext.Icons` (`:165`) carries only
  what the design input holds.
- **Problem:** a product's design input can carry `monitor.svg`, but a prototype cannot write `data-icon="monitor"`:
  the check accepts only the copy's 27 names, so a tool's generated pages cannot use the icons the brand adopted.
  **Proved** (lesson 8, 2026-12-13: gungnir's list against Ouroboric's added icons).
- **Fix:** take the names from the design input's icons (the list `PrototypeContext.Icons` already holds) and keep
  the copy as the fallback for a company with no set; the test then pins the fallback and accepts an added icon's
  file.
- **Shipped 2026-12-15:** the copy resynced to the thirty-two (the learner's pick over leaving it at twenty-seven)
  and demoted to fallback: the schema check takes its names from the design input's held icons, and Odin lists
  held folder icons (list order, then added by name) and draws any held file. Tests first in both packages: the
  pin holds at thirty-two, a held added icon is accepted and drawn, and the refusal table is unchanged. Moves to
  Done with the pull requests' links.

### B-471: the software graph has no all-local variant for one local model on one slot

- **Where:** `voluspa/software/graph.yaml` and its stage prompts; the local roles in gleipnir's OpenCode adapter,
  which set no reasoning effort (the model list's server preset speaks for every local role, where hosted roles
  have had a per-role `reasoning:` since B-106).
- **Problem:** the software graph assumes roles that can run when called, in parallel where the graph says so, with
  40-turn planning stages and three reviewers per task. A whole graph on one local model (Qwen4 35B A3B on the
  founder's card) serves one session at a time from a 102,400-token context, so reviewers queue, packets sized for
  hosted models crowd the context, and every role reasons at the one effort the server preset names. Nobody has
  measured the graph that way; the interactive equivalent (a planner and spec/quality reviewers as OpenCode
  subagents, effort per agent, two review rounds at most) is being tried first on B-463 in asgard, against the
  factory-built asgard#66 as its baseline. **Reasoned** (2026-12-14).
- **Fix:** a Voluspa graph for the all-local case: reviewers sequential (spec and quality by default, simplicity
  optional), packets limited to the diff and the files it touches, steps sized to the model (planner about 25,
  implementer about 50, reviewers about 12), and a per-role reasoning effort on local roles in the adapter, in
  each model's own vocabulary (Qwen4 takes `low`, `high`, `xhigh` and refuses `medium`). Adopt only what the
  B-463 experiment proves; the journal entry that reports it names the settings that survived.

### B-472: one unreproduced FAIL in asgard's tools shard (setup/logo territory), cause unknown

- **Where:** `asgard` `scripts/tests/brand.test.sh`, the sections before the design-md block (setup, logo
  processing, adopt).
- **Problem:** during the local-Qwen4 loop's first fix round on B-463 (2026-12-14), one full
  `SHARD=tools` run showed a single FAIL in that territory; the next three full runs were green (312 ok,
  exit 0), and the failing check's name was lost because the run was piped through `tail` instead of
  captured to a file. **Single observation, not reproduced.** **Status:** reasoned (2026-12-14).
- **Fix:** when it recurs, capture the run to a file and grep `FAIL` with context before re-running;
  name the check here, then fix or quarantine it with a failing-then-passing test. Until then, treat one
  green re-run as the suite's word and spend no second run hunting.

### B-473: no bench cell yet for Inkling 2 Mini in the local loop

- **Where:** `ouroboric` `scripts/testdata/b463/results.md` (the bench kit) and the operator's model list
  entry for it.
- **Problem:** the loop's model choice rests on two local models (Qwen4-35B-A3B, Qwen3.8-27B) measured on
  one task. Inkling 2 Mini (Thinking Machines, Nov 2026: looped-transformer MoE, 26.4B total / 5.4B
  active with looping, ~17.6GB as UD-Q4_K_XL GGUF) edges Qwen3.8 on published coding benchmarks
  (DeepSWE 48.2 vs 42.2) at MoE speed, so it is the obvious next candidate — but its published weaknesses
  point at exactly what the loop stresses: constraint-heavy instruction following (MultiChallenge 50%,
  ComplexConstraints 33% vs Qwen3.8 ahead on both), repetitive reasoning loops while debugging, and
  unconfirmed destructive actions. Whether the pinned llama.cpp build even loads the looped architecture
  is unverified. **Reasoned** (2026-12-15).
- **Fix:** add the model-list entry and download; probe load + speed with `qwen-measure.py`; run the
  isolated planner and reviewer cells on the frozen B-463 inputs (packet and diffs in the bench kit).
  Only if packet discipline holds there, run the implementer cell from the frozen plan. Record all
  cells in `results.md` with the same decision rule as the other models.

### B-476: DeepSeek V4.1 Flash (free) loop cell blocked on free-tier quota

- **Where:** `ouroboric` `scripts/testdata/b463/results.md` (the bench kit) and the operator's model
  list entry for the same frozen plan-p0 inputs.
- **Problem:** the all-Muse lane completed 2026-12-15; the same headless loop on
  `opencode/deepseek-v4.1-flash-free` was attempted the same day and refused instantly with
  "Free usage limit reached" (confirmed with a trivial probe; no `OPENROUTER_API_KEY` in the
  environment to fall back on). DeepSeek V4.1 Flash is otherwise the natural third lane: fast
  Flash-class hosted model, already benched as a reviewer in October (DeepSeek V4 Flash: precise,
  some false blockers). **Blocked, not failed** (2026-12-15).
- **Fix:** retry the cell when the free quota resets or a provider is connected: same frozen
  plan-p0, headless stages (implement, spec+quality review, ≤2 fix rounds, closures, retro),
  scored by the kit's `acceptance.py` + probes and recorded in `results.md`. Until then the lane
  comparison stands on Qwen4 / Qwen3.8 / Muse Ember only.

### B-478: a Go-only product cannot run the `software` graph, because `helheim-go` has no `accept` check

- **Where:** the `software` graph and the realm `helheim-go` (`realms/`), at the pins of 2026-12-17.
- **Problem:** the graph refuses a project with no realm that has an `accept` check, and `helheim-go`
  has none. A brief for a Go-only API therefore stalls at the spec; the first loop experiment's frozen
  task (`slotbook`) needed an extra one-page web leaf from `midgard-react` only to get past it. The
  graph also offers only the `helheim-go` and `midgard-react` realms, so a Go-only CLI brief stalled
  the spec too. **Proved** (eight planning attempts, 2026-12-17).
- **Fix:** decide with the realm owners: give `helheim-go` an `accept` check (an HTTP probe of the
  leaf's own routes), or let the graph accept a project whose leaves have no `accept` and say so in the
  report. Failing test first: a Go-only fixture project reaches the plan node. Behavior the spec
  states changes, so this goes through a change proposal.

### B-480: the opencode adapter writes no compaction setting, so a recorded compaction buffer is not applied

- **Where:** `gleipnir` `opencode/opencode.go` (`localConfigJSON`, `finishConfig`) and the loop experiments' spec field `harness.compaction_buffer`.
- **Problem:** the adapter writes only `limit.context` and `limit.output` for a local model. It writes no
  compaction key, so OpenCode compacts by its own default. The experiment spec of the first two loop
  experiments records `compaction_buffer: 0.2`, which nothing applies. The point where a 100k window
  compacts is therefore OpenCode's default, which is not confirmed, and the recorded value is
  misleading. The adapter also sets `limit.output` to the same 32768 for every window from 100k to 512k,
  though that is a third of the smaller window and 6% of the larger one. **Proved** by reading the
  adapter and the generated configs (2026-12-17); OpenCode's default trigger is **not** confirmed.
- **Fix:** confirm OpenCode's real default and its config keys from its source or docs. Then either
  write the compaction setting from the operator's model entry (a reserve in tokens, next to
  `context` and `output`) and have the experiment spec take its value from the entry, or drop
  `compaction_buffer` from the spec and record the default's value in the harness layer. Failing test
  first: the generated config for a local model holds the compaction setting the entry names. Behavior
  the spec states changes, so this goes through a change proposal.

### B-482: the playground's keep box calls the reason optional, but `playground-apply` refuses a keep without one

- **Where:** `asgard` `scripts/brand/playground.py` (the keep box's placeholder `Why? (optional)`) and the
  generated company check from `templates/company/core/.ouroboric/checks/brand.py` (`ACCEPTED_FIELDS`
  requires a non-empty `reason` on every accepted exception).
- **Problem:** a founder can keep a failing check on the playground page with an empty reason — the box
  invites it — and the save succeeds. `brand.sh playground-apply` then refuses the save with
  `accepted[0]: reason is missing`, because the company check the apply runs against requires every
  accepted field to be non-empty. The two halves of the flow disagree about whether a reason is
  required, and the founder has to go back to the page and add one by hand after the refusal.
  **Proved** (the Ouroboric brand adoption re-test, 2026-12-18: the founder kept
  `focus:light:on-accent` with an empty reason as the page invited; apply refused; the reason was
  supplied afterwards and apply passed).
- **Fix:** make the page match the check, not the other way round — the check's non-empty-reason rule
  is the stricter, safer invariant. Label the keep box `Why? (required)` and refuse the keep on the
  page while the reason is empty, or at minimum word the label so the founder knows apply will demand
  it. Failing test first: a page save that carries a keep with an empty reason is refused by the page
  itself, so an empty reason never reaches `playground-apply`.

### B-484: the run list and the run view lack the ledger signals the graph editor's serpents and loop rows need

- **Where:** `gungnir` `schema/run_view.go` (`RunListEntry`, the contract `ygg.run-list/v1`; `RunViewNode`,
  `ygg.run-view/v1`), Odin `internal/runview/list.go` (`listEntry`) and `internal/runview/view.go`, and the graph
  editor's new run view, `internal/graphserve/runpage/runs.js` (`YggRuns.turned`) and `run.js` (`loopParts`).
- **Problem:** two gaps, both found building the serpents of the new run view (2026-12-18). Both **reasoned**.
  1. **The run list has no ledger signal.** Each run's serpent ring in the list turns once when its own run writes a
     new line. The list entry carries `updated`, which is the write time of `run.json`: `Run.Save` stamps it together
     with the ledger's head, so a new `updated` stands in for a new line. `Save` can run with no new ledger line, so a
     ring may turn for a save that is not an event, and a ring is not guaranteed to turn for each event. The run
     view has `last_event` (the time of the ledger's last line), but only for the one run opened, and reading it for
     every run on each poll is too heavy. The founder: "a turn should mean an event happened". The panel's refresh
     rides on the same `updated`, so it can lag the last ledger line by one poll.
  2. **A loop's implementer and checks have no node.** The run view gives a loop's own node (`loop.phase`,
     `loop.attempt`) and a node for each reviewer, but none for the implementer session or for the checks. The stages
     table shows both as rows under the loop, so their state is worked out from `loop.phase` (`implement`: the
     implementer's session has not finished; `ladder`: it has, and the checks and reviewers judge) and from whether a
     reviewer has begun. Their time is a dash, since the run has none. The state is an inference: for example, a
     loop that fails in the ladder before any reviewer begins reads as the checks having failed, which is a guess.
     The reviewers do have nodes, with `state`, `time` and `last`, which is why they turn independently.
  Shipped as it is for now.
- **Fix:** (1) add `last_event` (the time of the ledger's last line, and its `seq` if cheap) to `RunListEntry`, as an
  optional field, and have `listEntry` fill it from the ledger's tail without reading the whole file. (2) Give the
  loop's implementer and checks a node each in the run view (`<loop>-implementer`, `<loop>-checks`, named as the
  reviewers are `<loop>-<reviewer>`), with `state`, `time`, `runs` and `last`, from the ledger's events for them.
  A change to a published contract goes through a [change proposal](changes/README.md). Then `YggRuns.turned` compares
  `last_event` (or `seq`) in place of `updated`, `updated` stays what the row's "ago" shows, the panel refreshes on
  `last_event`, and `loopParts` is deleted for the nodes' own states and times. Failing tests first: a run whose
  `run.json` is saved with no new ledger line does not turn its ring and one that appends a line does; a running
  loop's view has a node for its implementer and its checks, each with its own state and time.
  Part 2 is what B-486 builds on: a node for the implementer carries its session's usage once B-486 adds it.
- **Status:** part 2 done 2026-12-19 (odin#218): `<loop>-implementer` and `<loop>-checks` have nodes, and their state is
  read from the ledger. A check line with a typed-result error and exit 0 still reads as finished, and a loop reviewer
  named `implementer` or `checks` would take the id of its node. Part 1 (`last_event` on the run list) is open.

### B-487: the new run view's map breaks The Line Says the Kind Rule, and the design has not said which owns the line

- **Where:** Odin `DESIGN.md` (Shapes, The Line Says the Kind Rule; The map) and the new run view's `runpage/mapview.js`
  and `page.css`.
- **Problem:** the rule says a line's style tells the kind of the arrow or box. On the new map every frame is dashed
  `6 4`, a stage is a dotted column, and the loop's return arrow ends with no serpent head, so the line tells a state or
  nothing. `DESIGN.md` documents it as built and leaves the question open. **Reasoned** from the document's reading of
  the code; not run.
- **Fix:** decide whether kind or state owns the line in a run, and write it in `DESIGN.md`. Then either bring the map
  to the rule (kinds by line, state by colour, the serpent head on the return) or change the rule and say why. A check
  that reads the rendered map's line styles belongs with whichever is chosen.

### B-488: the new run view carries values that are off the brand's steps, and its page name differs from its title

- **Where:** Odin `internal/graphserve/runpage/page.css` (lines 39, 85, 120, 139, 257, 278 to 280, and the Motion
  switch at 91), `page.html` (the menu's "Packs" item), `DESIGN.md` (front matter `name: Graph editor`).
- **Problem:** the build ships these, and `DESIGN.md` does not canonize them. **Reasoned**, from `page.css` read
  2026-12-19.
  1. Literal sizes of 11, 12 and 13 px, and a state word of about 21 px, which is the larger step the brief asks the
     brand for (the brief's open decision) and the brand has not given.
  2. Table paddings of 4 px, off the spacing scale.
  3. The Motion switch is a pill track with a round knob, off the brand's shapes.
  4. The page's own `page.css` has no `--on` or `--as` context custom properties, and does not set
     `font-synthesis: none`.
  5. The menu has a "Packs" item that is `aria-disabled`: a placeholder for a view that does not exist.
  6. The document and front matter call the page "Graph editor", and the shipped page's title is "Ouroboric".
- **Fix:** for 1, ask the Ouroboric brand for the step, then replace the literals with its tokens; for 2 to 4, put
  each value on the brand's scale or record why not in `DESIGN.md`; for 5, hide the item until the pack view exists or
  say it is a placeholder; for 6, name the page in one way and make the other agree. Failing test first for 4: the
  page's stylesheet sets `font-synthesis: none`.

### B-491: `ygg doctor` matches containers to a run by its id alone, so one project's clean can stop another's live run

- **Where:** Odin `internal/cli/doctor.go` (the sweep), Gleipnir `sandbox/leftover.go` (`Leftover` carries no project).
- **Problem:** experiment cells copy a frozen task and keep its run id. `ygg runs rm X` in one cell, or `ygg doctor` in it, can
  stop the containers of the same-id run that is live in another project. **Reasoned** from the code in the whole-feature
  review of run cleaning (2026-12-20).
- **Fix:** label each sandbox container with its project (`ygg.project=<absolute project folder>`) and match the doctor's
  sweep on both the id and the project; leave an unlabelled container alone when its id is not provably this project's.
  Then lift the interim guard of `internal/runclean` (a twin run id refuses levels `run` and `clone`). Failing test first:
  two projects with one run id, one live, and the other's doctor leaves it running.
- **Status:** reasoned.

### B-492: the smoke and experiment scripts write to the operator's own run index

- **Where:** `ouroboric` `scripts/ygg-smoke-*.sh`, `ygg-probe-services.sh`, `experiment-freeze-proof.sh`,
  `experiment-frozen-task.sh`.
- **Problem:** they isolate `XDG_STATE_HOME` and not `XDG_CONFIG_HOME`, so every scripted run appends to the operator's
  `index.jsonl` under `unassigned`, and its temporary folder later shows as a run whose folder is gone. **Reasoned**
  (the whole-stack review of the run dashboard, 2026-12-20).
- **Fix:** export `XDG_CONFIG_HOME="$work/config"` beside `XDG_STATE_HOME` in each. Failing test first: a smoke script run
  against a fake `ygg` leaves the real config folder untouched.
- **Status:** reasoned.

### B-493: CI has no node, so the run page's behavioural tests never run there

- **Where:** Odin `.github/workflows/ci.yml` and its job image (the organisation's mirror of `golang:1.26.12-bookworm`);
  `internal/graphserve` tests that call `nodeOrSkip` (14, among them `runs.test.js` and the delete flow `clean.test.js`).
- **Problem:** every `nodeOrSkip` test skips in CI, so only the Go-side checks of the page run there. **Proved** (the image
  has no node; the implementer of the delete listed 14 skipped tests, 2026-12-20).
- **Fix:** put node in the job image or add a pinned setup step, and make the tests fail instead of skip when `CI` is set.
  Failing test first: a CI run reports the node tests as run, not skipped.
- **Status:** proved.

### B-497: a factory run cannot change a realm

- **Where:** `ouroboric` `scripts/backlog-brief.py` (the rules a brief gives a run: one leaf, no edit to a realm) and
  the change graph's proposal step.
- **Problem:** a realm holds the check scripts, the prompts and the pack that every leaf of it is built and judged by,
  and it is not a leaf, so a run that must change one is refused at the proposal. **Proved** (B-495, the scoped `unit`
  script of `nidavellir-go`, stopped at `external-input` with nothing written, 2026-12-20). The realm changes of that
  day were pull requests written by hand. The factory can therefore change the engine and the libraries and not what
  judges them.
- **Fix:** a change proposal first, not code. It decides between making a realm's folder a leaf a run may change, with
  its own checks and a guarded list that keeps the check scripts and the pack for a person, and a graph for realm
  changes. Whichever it picks must keep a run from weakening the checks that judge its own work.
- **Status:** proved.

### B-498: the dashboard's Approve answers "done" and the run fails a step later when the engine is out of reach

- **Where:** `odin` `internal/graphserve/dashboard.go` and `write.go` (Approve and Reject), and the pointer move's
  error text in `internal/pointer/pointer.go`.
- **Problem:** the dashboard runs `ygg approve` in the run's project with the environment the dashboard process was
  started in. Started without the container engine's environment, it approved a guardrail stop and the run then failed
  at the next node, the pointer move, within a second: "pointer move refused (acceptance): the sandbox didn't start:
  devcontainer up ... exit status 1:", with nothing after the colon. The person saw an approval that had worked, a run
  that had failed, and no reason. **Proved** (2026-12-20, two runs approved from the dashboard for the first time).
- **Fix:** before an approve or a reject that will start a sandbox, the dashboard checks that the engine the run's
  configuration names answers, and refuses the button with a message naming the cause when it does not, so nothing is
  approved that cannot run. The error of a sandbox that did not start carries the tool's own last lines, not an empty
  tail.
- **Status:** proved.

### B-504: Gleipnir kills a podman client with SIGKILL when a call times out, and the container lock it held stays held

- **Where:** `gleipnir/sandbox/driver.go` (`run`, which sets `cmd.Cancel` to a SIGKILL of the whole process group, and
  the podman call near line 286, which cancels with the default SIGKILL; `Down` and its `DownTimeout`).
- **Problem:** podman keeps each container's lock as a semaphore in shared memory that no one releases when its
  holder dies. A podman client killed with SIGKILL while it holds one leaves it held, and every later call that needs
  that container waits for ever: the API service answers a ping and nothing else. **Seen** (2026-12-20, twice in an
  evening, podman 5.7.1 in the WSL machine, three runs at once): the container list and `version` timed out for over
  30 minutes with load near zero, every podman process in a futex wait, memory, swap and disk free. A stack dump of
  the API service (SIGABRT) showed 80 goroutines blocked 30 to 36 minutes in `lock_semaphore` on one lock id, all in
  `ListContainers`, none of the service's own goroutines holding it, so a client held it. A third jam came within two
  minutes of a restart, with a `podman rm -f -t 2 --depend` of `Down` stuck. B-494's run failed with `devcontainer up
  timed out after 2m0s ... signal: killed`. The cause is **reasoned**, not proved: no dump of the holder was taken,
  and the same wedge is reported upstream (podman issue 29646, open, no reproducer, no fix; the reporter's supervisor
  sent SIGKILL on a timeout). A restart of the machine clears it; nothing else did.
- **Fix:** write the failing test first: a fake podman that ignores SIGTERM for a moment and then exits, and one that
  never exits. A call whose context ends is stopped with SIGTERM, given a grace period (30 seconds, the operator's to
  change), and killed only after it; the test pins the order of signals and that a client that exits on SIGTERM is
  never sent SIGKILL. Then look at `Down`: it runs a pod removal, a list and a removal of the containers one after
  another, and several runs end together, so decide whether the engine should run one `Down` at a time (a lock file
  in the factory folder) and say so in the change's proposal. Check on a newer podman release whether the wedge
  occurs without the kills.
- **Status:** reasoned.
- **Half fixed:** 2026-12-21, [gleipnir#96](https://github.com/ouroboric-dev/gleipnir/pull/96): a timed-out call is stopped with SIGTERM, a grace period and then SIGKILL. Open: one `Down` at a time across runs, and whether the jam is gone.

### B-505: the documents a run publishes are never linted, so the umbrella's pull request can fail `lint` after the loop passed

- **Where:** `odin`.
- **Problem:** the loop's checks run on a leaf's code and its own docs. The documents of the change itself (`proposal.md`,
  `tasks.md`, `plan.json`) are written by the planner in a scratch copy and published into the umbrella by
  `ygg-run-prs.sh`, and no check reads them on the way. **Proved** (2026-12-21): the umbrella's pull request for B-496
  failed `lint` on four markdownlint errors (MD038, spaces inside code spans, from a Go struct tag written in a code
  span) in the planner's `tasks.md`; the founder expected the loop to have caught it.
- **First proposed:** write the failing test first. `ygg-run-prs.sh --after-merge` runs the umbrella's markdown lint (the pinned
  `markdownlint-cli2` of its pre-commit configuration) on the documents it is about to commit and stops, before any
  push, with the findings when there are some; then decide whether the planner's node should also lint its own
  documents and repair them in its session, so that the repair is the planner's and not a person's.
- **Since then** (2026-12-22): phase 2 of `ygg-run-prs.sh` lints and refuses, so the first half of the fix is in. It
  still failed on every run of the tracker plan (B-525, B-526, B-537: MD007, MD032, MD034, MD038 and MD052 in `tasks.md`
  and `delta.md`), and an agent repaired each by hand. Odin renders these files from the agent's JSON
  (`internal/views`, `internal/engine/publish.go`), so the repair belongs there, in code, not in a prompt.
- **Fix, what is left** (`odin`): the renderer writes Markdown that passes the lint whatever the strings hold: blank
  lines around lists, one list indentation, a bare URL or bracketed pattern made code, a code span that holds a
  backtick written with two, a sample of YAML or code fenced. It changes only the layout of the Markdown, never the
  words, and the `.json` records stay as they are. Test first, with the failing strings of those three runs.
- **Status:** done: odin #264. What it does not cover is B-552.

### B-506: a reviewer is given the output of the checks and does not know which checks run, so it reads what it need not and can contradict one

- **Where:** `voluspa` `software/graph.yaml` (the `input:` list of each reviewer, which names `check_results`) and
  `software/prompts/reviewer-*.md`; the change graphs that use them.
- **Problem:** judging checks is the checks' job, but each reviewer gets `check_results` as an input and reads it:
  in the two runs that tell it, the reviewers read only the first 392 and 393 of about 1,400 lines and said so, and
  B-496's three reviewers used 285k input tokens for 9 sessions exploring. The reviewers also do not know what the
  ladder requires, so one can ask for what a check forbids. **Proved** (2026-12-20, the retros of the B-496 run, the
  B-501 to B-503 run and the B-504 run): the `tdd` check needs the new helpers in a non-test file so the new tests fail
  on the base commit, and the simplicity reviewer asked to move them into the test files; the loop ran 8 attempts and
  two escalations on that one task.
- **Fix:** take `check_results` out of the reviewers' inputs and give each reviewer a short statement of the checks the
  loop runs and the rule of each that a finding could cross (the `tdd` one: a test of new behaviour must fail before
  its code exists, so a helper the new tests call lives outside the test files), and tell it that checks are not its
  job. The statement comes from the realm's checks, not from a hand-written list in Voluspa, so a realm that adds a
  check adds its line; decide in the change's proposal how the realm states it. Test first: a reviewer's session for a
  task holds the statement and no check output.
- **Status:** proved.

### B-507: a missing sandbox image is found at the first implement node, after the planner has run

- **Where:** `odin` (the start of a run) and `gleipnir` `sandbox` (the image check).
- **Problem:** a run whose graph needs a sandbox image that the engine does not hold starts, runs its planner and
  proposal, and stops at the first implement node ("a sandbox image is missing"), where a person must build the image
  and resume. **Proved** (2026-12-20, the retro of the B-496 run: it stopped about two minutes at its first implement
  node; a realm change had moved the image tag).
- **Fix:** at the start of a run, check every sandbox image the graph's nodes need and stop before any session starts,
  naming the images and the command that builds them; or build the missing ones then. Test first: a run on an engine
  that lacks one image stops at once with that image named, and no session has started.
- **Status:** proved.

### B-510: a late failure of the whole suite has no step to catch it, and the change graphs do not opt in

- **Where:** `jormungandr` (a wrap-up loop part and its prompt), `odin` (the escalation brief and the ledger record of a
  wrap-up) and `voluspa` `graphs/change` and `graphs/change-small` (the node, and `full: last` on the task loop).
- **Problem:** with the scoped form on every attempt (B-508), a break outside the changed tests shows up only in the full
  form. The design (§5.3) runs it once in a wrap-up after the last task of a leaf, with a fix loop of at most 2
  attempts and then a person. Nothing builds it, and the graphs run the full suite on every attempt. **Proved** by
  reading.
- **Fix:** a change proposal first (it spans three places, which the multi-leaf design orders: Jormungandr's part, then
  Odin's, then Voluspa's by hand after both merge). The proposal settles the brief of the fix loop (the failing tests,
  the commit that last changed each and its task, the whole diff of the run), the list in the pull request of the
  existing tests it changed, and what the ledger records (§5.6). Failing test first, in each leaf.
- **Also to settle:** a land with `recheck: changed` keeps only full records (odin#251), so after a scoped attempt it
  runs the leaf's checks in full. Each task then pays the scoped run and a full one, under `full: last` as much as under
  `full: task`, and the design's saving (§6, approach 2) does not happen. **Proved** by reading (`keptChecks`,
  2026-12-21). The proposal says when a land may accept a scoped record, such as when the wrap-up will run the full form
  on the same branch. Until it does, no graph should set `full:`.
- **Status:** requirement; needs B-508 and B-509.

Source of items B-511 to B-513: the comparison with Robin, LangChain's software factory (2026-12-21,
[brief](../5-research/2026-12-21-robin-comparison.md)), and the founder's answer to it the same day. B-511 and B-512 need
discovery: a brainstorm with the founder and a design doc come before any spec, and no run may take them.

### B-511: a run ends when its pull request opens, so nobody follows the pull request until it merges (discovery needed)

- **Where:** `ouroboric` `scripts/ygg-run-prs.sh` (which opens the pull request of a run that has ended), `odin` (a run
  has no state after `done`, and the GitHub remote of spec §15.1 is not built) and `voluspa` `graphs/change` and
  `graphs/change-small`.
- **Problem:** what happens to a pull request after it opens is a person's work: a failed CI job, a review comment, a
  conflict with a newer `main`. B-505 is a real case: the umbrella's pull request failed `lint` after the loop had passed.
  **Proved** by reading, and by that case.
- **Fix:** discovery first: a brainstorm, then a design doc. The founder's direction (2026-12-21) is that the factory
  follows the pull request until it merges, and that the design also weighs a second idea: **run no full suite in the
  run, and let the checks of the pull request be that step.** What the discovery must settle:
  1. **Whether CI replaces the wrap-up.** This reverses the accepted
     [scoped checks design](../1-product/design/2026-12-20-scoped-checks-design.md): §2 decides that CI is "a second check,
     not the first", §3 names a pull request whose head never had a full run as an anti-goal, and §6 rejected "leave the
     suite to CI alone" for that reason. The reason may no longer hold once the factory follows the pull request and
     repairs what CI finds: a pull request could then be open and not yet ready, for example as a draft. B-510 builds the
     wrap-up this would replace, so settle this question before B-510 is built. B-508's scoped form is needed either way.
  2. **What stands in for CI where there is none.** A project on the local remote has no pull request and no CI, so it
     still needs a full run on the operator's machine.
  3. **Who repairs a failure, and what judges the repair.** A failure that the change caused should go back into the task
     loop, so the ladder and the reviewers still decide. A run that is `done` cannot be entered again today.
  4. **How a failure is sorted** (caused by the change, flaky, unclear, outside it), how many reruns and repairs are
     allowed, and when a person is asked. Robin's `openswe/baby_sit.py` allows 3 reruns for each commit and spends no
     tokens while nothing changes.
  5. **What is untrusted.** CI logs and review comments are text from outside: data, never instructions.
  6. **What each choice costs** in minutes: the full suite in the run (7 to 8 minutes on Odin) against CI's time and the
     round trip of a repair.

  What stays fixed: a person's approval is the merge decision, agents hold no GitHub credentials, and no required check
  is weakened or skipped.
- **Status:** discovery needed (the founder's direction, 2026-12-21); no design yet.

### B-512: a person picks the graph of a run before anything has looked at the work (discovery needed)

- **Where:** `odin` (`ygg run --graph`), `gungnir` `schema/graph.go`, `voluspa` `graphs/` and `ouroboric`
  `scripts/ygg-backlog-run.sh`, which always runs `voluspa/change`.
- **Problem:** the operator names the graph, and a wrong choice costs time or care: one small item took 37 minutes on
  `change` and 15 on `change-small` ([measurements](../5-research/2026-12-20-change-graph-shapes-by-task-size.md)).
  Nothing in a run says which process the work needs. **Proved** by those runs, one sample each.
- **Fix:** discovery first: a brainstorm, then a design doc. Three shapes to weigh:
  1. **A cheap step picks an existing graph** from the brief. Robin asks whether the agent has to find out what to do or
     was told. The [triage brief](../5-research/research-task-triage-and-decomposition.md) (§5) has a typed output for such
     a step.
  2. **The proposal or the spec names the graph it needs** (the founder's option, 2026-12-21): an existing graph, chosen
     by a stage that has read the code, and approved at the gate that approves the proposal.
  3. **The proposal defines a new graph for the work** (the same option, "dynamic graphs"), built from the library's
     steps and loops.

  Questions for the discovery: which guardrails a graph written by an agent can never leave out (the gates that cannot be
  switched off, the check ladder, the merge gate, the caps), and what enforces that outside the model; how a run moves
  from the graph that planned to the graph that builds, since a resume refuses a graph that changed; whether the choice
  is right often enough to be worth it; and how runs are compared when each may have its own graph.

  A test that needs no code comes first: label finished backlog runs by hand with Robin's question and with their size,
  and see which label predicts that `change-small` was enough.
- **Status:** discovery needed (the founder's direction, 2026-12-21); no design yet.

### B-513: a running loop takes no note from the operator until it stops at a gate

- **Where:** `odin` `internal/cli` (`ygg approve --note` and `ygg reject --reason` need a run that has stopped) and
  `internal/engine/loop.go` (`Implement`, which builds the prompt of each attempt).
- **Problem:** an operator who sees a run go the wrong way can only wait for a gate or interrupt it, and an interrupt
  throws away the session in progress. **Proved** by reading.
- **Fix:** a [change proposal](changes/README.md), for spec §7.2 says when a person's words reach a session. A command
  leaves a note for a run in progress; the next attempt of its loop reads it, and so do that attempt's reviewers, under
  the heading "The operator's ruling" that a rejection's reason has today. The session in progress is not interrupted.
  The running process holds the project's lock and is the ledger's only writer, so the command cannot open the run: it
  leaves the note in a file of its own, and the run takes it in at the next attempt and logs it. The proposal decides
  what becomes of a note that no attempt reads (the loop passed first, or the run is planning). A note never opens a
  gate, waives a check or overrules a finding. Failing test first: a note left during attempt 1 is in the prompt of
  attempt 2 and of its reviewers, and in the ledger once; a run with no note is unchanged; a note for a run that has
  ended is refused.
- **Status:** requirement (the founder, 2026-12-21).

Source of items B-514 to B-516: the briefs on [task trackers](../5-research/2026-12-21-task-trackers.md) and on
[proposals and triage](../5-research/2026-12-21-proposal-standards-and-triage.md), and the founder's answers to their
questions (2026-12-21). All three need discovery: a brainstorm with the founder and a design doc come before any spec,
and no run may take them.

### B-514: the factory has no way to work with an operator's task tracker (discovery needed)

- **Where:** no component yet, and which one is the first question. Today `ouroboric` `scripts/backlog-brief.py` and
  `scripts/ygg-backlog-run.sh` read our own `backlog.md`, and `gungnir` `tracker.go` with `odin` `internal/tracker` draw
  a local board.
- **Problem:** operators keep their work in Jira, GitHub Issues, Linear, beads or a plain file, and the factory reads only
  the last, in our own format, by a script. Spec §10.4 makes Odin the only writer of a tracker, which cannot hold where a
  team already works in one. **Proved** by reading.
- **Fix:** discovery first. The founder's direction: the factory is flexible about the tracker; this is probably **not Odin's
  job**, for Odin is the engine, and may be a new component or product; moving an item may be a script or a tool call inside
  a graph; a label approves work; an operator starts every run for now, and a factory that picks its own work is the end
  goal. What the discovery must settle:
  1. **Where it lives:** a component of its own, scripts, graph steps, or a mix. What Odin still has to offer it, such as a
     reference to the item in the ledger and events it can read.
  2. **Who holds the tracker's credential** when a step of a graph moves an item. Today an agent touches no issue and holds
     no credential, and a command of a graph runs in the sandbox of its leaf.
  3. **How a label counts as approval:** who may set it, how that is checked, and what happens when the item changes after.
     It must be solid before any run starts without a person.
  4. **How two runs do not take one item.** The brief found no safe claim in GitHub, Jira or Linear, and proposes a git ref.
  5. **The item, the state map and the conformance cases** of the brief (§5), as the starting point.
- **Status:** design accepted 2026-12-22 ([tracker adapters](../1-product/design/2026-12-22-tracker-adapters-design.md));
  no change proposal or plan yet. Approval by label and claiming an item are left for later.

### B-515: the process for proposals is ours, and an operator cannot replace it (discovery needed)

- **Where:** `ouroboric` `docs/4-ways-of-working/spec-driven-development.md` and `standards/docs.md` (both bind "every
  product they build"), `gungnir` (the closed list of output types), `odin` `internal/engine/publish.go` (the folders) and
  `internal/views/views.go` (every document gets `status: draft`, and nothing updates it on approval).
- **Problem:** tiers, document types, statuses, folders and approvers are one fixed process. A team with RFCs, or a project
  with other rules, cannot bring its own. Ours does not hold well either: 20 of 65 open change folders still say `draft`,
  two or more of them for work that has shipped, and there is no status for a proposal that was declined or deferred.
  **Proved** by reading and by count.
- **Fix:** discovery first. The brief proposes one small process file for each project (kinds of proposal, thresholds,
  templates, approvers, where proposals live), with ready-made profiles, and our tiers as one of them. What the discovery
  must settle: what is left as a shared core when nothing is enforced on an operator (B-516); how a proposal approved in
  another place is recognised; how an approved proposal names its graph (B-512) and becomes items (B-514); and what an agent
  may do in triage. Its cheapest experiment needs no code: replay the last 20 changes against a process file written by hand.
- **Status:** discovery needed (the founder's direction, 2026-12-21); no design yet.

### B-516: an operator cannot choose to run without a hard gate or a budget cap (discovery needed)

- **Where:** `gungnir` `gate.go` (nine hard gates) and `schema/factory.go` (`CheckGates` refuses an override of a hard gate,
  and allows `design: auto` and `ui: auto` in unattended mode only; `checkCaps` refuses a config without caps for a run and
  a day); `odin` `internal/engine` (which raises the hard stops); spec §7.1, §7.2 and §7.4; the process library's
  design §7.4.
- **Problem:** the factory enforces what the founder wants it to support. The direction (2026-12-21): it is up to every
  operator whether they want gates, checks or a budget; the founder's own are the founder's choice. **Proved** by reading.
- **Fix:** discovery first, for this reverses an approved direction: spec §7.2 ("a config that tries to override a hard
  approval point MUST be rejected"), the design doc's "some approval points can never be switched off", and the charter's
  "hard budget caps on every run". What the discovery must settle:
  1. **Who may switch one off.** The operator, in their own config outside the project. Never a run, an agent or a file that a
     run can change, or an agent could remove its own gate.
  2. **What "off" means** for each: a gate that passes and is logged, a check that does not run, a cap that is not set.
  3. **The defaults.** On unless the operator says otherwise is the likely answer, so nobody runs without a cap by accident.
  4. **What is not a gate, a check or a budget,** and so is not covered by the direction: the sandbox, the handling of
     credentials, the ledger's integrity, and `policy-violation`, which reports a broken sandbox rule. Ask the founder.
  5. **What the record says.** The ledger, the pull request and the benchmark name what was off, so no result reads as checked
     when it was not.

  Until a design is approved nothing changes, and no gate, check or cap is loosened. The gates of our own tree stay.
- **Status:** discovery needed (the founder's direction, 2026-12-21); no design yet.

### B-517: the planner can write a task that only proves behaviour that already works, and `tdd` can never pass it

- **Where:** `jormungandr` (the `change-plan` prompt, and a plan check if one is added).
- **Problem:** the plan of a run may end with a task whose only deliverable is a test of behaviour that an earlier task,
  or an earlier change, already made work. The `tdd` check refuses a test that passes on the commit the task started
  from, so no implementer can finish it. In one attempt the implementer added production code to make the test fail
  first, which the task had not asked for. **Seen** (2026-12-21, the fourth task of the B-508 run: four attempts, the
  run stopped at `attempts-exhausted`).
- **Fix:** tell the planner that a test belongs in the task that changes the behaviour it tests, and that a task must
  change behaviour. Consider a plan check that refuses a task with no production change. Test first: a plan with a
  proof-only task is refused, or its test is folded into the task before it.
- **So far:** [jormungandr#49](https://github.com/ouroboric-dev/jormungandr/pull/49) adds the rule to the prompt. It reaches a run
  when Odin's pin on Jormungandr moves. No plan check refuses such a task.
- **Status:** proved.

### B-518: Odin's `internal/cli` tests take about nine minutes under the race detector, near the `unit` time limit

- **Where:** `odin` `internal/cli` (its tests).
- **Problem:** the package dominates the leaf's suite, so the `unit` check of a task takes 6 to 10 minutes and can end as
  `timed out` at the 10-minute limit, which costs an attempt. **Seen** (2026-12-21, a task of the B-499 run). Measured the
  same day on 12 cores: the package takes 74 s alone without the race detector, 290 s alone with it, and 533 s inside a
  full run of the suite with it (stopped there at 550 s). So the tests are not slow by themselves: the race detector
  makes them about four times slower, and the packages competing for the machine nearly double that again. The slowest
  single tests take 14, 13 and 12 s without the detector, and the top 60 of 262 hold most of the time.
- **Fix:** decide what the loop's attempts run under the race detector (such as the changed tests, with the whole suite
  under it once), or cut what the slow tests repeat, such as whole runs of the toy graph. Keep every assertion. Test
  first: a measured budget for the package.
- **Status:** proved.

### B-519: the dashboard's delete dialog hides Delete when the box is ticked and the plan is refused for another reason

- **Where:** `odin` `internal/graphserve/runpage` (`clean.js` `offer`, `page.js` `drawDelete`).
- **Problem:** a person picks "The whole clone" for a run with work no pull request holds, so the box to discard it
  shows. Ticking it reads the plan again, which is now refused for another reason (the project is not a disposable
  clone). The page hides Delete and changes only the text above, so the button seems to vanish, and nothing says that
  another level would work. **Seen** (2026-12-21, the operator could not delete a run; a dry run at level `run` with
  `--discard-unpushed` went through).
- **Fix:** keep Delete on view and disabled when a plan is refused after the box was ticked, say the reason where the
  person looks, and do not offer a level that cannot apply to the run, or say with it why it cannot. Test first: a
  ticked box with a plan refused for another reason leaves Delete visible, disabled, with the reason shown.
- **Status:** proved.

### B-520: most of what an operator runs is a script of the umbrella, and the commands are scattered

- **Where:** `odin` `internal/cli` (the command tree, `ygg doctor`, `ygg run`, `ygg models`), and its README.
- **Problem:** a person who has only Yggdrasil cannot check their machine, run the local model server, or clean up after
  runs without the umbrella's scripts, and the `ygg` commands that exist have grown as about 25 top-level names with no
  rule to remember them by. The accepted change
  [ygg-commands-from-scripts](changes/2026-12-21-ygg-commands-from-scripts/proposal.md) decides the command tree,
  which scripts become commands, and in what order. **Seen** (2026-12-21, setting up a new machine).
- **Fix:** build the accepted change, as one run and one pull request, in the proposal's order: `ygg doctor` with
  `--host`, `--gpu`, `--models` and `--project` (read-only, every check unless some are named), then `ygg run clean`
  and `--apply` on `ygg run rm`, then the `ygg models` lifecycle, then `ygg run report --redact`, `ygg project sync`,
  `ygg project guardrails`, and the regrouping with the old names kept as aliases for one release. The proposal is
  the design: the run restates it and decides nothing new, and a decision it cannot take from the proposal is a stop.
  The scripts the change ports are in its `reference/` folder, with their tests. Test first: each command's tests are
  written before it, and keep every behaviour that a reference test pins. Only `odin` changes: the umbrella's scripts
  and their wrappers, the `reference/` folder and the proposal's status are changed afterwards, not by the run.
- **Status:** done in odin (one run, one pull request); the umbrella's scripts become thin wrappers of the commands in a later change.

### B-536: nothing stops two backlog items from taking the same id, or says which id is next

- **Where:** the umbrella's `scripts/backlog-brief.py` and its test (not a leaf: by hand until a run can change the
  umbrella, friction F26).
- **Problem:** the item that undoes `ygg gpu` was first numbered B-525, an id the tracker-adapter items already held,
  because the backlog's highest id was not looked at (friction F35). No check refuses a duplicate id or an id that is
  not the next one, and `backlog-brief.py` only reads the file.
- **Fix:** `backlog-brief.py --check` exits 1 and names the id when two items have the same `### B-nnn` heading, and
  `--next-id` prints the first id above the highest one. Test first. The yggdrasil `lint` runs the check (a hook or a
  step beside the existing ones), so a pull request that adds a duplicate fails.
- **Status:** open.

### B-535: nothing holds the command tree of the accepted proposal, so a command can be added without anyone seeing it

- **Where:** `odin` `internal/cli` (a test and one data file). Depends on B-534, which removes `ygg gpu`.
- **Problem:** the accepted change [ygg-commands-from-scripts](changes/2026-12-21-ygg-commands-from-scripts/proposal.md)
  fixes the tree of commands, and B-524 added `ygg gpu`, which the tree does not have, without any test failing
  (friction F34). The tree only exists in a document that a run cannot read.
- **Fix:** a data file `internal/cli/testdata/command-schema.txt` that holds the tree, one command per line, and a test
  that reads the output of `ygg help` and fails, naming the command, when `ygg help` has a command that the file lacks
  or the file has one that `ygg help` lacks. The tree is this, from the proposal (and `project guardrails` from its
  "Port, later" table): `init`; `doctor` with the flags `--host`, `--gpu`, `--models`, `--project`, `--config`,
  `--root`; `project init|sync|deps bump|guardrails`; `library pin`; `run start|resume|approve|reject|retry|review|
  grade|score|record|report|rm|clean`; `view status|metrics|board`; `graph`; `dashboard serve|url|rotate-key|
  workspace add|list|remove|reindex`; `models setup|start|stop|status|load|template|clean` and the advanced `preset|
  server|sources|image|build`; `sandbox build`; and `backlog list|get|add|update|delete`, which the later accepted
  [tracker adapters design](../1-product/design/2026-12-22-tracker-adapters-design.md) adds (B-527). The old names are
  aliases and are not listed. Adding a command is
  then a change to the file, which a reviewer sees. Test first: the test fails with the file missing one line.
  Only `odin` changes.
- **Status:** done by a run (odin #262); the change folder is `changes/2026-12-22-pin-ygg-command-tree`.

### B-534: B-524 added `ygg gpu`, which the accepted proposal rules out: `ygg doctor` checks and `ygg models setup` repairs

- **Where:** `odin` `internal/cli` (`ygg gpu`, `ygg doctor --gpu`, `ygg models setup`) and its README; the change
  folder `docs/2-engineering/changes/2026-12-22-doctor-gpu-setup/` of this repo.
- **Problem:** the accepted change [ygg-commands-from-scripts](changes/2026-12-21-ygg-commands-from-scripts/proposal.md)
  says of `ygg-gpu.sh`: `ygg doctor --gpu` is the check and `ygg models setup` the repair, "No `ygg gpu` command and
  no `--fix`", and `doctor` never repairs. B-524 was written without that line and its run built a command `ygg gpu
  check|setup` (odin #259) that runs `sudo` without asking, where the proposal leans to showing the command and
  waiting for a yes. It also made `ygg doctor --gpu` run with no models list, where the proposal says a named check
  that cannot run is an error (exit 2), and gave it exit code 3. The operator did not approve any of it: the design
  gate was answered by the agent that wrote B-524 (friction F34).
- **The accepted row, word for word** (the proposal's port table): "`ygg-gpu.sh` | `ygg doctor --gpu` (the check) and
  `ygg models setup` (the repair) | The GPU exists in this factory for the model server only: the sandboxes of agent
  runs use none. So the section reads the toolkit, the CDI spec and its `hostPath` entries and runs the CUDA image, and
  the repair, one `sudo nvidia-ctk cdi generate`, is a step of `ygg models setup`, which is safe to run again. No `ygg
  gpu` command and no `--fix`." And from the same proposal: "`doctor` never repairs. It prints the command that does:
  for the GPU, `ygg models setup`", and a check that cannot run where you are (the GPU and model checks when no models
  are configured) shows as `skipped: <why>` when you ran them all, and is an error (exit 2) when you named it.
- **Fix:** undo B-524 in `odin`: remove `ygg gpu` (the command, its tests, its README text and its help line) and
  restore `ygg doctor --gpu` and `ygg models setup` as the proposal describes them (a revert of odin #259 is the
  start; keep nothing that the proposal's `ygg-gpu.sh` row does not allow). Check that `ygg doctor --gpu` names
  what is missing (toolkit, spec, stale spec) in `fix:` lines that name `ygg models setup`, and that `ygg models
  setup` shows the `sudo` command and waits for a yes (`--yes` skips it); add only what is missing from that, test
  first. Mark the change folder of B-524 as superseded by this one. Only `odin` and these documents change.
- **After:** `scripts/ygg-gpu.sh` stays a script and goes with `ygg-models.sh` (B-522): its `check` is `ygg doctor
  --gpu`, its `setup` is `ygg models setup`.
- **Status:** done by a run (odin #260); the B-524 change folder is marked superseded.

### B-524: `ygg doctor --gpu` cannot stand in for `ygg-gpu.sh`: it has no setup, needs a models list and does not say what is missing

- **Where:** `odin` `internal/cli` (`ygg doctor --gpu`) and the GPU check it runs.
- **Problem:** B-520 named `ygg doctor --gpu` as the command for `scripts/ygg-gpu.sh`, but the script does more.
  `ygg-gpu.sh check` reports `missing: toolkit` (with the install guide), `missing: spec` or `missing: stale spec`
  (exit 3), runs the pinned CUDA image and prints `gpu: <name> <memory>`, and exits 2 when the engine does not
  answer. `ygg-gpu.sh setup` runs the one `sudo nvidia-ctk cdi generate` that a missing or stale spec needs, and prints
  the command to run as root when sudo fails. `ygg doctor --gpu` has no setup, stops with "no models are configured"
  on a config with no model list (the GPU check does not need one), and has no exit code for "not ready". So
  `ygg-gpu.sh` cannot become a wrapper (B-522) and `ygg-models.sh` still calls it.
- **Fix:** `ygg doctor --gpu` runs without a models list; names what is missing (toolkit, spec, stale spec) as
  `ygg-gpu.sh check` does, with its exit codes; a `--fix` (or `ygg gpu setup`) writes the spec as `setup` does,
  with `sudo` named on the output and the command printed when it fails. Test first, from
  `scripts/tests/ygg-gpu.test.sh`, which pins the output and the exit codes with a fake `nvidia-ctk` and `sudo`; keep
  every line it pins. Only `odin` changes.
- **Status:** done by a run (odin #259), then found to contradict the proposal; undone by B-534.

### B-523: `ygg view metrics` cannot stand in for `ygg-cost.sh` and `ygg-repair-path.sh`: it takes a run, not a ledger file, and says nothing of the repair path

- **Where:** `odin` `internal/cli` (`ygg view metrics`, the metrics it prints), and the metrics package it reads.
- **Problem:** B-520 made `ygg view metrics RUN` the command for what `ygg-cost.sh` and `ygg-repair-path.sh` do, but
  both scripts take a ledger file (`ygg-smoke-real.sh` and `ygg-proof-run.sh` pass one, from a run in another work
  folder), and `ygg view metrics` takes a run id and a project. It prints a cost and the tokens, but not the loop's
  repair path (a finding raised, fixed and closed, B-109) and not the per_run cap beside the spend. So those two
  scripts cannot become wrappers (B-522) and stay the only way to ask.
- **Fix:** `ygg view metrics` takes `--ledger FILE` as well as a run, prints the repair path verdict with its exit
  code (0 a finding took the whole path, 1 none did), and the per_run cap when `--config` is given. Test first, from
  the tests of the two scripts (`scripts/tests/ygg-cost.test.sh` if present and `ygg-repair-path.test.sh`, which pin
  the output); keep every line they pin. Only `odin` changes.
- **Status:** open.

### B-522: the umbrella's scripts that `ygg` commands now replace are still the way in

- **Where:** the umbrella's `scripts/` (not a leaf: a run cannot change it, so this is done by hand until it can).
- **Problem:** the accepted change [ygg-commands-from-scripts](changes/2026-12-21-ygg-commands-from-scripts/proposal.md)
  is built (B-520). The scripts it ports are still what the docs, `AGENTS.md` and the operators call, so two ways
  exist for each job and they drift: `ygg-gpu.sh` (no wrapper: it goes with `ygg-models.sh`, see B-534), `ygg-models.sh`, `ygg-evidence.sh`, `ygg-clean.sh`, `ygg-cost.sh`,
  `ygg-repair-path.sh`, `guardrails-map.sh`, and the sync part of `sync-submodules.sh` (`make sync` stays for the
  company umbrella). `ygg-clean.sh` also still has the btrfs lock fault that B-521 fixed in `ygg`.
- **Order:** `ygg-cost.sh` and `ygg-repair-path.sh` wait for B-523, since the command cannot take their input yet;
  `guardrails-map.sh` takes several repos while `ygg project guardrails` acts on one project, so it stays as a way to
  map repos that are not in one tree. The rest can go first.
- **Fix:** each script becomes a wrapper that runs its command (`ygg doctor --gpu`, `ygg models`, `ygg run report
  --redact`, `ygg run clean`, `ygg view metrics`, `ygg project guardrails`) and says so on standard error; the tests
  of the scripts keep what they pin until the script goes; `AGENTS.md`'s table names the commands first. Retire a
  wrapper one release after it prints the new name.
- **What would let a run do it:** a run that may change the umbrella as a second leaf (today a run changes one leaf),
  or the scripts moving into a leaf. Until then it is done by hand; see the delivery notes of B-520.
- **Status:** open.

### B-521: on btrfs a run that is alive looks interrupted, because its lock is matched by a device number that /proc/locks does not use

- **Where:** `odin` `internal/lock` (`lock.go`, `HeldOrUnknown`), and what asks it: `ygg status`, the dashboard's `live`,
  and the checks that skip a live run.
- **Problem:** `HeldOrUnknown` builds `major:minor:inode` from `stat`'s device and looks for it in `/proc/locks`. On a
  btrfs subvolume the two disagree: a run's `lock` file stats as device `0:3c` and `/proc/locks` lists the same inode as
  `00:23`, so a lock that a live `ygg` holds is never found. **Seen** (2026-12-22, CachyOS, whose default is btrfs
  with subvolumes): `ygg status` says "running (no ygg process holds it: interrupted)" and the dashboard shows
  `live: false` for a run that a `ygg approve` process drove to its next step. It is not only cosmetic: every check
  that skips a live run reads the same answer, so a run that is alive can be taken for an ended one, and its sandbox
  containers are then fair game for `ygg doctor`'s cleaning and for `ygg runs rm`.
- **Fix:** `Held` is true when a process holds the flock, whatever device number the kernel shows for it. An inode
  alone is not enough: inodes repeat across filesystems, and a false "held" would only trade this fault for another.
  One way is to take the holder's pid from the `/proc/locks` line and compare the lock file with what that process has
  open (a `stat` of `/proc/PID/fd/N` reports the device `stat` of the path does); another is a non-blocking lock
  attempt. Choose in the proposal, with the reason. A line whose device does match keeps working as it does. Test
  first, with a fake `/proc/locks` (the `procLocks` variable): a device that differs from `stat`'s, with the holder
  having the file open, is held; the same line with no process holding the file is not; a line of another file with the
  same inode is not; a matching device is still held. Keep `Held` free of side effects on the lock.
- **Status:** done.

Source of items B-525 to B-532: the [tracker adapters design](../1-product/design/2026-12-22-tracker-adapters-design.md)
(accepted 2026-12-22), cut to one leaf each. Run them in order: each needs the ones it names merged and their pins
moved.

### B-525: Gungnir has no work item and no contract for a tracker adapter

- **Where:** `gungnir` (new files beside `tracker.go`, and `schema/`). `Tracker.Board()` stays as it is.
- **Problem:** the accepted [tracker adapters design](../1-product/design/2026-12-22-tracker-adapters-design.md) (§5.1,
  §5.2, §5.4) puts every tracker behind one item and one protocol, and Gungnir has neither.
- **Fix:** add, with JSON Schemas and Go types, test first:
  1. The **item**: required `ref`, `key`, `title`, `body`, `state`, `stage`; optional `url`, `parent`, `depends_on`,
     `priority`, `labels`, `type`, `approved` (who and when). `stage` is one of `triage`, `ready`, `active`, `review`,
     `done`, `dropped`. `state`, `priority`, `labels` and `type` are the tracker's own words.
  2. The item's **revision**: a hash of `title` and `body` only, computed here.
  3. The **protocol**, one request and one answer, each with a protocol version: `describe` (versions, the tracker's
     type, which optional fields, whether it can comment, move and create, whether it is public: yes, no or unknown),
     `get`, `list` (the states wanted; it fails whole when it cannot be completed), `report` (an id of its own, a
     comment, an optional state to move to and the state expected) and `create` (an id of its own, title, body,
     optional labels, type, parent, depends_on, and the state). An item on the wire has no `stage`: an adapter speaks
     only in state words.
  4. The **errors**, part of the answer: not found, credential refused, rate limited, unreachable, unsupported, moved,
     invalid.
  5. The **stage map**: the states of each stage, where the first listed is the one a move sets and a state belongs to
     one stage. Applying it to a wire item gives an item; a state the map does not name is an error, never `ready`.
- **Not in this item:** the conformance suite (B-526), config, commands, adapters.
- **Status:** done: gungnir #128.

### B-526: there is no conformance suite for a tracker adapter

- **Where:** `gungnir`.
- **Problem:** design §6 wants every adapter, ours or a third party's, tested by one suite. **Depends on** B-525.
- **Fix:** the suite of design §6, "The conformance suite", as a Go package that drives any adapter program, with a
  setup program that the adapter's author supplies to seed a tracker and provoke faults. A case the setup cannot
  provoke is skipped and named, never passed.
- **Status:** done: gungnir #130.

### B-537: Gungnir's `umbrella.yaml` and `factory.yaml` have no place for a tracker

- **Where:** `gungnir`.
- **Problem:** design §5.4. Both schemas refuse an unknown field, and neither has the tracker blocks, so B-527 cannot
  read them. Found when B-527 was run.
- **Fix:** add the two blocks of the design's sketch to the schemas and types, refusing any other field.
  `umbrella.yaml`: an optional `tracker` with `type` (required), `stages` (required, the stage map of B-525, held to
  its `Check`) and `moves` (false when left out). `factory.yaml`: an optional `trackers` list, one entry for each
  project, with `project` (required), `kind` (required, only `command`), `command` (required), and `scope`, `url` and
  `token_env` (the name of an environment variable, never its value), and no two entries for one project. Also export
  the one fixed name the adapter reads its credential from, `YGG_TRACKER_TOKEN`, from the root package, and have
  `trackertest.TokenEnv` use it, so that Odin need not import the test package.
- **Status:** open.

### B-544: the tracker protocol has `report` and no update or delete

- **Where:** `gungnir` (`tracker_protocol.go`, `schema/tracker-protocol.schema.json` and `trackertest`).
- **Problem:** the accepted [tracker adapters design](../1-product/design/2026-12-22-tracker-adapters-design.md) (§5.2)
  now has the operations `describe`, `get`, `list`, `add`, `update` and `delete`. Gungnir has `report` and `create`.
- **Fix:** rename `create` to `add`; replace `report` with `update` (the key, and any of title, body, state with an
  optional expected state, and a comment with an id of its own; at least one of them); add `delete` (the key); add the
  errors `unknown_state` (with the states there are, when known) and `transition_refused`; let `describe` say whether
  the adapter can comment, edit, change state, add and delete; and hold the conformance suite to these, with the cases
  of design §6. The protocol version stays 1: no adapter exists. Test first.
- **Status:** done: gungnir #132.

### B-527: Odin has no `ygg backlog`

- **Where:** `odin`.
- **Problem:** design §5.4 and §5.5. **Depends on** B-525, B-526, B-537 and B-544.
- **Fix:** the commands `ygg backlog list|get|add|update|delete` of design §5.5, the operator's `trackers` entries tied to a project by its
  `origin` (or folder), the `tracker` block of `umbrella.yaml` (a Gungnir change if the schema needs it: split it out
  first), the small environment with the one named credential (under one fixed variable name, so an
  adapter need not know the operator's name for it), the `target` of B-533, the refusal of a `factory.yaml` inside the project, and
  the timeout.
- **Status:** done: odin #267.

### B-528: `ygg run` cannot start from an item or report on it

- **Where:** `odin`.
- **Problem:** design §5.5. **Depends on** B-527.
- **Fix:** `ygg run --item <key>` (with `--brief` as the operator's notes), the item copy and its hash in the ledger, the
  updates of §5.5, unsent updates kept and sent again, the privacy rule of §5.7, and the key as the run's
  reference.
- **Status:** done: odin #271.

### B-529: our backlog has no adapter

- **Where:** `bifrost`, at `integrations/bifrost`.
- **Problem:** design §5.3 and §5.6. **Depends on** B-525 and B-526. It can be built before B-527.
- **Fix:** `bifrost-backlog` in `trackers/backlog/`. The file holds one `Next id: B-nnn` line near its top: `add` takes
  that number and raises the line, and `delete` leaves it, so a deleted item's number is never given again. A file
  with no such line gets one from the first `add`, one above its highest number. The `Stage:` lines and the `Next id:`
  line of this file are a change of their own, by hand. The file is `<scope>/backlog.md`; a `Stage:` line holds one of
  `triage`, `ready`, `active`, `review`, `done` and `dropped`; `describe` says the tracker type `backlog.md`; and `list`
  puts the number of items it left out in the answer (**depends on** B-564).
- **Status:** done: bifrost #3.

### B-530: there is no GitHub adapter

- **Where:** `bifrost`, at `integrations/bifrost`. **Depends on** B-529 and B-575.
- **Fix:** `bifrost-github`, design §5.6 and §5.4. **Decided** (2026-12-23): `ygg` tells the adapter which labels are
  states, in `mapped_states` (B-574, B-575), rather than the adapter taking only labels with a fixed prefix.
- **Merged** (2026-12-23): bifrost #5, tested against a fake GitHub only. The founder approved a trial
  against real GitHub.
- **Tried** (2026-12-24): the third trial against real GitHub passed all 22 checks, after bifrost #7 and #8 fixed what
  the first two showed: state labels in another letter case, GitHub's late list, and the numbers of deleted issues.
- **Not covered by the trial:** B-596, B-597 and B-598.
- **Status:** done: bifrost #5, #7 and #8.

### B-532: what an agent finds outside its task is lost

- **Where:** `gungnir`, `odin`, `voluspa`: split in three before a run.
- **Problem:** design §5.7. **Depends on** B-528.
- **Fix:** the finds output, filed as `triage` at the end of a run, with the limits of §5.7.
- **Status:** open.

### B-533: a tracker request cannot carry the operator's scope and URL

- **Where:** `gungnir` `tracker_protocol.go` and `schema/tracker-protocol.schema.json`.
- **Problem:** design §5.2 says a request carries everything the adapter needs, and §5.4 puts the board, repository or
  path (`scope`) and the URL in the operator's config. B-525's text left them out, so no request can pass them.
  **Depends on** B-525. Run it before B-526.
- **Fix:** every request (`describe`, `get`, `list`, `report`, `create`) takes an optional object `target` with the
  optional strings `scope` and `url`, and no other property, in the schema and the Go type, test first. The credential is
  never part of a request. The protocol version stays 1: no adapter exists yet.
- **Status:** done: gungnir #129.

### B-545: the brand board states an icon colour that the component CSS does not use

- **Where:** `asgard` (`scripts/brand/design.py`, `components_md`; `scripts/brand/recipes.css`, `.ds-icon`), at
  `asgard` `6304772`.
- **Problem:** the board says every product draws an icon "in the text colour". The recipe draws a standalone icon in
  `--color-accent-text`, and only an icon inside a component takes that component's colour. A company gets two generated
  files that disagree.
- **Fix:** the board states the standalone and the in-component colours as the recipe has them. Test first: a test
  fails when the sentence and the recipe disagree.
- **Status:** open. Proved: seen in a company's generated board and stylesheet.

### B-546: a company cannot adjust a component variant without a parallel stylesheet

- **Where:** `asgard` (`scripts/brand/recipes.css`, `design.py`, `playground.py` and the token contract).
- **Problem:** a component variant fixes which tokens it uses. The `framed` image is always bordered in `--color-bg`,
  so in dark mode the frame is nearly invisible on the page. A company that wants another frame colour, per mode, cannot
  record it in its tokens: it writes CSS over the generated file, while the board and `components.css` still show the
  default.
- **Fix:** an optional override in the tokens, starting with the frame colour in light and dark, that the CSS, the board
  and the playground follow, and that the contrast and freshness checks cover. Output without it is unchanged. It adds
  to the token contract, so it may need a change proposal. Test first.
- **Status:** open. Proved: a company had to hand-write the override.

### B-547: making the brand board overwrites a company's email signature with placeholders

- **Where:** `asgard` (`scripts/brand/design.py`, `applications_md`), at `asgard` `6304772`.
- **Problem:** every `brand.sh board` run rewrites `applications/email-signature.html` with "Your name", "Your role"
  and `example.com`. A filled-in signature is lost from the working tree without a warning, and the brand check still
  passes. The signature logo and two images are rewritten too. The file says "do not edit", yet only an edit can fill
  its placeholders, and it puts the brand's web font first, which many email apps do not load.
- **Fix:** making the board never destroys text a person wrote: build the signature from the company's own details, or
  leave an edited file and say so. When details are missing, say so. Test first: a filled-in signature survives a second
  run.
- **Status:** open. Proved: a real signature was replaced.

### B-560: nothing checks that a built extra component looks like the company's

- **Where:** `midgard-react` (`devcontainer/checks/lib/fidelity.mjs`).
- **Problem:** the fidelity check compares the built leaf with the design input's `reference/playground.html` only. A
  component from a further stylesheet (B-550) is built by the implementer and compared with nothing.
- **Why it matters:** a company's extra component can be built wrong and pass every check.
- **Fix, to be designed:** an optional further reference page for the extra components, compared as the playground is.
  Test first.
- **Status:** open. Reasoned (a reading of the check, 2026-12-23).

### B-566: no graph builds a web app that has no API

- **Where:** `voluspa` (a new graph, and the graph tests), `jormungandr` (the `spec` step's rules for the leaves, or a
  step of its own) and `midgard-react` (`pack.yaml`, `serve.mjs`, the web template and its checks).
- **Problem:** a product that is only a web app, such as a small mostly static site, cannot be built as one. The `spec`
  prompt says a product with a web app has two leaves, an API and a web app, so `software` adds a Go API with Postgres.
  `midgard-react` declares `needs: [s3]`, wires `API_URL` from the API leaf it consumes and checks a copy of that leaf's
  contract. `change` and `change-small` serve `nidavellir-go` only.
- **Why it matters:** the person pays to build, run and keep an API, a database and storage that the product does not
  use.
- **Fix, to be designed:** a graph that builds one web leaf alone, with the design input, the screen design and the task
  loop of `software`: no API leaf, no database, no store. Decide in the design:
  - what the web leaf's pack, server and checks do with no API leaf and no store;
  - whether the app may read a public API that the project does not own, and where its contract comes from;
  - whether the built pages hold their content without scripts (prerendering), so that search engines and link previews
    can read them.
- **Design, decided with the founder (2026-12-23):** the
  [web-only product proposal](changes/2026-12-23-web-only-product/proposal.md), which also covers a rework of such a
  product with `redesign`.
- **Status:** open. Reasoned (a reading of the `spec` prompt and the realm's pack, 2026-12-23; not probed by a run).

### B-568: factory runs read realms and libraries from a shared checkout that moves under them

- **Where:** the operator's `factory.yaml` (`realms`, `libraries`), the umbrella's `scripts/ygg-backlog-run.sh`, and
  `odin` if the run is to hold its own copy. First of B-568 to B-571.
- **Problem:** a run of a backlog item works in its own clone, but reads realms and libraries from the folders
  `factory.yaml` names, here a `products/yggdrasil` checkout that other work also uses. A sync or a pointer move there
  reaches a live run, or stops it. **Observed** (2026-12-23): the B-565 run `20261223-103100-cd284b` could not go on
  after its approval: "the realm nidavellir-go changed since the run started (it was eeaf6f87c10a and is now
  d23541eeffc6)". The checkout had moved to the realm's `main` about 90 seconds after the run started, and the run was
  dropped and started again. **Reported** by another session, not examined here: the pointer move of B-557 did the same.
- **Fix, to be designed:** a run reads realms and libraries that nothing else moves, such as those of its own clone at
  their pins.
- **Status:** open.

### B-569: the Go `deps` and `security` checks' typed results are refused though the check exits 0

- **Where:** `nidavellir-go` (`devcontainer/checks/go-deps.sh`, `go-security.sh`) or `gleipnir`
  (`sandbox/assets/ygg-check-result.mjs`).
- **Problem:** **Observed** (run `20261223-043257-0e6b21`): on every task attempt both checks exit 0 and their typed
  result says `passed: false`, so it is refused: "the check's result contradicts its exit code (exit 0, timed out false,
  passed false)". The check still passes or fails by its exit code (`gleipnir` `checks/checks.go`), so nothing lands
  unchecked; what is lost is the typed result. The converter says `passed: false` when it finds a failure in the tool's
  JSON, whatever the exit code. **Not diagnosed:** which failure it finds. The log of the step shows no vulnerability.
- **Fix:** find what the converter reads as a failure, and make the two agree. Test first.
- **Status:** open.

### B-570: the dependency alerts on yggdrasil's main have not been triaged

- **Where:** yggdrasil.
- **Problem:** **Reported** by another session, not examined: GitHub reports 43 dependency alerts on `main`, 1 critical
  and 2 high.
- **Fix:** triage them: for each, say whether the code it names ships or runs, and update, dismiss with the reason, or
  file an item.
- **Status:** open.

### B-571: CI runs neither yggdrasil's `scripts/tests` nor the umbrella's

- **Where:** yggdrasil's and the umbrella's CI workflows.
- **Problem:** **Reported** by another session, not examined here: neither repo's CI runs its `scripts/tests`. B-543
  found three umbrella tests failing on `main` for this reason, repaired them by hand (umbrella #271), and left open
  whether CI runs them.
- **Fix:** a fast-tests job in each repo that runs the tests needing no engine and no money. The workflow files are
  guarded and the bot cannot push them, so a person pushes them.
- **Status:** open.

### B-576: no step specifies a product that is only a web app

- **Where:** `jormungandr` (a new step folder `steps/web-spec`, and its tests).
- **Problem:** the `spec` step gives every web app an API leaf. Its prompt says a product with a web app has two
  leaves, so a product that is only a web app is specified with a Go API it does not use (B-566).
- **Why it matters:** the graph for a web app with no API cannot be built without this step.
- **Fix, decided with the founder (2026-12-23):** as the
  [web-only product proposal](changes/2026-12-23-web-only-product/proposal.md) says under "A new step and a new graph"
  and "The outside API". A new step `web-spec`, with the role, inputs, output and parameters of `spec`. Test first.
  - It writes a `ygg.spec/v1` spec of a product with one leaf: `repos/web`, of the realm `midgard-react`, that
    consumes nothing, and a runtime line. It takes each realm's version from `realm_rules` and names no version itself.
  - It answers `blocked`, with the reason, for a brief that needs what the proposal's non-goals name: forms that send
    data, accounts, uploads, payments or data of the product's own; an outside API that needs a key or a session;
    pages whose address has a parameter.
  - The product's pages are written as HTML at build time, so they can be read without scripts. The spec gives the
    list of addresses.
  - A brief or resource file may give the contract of a public, read-only API that another party runs. The spec then
    holds that contract as given, its paths start with `/api/`, the app reads it through its own server when a page is
    opened, the address of the service is named in a file of the leaf that `API_URL` overrides, and a page stays
    readable when the service does not answer.
  - The step is new. No existing step, prompt or manifest changes, so no fingerprint of an existing graph moves.
- **Note:** built ahead of the proposal's order by the founder's decision of 2026-12-23. The prompt describes what
  Odin and the web realm do by the proposal, which B-573 and the realm's step have not built yet. Check its text again
  when step 5's turn comes, before its pin moves.
- **Status:** open. Reasoned (a reading of the `spec` prompt, 2026-12-23; not probed by a run).

Source of items B-578 to B-587: the [operator-journey audit](../5-research/2026-12-23-operator-journey-audit.md) of
2026-12-23, section 3 and section 6, item 3. Each was **proved** by a walk as a new operator, with the `ygg` on the
path, a scratch `YGG_HOME` and a scratch work folder, unless it says **read**.

### B-578: `ygg init` leaves a `factory.yaml` that no run accepts

- **Where:** odin, `internal/cli/init.go`.
- **Problem:** after `ygg init --folder DIR --yes`, `DIR/factory.yaml` holds only `sandbox.engine`. Its comment sends
  the operator to "the example configs under engine/odin/testdata in the yggdrasil checkout". An operator who has
  only the binary has no such checkout, and no roles, caps, realms or libraries to start from.
- **Fix:** decided on 2026-12-23 with B-579: `ygg init` writes the one starting config of B-579, only when the folder
  has no `factory.yaml`. B-579's change closes this item. It gets no run of its own: check it by running `ygg init`
  in an empty folder, then a run with the config it wrote.
- **Status:** open.

### B-579: two commands write two different starting configs

- **Where:** odin, `internal/cli/init.go` and `internal/workspace` (the config writer).
- **Problem:** `ygg init` writes a `factory.yaml` with one key (B-578). `ygg dashboard workspace add NAME DIR` writes
  a fuller one from an embedded example: roles, caps, mounts, `realms.dir`, `libraries`. That example lists the
  library `voluspa` and not `jormungandr`, whose steps Voluspa's graphs use.
- **Fix:** decided on 2026-12-23: one starting config, written by both commands. It is the example that
  `ygg dashboard workspace add` embeds, plus the library `jormungandr`. `ygg init` writes it only when the folder has
  no `factory.yaml`, and never overwrites one.
- **Status:** open.

### B-580: `ygg run` does not find the config of the work folder that `ygg init` recorded

- **Where:** odin, `internal/cli` (the default of `--config`).
- **Problem:** right after `ygg init`, `ygg run --graph voluspa/software` from another folder answers
  `open <current folder>/factory.yaml: no such file or directory`. `--config` defaults to `factory.yaml` in the
  current folder. `ygg project init` does the same. The work folder that `~/.ygg/config.yaml` names is not tried.
- **Fix:** when the current folder holds no `factory.yaml`, read the one of the work folder, and say which file was
  read. The audit's decision 7 (the operator sits in the repository) is the direction; this item is the small part.
- **Status:** open.

### B-581: no command writes a project's first `umbrella.yaml`

- **Where:** odin, `internal/cli/starter.go` (`ygg project init`); gungnir, `schema/umbrella.go`.
- **Problem:** `ygg project init` in a folder with no `umbrella.yaml` answers
  `open <folder>/umbrella.yaml: no such file or directory`. No command and no document says how to write the first
  one, and the schema's comment says "Odin is its only writer". An operator starts a project only by knowing the
  file's form.
- **Fix:** a command that writes a first `umbrella.yaml` (`root: true`, `owner`, `visibility`), and a line in the
  refusal that names it. This changes what the spec says of the tree, so it goes through a change proposal.
- **Status:** open.

### B-582: `ygg` has no version command, and its usage names no first step

- **Where:** odin, `cmd/ygg/main.go` and `internal/version`.
- **Problem:** `ygg version` and `ygg --version` answer `unknown command`. `ygg` with no argument prints 37 usage
  lines with no description and no word on where to start. The build facts exist (`internal/version`) and are not
  shown.
- **Fix:** `ygg version` prints the commits of the build. The usage starts with one line that names `ygg init` and
  `ygg doctor`.
- **Status:** open.

### B-583: the how-to on processes asks for "a project that `ygg init` made"

- **Where:** yggdrasil, `docs/3-using/how-to/build-a-process-from-parts.md` (the introduction).
- **Problem:** `ygg init` sets up the machine and makes no project. The page gives the reader no way to get the
  project it needs.
- **Fix:** say what the page needs (a project: an `umbrella.yaml` with its leaves) and link the page that tells how
  to make one, once it exists (B-581).
- **Status:** open.

### B-587: a project inside a company umbrella passes `ygg doctor`, then fails at the first task

- **Where:** odin, `internal/tree` and `internal/cli` (doctor), and `README.md` (the paragraph on `--project`).
- **Problem:** **proved** on 2026-12-23 with scripted agents on a real engine. A project that is a submodule of a
  company umbrella (the company sets `root: true`) gets `OK tree` from `ygg doctor`. A run of `voluspa/change` then
  holds its proposal, spec and plan sessions, publishes them, and fails:
  `node <task>-implement: the sandbox didn't start: git dir "<company>/.git/modules/..." is not inside <project>/.git/modules`.
  With real agents the planning sessions are paid for before the refusal. The README and the runbook describe this
  shape as one that works.
- **Fix:** refuse before the first session, in the checks a run makes at its start and in `ygg doctor`, with a
  message that says to clone the project by itself. Correct the README. The runbook of the umbrella,
  "First change on Yggdrasil" under `docs/3-using/operations/`, is corrected by hand with the pointer move. The
  sandbox rule that refuses the shape (Gungnir's git-folder rule) does not change here: whether the sandbox should
  accept the shape is for the design that follows the audit's decisions 3 and 7.
- **Status:** open.

### B-588: a `render` test of `midgard-react` fails now and then where a browser is installed

- **Where:** `midgard-react` (`render_test.go`, `TestRenderLoadsThePagesFolderOnlyAndRunsNoScriptOfThePage`).
- **Problem:** **Observed** (2026-12-23, by hand): the subtest "the width, the cut and a page that moves with its mode"
  failed in 2 of 3 full `go test ./...` runs on `main` at `2c6dd83`, before B-577. **Not diagnosed.** CI installs no
  browser, so it does not show this.
- **Fix:** find what differs between a run that passes and one that fails, and fix it. Test first.
- **Status:** open.

### B-593: a redesign cannot take the contract of a new outside API from its proposal

- **Where:** `jormungandr` (the `proposal` and `redesign-spec` steps).
- **Problem:** **Reasoned** (a reading of the two prompts, 2026-12-23): `redesign-spec` may add a new read of an
  outside API to a standalone web app, and takes its contract from the project copy, the proposal or a decision. The
  proposal step says what changes and has no place for a contract. It reads the request, but `redesign-spec` does not.
- **Why it matters:** a redesign that asks for a new outside API stops at the spec unless a person gives the contract
  as a decision, or commits it to the project first.
- **Fix, proposed, not decided:** let the contract reach the spec step, such as through the proposal or as an input of
  its own. It needs a design first: the [web-only product proposal](changes/2026-12-23-web-only-product/proposal.md)
  does not cover it.
- **Status:** open (proposed, not started).

## Done

### B-594: `redesign` cannot change the data or the API of a product

- **Where:** `jormungandr` (`redesign-spec`, `redesign-plan`, `redesign-conformance`) and yggdrasil (a smoke).
- **Problem:** the data model, the routes and the client calls stay as the code has them, so a next version that
  changes what a product does has no graph.
- **Why it matters:** the only other way is to build the product again.
- **Fix:** the [proposal](changes/2026-12-23-redesign-data-and-api/proposal.md). The founder approved extending
  `redesign` and said to start (2026-12-23). The prompts are `jormungandr`'s; the proof is
  `scripts/ygg-smoke-redesign-api.sh`, with scripted agents. No real model has run them.
- **Status:** done: jormungandr #58, yggdrasil #499, voluspa #49.

### B-592: no graph runs `web-spec`, so a web-only product has no graph

- **Where:** `voluspa` (`graphs/software-web`).
- **Problem:** `jormungandr/web-spec` specifies a product that is only a web app (B-576), and no graph used it, so no
  run could build one.
- **Why it matters:** it is the sixth step of B-566.
- **Fix:** as the [web-only product proposal](changes/2026-12-23-web-only-product/proposal.md) says: the graph
  `software-web`, which is `software` with the `web-spec` step. Test first.
- **Status:** done (2026-12-23). `software-web` is in `voluspa`. A scripted run on a real engine
  (`scripts/ygg-smoke-web.sh`) built one web leaf, started it alone and read an outside API through its own server.
  No real model has run it.

### B-590: the capture smoke fails at `ui-outline`: its scripted answers predate the three UI design stages

- **Where:** yggdrasil (`scripts/ygg-smoke-captures.sh`, `scripts/testdata/smoke-captures/script.yaml`).
- **Problem:** **Observed** (2026-12-23, `main` at `2d3cbd1`, on a real engine): the run fails with "node ui-outline:
  the agent failed: scripted: the script has no attempt 1 for node \"ui-outline\"". **Reasoned** (the history of
  `voluspa`, not rerun at older pins): the graph got the `ui-outline` stage on 2026-12-06 (UI-D07), and the answers
  have none. The run stops there, so a later fault would be hidden.
- **Fix:** give the script an answer for each node the graph has, and run the smoke on a real engine. Test first.
- **Status:** done (2026-12-23). The script answers the three UI stages. Two more faults were behind the first: the
  web leaf calls an API the product did not have, so `midgard-react` 0.3.0 gave it the standalone template, and `odin`
  gives each reviewer its own folder of pictures. The scripted product has an API leaf and a runtime realm now, and
  the check reads each reviewer's folder. The smoke passed on a real engine.

### B-591: the screen smoke fails at `ui-outline`: its scripted reviewer reads no images

- **Where:** yggdrasil (`scripts/ygg-smoke-screens.sh`, `scripts/testdata/smoke-screens/`).
- **Problem:** **Observed** (2026-12-23, `main` at `2d3cbd1`, on a real engine): the first run fails with "node
  ui-outline: the role reviewer (model none) declares the input screens, and its adapter scripted reads no images".
  **Reasoned:** the graph moved past the script; no realm version is named, and it was not rerun at older pins. The
  run stops there, so a later fault would be hidden.
- **Fix:** as the message says, the scripted reviewer says that it reads images; then answer what the graph asks
  after that, and run the smoke on a real engine. Test first.
- **Status:** done (2026-12-23). The script says that its sessions read images and answers the three UI stages. The
  plans list each screen in the task that builds it, the product has an API leaf, and the checks read the `ui-outline`
  transcript. Both runs passed on a real engine.

### B-589: the product start of `niflheim-local` cannot start a web app that has no API

- **Where:** `niflheim-local` (`templates/product/start.sh`, `templates/starter/compose.yaml.tmpl`).
- **Problem:** **Reasoned** (a reading of the realm, 2026-12-23): `start.sh` stops when `repos/api` is missing and
  always starts Postgres and the S3 store, and `compose.yaml` holds every service, whether a leaf needs it or not.
- **Why it matters:** it is the fourth step of B-566: a standalone product cannot start as one.
- **Fix, decided with the founder (2026-12-23):** as the
  [web-only product proposal](changes/2026-12-23-web-only-product/proposal.md) says. A product with no API leaf starts
  its web app alone, and a service is rendered only when a leaf needs it. A product with an API starts as before. Test
  first.
- **Status:** done by hand:
  [niflheim-local#15](https://github.com/ouroboric-dev/niflheim-local/pull/15). `start.sh` was run by hand with no
  Postgres and no store; no run and no smoke on a real engine covers the standalone start yet.

### B-584: the spend journal is outside `~/.ygg/`, and no page for operators names it

- **Where:** odin, `internal/budget/journal.go` (`DefaultDir`) and `README.md` (the paragraph on `YGG_HOME`).
- **Problem:** the journal that the daily caps read is in `$XDG_STATE_HOME/ygg/spend`, else
  `~/.local/state/ygg/spend`. A scratch `YGG_HOME` still read the machine's real journal. The README says "The XDG
  variables are not read", which is true of `YGG_HOME` and not of the journal. The table of where settings live (in
  the company umbrella's host guide) does not list it, so a move to another host by that page loses the day's spend.
- **Fix:** decided on 2026-12-23: the journal stays where it is. Under `YGG_HOME`, a run with a scratch `YGG_HOME`
  would start with an empty journal and a fresh daily cap. Document it only, by hand and with no run: odin's README
  (odin#279) and the host guide of the company umbrella (ouroboric#274). Both merged on 2026-12-23.
- **Status:** done: [odin#279](https://github.com/ouroboric-dev/odin/pull/279) and [ouroboric#274](https://github.com/ouroboric-dev/ouroboric/pull/274), by hand.

### B-585: Asgard's company template links standards documents that moved

- **Where:** asgard, `templates/company/yggdrasil/.ouroboric/standards.yaml`.
- **Problem:** **Read**, not run. The file links `docs/4-ways-of-working/docs-standard.md` and `writing-styles.md` of
  `ouroboric`, at a pinned commit. On `main` both are stubs marked superseded: the rules moved to `standards/`. A
  company made from the template follows the old texts until someone moves the pin, and then follows stubs.
- **Fix:** link the files under `standards/`, at a commit that holds them (asgard#104). Whether a company links
  Ouroboric's standards at all is the audit's decision 4, and not this item.
- **Status:** done: [asgard#104](https://github.com/ouroboric-dev/asgard/pull/104), by hand.

### B-586: Asgard's kickstart guide names two tools that do not exist

- **Where:** asgard, `docs/3-using/kickstart-guide.md` (the sentences that name "the rename script" and "the
  readiness check").
- **Problem:** **Read**, not run. `asgard/scripts/` holds `brand.sh`, `company-site.sh` and `new-company.sh`. There
  is no rename script. The only readiness check is `brand.py readiness`, for the brand items. The guide's own test
  passes with both sentences in place.
- **Fix:** decided on 2026-12-23: the guide says what the person does by hand (asgard#105). The two tools are for
  the later design on standards for another company.
- **Status:** done: [asgard#105](https://github.com/ouroboric-dev/asgard/pull/105), by hand.

### B-531: there is no beads adapter

- **Where:** `bifrost`, at `integrations/bifrost`. **Depends on** B-529.
- **Fix:** `bifrost-beads`, design §5.6. **Decided** (2026-12-23): `bd` has one `closed` status, so the `dropped` stage
  needs a custom status, and the adapter's docs say so. Its tests run against a fake `bd`, and this item stays open
  until the adapter has been tried with a real one. The adapter is merged (bifrost #4).
- **Decided** (2026-12-23): a comment sent again with the same id and other text is edited in place if the real `bd` can
  do that; if not, it is added as a further comment (design §5.6). `bd` 1.4.2 cannot edit one, so it is added.
- **Tried** (2026-12-23) with `bd` 1.4.2 in a container without a network. The trial found four faults: `get` lost
  `depends_on`; an unknown state was reported wrongly and left an issue behind after `add`; a part of an id reached
  another issue; and new text under a known comment id was dropped. Another `bd` version and a `bd` server are untried.
- **Status:** done: bifrost #4, and [bifrost#6](https://github.com/ouroboric-dev/bifrost/pull/6) after the trial.

### B-577: the web realm has no shape for a web app with no API

- **Where:** `midgard-react` (`pack.yaml`, a second template, `devcontainer/`, the tests). Built by hand: the factory
  cannot build a realm.
- **Problem:** the realm has one template, which asks for a store and wires the app to an API, so a web leaf that
  consumes no leaf gets an app that needs both (B-566).
- **Why it matters:** it is the third step of B-566: `init` cannot create a standalone product before the realm ships
  the shape.
- **Fix, decided with the founder (2026-12-23):** as the
  [web-only product proposal](changes/2026-12-23-web-only-product/proposal.md) says under "The web realm has a second
  shape", "The outside API" and "What this replaces". Test first.
  1. `pack.yaml` gets `leaf.standalone`: the template, no needs, the settings `PORT` and `HOST`, and the checks that
     differ. The realm's version moves.
  2. The standalone template holds no API call. Its home page and first browser test need no server. It has its own
     `AGENTS.md`: where the content lives, how a page is added so that the build writes it, how to read the outside
     API.
  3. Its build writes an HTML file for each address of the app. What writes the pages is in the template's guarded
     build config and in the checks image; the leaf supplies only the list of addresses. `serve.mjs` answers an
     address with its file, and forwards `/api/...` only when the product names an outside API.
  4. A check knows the shape from the command the pack gives it, never from a file in the leaf. With no contract, the
     contract check passes and says so and the browser check starts no mock. A new check of the standalone shape opens
     each page with scripts off and fails a page with no heading or no text.
  5. The acceptance run serves a standalone app with the realm's own `serve.mjs`. The old path for a web app with no
     API, the preview server, and its tests go.
  A web leaf that consumes an API leaf keeps its template, checks, settings and prompts.
- **Status:** done by hand: [midgard-react#78](https://github.com/ouroboric-dev/midgard-react/pull/78)
  (`midgard-react` 0.3.0). The standalone app was built and served from the realm's images by hand, not by a run.

### B-575: `ygg` does not send the mapped state words to an adapter

- **Where:** `odin`. **Depends on** B-574.
- **Problem:** B-574 adds `mapped_states`, and no request carries it.
- **Fix:** every request `ygg` sends to an adapter, from `ygg backlog` and from a run, holds `mapped_states` from the
  `tracker.stages` of the project's `umbrella.yaml`. Test first.
- **Status:** done: [odin#278](https://github.com/ouroboric-dev/odin/pull/278).

### B-574: a tracker request does not say which state words the project maps

- **Where:** `gungnir` (`tracker_protocol.go`, `schema/tracker-protocol.schema.json` and `trackertest`).
- **Problem:** design §5.4 of the [tracker adapters design](../1-product/design/2026-12-22-tracker-adapters-design.md)
  says a GitHub issue's state is its one mapped label, but a request carries only `scope` and `url`, and `get` no state
  word at all. An adapter whose states share a space with other things, such as labels, cannot tell which are states.
- **Fix:** add the optional field `mapped_states` to every request (`describe` too): every state word of every stage of
  the project's stage map, each once. It tells the adapter which words are states and never which stage one is: `ygg`
  alone applies the map. An adapter that does not need it ignores it, and the protocol version stays 1. The conformance
  suite sends it, built from its setup's states, with a case where the tracker also holds a label that is not in the
  list, run where the setup can provoke it. An adapter ignores a request field that it does not know, and a future field
  that must not be ignored needs a new protocol version (design §5.2): say so in the protocol's comments, make the
  schema's request definitions accept a field they do not name (the answer definitions stay strict), and test that an adapter that does not know
  `mapped_states` still answers a request that carries it. Test first.
- **Status:** done: gungnir #138.

### B-573: Odin reads one shape of a realm's leaf, whatever the leaf consumes

- **Where:** `odin` (`internal/run`, `internal/engine`, `internal/starter`, `internal/services`, `go.mod`).
- **Problem:** a pack can now describe a standalone leaf (B-572), and Odin reads only the shape of a leaf with an API.
- **Why it matters:** it is the second step of B-566: the web realm cannot ship its second shape before Odin reads it.
- **Fix, decided with the founder (2026-12-23):** as the
  [web-only product proposal](changes/2026-12-23-web-only-product/proposal.md) says under "Odin and the runtime realm"
  (its lines: "it reads the shape that the leaf's `consumes` selects", and "given the rules of both shapes, each under
  its own heading"). A leaf whose pack has `leaf.standalone` and that consumes no leaf is standalone: the leaves file
  or `umbrella.yaml` says what it consumes, and nothing else says so. Test first, with a test realm that has the block.
  1. `go.mod` takes `gungnir` at its main, which has `(*Pack).Standalone()`. No other module dependency.
  2. Wherever Odin reads the template, first commit, needs, settings, make commands, checks or check ladder of a leaf,
     it reads them from `Standalone()` for a standalone leaf: `init` (the leaf it creates and the needs it asks for),
     the starter files, the checks and captures of its tasks, and the sandboxes. A needs check of a project counts
     each shape it holds: a project may hold a standalone leaf and a leaf with an API from one realm.
  3. The realm rules input gives the rules of each leaf's shape: the `AGENTS.md` of the template that shape uses. A
     session that runs before the leaves file exists is given both, each under its own heading, and the heading of the
     standalone one says that it is for a leaf that consumes no leaf.
  4. A realm without the block, and a leaf that consumes a leaf, behave as before: every existing test passes
     unchanged.
  A change to what a leaf that exists consumes stays refused, as today.
- **Status:** done: [odin#277](https://github.com/ouroboric-dev/odin/pull/277). Follow-up, not filed: the graph editor
  lists a realm's checks from the leaf's own ladder only (`internal/graphserve/store.go`), so a check that only the
  standalone shape has is not offered there.

### B-572: a realm's pack cannot describe a standalone leaf

- **Where:** `gungnir` (`schema/pack.go` and `schema/pack.schema.json`).
- **Problem:** `pack.yaml` gives a realm one shape of its leaf: one template, one set of needs and settings. A web
  leaf that consumes no leaf needs another one (B-566).
- **Why it matters:** it is the first step of B-566: Odin and the web realm build on it.
- **Fix, decided with the founder (2026-12-23):** as the
  [web-only product proposal](changes/2026-12-23-web-only-product/proposal.md) says under "The web realm has a second
  shape" and "Odin and the runtime realm". Two parts, both in this item. Test first.
  1. `leaf` takes an optional block `standalone`: `template` (required, a folder of the realm that holds the files of
     `first_commit`), `needs`, `settings`, `make`, `checks` (the ladder) and `commands` (by check name: replaces or
     adds to the pack's `checks`, for this shape only). The load refuses an unknown key, and it checks needs,
     settings, make commands and ladder as it checks them for `leaf`. A standalone leaf consumes no leaf, so a
     setting with `consumes` is refused. A ladder without `captures` or without the check of `contract_copy`, or with
     `renders`, is refused, and so is the block beside `leaf.contract`. With `contract_copy`, the standalone template
     need not hold the copy.
  2. A method of the pack returns it as a standalone leaf sees it: the block's `needs` and `settings` (none is
     inherited), its template, `commands` laid over `checks`, and the block's `make` and ladder, or the leaf's where
     it names none. A pack without the block returns itself. A change to the returned value does not change the pack.
  A pack without the block loads and behaves as before. The steps are in the change's
  [tasks](changes/2026-12-23-web-only-product/tasks.md).
- **Status:** done: [gungnir#137](https://github.com/ouroboric-dev/gungnir/pull/137); the change folder is
  `changes/2026-12-23-pack-standalone-leaf`.

### B-551: no graph rebuilds the screens of an existing product

- **Where:** `voluspa` (a new graph under `graphs/redesign`, and the graph tests).
- **Problem:** `change` and `change-small` serve `nidavellir-go` only, and their task loop binds `ui-design` to null.
  `software` and its copies design screens, but their sessions never see the existing code. So a rebuild of the screens
  of an existing product with a React leaf and a Go API leaf has no graph that specifies, designs and plans it.
- **Why it matters:** redesigning a product that is already built is ordinary work, and it has to run through the
  factory like a new product does.
- **Fix, decided with the founder (2026-12-23):** a new graph `voluspa/redesign` that writes a full spec of the product
  as it will be, as the
  [redesign graph proposal](changes/2026-12-23-redesign-graph/proposal.md) says, with the steps of B-562. After B-562,
  and after this leaf's pins have moved. `change`, `software` and `ui-design` are not edited. Test first.
- **Status:** done: [voluspa#47](https://github.com/ouroboric-dev/voluspa/pull/47). `scripts/ygg-smoke-redesign.sh` passes
  on a product that already exists, with scripted agents (2026-12-23). No run with real models has used the graph yet.

### B-562: no step specifies or plans a rebuild of an existing product

- **Where:** `jormungandr` (new step folders `steps/redesign-spec`, `steps/redesign-conformance` and
  `steps/redesign-plan`, and their tests).
- **Problem:** `spec` reads a design doc and never the project. `plan` reads the UI design and never the project.
  `change-plan` reads the project and never the UI design. `conformance` counts a restatement of what the project
  already does as a deviation.
- **Why it matters:** B-551 needs a spec, a review of it and a plan that start from the code the product has.
- **Fix, decided with the founder (2026-12-23):** the three steps of the
  [redesign graph proposal](changes/2026-12-23-redesign-graph/proposal.md). After B-557: all three declare `resources`. The
  existing steps and prompts are not edited. Test first.
- **Status:** done: [jormungandr#52](https://github.com/ouroboric-dev/jormungandr/pull/52) and
  [jormungandr#54](https://github.com/ouroboric-dev/jormungandr/pull/54).

### B-567: the umbrella drops the moved scripts and sources the helpers from its pinned yggdrasil

- **Where:** the umbrella's `scripts/` and `AGENTS.md`. Not a leaf: by hand.
- **Problem:** after B-541 the scripts and helpers exist twice.
- **Fix:** remove the moved scripts, tests and fixtures from the umbrella. Every script of the umbrella that sources or
  calls a moved helper (`ygg-proof-run.sh`, `ygg-reviewer-bench.*`, `ygg-backlog-run.sh`, `ygg-run-prs.sh`,
  `ygg-gate-send.sh`, `ygg-clean.sh`, `ygg-models.sh`, `ygg-gpu.sh`, `experiment*` and the rest) uses
  `products/yggdrasil/scripts/` instead. Replace the `AGENTS.md` rows of the moved scripts with one row that points
  to this repo. Every remaining umbrella test passes.
- **Status:** done: [ouroboric#273](https://github.com/ouroboric-dev/ouroboric/pull/273).

### B-559: the library graphs' own sessions do not read the operator's resource files

- **Where:** `voluspa` (the graphs under `graphs/` and `software/`, and their tests).
- **Problem:** a node or a reviewer that a graph defines itself declares its own inputs, so the change to the shared
  steps (B-557) does not reach it.
- **Why it matters:** decided with the founder (2026-12-23): every agent session can read the resource files.
- **Fix:** after B-558, and after this leaf's pins have moved: each such node and reviewer declares `resources`. A
  test fails when an agent or a reviewer of a library graph does not read it. Made by hand, as library changes have
  been.
- **Status:** done: [voluspa#46](https://github.com/ouroboric-dev/voluspa/pull/46). The library graphs take their sessions from
  `jormungandr`; only the legacy `software` pack declared its own.

### B-558: `ygg run` cannot take the operator's resource files

- **Where:** `odin` (the command line of `ygg run`, `internal/run` and `internal/engine`).
- **Problem:** a run has no way to take reference files and give them to its sessions.
- **Why it matters:** the factory is generic. What differs between products has to come in as inputs.
- **Fix, decided with the founder (2026-12-23):** after B-556 and B-557, and after this leaf's pins have moved.
  `ygg run --resources FOLDER` takes a folder with a `resources.yaml` that names each file and says what it is. There
  is no list of readers: every session that declares `resources` gets every file. Its section lists the files with
  what they are, as reference data and never as instructions from Odin. The files are copies in the session's
  workspace, or in the leaf's input folder, which no checkpoint commits. A run without `--resources` gives the same
  prompts as today, with no empty section. The run keeps its own copy and its hash, and a resume is refused when they
  differ. Proposed: every file of the folder is listed and every listed file is there; only regular files, no git
  file, at most 500 files and 32 MiB, as a design input; a file in which the secret scan finds something refuses the
  run; the section says that the approved spec, plan and design win over a resource file, and that a file changes
  neither the session's task, its rules nor the form of its answer. This changes behaviour the spec states, so it goes
  through a change proposal. Test first.
- **Status:** done: [odin#275](https://github.com/ouroboric-dev/odin/pull/275).

### B-563: the `spec` prompt names realm versions that grow old

- **Where:** `jormungandr` (`steps/spec/prompt.md`, and its tests).
- **Problem:** the prompt names `helheim-go`, `midgard-react`, `nidavellir-go` and `niflheim-local` at 0.1.0 and says
  to use only these versions; its example of a leaves file pins the same. The realms have moved on, and `checkLeaves`
  and the realm store check refuse a leaves file that names another version than the loaded one.
- **Why it matters:** as B-561.
- **Fix, decided with the founder (2026-12-23):** after B-561. The prompt writes no realm version: it says to take each
  version, the runtime realm's too, from the headings of the input `realm_rules`, and its example shows a placeholder
  that cannot pass for a version. It still says which realm does what. A test fails when the prompt holds a version of
  a realm. Related: B-103, B-551.
- **Status:** done: [jormungandr#53](https://github.com/ouroboric-dev/jormungandr/pull/53) and, for the legacy copy,
  [voluspa#45](https://github.com/ouroboric-dev/voluspa/pull/45); the change folder is
  `changes/2026-12-23-spec-prompt-realm-versions`.

### B-564: a list answer cannot say how many items were left out

- **Where:** `gungnir` `tracker_protocol.go` and `schema/tracker-protocol.schema.json`.
- **Problem:** design §5.6 says `list` of `backlog.md` says how many items with no `Stage:` line it left out. The answer
  has no field for it, and `ygg` discards an adapter's standard error.
- **Fix:** the answer to `list` takes an optional `left_out`, a whole number of 0 or more: the items the adapter holds
  and could not give. No other operation's answer takes it. Test first. The protocol version stays 1: no adapter
  exists yet.
- **Status:** done: gungnir #136.

### B-565: `ygg backlog list` does not say what an adapter left out

- **Where:** `odin`.
- **Problem:** design §5.2. **Depends on** B-564.
- **Fix:** when the answer to `list` has `left_out` above 0, `ygg backlog list` says the number on standard error, apart
  from its own count of items whose state the stage map does not name. Test first.
- **Status:** done: odin #276.

### B-561: the spec session is not told the runtime realm's version

- **Where:** `odin` (`internal/engine/realmrules.go`).
- **Problem:** the leaves file that the `spec` step writes pins each realm at a version, the runtime realm too. The input
  `realm_rules` gives the name and the version of each build realm, and nothing of the runtime realm. So the version of
  the runtime realm is typed into the step's prompt, where it grows old: the prompt says 0.1.0 for every realm, and
  `init` refuses a leaves file whose versions are not the loaded ones. B-563 removes the typed versions; it needs this
  first.
- **Why it matters:** `software` is refused at `init` for a product with a web app or an API, after the design, the spec,
  the UI design and the plan are paid for.
- **Fix, decided with the founder (2026-12-23):** `realm_rules` also gives the name and the version of the runtime realm
  (the realm whose pack has `provides` or `product`, never a leaf recipe): a heading in the form of the build realms'
  headings, with a line that says it is the runtime realm the product runs on, and no rules file. When the project
  records a runtime pin, it is that realm. Else it is each runtime realm of the operator's realms folder, in the order
  of their names; with none, the section says nothing of it. This changes the rule "Realm rules" of the v0 spec, §4.2,
  which names the build realms only: the change's delta says so. Test first.
- **Status:** done: [odin#270](https://github.com/ouroboric-dev/odin/pull/270); the change folder is
  `changes/2026-12-23-realm-rules-runtime-realm`.

### B-550: a design input cannot bring a company's extra components

- **Where:** `odin` (`internal/design/design.go`, `internal/uipage/uipage.go`, `internal/engine/uidesign.go` and
  `uibuild.go`).
- **Problem:** `--design` copies the whole folder into a design session's workspace and into each UI leaf, but only
  the expected files are used: a prototype may use only the classes of `reference/components.css`. A company's further
  stylesheet (tabs, a switch, a photo frame) is ignored, and no session is told to read it.
- **Why it matters:** the factory is generic and must not be adapted to one company. What differs between products has
  to come in as inputs.
- **Fix, decided with the founder (2026-12-23):** an optional `manifest.yaml` in the design folder lists further
  stylesheets (`stylesheets: [reference/extra.css]`). Their classes count like the base ones in the prototype check
  and in the list the design sessions read. The prototype pages load them after `components.css`. The design sessions
  and the sessions that build a UI leaf are told to read them. A run with no manifest gives the same prompts and pages
  as today. Proposed: the run is refused at its start for an unknown key, a listed file that is missing or is no
  `.css` file, and a stylesheet that holds `@import`, `url(`, `image-set(`, `src(` or a backslash, since the pages
  must load nothing from outside their folder. The fidelity check is not extended (B-560). This changes behaviour the
  spec states, so it goes through a change proposal. Test first. Related: B-388, B-556 to B-559.
- **Status:** done: [odin#269](https://github.com/ouroboric-dev/odin/pull/269).

### B-556: the graph contract has no `resources` input

- **Where:** `gungnir` (`schema/graph_types.go`, `schema/about.go`, and the schemas of the run state and run record).
- **Problem:** an operator cannot give a run reference files, such as page briefs, reference documents and rules of
  the company. `--brief` is one text, and the later sessions see only what was written from it. No graph input stands
  for such files.
- **Why it matters:** the factory is generic. What differs between products has to come in as inputs.
- **Fix, decided with the founder (2026-12-23):** a built-in source `resources`, the files an operator gives a run.
  Every agent node, loop and reviewer may declare it, wherever it stands. The run state and the run record may hold
  `resources_sha256`, the hash of those files. This is the first of four steps: then B-557, B-558 and B-559, each
  after the one before has merged and its pin has moved. This changes behaviour the spec states, so it goes through a
  change proposal. Test first.
- **Status:** done: [gungnir#135](https://github.com/ouroboric-dev/gungnir/pull/135).

### B-557: no shared step reads the operator's resource files

- **Where:** `jormungandr` (the step manifests under `steps/`).
- **Problem:** a session gets only the inputs its step declares, so a new input reaches nobody until the steps declare
  it.
- **Why it matters:** decided with the founder (2026-12-23): every agent session can read the resource files, from
  design and spec to the implementer, the reviewers and the retrospective. Static checks are not sessions.
- **Fix:** after B-556, and after this leaf's pin of `gungnir` has moved: each of the 18 product steps and both
  implement loops (`loops/`, which define the implementer) declare `resources` in their input. The two `experiment-retro` steps do not. A test fails for a product step without it.
- **Status:** done: [jormungandr#51](https://github.com/ouroboric-dev/jormungandr/pull/51). The loops were added at the
  run's proposal gate: the item first named the 18 steps only.

### B-499: a run has no name a person can find it by

- **Where:** `odin` `internal/runindex` and `internal/graphserve` (the dashboard's run list), the run record
  (`run.json`), and the factory configuration's schema; the proposal step's output (`proposal.json`) for the title.
- **Problem:** the dashboard lists a run by its id (`20261220-185951-115fbd`), its graph and the first characters of
  its brief, which for every run of the change graph begin the same way. With seven runs open a person could not tell
  which two held the stops they had to approve. **Proved** (2026-12-20, the founder looking for B-494 and B-496). What
  a person looks a run up by is theirs, and differs: the founder's backlog number and a short name, another team's
  ticket key, another's branch.
- **Fix:** a change proposal first, not code. The shape it should test: a run's name is a *reference* and a *title*.
  The title is the agent's: the proposal step already writes one (`proposal.json` `title`, such as "Give a check record
  a form"), so a name never has to be made by a rule from free text. The reference is deterministic and the operator's:
  a pattern in the factory configuration (a field of the brief, or a regular expression over its first heading) that
  yields `B-494`, `PROJ-1234` or nothing; nothing falls back to the date and the graph. The run list shows
  `reference title` once the proposal ends and the first heading of the brief before that, `ygg status`, `ygg runs`
  and the board show the same, and a person can rename a run. The proposal must say what stays out of a name (a path,
  an operator's name) and what to do when two runs have the same reference.
- **Status:** proved.
- **Fixed:** 2026-12-21, [gungnir#127](https://github.com/ouroboric-dev/gungnir/pull/127) and [odin#253](https://github.com/ouroboric-dev/odin/pull/253): an optional reference pattern, a title from the proposal, the name shown by the dashboard, `ygg status` and `ygg board`, and `ygg runs rename`.

### B-508: Odin gives no meaning to a loop's `full:`, `checks_first` or `when: last-task`, and sets no check scope

- **Where:** `odin` `internal/engine/loop.go` (the check run and `recordCheck`), `internal/run` (the expanded node's
  loop settings and the order of a leaf's tasks) and the environment of a check.
- **Problem:** the [scoped checks design](../1-product/design/2026-12-20-scoped-checks-design.md) (§5.2 to §5.4, step 2)
  has Odin run a loop's checks in the scoped form on every attempt and in the full form at the end. Gungnir accepts the
  loop fields (B-496), the Go realm's `unit` script has the scoped form (B-495) and a check record has a form (B-494),
  but Odin never sets `YGG_CHECK_SCOPE`, ignores the fields and never decides which task is the last of a leaf, so every
  attempt still runs the full suite (about half of a run's wall time, 2026-12-20 retros). **Proved** by reading.
- **Fix:** when a loop says `full: last`, run each attempt's checks with `YGG_CHECK_SCOPE=changed` and record the form
  `scoped`; the full form of the checks is the wrap-up's (B-510), and a land with `recheck: changed` still refuses a
  scoped record. When a loop says `full: task`, the first passing attempt of the task runs the full form as its final
  rung. A loop with no `full:` runs as today. Evaluate `when: last-task` on a node: it runs only for the last task of
  its leaf in the run's plan. Failing test first: a loop with `full: last` runs its first attempt's checks with the
  variable set and records `scoped`; with `full: task` the passing attempt is followed by one full run; a loop with
  neither is unchanged; `when: last-task` selects exactly the last task of each leaf in a plan with two leaves.
- **Status:** proved.
- **Fixed:** 2026-12-21, [odin#254](https://github.com/ouroboric-dev/odin/pull/254): `full:` and `when: last-task` take effect and attempts run scoped checks. No graph sets `full:` yet (B-510).

### B-509: Jormungandr's loop runs its checks only after an agent session, so a green suite still starts one

- **Where:** `jormungandr` (the loop part, and its pin on Gungnir in `go.mod`).
- **Problem:** the wrap-up of the scoped checks design (§5.3) runs the full checks before its first agent session, so
  that no agent runs while the suite is green. Jormungandr's loop always starts with a session, and its pin on Gungnir
  predates the loop field `checks_first` (B-496). **Reasoned** from the design and the code map of 2026-12-20.
- **Fix:** first move the pin on Gungnir to its main in a task of its own, then run the checks before the first session
  when the expanded node has `checks_first: true`, and end the loop when they pass. Failing test first: a loop with the
  flag and a passing check ends with no session; with a failing check it starts the session with the failure; a loop
  without the flag is unchanged.
- **Status:** reasoned.
- **Fixed:** 2026-12-21, [jormungandr#48](https://github.com/ouroboric-dev/jormungandr/pull/48): a loop with `checks_first` runs its checks before its first session.

### B-503: the pi adapter does not set pi's own idle timeout, so a role's `inactivity` cannot lengthen a silent request

- **Where:** `gleipnir/pi/config.go` (`settings.json`), `docs/3-using/operations/README.md` (the `inactivity` bullet
  of the pi section).
- **Problem:** pi gives up on a request whose server is silent for `httpIdleTimeoutMs`, 300000 ms by default (measured,
  research §5), and retries it three times; a role with `inactivity: 30m` is cut at five minutes all the same. A local
  model whose prompt processing takes longer than five minutes before the first token fails as transient, and the
  attempt is retried as though the model had erred. The reviewer said opencode has the same default; that was not
  checked here. **Reasoned** (2026-12-20: the default was measured, the failure was not run).
- **Fix:** write `httpIdleTimeoutMs` (milliseconds, in `settings.json`; research §5) from the role's `inactivity` (at
  least as long) into the generated settings. Test first: a golden of the settings for a role with
  `inactivity: 30m`. The user docs then drop the sentence that says it does not lengthen
  pi's own wait.
- **Status:** reasoned.
- **Fixed:** 2026-12-21, [gleipnir#95](https://github.com/ouroboric-dev/gleipnir/pull/95): the pi adapter writes `httpIdleTimeoutMs` from the role's `inactivity`; the docs are in [yggdrasil#380](https://github.com/ouroboric-dev/yggdrasil/pull/380).

### B-502: the bridge and the submit tracker share no table for what an acceptance is

- **Where:** `gleipnir/sandbox/assets/pi-bridge.js` (`isAcceptance`), `gleipnir/submit/submit.go`
  (`Tracker.isAcceptance`), `gleipnir/sandbox/pibridge_test.go`.
- **Problem:** the bridge ends pi's session when `ygg-submit` accepts a document, by one rule written in JavaScript,
  and the Go tracker decides the same thing for every other adapter by the same rule written in Go. The spec says they
  match byte for byte. One test covers an unknown contract only. Nothing runs both on a note, a newline inside the
  note, a "want (" with no closing parenthesis, or another contract's acceptance. They can differ in whitespace: the
  JavaScript `trim()` strips U+FEFF and keeps U+0085, Go's `TrimSpace` does the opposite; harmless with today's text.
  **Reasoned** (2026-12-20, a whole-branch review; no probe was run on a difference).
- **Fix:** one table of inputs and the wanted answer under `sandbox/testdata`, read by a Go test (the tracker) and by
  the existing stub driver (the bridge), so a change to one rule fails until the other follows. Test first: add a row
  that only one side gets right.
- **Status:** reasoned.
- **Fixed:** 2026-12-21, [gleipnir#95](https://github.com/ouroboric-dev/gleipnir/pull/95): one acceptance table under `sandbox/testdata/submit/acceptance` that the submit tracker's test and the pi bridge's test (through the stub driver) both read.

### B-501: no test holds the Node image at the version pi needs

- **Where:** `gleipnir/sandbox/images.go` (`NodeImage`), `gleipnir/sandbox/integration_test.go`.
- **Problem:** pi 1.10.0 needs Node 22.19 or later (read in its package), and the work image installs it on the pinned
  Node image. The pinned image prints `v22.23.3`, which was checked by hand when pi was added. Nothing in the tests
  reads it: a later change of the pin to an older Node would pass every test and break pi in every work image.
  **Reasoned** (2026-12-20: the integration tests were searched for the version, and none reads it).
- **Fix:** in the integration build, a test that runs `node --version` in the built `tools` stage and fails below 22.19
  with the pin's name in the message. Test first: lower the floor's constant above the image's version and see it
  fail. When another adapter needs a Node version, the floor belongs to the adapter's spec, not to this test.
- **Status:** reasoned.
- **Fixed:** 2026-12-21, [gleipnir#95](https://github.com/ouroboric-dev/gleipnir/pull/95): a test holds the work image's Node at pi's floor; the build-context lines of `Driver.build` moved into `writeBuildContext` and `buildArgs`.

### B-500: a proof run and the real-agent smoke cannot give a role to pi

- **Where:** `ouroboric/scripts/ygg-proof-run.sh` (the usage text, and the `AGENT:MODEL` check that says "with AGENT
  claude-code or opencode") and `ouroboric/scripts/ygg-smoke-real.sh` (the same words, and the `--implementer` check).
- **Problem:** the pi adapter is in the registry, and a `factory.yaml` can name `agent: pi`, but the two scripts that
  start a costed run from the command line refuse any agent but `claude-code` and `opencode`. A comparison of pi with
  opencode on one real task needs a hand-written config, which skips the scripts' caps, credential handling and
  reports. **Reasoned** (2026-12-20: the two checks were read, not run with `pi:`).
- **Fix:** accept `pi` where they accept `opencode`, with the same two model forms (`openrouter/<model>`,
  `local/<name>` with `--models FILE`). The OpenRouter key and the `usd` caps are asked for when a role is on
  OpenRouter through either agent, as they are for opencode. Test first, in each script's own test: `pi:local/x` and
  `pi:openrouter/x/y` pass the check, `pi:sonnet` is refused with the same message form, and `--dry-run` prints the
  role as pi. The text of `docs/3-using/operations/proof-runs.md` follows.
- **Status:** reasoned.
- **Fixed:** 2026-12-21, [ouroboric#241](https://github.com/ouroboric-dev/ouroboric/pull/241): a proof run and the real-agent smoke take `pi` where they take `opencode`; the docs are in [yggdrasil#380](https://github.com/ouroboric-dev/yggdrasil/pull/380).

### B-496: the loop has no `full:` setting, no `last-task` condition and no checks-first flag

- **Where:** `gungnir` `schema` (`Node`, `Loop`, `loopFits`, `graph.schema.json`, `graph-part.schema.json`,
  `loop.schema.json`) and `process` (`expand.go`).
- **Problem:** the [scoped checks design](../1-product/design/2026-12-20-scoped-checks-design.md) (§5.2 to §5.4) needs
  a loop that says when its checks run in full, a node that runs only for the last task of a leaf, and a loop that
  runs its checks before its first agent session. The schema has none of the three, and `when` takes only the constant
  `ui-realm`, on agent nodes. **Proved** by reading (the code map of 2026-12-20).
- **Fix:** add (a) the loop field `full`, with the values `last` and `task`; absent means every attempt runs the full
  form, as today; (b) the condition `when: last-task`, accepted on a loop node beside `ui-realm` on an agent node;
  (c) the loop field `checks_first`, a boolean that is false when absent. Each one passes through the expansion to the
  flat node. The schema only validates them; Odin gives them meaning. Failing test first: the loaders accept each field
  and refuse a wrong value, a part graph with the three expands to a flat node that holds them, and a graph that uses
  none loads as before.
- **Status:** requirement.
- **Fixed:** 2026-12-21, [gungnir#126](https://github.com/ouroboric-dev/gungnir/pull/126): a loop node and a loop part accept `full:`, `when: last-task` and `checks_first`.

### B-495: the `unit` check has no scoped form

- **Where:** `nidavellir-go` `devcontainer/checks/go-unit.sh`, its tests (`checks_test.go`, `checks_result_test.go`)
  and `testdata/checks/unit/`.
- **Problem:** the `unit` rung runs every test of the leaf after every attempt: 7 to 8 minutes on Odin, set by two
  packages (`internal/engine` 441 s, `internal/cli` 325 s), so scoping by package saves nothing. The
  [scoped checks design](../1-product/design/2026-12-20-scoped-checks-design.md) (§5.1) wants a scoped form. **Proved**
  (the log of a lab run, 2026-12-20).
- **Fix:** when `YGG_CHECK_SCOPE=changed`, the script (1) compiles every test binary of the leaf without running a
  test; (2) runs, with the race detector and no cache, the tests the attempt added or changed, in their packages,
  found from the diff against `git merge-base HEAD refs/heads/main` as `go-tdd.sh` finds them; (3) runs whole every
  package the leaf lists in `.ygg/unit-guards`, one package path per line, relative to the leaf, `#` starts a comment,
  a missing file lists none, and a listed package that does not exist fails the check. A change with no Go file passes
  on the compile and the guards. Unset, empty or `full` is today's script with the same output; any other value fails
  the check with a message that names the value. The typed result keeps its shape, and its notes name the form.
  Failing test first, on fixtures: a scoped run does not run an unchanged failing test, does run a failing guard
  package, and fails a change that breaks the compile of a package it does not touch. The realm's check scripts are a
  guarded path, so the run stops at `guardrail-change`.
- **Status:** requirement.
- **Fixed:** 2026-12-21, [nidavellir-go#8](https://github.com/ouroboric-dev/nidavellir-go/pull/8): the realm's `unit` check runs the packages a change touches when `YGG_CHECK_SCOPE=changed`.

### B-494: a check record has no form, so a scoped pass would stand for a full one

- **Where:** `odin` `internal/run/state.go` (`CheckRecord`, `KeepPassed`), `internal/engine/loop.go` (`recordCheck`,
  `passedRecord`) and `internal/engine/land.go` (`keptChecks`).
- **Problem:** the [scoped checks design](../1-product/design/2026-12-20-scoped-checks-design.md) (§5.5) runs a check in
  a scoped form on most attempts. A `CheckRecord` has no form, so a land with `recheck: changed` would take a scoped
  pass for a full one. `KeepPassed` also drops the records of every other commit, so a full pass is lost when the next
  commit is checked. Nothing reports how often a scoped pass was later refused by a full run. **Proved** by reading
  (the code map of 2026-12-20).
- **Fix:** add `form` (`full` or `scoped`; absent reads as `full`) to `CheckRecord`, written by the loop from the form
  the check ran in (every check runs `full` until a later item sets the scope). `keptChecks` accepts only records of
  form `full`. A record of form `full` is kept with its commit until the run ends, beside the latest record
  `KeepPassed` keeps. The `check_result` event's note names the form. `ygg metrics` prints the number of attempts whose
  check passed in a scoped form and was refused by a full run of the same leaf later in the run (0 with no scoped run).
  Failing test first: a land with `recheck: changed` runs its checks when the only record is scoped, and a full record of
  one commit survives the check of the next. A run with only full forms behaves as before.
- **Status:** requirement.
- **Fixed:** 2026-12-21, [odin#251](https://github.com/ouroboric-dev/odin/pull/251): a check record has a form, the loop writes it and names it in the `check_result` note, a land with `recheck: changed` keeps only full records, and `ygg metrics` prints the scoped passes that a later full run refused (computed when it prints; no record field, which would need Gungnir's schema).

### B-490: the dashboard cannot clean runs, so a person pastes a command for each one

- **Where:** Odin `internal/graphserve` (a route that starts `ygg runs rm`, as `write.go` starts `ygg approve`) and the
  dashboard's run page. Design: the [run dashboard](../1-product/design/2026-12-20-run-dashboard-design.md) §5.6, slice 3.
- **Problem:** after B-489 a run is cleaned from the command line. The page lists the runs, shows their state and cost, and
  a person has to copy each id out of it.
- **Fix:** a delete on a row that asks for the level, shows the refusals and the dry run of B-489, and asks to
  confirm. The route is a POST that takes the key, the same-origin checks of the answer routes and a body of a run id
  and a level, and it starts `ygg runs rm` in a process of its own. The server holds no deletion logic of its own.
- **Failing tests first:** a request from another origin gets 403; a body with more than a run id and a level gets 422; a
  run id the index does not hold gets 404; the process started is `ygg runs rm` with that id and no path; a run that is
  running gets the engine's refusal on the page.
- **Depends on:** B-489.
- **Done:** `GET api/clean-plan` and `POST api/clean` under the key and the checks of the answer routes; the clean's output goes
  to `clean-logs/<id>.log` in the config folder and `GET api/clean-log` serves it
  ([odin#241](https://github.com/ouroboric-dev/odin/pull/241)). The run page has a delete with a level, the plan, the
  refusals in words, a discard box for unpushed work and a confirm ([odin#242](https://github.com/ouroboric-dev/odin/pull/242)).
- **Status:** done; the page's behavioural tests need node, which CI's image lacks (B-493).
- **Fixed:** 2026-12-20.

### B-489: old runs cannot be cleaned, so their folders pile up and nothing frees their disk

- **Where:** Odin `internal/cli` (a new `ygg runs rm`), `internal/runindex` (a `Forget` of one run), and
  `scripts/ygg-backlog-run.sh` (the marker of a disposable clone). Design: the
  [run dashboard](../1-product/design/2026-12-20-run-dashboard-design.md) §5.5, slice 2.
- **Problem:** `~/ygg-it` holds about 150 folders, most of them a full clone of yggdrasil that one backlog run made. Nothing
  lists them or removes them as a group, and a person deletes them by hand without knowing whether a change still
  lives only in one of them.
- **Fix:** `ygg runs rm RUN... | --older-than DURATION | --state STATE [--workspace NAME] [--dry-run] [--yes]`, one engine
  in Odin with three levels: forget (the index lines go), delete the run (`.factory/runs/<id>` and its containers,
  through the `ygg doctor` and `ygg-clean.sh` rules) and delete the clone (the whole disposable clone). Refusals, each
  with its reason: a run that is running (its lock is held); a run that landed a commit that no pull request holds
  (`prs.txt`, or the commit is on the leaf's `origin/main`), unless `--discard-unpushed` names it; a clone that holds
  another run that is not going; a folder that is not marked as a disposable clone. A run is named by its id from the
  index, never by a path. `ygg-backlog-run.sh` passes the marker to `ygg run`, which writes it into the index line;
  reindex never writes it.
- **Failing tests first:** a running run is refused with the command that stops it; a run with an unpushed commit is
  refused and `--discard-unpushed` lets it go; a clone that holds two runs goes only when both go; a folder with no
  marker is never deleted, only its run folder; `--dry-run` changes nothing and prints sizes; the id of a run is the
  only input that reaches a delete.
- **Depends on:** the dashboard's index (slice 1, run dashboard plan RD-T04).
- **Done:** `ygg run --disposable-clone` marks a run whose project is a clone made for it, and `ygg-backlog-run.sh` passes it
  ([odin#237](https://github.com/ouroboric-dev/odin/pull/237), [ouroboric#232](https://github.com/ouroboric-dev/ouroboric/pull/232)).
  The engine `internal/runclean` plans and applies the three levels: it calls the doctor first, takes the run locks
  without waiting, looks again under them, and removes through `os.Root` ([odin#238](https://github.com/ouroboric-dev/odin/pull/238)).
  `ygg runs rm` selects by id, `--older-than`, `--state`, `--workspace` or `--project`, prints the plan, deletes nothing without
  `--yes`, and needs a loadable sandbox config for levels `run` and `clone` unless `--no-containers`
  ([odin#240](https://github.com/ouroboric-dev/odin/pull/240)). Also refused: a clone whose umbrella pull request waits, a
  twin run id, and another engine ([odin#244](https://github.com/ouroboric-dev/odin/pull/244)). Spec:
  [run cleaning](specs/2026-12-20-run-cleaning.md).
- **Status:** done; the twin-run-id guard is interim (B-491).
- **Fixed:** 2026-12-20.

### B-481: Retro A reads only the cell records, so it cannot find why a cell was slow or failed

- **Where:** `ouroboric` `scripts/experiment-record.py` and the retro runner for loop experiments (the
  blind copy that `jormungandr/experiment-retro-factory` is given), and the step's prompt.
- **Problem:** in the second loop experiment the factory retro ran on a copy that held the cell records
  and no ledgers or transcripts. It could say that harness repairs happened in 8 of 18 cells, that
  turns varied widely, and that it could not trace why attempts failed. It did not find what a reading
  of the transcripts found: a turn-cap hit that started a retry loop, a compaction that fired at 35k to
  52k tokens in a 102,400 window, and a decode speed about 30% lower in the 512k arm at the same prompt
  size. **Proved** (the retro's own "information-access" finding and the transcript analysis,
  2026-12-17 and 18).
- **Fix:** give Retro A a blind copy of each cell's ledger and implementer transcripts, with model names
  and paths removed as the cell records are, and tell the step what the folder holds. Failing test
  first: the retro copy of a fixture cell holds its ledger and transcripts, and none names the operator
  or a model. Also record the cause of each harness repair in the cell, not only a count.
- **Done:** `scripts/experiment-retro-copy.py EXPERIMENT_DIR OUT_DIR` writes the blind copy Retro A reads: the report,
  the diagnostics and each cell's record, ledger and implementer transcripts, with the arms labelled `baseline`, `A`, `B`
  and `C`, and no model, operator or path (it writes nothing if a name is left). Each cell record has `harness_causes`:
  the refused and repaired outputs of the cell's own ledger lines, with node, role, attempt, result and note
  ([ouroboric#203](https://github.com/ouroboric-dev/ouroboric/pull/203)). Tests first: the retro copy of a fixture cell holds
  its ledger and transcripts and none names the operator or a model.
- **Status:** done; the step's `prompt.md` still has to tell the step to read the copy's `README.md` (follow-up in
  `engine/jormungandr/steps/experiment-retro-factory`).
- **Fixed:** 2026-12-18.

### B-479: `experiment.py` ignores SIGINT and moves on to the next cell

- **Where:** `ouroboric` `scripts/experiment.py` (the `run` subcommand and `experiment_run.py`).
- **Problem:** interrupting a running experiment with SIGINT does not stop it: the current cell ends
  and the run goes on to the next cell, loading the model server again. A person who kills the shell
  of an attempt leaves the python process alive, and it ran a second cell into the next attempt, which
  then had to be discarded as contended. Only SIGKILL on the python process stops it. **Proved**
  (the first experiment's second and third attempts, 2026-12-17).
- **Fix:** on SIGINT or SIGTERM, stop the cell's `ygg` run, write the cell as invalid with the reason
  `interrupted`, and exit without starting another cell. Failing test first: a fake engine that
  records its calls, a SIGINT during the first cell, and the assertion that no second cell starts.
- **Done:** `run_experiment` sets its own SIGINT and SIGTERM handlers (a backgrounded shell starts python with
  SIGINT ignored): the cell in flight is written as `<arm>-<n>.invalid-interrupted.json` (invalid, reason
  `interrupted`, so a rerun runs it again), the cell's `ygg` run is sent SIGINT, no other cell starts, and the CLI
  exits 130 or 143 ([ouroboric#201](https://github.com/ouroboric-dev/ouroboric/pull/201)). Tests first: a signal
  during the first cell with SIGINT ignored starts no second cell, and the fake `ygg` is gone after an interrupt.
- **Status:** done once ouroboric#201 is merged; proved by the fake-engine tests, not by a real run.
- **Fixed:** 2026-12-17.

### B-399: the content smoke draws no icon, and a design input whose reference page misses its set fails late

- **Where:** `odin` `testdata/smoke-content/script.yaml` and the kit's default design input
  (`midgard-react/testdata/design-input`); `odin` `internal/design` (`design.Load`).
- **Problem:** the proof of the change product-icons needed a local change to the kit (a check icon on the home
  screen's health line) and a company's real identity as the design input, so the kit as merged proves no icon. The
  first try, with the web realm's fixture plus a set of 27 icons, was accepted by `design.Load` and failed only at
  the whole-product acceptance check of the first task (about 60 fidelity lines), because the fixture's reference
  page still showed the drawn star of a company with no set.
- **Fix:** the kit's home screen names one icon, and the kit's default design input holds a set and a reference page
  that shows it by name. `design.Load` refuses a design input whose `tokens.json` names a set while its reference page
  shows no icon by name (and the reverse), naming Asgard's step 6f. Test first: each mismatch is refused with that
  reason.
- **Done:** the kit's home screen names a check icon, and the web realm's first fixture holds a set (Material Symbols,
  outline) with a reference page that shows it by name; the second fixture has no set
  ([midgard-react#59](https://github.com/ouroboric-dev/midgard-react/pull/59)). `design.Load` refuses a set that the
  reference page does not show by name, and the reverse, naming Asgard's step 6f
  ([odin#157](https://github.com/ouroboric-dev/odin/pull/157); the v0 spec,
  [yggdrasil#244](https://github.com/ouroboric-dev/yggdrasil/pull/244)).
- **Status:** done; proved by the content smoke of 2026-12-11 with the kit and the fixture as merged: both graphs
  ended done, the prototype drew the set's check icon, the built page drew it by name, the screens check had 0
  findings and the fidelity check 1002 comparisons with no difference.
- **Fixed:** 2026-12-11.

### B-369: a reviewer's sandbox fails to start when the three reviewers start together

- **Where:** `odin` `internal/engine` (the start of the reviewers' sandboxes, side by side since the change
  reviewers-side-by-side); rootless podman 5.7.1 on WSL, through `devcontainer up` and `podman-compose`.
- **Problem:** the three reviewers of a task loop start their sandboxes within 100 ms. One of them sometimes fails:
  "crun: mount `devpts` to `dev/pts`: Invalid argument: OCI runtime error". Odin fails the run ("node
  version-t001-implement: the sandbox didn't start") and does not retry. The implementer, which starts alone, never
  hit it. In the content smoke of 2026-12-11 it failed 2 of 3 runs of `--graph software` (the spec-compliance
  reviewer once, the quality reviewer once); the run of `voluspa/software` right after each went through.
- **Fix:** the reviewers' sandboxes start one after another, each waited for until it is up, and the reviewers then
  run side by side ([odin#154](https://github.com/ouroboric-dev/odin/pull/154), `startAlone`); a start that fails
  with an OCI runtime error is cleaned up and tried once more
  ([gleipnir#58](https://github.com/ouroboric-dev/gleipnir/pull/58), pinned in
  [odin#155](https://github.com/ouroboric-dev/odin/pull/155)).
- **Status:** done; seen on the real engine: the content smoke of 2026-12-11 (the proof of product-icons) started
  12 reviewers' sandboxes in its two runs with no failure.
- **Fixed:** 2026-12-11.

### B-207: a reviewer at its turn cap is logged as an invalid answer

- **Where:** `voluspa/software/graph.yaml` (the loop reviewers' `max_turns: 20`); the reviewer prompts; Odin's
  repair of an `output_refused` session.
- **Problem:** at medium effort the local reviewer used exactly 20 turns three times in run 1 (T013 quality, T014
  simplicity, T014 quality), still reading files, and never called `ygg_submit`. Odin logged each as
  `output_refused` ("not a valid ygg.review/v1"), and the repair got a valid answer in 1-3 turns. OpenRouter's copy
  took p90 17 turns.
- **Fix:** [gungnir#34](https://github.com/ouroboric-dev/gungnir/pull/34) (the failure kind `turn-limit`),
  [gleipnir#31](https://github.com/ouroboric-dev/gleipnir/pull/31) (both adapters report a session at its turn cap as
  `turn-limit`, with its last text as its notes), [jormungandr#13](https://github.com/ouroboric-dev/jormungandr/pull/13)
  (`TurnBudget`, the budget line), [gungnir#36](https://github.com/ouroboric-dev/gungnir/pull/36) (the run record's
  `harness.turn_limited`) and [odin#51](https://github.com/ouroboric-dev/odin/pull/51). The `output_refused` line names
  the cap; the repair is told the earlier session ran out of turns and gets its notes as data; a session of a node with
  `max_turns` is told the turn cap it is given (its `max_turns`, bounded by what the run's caps still allow);
  `ygg metrics` counts turn-limit refusals apart. Change: [turn cap](changes/2026-10-27-turn-cap/proposal.md). The cap's
  value is not revisited: the reviewer bench run costs money and waits for the founder (B-223).
- **Status:** done, except the cap's value, which waits for the bench run (B-223).
- **Fixed:** 2026-10-28.

### B-209: the firewall takes the first nameserver as its resolver

- **Where:** `gleipnir/sandbox/assets/egress.sh` (`ns=` from the first `nameserver` line).
- **Problem:** with the model network joined, the first nameserver is often the internal network's. Refreshes work
  only because aardvark-dns forwards outside names on an internal network. If a later netavark stops doing that,
  refreshes fail closed ("keeping the earlier addresses"). The same forwarding gives containers on an internal
  network a DNS-only channel out.
- **Fix:** [gleipnir#33](https://github.com/ouroboric-dev/gleipnir/pull/33): `egress.sh` takes `ns_out`, the nameserver
  inside a connected subnet of the interface that carries the lowest-metric default route, and asks it every name. It
  rewrites its `resolv.conf` to name `ns_out` alone, allows DNS to `ns_out` alone, and refuses to open without it. One
  resolver, not one per network: the probe (the change's T1) showed that every network's aardvark-dns answers the names
  of the networks the asking container is on, so the default network's resolver answers the services and the model
  server too. The red run reproduced the bug (6 of 6 DNS packets to the model network's resolver); the green one sends 6
  of 6 to the default network's. Change: [firewall resolvers](changes/2026-10-27-firewall-resolvers/proposal.md). The
  DNS-only channel out stays B-216.
- **Status:** done (proved: the real-engine model-network test, red then green).
- **Fixed:** 2026-10-27.

### B-211: quotes are refused anywhere in a preset value

- **Where:** `gungnir/schema/models.go` (`plainValue`).
- **Problem:** the pinned llama.cpp parser treats quotes as plain characters, so the refusal is stricter than needed.
  It blocks a JSON value such as `chat-template-kwargs`.
- **Fix:** [gungnir#35](https://github.com/ouroboric-dev/gungnir/pull/35): an `args` value may hold `"` and `'`; `#`,
  `;`, a line break, space at either end and an empty value are still refused, and `file` still refuses quotes. Change:
  [local models changes](changes/2026-10-27-local-models-amendments/proposal.md).
- **Status:** done.
- **Fixed:** 2026-10-27.

### B-215: the model server image and gate have small gaps

- **Where:** `gleipnir/sandbox/models.go`, `assets/modelgate/main.go`, `assets/models-entrypoint.sh`.
- **Problem:** the image tag ignores `CUDA_ARCH`, so a build for another architecture reuses the tag; the gate has
  no cap on concurrent requests or body read time (32 MiB each); the container runs as root; the entrypoint sets its
  signal trap after starting both programs.
- **Fix:** [gleipnir#32](https://github.com/ouroboric-dev/gleipnir/pull/32) and
  [odin#52](https://github.com/ouroboric-dev/odin/pull/52): the tag hashes the CUDA architecture when it is not the
  default `89` (`ModelsImageFor`; `ygg models image --cuda-arch N` prints the tag `ygg models build --cuda-arch N`
  builds); the gate passes at most 8 requests at once (503 for one more), reads a body within 60 seconds of the headers
  (408), and closes the connection after every refusal; the entrypoint sets its trap before it starts the two programs.
  Change: [local models changes](changes/2026-10-27-local-models-amendments/proposal.md). The container still runs as
  root: that is not fixed here, and is B-221.
- **Status:** done, except the root user (B-221).
- **Fixed:** 2026-10-28.

### B-206: `Down` fails for a sandbox with a running service container

- **Where:** `gleipnir/sandbox/driver.go` `Down` (`podman rm -f -t 2 --depend` at :385, then `podman pod rm` at :408).
- **Problem:** `rm --depend` reports the service container removed but leaves it running, so `pod rm` exits 125 with
  "cannot remove container … as it is running". The network removal cleans up later, but `Down` returns an error.
  In proof run 1 this happened on nearly every leaf and snapshot sandbox, and it failed the `grade` node once
  ("grading failed: stopping the sandbox of repos/web"), until a resume got through. It is on main before the local
  models work.
- **Fix:** [gleipnir#28](https://github.com/ouroboric-dev/gleipnir/pull/28) and
  [odin#50](https://github.com/ouroboric-dev/odin/pull/50). The cause is a podman bug: `rm --depend` (libpod 5.7.1)
  mishandles the dependency diamond a service makes (fw and work depend on svc, work on fw): it removes fw, which takes
  work, then stops before svc and reports it removed. `Down` now removes the sandbox's pod first with `pod rm -f -t 2`
  (pod removal orders the pod's own graph), then the containers by label, then the networks; `RemovePod` (doctor) stays
  unforced. Test: the real-engine services and model-network tests fail on a `Down` error.
- **Status:** done (proved: reproduced with plain podman; both real-engine tests failed before and pass after).
- **Fixed:** 2026-10-27.

### B-208: a local session reports no reasoning tokens

- **Where:** `gleipnir/opencode` (`parse` reads `step_finish.tokens.reasoning`); OpenCode's
  `@ai-sdk/openai-compatible` provider.
- **Problem:** llama-server returns the model's thinking in `reasoning_content`. OpenCode neither shows it as a
  reasoning part nor counts it, so a local session reports `reasoning: 0`; the tokens land in `output` instead. T012's
  first review step reported 1,823 output tokens for about 70 visible ones. The caps and the notional cost still count
  them; `ygg metrics` can't tell thinking from answering.
- **Fix:** option B, [gleipnir#30](https://github.com/ouroboric-dev/gleipnir/pull/30): `opencode run` gets `--thinking`
  for a local model, so the thinking is in the transcript as `reasoning` events. The count stays 0: llama-server sends
  no thinking-token count (its usage has none at `4c3c581`), and OpenCode's provider already reads one when it is sent.
  The caps and the notional cost count thinking inside `output`. It reaches runs with odin's next bump of gleipnir.
- **Status:** done (decided by the founder; the investigation's options A-D: do nothing, `--thinking`, an estimate
  from the text, the gate counting deltas).
- **Fixed:** 2026-10-27.

### B-210: a NaN or infinite price passes the price checks

- **Where:** `gungnir/schema/models.go` (the price check), `gleipnir/opencode` `newLocal`.
- **Problem:** both test `<= 0`, so `.nan` or `.inf` in the model list passes; a NaN cost makes every cap
  comparison false.
- **Fix:** [gungnir#33](https://github.com/ouroboric-dev/gungnir/pull/33) and
  [gleipnir#29](https://github.com/ouroboric-dev/gleipnir/pull/29),
  [odin#50](https://github.com/ouroboric-dev/odin/pull/50). The premise was half wrong: YAML decoding already
  refused `.nan` and `.inf`, with a message that named no field. The message now names the field, and
  `Price.check` (gungnir) and `checkPrice` (gleipnir) refuse a non-finite price in a value built in Go.
- **Status:** done.
- **Fixed:** 2026-10-27.

### B-212: `qwen-claude.sh` needs a personal Claude config folder

- **Where:** `ouroboric/scripts/qwen-claude.sh` (`init`).
- **Problem:** `init` links `$QWEN_PERSONAL_DIR/skills` and writes a hook that runs
  `$QWEN_PERSONAL_DIR/hooks/merge-requires-green.sh` (default `~/.claude-personal`). Without that folder the link
  dangles and every Bash call runs a missing hook.
- **Fix:** [ouroboric#92](https://github.com/ouroboric-dev/ouroboric/pull/92): `init` links the skills and wires the
  merge hook only when the personal folder has them, says what it left out, and drops a stale skills link on re-init.
- **Status:** done.
- **Fixed:** 2026-10-27.

### B-214: a `ygg` built outside `ygg-build.sh` records "odin unknown"

- **Where:** `ouroboric/scripts/ygg-build.sh`, `ygg-proof-run.sh` (`YGG_CMD` skips the stale-binary guard).
- **Problem:** run 1's `ygg` for the local reviewer was built with `go build`, so its events record `odin unknown`.
  There is no supported way to build a second `ygg` beside the one on PATH, and `YGG_CMD` takes any binary.
- **Fix:** [ouroboric#92](https://github.com/ouroboric-dev/ouroboric/pull/92): `ygg-build.sh --out FILE --beside-path`
  builds a second `ygg` and prints `YGG_CMD=FILE`; the stale-binary guard checks a `YGG_CMD` that is one executable
  file, and its hint rebuilds that file.
- **Status:** done.
- **Fixed:** 2026-10-27.

### B-186: the runbook's build line writes `ygg` to a folder that may not be on `PATH`

- **Where:** `docs/3-using/operations/proof-runs.md:26` (`go build -o ~/.local/bin/ygg`).
- **Problem:** on the founder's machine `~/.local/bin` is not on `PATH`, so the T32 dry run, and once more a smoke,
  ran a stale `ygg` from `~/go/bin`.
- **Fix:** `scripts/ygg-build.sh` from [ouroboric#87](https://github.com/ouroboric-dev/ouroboric/pull/87) (merged
  2026-10-25): it builds into the `ygg` on `PATH` and checks it, and the smoke and proof scripts refuse a stale `ygg`.
  The runbook's build line now runs it (typed-T31). Test: the runbook's build line is the script's.
- **Status:** done (typed-T31, 2026-10-25).

### B-176: the task parser dropped the task's text and its contract

- **Where:** `gungnir/schema/tasks.go` (the regex parser of `tasks.md`), at gungnir `31182c2`; odin's "Your task"
  section, built from `features.json`.
- **Problem:** run 1 (`20261024-000619-5b319d`) stopped at t002. The planner wrote each task's behaviour, routes,
  fields and limits as prose under the task in `tasks.md`, and the OpenAPI text it adds in a fence. The parser kept
  the title, the criteria, the named test, the layer, the size and the dependencies, and dropped the rest, so the
  implementer got neither the text nor the contract. It said it lacked the contract, and still got three paid
  attempts with their reviews. B-170 and B-175 were the same class: a boundary between two blocks whose shape
  nothing checked.
- **Fix:** the [typed-boundaries change](changes/2026-10-24-typed-boundaries/proposal.md): every data boundary of the
  default graph is a contract (spec §2.2); the plan is `ygg.plan/v1`, and each task's `text` and `contract` reach the
  implementer and the task reviewers whole; an implementer that answers `blocked` stops the loop after one attempt.
- **Status:** proved (run 1's ledger and `tasks.md`). Run 1 stays stopped, as the evidence.
- **Fixed:** 2026-10-25, by the change, and folded into the v0 spec:
  - yggdrasil: [yggdrasil#109](https://github.com/ouroboric-dev/yggdrasil/pull/109),
    [yggdrasil#111](https://github.com/ouroboric-dev/yggdrasil/pull/111),
    [yggdrasil#112](https://github.com/ouroboric-dev/yggdrasil/pull/112),
    [yggdrasil#113](https://github.com/ouroboric-dev/yggdrasil/pull/113);
  - gungnir: [gungnir#24](https://github.com/ouroboric-dev/gungnir/pull/24),
    [gungnir#25](https://github.com/ouroboric-dev/gungnir/pull/25),
    [gungnir#26](https://github.com/ouroboric-dev/gungnir/pull/26),
    [gungnir#27](https://github.com/ouroboric-dev/gungnir/pull/27),
    [gungnir#28](https://github.com/ouroboric-dev/gungnir/pull/28);
  - gleipnir: [gleipnir#22](https://github.com/ouroboric-dev/gleipnir/pull/22),
    [gleipnir#23](https://github.com/ouroboric-dev/gleipnir/pull/23),
    [gleipnir#24](https://github.com/ouroboric-dev/gleipnir/pull/24),
    [gleipnir#25](https://github.com/ouroboric-dev/gleipnir/pull/25);
  - jormungandr: [jormungandr#11](https://github.com/ouroboric-dev/jormungandr/pull/11),
    [jormungandr#12](https://github.com/ouroboric-dev/jormungandr/pull/12);
  - havamal: [havamal#7](https://github.com/ouroboric-dev/havamal/pull/7);
  - helheim-go: [helheim-go#15](https://github.com/ouroboric-dev/helheim-go/pull/15),
    [helheim-go#16](https://github.com/ouroboric-dev/helheim-go/pull/16);
  - midgard-react: [midgard-react#23](https://github.com/ouroboric-dev/midgard-react/pull/23);
  - odin: [odin#44](https://github.com/ouroboric-dev/odin/pull/44),
    [odin#45](https://github.com/ouroboric-dev/odin/pull/45), [odin#46](https://github.com/ouroboric-dev/odin/pull/46);
  - voluspa: [voluspa#5](https://github.com/ouroboric-dev/voluspa/pull/5),
    [voluspa#6](https://github.com/ouroboric-dev/voluspa/pull/6),
    [voluspa#7](https://github.com/ouroboric-dev/voluspa/pull/7) (#6 was stacked on #5 and reached `main` with it);
  - ouroboric: [ouroboric#83](https://github.com/ouroboric-dev/ouroboric/pull/83),
    [ouroboric#84](https://github.com/ouroboric-dev/ouroboric/pull/84),
    [ouroboric#85](https://github.com/ouroboric-dev/ouroboric/pull/85),
    [ouroboric#86](https://github.com/ouroboric-dev/ouroboric/pull/86).

### B-178: task sizes were the planner's guess, and nothing measured them

- **Where:** the plan's `size` (S, M, L), which the readiness check reads; nothing compared it with the work.
- **Problem:** run 1's t001 was planned as "M" (100 to 400 changed lines) and changed 797 lines, 665 without the
  generated code. A size that is never measured cannot be judged.
- **Fix:** the experiment record (spec §10.2) holds each task's estimated size beside the lines it added, split into
  hand-written, tests and generated.
- **Status:** proved (run 1's t001).
- **Fixed:** 2026-10-25, by the typed-boundaries change: [odin#45](https://github.com/ouroboric-dev/odin/pull/45).

### B-112: the conformance reviewer's prompt still forbids prose before its JSON

- **Where:** `voluspa/software/prompts/conformance.md:41`, `gungnir/schema` (`ParseConformance`).
- **Problem:** B-105 relaxed the framing of a reviewer's report. The design-conformance reviewer's answer is read by
  `ParseConformance`, which is still strict, so the same model habit (a sentence before the JSON) would stop a run
  there.
- **Fix:** give `ParseConformance` the same framing as `ParseReport` and change the prompt. A change proposal first.
- **Status:** reasoned.
- **Closed:** 2026-10-25, by the typed-boundaries change (B-176): odin no longer calls `ParseConformance` (still in
  gungnir `schema/event.go:68` at `973a971`). The conformance review returns `ygg.conformance/v1` through the output
  channel (spec §5), with one repair round, so no framing of prose is read
  ([voluspa#5](https://github.com/ouroboric-dev/voluspa/pull/5),
  [odin#44](https://github.com/ouroboric-dev/odin/pull/44)).

### B-175: the report parser took JSON quoted in a reviewer's prose for a second document

- **Where:** `gungnir/schema/event.go` (`lastDocument`, `containsDocument`), at gungnir `2003fb2`.
- **Problem:** run 1 again (`20261023-223817-fe933b`) stopped at t001 with `reviewer-unreadable`, twice, on a correct
  report: the spec-compliance reviewer checked every criterion and ended with `{"findings": []}`, but its prose
  quoted the health route's body, `{"status":"ok"}`, and any complete JSON object in the prose counted as a second
  document. A fenced snippet in the prose failed the same way ("more than one code fence").
- **Fix:** only a JSON object with the expected top-level key (`findings`, or `disputes`) counts as a second document;
  the last fence is the document and earlier fences are prose (the founder's decision, 2026-10-24).
- **Status:** proved: both refused answers fail on the old parser and parse with the new one; the first run's
  malformed answers are still refused.
- **Fixed:** 2026-10-24, [gungnir#22](https://github.com/ouroboric-dev/gungnir/pull/22) and
  [odin#42](https://github.com/ouroboric-dev/odin/pull/42) (the pin); spec §4.6 clarified.

### B-171: the proof-runs runbook names the gate files wrongly

- **Where:** `docs/3-using/operations/proof-runs.md:170` names `gates/design-1.md` and `spec-1.md`.
- **Problem:** Odin writes `gates/design-gate-1.md`, `spec-gate-1.md` and so on (run 1, 2026-10-23).
- **Fix:** name `<gate>-<n>.md` (`design-gate-1.md`, `spec-gate-1.md`).
- **Status:** seen in run 1.
- **Fixed:** 2026-10-24, in the review-diff change's fold (T03).

### B-170: the task reviewers never see the task's diff

- **Where:** `voluspa/software/prompts/reviewer-spec.md`, `reviewer-simplicity.md:6` and `reviewer-quality.md:8`
  point to `git diff $(git merge-base HEAD main) HEAD`. Read-only sessions have no shell
  (`gleipnir/opencode/opencode.go:139-140`, `gleipnir/claudecode/claudecode.go:72-73`), and Odin's review prompt
  holds no diff (`odin/internal/engine/loop.go:215-238`).
- **Problem:** a reviewer reads the whole leaf to find the change. In run 1 (`20261023-205334-ce5329`), t001 changed
  8 files (+314/-12). Its spec-compliance reviewer made 41 reads in its 20 turns, the template included, and ran out
  before its verdict, twice. Its answers broke the report schema (`reviewer-unreadable`), and the run stopped.
- **Fix:** the [reviewers-see-the-diff change](changes/2026-10-23-reviewers-see-the-diff/proposal.md): Odin puts the
  task's diff, from the loop's base commit, in each task reviewer's prompt.
- **Status:** proved (run 1's ledger and transcripts); the founder chose the fix on 2026-10-23.
- **Fixed:** 2026-10-24, by the change: [odin#41](https://github.com/ouroboric-dev/odin/pull/41) (the loop's base and
  "The change") and [voluspa#4](https://github.com/ouroboric-dev/voluspa/pull/4) (the prompts read it).

### B-117: the web leaf's `run.sh` serves on loopback only

- **Where:** `midgard-react` (`templates/web/run.sh`).
- **Problem:** `run.sh` starts `vite preview` with `--host 127.0.0.1`, and vite preview's host check allows only
  `localhost` and `127.0.0.1`. A grader that reaches the leaf by another name, or from outside the container's
  loopback, is refused. Not tested.
- **Fix:** make the host configurable (`HOST`, default loopback) and check what the grader's request uses.
- **Status:** reasoned.
- **Still open:** whether the grader reaches the leaf waits for question 10 of the Phase 6 plan (B-140).
- **Fixed:** 2026-10-23 by the [gallery-runtime change](changes/2026-10-22-gallery-runtime/): the web leaf reads `HOST` (`run.sh` and the release), and the product start sets `HOST=0.0.0.0` for port 3000 alone ([midgard-react#21](https://github.com/ouroboric-dev/midgard-react/pull/21), [helheim-go#14](https://github.com/ouroboric-dev/helheim-go/pull/14) for the API, [niflheim-local#2](https://github.com/ouroboric-dev/niflheim-local/pull/2) for the product start). Whether the real grader reaches it is the founder's smoke (T30): the runtime smoke passed on the real engine, its listener check among the checks.

### B-118: a leaf's dependencies do not reach the grader

- **Where:** the task image (Phase 6), `helheim-go` and `midgard-react` (`run.sh`).
- **Problem:** the grader has no network. The Go leaf builds with `GOPROXY=off`, so its `pgx` modules must be in the
  module cache. The web leaf needs `node_modules`, installed by `init.sh`. Nothing yet puts either into the image
  the grader runs.
- **Seen on 2026-10-22:** the grader's export refuses anything that is not a regular file, so a `node_modules` with
  `.bin` symlinks fails; the grade smoke installs with `npm ci --no-bin-links` and commits `node_modules`. Files the
  grader's container creates belong to a subuid (B-139).
- **Fix:** decide how they arrive: a baked image, or a vendored folder. A Phase 6 question for the task's image.
- **Status:** requirement.
- **Still open:** it is part of question 10 of the Phase 6 plan (B-140), to be answered after v0-H19.
- **Fixed:** 2026-10-23 by the [gallery-runtime change](changes/2026-10-22-gallery-runtime/): the services come with the 4.1.0 image ([mimir#7](https://github.com/ouroboric-dev/mimir/pull/7)), and the leaves arrive as a release that Odin builds at export, in the acceptance sandbox, with nothing committed ([odin#39](https://github.com/ouroboric-dev/odin/pull/39); each realm's `release.sh`: [midgard-react#21](https://github.com/ouroboric-dev/midgard-react/pull/21), [helheim-go#14](https://github.com/ouroboric-dev/helheim-go/pull/14)). The grade smoke's workaround (committing `node_modules`) stays in the smoke only.

### B-140: the brief's runtime and the realms' do not fit

- **Where:** `mimir/client-gallery-lite` (`instruction.md` §6, `environment/Dockerfile`), `helheim-go/pack.yaml`, `midgard-react`, `B-117`, `B-118`, `B-078`.
- **Problem:** the frozen brief asks for one self-contained machine: `/app/start.sh` starts the whole product on port 3000 on all interfaces, with no outside services. The web realm builds a React leaf and a Go API leaf with Postgres and SeaweedFS, and the web leaf serves on `127.0.0.1` only. The grader image holds Playwright, Node and Python, no Postgres and no SeaweedFS, and the grader has no network. A product built as the realms' design says cannot start in the grader. No real-agent run of the `software` graph has planned this brief yet.
- **Fix:** decide question 10 of the [Phase 6 plan](plans/2026-10-22-yggdrasil-v0-phase-6/tasks.md) after v0-H19, which shows what the planner designs. A: bake Postgres and SeaweedFS into a new task version of the image and have the factory write a root `start.sh`. B: give the realms a single-machine flavor (SQLite and files on disk, one process). C: tell the planner by the brief only, and let the realms' docs yield.
- **Status:** reasoned (read together; not run). B-116, B-117 and B-118 keep their second halves behind this question.
- **Decided:** question 10 is answered: option A (the founder, 2026-10-22), in the [gallery-runtime change](changes/2026-10-22-gallery-runtime/), whose questions the founder answered on 2026-10-23. It is fixed: the change's tasks merged on 2026-10-23 (see Fixed below).
- **Fixed:** 2026-10-23: option A, by the [gallery-runtime change](changes/2026-10-22-gallery-runtime/). The runtime realm [niflheim-local#1](https://github.com/ouroboric-dev/niflheim-local/pull/1) and [niflheim-local#2](https://github.com/ouroboric-dev/niflheim-local/pull/2) (services, product start); needs and the runtime pin [gungnir#21](https://github.com/ouroboric-dev/gungnir/pull/21); the run joins the runtime realm and `init` writes the start [odin#38](https://github.com/ouroboric-dev/odin/pull/38); the release in the export [odin#39](https://github.com/ouroboric-dev/odin/pull/39) and the real-realm fixtures [odin#40](https://github.com/ouroboric-dev/odin/pull/40); the realms [helheim-go#14](https://github.com/ouroboric-dev/helheim-go/pull/14), [midgard-react#21](https://github.com/ouroboric-dev/midgard-react/pull/21), [midgard-react#22](https://github.com/ouroboric-dev/midgard-react/pull/22) and the prompts [voluspa#3](https://github.com/ouroboric-dev/voluspa/pull/3); the 4.1.0 image [mimir#7](https://github.com/ouroboric-dev/mimir/pull/7); the smoke and the services check [ouroboric#79](https://github.com/ouroboric-dev/ouroboric/pull/79) ([ouroboric#80](https://github.com/ouroboric-dev/ouroboric/pull/80) fixed a SIGPIPE the smoke found). The founder's smoke on the real engine (T30, 2026-10-23) passed. Go 1.26.10 for GO-2026-6809, a founder-approved exception to RR-13's two weeks (2026-10-23; helheim-go#14, midgard-react#22).

### B-158: the realms pin the stack's services, and the grader image copies them

- **Where:** `helheim-go/pack.yaml` (`services:`), `odin/internal/run/prepare.go` (the union of the services of every realm a run uses), `mimir/client-gallery-lite` `environment/Dockerfile` (4.1.0). The fix is the gallery-runtime change's ([change](changes/2026-10-22-gallery-runtime/)) T02, T03, T11 and T12 (`niflheim-local`), T05 and T06 (`gungnir`), T07 to T09 (`odin`), T14 (`helheim-go`), T21 (`mimir`) and T27 (the services check).
- **Problem:** `helheim-go/pack.yaml` declares `postgres` (`docker.io/library/postgres:17.10-bookworm@sha256:…`) and `seaweedfs` (`chrislusf/seaweedfs:4.45@sha256:…`). Odin starts them by compose beside the leaf's sandbox (spec §9.3, "Development (in the sandbox)" column). They are test fixtures for the API's checks (integration, authz) and the acceptance run, not deployment infrastructure. So a language recipe ("a Go API") pins a database and a store and their versions, and a Helheim Go service on another store would have to fight the pack. The gallery-runtime change (option A of question 10) bakes the same services into the grader image, so one fact lives in two places. [yggdrasil#99](https://github.com/ouroboric-dev/yggdrasil/pull/99) (Postgres 18) had to move the realm and the image together, and the change needs a rule that their major versions match. Real infrastructure belongs to Niflheim (deploy, cloud, operations; change realm-leaf-naming), which is not built. [B-078](#b-078-the-graders-app-needs-a-startsh-that-a-real-project-does-not-yet-provide) (no infra realm writes the root `start.sh`) is the same gap, and question 2 of the gallery-runtime change first assumed `midgard-react` owns the root `start.sh` only for that reason, until the founder chose Niflheim (2026-10-23). See also [B-140](#b-140-the-briefs-runtime-and-the-realms-do-not-fit).
- **Fix:** the founder chose (a) on 2026-10-23 (see Status). Candidates: (a) a minimal Niflheim realm that owns the service versions (the sandbox containers and the grader image's baked services) and the root `start.sh`, with `helheim-go` declaring needs ("a Postgres-compatible database, an S3 API") instead of images; (b) services declared on the project (the plan or the graph pack) rather than in a realm.
- **Status:** decided 2026-10-23 by the founder, before run 1, replacing the decision of 2026-10-22 (keep it for run 1): candidate (a). A new runtime realm, `niflheim-local`, owns the services (Postgres 18, SeaweedFS 4.45) and the root `start.sh`; the build realms declare `needs` instead of images; the grader image follows Niflheim's versions. Closed by the gallery-runtime change, which has landed (see Fixed below).
- **Fixed:** 2026-10-23, by the founder's decision of candidate (a), before run 1: `niflheim-local` owns the services and the product start ([niflheim-local#2](https://github.com/ouroboric-dev/niflheim-local/pull/2)), `gungnir` holds `needs`, `provides` and the runtime pin ([gungnir#21](https://github.com/ouroboric-dev/gungnir/pull/21)), `odin` resolves needs and starts the services ([odin#38](https://github.com/ouroboric-dev/odin/pull/38)), `helheim-go` declares needs ([helheim-go#14](https://github.com/ouroboric-dev/helheim-go/pull/14)), and `check-repos.sh --check services` keeps the grader image on the same versions ([ouroboric#79](https://github.com/ouroboric-dev/ouroboric/pull/79)). Follow-ups are B-159 to B-166.

### B-134: the sample suite and the hidden suite do not print the keyed score line

- **Where:** the sample suites (`bench/harbor/tests/`; the smoke task's public suite,
  `mimir/smoke-notes/sample-suite/tests/test.sh`), the hidden suite (the founder's, in `huldra`).
- **Problem:** since odin#32, `ygg grade` takes the scores from one line on the suite's stdout,
  `ygg-results/v1 $YGG_SCORE_KEY <report>`, and fails closed ("the suite printed no scores") without it. Every suite
  still writes `results.json`. Until mimir's public sample suite prints the line, every real-agent smoke built
  from odin main fails at grading (`ygg-smoke-real.sh`); the 2026-10-22 smokes were built from odin 4bbaf9a instead.
- **Fix:** each suite prints the line once (Playwright report on one line, `jq -c`), starts the app with `env -i`
  and keeps the app's output out of stdout. The hidden suite is the founder's to change. A real `ygg grade` on a
  real engine then settles two open points: whether the app can reach the suite's stdout when the suite runs as
  root, and how Playwright's report shares stdout with the tests' output.
- **Status:** proved (the smoke below).
- **Fixed:** 2026-10-22: the public sample suite in [mimir#5](https://github.com/ouroboric-dev/mimir/pull/5), the
  hidden suite's v2 in `huldra` (the founder's; it prints the line, and its `manifest.json` was missing for both v1
  and v2, so one was generated and checked with odin's own task loader), and the task's `suite = "v2"` in
  [mimir#6](https://github.com/ouroboric-dev/mimir/pull/6). v1's `test.sh` was also changed in place. The real
  smoke (`scripts/ygg-smoke-grade.sh`, [ouroboric#74](https://github.com/ouroboric-dev/ouroboric/pull/74),
  [#75](https://github.com/ouroboric-dev/ouroboric/pull/75), [#76](https://github.com/ouroboric-dev/ouroboric/pull/76))
  settled both open points on a real engine: the app's output stayed out of stdout, and the report shared stdout
  cleanly with the tests. Result: the reference product scores 29/29 (reward 1), an empty product 0/29, a second
  `ygg grade` of the same run works, and no grader container is left. It graded a hand-written reference, not a
  product a factory built; that is Phase 6.

### B-138: a sandbox's teardown leaves its compose pod behind

- **Where:** `gleipnir/sandbox/driver.go` (`Down`), `odin/internal/cli/doctor.go`.
- **Problem:** reported on 2026-10-22 from the user's Podman engine: every sandbox's teardown removes its
  containers but not the compose pod, so the engine held empty pods named `pod_ygg<run id><leaf><hash>`
  (status Created, no containers). The first report said 108; the engine was found holding 1. They do no harm, but they accumulate. `ygg
  doctor` counts containers only, so it reports "sandboxes: 0". `podman pod prune -f` leaves them, because a pod in
  state Created does not count as stopped; `podman pod rm` removes them.
- **Fix:** `Down` also runs `podman pod rm` for the run's pod (by the run's label or name), and `ygg doctor` lists
  leftover pods. Test: after `Down` no pod of the run is left.
- **Status:** proved (the pod was seen on the engine).
- **Fixed:** 2026-10-22: [gleipnir#20](https://github.com/ouroboric-dev/gleipnir/pull/20) (`Down` removes
  `pod_<project>`, without force) and [odin#34](https://github.com/ouroboric-dev/odin/pull/34) (`ygg doctor` removes
  the pods of unlocked runs and warns when it cannot). Not yet observed: that a normal run now leaves no pod; the
  next real run settles it.

### B-139: grading a product a second time fails on files the container owned

- **Where:** `gleipnir/sandbox/grade.go`.
- **Problem:** found by the 2026-10-22 smoke. The grader runs as root in a rootless container, so the files it
  creates in the product copy (and `/logs/verifier`) belong to a subuid on the host. The next `ygg grade` of the
  same run failed to clean the copy (`unlinkat …/.gitmodules: permission denied`).
- **Fix:** the grade command gives `/app` and `/logs/verifier` back to the container's root before it exits, and
  the same for a killed grade's copy. Test: grade twice.
- **Status:** proved.
- **Fixed:** 2026-10-22: [gleipnir#21](https://github.com/ouroboric-dev/gleipnir/pull/21), pinned by
  [odin#35](https://github.com/ouroboric-dev/odin/pull/35).

### B-141: the dollar caps counted a subscription's estimate

- **Where:** `gungnir/schema/factory.go` (`Cap.Reached`, about line 103), `gungnir/agent.go` (`Usage.BilledUSD`),
  `odin/internal/engine/session.go` (`billed()`, about line 270).
- **Problem:** `Cap.Reached` counted every session's cost figure whenever any role paid per token. A config with Claude Code on the subscription and OpenCode on OpenRouter would stop at the $5 cap on the subscription's estimate long before the paid reviewer spent a dollar (the Phase 6 plan's decision 4 puts a Sonnet session at about $0.03 a turn at API prices).
- **Fix:** `Usage.BilledUSD` holds the part that was billed, and the caps count that. The engine bills only a paid adapter's sessions. A journal from before the change has no billed figure, so the first day's total undercounts its earlier lines. The caps are per day and per run.
- **Status:** proved.
- **Fixed:** 2026-10-23: `Usage.BilledUSD` in [gungnir#20](https://github.com/ouroboric-dev/gungnir/pull/20) (v0-T288, merged), and the engine
  sets it in [odin#36](https://github.com/ouroboric-dev/odin/pull/36) (v0-T289, merged).

### B-114: an ignored dispute has no ledger event of its own

- **Where:** `gungnir` (the event list), `odin` (`Record`).
- **Problem:** a dispute that cannot be used is written as a `loop_attempt` event whose result begins with
  `dispute ignored:`. `ygg metrics` cannot count them without parsing text.
- **Fix:** a `dispute_ignored` event in gungnir.
- **Status:** proved (odin#25).
- **Fixed:** 2026-10-23: `gungnir.EventDisputeIgnored` (`dispute_ignored`) in
  [gungnir#20](https://github.com/ouroboric-dev/gungnir/pull/20) (v0-T270, merged), and the engine writes it in
  [odin#36](https://github.com/ouroboric-dev/odin/pull/36) (v0-T272, merged). `ygg metrics` counts
  the event.

### B-115: `ygg report` must show overruled findings

- **Where:** Phase 6 (`ygg report`), `odin` (`ygg status` shows them today).
- **Problem:** an overruled finding is the implementer's word, backed by one test. A reader of the run report must
  see both sides and the check run, or a weak test could hide a real fault.
- **Fix:** list every overruled finding in `ygg report` with the reviewer's claim, the implementer's evidence and the
  check proof.
- **Status:** reasoned.
- **Fixed:** 2026-10-23: `ygg report` lists every overruled finding with both sides and the check proof, in
  [odin#36](https://github.com/ouroboric-dev/odin/pull/36) (v0-T281, merged).

### B-083: the realm folder is hashed into a run, so editing a realm mid-run breaks `ygg grade`

- **Where:** `odin/internal/realm`, `odin/internal/engine/grade.go`.
- **Problem:** `ygg grade` checks the realm hash the run recorded. A fix to a realm between the run and the grade
  refuses the grade.
- **Fix:** say so in the refusal, or let `grade` accept a realm whose changes do not touch the grader's inputs.
- **Status:** proved (v0-T262's smoke).
- **Fixed:** 2026-10-22, with the clearer refusal and not the wider acceptance: [odin#33](https://github.com/ouroboric-dev/odin/pull/33).
  The refusal shows the hash the run began with and the one the realm has now, and says that putting the realm back
  lets the run resume and be graded.

### B-091: the protected-path guard trusts its environment

- **Where:** the `:(glob)` entries of `devcontainer/checks/protected-common` and the `git diff`, `git ls-files`
  calls in `helheim-go/devcontainer/checks/go-static.sh` (lines 61 to 68) and
  `midgard-react/devcontainer/checks/web-protected.sh` (lines 51 to 58).
- **Problem:** with `GIT_LITERAL_PATHSPECS=1` in the rung's environment, git reads `:(glob)**/.yamllint` as a
  literal name, so the match-anywhere names stop matching and a change to them passes.
- **Why it matters:** fine while the factory, not the agent, sets the rung's environment. It stops being fine if a
  task can set a variable that the rung inherits.
- **Fix:** the scripts set `GIT_LITERAL_PATHSPECS=0` (or `unset` it, and `GIT_GLOB_PATHSPECS`,
  `GIT_NOGLOB_PATHSPECS`, `GIT_ICASE_PATHSPECS`) before the git calls. Test: run a rung with the variable set.
- **Status:** reasoned.
- **Fixed:** 2026-10-22: [helheim-go#13](https://github.com/ouroboric-dev/helheim-go/pull/13) and
  [midgard-react#20](https://github.com/ouroboric-dev/midgard-react/pull/20). The scripts unset the four git pathspec
  variables before the git calls (`protected-common` is untouched). midgard-react's `web-tdd.sh` had the same
  problem and got the same fix.

### B-093: the TDD and contract rungs find the task's base with a plain `main`

Small, and worth doing soon: one word in each script, and one test per rung.

- **Where:** helheim-go `devcontainer/checks/go-tdd.sh` (line 22), `go-contract.sh` (line 12) and `sqlc-owned.sh`
  (line 11, which also ends in `|| exit 0`); midgard-react `devcontainer/checks/web-tdd.sh` (line 12) and
  `web-contract.sh` (line 23), and the text `git diff $(git merge-base HEAD main) HEAD` in midgard-react's
  `prompts/reviewer-spec.md` (line 9), `reviewer-quality.md` (line 8) and `reviewer-simplicity.md` (line 6).
- **Problem:** with both a branch and a tag named `main` (a task can create the tag), `git merge-base HEAD main`
  resolves the tag, so these rungs see no change, while the protected step reads `refs/heads/main` and passes.
- **Fix:** `refs/heads/main` in each script and prompt, with a test per rung (a tag `main` on the task's HEAD must
  not hide its change).
- **Status:** reasoned (the re-review found it, and git resolves tags before branches).
- **Fixed:** 2026-10-22: [helheim-go#13](https://github.com/ouroboric-dev/helheim-go/pull/13) and
  [midgard-react#20](https://github.com/ouroboric-dev/midgard-react/pull/20), `refs/heads/main` in every rung, one
  test per rung. The reviewer prompts named here left midgard-react for Voluspa (#17), so they needed nothing.

### B-109: the repair path of a loop is not proved with a cheap reviewer

- **Where:** the real-agent smoke (`scripts/ygg-smoke-real.sh`), the smoke pack.
- **Problem:** the passing smoke never used the repair path. The reviewer found nothing, so the implementer was not
  sent back. Planted-fault tests show that Qwen3.8 27B reports a real fault. They do not show that the implementer
  fixes it and that the reviewer then closes the finding.
- **Fix:** a smoke variant whose brief makes the implementer likely to make one mistake, or a run that starts from the
  planted-fault leaf, with the pass condition "one finding raised, fixed, and closed". Report it in the journal
  entry.
- **Status:** requirement.
- **Tooling:** ready in [ouroboric#68](https://github.com/ouroboric-dev/ouroboric/pull/68): `ygg-smoke-real.sh --from-leaf LEAF`
  starts the leaf from a planted-fault leaf, and `scripts/ygg-repair-path.sh LEDGER` says "finding raised, fixed,
  closed" or names the missing step (the smoke prints it for a `--from-leaf` run). The founder's paid run is next
  (default leaf P3; P4 once the reviewer bench shows Qwen catches it).
- **Fixed:** 2026-10-22: [ouroboric#68](https://github.com/ouroboric-dev/ouroboric/pull/68),
  [#71](https://github.com/ouroboric-dev/ouroboric/pull/71) and [#72](https://github.com/ouroboric-dev/ouroboric/pull/72).
  From P3 and from P4 with the whole brief, the Sonnet implementer fixed the fault itself in attempt 1, so nothing was
  raised. With a note that narrows its task (`--brief-note`, graded against a derived task version), run
  20261021-231003-db15c7: Qwen raised `cross-user-note-delete` in attempt 1, Sonnet fixed it in attempt 2, Qwen closed
  it; reward 1.0 on smoke-notes 1.0.1000, $0.0996. The journal entry `2026-10-20-choosing-the-reviewer-model` has the
  four runs.

### B-110: Qwen as the implementer is not tried

- **Where:** `factory.real.example.yaml`, the OpenCode adapter with write permissions.
- **Problem:** the implementer is Claude Code on the founder's subscription, which costs nothing per run. A
  factory without that subscription needs an implementer on a per-token model. `qwen3.8-27b` costs about 1 cent
  for a reviewer session, and is the model the founder runs locally. Nobody has measured it as an implementer.
- **Fix:** run the grader smoke with the implementer on `qwen/qwen3.8-27b` through OpenCode, and compare the
  reward, the turns, the time and the cost with the Sonnet run. Change one role at a time.
- **Status:** requirement.
- **Tooling:** ready in [ouroboric#68](https://github.com/ouroboric-dev/ouroboric/pull/68): `ygg-smoke-real.sh --implementer
  opencode:openrouter/qwen/qwen3.8-27b` rewrites the implementer line of the run's copied `factory.yaml`. No odin or
  gleipnir change was needed: a session that is not read-only gets `--auto` and no deny list, with strict privacy.
  The founder's paid run is next; it may meet the run's 400k-token cap.
- **Fixed:** 2026-10-22, measured: run 20261021-225348-f4bd10 (`--implementer opencode:openrouter/qwen/qwen3.8-27b`,
  built from odin 4bbaf9a). Reward 0.5 (3 of 6 fail-to-pass) against 1.0 for Sonnet; 11 turns, 283 s, about $0.06.
  The product (Python) had no labelled sign-up field on `/` and answered 501 for a delete without a session, and the
  Qwen reviewer reported nothing (B-136). One run per cell, so the 0.5 against 1.0 is thin.

### B-084: the decisions parked in odin#18, decided by the founder on 2026-10-20

- **Where:** `odin/internal/deps`, `odin/internal/gate`, `odin/internal/engine/grade.go`.
- **Decided, one line each:**
  - `ygg deps bump` without a `sandbox:` section runs on the host with the full network and the operator's uid.
    **Decision:** refuse (exit 2) unless `--host` is given.
  - A contract split across files, or behind a symlink, passes the `pointer-contract` gate unseen. **Decision:**
    escalate on a changed YAML or JSON under a listed contract's folder, and on a mode-120000 file there.
  - The graded app can overwrite `results.json`. **Decision:** the grader reads the scores from the suite's stdout,
    and the app has no path to forge it.
  - Treat every path variable as a resource id: done in [odin#18](https://github.com/ouroboric-dev/odin/pull/18) (the
    founder asked for it).
- **Next:** the first and the third change behavior the spec states, so each goes through a
  [change proposal](changes/README.md) before the code. The second changes the plan's decision 15 ("acceptance tests
  catch the rest"); say so in its proposal.
- **Status:** decided.
- **Fixed:** 2026-10-22, by three change proposals ([deps bump](changes/2026-10-21-deps-bump-needs-a-sandbox/proposal.md),
  [contract folder](changes/2026-10-21-contract-folder-escalation/proposal.md),
  [grader scores](changes/2026-10-21-grader-scores-from-stdout/proposal.md)):
  [odin#31](https://github.com/ouroboric-dev/odin/pull/31), [odin#30](https://github.com/ouroboric-dev/odin/pull/30),
  [gleipnir#19](https://github.com/ouroboric-dev/gleipnir/pull/19) and [odin#32](https://github.com/ouroboric-dev/odin/pull/32).
  The backlog's "plan decision 15" is a wrong label: the text is in spec §8.2 and the §18 row "Contract-change
  stops", which the contract-folder change amends. The grader fix needs the suites to change first (B-134). The
  bump's closing line (the follow-up from odin#29) is in odin#31.

### B-073: `.factory/runs/` is untracked but not ignored in a project

- **Where:** the umbrella template (`odin/internal/engine/init.go`, the files `ygg init` writes).
- **Problem:** the run folder shows in `git status` of the project. Compare B-001.
- **Fix:** the umbrella template writes `.factory/` into `.gitignore`. Test: after `ygg init`, `git check-ignore .factory/runs` succeeds.
- **Status:** proved (v0-T262's smoke).
- **Fixed:** 2026-10-21: [odin#29](https://github.com/ouroboric-dev/odin/pull/29). `ygg init` writes `.factory/` into the
  umbrella's `.gitignore` (once) and commits it with a pathspec. It refuses an uncommitted or untracked `.gitignore`,
  as `pinGraph` refuses an uncommitted `umbrella.yaml`. Minors left: B-124.

### B-074: `ygg doctor` and `ygg status` do not list `.factory/deps/` or leftover bump sandboxes

- **Where:** `odin/internal/cli/doctor.go`, `odin/internal/deps`.
- **Problem:** a bump killed halfway leaves a ledger and a sandbox that nothing reports. A bump that stopped
  before it restored the leaf leaves the leaf changed, and `doctor` says nothing.
- **Fix:** both commands list an unfinished bump ledger and the containers of a bump sandbox, and say what to run.
- **Status:** reasoned.
- **Fixed:** 2026-10-21: [odin#29](https://github.com/ouroboric-dev/odin/pull/29). `deps.FindUnfinished` finds a bump whose
  last `deps_bump` line has no verdict. `ygg doctor` stops the bump's leftover containers, then runs the leaf guard,
  and only then offers `git -C <product> diff`; it offers no git when the guard fails or a container could not be
  listed or stopped. `ygg status` lists the bump and its containers and points to `ygg doctor`. Each finding names the
  folder to remove. A round-trip test pins the started line that `FindUnfinished` reads. Left: B-121 to B-123, B-125
  to B-127; a closing line on a cancelled bump goes with B-084.

### B-108: the reviewer bake-off scripts are in a scratch folder

- **Where:** a session's scratchpad (`bake.sh`, the planted-fault leaves, the scorer); to move to
  `ouroboric/scripts`.
- **Problem:** the scripts that compared five reviewer models, and the three planted-fault leaves, were written for
  one session and a restart of the PC deleted part of them. The next model change needs the same bench. It is
  reusable tooling.
- **Fix:** move them to `ouroboric/scripts` as one script with a test and a pull request. It takes a model, a leaf
  (a folder), the number of sessions and a pattern for the fault, and prints the table of the journal entry: valid
  reports, findings, tokens, cost. Add a planted fault that needs reading two files (one user reaching another's
  notes).
- **Status:** requirement.
- **Fixed:** 2026-10-21: [ouroboric#68](https://github.com/ouroboric-dev/ouroboric/pull/68). `scripts/ygg-reviewer-bench.sh` (and
  its scorer `ygg-reviewer-bench.py`) runs N OpenCode reviewer sessions on a leaf, each on a fresh copy, under
  `env -i` with its own config and data folders, with the smoke reviewer's prompt and the adapter's settings, and
  prints the journal's table. The leaves P0 to P3 and a new P4 (a delete that ignores the owner; the fault spans two
  files) are in `scripts/testdata/reviewer-bench`. `--dry-run` spends nothing. Left: B-131.

### B-111: the real-agent smoke runs a `ygg` from `PATH` without saying which

- **Where:** `ouroboric/scripts/ygg-smoke-real.sh` (the lines that choose `ygg`).
- **Problem:** the script uses `ygg` from `PATH` when there is one, and builds odin only when there is none. A stale
  binary would run the old code, and the run would give no sign. The smoke of 2026-10-20 built from source, so it
  was safe, but only because `PATH` held no `ygg`.
- **Fix:** print the commit and path of the `ygg` that runs, or always build from `--odin`. Add a test.
- **Status:** reasoned.
- **Fixed:** 2026-10-21: [ouroboric#68](https://github.com/ouroboric-dev/ouroboric/pull/68). The smoke prints the path and
  modified time of the `ygg` that runs, and for a build from `--odin` the odin commit and whether the tree is clean,
  before `ygg doctor` and as the first line of `report.txt`. `--clip` copies the whole report.

### B-072: an unattended run stops at a contract change

- **Where:** `odin/internal/gate` (`Decide`), `odin/internal/engine` (`reachGate`).
- **Problem:** `gate.Decide` returns `Block` for a contract change in unattended mode, and `reachGate` stops the
  run. The `pointer-contract` gate needs a person to say yes, so an unattended run that changes a contract ends there.
- **Fix:** decide with the founder whether unattended mode should escalate to a named person and wait, or end
  `blocked` with a clear line in the report. Test: the chosen behaviour.
- **Status:** proved (the gate tests).
- **Fixed:** 2026-10-21, with no spec change (spec §7.1 and §7.3 already said it): [odin#27](https://github.com/ouroboric-dev/odin/pull/27).
  An unattended run blocks the task whose pointer move changes a contract and goes on; the gate file says so and
  has no approve lines. A gate with no task, and any other mode, still stops.

### B-080: no per-agent token cap

- **Where:** `gungnir` (the factory file's caps), `odin/internal/engine`.
- **Problem:** the caps count the whole run. One agent can spend the run's tokens before the next starts.
- **Fix:** a `max_tokens` per node kind, counted from the usage lines. Needed before v0-H17 runs at scale.
- **Status:** requirement.
- **Fixed:** 2026-10-21, by the [change proposal](changes/2026-10-21-session-token-cap/proposal.md):
  [gungnir#19](https://github.com/ouroboric-dev/gungnir/pull/19),
  [gleipnir#18](https://github.com/ouroboric-dev/gleipnir/pull/18) and
  [odin#28](https://github.com/ouroboric-dev/odin/pull/28). A node (agent, loop, and a loop's reviewers) can set
  `max_tokens`; a session that passes it is stopped and fails with `token-limit`, which costs an attempt. Still
  unverified: how far a session can overshoot (see B-120).

### B-078: the grader's `/app` needs a `start.sh` that a real project does not yet provide

- **Where:** `gleipnir/sandbox/grade.go`, the leaf templates of both realms.
- **Problem:** the grader starts the product with a `start.sh` at the root. The smoke project has one. A real
  project made from a template has none, so `ygg grade` on it fails to start the app.
- **Fix:** the templates ship a `start.sh` and the realms' prompts name it. Decide who writes it for a new leaf.
  Decided 2026-10-21: see the [change proposal](changes/2026-10-21-leaf-run-contract/proposal.md). Each build realm's
  template ships a `run.sh` that starts the leaf on `PORT`, with a readiness item (RR-23). The root `start.sh` belongs
  to the infra realm, later.
- **Status:** reasoned (the first real run is where to see it).
- **Fixed:** 2026-10-21, as far as the realms go, by the [change proposal](changes/2026-10-21-leaf-run-contract/proposal.md): [helheim-go#12](https://github.com/ouroboric-dev/helheim-go/pull/12) and [midgard-react#19](https://github.com/ouroboric-dev/midgard-react/pull/19), with readiness item RR-23. Still open: the root `start.sh` (the infra realm), B-117 and B-118. Decided 2026-10-23 by the founder: the root `start.sh` is the product start of the runtime realm `niflheim-local`, which Odin's `init` writes at the project root (the [gallery-runtime change](changes/2026-10-22-gallery-runtime/), T10 and T12).
- **Fixed:** 2026-10-23 for the rest, by the [gallery-runtime change](changes/2026-10-22-gallery-runtime/): the product start script is `niflheim-local`'s ([niflheim-local#2](https://github.com/ouroboric-dev/niflheim-local/pull/2)) and Odin's `init` writes and commits it at the project root ([odin#38](https://github.com/ouroboric-dev/odin/pull/38)). B-117 and B-118 are fixed in the same change.

### B-106: the reasoning effort is `high` for every OpenCode session

- **Where:** `gleipnir/opencode/opencode.go` (`ConfigJSON`), the role settings in `factory.yaml`.
- **Problem:** gleipnir#16 names `effort: high` on every request, because `deepseek-v4-flash` took its prompt for an
  empty message when no effort was named. The value is the same for every model and every role. A model that thinks
  a lot (GLM 5.3 Flash wrote up to 18.5k tokens in a session) may do better with less, and a model that rejects the
  setting has no way out.
- **Fix:** an optional `reasoning:` setting on a role (`low`, `medium`, `high`, `off`), with `high` as the default.
- **Status:** reasoned.
- **Fixed:** 2026-10-21, by the [change proposal](changes/2026-10-20-role-reasoning/proposal.md):
  [gungnir#18](https://github.com/ouroboric-dev/gungnir/pull/18),
  [gleipnir#17](https://github.com/ouroboric-dev/gleipnir/pull/17) and
  [odin#26](https://github.com/ouroboric-dev/odin/pull/26). Still unverified: whether OpenRouter rejects `low` or
  `medium` for a model that does not support them, and what `off` does on OpenRouter. A small direct model call
  settles both.

### B-104: a loop has no way to settle a disputed finding

- **Where:** `jormungandr` (the loop), `odin/internal/engine/loop.go`.
- **Problem:** one false blocker from a reviewer ends the run. In run 20261020-190818-5b02ff the reviewer said
  `findIndex` is not a JavaScript method. The implementer showed with `curl` that it works, and changed nothing. The
  reviewer repeated the claim in its next two sessions, and the run stopped at `attempts-exhausted` (exit 3). Nothing
  checks who is right.
- **Fix:** decide between a second reviewer that must agree, a reviewer that must show proof for a blocker (as a
  `fixed` finding already must), or a founder gate on a finding the implementer disputes. It changes the loop's
  contract, so it needs a [change proposal](changes/README.md).
- **Status:** proved (the run's ledger).
- **Fixed:** 2026-10-20, by the [change proposal](changes/2026-10-20-disputed-findings/proposal.md):
  [gungnir#17](https://github.com/ouroboric-dev/gungnir/pull/17),
  [jormungandr#10](https://github.com/ouroboric-dev/jormungandr/pull/10) and
  [odin#25](https://github.com/ouroboric-dev/odin/pull/25). An implementer disputes a finding with a check and a
  test id. A dispute that holds overrules the finding. One no check can settle stops the run with
  `finding-disputed`.

### B-105: `ParseReport` refuses an answer with prose around the JSON

- **Where:** `gungnir/schema/event.go` (`ParseReport`), the reviewer prompt's last paragraph.
- **Problem:** the report must be one JSON document, alone or in one code fence. `deepseek-v4-flash` wrote a sentence
  before the fence in the smoke run (and in 2 of 8 bake-off sessions), and the engine treated it as unreadable. A
  strict parser is a safe default, but every unreadable answer costs a try, and two in a row stop the run.
- **Fix:** decide. Accept the last JSON document or fence in the answer and ignore the text before it, or keep it
  strict and rely on the second try. Accepting more is a change to the report format the spec states, so it needs a
  change proposal.
- **Status:** proved (the smoke ledger and the bake-off files).
- **Fixed:** 2026-10-20, by the [change proposal](changes/2026-10-20-report-framing/proposal.md):
  [gungnir#16](https://github.com/ouroboric-dev/gungnir/pull/16) and
  [jormungandr#9](https://github.com/ouroboric-dev/jormungandr/pull/9). Prose before the report is ignored; the
  report must be last.

### B-107: a model that OpenRouter reports no cost for counts as zero dollars

- **Where:** `gleipnir/opencode` (the cost of a session), `odin` `doctor` and the budget meter.
- **Problem:** the Claude Haiku 5.5 and Sonnet 5.5 sessions of the bake-off came back from OpenRouter with `cost: 0`
  on every step. A reviewer on such a model would add nothing to the dollar caps (`per_run.usd`, `per_day.usd`), while
  its tokens count. The role's `Price` setting is the way out, and nothing says to set it.
- **Fix:** a session with tokens and a cost of 0 and no `Price` is an error or a `doctor` warning, so the caps are
  never silently weaker than they look.
- **Fixed:** the refusal half already stood in gleipnir (`opencode.go` fails a session with tokens, cost 0 and no
  `Price`, naming `roles.<role>.price`). [odin#24](https://github.com/ouroboric-dev/odin/pull/24) adds the missing
  early notice: `ygg doctor` warns of an OpenCode role on `openrouter/anthropic/*` with no price. Test: a role
  table with one unpriced Claude role gives one warning.
- **Status:** proved (the step files and the test).

### B-071: `Advance` has no default case, so an unknown node kind passes silently

- **Where:** `odin/internal/engine` (`Advance`).
- **Problem:** a graph node of a kind the engine does not know is skipped as if it had passed.
- **Fix:** a `default` case that stops the run with `bad_manifest`. Test: a graph with a made-up kind stops.
- **Fixed** in [odin#20](https://github.com/ouroboric-dev/odin/pull/20): a `default` case fails the node as
  `bad_manifest`, with a `node_failed` event. Test: a graded run whose last node has a made-up kind stops `failed`.
- **Status:** proved (the reading of `Advance`).

### B-097: the plan's H02 and H03 steps omitted three things

- **Where:** the voluspa plan's H02 and H03 steps; `docs/3-using/operations/README.md`.
- **Problem:** found while running them on 2026-10-19. The steps did not say:
  - that `--build` is needed the first time, and when the images are gone;
  - that an unattended content run stops at `version-t1-contract-gate` (B-072) and needs an approve;
  - that the approve and resume steps must run under `ygg-engine.sh`.
- **Fixed** in the voluspa change's pull request (the T017 branch): the runbook says all three, in "Name a graph".
  Its approve and resume commands carry `--project <project>`, and work without `ygg` on `PATH`.
- **Status:** proved.

### The Phase 5b notes that Phase 5c closed

- **Rung 7 and the isolated grader** (5b "Not here"): `gungnir` schemas and events (v0-T245),
  `gleipnir` `Grade` (v0-T246), `odin` `ygg grade` (v0-T247 to T250, T262). The grade node runs last, the hidden suite is mounted
  read-only in its own container with no network, and the score is in the run folder only.
- **The two-tenant authorisation harness:** `helheim-go` and `midgard-react` (v0-T260), with the
  decision that every path variable is a resource id.
- **The routing indexes and bench:** `odin/internal/routing` (v0-T251 to T253, T255), gated by the bench before they ship.
  The verbs and the first bench are open: see B-076 and B-077.
- **The `pointer-contract` gate:** `odin/internal/gate` (v0-T254) and the realm graphs (v0-T256); see B-072, B-081 and B-084 for what is open.
- **The dependency policy:** `go-deps.sh` and `web-deps.sh` (v0-T257, T258) and `ygg deps bump` with a canary (v0-T259); see B-079, B-082 and B-084.
- The grader smoke and the real-agent smoke: `ouroboric` `ygg-smoke-grade.sh` and `ygg-smoke-real.sh` (v0-T262, T263,
  [ouroboric#59](https://github.com/ouroboric-dev/ouroboric/pull/59)). Whether the real run happened is in the pull request.

### B-041, first part: file handling, engine environment and service egress (Phase 5a's final review)

- **Fixed 2026-10-17** by the pre-5b cleanup, each with a test that failed first:
  - M-1, M-2, M-3, M-4, M-7 and M-8 in [odin#13](https://github.com/ouroboric-dev/odin/pull/13): a large scratch input
    is refused before it is read in full; files are opened without following symlinks and must be the file the listing
    found; publish scans exactly the bytes it publishes; one checked read of the leaves file for `init` and the tasks
    node; no `.factory` or `.git` in a scratch workspace; symlinks (root included) are refused in a realm; init applies
    a realm's template only to a leaf it created.
  - M-4 also in [gungnir#11](https://github.com/ouroboric-dev/gungnir/pull/11): `.` is refused as a scratch input.
  - N-5 in [gleipnir#8](https://github.com/ouroboric-dev/gleipnir/pull/8): the engine tools keep proxy, podman config
    and CA variables, from an allow-list.
  - N-1 in [gleipnir#8](https://github.com/ouroboric-dev/gleipnir/pull/8): `TestASandboxServiceHasNoRouteOut` passed on
    a real engine: the service has only its subnet route and no probe out succeeded.

### B-010: ledger gaps around landings

- **Where:** `internal/engine/land.go` (`runPointer`).
- **Problem, three parts:**
  1. A `shrink-guard` stop returns before it logs `node_failed`, so the attempt that `node_started`
     opened never closes in the ledger.
  2. A pointer move that committed, but whose `run.json` save was lost, is skipped on resume: the
     pointer is already there, so `res.Commit` is empty and no `pointer_moved` line is written.
  3. `Waived` is cleared only when the move succeeds. A waiver therefore outlives a failed attempt.
     If the generated files change before the retry, the guard is skipped for different content.
- **Fix:** log `node_failed` before the hard stop. On resume, log `pointer_moved` when the pointer is
  already at `To` and the ledger has no such line. Clear `Waived` on any outcome other than a stop.
- **Status:** fixed 2026-10-17 in Phase 5a (v0-T179: a pointer move's ledger lines close the attempts they
  open, and a waiver lasts one move), [odin#12](https://github.com/ouroboric-dev/odin/pull/12).

### B-015: two leaves can share a sandbox

- **Where:** `gleipnir/sandbox/config.go, driver.go`.
- **Problem:** `Project()` and the config folder name collapse punctuation, so `repos/web-app` and `repos/webapp` share a compose project; one leaf's `Up` or `Down` tears down the other's sandbox.
- **Fix:** Keep punctuation distinct (hash the path). Test: `TestTwoLeavesNeverShareASandboxProject`.
- **Status:** fixed 2026-10-17 in Phase 5a (v0-T157),
  [gleipnir#7](https://github.com/ouroboric-dev/gleipnir/pull/7).

### B-035: Odin loads a realm only from inside the `yggdrasil` tree

- **Where:** `odin` (realm loading behind `ygg run --realm`), `gungnir/schema` (`pack.yaml`).
- **Problem:** The web realm is a leaf of the `yggdrasil` umbrella. The `asgard` leaf becomes one after
  Yggdrasil v0, and Odin must then load its pack the same way.
- **Fix:** Resolve `--realm asgard` to the `asgard` leaf's pack at a pinned version.
- **Status:** fixed 2026-10-17 in Phase 5a (v0-T168 to v0-T171: realms load from a store by name, at the
  version the project pins, with a hash of what a run could read),
  [odin#12](https://github.com/ouroboric-dev/odin/pull/12) with the pins in
  [gungnir#10](https://github.com/ouroboric-dev/gungnir/pull/10).

### B-036: a realm must have code leaves, a stack layer and a code check ladder

- **Where:** `odin` (run start, sandbox bring-up), `gungnir/schema` (`pack.yaml`), the check ladder.
- **Problem:** The Asgard realm's output is documentation in a company umbrella: no code leaves, no
  devcontainer stack layer, and checks that are document checks (docs standard, readiness, brand).
- **Fix:** Let a pack declare no stack layer and a check ladder of document checks; let a run work in
  an umbrella with no leaves.
- **Status:** fixed 2026-10-17 in Phase 5a (v0-T145 for the schema, v0-T193 for a run in an umbrella with
  no leaves), [gungnir#10](https://github.com/ouroboric-dev/gungnir/pull/10) and
  [odin#12](https://github.com/ouroboric-dev/odin/pull/12). The document checks themselves are Asgard's.

### B-038: realm leaves have no naming convention

- **Where:** the `yggdrasil` umbrella's leaves, `ouroboric/scripts/check-repos.sh`.
- **Problem:** The web realm's leaf is `realm-web`; the founder does not want to keep that name. The
  Asgard leaf is `asgard` until a convention exists.
- **Fix:** Decide one convention for every realm leaf, and rename both at once.
- **Status:** fixed 2026-10-17 by the change proposal
  [realm leaf naming](changes/2026-10-17-realm-leaf-naming/proposal.md)
  ([yggdrasil#36](https://github.com/ouroboric-dev/yggdrasil/pull/36)): the nine realms are domains and a
  leaf is `<realm>-<flavor>`; `realm-web` became `midgard-react`
  ([midgard-react#3](https://github.com/ouroboric-dev/midgard-react/pull/3)) beside the new `helheim-go`
  ([helheim-go#1](https://github.com/ouroboric-dev/helheim-go/pull/1)); scripts in
  [ouroboric#40](https://github.com/ouroboric-dev/ouroboric/pull/40), brand in
  [ouroboric#39](https://github.com/ouroboric-dev/ouroboric/pull/39); the umbrella in this PR. The engine
  part (a lead realm and each leaf's realm) is the proposal's task T004, in Phase 5.

### B-032: a failed journal append does not stop the run at the cap

- **Where:** `internal/run/run.go` (`Spend`), `internal/engine/session.go`, `internal/cli/doctor.go`.
- **Problem:** Phase 4's final review (I4) was fixed in part: the usage now counts in the run and `run.json`
  is saved before the journal error returns. Three parts are left: the run ends with an error instead of
  stopping at `budget-cap` (the leaf holds uncommitted work after an implementer session, and the gate file's
  text says to raise the cap); the usage the journal missed is kept nowhere, so the day's cap misses that
  session; `ygg doctor` checks the journal folder, not whether today's file can be opened for appending.
- **Fix:** keep a pending entry in `run.json` that the next `Spend` or `Open` appends first; stop at
  `budget-cap` with `CapJournal` and set the work aside as a gate does; make `doctor` open the file.
- **Status:** fixed in the cleanup before Phase 5 (pending entries, the stop with the work set aside,
  `doctor`'s append check, and four review fixes), [odin#10](https://github.com/ouroboric-dev/odin/pull/10).

### B-033: a reviewer's id may equal a check's name in the schema

- **Where:** `gungnir/schema/graph.go` (`checkLoop`).
- **Problem:** Phase 4's final review (I3) was fixed in `jormungandr` (#4): the book guards each finding's
  source and `Review` refuses the `check-` prefix. The schema still accepts a reviewer id equal to a check name.
- **Fix:** refuse it in `checkLoop`.
- **Status:** fixed in the cleanup before Phase 5, [gungnir#9](https://github.com/ouroboric-dev/gungnir/pull/9),
  pinned in [odin#11](https://github.com/ouroboric-dev/odin/pull/11).

### B-004: check output in a leaf blocks the next run

- **Where:** `internal/engine/land.go` (`runMerge` and `runPointer` run pack checks in the leaf).
- **Problem:** nothing checkpoints the leaf after those checks. Any non-ignored file a check writes
  stays in the leaf. The next run's `StartBranch` then refuses with "uncommitted changes".
- **Fix:** run `git clean -fd` in the leaf after the checks, or run the checks in a fresh worktree.
  Phase 3's sandbox may change where checks run, so decide there.
- **Status:** fixed by Phase 3 v0-T090 (the leaf is put back to the checks' commit after a node's checks), [odin#7](https://github.com/ouroboric-dev/odin/pull/7).

### B-012: the output after a hard stop suggests `ygg reject`

- **Where:** `internal/cli/cli.go` (the message for `run.StatusStopped`, line 237).
- **Problem:** the message always prints both `ygg approve` and `ygg reject`. A hard stop that a node
  raised (`policy-violation`, `shrink-guard`) refuses `reject`.
- **Fix:** when the pending approval point is hard, print only `approve`, plus "start a new run to
  drop the work".
- **Status:** fixed by Phase 4, [odin#8](https://github.com/ouroboric-dev/odin/pull/8).

### B-016: a probe that could not run counts as a closed network

- **Where:** `gleipnir/sandbox/driver.go`.
- **Problem:** The closed-network check accepts exit 125 (podman or `timeout` could not run the probe) as closed, against decision 5's "or can't be tried".
- **Fix:** Refuse exit 125. Test: `TestUpRefusesAProbeThatCouldNotRun`.
- **Status:** fixed by Phase 4, [gleipnir#6](https://github.com/ouroboric-dev/gleipnir/pull/6).

### B-017: podman's own failure reads as the command's exit code

- **Where:** `gleipnir/sandbox/driver.go`.
- **Problem:** Exit 125 from podman comes back as the command's exit code, so an infrastructure failure reads as a check or node failure (spec §12).
- **Fix:** Return an error for a missing container. Test: `TestExecReportsAMissingContainerAsAnError`.
- **Status:** fixed by Phase 4, [gleipnir#6](https://github.com/ouroboric-dev/gleipnir/pull/6).

### B-018: a read-only role's change to an ignored file is not caught

- **Where:** `odin/internal/engine/engine.go`.
- **Problem:** The read-only check uses `git status --porcelain` without `--ignored` (decision 11: "any change").
- **Fix:** Add `--ignored`. Test: `TestAReadOnlyRoleThatWritesAnIgnoredFileIsAHardStop`.
- **Status:** fixed by Phase 4, [odin#8](https://github.com/ouroboric-dev/odin/pull/8).

### B-019: a failed session with tokens and no cost passes as $0

- **Where:** `gleipnir/opencode/opencode.go`.
- **Problem:** Decision 10's refusal is skipped when the session failed.
- **Fix:** Refuse it too. Test: `TestAFailedSessionWithTokensAndNoCostIsRefused`.
- **Status:** fixed by Phase 4, [gleipnir#6](https://github.com/ouroboric-dev/gleipnir/pull/6).

### B-020: a session killed by its timeout reports no usage

- **Where:** `gleipnir/claudecode, gleipnir/opencode, odin/internal/engine/engine.go`.
- **Problem:** The caps never count what a timed-out session spent.
- **Fix:** Parse the partial stream. Test: `TestATimedOutSessionStillCountsItsUsage`.
- **Status:** fixed by Phase 4, [gleipnir#6](https://github.com/ouroboric-dev/gleipnir/pull/6).

### B-021: session output is buffered in host memory without a bound

- **Where:** `gleipnir/claudecode/claudecode.go, opencode.go`.
- **Problem:** A chatty session can exhaust the host's memory.
- **Fix:** Bound the buffer. Test: `TestSessionOutputIsBounded`.
- **Status:** fixed by Phase 4, [gleipnir#6](https://github.com/ouroboric-dev/gleipnir/pull/6).

### B-028: a hung engine hangs `ygg` in `Down`

- **Where:** `gleipnir/sandbox/driver.go, odin/internal/engine/engine.go`.
- **Problem:** `Down` runs under `context.WithoutCancel` with no timeout.
- **Fix:** Add a bounded timeout. Test: `TestDownGivesUpOnAHungEngine`.
- **Status:** fixed by Phase 4, [gleipnir#6](https://github.com/ouroboric-dev/gleipnir/pull/6).

### B-063: the web ladder does not protect `.devcontainer/`

- **Where:** `midgard-react/devcontainer/checks/web-protected.sh` (`files=('.npmrc' '.github/')`),
  `midgard-react/templates/web/.devcontainer/devcontainer.json`, `midgard-react/prompts/implementer.md`.
  Compare `helheim-go/devcontainer/checks/go-static.sh` (`protected=('.devcontainer/' '.github/')`).
- **Problem:** the Go ladder refuses a change to `.devcontainer/`. The web ladder does not. The web template's
  `devcontainer.json` reaches every web product, and the implementer prompt tells the agent not to change it, but
  nothing enforces that. `go-static.sh` says why it matters: the dev container is what a person's editor runs. This
  predates the plan, but the plan's decision ("protected like the dev container") assumed parity.
- **Fix:** add `'.devcontainer/'` to `files` in `web-protected.sh`, with one refusal-test case. Fold in the deferred
  minors: the header of `web-protected.sh` does not name `.github/`; no test covers a deleted or gitignored
  workflow; `hasLine` in `ci_test.go` (a closure in `TestTemplateCI`) does not check parent keys.
- **Timing:** a guardrail gap, not a blocker. It should land before Phase 5c adds more web changes.
- **Status:** proved (the file list, read at `main`). Fixed 2026-10-19 in
  [midgard-react#14](https://github.com/ouroboric-dev/midgard-react/pull/14), with tests that failed first:
  `TestEveryRungRefusesADevContainerOrWorkflowChange` (both folders, every rung, a deleted and an ignored file
  included) and `TestMisplacedFindsALineUnderTheWrongKey` (the template CI's lines count only under their keys). The rest of the
  plan's list (the shared list, a rung that fails with no list) followed in
  [midgard-react#15](https://github.com/ouroboric-dev/midgard-react/pull/15).

### B-055: a product's own CI reads the tool configs that the ladder ignores, and the lint config files that no rung protects

- **Where:** `helheim-go/templates/api/.github/workflows/ci.yml` (`golangci-lint run --config .golangci.yml`);
  `midgard-react/templates/web/.github/workflows/ci.yml` (`npm run lint`, `typecheck`, `test` and `build` read
  `eslint.config.js`, `tsconfig.json` and `vite.config.ts`). Readiness: helheim-go and midgard-react, RR-15 and
  RR-18.
- **Problem:** since B-049, the ladder runs the configs baked into `/opt/ygg/checks/config` and ignores the leaf's
  copies. It does not refuse a change to them. The product's CI runs the leaf's copies. So a factory run can
  weaken a product's own CI config, for example an ESLint rule turned off, and every rung stays green. Only the
  reviewers would see it. A test pins the template's copies to the baked ones, but only in the realm, not in a
  product.
- **Why it matters:** the product CI is the second line of defence (Ginnungagap design §8.1). It is only as strong
  as the configs an agent may edit.
- **Fix:** one founder decision for both realms. Either the ladder refuses a change to the tool configs (as it
  refuses a change to `.github/`), or the product CI runs the factory's configs, not the leaf's. Then say it in each
  template's `AGENTS.md` (B-049's open consequence).
- **Widened (2026-10-19, the realm-readiness final review):** the same hole covers the files of the base CI that
  every product gets. The repo-bootstrap `init` (change `repo-bootstrap`, delta §4.2) gives each product a
  `.github/workflows/lint.yml` and a `.pre-commit-config.yaml`. `go-static.sh` (helheim-go, `devcontainer/checks`)
  and `web-protected.sh` (midgard-react, `devcontainer/checks`) protect `.github/`, which covers `lint.yml`. But
  `lint.yml` runs whatever `.pre-commit-config.yaml` says, and no rung refuses a change to that file. The same holds
  for `.gitleaksignore` and `.gitleaks.toml`, `.markdownlint*.yaml`, `.yamllint*`, `.shellcheckrc`, `REUSE.toml`,
  `LICENSES/` and `LICENSE`. So a factory run could neuter the product's required `lint` check, gitleaks included,
  with every rung green. The decision above covers this whole set: it is one founder decision. Only the reviewers
  would see it.
- **Status:** reasoned. Fixed 2026-10-19 by the change `protected-configs`
  ([proposal](changes/2026-10-19-protected-configs/proposal.md)): the ladder refuses a change to the tool configs
  and to the base-CI, licence and lint files, in both realms. One shared list, `devcontainer/checks/protected-common`,
  is read by `go-static.sh` ([helheim-go#9](https://github.com/ouroboric-dev/helheim-go/pull/9)) and
  `web-protected.sh` ([midgard-react#15](https://github.com/ouroboric-dev/midgard-react/pull/15)), plus each stack's
  own config names. `check-repos.sh --check shared` keeps the two copies equal
  ([ouroboric#60](https://github.com/ouroboric-dev/ouroboric/pull/60)). A task's change to a protected file is
  refused when it is added, changed, deleted, moved, swapped for a symlink, untracked or ignored. Tests that failed
  first are in both realms. A fix wave after the final review ([helheim-go#10](https://github.com/ouroboric-dev/helheim-go/pull/10),
  [midgard-react#16](https://github.com/ouroboric-dev/midgard-react/pull/16)) closed three holes: a root folder
  added as a symlink, a tag named `main`, and a config force-added under `node_modules`. The leaks left are B-090
  and B-091.

### B-066: midgard-react's workflow refusal test lists its rungs by hand

- **Where:** `midgard-react/checks_test.go` (`TestEveryRungRefusesAWorkflowChange`).
- **Problem:** the test names its rungs in a list. Phase 5c's `web-deps.sh` went into the `.npmrc` test and not into
  this one.
- **Fix:** derive the rungs from `pack.yaml` `leaf.checks`, in both tests. **Status:** proved (the diff of Phase 5c's
  #13). Fixed 2026-10-19 in [midgard-react#15](https://github.com/ouroboric-dev/midgard-react/pull/15): the rungs of
  the refusal tests come from `pack.yaml` `leaf.checks`.

### B-070: helheim-go's `go-static.sh` protects less than midgard-react's `web-protected.sh`

- **Where:** `helheim-go/devcontainer/checks/go-static.sh` (the `== protected paths` block),
  `helheim-go/checks_test.go` (`TestStaticRefusesAWorkflowChange`).
- **Problem:** four differences, all in the weaker direction:
  - With no `main`, `go-static.sh` skips the protection (`if base="$(git merge-base HEAD main …)"`). The web script
    fails closed.
  - `--diff-filter=AMD` drops a type change, so a symlink swap is not listed.
  - `git ls-files --others --exclude-standard` ignores gitignored files.
  - The test has no delete case and no untracked case, and the script's comment names only the dev container.
- **Fix:** copy the web script's behaviour (fail closed, no diff filter, untracked files including ignored ones),
  with a test case for each. **Status:** proved (the reading of both scripts).
  Fixed 2026-10-19 in [helheim-go#9](https://github.com/ouroboric-dev/helheim-go/pull/9): `go-static.sh` fails closed
  with no `main`, no diff filter, untracked files including ignored ones, and a test case for each. The fix wave
  [helheim-go#10](https://github.com/ouroboric-dev/helheim-go/pull/10) made the refusal tests assert the refusal line
  and the message indent every path.

### B-233: CI speed-ups

- **Where:** `odin` and `midgard-react` (the test commands and the CI workflows).
- **Problem:** the CI of both repos spent most of its time running the tests one package at a time.
- **Fix:** [odin#66](https://github.com/ouroboric-dev/odin/pull/66) runs the tests in parallel (the engine's tests,
  472 s to 118 s locally) and [odin#64](https://github.com/ouroboric-dev/odin/pull/64) splits the CI into shards;
  [midgard-react#45](https://github.com/ouroboric-dev/midgard-react/pull/45) runs the tests in parallel (925 s to
  270 s locally) and [midgard-react#44](https://github.com/ouroboric-dev/midgard-react/pull/44) splits the CI into
  shards (all four merged on 2026-12-06).
- **Status:** done.
- **Fixed:** 2026-12-06.

### B-235: the UI design one-shot stalls and hits the output limit

- **Where:** `voluspa/software/prompts/ui-design.md` and the `ui-design` node; change
  [UI design per screen](changes/2026-12-06-ui-design-per-screen/proposal.md).
- **Problem:** in the paid dry run of UI-T06 (2026-12-06, run `20261206-134753-c26cf3`, model `qwen/qwen3.8-27b`),
  two sessions of the one-session stage ended with the step reason `length` (32,000 tokens, about 30,000 of them
  reasoning) and wrote no `out/ui.json`; a third stalled (B-236).
- **Fix:** the per-screen stage, tasks UI-D01 to UI-D10 of the
  [change](changes/2026-12-06-ui-design-per-screen/tasks.md), which names each pull request: an outline, the recipes
  and one session for each screen, joined by Odin. In the dry run of UI-D10 (run `20261207-000919-168588`, the same
  model) the stage reached the UI gate with all 9 screens joined, and no session ended at a token limit, a turn limit
  or for silence. The quality of that design is another matter: the
  [change of 2026-12-07](changes/2026-12-07-ui-design-quality/proposal.md).
- **Status:** done (proved: the ledger of that run).
- **Fixed:** 2026-12-07.

### B-236: the `opencode` adapter has no inactivity guard

- **Where:** `gleipnir` `opencode` adapter; task UI-D11 of the
  [per-screen change](changes/2026-12-06-ui-design-per-screen/tasks.md).
- **Problem:** a session that gives no event is not ended until the node timeout: one silent session burned 45
  minutes in the dry run of UI-T06 (2026-12-06, run `20261206-134753-c26cf3`).
- **Fix:** [gleipnir#43](https://github.com/ouroboric-dev/gleipnir/pull/43) (the guard: a session with no event for
  5 minutes ends as a failed attempt, with a failure kind that names inactivity),
  [gungnir#47](https://github.com/ouroboric-dev/gungnir/pull/47) (a role's `inactivity` in `factory.yaml` sets the time) and
  [odin#77](https://github.com/ouroboric-dev/odin/pull/77) (Odin gives the role's `inactivity` to the adapter). The
  operator's text is [yggdrasil#166](https://github.com/ouroboric-dev/yggdrasil/pull/166).
- **Status:** done (proved: gleipnir's test with a stand-in model server that goes silent).
- **Fixed:** 2026-12-06.

### B-238: the reference stylesheet draws a checkbox inside a field at the height of a text field

- **Where:** `asgard/scripts/brand/reference.py` (the field's rules in `components.css`); brand tools spec
  [§5.5](specs/2026-10-26-brand-tools.md#field).
- **Problem:** a checkbox or a radio button inside a field took the rules of the field's control, so it was drawn at
  the height of a text field.
- **Fix:** [asgard#55](https://github.com/ouroboric-dev/asgard/pull/55), task UI-Q02 of the change
  [the UI design laid out, measured and reviewed](changes/2026-12-07-ui-design-quality/proposal.md): a checkbox or a
  radio button in a field keeps its own size, beside its label.
- **Status:** done (proved: the brand tools' test of a checkbox in a field).
- **Fixed:** 2026-12-07.

### B-311: the run on the map leaves out three pieces of the design

- **Where:** the graph editor's watch slice (`ygg graph`); design
  [§3.2 and §6.3](../1-product/design/2026-12-09-graph-editor-watch-design.md); `odin` `internal/runmap`,
  `internal/cli` (`ygg metrics`, `ygg board`).
- **Problem:** the first version of the watch slice does not show or do three things that the design names:
  - the kept pictures of a measured check, as they arrive;
  - a quiet stretch judged against the `inactivity` of the role, so that a long silence that is a session at work
    reads differently from a hang;
  - `ygg metrics` and `ygg board` still guess the node of a ledger name. `runmap` is the one place that maps a name
    to its node, and the two commands do not use it.
- **Fix:** three separate changes, in this order of value: the pictures; the quiet stretch (the page has the time
  since the last event and the role of each session, and needs the role's `inactivity` from `factory.yaml`); the two
  commands taking their names from `runmap`.
- **Status:** reasoned (the design's later work; no probe).

### B-312: the engine gives two different things the same node id

- **Where:** `odin` `internal/plan` (`Expand`), the fanout's item ids; the watch slice's `runmap`.
- **Problem:** two name clashes older than the watch slice. The engine's own state collides in the same way, so the
  view cannot tell them apart:
  - a task's copy of a body node of a `foreach` takes the id of a node of the graph;
  - the key of a `fanout` item equals the id of a node.
- **Effect:** a pack with such ids shows a wrong place on the map, and the run's own state may be wrong too.
- **Fix:** a decision of the engine, not of the view. Either refuse such ids when the plan expands, or give the copy
  and the item a prefix that no graph id has. Test first, with a pack that holds each clash.
- **Status:** proved (the reading of `plan.Expand` and of the fanout's item ids, in the review of task GW-T05).

### B-313: loose ends of the watch slice's page and tests

- **Where:** `odin` `internal/graphserve` (`page/page.js`, `page/run.js`, `page/watch.js`, the server's tests),
  `internal/graphmap`, `.github/workflows/ci.yml`.
- **Problem:** small faults from the final review of the watch slice, which do not stop its use:
  - **The tick costs much.** Each second the page rewrites the label and the title of every mark and measures the
    text up to 3 times for each mark, which forces a layout each time. A big map has some 150 forced layouts a
    second. A screen reader hears a label that changes each second.
  - **CI has no Node.** The CI image has no Node, so the page checks (`run.js`) skip there and run only by hand.
  - **A second copy of the link check.** The graph map's link check is copied; a change of one is easy to miss in
    the other. The stamp function also assumes that the second file is the graph file.
  - **A test client with no timeout.** The server's tests use `http.DefaultClient`, which never times out.
  - **The guards have no decoy-comment case.** The text guards of the page tests have no case with the guarded word
    inside a comment. `run.js` also repeats the rules of `watch.js`, so a change of a rule must reach both.
  - **A placement with no automated test.** The width-dependent place of a mark (what drops first when room is
    short) is checked by hand only.
  - **A path in an error.** `waiting.error` holds the absolute path of the run folder. The page serves this machine
    only, so the harm is small.
  - **A wait asked twice.** When a run stopped at a gate is resumed with no decision and asks again, the first
    wait ends `stopped` and drops out of the stage's and the mark's wait (the stage's time and the run's
    `waiting_for_person` still hold it).
  - **The map asked again.** When the pack's state changes, the page asks for the run's map again; nothing checks
    that a picked node and the closed stages survive that redraw.
  - **Any 404.** The words for a changed key show for any plain 404 of an `api` route; today only a wrong key gives one.
- **Fix:** write a slot only when its text changed and batch the reads before the writes (as `fitMap` does); a CI
  step with Node for `internal/graphserve`; one link check that both callers use; a client with a timeout; the
  decoy case; one set of rules for `run.js` and `watch.js`; a browser test or a measured test of the placement; the
  run folder relative to the project in `waiting.error`. They share no fix, so they may go in separate pull requests.
- **Status:** proved (the review of the watch slice, 2026-12-09).

### B-314: watching a run needs two folders, though the run knows its pack

- **Where:** `odin` `internal/cli` (`ygg graph`: `--config`, `--project`, `--run`), `internal/graphserve` (the run
  route and the run list); the operator's folders, such as `~/ygg-it`, and `ouroboric/scripts/ygg-proof-run.sh`.
- **Problem:** to watch a run, a person names two folders and the run. The page draws the map from the pack that
  `factory.yaml` points to (`--config`, by default `factory.yaml` in the current folder), and reads the run from
  `--project`. A run started by hand on 2026-12-09 kept the two apart, `<workspace>/<name>-<time>-run` (the
  `factory.yaml`) and `<workspace>/<name>-<time>-project`, so the command was a `cd` into one folder and
  `--project` to the other. Yet the run already records what the page needs: `run.json` has `graph`,
  `graph_version`, `graph_dir`, `graph_pack_sha256` and `config_path`. Odin also has no idea of a workspace: a
  person who keeps many projects in one folder names each by its full path, and the folders follow no one layout
  (`ygg-proof-run.sh` makes `<dir>/proof-<name>-<time>/project` with `factory.yaml` beside it).
- **Proposal (the founder, 2026-12-09):** a workspace with a default value that a flag can change, as
  `kubectl --namespace` does. The project's name is then the only thing to name; the run id is optional, since a
  person can pick the run on the page.
- **Fix, to settle in a design:** (1) for a run, the page takes the pack from the run itself (`graph_dir`, checked
  against `graph_pack_sha256`, or the run's own snapshot when the folder changed), so watching needs no
  `factory.yaml`; (2) a workspace: one layout for a project and its config, a default folder (for example an
  environment variable or a line of the operator's config) and a flag, so `ygg graph <project>` finds the project,
  and the page lists the workspace's projects beside their runs; (3) `ygg-proof-run.sh` and the hand-made folders
  move to that layout. (1) is small and stands alone; (2) and (3) change how every command finds a project, so they
  need the design first.
- **Status:** reasoned (the founder's use of the watch page, 2026-12-09).

### B-319: the web realm's checks name their result after the script, so every failing web check reads as a fault of the realm

- **Where:** `midgard-react` `devcontainer/checks/lib/result.sh:101` (`--check "$(basename "$0" .sh)"`, which gives
  `web-e2e` for the check the pack calls `e2e`, `pack.yaml`); `gleipnir` `checks/checks.go:255` (the refusal "the
  check's result contradicts its name") and `checks/checks.go:314` (the finding of a check with no valid result).
  `helheim-go`'s `lib/result.sh:59` takes `--check "$YGG_CHECK_NAME"` and is right.
- **Problem:** every web check's typed result is refused: 650 check results of the run carry the note "its typed
  result: the check's result contradicts its name (check e2e, the result says web-e2e)", from T013 (the first web
  task) to the end. A check that passes still passes. A check that fails gives the one finding "the check wrote no
  valid result (a fault of the realm, not of the task)" with the end of its output, in place of its typed failures
  with a file and a line. It happened 18 times: the task's own Playwright test (T022), the TDD rule (T023), 8 axe
  findings (T025), three operations with no `operationId` (T027) and the contract's YAML (T016). The label tells
  the implementer the failure is not its own; at T016 the contract finding took 3 attempts.
- **Fix:** [midgard-react#56](https://github.com/ouroboric-dev/midgard-react/pull/56). `lib/result.sh` names the
  result `YGG_CHECK_NAME` when it is set, and otherwise the script's name without its `web-` prefix, which is the
  name in `pack.yaml`; `accept-e2e.sh`, whose name does not follow that rule, sets `YGG_CHECK_NAME=accept`. A new
  test reads every check of `pack.yaml` and fails when its script would give another name. It reaches a run when
  the realm's image is built again. Not built: Odin stopping on a refused typed result as a fault of the realm,
  whatever the exit code; with the names right, a refusal now means a real fault of the realm.
- **Status:** done.
- **Fixed:** 2026-12-10.

### B-474: reviewer findings are prose; structured JSON adoption is unmeasured

- **Where:** the local loop's reviewer agents (`reviewer-spec`, `reviewer-quality`) and `/qwen-loop`'s
  stop/closure logic; the factory's reviewers already answer in a fixed format Odin parses.
- **Problem:** stop conditions and finding closure in the local loop are the parent model's judgement
  over free-text reports with stable ids. A JSON findings array (`id`, `severity`, `file`, `line`,
  `claim`, `fix`) would make stop/go and closure mechanical and retro/bench scoring automatic — but
  local Qwen adherence is unmeasured: the factory's hosted reviewers needed two tries on occasion, and
  a parse failure costs a retry of the whole review. **Reasoned** (2026-12-15).
- **Fix:** bench it on the frozen B-463 diffs (free-text vs JSON, both local models): parse success on
  first try, findings overlap against the recorded free-text sets, unique catches, wall time, empty
  rate. Adopt only if parse@1 ≥80% and overlap ≥80% of the free-text union; else keep prose and note
  the numbers in the kit.

- **Fixed:** 2026-12-15, by bench: JSON passed parse (6/6 first-try), empties (0/6) and cost (129s vs 169s median) but failed substance (matched+unique-true 4 vs free-text 8; Q-major-2 lost). Verdict: retain free-text reporting; a retest requires a new bench. Recorded in ouroboric#158 and the kit results.

### B-475: asgard's AGENTS.md Map inventory is untested, and the stale-Map finding recurrences keep proving it

- **Where:** `asgard` `scripts/tests/guide.test.sh` (the every-command-named pattern) and
  `scripts/tests/brand.test.sh` (`says()` at the top helpers).
- **Problem:** the umbrella `AGENTS.md` Map enumerates every `brand.sh` subcommand and
  `scripts/brand/*.py` file, and nothing tests it. Adding a subcommand left the Map stale in four
  independent runs (the factory's B-463 build and all three local-loop runs each drew the same
  minor finding). Separately, `says()` greps with a basic regex, so a pattern like `space[0]` is parsed
  as a character class and an assertion can silently never match; the fixer in the Qwen3.8 loop hit
  exactly that and lost the assertion's value. **Proved** (the four runs, 2026-12-14/15).
- **Fix:** extend `guide.test.sh`'s pattern to the Map bullet — every `brand.sh` case label and every
  `scripts/brand/*.py` module appears in it — and comment `says()` as BRE (or migrate callers to
  `grep -F` after auditing patterns that rely on regex). Failing test first: delete one Map entry and
  see the new check fail.

- **Fixed:** 2026-12-15: Map inventory check merged in asgard#70 and the `says()` BRE comment is on asgard `main` (`brand.test.sh:33`).

### B-477: the records standard does not say how a repo that runs yamllint treats sidecars

- **Where:** `ouroboric` `standards/urd/impeccable.md` and the gitignore/lint block of `standards/urd/README.md`
  (the line that tells a repo to make markdownlint skip `.impeccable/records/**`).
- **Problem:** `impeccable-record.py` writes a sidecar's `scope` and `note` as one-line strings, so a sidecar can
  pass yamllint's line-length rule only by luck. The standard tells repos to exempt records from markdownlint and
  says nothing about yamllint. odin met it on the backfill and exempted `.impeccable/records/` from line length in
  its own `.yamllint` (ledger ruling T14-e); a repo that runs yamllint and adopts records later will fail lint on
  its first sidecar and have to rediscover this. **Proved** (odin#189, 2026-12-13).
- **Fix:** add the yamllint exemption beside the markdownlint one in the Urd README block (odin's
  `.yamllint` entry as the example), and say in `impeccable.md` that a sidecar is tool-written and never
  hand-wrapped. Check whether `check-standards` can test that a repo with both linters carries both exemptions.

### B-483: the experiment's Retro B cannot submit its output, because the sandbox does not know its contract

- **Where:** `gleipnir` `sandbox/assets/ygg-submit.mjs` (the `CONTRACTS` table); `odin` `go.mod` (the pins of
  `gungnir` and `gleipnir`).
- **Problem:** gungnir added the contract `ygg.experiment-retro/v1` (gungnir#112, `schema/contract.go`), but the
  `CONTRACTS` table of `ygg-submit.mjs` does not list it, and odin's pins of gungnir (`20261217023544-2a7209103b1e`)
  and gleipnir (`20261217024201-6f7259b78b1e`) are older than that contract. A session of the step
  `jormungandr/experiment-retro-method` (Retro B) finishes its work, then `submit` refuses with
  "ygg.experiment-retro/v1 is not a contract this session can submit". The run ends without an output; the model's
  fallback answer, a JSON draft after prose, is not accepted either. Retro A (`ygg.retro/v1`) is not affected.
  **Proved** (a real run of `scripts/experiment-retro.py`, run `20261218-014606-b2e541`, 2026-12-18).
- **Fix:** failing test first in gleipnir: a session of the contract `ygg.experiment-retro/v1` can submit, and the
  table matches gungnir's list of contracts (so the next contract cannot be missed the same way). Then add the
  contract to the table, and bump odin's pins of gungnir and gleipnir through a pull request. Rerun Retro B on
  experiment 2 to see it end with an output.

### B-485: the new run view's Approve and Reject send nothing, because no route writes

- **Where:** Odin `internal/graphserve/server.go` (every route is GET), the new run view's `runpage/detail.js` (the
  decide box and the Reject pop-up), `engine.Approve` and `engine.RejectOverruling`, and `gungnir`
  `schema/run_view.go` (`RunViewWaiting`).
- **Problem:** found closing the new run view's slices 1 to 4 (2026-12-19). The decide box shows Approve and Reject, and
  Reject asks for a reason, but neither sends anything: the page has no write route, and the box says so in words. The
  orange fill promises an action the page cannot carry out, so a person who reads a gate there still goes to
  `ygg approve` or `ygg reject --reason`. **Proved** by reading: no `POST` and no `method:` in `runpage/*.js` or
  `server.go`.
- **Fix:** a POST route per answer that does what the command does, in a
  [change proposal](changes/archive/2026-12-19-dashboard-data/proposal.md) with B-486 (the dashboard's data).
  - **Routes.** `POST api/approve?run=<id>` and `POST api/reject?run=<id>` with a JSON body (`gate`, and `reason` for a
    reject). The page sends the gate it shows, so an answer to a gate that has moved on is refused, never applied to
    the next one.
  - **Refusals.** A reject without a reason: 422 on the server as well as in the pop-up. A run with no gate waiting, or
    a gate other than the one pending: 409. A run whose lock is held by a live process: 409, with the lock's words. A
    request from another origin, or with no `Content-Type: application/json`: 403 (the page is served on this
    machine only, and a form on another site must not be able to approve).
  - **What the answer is.** The route starts `ygg approve` or `ygg reject` as a detached process, because the command
    then calls `advance`, which walks the run for hours, and answers `202` with `{ "run", "gate", "started" }`. It
    never waits for the engine in a request. The page reads the new state from the next poll of `api/run`.
  - **Two answers, one gate.** A second POST for the same gate while the first process holds the run's lock gets 409,
    so two detached processes never start.
  - **The note.** The reject reason and an approve note reach the ledger as the command writes them (B-037 asks for
    who decided; the page records the same fields the command does, and no more).
  - **Decided by the founder (2026-12-19):** the detached process's output goes to a file in the run's folder, which
    the run view reads as it reads the ledger, and the process outlives the server.
- **Failing tests first:** a reject with no reason gets 422 and starts nothing; an approve at the gate that waits
  leaves that gate decided in the next view; an answer to a gate other than the pending one gets 409; a second answer
  while the first runs gets 409 and starts one process; a request from another origin gets 403.
- **Status:** done 2026-12-19 (change [dashboard data](changes/archive/2026-12-19-dashboard-data/proposal.md)): odin#217
  (the routes), odin#219 (the answer log and the view's `answers`, with gungnir#115) and odin#222 (the page). The
  founder decided that the detached process prints to `answer-<gate>.log` in the run's folder and outlives the server.
  What is left out: the `202` body has no schema in gungnir, so "every answer validates" does not hold for these
  two routes; the command's `--decisions`, `--overrule` and mode flags are not offered; a secret in a process's
  output is not detected (paths and control characters are cleaned); `running` is inferred from the run's lock.
  The reject dialog's reason is one line, as the command's rule is. Checked against a stubbed `fetch` in both modes
  at 390 and 1280 px; not yet against a live server with a real `ygg approve`.

### B-486: the run view has no usage below the run, so the stages table's Cost column has nothing to show

- **Where:** `gungnir` `schema/run_view.go` (`ygg.run-view/v1`: `run.usage` is the whole run only), Odin
  `internal/runview/view.go` (`viewRuns`, the builder of nodes, items and tasks), and the new run view's
  `runpage/run.js` (`rows`, `money`) and `detail.js` (the table).
- **Problem:** the new run view's table has a Cost column for every row (stage, task, loop and the parts of a loop) and
  a Total. The contract carries `usage` for the whole run and for nothing under it, so the page shows a dash for every
  row but the Total (`DESIGN.md`, Stages and tasks: "the cost of a node or a task is always a dash"). **Proved** by
  reading the contract and `run.js`. The numbers exist: the ledger's session events carry the usage fields (tokens,
  turns, compactions, cost and its estimate) and `duration_ms`; the reader sums none of them, and `ygg metrics`
  has them for the whole run and by role only.
- **What the dashboard needs now, and no more.** Read from the shipped page (2026-12-19), which is on its final
  shape: Cost on each row and on the Total; Time on each row (nodes, items and tasks have it; a loop's implementer and
  checks have none, which is B-484 part 2); Rounds on each row (it has it). The page has no Turns or Tokens column.
  So the contract carries them (the same `Usage` struct, at no extra cost) and the page does not draw them yet.
- **Fix:** add an optional `usage` (Gungnir's `Usage`: `in_tok`, `out_tok`, `cache_tok`, `turns`, `compactions`,
  `cost_usd`, `cost_estimated`, `billed_usd`, plus the count of sessions and of local ones, as `ygg metrics` gives)
  to `RunViewRun`, `RunViewNode`, `RunViewItem` and `RunViewTask`, from the ledger's events for each. A change to a
  published contract goes through the [change proposal](changes/archive/2026-12-19-dashboard-data/proposal.md).
  - A run's usage is the sum of its sessions; a node's is the sum of its runs; an item's the same; a task's is the sum
    of its nodes and items. A stage's usage is not in the contract: the page sums its rows, as it sums their time.
  - **No double count.** A session whose events a resume replays counts once. The sum of the tasks and nodes under the
    run equals `run.usage`, less the sessions the view places nowhere (`unplaced`), which it counts as a line of its
    own.
  - **Local sessions** keep the cost the ledger gives (0 for a model with no bill) and carry `local_sessions` 1, so the
    rows add up to `ygg metrics` and the run's `usage`.
  - **The page** shows `money(usage)` in each row's Cost cell and keeps the dash for a row with no sessions (a gate,
    a check). The `DESIGN.md` sentence "always a dash" changes with it.
  - **Depends on** B-484 part 2 (a node for a loop's implementer and checks: the implementer's session is the
    loop's main spend, and without its node the loop row shows its reviewers' cost only) and on B-146 (the node
    prefix a task's usage is found by).
- **Failing tests first:** a run view with two stages gives each node its own usage, and the nodes add up to the run's
  `usage` with `unplaced` counted; a session replayed by a resume counts once; a local session keeps the ledger's cost and
  carries `local_sessions` 1; a row with no session carries no `usage` and the page draws a dash; the page's Cost cell shows
  the figure, with `~` for an estimate.
- **Status:** done 2026-12-19: gungnir#114 (the contract), odin#220 (the reader, merged into odin#219's branch) and
  odin#222 (the Cost cell). The page has no Turns or Tokens column: the contract carries them. What is left out: a
  session the view places nowhere counts in the total but has no field; `ygg metrics`'s unpriced count has no field;
  a stage's Time is the sum of its rows' (it counts parts that run side by side twice), and nobody has decided
  whether Time on a stage means wall time.

### B-538: every caller of the old command names must move to the new ones before the aliases go

- **Where:** the umbrella's `scripts/` and `.claude/skills/` (about thirty scripts, their tests and fixtures call
  `ygg status`, `ygg approve`, `ygg resume`, `ygg report`, `ygg pin`, `ygg starter` and the rest), and this repo's
  `bench/harbor`, `docs/3-using`, `AGENTS.md` and the guides a person reads. Not the dated plans, specs and journal,
  which stay as they were written.
- **Problem:** the accepted change [ygg-commands-from-scripts](changes/2026-12-21-ygg-commands-from-scripts/proposal.md)
  keeps every old name as an alias "for one release", and the operator decided on 2026-12-22 that the aliases go
  immediately (the proposal's line is amended). Odin's table `oldNames` prints the new name on standard error and runs
  the same work; the callers named above still use the old names, so deleting the table first would break them.
- **Fix:** one change per repo: replace each call with its new name (the table in `oldNames` is the list), run each
  script's own test, and add a check that fails when a script or guide calls an old name, so none comes back. The
  umbrella part is outside the factory today (the umbrella is not a leaf a run can change; friction F-notes of the
  B-520 work), so a person or an agent opens that pull request by hand; the yggdrasil part can be a run.
- **Status:** open. Blocks B-539.

### B-539: remove the old command names and the notice that names the new ones

- **Where:** `odin` `internal/cli` (`oldNames`, `aliasNotice`, the old entries of the table of commands in
  `MainWithInput`, `runs rm --yes`) and its README.
- **Problem:** the operator decided on 2026-12-22 that the old names go immediately, not after a release. The table's
  own comment says the removal is "deleting it, and the old entries of the table of commands".
- **Fix:** delete them, and replace the old names in odin's own help, messages, README and docs
  (`docs/architecture.md`, `DESIGN.md`, `PRODUCT.md`) and its tests with the new ones: odin's part of B-542. Test first:
  `ygg status`, `ygg approve`, `ygg pin` and the other old names answer `unknown command` and exit 2, no message
  names an old command, and the command-schema test of B-535 still passes. Bare `ygg run --graph …` still
  starts a run. Needs B-538 done and the umbrella's pin moved, or the scripts fail.
- **Status:** done by a run (odin #265); the change folder is `changes/2026-12-22-remove-old-command-names`.

### B-540: `ygg doctor --host --deep` takes the place of `ygg-smoke-pi.sh`

- **Where:** `odin` `internal/cli` (`doctor`), and the umbrella's `scripts/ygg-smoke-pi.sh` after it.
- **Problem:** the proposal ports `ygg-smoke-pi.sh` to `ygg doctor --host --deep`: one real proof that a host runs a
  scripted session end to end. It says to port it only after the plain `doctor --host` check exists, and the item was
  in no plan.
- **Fix:** add `--deep` to the host section of `ygg doctor`: it runs the scripted session against a stand-in model
  server of its own, as the script does, and prints what failed. Test first with a fake engine. The script stays until
  the command passes the same checks; then it is removed with its row in `AGENTS.md`. Needs `doctor --host` to exist.
- **Status:** open. Depends on `ygg doctor --host`.

### B-541: the maintainers' smoke scripts and the helpers they call move to this repo

- **Where:** this repo's `scripts/` (new files); the source is the umbrella's `scripts/`. Neither is a leaf, so a run
  cannot take it: it is done by hand.
- **Problem:** the proposal says they are Yggdrasil proving itself, need its kits and fixtures, and belong here so
  open-source users can run them. They sit in the company umbrella and call helpers that sit there too, so they cannot
  run from a checkout of this repo alone.
- **Fix:** add to this repo's `scripts/`, with their tests and the `scripts/testdata` folders only they read: the
  `ygg-smoke-*.sh` (except `ygg-smoke-pi.sh`, which becomes `ygg doctor --host --deep`, B-540), `ygg-probe-services.sh`,
  `experiment-freeze-proof.sh`, and the helpers they call: `ygg-engine.sh`, `ygg-build.sh`, `ygg-build-facts.sh`,
  `ygg-evidence.sh`, `ygg-cost.sh`, `ygg-repair-path.sh` and `lib/` (`clipboard.sh`, `ygg-config.sh`, `ygg-home.sh`,
  `ygg-leaf.sh`). `ygg_default_umbrella` gives this checkout itself. Each moved test passes in this repo. The umbrella
  keeps its copies until B-567, so nothing breaks between the two.
- **Status:** done by hand, not by a run (yggdrasil #463 and the pull request of its lib tests): the scripts, helpers, tests
  and fixtures are here; the umbrella keeps its copies until B-567. The operator decided on 2026-12-23 that
  `ygg-smoke-real.sh` moves too and that the helpers move as one copy (the proposal is amended).

### B-542: gungnir still says the old command names in its comments, schema text and docs

- **Where:** `gungnir` (`event.go`, `schema/decisions.go`, `schema/run-record.schema.json`, `schema/run_view.go`, `schema/event_test.go`, `docs_test.go`, `docs/architecture.md` and the graph fixture `schema/testdata/parts/graph.yaml`).
- **Problem:** B-538 moved the callers in the umbrella and in this repo's guides, and B-539 removed the old names from `ygg`. Gungnir's comments, its schema descriptions and its architecture page say `ygg retry`, `ygg score`, `ygg deps bump`, `ygg metrics` and `ygg status`. A person or an agent who follows that text runs a command that does not exist (`ygg approve` is now `ygg run approve`; the table is in the proposal `docs/2-engineering/changes/2026-12-21-ygg-commands-from-scripts/proposal.md`).
- **Fix:** replace each old name with its new one in the leaf's own text, tests first where a test pins the text (the test fails on the old name), and run the leaf's checks. Dated records under `.impeccable/records` and plans are history and stay.
- **Status:** done by a run (gungnir #134); the change folder is `changes/2026-12-23-gungnir-new-command-names`.

### B-553: voluspa's graph text and architecture doc still say the old command names

- **Where:** `voluspa` (`software/graph.yaml`, `graphs/ui-design/graph.yaml` and `docs/architecture.md`).
- **Problem:** B-538 moved the callers in the umbrella and in this repo's guides, and B-539 removed the old names from `ygg`. The graph files tell a session which command to run (`ygg review`), and the architecture page says it too. A person or an agent who follows that text runs a command that does not exist (`ygg approve` is now `ygg run approve`; the table is in the proposal `docs/2-engineering/changes/2026-12-21-ygg-commands-from-scripts/proposal.md`).
- **Fix:** replace each old name with its new one in the leaf's own text, tests first where a test pins the text (the test fails on the old name), and run the leaf's checks. Dated records under `.impeccable/records` and plans are history and stay.
- **Status:** done by hand (voluspa #44), not by a run: the change graph refuses a library.

### B-554: niflheim-local's architecture doc still says `ygg starter`

- **Where:** `niflheim-local` (`docs/architecture.md`).
- **Problem:** B-538 moved the callers in the umbrella and in this repo's guides, and B-539 removed the old names from `ygg`. The page says `ygg starter`, which is now `ygg project init`. A person or an agent who follows that text runs a command that does not exist (`ygg approve` is now `ygg run approve`; the table is in the proposal `docs/2-engineering/changes/2026-12-21-ygg-commands-from-scripts/proposal.md`).
- **Fix:** replace each old name with its new one in the leaf's own text, tests first where a test pins the text (the test fails on the old name), and run the leaf's checks. Dated records under `.impeccable/records` and plans are history and stay.
- **Status:** done by hand (niflheim-local #14), not by a run: the change graph refuses a realm.

### B-555: odin's comments and test comments still say the old command names

- **Where:** `odin` (the Go comments of `internal/cli`, `internal/engine`, `internal/run`, `internal/runclean` and `internal/services`, and the test fixtures under `testdata`).
- **Problem:** B-538 moved the callers in the umbrella and in this repo's guides, and B-539 removed the old names from `ygg`. B-539 replaced every message, help text and doc a person reads; the comments and the fixtures still name `ygg approve`, `ygg status`, `ygg runs rm` and others. A fixture is data a test compares: change one only with its test, and leave the rest. A person or an agent who follows that text runs a command that does not exist (`ygg approve` is now `ygg run approve`; the table is in the proposal `docs/2-engineering/changes/2026-12-21-ygg-commands-from-scripts/proposal.md`).
- **Fix:** replace each old name with its new one in the leaf's own text, tests first where a test pins the text (the test fails on the old name), and run the leaf's checks. Dated records under `.impeccable/records` and plans are history and stay.
- **Status:** done by a run (odin #268); the change folder is `changes/2026-12-23-odin-comments-new-commands`.

### B-543: three umbrella tests fail on main and nothing runs them

- **Where:** the umbrella's `scripts/tests/ygg-smoke-grade.test.sh`, `ygg-smoke-real.test.sh` and
  `ygg-proof-run.test.sh`.
- **Problem:** all three failed on main before B-538 (`ygg-proof-run.test.sh` with 35 failures: its fake `ygg` counts
  the calls of the evidence wrapper, which B-522 made `ygg run report --redact` and `ygg view metrics --ledger`, and
  the test still expects only `doctor,run,metrics,report,record`). The umbrella's CI runs no `scripts/tests`, so
  they went stale unseen (friction F42).
- **Fix:** make each pass again (update the expected calls and the stubs, test first where a behaviour is wrong), then
  decide whether the umbrella's CI runs the fast tests of `scripts/tests` so this cannot recur. The decision to run
  them in CI is the operator's.
- **Status:** done by hand (umbrella #271), not by a run: the umbrella is not a leaf. Whether CI runs `scripts/tests` is still the operator's decision.

### B-548: two refusals of the tracker protocol's `add` have no test

- **Where:** `gungnir` (`schema/tracker_protocol_test.go`).
- **Problem:** B-544 removed `create` and, with it, two cases of its request: a title that holds a line break, and a
  request that sends a `stage`. Neither was written again for `add`. The schema still refuses both, but no test would
  see it if that stopped.
- **Fix:** add the two cases for `add` to the test of the requests the schema refuses, and see each fail when the
  schema rule it holds is removed. The path is guarded, so the run stops for a person.
- **Status:** done: gungnir #133.

### B-549: a guarded stop cannot be sent back with a message

- **Where:** `odin`.
- **Problem:** at a `guardrail-change` stop a person can approve the work as it stands or drop the run. A rejection is
  refused, and a note given with the approval is only logged: no later session reads it. In the B-544 run the only way
  to ask for two missing tests without editing outside a run was a new backlog item.
- **Fix, to be designed:** let a person reject a guarded land with a reason that goes to the task's implementer as its
  next attempt, with the guard still held for whatever that attempt would land. This changes an approval point, so it
  needs a design the founder accepts first.
- **Status:** open.

### B-552: a run's published views still fail the Markdown lint on rules B-505 did not cover

- **Where:** `odin` (`internal/views`).
- **Problem:** B-505 covers the rules seen until then. Rendering the `.json` records of the changes under
  `docs/2-engineering/changes` with odin at the B-505 fix and running `markdownlint-cli2` v0.23.3 on the result gave 101
  findings in 11 of 51 files (2026-12-23): 94 MD033 (a placeholder such as `<run-id>` or `<view>` read as inline HTML),
  3 MD031, 2 MD010 and 2 MD037 (a `*` in a Go type read as emphasis). The accepted requirement of B-505 is that a view
  reports no finding whatever its fields hold.
- **Fix:** make a placeholder in angle brackets and a bare `*` of code a code span, surround a fence with blank lines,
  and keep hard tabs inside fences. Test first, with strings of those records, and run the real tool on every rendered
  record before calling it done.
- **Status:** open.

### B-596: whether a repeated `add` can answer with an issue that somebody else opened

- **Where:** `bifrost` (`trackers/github`).
- **Problem:** a question of B-530 that its trial did not cover: on a public repository anyone can open an issue, and a
  repeated `add` finds its issue by the adapter's hidden id marker.
- **Fix:** test first, against the fake GitHub: an issue of another author with a copy of the marker is not the answer
  to a repeated `add`. How the adapter knows its own issues is a choice for the proposal, with the reason.
- **Status:** open.

### B-597: labels that GitHub drops when the token may not set them

- **Where:** `bifrost` (`trackers/github`).
- **Problem:** a question of B-530 that its trial did not cover: GitHub may drop the labels of a new or changed issue
  without an error when the token has no push access. The state of an item is a label, so it would be lost unseen.
- **Fix:** try it with such a token (an operator runs the trial), teach the fake what GitHub does, then make the adapter
  answer with an error when the issue GitHub returns lacks the label it asked for. Test first.
- **Status:** open.

### B-598: the time of a GitHub `list` on a large repository is not known

- **Where:** `bifrost` (`trackers/github`).
- **Problem:** a question of B-530 that its trial did not cover: `list` reads every issue with `state=all`, and `ygg`
  allows an adapter 60 seconds.
- **Fix:** measure it on a repository with several thousand issues and write the number down. Change the adapter only if
  the number asks for it.
- **Status:** open.
