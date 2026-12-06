# Operations

This folder contains the runbooks to operate Yggdrasil: install, upgrade, `ygg doctor` and recovery. It
fills as v0 becomes usable.

The paid proof runs, in order, with their commands and what to write down, are in [Proof runs](proof-runs.md).

The local model server, from its setup to troubleshooting, is in [Local models](local-models.md).

The checklist for a finished realm is in [realm-readiness.md](../../2-engineering/realm-readiness.md). How to
make a new realm is in [Create a realm](../how-to/create-a-realm.md).

## Name a graph

A run names the graph it follows. A graph is a folder in [Voluspa](https://github.com/ouroboric-dev/voluspa), such
as `software`, with a `graph.yaml` and the stage prompts. It holds no stack and no leaf recipe; the realms hold
those.

- `ygg run --graph <name|dir>`: a bare name is found in the `graphs` store, the folder that `graphs.dir` of
  `factory.yaml` names. A path is used as it is.
- The graph pin: when `--graph` is a name, the first run of a project writes `graph:` and `graph_version:` at
  the top of its `umbrella.yaml`. A path pins nothing. A later run of another graph, or of another version, is
  refused. A project that still pins a realm at the top is refused, with the way to pin a graph.
- Every leaf pins its own realm in `umbrella.yaml`, and the realm of a leaf comes from that pin alone. There is no
  lead realm and no `ygg run --realm`.
- The runtime pin: a project pins one runtime realm, such as `niflheim-local`, with `runtime` and `runtime_version`
  at the top of its `umbrella.yaml`. `init` records it from the leaves file, and the run starts the services for the
  `needs` of the leaves' realms from it.
- `--realm` is for `ygg sandbox build` only, which builds the stack of each realm it names (or `--all`).

### The UI design in three stages

A run of the `software` graph whose spec names a leaf of a UI realm designs the screens in three stages before the
UI gate. A run with no UI realm skips all three and the gate.

1. `ui-outline` (role `planner`) lists the screens: each one's id, address and flows, and the components it uses.
2. `ui-recipes` (role `planner`) writes one recipe for each component the outline names.
3. `ui-design` runs one session for each screen, in the role `designer`. Each session sees its own screen, the
   recipes of its components and the screen it replaces from an earlier design, and nothing of the other new
   screens. Odin joins the answers into one design in the outline's order and checks the whole. A screen the join
   refuses is asked again alone, with the reason, up to `attempts` (3) in one run of the stage.

`ui.md`, the prototype pages and the gate are the same as for a design made in one piece.

**`parallel`.** The `ui-design` node of `graph.yaml` sets `parallel: 1`: one screen at a time. To run N screens
together, copy the `software` graph folder, change the number in the copy's `graph.yaml`, and give the copy's path
to `ygg run --graph`. Higher values finish sooner and use about the same tokens, but the provider sees N requests
at once. A provider that rate-limits answers
some of them with an error, and each failed session counts as a failed attempt of its screen. A local model server
serves one request at a time (see [Local models](local-models.md)), so `parallel` above 1 gains nothing there. The
token, turn and dollar caps are checked before each session starts. When a cap is reached no new session starts,
the sessions already running finish, and their usage counts. Start with 1 and raise it only after a run showed
that your provider and caps allow more.

**Resume.** A resume of a stopped run asks only the screens that have no kept answer; the others are not run again,
and cost nothing. This holds for a stop of any kind: a cap, a failed session or a screen that was blocked.

- A screen whose session answers that it is blocked stops the run at `external-input`, and the stop names the screen
  and gives its reason. Give what the screen lacks, as the reason says, then `ygg resume`: the blocked screen is asked again and the screens already answered are kept.
- A session ended for silence (no output for 5 minutes by default; an `opencode` role's `inactivity` in
  `factory.yaml` sets this time, from 30s to 1h) or for a cap on its tokens or turns fails that screen only, and it
  is asked again alone within `attempts`.
- A rejection at the UI gate is different: it runs all three stages again, from `ui-outline`, with the reason as
  the `rejection` the stages read. The kept answers belong to the design that was rejected, so none is reused.

**What the UI gate shows.** `ygg review <run-id> <gate>` serves the prototype of every screen, in light and dark at
390, 820 and 1280 pixels, with a verdict and a reason for each screen and for the whole design. When the product has
an earlier UI design, the page also lists the components whose recipe is kept or changed and the screens that
replace an earlier screen. It shows the joined design, so the gate looks the same whatever `parallel` was. A saved
choice approves nothing: run `ygg approve` or `ygg reject` after it.

### Run the content smoke run

`ygg-smoke-realms.sh --graph software --brief <brief> --tag h15` (in `ouroboric/scripts`) runs the content smoke
run on the real realms.

- The first time, and whenever the images are gone, add `--build`: it builds the sandbox image of every realm.
- An unattended content run stops at `version-t1-contract-gate` (B-072), with exit code 3. It needs `ygg approve`.
- Approve and resume need the engine environment (`CONTAINER_HOST`, the devcontainer CLI on `PATH`, the empty
  registry auth). Run them under `ygg-engine.sh`, from the folder that holds your `ouroboric` and `yggdrasil`
  clones side by side:

```zsh
cd yggdrasil/odin
../../ouroboric/scripts/ygg-engine.sh run --folder ~/ygg-it/content -- \
  go run ./cmd/ygg approve <run-id> <gate> --project <project> --note "..."
../../ouroboric/scripts/ygg-engine.sh run --folder ~/ygg-it/content -- \
  go run ./cmd/ygg resume <run-id> --project <project>
```

- `--folder` is the folder that holds `factory.yaml`.
- `<project>` is the project folder, the one the smoke script prints as `smoke-realms: made <project>`. The run
  lives there. Odin's `--project` defaults to `.`, so without it the commands do not find the run.
- With `ygg` on `PATH`, `ygg approve …` replaces `go run ./cmd/ygg approve …`.

The `ygg resume` and `ygg approve` lines that `ygg` prints on a stop do not carry this environment (B-096).

## A run stops at `finding-disputed`

A reviewer raised a finding, and the implementer said with a check and a test that the reviewer is wrong. The run
stops with exit code 3 when no check of the loop can settle the dispute, or when the attempts ran out with a
disputed blocker that no check settled. This is not `attempts-exhausted`.

- Read the gate file or `ygg status`: it shows both sides, the reviewer's claim and location and the implementer's
  evidence.
- You rule for the implementer with `ygg approve <run-id> <gate> --note "..."`, then `ygg resume`. The finding stays
  open in the ledger until B-113 is built.
- You rule for the reviewer by sending the work back with guidance (`ygg reject`).
- A dispute that a check settled does not stop the run. The finding is `overruled`, and `ygg status` lists it with
  both sides and the check run, so you can audit it afterwards.
