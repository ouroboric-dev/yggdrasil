---
title: Change several repositories with one request
status: draft
date: 2026-12-26
style: procedure
related: [../explanation/what-the-factory-requires-of-a-project.md, watch-your-runs.md, ../../2-engineering/changes/2026-12-25-changes-across-repositories/proposal.md]
---

# Change several repositories with one request

One change often needs more than one repository: an API gets a new path, the website shows it, and a tool reads it. This
page shows how one request does all of that. `ygg` builds the change of each repository and puts it on a branch there.
You open the pull requests and merge them. When one repository needs the merge of another, the run waits for you.

You need:

- a work folder, which `ygg init` makes. The runs keep their copies there, and without one `ygg run` refuses;
- a `factory.yaml` with your roles, your caps, a `sandbox`, your realms and the libraries `voluspa` and `jormungandr`
  ([Build a process from parts](build-a-process-from-parts.md));
- git 2.38 or later on your machine. `ygg doctor --host` says when yours is too old;
- a `voluspa` whose graph `change` has `parts: true` at its node `ready`. Check it before you start:

  ```zsh
  git -C <voluspa> show HEAD:graphs/change/graph.yaml | grep 'parts: true'
  ```

  `<voluspa>` is its folder in your `factory.yaml`. When the `umbrella.yaml` of your company pins `voluspa`, put that
  commit in place of `HEAD`.

> **Caution:** with an older `voluspa`, nothing on this page about waiting holds, and `ygg` does not warn you. The run
> builds all repositories in one go, in the order of the tasks in the plan. It waits for no merge, and it stops for the
> plan only when your mode or your config says so. Each repository starts from the commit that the company's repository
> records, and not from what you fetched last. Update `voluspa` first.

## 1. Set up the company's folder

The company has one repository of its own, which lists the others. A listed repository is a git submodule of it.

1. Make the folder, and add each repository at the path where you want it:

   ```zsh
   git init -b main company && cd company
   git submodule add git@git.example.com:example-studio/api.git repos/api
   git submodule add git@git.example.com:example-studio/web.git repos/web
   git submodule add git@git.example.com:example-studio/report.git tools/report
   ```

2. Write `umbrella.yaml` in that folder. This one is whole; change the names, the realms and the versions to yours:

   ```yaml
   root: true
   owner: example-studio
   visibility: private
   runtime: niflheim-local
   runtime_version: 0.2.0
   children:
     repos/api:
       kind: leaf
       owner: example-studio
       visibility: private
       realm: helheim-go
       realm_version: 0.3.0
     repos/web:
       kind: leaf
       owner: example-studio
       visibility: private
       realm: midgard-react
       realm_version: 0.4.0
       consumes:
         - repos/api
     tools/report:
       kind: leaf
       owner: example-studio
       visibility: private
       realm: nidavellir-go
       realm_version: 0.1.0
   ```

   - `realm` says how a repository is built and checked. Each version is the `version` in the `pack.yaml` of that
     realm, in the `realms.dir` of your `factory.yaml`.
   - `consumes` says that the website is built on the API. `ygg` then builds the website on the API's new work at once,
     and does not wait for the merge. Leave it out for a repository that has to wait, such as the tool here.
   - `runtime` is the realm that starts the services, such as a database, that the checks of the API need.

3. Commit the two files, `.gitmodules` and `umbrella.yaml`, with the submodules, and push the repository.
4. Run `ygg doctor --project . --config <factory.yaml>`, and put right what it names. It checks the company's folder and
   the config. Run `ygg doctor --host --config <factory.yaml>` too: it checks your machine, with the version of git.

### A product with repositories of its own

A shop with its own `umbrella.yaml` can be listed too, as `products/shop` with `kind: umbrella`. It needs no realm there:
its own `umbrella.yaml` says how its repositories are built.

- Check out what it lists as well: `git submodule update --init --recursive`.
- In a request, name a repository by its path from the company, such as `products/shop/repos/api`.
- Before a repository of the shop is finished, the shop is tested alone, with its own repositories.
- `consumes` holds inside one umbrella only. A repository outside the shop that relies on the shop's API waits for the merge.
- Use a graph that can work in the shop. `voluspa/change` can. A graph that commits generated indexes with a move, such as
  `REPOS.md`, that has a `pointer-contract` gate, or that runs scenarios at a move, takes no task there. `ygg run` says so in
  one line when it starts: `This graph takes no task in products/shop`. For such a graph, start the run in the shop's folder.
  A `pointer-contract` gate does not see, there either, who uses the shop's API outside the shop: look for that yourself.
- Leave out `--disposable-clone`: `ygg run` refuses it in a company with such a product, since that run delivers nothing.

## 2. Start the run

1. In each repository, fetch: `git submodule foreach --recursive git fetch origin`. `ygg run` itself fetches nothing, and starts from
   what you fetched last.
2. Write the request in a file, for example `brief.md`. Say what must be true at the end, and which repository relies on
   which. Say it too when something must be live, not only merged, before the next repository can be built.
3. Start the run:

   ```zsh
   ygg run --project . --config <factory.yaml> --graph voluspa/change --brief brief.md
   ```

The run works in a copy. Your own folders stay as they are, so you can go on working in them.

## 3. Approve the plan

A plan for several repositories stops for you in every mode. The gate file that `ygg` names lists the repositories in
the order in which they are built. Check these points:

- **The order.** What comes first is merged first.
- **Why each part is safe to merge alone.** Between two merges, your product runs with one part and without the other.
- **What each repository needs of another**, and whether the merge is enough or something has to be live.

Approve with the command that `ygg` printed, or reject with your reason. A rejection makes a new plan.

## 4. What you do when the run waits

The run stops before a repository that needs a merge. It then holds no container and no session, and it can wait for
days. `ygg view status <run-id>` says at any time how far each repository is and what you do next. Its lines `to do:`
are the short form. The section `in full:` has the details. Paste the commands from there; they are whole.

1. **Push.** `ygg run push <run-id>` pushes the branch `ygg/<run-id>` of each finished repository. Where it cannot push,
   it says what to do. It says which pull request to merge first when one was built on another.
2. **Open a pull request** for that branch in each repository. The text of the change is in `spec.md`, in the folder
   of the run.
3. **Review and merge.** A merge commit, a squash and a rebase are all found.
4. **Go on.** Paste the command of the line `to do:`. It fetches, and then approves the gate. This is an example; the
   command that `ygg` prints has the whole path of your folder and the id of your run:

   ```zsh
   git -C repos/api fetch origin && ygg run approve <run-id> part-done --seen <code>
   ```

The next repository then starts from its own default branch, and its agents read the merged files. When something is
still missing, the run stays where it is. The command says what is missing, and ends with exit code 3.

These are the other lines that you can meet:

| The line says | What you do |
| --- | --- |
| No merge was found | Merge the pull request, then paste the command. If you merged it already, the change was altered on the way. See the next row. |
| You did merge it, and `ygg` can't tell which commit it was; or later commits changed its files | Look at the difference with the command that is shown. Then name the last commit of the change: `--merged <repository>=<commit>`. With that you also say that the plan still holds. |
| The merge was taken back or changed | If somebody reverted it, merge it again. If the work is still there in another form, name the newest commit that has it, with `--merged`. |
| Wait until this is live | Put it live, look that it works, and paste the command with `--live`. `ygg` never finds out by itself that something is live. |
| The version in `go.mod` has to move | Open a pull request in the second repository that moves the version to the merge, and merge it. Then paste the command. |
| A task was given up | Paste the command `ygg run retry`. |
| Its work is not on the branch of your repository | Put right what the line names. The same approval then tries it again. |
| The repository is not checked out, or the branch is gone | Paste the command that is shown first. |
| The default branch has another name now | Paste the command, which asks the remote for the name. |
| This run cannot go on | Start a new run. Ask in its brief only for the parts that are left. |
| `stuck:` in the status | Something that guards you changed. See [section 5](#5-when-something-changed-while-the-run-waited). |

The run is done when the last repository is on its branch. Push once more, open the last pull requests, and merge
them.

## 5. When something changed while the run waited

A run goes on with the realms, the skills and the graph with which it began. **It never goes on with older guards:** when a
new run would now get other ones, it stops. `ygg view status <run-id>` then has a line `stuck:`, which says what changed
and how to put it back.

### Avoid the stop

- To see a merge, a waiting run needs only the `git fetch` that `ygg` prints. Paste that command.
- Do not pull, and do not run `make sync`, in the folder of a realm or a library while a run waits.
- Do not commit or pull a change of `umbrella.yaml` in the company's folder, except one more repository or another version of a
  realm.
- **A plan can change a realm that the run itself uses.** After that part is merged, fetch it, but do not pull it into the
  folder that your `factory.yaml` names until the run is done. If you do, the run stops.

### If the run stopped

What you merged is not touched, whichever way you take. To finish the run as it began:

1. Paste the command of the message. For a realm or a library in git, it puts back the commit with which the run began.
   For a plain folder, it sets the newer one aside as `<folder>.after-<run-id>` and puts the copy of the run in its place.
   When there is no command, the message says what to put back. If the folder has changes that are not committed, commit
   or undo them first.
2. Give your answer to the stop again, for example
   `ygg run approve <run-id> part-done --seen <code>` ([Answer an approval point](answer-an-approval-point.md)).
3. When the run is done, put the newer version back:

   | The command was | Now run |
   | --- | --- |
   | `git -C <folder> checkout --detach …` | `git -C <folder> checkout -` |
   | `git -C <folder> restore …` | `git -C <folder> restore .` |
   | `mv <folder> …` | Remove `<folder>`, and move `<folder>.after-<run-id>` back to its name. |
   | `ygg library pin …` | `ygg library pin` with the newer commit |

> **Caution:** until step 3, every other run from that folder takes the older version too. After a `restore`, a new run
> refuses the realm. Start no other run before step 3.

**Or start a new run**, when the newer guard matters for this change. That is not the same work again: a new run starts from
what is merged. So ask in its brief only for the parts that are left.

### What stops a run

| Changed | The run |
| --- | --- |
| A check, an image, a host or a service that is added, or a file of a template | stops |
| A stage or an approval point that is new or different | stops |
| In `umbrella.yaml`: another realm, graph or library, or a repository's `visibility`, `owner` or `consumes` | stops |
| A version, a prompt, a skill, a limit of turns, tokens or time, fewer hosts, or a stage or approval point that is gone | goes on, and says so when it keeps an older one |
| In `umbrella.yaml`: one more repository, or a change that the run made too, such as one of its own that you merged | goes on |
| The realm's own `README.md`, `docs/` or CI, when nothing in the realm uses them | goes on |

Anything that is not in this table stops the run too.

Two things have limits:

- **Prompts and skills stay as they were when the run began**, also when they carry a security rule. When such a rule must
  hold for this change, start a new run.
- **A run does not keep `ygg` itself.** A newer `ygg` goes on with its own code. When it can no longer read the run,
  finish the run with the `ygg` from before the update, or start a new one. The simplest way is to update `ygg` when no
  run waits.

## 6. What you do by hand

| What | How |
| --- | --- |
| The pointers of the company's repository | After the merges, open one pull request there that moves each submodule to its merged commit. A product with repositories of its own comes first: move its pointers and merge that, and then move the product in the company. |
| A test of all parts together | Look at the product after the last merge. The CI of each repository checks its own part only. |
| A version in `go.mod` | A pull request of its own in the second repository, merged before you approve the gate. |
| Stopping halfway | Close the pull requests that you do not want, and leave the run. `ygg run rm <run-id>` shows what it would remove, and with `--apply` removes it. Make a new request for the rest. |
| The text of a request and of a pull request | Write the request yourself. Take the text of a pull request from `spec.md`. |
| A company that is too large for the planner | Start the run in the folder of one product. |
| A missing `umbrella.yaml` | Copy the one of section 1, change it, and commit it. |
| One repository with no company around it | It cannot be the project of a run yet. List it in a company's folder, and start there. |
