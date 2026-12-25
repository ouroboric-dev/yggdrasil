---
title: "ygg resolves, shows and checks the layers proposal"
status: proposed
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
- Gungnir: it warns when the code owners file has no entry for `.ygg/guardrails/`.
- Gungnir: a small command beside `guardrails` runs these checks, with a `.pre-commit-hooks.yaml` so that a repository's lint can build it from Gungnir's source at a tag. Gungnir gets its first tag.
- Odin: `ygg layers show` prints the chain of the repository in the current folder, each rule with its layer, the merged data files, and the exceptions in force. It changes nothing.
- Odin: `ygg layers check` runs the checks on the repository in the current folder. `--children` checks each repository below the layer, at every depth (q11), at the head of its default branch. In an umbrella it also checks each submodule at its pinned commit. A child is every submodule, except one under `standards/`, and every entry of `children:`.
- Odin: `.ygg/guardrails/**` is always guarded in a run, as `guardrails.yaml` is today, whether or not the repository has a list (q3).
- Every repository of Ouroboric's tree gets its `hierarchy.yaml`, in a pull request of its own. The company umbrella, at the top, names no parent and lists the children that are not its submodules (q6).
- Baselines: Yggdrasil's, then Ouroboric's, gains `.ygg/guardrails/**`. This order keeps the check green, because a lower list must hold every entry of the one above.
- Lint: the base CI's `standards` piece and each repository gain the new hook beside the script's, and `bifrost` gains both. Both umbrellas also run `--children` in their lint, and the company umbrella runs it once a day, over the whole tree.
- Code owners: every repository below the top gets a code owners entry for `.ygg/guardrails/`, and its ruleset requires the owners' review. An entry without that rule stops nothing. The founder makes the team it names and sets the rule (q4).
- The company umbrella: `new-repo.sh` writes a `hierarchy.yaml`. The `check-brand` hook, which is in the same Python package as the script, stays.
- **The last step retires the script,** and it has two conditions (q2): the daily check from above runs over the whole tree, and the code owners entries exist and are enforced in every repository below the top. Then the script's hook leaves each repository, and `check_standards.py`, its test and its hook are removed. Until both hold, the script stays.
- Documents: Odin's and Gungnir's architecture pages, the company's `standards/README.md`, its table of scripts, the base CI page, and a note at §9.5 of the tree and standards design.

## What does not change

- A run. It reads no layer above, applies no floor and loads no merged baseline. That is steps 3 and 4 of the design (L3, L4), with the record of the layers in the ledger and the one-day copy of a layer.
- The operator's config and `ygg doctor`. The defaults in `.ygg/factory.yaml` are step 5 (L5). So `ygg layers show` prints no floor and no defaults yet.
- Asgard's company template and its `.ouroboric/standards.yaml`: step 6 (L6).
- The place of `guardrails.yaml`, at the root of each repository: step 7 (L7).
- The form of a rule, of a data file and of an exception. No rule is added, removed or reworded, except the baseline's new entry.
- Labels, and which rule binds which repository. They are the standards, labels and judges design (J1), which builds on this change.
- A repository with no `hierarchy.yaml`. It is the top of its own tree, and it works as before.

## Leaves

The leaves the change expects to touch:

- engine/gungnir
- engine/odin
- the yggdrasil umbrella (its hierarchy file, baseline, lint, documents)
- the company umbrella (its hierarchy file, baseline, lint, scripts, documents)
- every other repository of the tree: one `hierarchy.yaml`, one hook entry and one code owners entry each, and no code

## Success criteria

- In a clone of `odin` alone, outside any umbrella, `ygg layers show` prints the chain `ouroboric`, `yggdrasil`, `odin`, and each rule under the layer that owns it: `OU-HV-02` under `ouroboric`, `YG-HV-01` under `yggdrasil`.
- In that clone, `ygg layers check` exits 0. With `parent:` changed to a layer that does not list `odin`, it exits 1 and names both repositories.
- In a clone of `yggdrasil` whose baseline drops `.github/workflows/**`, `ygg layers check` exits 1 and names the file, the entry and `ouroboric`, the layer that set it.
- In a clone of the company umbrella, `ygg layers check --children` prints one line for each repository of the tree, `asgard`, the libraries and the realms among them, and exits 0. When one of them has no `parent:`, it exits 1 and names that repository.
- Two repositories that are not Ouroboric's, with no umbrella and no submodule: the upper holds a baseline and lists the lower as a child. The lower's lint fails when it loosens the baseline.
- Each case of `scripts/tests/check-standards.test.sh` has a Go test with the same verdict, or a line in the change's tasks that says why the design ends it. On every repository of the tree, the script and the new command give the same verdict on the same day.
- A `parent:` of the form `ext::...`, `file://...` or `-...`, and one that holds a password, is refused before git starts.
- Before the script is removed, two things are shown. The daily check has a green run that names every repository of the tree. And in each repository below the top, a trial pull request that removes `parent:` is blocked on GitHub until a code owner reviews it.
- While the script stays, a repository that has dropped its `parent:` and breaks a rule of a layer above still fails its own lint, by the script.
- After the last step, `git grep check_standards` in the company umbrella finds only dated records.

## Risks

- **A repository could leave its layers more quietly than today.** The script derives the chain from above, so every rule above binds a repository whatever its own files say. With `parent:`, a repository that removes the line is the top of its own tree: its own lint passes, and no rule above binds it there. So the script stays until the daily check and the code owners entries are both there (q2). The script does not read `hierarchy.yaml`. While it stays, a dropped `parent:` escapes no rule, and lint still does not name the edit.
- **A gap remains after that.** Lint will not fail on a hand edit that drops `parent:`. The owners' review is then the only stop before the merge, and an owner can miss the line. A repository's admin can switch that review off. The daily check finds the lost link up to a day after the merge, not before it.
- **Two checks run side by side for a time with no fixed end.** The last step waits for the founder's team and rulesets. Until then lint runs both, a link is stated in two files, and the two can disagree.
- **A hook without a file checks nothing.** For the same reason, a repository that gets the new hook before its `hierarchy.yaml` passes with no layer above. The file goes first. The last line of a check always names the chain it used, so an empty one is visible.
- **A repository's file names an address that `ygg` fetches with the operator's own access.** A hostile file could name a git helper that runs a program, a local path, or a host inside the operator's network. The schema refuses the first two. The third stays: a person who checks a repository they do not trust makes one request to a host it names.
- **A layer's text reaches a terminal and an agent.** `ygg layers show` prints headings that others wrote. Control characters are escaped, and the text is data, never an instruction.
- **Odin's git cannot read a private layer over `https` today.** `internal/git` sets `GIT_CONFIG_GLOBAL=/dev/null` and `GIT_CONFIG_NOSYSTEM=1`, so the operator's credential helper is never asked. The design counts on the operator's own access. Relaxing this in the wrong place would let the operator's git config into every git call of a run (q8).
- **Two YAML readers can disagree.** The script reads YAML with Python and Gungnir with Go, and they treat some dates and words differently. The comparison on the whole tree is the proof, not the unit tests alone.
- **The check from above covers more.** Seven submodules are checked from above for the first time. A fault that nobody has seen could stop an umbrella's lint on the day of the switch.
- **Lint needs Go.** The script's hook needs Python only. The new hook compiles Gungnir's source where the lint runs, which may add time or need a download. This is not measured.
- **Projects that work today.** The roadmap says that order 3 breaks none, and no part of a run reads a layer here. The one new stop is for a task that changes `.ygg/guardrails/**`, a folder that no repository has yet. Repositories pinned to the script's tag keep working after the script is removed, because the tag stays.
- **It touches guarded files:** Gungnir's `schema/**`, Odin's `internal/guardrail/**`, and `standards/**` of both umbrellas. Each edit adds or tightens. A reviewer must check that none removes an entry.
- **The work spans the whole tree,** so it lands as many pull requests in an order: Gungnir and its tag, Odin, the hierarchy files, the baselines, the hooks, the daily check, the code owners entries, then the script's removal. The daily check is a workflow file, which the pull-request bot cannot push, so the operator pushes that branch.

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
- **Decided 2026-12-23:** the code owners entry for `.ygg/guardrails/` names the repository's own owners and those of the layer above.
  GitHub cannot tell an added guarded path from a removed one, so the simple rule is to ask both.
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
  Each covers what the one before cannot hold.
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

## Open questions

- **q1:** What does an operator type? Proposed: `ygg layers show` and `ygg layers check`, with `--children`, as the design has them. `ygg layers` alone prints its help, as the other groups do. Gungnir's command is `layers check`, and the hook is `check-layers`.
  (Who can answer: the founder, who types them)
- **q2:** When may the script go, given that it holds something the new check cannot? The script works out the chain from above, so the rules above bind a repository whatever its own files say. With the new check alone, a hand edit that drops `parent:` passes the repository's own lint and frees it from every rule above. Proposed: the script stays, beside the new check, until both of these hold: the daily `--children` check runs over the whole tree, and every repository below the top has a code owners entry for `.ygg/guardrails/` that its ruleset enforces. With the guard in a run (q3), those are the design's three defences. The script stays, and not a hook argument that names the required layer, because the script exists and keeps today's strength with no new code. Its limit: it does not read `hierarchy.yaml`, so until the code owners entries exist a dropped `parent:` escapes no rule, but nothing at the merge names it. The argument would name it, because lint would fail on the edit itself. It costs a small addition to the new check and one more place to state the link. The gap that remains after the script goes, in plain words: lint will not fail on the edit, an owner who reviews it can miss it, and the daily check reports it up to a day after the merge. The founder's other choice is to accept a wider gap: remove the script as soon as the daily check runs, without waiting for the code owners entries. Then a dropped `parent:` frees the repository from the rules above, nothing at the merge names it, and the daily check is the first to report it.
  (Who can answer: the founder, because it changes a guardrail)
- **q3:** Does the built-in guard of `.ygg/guardrails/**` in a run come now, or with step 4? The design decides the guard and does not place it. Proposed: now. Otherwise a run could change `parent:` without a stop from the day the files land.
  (Who can answer: the founder, because it edits Odin's guarded guardrail check)
- **q4:** Who are the code owners, and when do the entries come? The design decides that they name the owners, no repository has a code owners file, and a committed file must not name a personal account. Proposed: the entries name a team of the organisation, and they are part of this change. The founder makes the team and sets each ruleset to require its review; agents write the files. Nothing else waits for this except the script's removal (q2). Until an entry exists, the new check prints one warning.
  (Who can answer: the founder)
- **q5:** Is a repository whose layer above does not list it an error, or a warning? Proposed: an error that prints the line the layer above must add. An unlisted child is one the check from above never sees. The cost: a new repository's lint fails until the layer above lists it.
  (Who can answer: the founder)
- **q6:** Which repositories outside the umbrellas are Ouroboric's children? Proposed: `.github`, `mimir` and `ouroboric-packages`, which declare its standards and run the check today. `task-tracker` declares nothing and stays out, because it holds the tracker's data. Forks stay out.
  (Who can answer: the founder)
- **q7:** Who gives a CI job read access to private layers? The design asks this for the check from above. The check from below has the same need: a private project's job cannot read its private company repository. All of Ouroboric's repositories in the tree are public, so nothing here waits for it. Proposed: the workflow gives git a read-only credential, `ygg` never sees it, and a how-to page shows one worked example on GitHub.
  (Who can answer: the founder for whether the page is part of this change; the author for its content)
- **q8:** Whose git settings does a fetch of a layer use? Proposed: the operator's own, credential helper included, for that one fetch and no other call. It allows `https` and `ssh` only, runs no hook, asks nothing at the terminal, follows no submodule and checks out only the files it reads. Odin's own git calls stay as they are. The environment of the fetch has no credential variable, as the credential source change requires.
  (Who can answer: the author; the founder may overrule)
- **q9:** May a child that fails stop the lint of the layer above? Proposed: yes, for a broken rule or a missing link, because the design's promise depends on it. An expired exception of a child is a warning in the layer above and an error in the child. The script gets this wrong today (B-404), and this change corrects it.
  (Who can answer: the founder for the first part; the second is the founder's rule already)
- **q10:** Can a company give a number a stricter direction? The script knows one number, `images.min_age_days`, by a table in its code, and refuses to compare any other. Proposed: Gungnir keeps the table and the refusal, so a company's own number must be the same in every layer. A direction written in the data is a later step, taken when a company needs it.
  (Who can answer: the founder)
- **q11:** How far down does `--children` go? The script checks the direct children of an umbrella only, and the design says "each child this layer lists". Proposed: the whole tree below. A rule binds at every depth, so a change to it must be checked at every depth before it merges.
  (Who can answer: the founder)

## Notes

Built outside the factory, by agent sessions with pull requests a person approves, test first, as the roadmap says for this initiative.

One spike comes before the tasks are written: the hook. On a branch of Gungnir, a command that only prints its version runs as a pre-commit hook in one repository's lint on GitHub. It answers whether Go is there, and how long the first and the cached run take. If it fails, how the check reaches a repository's lint must be decided again. A second, smaller proof fetches one private layer with an operator's own git settings (q8).

The four open items of the frozen backlog about the script end with its removal: B-402 (`new-repo.sh`), B-403 (children that are not checked), B-404 (q9) and B-405 (a message about a chain in `AGENTS.md`, which is no longer checked). Closing them is a step in the tasks.
