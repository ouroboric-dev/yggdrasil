---
title: "A run works in its own copy, and one repository is a whole project proposal"
status: accepted
date: 2026-12-25
related: ["../../../1-product/design/2026-12-23-project-shapes-design.md", "../../../1-product/roadmap.md", "../../../5-research/2026-12-23-operator-journey-audit.md", "../../../3-using/explanation/what-the-factory-requires-of-a-project.md", "../../backlog.md"]
---

## Why

The accepted project shapes design (2026-12-23) says that the operator sits in their repository, that `ygg` never works in their checkout, and that a project may be one repository. This proposal is its steps 1 and 2: P1 and P2, order 4 of the operator journey initiative in the roadmap. After it, a run starts from a project's folder and ends in a branch, and one repository is a whole project.

What is there today, read in the code on 2026-12-25:

- **A run works in the operator's checkout.** `ygg run` takes `--project`, by default the current folder. Odin starts `ygg/<run-id>` in each leaf from its branch `main`, refuses a leaf with uncommitted changes (`internal/leaf`), and lands on that `main` (`internal/engine/land.go`). It commits the documents, the pins and the pointer moves in the umbrella. The records go to `.factory/runs/<run-id>` in the project, and one run of a project advances at a time.
- **A project inside a company's tree fails late (B-587).** Odin finds the root by walking up to an `umbrella.yaml` with `root: true`. `ygg doctor` accepts the tree. The sandbox then refuses at the first task, after the planning sessions are paid for, because Gungnir wants the leaf's git folder inside `<parent>/.git/modules` (`sandbox.go`).
- **The company's scripts work around it.** `ygg-backlog-run.sh` clones the project, puts every repository on a local `main`, adds `root: true` in a commit that is never delivered, and passes `--disposable-clone`. That flag only marks the run, so that `ygg run rm --level clone` may delete the clone. `ygg-run-prs.sh` pushes the leaf's branch and opens its pull request; after the merge, its second phase makes the umbrella's branch with the documents and the pointers.
- **One repository cannot be a project.** The schema of `umbrella.yaml` refuses a child named `.`, and Odin takes the parent of every leaf as given. No command writes a first project file: `ygg project init` writes starter files, and fails with no `umbrella.yaml` (B-581). The how-to on processes asks for a project that no page tells how to make (B-583).

## What changes

Step 1, the run's copy and the branch:

- Odin: `ygg run` finds the project at the nearest folder, at or above the current one, that holds a project file. `--project` names another. It prints the project, the branch and the commit it starts from.
- Odin: it makes a copy in the work folder that `~/.ygg/config.yaml` names, one folder per run, from the operator's local repositories. It is a full clone that shares nothing with them. The project is at the head of its default branch, or at the commit that `--from` names. Each leaf is at the commit the project pins. The engine works in the copy as it works in a project today, and the records are there.
- Odin: in the copy, the project is the root of its tree, whatever `root` says, and every repository has a local `main` at its start commit. Both are `ygg`'s own, and neither is delivered. So the guarded landing code does not change for a project whose default branch has another name.
- Odin: `ygg` says what the run leaves out or brings along: uncommitted changes, local commits the remote lacks, a local branch behind its remote as last fetched, a pin behind its repository's default branch.
- Odin: before the first session, it refuses a run that could only fail later: no work folder, or a copy the engine cannot see through `sandbox.mounts`.
- Odin: when the run is done, each changed repository gets the branch `ygg/<run-id>` in the operator's repository, at the landed commit. A run that stopped or failed delivers nothing yet, and its work stays in the copy. A run that ended with tasks given up delivers what landed, and says what did not. `ygg run push <run-id>` pushes the branches and prints each repository and branch. It never pushes to a target branch, and never pushes from the copy.
- Odin: in an umbrella, the umbrella gets the branch `ygg/<run-id>` too, with the documents, the pins and the created repositories. It moves no pointer of a repository that existed before the run.
- Odin: with no `factory.yaml` in the current folder, a run reads the one in the work folder, and says which file it read (B-580).
- Odin: a repository that the run created goes into the git folder of the operator's umbrella, and appears in the working tree when the umbrella's branch is merged.
- Odin: a file in the run's records lists each delivered repository, its branch, its base commit and its landed commit. Gungnir holds its schema.
- Odin: every command that takes a run id finds the run in its copy. `ygg view board`, `ygg view metrics`, `ygg doctor` and `ygg run clean` read the runs of a project from all its copies. The run index, the spend journal and the tracker name the operator's project, never the copy.
- Odin: `ygg run report --commit` puts the report on the delivered branch, and no longer commits in the checkout.
- Odin: `ygg run rm` removes the copy with the run. It refuses while a landed commit or a created repository is not in the operator's repository or on a remote.
- Odin: `ygg doctor` prints how many copies there are and their size.
- Scripts: `ygg-run-prs.sh` reads the new file. Its second phase adds the pointers after the merge. `ygg-backlog-run.sh` stops cloning, or goes. The scripts that read `<project>/.factory` move to the copy: the smokes, the proof run, the experiments and the gate tools. `--disposable-clone` goes last.

Step 2, the single repository:

- Gungnir: a schema for `.ygg/project.yaml`: `version`, `owner`, `visibility`, the realm and its version, the runtime, the tracker, and the pins of the graph and the libraries. It has no `children`. A repository with both project files is refused.
- Odin: a tree of one node that is root and leaf at once. Its copy has the working tree in one folder, and the git folder and the records beside it, so that Gungnir's sandbox rule holds unchanged.
- Odin: the documents, the pins and the code of a run go on one branch. A pointer step runs its acceptance checks and moves nothing.
- Odin: `.ygg/project.yaml` is always guarded, as `guardrails.yaml` is. Odin's own pin commits are exempt, as they are for `umbrella.yaml`.
- Odin: the project folder is now the folder an agent writes in. Every host git command on it uses the git folder that Odin chose, and Odin reads the project file and the published documents from commits. Today these commands run plain git in the project (`internal/engine/publish.go`, `init.go`, `internal/run/run.go`), which is safe only because no agent mounts an umbrella.
- Odin: `ygg project init` asks one question when there is no project file, one repository or several, and writes `.ygg/project.yaml` or a first `umbrella.yaml`. For a single repository it also writes a first `guardrails.yaml` that holds `standards/**`, when there is none. With flags (`--single` or `--umbrella`) it asks nothing. In a project that has its file it writes the starter files, as today.
- Odin: `ygg doctor` knows both shapes, and warns when an umbrella names another realm for a repository than its own project file does.
- Odin: the graph that builds new software runs on an empty single repository, with exactly one leaf. This is the last part of the step.
- Realms: the acceptance check takes the top folder as the leaf when there is no `.gitmodules` and the top holds what the realm builds. In every other case it refuses as before.
- Documents: what the factory requires of a project, a page on starting a project that the how-to on processes links (B-583), Odin's `README.md`, the runbook "First change on Yggdrasil". They say that a single repository is less protected, because the same people own its rules and its code.

## What does not change

- **Later work, step 3:** a run from the top of a tree with umbrellas inside umbrellas, and the change to Gungnir's rule on the place of the git folder. Until then a run changes only the leaves that its project itself lists, as today. **Step 4:** the chain across repositories, the wait for a merge and the pointer that `ygg` moves after it. Until then a pointer moves by `ygg-run-prs.sh`, or by hand.
- The sandbox: its mounts, its image, its firewall and the rule that checks them. No guarded file of Gleipnir is touched.
- The approval points, and who opens, approves and merges a pull request. `ygg` opens none.
- A project of either shape names a realm for each repository that agents change.
- An umbrella's `umbrella.yaml` and its layout. `root: true` stays valid.
- `ygg library pin`, `ygg project sync` and `ygg project deps bump` are no runs. They work in the operator's checkout, as today.
- `ygg bridge`, which makes an empty project of its own for a benchmark task.

## Leaves

The leaves the change expects to touch:

- engine/gungnir
- engine/odin
- realms/nidavellir-go, realms/helheim-go and realms/midgard-react (the acceptance check)
- the yggdrasil umbrella (scripts, documents)
- the company umbrella (scripts)

## Success criteria

Each is shown on a real repository. Scripted agents are enough, and cost nothing.

- With an uncommitted file on another branch, `git status --porcelain=v1 --branch` prints the same before and after a run, and `git branch --list 'ygg/*'` then shows `ygg/<run-id>` in the changed repository.
- From the folder of a project that is a submodule of a company's umbrella, `ygg run` reaches its first task and lands it, with no `root: true` added and no script.
- During a task, `podman inspect` of each container of the run shows no mount from the operator's checkout.
- After `ygg` and its container are killed in the middle of a task, the task's files are in the copy, and `ygg run resume <run-id>` goes on from any folder.
- A project whose `origin` names `trunk` as its default branch completes a run, and its `trunk` has not moved.
- `ygg run push <run-id>` prints one line per repository. `git ls-remote` shows the new branches, and the target branch at its old commit.
- A test plants a hostile `.git` file in the copy's working tree, and a hostile config both in the git folder it points at and in the copy's real git folder. The configs name another push address, a credential helper, an ssh command and a hooks folder. `ygg run push` still pushes the landed commit to the right address, and none of the planted programs ran. The test covers a leaf that is checked out in the operator's umbrella and one that is not.
- A run in an umbrella also leaves `ygg/<run-id>` in the umbrella. `git diff --stat` from its base lists the documents and the pins, and no pointer of a repository that existed before the run.
- A run that creates a repository leaves `git status` of the umbrella as it was. After the umbrella's branch is merged, `git submodule update --init` checks the repository out.
- In a repository with no `umbrella.yaml` and no submodule, `ygg project init`, a commit and `ygg run --graph voluspa/change` end in one branch. `git diff --stat <base>..ygg/<run-id>` lists the spec, the plan and the code.
- In a single repository, a change to `.ygg/project.yaml` stops the run at `guardrail-change`, and a `.git` file that an agent rewrote stops it at `policy-violation` before any host git reads it.
- `ygg run rm <run-id>` refuses a copy whose landed commit is nowhere else, and names the commit.
- A run that was started in place before this change is resumed and finished in place.

## Risks

- **The records move, and tools look for them in the project.** More than twenty scripts in the two umbrellas read `<project>/.factory`. If Odin changes before they do, the smokes, the proof runs and the experiments break. So `--disposable-clone` keeps the scripts working until each has moved.
- **A run no longer sees the one before it.** Today a second run starts from what the first landed on `main`. Afterwards it starts from what a person merged. An operator who starts runs in a row must merge between them. Two runs may also advance at once, and their branches may conflict.
- **A stale start.** The default branch of a submodule is often old, because an umbrella checks its submodules out by commit. A leaf now starts at the commit the project pins, and no longer at its own `main`, so a pin that is behind has the same effect. A paid run may start from old code. `ygg` prints the commit and warns before the first session, but the operator must read it.
- **An agent that writes in the project folder.** In a single repository, one host git command left on the agent's `.git` file would run what the agent put there. This is the greatest danger of step 2. The review of the plan lists every host command on the project, and a test plants a hostile `.git` file at each.
- **A push with the operator's credentials.** An agent can write the working tree of the copy, and so its `.git` file. It cannot write the copy's git folder or the config in it: the sandbox mounts that folder read-only (`workVolumes` in Gleipnir's `sandbox/config.go`), a reviewer's sandbox mounts both read-only, and a planner's or an acceptance sandbox mounts no git folder. But a `.git` file can point at a git folder that the agent planted in the working tree, with a config of its own. A push that went through that file would run the agent's settings with the operator's credentials. The read-only mount is one defence. The second is that no push runs in the copy, so a push stays safe even if the mount fails.
- **Guarded code.** Step 1 is expected to touch none in Odin, and its new file format is under Gungnir's guarded `schema/**`. Step 2 touches Gungnir's `schema/**`, Odin's `internal/guardrail`, `internal/engine/land.go` and perhaps `internal/pointer`, and the realms' `devcontainer/checks/**`. A person approves each, and none may loosen for an umbrella.
- **Work that is only in a copy.** Until its branch is delivered, a run's result is in `ygg`'s storage alone. A person who empties that folder by hand loses it.
- **A copy that is not separate.** A local `git clone` hard-links the operator's object files by default, and the sandbox relabels what it mounts. The copy must link and borrow nothing.
- **A copy lacks what git does not carry:** ignored files such as `.env`, and the contents of Git LFS files, since Odin's git reads no global settings. A project that needs them today passes in place and could fail in a copy. `ygg` must say so at the start when it sees LFS.
- **A project with no origin.** The tracker entry of such a project is matched by its folder. The copy has another folder, so the match must use the operator's.
- **No project that works today should break,** as the roadmap says of this order. Two cases need care: an operator with no `~/.ygg/config.yaml` must run `ygg init` once, and one whose `sandbox.mounts` leaves out the work folder must add it.

## Decisions

From the design, all by the founder:

- **Decided 2026-12-23:** an umbrella is recommended and never required.
  What the factory needs is the context and the standards of the work.
- **Decided 2026-12-23:** both shapes are supported, a single repository and an umbrella.
  The shape is the operator's choice.
- **Decided 2026-12-23:** `ygg` alone is always enough.
  Skills for agents are expected to be the main way in, and they are not part of this.
- **Decided 2026-12-23:** a single repository keeps the run's documents in its own `docs/`, and an umbrella in the umbrella's.
  The documents stay beside what they describe.
- **Decided 2026-12-23:** a single repository may hold its own standards and guardrails.
  It is less protected, and that is its owner's decision; the documents say so.
- **Decided 2026-12-23:** either shape may sit inside a company's tree, as a submodule or not.
  The copy makes a special case unnecessary.
- **Decided 2026-12-23:** every run works in a copy in `ygg`'s storage, at the commit it starts from.
  The checkout is never changed, and need not be clean or on `main`.
- **Decided 2026-12-23:** the copy is on the host and the sandbox mounts it.
  Work inside a container would be lost with the container.
- **Decided 2026-12-23:** a run delivers a branch and never lands on the operator's `main`.
  A person merges.
- **Decided 2026-12-23:** the operator sits in the repository, and the workspace is `ygg`'s storage.
  The second half is from the audit, decision 7.
- **Decided 2026-12-23:** one run delivers its full scope across repositories, as a chain or in parallel.
  This is step 4, and nothing here may prevent it.

What the design proposes for steps 1 and 2 is taken as it is, except where a decision below says otherwise.

The answers to this proposal's questions, all accepted by the founder:

- **Decided 2026-12-25:** at the end of a run in an umbrella, `ygg` also delivers `ygg/<run-id>` in the umbrella, with the documents, the pins and the created repositories, and with no pointer move of a repository that existed before. The second phase of the company's script adds those pointers after the merge.
  Was q1. The design makes the umbrella's branch only after the leaf's merge, by that script. An operator without the script would then find the documents, the pins and the created repositories only in the copy, while today they land in the project.
- **Decided 2026-12-25:** a run that started in place is finished in place, by the same commands. Until the last script has moved, `--disposable-clone` means "this project is already the run's copy, work in it". The change is done only when the flag is gone.
  Was q2. The scripts can then move one by one.
- **Decided 2026-12-25:** the copy is a full clone with no hard links, and not a git worktree.
  Was q3. The founder had preferred a worktree where it fits, and accepted the clone knowing that. A worktree does not fit: its git folder is part of the operator's repository, so the sandbox would mount a folder of the operator's. The cost is small for a project of this size: on 2026-12-25, clones of Yggdrasil and its eleven leaves took under one second and about 110 MB.
- **Decided 2026-12-25:** the default branch is the one `origin` names. With no remote it is `main`. Else `ygg` refuses and asks for `--from`. A branch behind its remote, as last fetched, is a warning and not a refusal, and `ygg` fetches nothing.
  Was q4. The operator's local repository decides, and `ygg` says what it starts from.
- **Decided 2026-12-25:** each realm's acceptance check takes the top folder as the leaf when there is no `.gitmodules` and the top holds what the realm builds, and refuses as before in every other case.
  Was q5. The checks of `nidavellir-go` and `helheim-go` refuse a project with no `.gitmodules`, so that a check never passes with nothing checked, and `midgard-react` looks for its leaves at fixed paths. So no single repository can pass a pointer step today. The founder turned down a stand-in `.gitmodules` written by Odin: it needs no guarded change, but tells the check something untrue.
- **Decided 2026-12-25:** a plan, the ledger and a prompt name the leaf of a single repository by the repository's own name, which is also the name of its folder in the copy.
  Was q6. The schemas have no word for "the project itself", and this changes no contract.
- **Decided 2026-12-25:** the graph that builds new software runs on an empty single repository in this change, as the last part of step 2 and with exactly one leaf.
  Was q7. Without it an operator with an empty repository has no way to begin. Order 9 of the roadmap rewrites how a template is laid down, so this part may be built twice.
- **Decided 2026-12-25:** the push of `ygg run push`, and no other git command, uses the operator's own git settings and credential helper. It runs only in a repository that no sandbox ever mounted, with hooks off, with no push of submodules, and to an address that never comes from the copy. For most repositories that is the operator's own: the landed commit is fetched into it first, by Odin's git without the operator's settings, from the git folder that Odin chose and never through the copy's `.git` file. The push then runs there, to the address of its own remote. A run that is finished in place is refused, because its sandbox mounted the operator's git folder.
  Was q8. Odin's git ignores the operator's settings, so a push over https would find no credential helper. This relaxes a rule of host git for one command.
- **Decided 2026-12-25:** when the changed leaf is not checked out in the operator's umbrella, its branch stays in the copy, and `ygg` says so. `ygg run push` makes a fresh, empty repository in `ygg`'s storage that no sandbox ever mounted, fetches the landed commit into it in the same way, pushes from there under the same rules, and removes it. The address is the one that `.gitmodules` of the operator's umbrella gives the leaf at the commit the run started from, read from the operator's repository and never from the copy or its config. `ygg run rm` keeps refusing until the branch is pushed.
  Was q9. There is no repository of the operator's to put the branch in, and an agent can write the copy's `.git` file.
- **Decided 2026-12-25:** nothing removes an old copy by itself. `ygg run rm <run-id>` at its default level removes the whole copy, and `ygg doctor` prints how many copies there are and their size.
  Was q10. Large repositories are measured in the first proof.
- **Decided 2026-12-25:** with no `factory.yaml` in the current folder, `ygg` reads the one in the work folder and says which file it read. This takes B-580 into step 1.
  Was q11. The operator sits in the project, and a config there may not name a credential command.
- **Decided 2026-12-25:** the names are `ygg run push <run-id>`, `ygg run --from <commit>`, and `ygg project init --single` or `--umbrella` with `--owner`, `--visibility`, `--realm` and `--realm-version`.
  Was q12. The design left them to the builder, and an operator types them.

The author's calls, which the founder may overrule:

- **Decided 2026-12-25:** the delivered branch is named `ygg/<run-id>`.
  The design feared a clash with the run's working branch. That branch is in the copy, which is another repository.
- **Decided 2026-12-25:** step 1 lands whole before step 2 starts.
  Step 1 is useful alone, and step 2 rests on its copy.

## Open questions

None. The twelve questions (q1 to q12) were settled on 2026-12-25; see Decisions.

## Notes

Built outside the factory, by agent sessions with pull requests a person approves, test first, as the roadmap says for this initiative. It closes B-580, B-581, B-583 and B-587.

Two proofs come before the tasks are written, with scripted agents and no cost:

1. **The copy.** By hand, make the copy of a project that is a submodule of a company's umbrella, from its local repositories, and run `voluspa/change` in it to a landed task on a real engine. Fetch the branch back and compare `git status`. Measure time and disk for a repository of several gigabytes.
2. **The single repository's layout.** Put a working tree in one folder, with its git folder and the records beside it. Start the sandbox on it with Gungnir's rule unchanged, and list every host git command that would run in that working tree.
