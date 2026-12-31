---
title: "ygg resolves, shows and checks the layers proposal"
status: implemented
date: 2026-12-25
related: ["../../../1-product/design/2026-12-23-layers-design.md", "../../../1-product/roadmap.md", "../../../5-research/2026-12-23-operator-journey-audit.md"]
---

## Why

The accepted layers design (2026-12-23) puts a company's rules in layers that form a tree, and lets any company have them with the `ygg` binary. This proposal is its steps 1 and 2 (L1 and L2), and order 3 of the operator journey initiative in the roadmap. After it, one command shows what binds a repository, and the checker script is retired as its last step.

What is there today:

- **The check is a script of the company umbrella,** `scripts/check_standards.py`. `ygg` has no command for layers. Every repository's hook passes `--root ouroboric-dev/ouroboric`.
- **The script works out the chain from above.** It starts at the root it is given, reads each umbrella's `.gitmodules` and `umbrella.yaml`, and fails when the "Standards" list of the repository's `AGENTS.md` differs from that chain. A repository in no umbrella gets a chain of the root alone.
- **It checks three things over the chain:** the rule headings and their `Tightens:` lines, the data files (`standards/**/*.yaml`), which must merge one way, and the exceptions. In an umbrella it also checks each child that `umbrella.yaml` lists, at its pinned commit.
- **That list is shorter than the tree.** `umbrella.yaml` names five of Yggdrasil's eleven submodules and one of Ouroboric's two. The other seven are not checked from above.
- **Fifteen repositories run the script** as the pre-commit hook `check-standards`, at the tag `v0.1.0` of the company umbrella. The umbrella runs its own copy. `integrations/bifrost` declares its chain and runs no check.
- **No repository names its parent in a data file.** There is no `hierarchy.yaml`, no `.ygg/` folder and no code owners file in the tree. Gungnir has schemas for `guardrails.yaml` and `baseline.yaml`, and none for a hierarchy.

So a company other than Ouroboric needs Ouroboric's script to have layers, and nobody can ask what binds a repository without reading several others.

## What changes

- Gungnir: the schema of `.ygg/guardrails/hierarchy.yaml`: `version`, an optional `parent` and an optional list `children`. A repository's address is an `https` or `ssh` URL with no credential in it. Every other form is refused, a local path included.
- Gungnir: a new package resolves the chain. It reads `parent:` from the repository, fetches that layer at the head of its default branch, and repeats up to the top. It refuses a ring of parents. A layer that cannot be read is a refusal with its name.
- Gungnir: the same package holds the checks of the script: headings, data files and exceptions, with the script's rules and its exit codes (0 passes, 1 finds a problem, 2 could not check).
- Gungnir: it checks the link too. The chain comes from `parent:`, and the layer above must list the repository as a child. The new check does not read the "Standards" list of `AGENTS.md`. The script compares that list until it is removed.
- Gungnir: the check takes an argument, `--parent <owner>/<repository>`, that names the layer the repository must sit directly under. A `hierarchy.yaml` that is absent, has no `parent:` or names another layer is then a problem (exit 1). Without the argument, a repository with no `parent:` is the top of its own tree.
- Gungnir: when the repository has a layer above, the check warns if the code owners file has no entry for `.ygg/guardrails/`. A repository with no parent sees nothing. The warning means "no entry" and no more: the check cannot see whether a ruleset enforces the file.
- Gungnir: a small command beside `guardrails` runs these checks, with a `.pre-commit-hooks.yaml` so that a repository's lint can build it from Gungnir's source at a tag. Gungnir gets its first tag.
- Odin: `ygg layers show` prints the chain of the repository in the current folder, each rule with its layer, the merged data files, and the exceptions in force. It changes nothing.
- Odin: `ygg layers check` runs the checks on the repository in the current folder, and takes `--parent` too. `--children` checks each repository below the layer, at every depth, at the head of its default branch. In an umbrella it also checks each submodule at its pinned commit. A child is every submodule, except one under `standards/`, and every entry of `children:`.
- Odin: `.ygg/guardrails/**` is always guarded in a run, as `guardrails.yaml` is today, whether or not the repository has a list.
- Every repository of Ouroboric's tree gets its `hierarchy.yaml`, in a pull request of its own. The company umbrella, at the top, names no parent and lists the children that are not its submodules: `.github`, `mimir` and `ouroboric-packages`.
- Baselines: Yggdrasil's, then Ouroboric's, gains `.ygg/guardrails/**`. This order keeps the check green, because a lower list must hold every entry of the one above.
- Lint: each repository gains the new hook, `bifrost` included. Below the top its arguments hold `--parent`: `ouroboric-dev/yggdrasil` for Yggdrasil's submodules, and `ouroboric-dev/ouroboric` for `yggdrasil`, `asgard`, `.github`, `mimir` and `ouroboric-packages`. The company umbrella has no parent, so its hook has no such argument. Where the script's hook runs today, it stays beside the new one until the last step.
- The daily check: both umbrellas also run `--children` in their lint, and the company umbrella runs it once a day, over the whole tree.
- The company umbrella: `new-repo.sh` writes a `hierarchy.yaml`. The base CI's `standards` piece is one fixed text today, and `--parent` differs between repositories, so the scripts that write the piece fill it in. The `check-brand` hook, which is in the same Python package as the script, stays.
- **The last step retires the script,** and it has two conditions: the new check gives the same verdicts as the script over the whole tree, and the daily check from above runs. Then the script's hook leaves each repository, and `check_standards.py`, its test and its hook are removed.
- Documents: Odin's and Gungnir's architecture pages, the company's `standards/README.md`, its table of scripts, the base CI page, and a note at §9.5 of the tree and standards design.

## What does not change

- A run. It reads no layer above, applies no floor and loads no merged baseline. That is steps 3 and 4 of the design (L3, L4), with the record of the layers in the ledger and the one-day copy of a layer.
- The operator's config and `ygg doctor`. The defaults in `.ygg/factory.yaml` are step 5 (L5). So `ygg layers show` prints no floor and no defaults yet.
- Asgard's company template and its `.ouroboric/standards.yaml`: step 6 (L6).
- The place of `guardrails.yaml`, at the root of each repository: step 7 (L7).
- The form of a rule, of a data file and of an exception. No rule is added, removed or reworded, except the baseline's new entry.
- Labels, and which rule binds which repository. They are the standards, labels and judges design (J1), which builds on this change.
- The review by code owners. The code owners entries, the organisation's team they name and the ruleset that enforces them are a later item of their own. This change builds only the warning.
- How a workflow reads a private layer. The rule is decided (see Decisions), and the how-to page is a later item. Every repository of Ouroboric's tree is public, so nothing here needs it.
- `task-tracker` and the forks. They are not in the tree. `task-tracker` is listed when it gains a workflow or scripts.
- A repository with no `hierarchy.yaml` and no `--parent` in its hook. It is the top of its own tree, and it works as before.

## Leaves

The leaves the change expects to touch:

- engine/gungnir
- engine/odin
- the yggdrasil umbrella (its hierarchy file, baseline, lint, documents)
- the company umbrella (its hierarchy file, baseline, lint, scripts, documents)
- the other thirteen repositories of the tree: `asgard`, Yggdrasil's other nine submodules, `bifrost` among them, and `.github`, `mimir` and `ouroboric-packages`. Each gets one `hierarchy.yaml` and one hook entry with its `--parent`, and no code

## Success criteria

- In a clone of `odin` alone, outside any umbrella, `ygg layers show` prints the chain `ouroboric`, `yggdrasil`, `odin`, and each rule under the layer that owns it: `OU-HV-02` under `ouroboric`, `YG-HV-01` under `yggdrasil`.
- In that clone, `ygg layers check --parent ouroboric-dev/yggdrasil` exits 0. With the `parent:` line removed, with `hierarchy.yaml` deleted, or with another repository as `parent:`, it exits 1 and names the layer it wanted and the one it found.
- When the layer above does not list the repository, `ygg layers check` exits 1 and prints the line that the layer above must add.
- In a repository with a parent and no code owners entry for `.ygg/guardrails/`, the check prints one warning and still exits 0. In a repository with no parent it prints no such warning.
- A run whose task changes `.ygg/guardrails/hierarchy.yaml` stops at `guardrail-change`, also in a repository that has no `guardrails.yaml`.
- In a clone of `yggdrasil` whose baseline drops `.github/workflows/**`, `ygg layers check` exits 1 and names the file, the entry and `ouroboric`, the layer that set it.
- In a clone of the company umbrella, `ygg layers check --children` prints one line for each repository of the tree, `asgard`, the libraries and the realms among them, and exits 0. When one of them has no `parent:`, it exits 1 and names that repository.
- Two repositories that are not Ouroboric's, with no umbrella and no submodule: the upper holds a baseline and lists the lower as a child. The lower's lint fails when it loosens the baseline.
- Each case of `scripts/tests/check-standards.test.sh` has a Go test with the same verdict, or a line in the change's tasks that says why the design ends it.
- A `parent:` of the form `ext::...`, `file://...` or `-...`, and one that holds a password, is refused before git starts.
- Before the script is removed, two things are shown. On every repository of the tree, the script and the new check give the same verdict on the same day. And the daily check has a green run that names every repository of the tree.
- After the script is removed, a trial pull request that drops only `parent:` fails the repository's own lint.
- After the last step, `git grep check_standards` in the company umbrella finds only dated records.

## Risks

- **A repository could leave its layers by two edits.** The script derives the chain from above, so every rule above binds a repository whatever its own files say. With the new check the chain comes from `parent:`, and `--parent` in the hook holds that line in place: lint fails when `parent:` alone is dropped or changed. A pull request that removes both passes the repository's own lint.
- **What is left for that case,** until the code owners entries exist: the person who approves the pull request, who must notice it unaided, and the daily check, which reports the lost link up to a day after the merge. A run cannot do it quietly, because a change to `hierarchy.yaml` stops at `guardrail-change`. The daily check does not report a hook that lost only its `--parent`; the repository is still bound then, and its second lock is gone.
- **The link is stated in two places,** `hierarchy.yaml` and the lint config, and moving a repository to another layer changes both. The founder accepted this cost. Until the script goes there is a third, the "Standards" list of `AGENTS.md`, which the script still compares.
- **The order of the files and the hooks matters.** A hook with `--parent` fails in a repository that has no `hierarchy.yaml`, so the file goes first, or in the same pull request. A hook below the top that lacks `--parent` passes with no layer above. The last line of a check always names the chain it used, so an empty one is visible.
- **A repository's file names an address that `ygg` fetches with the operator's own access.** A hostile file could name a git helper that runs a program, a local path, or a host inside the operator's network. The schema refuses the first two. The third stays: a person who checks a repository they do not trust makes one request to a host it names.
- **A layer's text reaches a terminal and an agent.** `ygg layers show` prints headings that others wrote. Control characters are escaped, and the text is data, never an instruction.
- **Odin's git cannot read a private layer over `https` today.** `internal/git` sets `GIT_CONFIG_GLOBAL=/dev/null` and `GIT_CONFIG_NOSYSTEM=1`, so the operator's credential helper is never asked. The design counts on the operator's own access. Relaxing this in the wrong place would let the operator's git config into every git call of a run.
- **Two YAML readers can disagree.** The script reads YAML with Python and Gungnir with Go, and they treat some dates and words differently. The comparison on the whole tree is the proof, not the unit tests alone.
- **The check from above covers more.** Seven submodules are checked from above for the first time. A fault that nobody has seen could stop an umbrella's lint on the day of the switch.
- **Lint needs Go.** The script's hook needs Python only. The new hook compiles Gungnir's source where the lint runs, which may add time or need a download. T001 measured it for a hook that prints one line; see Measured. The check of the whole tree takes about 6 seconds, and that of one leaf about 1 second; see Measured.
- **Projects that work today.** The roadmap says that order 3 breaks none, and no part of a run reads a layer here. The one new stop is for a task that changes `.ygg/guardrails/**`, a folder that no repository has yet. Repositories pinned to the script's tag keep working after the script is removed, because the tag stays.
- **It touches guarded files:** Gungnir's `schema/**`, Odin's `internal/guardrail/**`, and `standards/**` of both umbrellas. Each edit adds or tightens. A reviewer must check that none removes an entry.
- **The work spans the whole tree,** so it lands as many pull requests in an order: Gungnir and its tag, Odin, the hierarchy files, the baselines, the hooks with their `--parent`, the daily check, the comparison with the script, then the script's removal. The daily check is a workflow file, which the pull-request bot cannot push, so the operator pushes that branch.

## Decisions

Decided in the design, and carried out here:

- **Decided 2026-12-23:** `ygg` resolves the layers itself, and the checker script is retired into it.
  One implementation, which any company gets with the binary. Two programs would come to disagree.
- **Decided 2026-12-23:** a lower layer may add or tighten a rule and never loosens one.
  A person responsible for the rule, at the layer that owns it, decides a loosening.
- **Decided 2026-12-23:** who owns a layer is settled by the access to its repository. The factory adds no accounts or roles.
  The repository's settings and its code owners already say it.
- **Decided 2026-12-23:** the layers are a tree of any depth.
  A small company has two levels, and a larger one has domains inside domains.
- **Decided 2026-12-23:** a dedicated file in `.ygg/guardrails/` names a repository's place, and `AGENTS.md` no longer carries the link.
  A lower layer must be free to edit its `AGENTS.md`, and one code owners entry covers the folder.
- **Decided 2026-12-23:** the file is YAML.
  It is data that `ygg` reads, like `umbrella.yaml` and `guardrails.yaml`.
- **Decided 2026-12-23:** every repository below the top declares its `parent:`, inside an umbrella or not.
  A leaf cloned alone must still know what binds it.
- **Decided 2026-12-23:** a layer keeps a list of its children.
  It is the view from above, which the lower repository cannot edit.
- **Decided 2026-12-23:** a rule binds at once, with no pin per repository.
  The lag that a pin allows is a quiet loosening.
- **Decided 2026-12-23:** a team that needs time gets an exception with an end date.
  The grace period is then a record that a person at the owning layer approved.
- **Decided 2026-12-23:** the layer that adds or tightens a rule checks its children before the change merges.
  Its author brings the fixes or the exceptions, and unrelated work does not pay for them.
- **Decided 2026-12-23:** three defences catch a project that leaves its layers: the guarded link in a run, the owners' review at merge, and the check from above.
  Each covers what the one before cannot hold. This change builds the first and the third.
- **Decided 2026-12-23:** on their own machine an operator can delete the link and run.
  The factory makes that visible and does not claim to prevent it.

Decided in the design for its later steps, and respected here:

- **Decided 2026-12-23:** the operator's own settings are always the last layer, on the operator's machine.
  So `ygg layers show` prints the layers of repositories only.
- **Decided 2026-12-23:** rules bind and defaults do not, and a layer may turn a default into a rule.
  An operator overrides a default freely, above the floor (L3, L5).
- **Decided 2026-12-23:** a layer may set a floor for how runs behave, and a loosening of it is an exception.
  The operator tightens from the floor and never goes below it (L3).
- **Decided 2026-12-23:** a project carries defaults, and the one config file becomes rules, defaults and the operator's own settings.
  A person who clones a project gets its process without writing a config (L5).
- **Decided 2026-12-23:** the code owners entry for `.ygg/guardrails/` names the repository's own owners and those of the layer above.
  GitHub cannot tell an added guarded path from a removed one, so the simple rule is to ask both. The entries are a later item; this change warns when one is missing.
- **Decided 2026-12-23:** `guardrails.yaml` moves into `.ygg/guardrails/`.
  One folder then holds what the code owners protect (L7).

Proposed in the design, and taken as they are:

- The file is named `hierarchy.yaml`, and Gungnir holds its schema. A layer is a repository, and a project may hold rules too.
- `parent:` names no commit, and a layer is read at the head of its default branch.
- In an umbrella every submodule is a child, except one under `standards/`. Other children are listed under `children:`.
- A `parent:` and a list of children that disagree are an error.
- The code that resolves and checks lives in Gungnir. The hook is built from its source, because Odin depends on Gungnir and has no released binary.

Decided for the initiative:

- **Decided 2026-12-24:** steps L1 and L2 are order 3 of the initiative, and steps L3 to L5 wait for them.
  From the roadmap. A floor needs a chain to come from.

Decided by the founder on this proposal:

- **Decided 2026-12-25:** the commands are `ygg layers show` and `ygg layers check`, with `--children` and `--parent <owner>/<repository>`. `ygg layers` alone prints its help, as the other groups do. Gungnir's command is `layers check`, and the hook is `check-layers`.
  Was q1, accepted by the founder, with `--parent` added by the answer to q2.
- **Decided 2026-12-25:** the lint hook names the layer a repository must sit under, with `--parent`. A `hierarchy.yaml` whose `parent:` is missing or differs fails the repository's own lint. The script goes when the new check gives the same verdicts over the whole tree and the daily check from above runs.
  Was q2. The founder chose this over the proposed answer, which kept the script until code owners entries existed. Lint then fails on the edit itself. The cost is accepted: the link is stated in two places.
- **Decided 2026-12-25:** the built-in guard of `.ygg/guardrails/**` in a run is built in this change.
  Was q3, accepted by the founder. Otherwise a run could change `parent:` without a stop from the day the files land.
- **Decided 2026-12-25:** only the warning about code owners is built now, and only a repository with a layer above sees it. The entries, the organisation's team and the ruleset change are a later item of their own.
  Was q4. The founder chose this over the proposed answer, which made them part of this change. `ygg` cannot see whether a ruleset enforces the file, so the warning means "no entry" only.
- **Decided 2026-12-25:** a repository that its layer above does not list is an error, and the message prints the line the layer above must add.
  Was q5, accepted by the founder. The check from above never sees an unlisted child. The cost: a new repository's lint fails until the layer above lists it.
- **Decided 2026-12-25:** `.github`, `mimir` and `ouroboric-packages` are children of the company umbrella. `task-tracker` and the forks stay out.
  Was q6, accepted by the founder. The three declare its standards and run the check today. `task-tracker` is listed when it gains a workflow or scripts.
- **Decided 2026-12-25:** a workflow that reads a private layer gives git a read-only credential, and `ygg` never sees it.
  Was q7, accepted by the founder, without the how-to page, which is a later item. The need is the same from above and from below.
- **Decided 2026-12-25:** a layer is fetched with the operator's own git settings and credential helper, for that one fetch and no other call. The fetch allows `https` and `ssh` only, runs no hook, asks nothing at the terminal, follows no submodule and checks out only the files it reads. Its environment has no credential variable, as the credential source change requires.
  Was q8, accepted by the founder. Odin's own git calls stay as they are.
- **Decided 2026-12-25:** a child that breaks a rule or has lost its link stops the lint of the layer above. An expired exception of a child is a warning in the layer above and an error in the child.
  Was q9, accepted by the founder. The design's promise depends on the first part. The script gets the second wrong today (B-404), and this change corrects it.
- **Decided 2026-12-25:** the table of numbers with a stricter direction, and the refusal to compare any other number, stay in Gungnir.
  Was q10, accepted by the founder. A company's own number must be the same in every layer until a company needs more.
- **Decided 2026-12-25:** `--children` goes down the whole tree below the layer.
  Was q11, accepted by the founder. A rule binds at every depth, so a change to it is checked at every depth before it merges.

Settled by the author:

- **Decided 2026-12-25:** `--parent <owner>/<repository>` means that repository on `github.com`, and a `parent:` with the same path on another host does not match.
  The author's call, which the founder may overrule. Without it, a look-alike on another host would pass. The cost: a company on another host cannot use `--parent` until the argument also takes a full address.

Where `--parent` stands against the design:

- **It departs from §5.9,** which says that the `--root` argument of each repository's lint goes with the script. `--root` does go, and `--parent` takes its place. That sentence of the design needs a change.
- **It adds to §5.2,** where `hierarchy.yaml` is the one place that states the link. The file still decides the chain. The argument only checks the file.
- **It adds to §5.7** a defence at the repository's own lint, beside the three that the design counts.
- **It adds to §5.8,** whose table of commands has no such argument. The design leaves flags to the builder (§10), so this needs no change.

## Open questions

None. The eleven questions (q1 to q11) were settled on 2026-12-25; see Decisions.

## Measured

T001 ran on 2026-12-25. Neither of its two proofs stops the work.

### The hook in GitHub's lint

**The hook builds on GitHub's runner, and no limit of T001 is reached.** Its first build took 2.5 to 16.3 seconds (the limit is three minutes). A cached run of the hook took less than 0.1 seconds on the machines where it was timed alone, and `pre-commit` printed `duration: 0s` for it in all six runs on the runner (the limit is 20 seconds).

**The limit of 20 seconds is read as the hook alone,** not as the whole `lint` job. The whole cached job took 25, 26 and 15 seconds, so two of three runs would be over the limit if it were meant for the job. Four earlier cached jobs without the hook took 13 to 16 seconds. In the two slow jobs the other steps were slower too.

The hook was `check-layers` with a command that prints one line. It ran in Gungnir's own `lint`, on the draft pull request [gungnir#140](https://github.com/ouroboric-dev/gungnir/pull/140), which is closed and not merged, and its branch is removed. `pre-commit` runs `go install ./...`, so each build also compiled `cmd/guardrails` and Gungnir's packages with their two dependencies.

The runner was the image `ubuntu-24.04`, version 20261129.29.1, with 4 processors and `pre-commit` 4.6.2. It has Go 1.26.11 at `/usr/bin/go`, with `GOTOOLCHAIN=auto` and `GOPROXY=https://proxy.golang.org,direct`. Gungnir's `go.mod` asks for 1.26.0. One run for each cell:

| Form | Built with | Another Go downloaded | Hook's build, empty cache | Whole job, empty cache | Whole job, cached | Cache, packed and on disk |
| --- | --- | --- | --- | --- | --- | --- |
| No `language_version`, last in the config | 1.26.11 | no | 2.5 s | 87 s | 25 s | 104 MB, 292 MB |
| No `language_version`, first in the config | 1.26.11 | no | 15.7 s | 99 s, 3 s of it a test download | 15 s, 4 s of it a test download | 104 MB, 292 MB |
| `language_version: 1.26.0`, last in the config | 1.26.0 | yes, by `pre-commit` from `dl.google.com` | 16.3 s | 97 s | 26 s | 165 MB, 560 MB |

- The runs, in the order of the table, empty then cached: 51785969999 and 51786841266, 51786923241 and 51787179179, 51786270454 and 51786726466.
- The build's time runs from the log line `Installing environment for` of Gungnir to the next line. The clone before it took 0.6 to 0.7 seconds where the log shows it.
- The same form took 2.5 seconds last and 15.7 seconds first. The likely cause is Go's build cache: `gitleaks` and `actionlint` are Go hooks too, and were built before it. A repository with no other Go hook should expect the longer time.
- When `go.mod` asks for a newer Go than the runner has, Go fetches it itself, through `proxy.golang.org`. That took 2.9 seconds on the runner, with `GOTOOLCHAIN=go1.26.12`.

On other machines, the hook alone in a scratch repository:

| Machine | Form | Built with | First run, empty caches | Cached run |
| --- | --- | --- | --- | --- |
| Linux, 16 processors, Go 1.27.5 on the path | no `language_version` | 1.27.5, the machine's | 4.3 s (9.1 s in an earlier try) | 0.08 s |
| The same | `language_version: 1.26.0` | 1.26.0, downloaded | 8.5 s | 0.08 s |
| Container (Debian 12, 4 processors, 4 GB), no Go | no `language_version` | 1.27.5, the newest release, downloaded | 14.2 s | 0.11 s |
| The same | `language_version: 1.26.0` | 1.26.0, downloaded | 17.3 s | 0.2 to 0.3 s |

With Go on the path, `pre-commit` uses it and downloads none. Without it, `pre-commit` asks `go.dev` for the newest release and downloads that from `dl.google.com`. The hook works in both cases, and the Go that builds it differs.

**T013 uses the form with no `language_version`.** It is faster on the runner, and its cache is 61 MB smaller. A set version must also follow `go.mod`: with `language_version: 1.26.0` and `go 1.26.12` in `go.mod`, tried in a throwaway clone, the build fails with `go.mod requires go >= 1.26.12 (running go 1.26.0; GOTOOLCHAIN=local)`. The cost: each machine builds the hook with its own Go, not with one version.

The commands: on the runner, `pre-commit run --all-files` in the unchanged `lint` workflow. Elsewhere, `time pre-commit run --all-files`, three times, in a scratch repository whose config holds this hook alone, with `PRE_COMMIT_HOME` and `GOCACHE` set to empty folders.

**Not measured:**

- The real command on GitHub's runner. On one desktop it is timed below.
- A machine with a Go older than 1.26.0 on the path, macOS, and a repository that is private.

### The check of the whole tree

**The check from above took 15.9 and 15.8 seconds, in two runs.** It ran on 2026-12-26 with the package `layers` of T009, with `Children`, from a clone of the company umbrella and with no credentials. It made 15 reads one after another: 13 repositories, and the pins of `yggdrasil` and `asgard`. None failed. Nearly all of the time is the reads, about one second for each. So the time grows with each repository, and the limit of 20 seconds is near. T012 times the built command.

### The built command

**The check of the whole tree takes 5.6 to 6.4 seconds with reads side by side, and took 20.8 to 23.9 seconds one by one.** It ran on 2026-12-26 on a Linux desktop with 16 processors that was busy with other work, as `layers check --children` on a clone of the company umbrella, with public reads of GitHub, an empty `HOME` and no credentials.

| Form | Runs | Seconds |
| --- | --- | --- |
| One by one, first build of T012 | 3 | 21.5, 20.8, 21.1 |
| One by one, as merged | 3 | 22.3, 22.7, 23.9 |
| Up to eight side by side | 3 | 5.6, 5.8, 6.4 |

- The last two rows ran in turn, and their output and exit code were the same. The check made 22 reads of two fetches each when it was first timed one by one.
- One by one is over the limit of 20 seconds of T001. The founder then decided on reading side by side.
- The check of one leaf, with one layer above it, took 0.9 seconds.
- These times are those of the command. As a hook of `pre-commit` in a scratch repository, the check of a leaf printed a duration of 1.4 seconds.

### One private file over https

**A file of a private repository is fetched with the person's own credential helper, and nothing is asked.** The founder ran it against a small private repository, with GitHub's `gh` as the helper. The commands were the two fetches of T005 with the settings of T006, in a bash script. All seven checks passed:

1. No `insteadOf` rewrites the address, so it stays `https`.
2. Without a credential helper the fetch is refused.
3. With the helper, the list of files is fetched.
4. The wanted file is in the list.
5. The file itself is not there yet.
6. The second fetch brings that one file.
7. The file is there, with its size.

The founder reported no question at the terminal and no window. Not tried: another host than GitHub, and another helper than `gh`.

### The check against the script

Measured 2026-12-31, each repository at its `main` of that day; no `main` moved during the run. The script is `check_standards.py` of `ouroboric` at `6b3b9a9`, which is the file of tag `v0.1.0`. `ygg` is built from Odin `8976cd2` with Gungnir `bc4ba21`, the pins of this umbrella's `main` that day. The hook is Gungnir `v0.1.0`, as lint runs it. In each repository, with the arguments of its own `check-layers` hook:

```sh
python -I check_standards.py --root ouroboric-dev/ouroboric .   # PyYAML 6.0.4
ygg layers check ARGS                                          # --parent OWNER/NAME, --children
layers check ARGS                                              # the hook's command, built at v0.1.0
```

| Repository | Commit | Script | `ygg layers check` | Hook at `v0.1.0` | Date |
| --- | --- | --- | --- | --- | --- |
| `ouroboric` | `6b3b9a9` | passes | passes | passes | 2026-12-31 |
| `yggdrasil` | `23b2548` | passes | passes | passes | 2026-12-31 |
| `asgard` | `ab8c989` | passes | passes | passes | 2026-12-31 |
| `.github` | `09bab9e` | passes | passes | passes | 2026-12-31 |
| `mimir` | `7822d3d` | passes | passes | passes | 2026-12-31 |
| `ouroboric-packages` | `47b30f6` | passes | passes | passes | 2026-12-31 |
| `gungnir` | `620f656` | passes | passes | passes | 2026-12-31 |
| `odin` | `2ab3bbb` | passes | passes | passes | 2026-12-31 |
| `gleipnir` | `20d07c8` | passes | passes | passes | 2026-12-31 |
| `jormungandr` | `84960b1` | passes | passes | passes | 2026-12-31 |
| `midgard-react` | `09108d6` | passes | passes | passes | 2026-12-31 |
| `helheim-go` | `fa9ff7f` | passes | passes | passes | 2026-12-31 |
| `niflheim-local` | `37825ce` | passes | passes | passes | 2026-12-31 |
| `nidavellir-go` | `baf8727` | passes | passes | passes | 2026-12-31 |
| `havamal` | `4937f82` | passes | passes | passes | 2026-12-31 |
| `voluspa` | `b121223` | passes | passes | passes | 2026-12-31 |
| `bifrost` | `716115d` | passes | passes | passes | 2026-12-31 |

| Broken copy | Script | `ygg layers check` | Hook at `v0.1.0` |
| --- | --- | --- | --- |
| dropped-entry | fails: `yggdrasil:standards/hvergelmir/baseline.yaml: hvergelmir/baseline.yaml: guarded: drops standards/** from ouroboric` | fails: `yggdrasil:standards/hvergelmir/baseline.yaml: guarded: drops standards/** from ouroboric` | fails |
| id-twice | fails: `yggdrasil:standards/realms.md:149: duplicate rule ID YG-IF-01 (also in yggdrasil:standards/interfaces.md:11)` | fails: `yggdrasil:standards/realms.md:149: duplicate rule ID YG-IF-01 (also in yggdrasil:standards/interfaces.md:11)` | fails |
| weaker-word | fails: `yggdrasil:standards/hvergelmir/README.md:18: YG-HV-01 is a SHOULD but tightens OU-HV-02, a MUST` | fails: `yggdrasil:standards/hvergelmir/README.md:18: YG-HV-01 is a SHOULD but tightens OU-HV-02, a MUST` | fails |
| expired | fails: `yggdrasil:standards/urd/exceptions.yaml: EX-2026-900: expired after 2026-06-30` | fails: `yggdrasil:standards/urd/exceptions.yaml: EX-2026-900: expired after 2026-06-30` | fails |
| scope-nowhere | fails: `yggdrasil:standards/urd/exceptions.yaml: EX-2026-900: scope no-such-repository is not a repo below yggdrasil` | fails: `yggdrasil:standards/urd/exceptions.yaml: EX-2026-900: scope no-such-repository is not a repo below yggdrasil` | fails |
| odin-min-age | passes | fails: `odin:standards/hvergelmir/baseline.yaml: images.min_age_days: 7 loosens 14 (yggdrasil)` | fails |

The daily check had its [first green run started by the schedule](https://github.com/ouroboric-dev/ouroboric/actions/runs/52725082546) on 2026-12-30 at `3b63f0f`. It names all sixteen repositories below the company umbrella.

**`odin-min-age` differs.** The script reads the `standards/` of the umbrellas only, so it never reads a baseline in `odin`. The check reads it. The check is the stricter one. No repository but the two umbrellas has a `standards/` folder today. The founder accepted the difference on 2026-12-31, and R24 now lists it.

## Notes

Built outside the factory, by agent sessions with pull requests a person approves, test first, as the roadmap says for this initiative.

One spike comes before the tasks are written: the hook. On a branch of Gungnir, a command that only prints its version runs as a pre-commit hook in one repository's lint on GitHub. It answers whether Go is there, and how long the first and the cached run take. If it fails, how the check reaches a repository's lint must be decided again. A second, smaller proof fetches one private layer with an operator's own git settings.

The four open items of the frozen backlog about the script end with its removal: B-402 (`new-repo.sh`), B-403 (children that are not checked), B-404 (an expired exception of a child) and B-405 (a message about a chain in `AGENTS.md`, which is no longer checked). Closing them is a step in the tasks.
