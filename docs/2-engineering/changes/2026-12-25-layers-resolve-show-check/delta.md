---
title: "ygg resolves, shows and checks the layers delta"
status: proposed
date: 2026-12-25
related: ["proposal.md", "tasks.md", "../../../1-product/design/2026-12-23-layers-design.md"]
---

## Requirements

Words used below. A **layer** is a repository that another names as its `parent:`. The **chain** of a repository is its layers from the top down, and the repository itself last. A **child** of a layer is a repository that the layer lists (R4). The **tree below** a layer is its children, their children, and so on. The **checked repository** is the one whose folder the command was started in. The **head** of a repository is the newest commit of its default branch. The **check** is `layers check` and `ygg layers check`, which are one piece of code. The **script** is `check_standards.py` of the company umbrella.

### The hierarchy file, in Gungnir

- **R1** (added), in Gungnir `schema/hierarchy.schema.json` and `schema.Hierarchy`
  - Will read: `.ygg/guardrails/hierarchy.yaml` holds `version`, which MUST be `1`, and MAY hold `parent`, one address, and `children`, a list of addresses with no address twice. Any other key is refused, with the file and the key in the message. A file with no `parent` is that of the top of a tree. The file MUST be a regular file reached through no symbolic link, and any other is refused.
- **R2** (added), in Gungnir `docs/architecture.md`, a new part "Layers"
  - Will read: an address in the file is `https://<host>/<path>` or `ssh://[<user>@]<host>/<path>`. It is refused, before git starts, when it has another form, a password, a user name with `https`, a query, a fragment, an empty path, a `..` segment, white space or a control character. The message names the file and the key, and never prints a password.
  - Will read: two addresses name the same repository when host and path agree. A `.git` at the end, a `/` at the end, the scheme and the user are left out of the comparison. The host is compared without regard to case, and so is the path on `github.com`, as GitHub does it. An address in `.gitmodules` or of a remote `origin` is read the same way, and MAY also have the form `git@<host>:<path>`. A relative address in `.gitmodules` is resolved against the address of the repository that holds the file.
  - Scenario: `ext::sh -c id`, `file:///srv/x`, `../x`, `-u`, `http://github.com/a/b`, `git@github.com:a/b` and `https://me:word@github.com/a/b` as `parent:` are each refused, and no program was started.

### The chain, in Gungnir

- **R3** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the package `layers` works out the chain. It reads the checked repository from its working tree, its `parent:` at the head, and so on up to a repository with no `parent:`. A repository with no `hierarchy.yaml` is the top of its own tree. A ring of parents is refused with the names in it, and so is a chain of more than 100, both with exit code 2. A layer that cannot be read ends the command with exit code 2 and the layer's address; nothing is checked against a part of a chain.
- **R4** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the children of a layer are every submodule in its `.gitmodules` whose path is not `standards` or below it, and every entry of `children:`. A repository named by both is one child. `umbrella.yaml` is not read.
  - Reads now: the script takes the submodules for the chain, and only the children in `umbrella.yaml` for its check from above.
- **R5** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: when the checked repository has a `parent:` and that layer does not list it, the check reports a problem that names both. It prints the line to add to `children:` of the layer's `hierarchy.yaml`, as `- https://<host>/<path>`, and says that a submodule serves too.
  - Will read: the check learns the address of the checked repository from `--repo <owner>/<repository>` (the command `layers` only), else from `GITHUB_REPOSITORY`, else from the remote `origin`. `--repo` means `github.com`. `GITHUB_REPOSITORY` means the host of `GITHUB_SERVER_URL`, by default `github.com`. With a `parent:` or `--children` and no address, it ends with exit code 2 and says how to give one. A repository with neither needs no address.

### What the check compares, in Gungnir

- **R6** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the check reads the headings of `standards/**/*.md` of every repository of the chain, with the script's rules: the form of a heading, fenced blocks left out, an ID once in the chain, a prefix that belongs to the highest layer that uses it, and a `Tightens:` line that names rules above and no stronger word. A folder below `standards/` that holds `.git`, or that is a submodule, is not read. A project's own `standards/` counts, as the last level.
- **R7** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the check merges `standards/**/*.yaml` from the top down, with the script's rules: a list keeps every entry above, a mapping merges key by key, a scalar is equal, and a number moves only in its stricter direction. The direction of a number is a table in Gungnir with one entry, `images.min_age_days` of `hvergelmir/baseline.yaml`, higher. Any other number that differs is a problem that says that no direction is known for it. `urd/exceptions.yaml` is never merged. A problem names the file, the key and the layer that set the value.
  - Will read: a file that is not UTF-8, is no valid YAML, holds a key twice, is a symbolic link or is larger than 1 MiB is a problem that names it. The script accepts a key that is there twice; that is the one input on which the check is stricter.
- **R8** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the check reads `standards/urd/exceptions.yaml` of every repository of the chain, with the script's rules on fields, IDs, dates and the rule, which MUST be one of the same layer. A date with quotes and one without are the same. The last day that an exception covers is `expires`, in UTC.
  - Will read: an exception that has expired is an error for the repository that holds the record, a warning for a repository in its scope, and a warning for every layer above the holder.
  - Will read: the names in a `scope` are checked for the checked repository's own records only. With `--children`, a name that is not in the tree below is an error, and so is one that two repositories below have. Without it, a name that is not a child gives one warning, which says that `--children` checks it.
  - Reads now: the script reports an expired exception of a child as an error in the layer above (B-404), and checks every scope of the chain in every repository.
- **R9** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: `--parent <owner>/<repository>` means that repository on `github.com`. When it is given and `hierarchy.yaml` is absent, has no `parent:`, or names another repository or another host, the check reports a problem that names the wanted layer and the one it found, or `none`. It then goes on with the chain that the file gives. A value with another form is exit code 2, and nothing is read.
  - Will read: without `--parent`, a repository with no `parent:` passes as the top of its own tree.
  - Scenario: `parent: https://git.example/ouroboric-dev/yggdrasil` with `--parent ouroboric-dev/yggdrasil` is a problem that names both hosts.
- **R10** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: when the checked repository has a `parent:`, the check looks for its code owners file where GitHub does: `.github/CODEOWNERS`, `CODEOWNERS`, `docs/CODEOWNERS`, the first that exists. It warns once when there is none, or when the last line that covers `.ygg/guardrails/hierarchy.yaml` names no owner, or when no line covers it. A line such as `* @org/team` covers it. The warning says `no code owners entry for .ygg/guardrails/` and changes no exit code. With no `parent:` there is no such warning. The check says nothing about a ruleset.

### The check from above, in Gungnir

- **R11** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: `--children` checks the checked repository and then every repository of the tree below it, at every depth, each at its head. The checked repository's own level is its working tree, so a change to a rule is compared with the tree before it merges. For each repository below, the check reports: a `parent:` that is missing or names another layer than the one that lists it; the problems of R6 and R7 that its own files cause; and those of R8, where one that has expired is a warning. It gives no warning of R10 for a repository below. A problem is reported once, for the repository whose file holds it.
  - Will read: each submodule that is a child of the checked repository is also checked at the commit that the index pins, when that is not its head. A submodule with no commit in the index is a problem.
  - Will read: a repository that is found twice in the tree is a problem that names both layers that list it. Each repository is read once.
  - Will read: it prints one line for each repository below, `ok` or its problems. A repository that cannot be read is named, the others are still checked, and the exit code is not 0.
- **R12** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: for each repository below whose layer is on `github.com`, `--children` also reads `.pre-commit-config.yaml` at the head. A hook `check-layers` in it whose `args` do not name that layer with `--parent` is a problem: `<repository>: its check-layers hook does not hold --parent <owner>/<repository>`. What a file with no such hook means is open (q1).
  - This replaces the last sentence of the risk "What is left for that case" in the proposal, which said that nothing reports such a hook. It costs one more small file for each repository, in a fetch that is made anyway.

### Reading a layer, in Gungnir

- **R13** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: a layer is fetched into a new folder outside every repository, which is removed when the command ends. Nothing is kept for the next command. Only the files that the check reads are fetched, and they are read as git objects: no file of a layer is checked out, so no filter that a layer or the operator's settings name can run.
  - Will read: this fetch, and no other git call of `ygg`, uses the operator's own git settings and credential helper. It allows the transports `https` and `ssh` only, also when the operator's settings rewrite an address. It runs no hook, follows no submodule, and never asks at the terminal: a `ssh` that wants a passphrase or a new host key fails. Each git command ends after 60 seconds, with everything that it started.
  - Will read: git's environment has none of the variables that tie git to a repository, such as `GIT_DIR` and `GIT_INDEX_FILE`, since a hook sets them for the repository that is being committed. It has none of the credential variables that Gungnir and Odin know by name: `CLAUDE_CODE_OAUTH_TOKEN`, `OPENROUTER_API_KEY` and `YGG_TRACKER_TOKEN`. Other names are open (q2).
  - Will read: a failure names the repository and the one line of git that says what failed, with any password in an address taken out. A symbolic link among the files, more than 1,000 files or more than 10 MiB in one repository is a problem that names it.
- **R14** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: every text that comes from a file of a repository is printed with its control characters, and the characters that change the direction of writing, as `\u....`. The check and `ygg layers show` run nothing that a layer's text says.

### The command and the hook, in Gungnir

- **R15** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the command `layers check [--children] [--parent <owner>/<repository>] [--repo <owner>/<repository>] [<dir>]` checks the repository that holds `<dir>`, by default the current folder. A problem is one line, `layers: <repository>:<file>: <message>`, and a warning has `warning:` before its message. The last line is `layers: ok (<n> warnings); chain: ouroboric > yggdrasil > odin`, or `layers: <n> problems; chain: ...`. The chain is printed in both. The exit code is 0 with no problem, 1 with one, and 2 when it could not check and found none, or on bad usage.
- **R16** (added), in Gungnir `.pre-commit-hooks.yaml`
  - Will read: Gungnir offers one hook, `check-layers`, which runs `layers check` once for a commit, on no file names, always, and shows its output also when it passes, so that the chain and the warnings are seen. A repository adds `--parent` and `--children` in its `args`. The hook is used at a tag of Gungnir. The first tag is `v0.1.0`.

### The commands of an operator, in Odin

- **R17** (added), in Odin `docs/architecture.md` and `README.md`
  - Will read: `ygg layers check [--children] [--parent <owner>/<repository>]` is the check of R15 on the repository that holds the current folder, with the same lines but the first word `ygg layers`, and the same exit codes. `ygg layers` alone, and with an unknown word, prints the group's help and exits 2; `ygg layers --help` exits 0. The commands read no `factory.yaml` and change no file of the repository.
- **R18** (added), in Odin `docs/architecture.md` and `README.md`
  - Will read: `ygg layers show` prints four parts for the repository that holds the current folder:
    1. the chain from the top, each layer with its address and the commit that was read, and the last with `working tree`;
    2. each rule, under the layer that owns it: ID, word and title;
    3. each merged data file, with the layer that set each value and each list entry;
    4. the exceptions in force: those of the chain that have not expired and whose scope covers the repository, with ID, rule, layer and last day.
  - Will read: a part with nothing in it says `none`. A repository with no address (R5) is shown too; its exceptions are then all that have not expired, each with its scope. When the check would find a problem in the rules, the data or the link, the last line says how many, and names `ygg layers check`; the exit code is 0. When a layer cannot be read, it prints the refusal of R3 and nothing else, and exits 2.
- **R19** (modified), in Odin `docs/architecture.md`, the part on `guardrail-change`
  - Will read: in a run, a change to any path at or below `.ygg/guardrails`, and to a path `.ygg` that is no folder, stops at `guardrail-change`, in a repository with a `guardrails.yaml` and in one without. No entry of a list can take it off. The reason that is shown, when no entry gives one, is `where the repository sits in the layers, and what guards it`. The rule holds for a landing and for the move of a pointer. The text of the approval point says that the paths are guarded by a `guardrails.yaml` or by Odin itself. A file that a task adds there stops too.
  - Reads now: a repository with no `guardrails.yaml` guards nothing, and in the others the list alone guards itself.
  - Scenario: in a repository with no `guardrails.yaml`, a task replaces the folder `.ygg` with a symbolic link. The run stops, and names `.ygg`.

### Ouroboric's tree

- **R20** (added), in each repository of the tree
  - Will read: seventeen repositories hold `.ygg/guardrails/hierarchy.yaml`. The company umbrella names no parent, and lists `.github`, `mimir` and `ouroboric-packages`. `yggdrasil`, `asgard` and those three name `ouroboric` as `parent:`. The eleven submodules of `yggdrasil` name `yggdrasil`. `task-tracker` and the forks hold no such file.
- **R21** (modified), in both baselines
  - Will read: `standards/hvergelmir/baseline.yaml` of Yggdrasil and of Ouroboric hold `.ygg/guardrails/**` beside their entries of today. Yggdrasil's gains it first.
- **R22** (modified), in each repository's lint, and the company's daily check
  - Will read: each of the seventeen runs `check-layers`. Below the top its `args` hold `--parent` with the layer of R20. The two umbrellas' `args` also hold `--children`. The company umbrella also runs its hook once a day, from a workflow with read access to its own contents alone, through `make check-layers`. So one tag and one list of arguments serve both.
  - Reads now: fifteen repositories run `check-standards` at `v0.1.0`, the company umbrella runs its own copy, and `bifrost` runs neither.
- **R23** (modified), in the company's `scripts/templates/ci/README.md`, `add-ci.sh` and `new-repo.sh`
  - Will read: the base CI has a piece `layers`, whose `args` hold the one mark `@PARENT@`. `add-ci.sh --parent <owner>/<repository>` adds the piece and puts the name in place of the mark, with `--add layers` too. The piece without `--parent`, a mark in any other piece, and a value of another form are each refused with exit code 2, and nothing is written.
  - Will read: `new-repo.sh` takes `--parent` too, and else the key `parent` of the organisation's config, which is `ouroboric-dev/ouroboric` for `ouroboric-dev`. With one, the first commit holds a `hierarchy.yaml` that names it, and the piece. Then the script prints the line that the layer above must add, and that lint fails until it is there. With none it writes neither. With `--private` the config's key is not used, so a private repository gets a parent only when the command line names it.
  - Reads now: every piece is a fixed text, and `new-repo.sh` writes nothing about standards (B-402).

### The end of the script

- **R24** (removed), in the company umbrella
  - Reads now: `scripts/check_standards.py`, its test, its test data, its hook `check-standards`, its part of `pyproject.toml` and the piece `standards`; and the hook in fifteen repositories.
  - They are removed as the last step, when both of these are shown and written down:
    1. **The same verdicts.** On one day, for each of the seventeen repositories at its head, the script and the check both pass, or both fail for the same rule, data file or exception. Three things are left out, because the design or a decision ends them: an expired exception of a child, which is a warning now; the "Standards" list of `AGENTS.md`; and the children that the script never checked.
    2. **The daily check.** A green run on its schedule whose output names all sixteen repositories below the company umbrella.
  - `brand_copy.py` and the hook `check-brand` stay in the same package. The tags `v0.1.0` and `v0.2.0` stay, so a repository that still pins one keeps working.
- **R25** (modified), in the documents
  - Will read: the company's `standards/README.md`, `standards/one-way-in.md` and `standards/hvergelmir/README.md`, its table of scripts, the base CI page, and a note at §9.5 of the tree and standards design say that the chain comes from `hierarchy.yaml` and that `check-layers` checks it. The "Standards" lists in `AGENTS.md` stay, as an aid for readers.
  - Will read: §5.9 of the layers design says that `--parent` takes the place of `--root` in each repository's lint, and that the script stays until the daily check runs too.

## Leaves

- engine/gungnir
- engine/odin
- the yggdrasil umbrella
- the company umbrella
- the other thirteen repositories of the tree: one `hierarchy.yaml` and one hook entry each, and no code

## The author's calls, which the founder may overrule

- **`--parent` that a hook lost is an error of the check from above** (R12). It is cheap, and it closes a gap that the proposal only named.
- **The check reads git objects and checks nothing out** (R13). The proposal says that only the files it reads are checked out. This is narrower: a filter in the operator's settings, such as Git LFS, never runs on a layer's file.
- **A child that cannot be read is no pass** (R11). The script skips a private child with a warning. An umbrella with a private child then needs a credential for git in its lint, as decided for a private layer. No repository of the tree is private.
- **A scope is checked where the record is** (R8). To check it in every repository, each lint would have to read the whole tree. The layer that holds the record finds a wrong name in its own lint.
- **A line for everything counts as a code owners entry** (R10), because GitHub then asks those owners.
- **`--repo` is a flag of the command `layers` only** (R5). The script has it, and a clone with a local `origin` needs it. An operator's `ygg layers check` has only the names that were decided.
- **A link, a key that is there twice and a very large file are problems** (R7, R13). The two umbrellas' data files have none today, and no other repository of the tree has a `standards/` folder.
- **`ygg layers show` exits 0 when a rule is broken** (R18). It shows; the check judges.
- **The `layers` piece uses the mark `@PARENT@`, and an organisation's config gains the key `parent`** (R23). A private repository does not take that key, because its layer would have to list it, and that list is public.
- **Gungnir's first tag is `v0.1.0`** (R16).

## What stays a risk

- A pull request that removes `parent:` and the hook's `--parent` together passes its own lint, as the proposal says. The daily check then reports the lost link.
- GitHub sends the news of a failed scheduled run to one person, the one who last changed the schedule, and stops the schedules of a public repository after 60 days with no activity in it.
- A repository runs the check of the tag that it pins. New rules bind at once, but a new kind of check binds when the tag moves.

## Open questions

- **q1:** What does the check from above say about a repository that runs no `check-layers` hook at all? Removing the hook is one more way to lose `--parent`. Proposed: a problem when the repository has a `.pre-commit-config.yaml` without the hook, and a warning when it has no such file, since a company may run the check in another way. In both cases the repository's rules and its link are still checked from above.
  (Who can answer: the founder, because it sets how strict a guardrail is)
- **q2:** Which other variables does the fetch drop? The decision says that its environment holds no credential variable. `ygg layers` and Gungnir's command read no config, so they cannot know the name that a tracker's `token_env` gives, and git would inherit such a variable when the shell exports it. Dropping every variable whose name looks like a secret would also drop `GH_TOKEN`, which the GitHub command line's credential helper reads. Proposed: drop the three known names, and say on Odin's page that a `token_env` variable set in the shell reaches git in this one fetch.
  (Who can answer: the founder, because it narrows a decision about credentials)
