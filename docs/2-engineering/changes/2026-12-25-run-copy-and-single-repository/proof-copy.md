---
title: "A run works in its own copy: the proof of the copy by hand"
status: accepted
date: 2026-12-25
related: ["proposal.md", "delta.md", "tasks.md"]
---

# The proof of the copy by hand

This page is the result of run-copy-T001. Everything in it is made up: the company, the project and the leaf. The agents
are the scripted ones of `odin/testdata/smoke-change`, so no model was asked and nothing was paid.

## Result

**The work can go on.** The sandbox took a copy made by hand, the task landed, and the
branches arrived in the operator's repositories. The copy of a 3.2 GB repository took about 14 seconds.

**One limit of T001 was met:** the sandbox refuses a copy whose folder's path holds a `%` that is not a valid escape,
such as `studio 100% real`. R7 names the copy's folder after the project's address, so an address can cause it. The
delta now says that the copy's name never holds a `%` (R7), and that a work folder with one in its path is refused (R6).
The founder takes that decision by approving the pull request of this page. See [The folder name](#the-folder-name).

| Criterion | Shown | How |
| --- | --- | --- |
| A project that is a submodule of a company umbrella, with one Go leaf, is copied from the local repositories as R7 to R10 say | yes, by hand, with the limits below | [The copy](#the-copy) |
| `voluspa/change` runs in the copy on a real engine and its task lands | yes, twice | [The run](#the-run) |
| No container mounts the made-up checkout | yes, for each of the 22 and 24 containers of the two runs that ended done | [The run](#the-run) |
| The leaf's and the umbrella's branch are made; the project's status is the same; no old pointer is listed | yes | [The branches](#the-branches) |
| Time and disk, median of three, warm and cold cache | yes; "cold" is the source's git data only | [Time and disk](#time-and-disk) |
| A folder with a space and a `%` | yes for the operator's checkout; refused as the copy's own name in one of two forms | [The folder name](#the-folder-name) |
| Files outside git that the run missed | none | [Files outside git](#files-outside-git) |

## Versions

git 2.56.1, Podman 6.2.1 (rootless), Docker Compose 5.8.1 (the compose provider that Podman calls), devcontainer CLI
0.89.0, go 1.27.5, Linux 7.3.10, btrfs with zstd compression, 16 CPUs. `ygg` was built by `scripts/ygg-build.sh` from a
copy of Yggdrasil at `38cd7c4`: odin `1b418231a617`, gungnir `385a82660ecb`, gleipnir `02f3d5847342`, jormungandr
`c21a56dc35c1`, voluspa `71659c40748d`, nidavellir-go `04d486cd9b65`.

Other people's containers were on the engine at the same time. No factory run was live.

## The copy

The company umbrella is checked out in the folder `Example Studio 100% real`. Its project is `products/studio`, a
submodule, whose git folder is `<company>/.git/modules/products/studio`. The project holds the leaf `tools/hello`. Only
`origin/main` of the operator's leaf holds the pinned commit. The operator is on the branch `wip`, with a changed file,
a new file and an ignored `.env`; the leaf is on `leaf-wip` with a changed file.

Every git command ran with the settings of Odin's `internal/git`; `og` stands for that:

```sh
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0   # and every other GIT_* variable unset
og() { git -c core.hooksPath=/dev/null -c core.fsmonitor=false -c core.excludesFile=/dev/null \
  -c core.attributesFile=/dev/null -c protocol.allow=never -c protocol.https.allow=always -c protocol.ssh.allow=always \
  -c protocol.file.allow=always -c submodule.recurse=false -c commit.gpgsign=false -c init.defaultBranch=main \
  -c user.name=ygg -c user.email=ygg@example.invalid "$@"; }
encode() { python3 -I -c 'import sys,urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$1"; }

g="$(og -C "$project" rev-parse --path-format=absolute --git-common-dir)"
start="$(og --git-dir="$g" rev-parse refs/heads/main)"
og clone -q --no-local --no-checkout "$g" "$copy"
og -C "$copy" fetch -q "$g" "$start"
og -C "$copy" checkout -q -B main "$start"
og -C "$copy" remote set-url origin "$(og --git-dir="$g" config --get remote.origin.url)"
echo .factory/ >>"$copy/.git/info/exclude"
# for each submodule of .gitmodules, with its $name and $path:
og -C "$copy" config "submodule.$name.url" "file://$(encode "$g/modules/$name")"
og -C "$copy" submodule update -q --init -- "$path"
og -C "$copy/$path" checkout -q -B main HEAD
og -C "$copy/$path" remote set-url origin "$(og --git-dir="$g/modules/$name" config --get remote.origin.url)"
```

What was seen:

- The copy has no hard link, no `alternates` file and no worktree entry (`find -type f -links +1`,
  `find -path '*objects/info/alternates'`, `find -type d -name worktrees`: 0, 0, 0).
- The operator's git folders were the same before and after the copy: every file's name, size, time and inode, and every
  ref.
- The project and the leaf are each on `main`, at the start commit and at its pin. The pin came although only a
  remote-tracking ref held it.

What the code must do, now in R8 and T008:

- **The `file` protocol must be allowed.** A plain git refuses the submodule: `fatal: transport 'file' not allowed`.
  Odin's git allows it already.
- **The path must be encoded.** From a folder `Example a%20b`, a raw `file://` address looks for `Example a b` and
  fails. The encoded one works.
- **`submodule.<name>.url` keeps the operator's path.** After the commands above, the git config of the project's copy
  still holds the `file://` address of the operator's leaf. T008 sets this value back.
- **The logs keep it too.** Git writes `clone: from file://…` into the logs of the leaf's git folder, and that folder is
  mounted in the sandbox, read-only. `FETCH_HEAD` in the project's copy names the operator's git folder as well. This
  was read in the first run's copy afterwards. In a trial without an engine, the copy held no such path in any file when
  git ran with `core.logAllRefUpdates=false`, the fetch with `--no-write-fetch-head`, and `submodule.<name>.url` was set
  back at the end to the value that `git submodule init` gives.

**Until T024 the copy needs `root: true`.** It was written as a local commit in the copy, before the run:

```sh
{ printf 'root: true\n'; cat "$copy/umbrella.yaml"; } >"$copy/u.new"; mv "$copy/u.new" "$copy/umbrella.yaml"
og -C "$copy" add umbrella.yaml; og -C "$copy" commit -q -m "run this project as the root of its own tree"
```

Not tried: a start commit that no branch holds, a shallow repository, one that borrows objects, a linked worktree, a
leaf that is not checked out, and a project with no `origin`. Each is a case of the tests of T008. The copies had no
`copy.json`, and their folders were named by hand, because `ygg` chooses the run's id itself today. T008 and T014 test
both.

## The run

`YGG_HOME`, the work folder and `XDG_STATE_HOME` were folders of the proof. The config is the kit's
`factory.example.yaml` with the folders and the engine of this machine, and without `mounts`.

```sh
scripts/ygg-build.sh --yggdrasil "$yggdrasil" --out "$proof/bin/ygg" --beside-path
eval "$(scripts/ygg-engine.sh env --folder "$work")"
ygg sandbox build --config "$work/factory.yaml" --realm nidavellir-go
ygg run --project "$copy" --config "$work/factory.yaml" --graph voluspa/change \
  --brief "$yggdrasil/engine/odin/testdata/smoke-change/brief.md" --disposable-clone
```

| Run | Folder of the copy | Result | Landed in the leaf |
| --- | --- | --- | --- |
| `20261225-123706-4aa544` | `studio` | done, exit code 0, about 3 minutes | `cfc667b85663` |
| `20261225-124228-d2c7c1` | `studio 100% real` | failed before the first session: the sandbox did not start | nothing |
| `20261225-124250-bfa7d7` | `studio a%20b` | done, exit code 0, about 5 minutes on a busier machine | `10c0ea5017e5` |

A loop beside each run asked the engine every 0.3 seconds for new containers, and kept the mounts of each:

```sh
podman ps -aq --no-trunc
podman inspect --format '{"name":{{json .Name}},"image":{{json .ImageName}},"mounts":{{json .Mounts}}}' "$id"
```

In both runs that ended done, the ledger has 11 `sandbox_up` events, and the loop saw the two containers (`work` and
`fw`) of each of the 11: 22 containers in the first run. In the last run it saw 24, since the two of one review were
there twice, under the same names; why was not looked into. The loop kept each container by its id, so none was missed
for that, and no task rests on names that are unique. Every mount's source is inside the copy: the leaf's working tree,
the leaf's git folder at `.git/modules/tools/hello` (read-only), and folders of `.factory/runs/<run-id>`. None is in the
made-up checkout. The git folder of the project's copy itself is mounted in no container.

## The branches

By hand, as R13, R14 and R16 say, with `c="$copy/.git"`, `leaf=tools/hello` and `b=refs/heads/ygg/<run-id>`:

```sh
bring() { # FROM_GIT_DIR COMMIT TO_GIT_DIR
  og --git-dir="$3" -c gc.auto=0 -c maintenance.auto=false fetch -q --no-write-fetch-head --no-tags \
    --recurse-submodules=no "$1" "$2"
  og --git-dir="$3" update-ref "$b" "$2" 0000000000000000000000000000000000000000; }
# the leaf
bring "$c/modules/$leaf" "$(og --git-dir="$c/modules/$leaf" rev-parse refs/heads/main)" "$g/modules/$leaf"
# the umbrella
export GIT_INDEX_FILE="$run_folder/deliver.index"
og --git-dir="$c" read-tree refs/heads/main
og --git-dir="$c" update-index --cacheinfo "160000,$(og --git-dir="$c" rev-parse "$start:$leaf"),$leaf"
y="$(og --git-dir="$c" cat-file blob refs/heads/main:umbrella.yaml | sed '/^root: true$/d' |
  og --git-dir="$c" hash-object -w --stdin)"                        # only until T024
og --git-dir="$c" update-index --cacheinfo "100644,$y,umbrella.yaml"   # only until T024
tree="$(og --git-dir="$c" write-tree)"; unset GIT_INDEX_FILE
d="$(og --git-dir="$c" log -1 --format=%cI refs/heads/main)"
u="$(GIT_AUTHOR_DATE="$d" GIT_COMMITTER_DATE="$d" og --git-dir="$c" commit-tree "$tree" -p "$start" \
  -m "Documents and pins of run <run-id>")"
og --git-dir="$c" update-ref "refs/ygg/<run-id>/umbrella" "$u"
bring "$c" "$u" "$g"
```

What was seen, the same in both runs:

- `git status --porcelain=v1 --branch` of the project and of the leaf is the same before the copy and after the
  delivery:

  ```text
  ## wip
   M README.md
   M tools/hello
  ?? notes.txt
  ```

- In the operator's two git folders only objects and the branch `ygg/<run-id>` are new. The index, the config, the other
  refs and the logs have the same size and time, and there is no new `FETCH_HEAD`. `git fsck --connectivity-only` finds
  nothing wrong.
- The leaf's branch is one commit on its pin: `README.md`, `main.go`, `main_test.go`.
- The umbrella's branch is one commit on the start commit. `git diff --name-only <start>..ygg/<run-id>` lists the six
  documents of the change folder and `umbrella.yaml`, and not `tools/hello`. The branch's pointer is the start commit's.

Odin writes `umbrella.yaml` afresh when it pins the libraries. So the branch's diff of that file holds a new comment
and a new layout of each child, beside the two pins. R14 and T012 now keep the operator's text for what the run did not
change.

## The folder name

The operator's checkout lay in a folder with a space and a `%` in all runs, and that works: no container sees it.

The copy's own folder is another case. Compose refuses it when its working folder has a `%` that no two hexadecimal
digits follow. The run then stops at its first sandbox:

```text
error in parsing "compose-spec.json": parse "file:///…/studio 100% real/…/compose-spec.json": invalid URL escape "% r"
```

`podman compose -f "$d/compose.yaml" config`, run inside a folder `$d` of each name, gave:

| Name | Result |
| --- | --- |
| `a b` | accepted |
| `a%20b` | accepted, and a whole run ended done in such a folder |
| `a%b`, `100%`, `100% real` | refused |

The same command from another current folder accepts them all, so it is the working folder that counts. The devcontainer
CLI starts compose in the session's folder, which is inside the copy. The same must hold today for a project in such a
folder, since that session's folder is then inside the project; this was not run.

Two things can carry such a `%`: the name that R7 takes from the project's address or folder, and the path of the work
folder. So R7 replaces each `%` of the name with `_`, and R6 refuses a work folder whose path holds a `%`. Both are
judged before a copy is made. The other way was to give compose another working folder, which is a change in Gleipnir.

## Time and disk

Each time is for the whole copy: the commands of [The copy](#the-copy), with all submodules. The large repository is
made up: 3,200 files of 1 MB of random data in 8 commits, one pack, all of it in the last commit. So the data is in the
copy twice, in git and in the working tree. Random data does not compress; files that do are larger in the working tree
than in git.

| Repository | Cache | Three times (s) | Median |
| --- | --- | --- | --- |
| Yggdrasil with its 11 leaves, from the real checkout, only read | warm | 1.62, 1.63, 1.58 | 1.6 s |
| Yggdrasil, from a copy of it | warm | 2.47, 2.34, 2.55 | 2.5 s |
| Yggdrasil, from a copy of it | cold | 2.57, 2.34, 2.27 | 2.3 s |
| 3.2 GB | warm | 21.36, 13.94, 12.36 | 13.9 s |
| 3.2 GB | cold | 13.67, 13.75, 13.69 | 13.7 s |

| Repository | Git data | With its files | The copy |
| --- | --- | --- | --- |
| Yggdrasil | 95 MB, with all its local branches | 130 MB | 56 MB, of which 21 MB is git data |
| 3.2 GB | 3.20 GB | 6.40 GB | 6.40 GB, of which 3.20 GB is git data |

- **Against the limits:** 14 seconds is far under five minutes. The copy is as large as the operator's checkout, and 2.0
  times its git data alone. By the sizes of the files that is just under twice (1.9995), and by the blocks on the disk
  just over (2.003). The limit is measured against the checkout with its files, as T001 now says: 1.0 times.
- **Cold** means that the source's git data was not in the cache. `posix_fadvise(POSIX_FADV_DONTNEED)` on each of its
  files does that without root and touches no other file; `fincore` then showed 0%. Programs and the file system's own
  metadata stayed in the cache, and the disk is a fast NVMe. On a slow disk the cold time is the time to read the data.
- **The machine was busy.** Other work ran beside the measurements: the load was about 40 for Yggdrasil from a copy, 33
  to 23 for the warm 3.2 GB, 17 to 11 for the cold, and about 11 for the real checkout. So warm and cold cannot be
  compared finely, and a quiet machine should be faster.
- The times end when git ends. The data may not be on the disk yet; no `sync` was timed.

The large repository and all timed copies were removed.

## Files outside git

The run missed none. The copy does not have the operator's changed `README.md`, the new `notes.txt` or the ignored
`.env`, as intended, and no step asked for them. The real Yggdrasil checkout has no ignored files at all, and no
`.gitattributes` with the filter `lfs`. A project whose checks need an ignored file would miss it; the made-up project
cannot show that.

## What was not shown

- The containers' limits (4 CPUs and 4 GB for work, 1 CPU and 1 GB for the firewall) were put on from outside with
  `podman update`. In the first run the firewall containers had 4 CPUs and 4 GB too. `ygg` sets no such limits.
- No resume, no retry, no second delivery, no created repository and no push was tried. They are cases of these tests:
  the resume in T024 and T026, the retry in T012, T016 and T024, the second delivery in T012, the created repository in
  T012 and T015, the push in T015.
