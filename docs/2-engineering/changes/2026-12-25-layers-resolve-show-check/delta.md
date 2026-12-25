---
title: "ygg resolves, shows and checks the layers delta"
status: accepted
date: 2026-12-25
related: ["proposal.md", "tasks.md", "../../../1-product/design/2026-12-23-layers-design.md"]
---

## Requirements

Words used below. A **layer** is a repository that another names as its `parent:`. The **chain** of a repository is its layers from the top down, and the repository itself last. A **child** of a layer is a repository that the layer lists (R4). The **tree below** a layer is its children, their children, and so on. The **checked repository** is the one whose folder the command was started in. The **head** of a repository is the newest commit of its default branch. The **check** is `layers check` and `ygg layers check`, which are one piece of code. The **script** is `check_standards.py` of the company umbrella.

### The hierarchy file, in Gungnir

- **R1** (added), in Gungnir `schema/hierarchy.schema.json` and `schema.Hierarchy`
  - Will read: `.ygg/guardrails/hierarchy.yaml` holds `version`, which MUST be `1`, and MAY hold `parent`, one address, `children`, a list of addresses with no address twice, `joining` (R26), a list with no repository twice, `left` (R27), and `hosts` (R11), a list of host names, each with a port or without, and with no pattern. A repository that is written in two ways is there twice (R2). Any other key is refused, with the file and the key in the message. A file with no `parent` is that of the top of a tree. The file is read as strict YAML (R7) and MUST be a regular file in regular folders. A file that breaks any of this is refused, in a working tree and in a commit alike. It never counts as absent.
- **R2** (added), in Gungnir `docs/architecture.md`, a new part "Layers"
  - Will read: an address in the file is `https://<host>/<path>` or `ssh://[<user>@]<host>/<path>`. It is refused, before git starts, when it has another form, a password, a user name with `https`, a query, a fragment, an empty path, white space or a character that does not print, such as a control character. Each segment of the path is judged decoded, because git decodes the path of an `ssh://` address and a server that of an `https` one: a segment is refused when it is then empty, `.` or `..`, or holds a `/`, a character that does not print or bytes that are not UTF-8. So `a%2F..%2Fb` and `a%0ab` are refused, and `%20` is allowed. Host and user hold only letters, digits, `.`, `-` and `_`, and neither starts with `-`. A host has no empty part before, between or after its dots, so `git.example.` is refused, and it MAY end in a port. The message names the file and the key, and never prints a password.
  - Will read: two addresses name the same repository when host and path agree. The path is compared decoded, so `%61` is `a`. A `.git` at the end, a `/` at the end, the scheme and the user are left out of the comparison. The host is compared without regard to case, and so is the path on `github.com`, as GitHub does it. An address in `.gitmodules` or of a remote `origin` is read the same way, and MAY also have the form `git@<host>:<path>`. That form is fetched as it is written, because git asks the server for `<path>` with it and for `/<path>` with `ssh://`; nothing in it is decoded. A relative address in `.gitmodules` is resolved against the address of the repository that holds the file, and keeps the form of that address.
  - Will read: the comparison has a limit on a plain ssh server, where a path may be below a home folder. `git@h:a/b` and `ssh://git@h/a/b` count as the same repository there, and so do `ssh://alice@h/~/x` and `ssh://bob@h/~/x`, and each may be another folder. On GitHub and GitLab they are the same.
  - Scenario: `ext::sh -c id`, `file:///srv/x`, `../x`, `-u`, `http://github.com/a/b`, `git@github.com:a/b` and `https://me:word@github.com/a/b` as `parent:` are each refused, and no program was started.

### The chain, in Gungnir

- **R3** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the package `layers` works out the chain. It reads the checked repository from its working tree, its `parent:` at the head, and so on up to a repository with no `parent:`. A repository with no `hierarchy.yaml` is the top of its own tree. A ring of parents is refused with the names in it, and so is a chain of more than 100, both with exit code 2. A ring is named by its repositories in order, and a chain that is too long by its first and its last. An invalid `hierarchy.yaml` is exit code 2 too, in the checked repository and in a layer. A layer that cannot be read ends the command with exit code 2 and the layer's address; nothing is checked against a part of a chain.
- **R4** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the children of a layer are every submodule in its `.gitmodules` whose path is not below `standards/`, and every entry of `children:`. A repository named by both is one child. `umbrella.yaml` is not read.
  - Will read: a `.gitmodules` that does not parse is a problem of the repository that holds it. So is a submodule in it with no path, with no address, or with an address that R2 refuses, and the message names the submodule. None of them is skipped in silence.
  - Reads now: the script takes the submodules for the chain, and only the children in `umbrella.yaml` for its check from above. It drops a submodule that has no address.
- **R5** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: when the checked repository has a `parent:` and that layer does not list it, the check reports a problem that names both. It prints the line to add to `children:` of the layer's `hierarchy.yaml`, as `- https://<host>/<path>.git`, and says that a submodule serves too. The `.git` is there because some hosts, such as GitLab, answer the address without it with a redirect, which the fetch does not follow (R13).
  - Will read: the check learns the address of the checked repository from `--repo <owner>/<repository>` (the command `layers` only), else from `GITHUB_REPOSITORY`, else from the remote `origin`. `--repo` means `github.com`. `GITHUB_REPOSITORY` means the host of `GITHUB_SERVER_URL`, by default `github.com`. With a `parent:` or `--children` and no address, it ends with exit code 2 and says how to give one. A repository with neither needs no address.

### What the check compares, in Gungnir

- **R6** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the check reads the headings of `standards/**/*.md` of every repository of the chain, with the script's rules: the form of a heading, fenced blocks left out, an ID once in the chain, a prefix that belongs to the highest layer that uses it, and a `Tightens:` line that names rules above and no stronger word. A file that cannot be read, or that is not UTF-8, is a problem that names it. A project's own `standards/` counts, as the last level.
  - Will read: a submodule below `standards/`, or a folder there that holds `.git`, is not read, as the design says. It is a problem when it stands where the check expects a file or a folder above one: at `standards`, at `standards/urd`, or at or above the path of a data file of a layer above, such as `standards/hvergelmir`.
  - Will read: a symbolic link is a problem that names it, wherever it stands: at `standards` or anything below it, at `.ygg`, at `.ygg/guardrails` or anything below it, at `.gitmodules` and at `.pre-commit-config.yaml`. So is a submodule at any of these but below `standards/`, and a plain file where a folder belongs. This holds for a working tree and for a commit alike. None of them reads as `no rules` or `no layer above`.
  - Reads now: the script skips a linked folder in silence.
- **R7** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the check merges `standards/**/*.yaml` from the top down, with the script's rules: a list keeps every entry above, a mapping merges key by key, a scalar is equal, and a number moves only in its stricter direction. The direction of a number is a table in Gungnir with one entry, `images.min_age_days` of `hvergelmir/baseline.yaml`, higher. Any other number that differs is a problem that says that no direction is known for it. `urd/exceptions.yaml` is never merged. A problem names the file, the key and the layer that set the value.
  - Will read: every YAML file that the check reads is read as strict YAML. It is a problem that names the file, and the line where there is one, when the file is not UTF-8, does not parse, is larger than 1 MiB, or holds a second document, a key twice, a key that is no string, a tag of any kind, an anchor, an alias, a merge key `<<`, a number that is not finite, or more than 10,000 values. Each scalar, list and mapping is a value, and a key is none. The limit is there because a YAML reader may compare each key of a mapping with every other, which takes half a minute for 1 MiB of keys. Nothing of such a file is compared, and the check does not pass.
  - Will read: `.pre-commit-config.yaml` (R12) is the one exception. It is the format of `pre-commit`, so an alias is resolved in it, as `pre-commit` does. Everything else that this rule refuses is refused there too: a key twice, a second document, `<<`, a tag. So is an alias inside its own anchor. An alias counts as all that it stands for, so a file that holds more than 10,000 values, or more than 1 MiB of text, once its aliases are resolved is refused too. `pre-commit` takes the last of two `repos:` without a word, so a check that took the first would look at a hook that never runs.
  - Reads now: the script refuses a second document and an unknown tag. It accepts a key twice, resolves aliases and `<<`, and lets `.nan` pass every limit. So the check is stricter on these, on a link and on the size.
- **R8** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the check reads `standards/urd/exceptions.yaml` of every repository of the chain, with the script's rules: the file is a list of records, each with every field; an ID has its form and is there once in the chain; `rule` is a rule of the same layer; `scope` is a list of names, or `*` alone; and `expires` is not before `date`. A date with quotes and one without are the same. The last day that an exception covers is `expires`, in UTC.
  - Will read: an exception that has expired is an error for the repository that holds the record, a warning for a repository in its scope, and a warning for every layer above the holder.
  - Will read: a name in a `scope` that is no repository below the layer that holds the record is an error, for a record of any layer of the chain and in every repository, as in the script. When a record names a repository, the check walks the tree below the holder until each name is found. A name that a layer lists counts, also when that repository cannot be read. When a name is not found and a repository below could not be read, the check could not check: exit code 2, with both named. The message for a name that is not found names the record and the layer that holds it. With `*` alone there is no walk. With `--children`, a name that two repositories below have is a problem too.
  - Reads now: the script reports an expired exception of a child as an error in the layer above (B-404), and takes the day from the machine's own clock and time zone.
- **R9** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: `--parent <owner>/<repository>` means that repository on `github.com`. When it is given and `hierarchy.yaml` is absent, has no `parent:`, or names another repository or another host, the check reports a problem that names the wanted layer and the one it found, or `none`. It then goes on with the chain that the file gives. A value with another form is exit code 2, and nothing is read.
  - Will read: without `--parent`, a repository with no `parent:` passes as the top of its own tree.
  - Scenario: `parent: https://git.example/ouroboric-dev/yggdrasil` with `--parent ouroboric-dev/yggdrasil` is a problem that names both hosts.
- **R10** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: when the checked repository has a `parent:`, the check looks for its code owners file where GitHub does: `.github/CODEOWNERS`, `CODEOWNERS`, `docs/CODEOWNERS`, the first that exists. It warns once when there is none, or when the last line that covers `.ygg/guardrails/hierarchy.yaml` names no owner, or when no line covers it. A line such as `* @org/team` covers it. The warning says `no code owners entry for .ygg/guardrails/` and changes no exit code. With no `parent:` there is no such warning. The check says nothing about a ruleset.

### The check from above, in Gungnir

- **R11** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: `--children` checks the checked repository and then every repository of the tree below it, at every depth, each at its head. The checked repository's own level is its working tree, so a change to a rule is compared with the tree before it merges. For each repository below, the check reports: a `parent:` that is missing or names another layer than the one that lists it; the problems of R6 and R7 that its own files cause; those of R8, where one that has expired is a warning; those of R4 in its `.gitmodules`; those of R12; and those of R26 in its own `joining`. It gives no warning of R10 for a repository below. The messages for the link are `its hierarchy.yaml names no parent; <layer> lists it` and `its hierarchy.yaml names <other>; <layer> lists it`. A problem is reported once, for the repository whose file holds it.
  - Will read: each submodule that is a child of the checked repository is also checked at the commit that the index pins, when that is not its head. A submodule with no commit in the index is a problem. The index is the one that git's `GIT_INDEX_FILE` names, when a hook sets it, so a pointer that is about to be committed is the one that is checked.
  - Will read: a repository that is found twice in the tree is a problem: `<repository> is listed twice, by <layer> and by <layer>`. A listing under a valid entry in `joining` does not count (R26): in the layers above, the problem of the missing link stands for it. A repository that is reached twice through one and the same layer is not listed twice, such as a child of a repository that is moving. Each repository is read once, and checked against each chain by which it was found.
  - Will read: it prints one line for each repository below, `ok` or its problems. A repository that cannot be read is named, the others are still checked, and the exit code is not 0.
  - Will read: a walk below a layer reaches only the layer's own host, the hosts of the children that it lists itself, and those under `hosts:` in its own `hierarchy.yaml`. The `hosts:` of a layer further down opens nothing for a walk that starts above it. A repository below on another host is a problem that names the repository, the host and the layer that lists it, and no request goes to that host. The message holds the line to add to `hosts:`. The walk of R8 has the same limit, from the layer that holds the record.
- **R12** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: for each repository below, `--children` also reads `.pre-commit-config.yaml` at the head, and compares the whole entry of the hook `check-layers`:
    1. exactly one hook in the file has that ID;
    2. its `repo` is Gungnir's address, `https://github.com/ouroboric-dev/gungnir`, compared as R2 says;
    3. its `rev` is a release tag, `v<number>.<number>.<number>`. A branch, a commit and any other word are not;
    4. the hook holds the keys `id` and `args` and no other, so no `entry`, `stages`, `alias` or `language`;
    5. its `args` hold `--parent` with the layer, once, and may hold `--children`, once, and nothing else. For a layer that is not on `github.com` they hold no `--parent`.
  - Will read: each difference is a problem that names the repository and the key, such as `odin: .pre-commit-config.yaml: check-layers: args do not hold --parent ouroboric-dev/yggdrasil`. A `rev` older than that of the checked repository's own entry is a warning. A file with no such hook is a problem, `.pre-commit-config.yaml: no check-layers hook`, and so is a repository with no such file, `no .pre-commit-config.yaml, so no check-layers hook`.
  - This replaces the last sentence of the risk "What is left for that case" in the proposal, which said that nothing reports a hook that lost its `--parent`. It costs one more small file for each repository, in a fetch that is made anyway.
- **R26** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: `joining` in a layer's `hierarchy.yaml` is a list of `repository`, an address, and `until`, a day. It says that the layer lists this child before the child names the layer.
  - Will read: an entry is valid when the repository is a child of the layer (R4), when `until` is today or later and at most 30 days after today, in UTC, and when the child at its head does not name the layer. An entry that is not valid is a problem of the layer that holds it, and it has no effect. The messages are `joining: <repository> is no child of <layer>`, `joining: <repository>: <day> is more than 30 days ahead`, `joining: <repository>: <day> is over` and `joining: <repository> names <layer> already; take the entry out`. So a child that is linked cannot be given an entry: the pull request that adds one fails.
  - Will read: the first three are found in every check of the layer. The fourth needs the child, so it is found with `--children`. A check from above judges the entries of every layer below it in the same way, at the head of that layer and not at a pinned commit.
  - Will read: **in the check of the layer that holds it,** a valid entry softens. A commit of the child that does not name the layer is checked in full against the chain by which it was found, and so is all that is below it. Every problem that this finds, the missing link among them, is printed as a warning, with the rule, the file or the key that it names. Three things stay what they are: an invalid `hierarchy.yaml`, a repository that cannot be read, and a host that the walk may not reach (R11). The entry gives a warning of its own: `joining: <repository> is not bound by <layer> until it names it; last day <day>`.
  - Will read: **in the check of every layer above that one,** an entry softens nothing. The missing link, each rule that the child breaks and each problem below the child are errors there until the child has joined. The message for the link is `<repository> is joining: <layer> lists it until <day>, and it does not name <layer> yet`. Each other problem of the child, and of what is below it, ends in `(joining: <layer> lists <repository> until <day>)`.
  - Will read: a new day is a change of a guarded file (R19), which a person approves. The check cannot tell a renewed entry from a new one.
  - Will read: the child's own check takes no notice of `joining`. Listed is listed (R5).
  - **To add a repository:**
    1. The layer lists it, with an entry in `joining`. Its lint passes, with warnings that show what the repository must mend. The check of every layer above fails from here on.
    2. The repository gains its `hierarchy.yaml` and its hook in one pull request. Its lint passes, since the layer lists it. When it has children of its own, its hook holds `--children` from the start.
    3. The layer takes the entry out, and moves the pointer when the child is a submodule. Every check passes again.
  - **To move a repository from A to B:**
    1. B lists it, with an entry in `joining`.
    2. The repository changes `parent:` and `--parent` in one pull request.
    3. B takes the entry out, and moves the pointer when the child is a submodule. A takes the repository off its list; it needs no entry. When one of the two is above the other, the lower one goes first, because the check of the upper one sees both. Otherwise the order is free.
  - **To take a repository out of the tree:**
    1. Each record of an exception that names it in `scope` loses the name, in the layer that holds the record. Else that scope names no repository (R8), and the lint of the holder and of everything below it fails. A move needs this too, before its first step, when the record is held by A or by a layer above A, and that layer is not above B.
    2. The layer takes it off its list.
    3. The repository drops `parent:` and its hook's `--parent` in one pull request.
    4. Each layer above the one that listed it confirms the removal (R27).
  - Each of these pull requests passes its own `lint`, with no admin bypass, and is approved by the person who approves for that repository. To finish a joining, or a move inside a layer, nobody needs a pull request in that layer. A layer that the repository leaves, also by a move to a place that is not below it, confirms that it has gone (R27).
  - While a repository is added or moved, these checks fail, and with them the other pull requests of that repository:
    - of every layer above the one that lists it, from the first step until the entry is out;
    - of the layer that lists it, from the step in which the repository names it until the entry is out;
    - in a move, of A and of every layer above it, from the step in which the repository names B until A takes it off.
  - When a repository is taken out, its own check fails between the second step and the third, and that of each layer above fails from the second step until it confirms (R27).
  - A layer that has more than one such step to make at a time makes them in one pull request, because each alone would fail for the other.
  - What a layer above must do for the new repository, it does before the first step: a host that it does not name yet under `hosts:` (R11), and the records of the first step of taking out. In between, its own pull requests fail.

- **R27** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: with `--children`, the check reports a repository that has disappeared from the list of a lower layer. It compares two sets:
    1. **the approved tree:** the children that the checked repository still lists, each at the commit that the *default branch* of the checked repository pins, and from each such commit on, everything that it lists, down through the commits that it pins;
    2. **the tree of now:** every repository that the walk of R11 finds, from the working tree and the heads.
  - Will read: a repository that is in the first and not in the second is an error, `<repository> is gone: <layer> listed it at <commit>, which <checked repository> pins, and lists it no longer`. When a layer that has children is gone, there is one error, for that layer, and it names what was below it. A repository that is still listed anywhere below the checked repository is not gone, so a move inside it gives no error.
  - Will read: **the lower layer cannot choose what it is compared with.** Only a pull request in the checked repository moves its pin, and the pin that counts is that of the default branch, not the one in the working tree. So a pull request that only moves the pin past the removal fails, with the error above. A person who approved it unread would otherwise see two commit IDs and no name.
  - Will read: **a rightful removal is confirmed** under `left:` in the `hierarchy.yaml` of the checked repository, a list of addresses with none there twice. A repository that is named there is not reported, nor is what was below it. An entry whose repository is still below, or is back, is a problem, `left: <repository> is still below <checked repository>`, and so a removal cannot be confirmed before it happens. An entry that no longer matters, because the pin has moved, gives a warning that it can go.
  - Will read: the file is guarded in a run (R19), so a person approves the line, in a pull request that shows the name of the repository. The history of the file is the lasting record.
  - Will read: each layer above confirms for itself, because each has a pin of its own. The `left:` of a lower layer counts for that layer alone. What the checked repository takes off its own list needs no entry: its own approver sees that line.
  - Will read: with `joining` (R26), a listing with an entry is a listing, so the repository is not gone, and the errors of R26 stand. `left:` does not silence them. A joining that is given up gives no error, when the repository was not in the approved tree. A repository that comes back under a layer while `left:` still names it needs the entry taken out; its own joining does not wait for that.
  - Will read: a child that is no submodule has no pin, so what it lists is not compared. The check warns when such a child has children of its own: `<layer> has no pinned commit; a repository that leaves its list is not reported`. A repository that is below now and is not in the approved tree yet gives a warning that a move of the pin would add it.
  - Will read: a commit of the approved tree that cannot be read ends as R11 says for a repository that cannot be read. Moving the pin does not mend that, since the old pin is the one that counts. The way out needs no admin bypass: the checked repository takes the child off its list, and lists it again in a second pull request.
  - **A rightful removal, step by step,** for `leaf` under `mid` under `top`:
    1. `mid` takes `leaf` off its list. `mid` passes; `top` fails from here on, and names `leaf`.
    2. `leaf` drops `parent:` and `--parent`.
    3. `top` adds `leaf` under `left:` and moves its pin of `mid`, in one pull request. It passes, and so does every check.
    4. `top` takes the entry out, in any later pull request.

### Reading a layer, in Gungnir

- **R13** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: a layer is fetched into a new folder outside every repository, which is removed when the command ends. Nothing is kept for the next command. Only the files that the check reads are fetched, and they are read as git objects: no file of a layer is checked out, so no filter that a layer or the operator's settings name can run.
  - Will read: this fetch, and no other git call of `ygg`, uses the operator's own git settings and credential helper. It allows the transports `https` and `ssh` only, also when the operator's settings rewrite an address. It runs no hook, follows no submodule, and never asks at the terminal: a `ssh` that wants a passphrase or a new host key fails, and no window opens. So the fetch has no askpass program, from the environment or the settings, git's credential helpers are told not to interact, and `BatchMode=yes` is added to the operator's own ssh command, from `GIT_SSH_COMMAND`, `core.sshCommand` or `GIT_SSH`, when that is OpenSSH. Each git command ends after 60 seconds, with everything that it started.
  - Will read: a credential goes to the host that was asked for and to no other. The fetch follows no redirect, so an address that the host redirects is a failure, and a person corrects it: `<address>: the host redirects this address, and no redirect is followed. Write the address it leads to; often it is this one with .git at the end`. A `http.extraHeader` and a `http.cookieFile` that the operator set for every host are left out. One exception: a host for which the operator set a header of its own gets that one and the common one too, because git offers no way to clear only the second.
  - Will read: git calls on the checked repository use none of the operator's settings, and run with `core.fsmonitor=false` and no hooks, since that repository's own config could name a program. They name that one folder as `safe.directory`, because the operator's own setting of it is lost: else git refuses a folder of another owner, as in a container. With no hook and no program of its config run, nothing of the other owner is run by it.
  - Will read: git's environment has none of the variables that tie git to a repository, such as `GIT_DIR` and `GIT_INDEX_FILE`, since a hook sets them for the repository that is being committed. `GIT_INDEX_FILE` is kept for one call alone, the one that reads the index of the checked repository (R11). It has none of the credential variables that Gungnir and Odin know by name: `CLAUDE_CODE_OAUTH_TOKEN`, `OPENROUTER_API_KEY` and `YGG_TRACKER_TOKEN`. No other variable is dropped, so a tracker's `token_env` variable that is set in the shell reaches git in this one fetch. Odin's page says so.
  - Will read: a failure names the repository and the one line of git that says what failed, with any password in an address taken out.
  - Will read: the limits hold before a byte is used. More than 1,000 files is found from the list of names, before they are fetched. A fetch that writes more than 10 MiB is stopped by the system, through a limit on the size of a file that git cannot raise. Shells count that limit in units of 512 or of 1,024 bytes, so on some systems it stops at 20 MiB; the size of what came is asked too, and more than 10 MiB is refused everywhere. The sizes of the files, unpacked, are asked before any is read: more than 1 MiB for one or 10 MiB for all is refused. A repository over a limit counts as one that cannot be read (R3, R11), and the message names it and the limit.
- **R14** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: every text that comes from a file of a repository is printed with its control characters, and the characters that change the direction of writing, as `\u....`. The check and `ygg layers show` run nothing that a layer's text says.

### The command and the hook, in Gungnir

- **R15** (added), in Gungnir `docs/architecture.md` §Layers
  - Will read: the command `layers check [--children] [--parent <owner>/<repository>] [--repo <owner>/<repository>] [<dir>]` checks the repository that holds `<dir>`, by default the current folder. A problem is one line, `layers: <repository>:<file>: <message>`, and a warning has `warning:` before its message. The last line is `layers: ok (<n> warnings); chain: ouroboric > yggdrasil > odin`, or `layers: <n> problems; chain: ...`. The chain is printed in both. The exit code is 0 with no problem, 1 with one, and 2 when it could not check and found none, or on bad usage. An unknown option, an option given twice, a value of the wrong form, two folders, and a `<dir>` that is no folder or is in no repository are bad usage.
  - Will read: the command has no option, no variable and no setting that changes where a layer is read from, which day it is, or which transports are allowed. Its tests give these to the function behind the command, and nothing in the built program can.
- **R16** (added), in Gungnir `.pre-commit-hooks.yaml`
  - Will read: Gungnir offers one hook, `check-layers`, which runs `layers check` once for a commit, on no file names, always, and shows its output also when it passes, so that the chain and the warnings are seen. A repository adds `--parent` and `--children` in its `args`. The hook's own file sets `stages: [pre-commit]`. Without it, `default_stages: [manual]` in a repository's lint config stops the hook from running, and leaves its entry as it was. The hook is used at a tag of Gungnir. The first tag is `v0.1.0`.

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
  - Will read: in a repository that holds `.ygg/guardrails/hierarchy.yaml` before the change, `.pre-commit-config.yaml` is guarded by Odin in the same way. The reason that is shown is `the hook that checks the layers`.
  - Reads now: a repository with no `guardrails.yaml` guards nothing, and in the others the list alone guards itself.
  - Scenario: in a repository with no `guardrails.yaml`, a task replaces the folder `.ygg` with a symbolic link. The run stops, and names `.ygg`.

### Ouroboric's tree

- **R20** (added), in each repository of the tree
  - Will read: seventeen repositories hold `.ygg/guardrails/hierarchy.yaml`. The company umbrella names no parent, and lists `.github`, `mimir` and `ouroboric-packages`. `yggdrasil`, `asgard` and those three name `ouroboric` as `parent:`. The eleven submodules of `yggdrasil` name `yggdrasil`. `task-tracker` and the forks hold no such file.
- **R21** (modified), in both baselines
  - Will read: `standards/hvergelmir/baseline.yaml` of Yggdrasil and of Ouroboric hold `.ygg/guardrails/**` and `.pre-commit-config.yaml` beside their entries of today. Yggdrasil's gains it first.
- **R22** (modified), in each repository's lint, and the company's daily check
  - Will read: each of the seventeen runs `check-layers`. Below the top its `args` hold `--parent` with the layer of R20. The two umbrellas' `args` also hold `--children`. The company umbrella also runs its hook once a day, from a workflow with read access to its own contents alone, through `make check-layers`. So one tag and one list of arguments serve both.
  - Reads now: fifteen repositories run `check-standards` at `v0.1.0`, the company umbrella runs its own copy, and `bifrost` runs neither.
- **R23** (modified), in the company's `scripts/templates/ci/README.md`, `add-ci.sh` and `new-repo.sh`
  - Will read: the base CI has a piece `layers`, whose `args` hold the one mark `@PARENT@`. `add-ci.sh --parent <owner>/<repository>` adds the piece and puts the name in place of the mark, with `--add layers` too. The piece without `--parent`, a mark in any other piece, and a value of another form are each refused with exit code 2, and nothing is written.
  - Will read: `new-repo.sh` takes `--parent` too, and else the key `parent` of the organisation's config, which is `ouroboric-dev/ouroboric` for `ouroboric-dev`. With one, the first commit holds a `hierarchy.yaml` that names it, and the piece. Then the script prints the line that the layer above must add, and that lint fails until it is there. With none it writes neither, and prints `<repository> is under no layer: no rule from above binds it, and no layer checks it`. With `--private` the config's key is not used, so a private repository gets a parent only when the command line names it.
  - Reads now: every piece is a fixed text, and `new-repo.sh` writes nothing about standards (B-402).

### The end of the script

- **R24** (removed), in the company umbrella
  - Reads now: `scripts/check_standards.py`, its test, its test data, its hook `check-standards`, its part of `pyproject.toml` and the piece `standards`; and the hook in fifteen repositories.
  - They are removed as the last step, when both of these are shown and written down:
    1. **The same verdicts.** On one day, for each of the seventeen repositories at its head, the script and the check both pass, or both fail for the same rule, data file or exception. Three things are left out, because the design or a decision ends them: an expired exception of a child, which is a warning now; the "Standards" list of `AGENTS.md`; and the children that the script never checked.
    2. **The daily check.** A green run on its schedule whose output names all sixteen repositories below the company umbrella.
  - A name in a `scope` is no difference: both refuse it in every repository. `brand_copy.py` and the hook `check-brand` stay in the same package. The tags `v0.1.0` and `v0.2.0` stay, so a repository that still pins one keeps working.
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
- **A scope that names a repository costs a walk of the tree** (R8), in every repository below the record. This keeps the script's strength. The one record of today has `*`, so nothing is walked today.
- **No redirect is followed** (R13). GitHub redirects a repository that was renamed, and the check then fails until the address is corrected. A redirect could otherwise lead to another repository, or to another host.
- **An entry in `joining` for a child that has joined is a problem, not a warning** (R26), in every layer above too. It keeps a bound repository from being given one. The price is that the layer's other pull requests fail from the day the repository joins until the entry is out.
- **The comparison is with the pin of the default branch, and a removal is confirmed by name** (R27). With the pin of the working tree, the pull request that moves the pin would silence the report.
- **In a move, A takes the repository off its list last** (R26). When A is above B, A could not do it earlier: its own check would fail for the repository that is joining B.
- **The hook's entry has one form** (R12), with Gungnir's one address. A company that keeps its own copy of Gungnir cannot use `--children` until the address can be named somewhere above.
- **A line for everything counts as a code owners entry** (R10), because GitHub then asks those owners.
- **`--repo` is a flag of the command `layers` only** (R5). The script has it, and a clone with a local `origin` needs it. An operator's `ygg layers check` has only the names that were decided.
- **A link, a key twice, a tag, an anchor, an alias and a very large file are problems** (R6, R7, R13). The two umbrellas' data files have none today, and no other repository of the tree has a `standards/` folder.
- **`ygg layers show` exits 0 when a rule is broken** (R18). It shows; the check judges.
- **The `layers` piece uses the mark `@PARENT@`, and an organisation's config gains the key `parent`** (R23). A private repository does not take that key, because its layer would have to list it, and that list is public. The script says in its output that the repository is then under no layer.
- **Gungnir's first tag is `v0.1.0`** (R16).

## What stays a risk

- A pull request that removes `parent:` and the hook's `--parent` together passes its own lint, as the proposal says. The daily check then reports the lost link.
- **The same two edits in a layer in the middle free everything below it.** If `yggdrasil` dropped both, each of its eleven submodules would still pass its own lint with `--parent ouroboric-dev/yggdrasil`, and none of Ouroboric's rules would bind them. The last line of each check would show the shorter chain. What catches it is the company's daily check: it starts at the top and covers the whole tree, so it reports `yggdrasil` up to a day after the merge.
- A pull request can stop the hook without touching its entry: `SKIP=check-layers` in the workflow, or a step taken out of `lint.yml`. The workflows are guarded in a run and by the baseline, and a person approves such a change. The check does not read workflows.
- **A repository that is joining is not bound yet.** It may have no hook and break every rule, and only the layer that lists it shows this as warnings. An entry can be renewed without end. Every layer above fails for as long as that lasts, so it cannot go unseen, and the top of a tree cannot merge until it is over. A child that the top itself lists is the exception: no layer is above, and there the top's own approver decides.
- **The company's check is red for the time of each addition or move below it,** and its own pull requests wait. A layer below can so hold up the company, by mistake or by leaving a joining unfinished. Only that layer or the repository that joins can end it; the company cannot from its own repository. The founder accepted this cost.
- **A repository with no `parent:` that no layer lists is under no rule, and no check sees it.** Only `new-repo.sh` says so, when it is made.
- **A layer in the middle can take a repository off its list, and the repository can then drop its locks,** with two approvals, neither at the top. Every layer above now fails until its own approver confirms it by name (R27). The script has this hole, through `.gitmodules`. What is left of it:
  1. A repository that joined after the last move of the pin above is not in the approved tree yet. It can leave with no report. A warning names each such repository, and moving the pin closes the gap.
  2. The list of a layer that is no submodule is not compared, since nothing pins it. A warning names such a layer. Ouroboric's tree has none today: each layer below the top, `yggdrasil`, is a submodule.
  3. An approver at the top can confirm without asking, or take a child off the top's own list. That is the top's decision.
- **A removal below the company makes its check red,** and its own pull requests wait until one of them confirms it. That one is the way out, so nobody else is needed, unless a joining is open at the same time.
- A `parent:` names a host that the operator's credential helper is asked for. A helper that answers every host gives its credential to that host. The limit on hosts (R11) is for the walk down only, since a repository's own `parent:` is what the person asked to check.
- GitHub sends the news of a failed scheduled run to one person, the one who last changed the schedule, and stops the schedules of a public repository after 60 days with no activity in it.
- A repository runs the check of the tag that it pins. New rules bind at once, but a new kind of check binds when the tag moves.

## Decisions

Decided by the founder on this delta:

- **Decided 2026-12-25:** the check from above reports a problem for a repository that runs no `check-layers` hook, when its lint config lacks the hook and when it has no lint config (R12).
  Was q1, accepted by the founder. Otherwise deleting the file would be the quiet way out. The cost: a company that runs the check in another way than `pre-commit` gets a problem for each repository.
- **Decided 2026-12-25:** the fetch drops the three credential variables that are known by name, and Odin's page says that a `token_env` variable set in the shell reaches git in this one fetch (R13).
  Was q2, accepted by the founder. The commands read no config, so they cannot know that name. The cost: that one credential is in the environment of git, of ssh and of the operator's credential helper. A layer cannot read it there. Dropping every variable whose name looks like a secret would also drop `GH_TOKEN`, which the GitHub command line's credential helper reads.
- **Decided 2026-12-25:** a layer lists a child before the child names it, with an entry under `joining` whose last day is at most 30 days ahead. The entry softens only the check of the layer that holds it. For every layer above, a repository that is joining is judged as any other: its missing link and each rule that it breaks are errors there until it has joined, and the message says that it is joining, which layer listed it and until when (R26).
  Was q3, accepted by the founder with that change. As proposed, the entry softened every check above too, and a layer in the middle could have released a repository from the rules of the layers above it with their checks green. The cost is accepted: the company's check is red for the time of each addition or move below it, and that can hold up the company's own pull requests. Nobody needs the top's approval to finish a joining, because the child's lint needs only its own layer's list.
- **Decided 2026-12-25:** the check from above reports a repository that has disappeared from the list of a lower layer, as an error, until the layer above confirms the removal (R27).
  Added after the five questions. A lower layer never loosens, and a layer in the middle could otherwise still release a repository by taking it off its list, with every check green. The cost: a rightful removal needs a pull request in each layer above.
- **Decided 2026-12-25:** a walk below a layer reaches only the layer's own host, the hosts of the children that it lists itself, and those that it names under `hosts:` in its own `hierarchy.yaml`. Another host is a problem that names it, and no request goes there (R11).
  Was q4, accepted by the founder. A repository two levels down could otherwise choose where an operator's credential goes. The cost: a layer above adds a new host in a pull request of its own, before the layer below lists a repository there. A company on one host never writes the key.
- **Decided 2026-12-25:** `.pre-commit-config.yaml` is guarded in a run, in a repository that holds a `hierarchy.yaml`, by Odin itself, and it is an entry of both baselines (R19, R21).
  Was q5, accepted by the founder. A run could otherwise drop the hook with no stop. The baseline alone stops nothing, because a run reads no baseline until step L3. The cost: a person approves each run that changes a lint config, also one that only moves the version of another hook.

## Open questions

None. The five questions (q1 to q5) were settled on 2026-12-25; see Decisions.
