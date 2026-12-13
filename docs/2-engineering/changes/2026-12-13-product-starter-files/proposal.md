---
title: The product's starter files (one way in, piece 2)
status: accepted
date: 2026-12-13
related: [delta.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, https://github.com/ouroboric-dev/ouroboric/blob/main/docs/1-company/design/2026-12-12-one-way-in-design.md, https://github.com/ouroboric-dev/ouroboric/blob/main/standards/one-way-in.md]
style: direction
---

# Change proposal: the product's starter files

| | |
| --- | --- |
| **Author** | Claude Code (Sonnet 5.5), from a brainstorming session with the founder, 2026-12-13 |
| **Part of** | [one way in](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/1-company/design/2026-12-12-one-way-in-design.md), piece 2 of 6 (§10) |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |
| **Changes** | `engine/odin`, `engine/gungnir`, and the realms `niflheim-local`, `helheim-go` and `midgard-react`; `ouroboric` (a smoke script and two standards lines); the client gallery product |

Each choice below is marked. **Decided** is the founder's, said in the session. **Proposed** is the author's call,
with its reason.

## Bottom line

Today a product's only way to run is `start.sh`, a script made for the grader. The client gallery got a
`compose.yaml` and a `Makefile` by hand on 2026-12-12. Every other product would have to do the same.

This change makes the files come from the realms:

1. **Each code realm's template ships a `Containerfile`** that builds on its `release.sh`, and declares its runtime
   settings in `pack.yaml`.
2. **The runtime realm ships the root files**: `compose.yaml`, `Makefile`, `.env.example` and a dev container. Its
   services learn what they need to run, not only to be started in a sandbox.
3. **A new command, `ygg starter`, renders them** from `umbrella.yaml` and the packs into any umbrella, and writes
   only files that are missing. `init` calls the same code for a new product. **Decided** (2026-12-13).
4. **The product owns the files from then on.** The standards catch drift later (piece 3 and after).
5. **The client gallery is the first to take them**, and its hand-made files go.

After this change a fresh clone of the client gallery runs with `make up` and nothing else but make, git and a
compose engine. The sandbox and the grader do not change yet (pieces 4 and 5).

## Why

The one-way-in design (§2) found that the factory's only start path was built for the grader and fails on a fresh
clone. Piece 1 made the principle and the rules. Nothing yet gives a product the files that obey them.
`OU-WI-02`, `OU-WI-04`, `OU-WI-05`, `OU-WI-08` and `OU-WI-09` all need those files. Without a generator, each
product repeats the hand work, and each repeat can drift. The gallery's hand-made file already has: it pins Postgres
17.11 and SeaweedFS 4.57, while the runtime realm the factory built and tested against pins 18.4 and 4.45.

## What exists today

| Piece | Today | Where |
| --- | --- | --- |
| Product start | `start.sh`, copied from the runtime realm by `init`; its pack says `product: {start: ...}` | `niflheim-local/templates/product/start.sh`; `engine/odin/internal/engine/init.go` `writeProductStart` |
| Services | `services` in the runtime pack: image, env, ports, command. Gleipnir turns them into the sandbox's compose file; Gungnir refuses `$` in them and Gleipnir mounts nothing for them | `niflheim-local/pack.yaml`; `engine/gungnir/sandbox.go` `Service`; `engine/gleipnir/sandbox/config.go` |
| Release | each leaf template has `release.sh` (OUT folder with the binary or bundle and a `run.sh`) | `realms/helheim-go/templates/api`, `realms/midgard-react/templates/web` |
| Runtime settings | read by the leaf's code: `PORT`, `HOST`, `DATABASE_URL` (API); `PORT`, `HOST`, `API_URL`, `S3_ENDPOINT`, `S3_BUCKET` (web). Written down nowhere but the code and `start.sh` | `cmd/api/main.go`, `serve.mjs` |
| Images in the gallery | hand-made `compose/api.Dockerfile` and `web.Dockerfile`, built from the umbrella's root; base-image digests copied by hand from the leaves' dev containers | `tali-photo/client-gallery` |
| `init` | a node of a factory run; it cannot be run on a product that already exists | `engine/odin/internal/engine/init.go` |

## Goals, non-goals and anti-goals

**Goals:**

1. A product made by the factory has `make up`, `down`, `logs` and `ps`, a `compose.yaml` and a dev container, with
   no hand work.
2. A product that exists already, the client gallery first, can take the same files.
3. Each service's image and settings have one home, the runtime realm's pack (`OU-WI-05`).
4. A fresh clone runs `make up` with only make, git and a compose engine, on Docker and on Podman (`OU-WI-02`,
   `OU-WI-04`).
5. A key the local run needs is made by `make up`, never committed (`OU-WI-08`).

**Non-goals:**

- Changing the sandbox or the grader. They keep their generated compose file and `start.sh` until pieces 4 and 5.
- The checks image and the real `make check` (piece 3). Until then `make check` is `lint` and `test` in the leaves'
  own images.
- Production deployment (the design's non-goal).
- Rendering again over a product's edits. The product owns the files after the first render.

**Anti-goals** (failures even if every check passes):

- A product whose `make up` works only because the factory's own files stay hidden next to it.
- Two homes for one service's flags, as the gallery has for SeaweedFS today.
- A `ygg starter` that overwrites a person's work without being told to.

## What changes

### 1. The realms' services learn to run

`niflheim-local`'s `services` get an optional `local:` block per service. **Decided**, option A of the session: the
runtime pack holds everything a service needs, so the flags have one home. The block holds what a local run needs
and a sandbox does not:

- **volumes**: a named volume and the path it mounts at;
- **healthcheck**: the command and its timings;
- **entrypoint and command**, where a shell is needed (SeaweedFS writes its identity file from the key pair);
- **secrets**: the names of keys that `make up` generates (`S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`), and the
  service's environment that reads them.

Gleipnir ignores `local:` until piece 4. Gungnir's check that refuses `$` in a service's environment and command
applies to the existing fields only, since a `local:` command needs `$`. The block is optional, so no other realm
changes.

### 2. The code realms declare their settings and ship a Containerfile

Each build realm's `pack.yaml` gets a `settings:` list. Each setting is one of:

- a **fixed value** (`PORT: 8080`);
- **wired from a service** the realm `needs` (`DATABASE_URL` from `postgres`; `S3_ENDPOINT` from `s3`), with a
  pattern that takes the service's host and port;
- **wired from a leaf it consumes** (the web leaf's `API_URL`, from its `consumes` in `umbrella.yaml`);
- a **generated secret** (`S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`).

A realm's test checks the list against the names the leaf's own code reads, so a setting cannot be added to the code
and forgotten in the pack.

Each leaf template gets a `Containerfile` at the leaf's root, **proposed**: the leaf is its own repo, so its image
builds from the leaf alone, with the leaf as context, and a leaf's repo can build its own image without the
umbrella. It has two stages. The first is the leaf's own dev container image (its digest is the one in
`.devcontainer/devcontainer.json`); it runs `release.sh` with `OUT` set. The second is a small runtime image,
pinned by digest, that copies `OUT` and runs its `run.sh`. The runtime image of each realm is named in the template
and a realm test checks that the first stage's digest equals the dev container's, so there are no two copies of
it. `OU-WI-05`'s "every image carries its digest" is a realm test on the template.

### 3. The runtime realm ships the root files

`niflheim-local` gets templates for these files at the umbrella's root:

| File | Holds |
| --- | --- |
| `compose.yaml` | the services of the pack (image, `local:` block), one service per leaf built from `<leaf>/Containerfile`, each leaf's settings wired as above, only the web leaf's port published |
| `Makefile` | `help` (the default goal), `up`, `down`, `logs`, `ps`, `test`, `lint`, `check`; `reset-volumes` as the gallery has it |
| `.env.example` | the generated secrets with placeholder values (`OU-WI-08`) |
| `.gitignore` lines | `.env` and `.data/` |
| `.devcontainer/devcontainer.json` | the root `compose.yaml` and a work service (`OU-WI-09`) |

`make up` writes `.env` with random keys on first use (as the gallery does today), fetches submodules when a
checkout is fresh, and runs compose. `make test` and `make lint` run each leaf's own commands in that leaf's pinned
dev container image, never on the host's toolchain (`OU-WI-04`). The commands come from the code realm's pack
(`leaf.make`, **proposed**: the same commands its `ci.yml` runs now, and a realm test compares them). `make check`
is `lint` then `test` until piece 3 adds the checks image to it. Host targets (`start`, `doctor`, `init`) are
allowed under their own names (`OU-WI-04`; the founder confirmed this on 2026-12-13) and are not rendered; the
gallery keeps its own.

The compose program is Docker Compose v2. The runtime pack names the version it needs; `make up` stops with a
message when the machine's compose is older. A `compose.yaml` uses nothing that fails on Docker or on a Podman
machine's engine (`OU-WI-02`).

### 4. `ygg starter` renders them

A new command in Odin. Without a run, it reads `umbrella.yaml`, the packs of the realms the umbrella pins, and the
runtime realm, and renders:

- the root files into the umbrella;
- the `Containerfile` into a leaf whose checkout lacks one (the leaves are their own repos, so these land as
  working-tree changes in each).

It writes only a file that is missing. `--replace` overwrites one, and `--dry-run` prints what it would write. It
writes into the working tree and stages nothing; the person commits and opens the pull requests (**proposed**: for a
product that exists, the founder reviews each file as it lands, and the leaves need their own pull requests). The
command is idempotent: a second run says "nothing to write". It refuses a symlink in the way, as `init`'s writers do.

`init` (the factory run's node) calls the same renderer for a new product, in place of copying `start.sh` alone. It
still copies `start.sh`: that stays until piece 5.

### 5. The client gallery takes the files

Once the command exists, the gallery's umbrella and its two leaves get pull requests that replace the hand-made
`compose.yaml`, `Makefile`, `compose/*.Dockerfile` and `.dockerignore` with the rendered ones. The founder reviews
each. What changes in behaviour:

- Postgres 17.11 becomes 18.4 and SeaweedFS 4.57 becomes 4.45, the realm's pins. A gallery volume made with the old
  Postgres will not start on 18 (the major version changes the data folder): `make reset-volumes CONFIRM=yes` clears
  it. The gallery's local data is development data.
- The gallery's host targets (`start`, `doctor`, `init`, `status`, `clean-data`) move below the rendered ones, under
  their own names.

## Approaches

| | A. The runtime pack holds each service whole | B. The template holds its own service blocks, the pack only the images |
| --- | --- | --- |
| Where a service's flags live | one place | the pack's `command` and the template's block, as today |
| Gungnir | one optional field | none |
| Piece 4 | the sandbox starts the same definition | has to merge the two |
| Cost now | more | less |

**Chosen: A**, by the founder, 2026-12-13.

For how the files come to be, the design (§9.1) already turned down generating them at every change and a command of
Ouroboric's own for everyone. The only open question here was how a product that exists gets them: through `init`
alone (a run and a brief to write files) or a command of its own. **Chosen: the command**, by the founder,
2026-12-13.

## Left to the founder

1. **The project root is guarded today.** The v0 spec (§9.4) says no agent task may change the project root, and
   `OU-WI-07` says a task may change a product's `Makefile` and `compose.yaml`. These disagree. **Proposed**: this
   change leaves the root as the spec has it, so an agent task cannot touch the rendered files until piece 4 or 5
   settles how a task may. A person can. Is that right?
2. **The compose version.** `OU-WI-02` says Ouroboric pins one. **Proposed**: the newest 2.x that is at least two
   weeks old, as the realms' own rule for tools says, chosen at build time and named in the runtime pack. The
   founder confirms the number at the pull request.

## Left to the builder

- The exact names of the pack's fields (`local`, `settings`, `leaf.make`) and the pattern syntax.
- The renderer's engine (Go `text/template` is the obvious start) and how `ygg starter` finds the realms' folders.
- How the realm tests find the names a leaf's code reads.
- The runtime image of each code realm (a distroless digest for Go, the Node image for web are today's choice).

## How it is checked

- **Realm tests** (`niflheim-local`, `helheim-go`, `midgard-react`): the `local:` block and the settings parse; every
  setting is read by the leaf's code; the Containerfile's images carry digests and the first equals the dev
  container's; the pack's `make` commands equal the leaf's `ci.yml`.
- **Odin tests**: a golden render for the gallery's `umbrella.yaml`; idempotence; `--replace` and `--dry-run`; a
  symlink in the way is refused; `init` renders the same files `ygg starter` does.
- **Gungnir tests**: `local:` parses and is optional; the `$` rule still holds for the old fields; the sandbox's
  generated compose file is byte-for-byte the same as before (a test, not a hope).
- **A smoke script**, `ouroboric/scripts/ygg-smoke-starter.sh`, with its own test, as the tooling rule asks: render
  into a copy of the gallery's shape, start it on Docker and on a Podman machine, and fetch `/api/healthz` through the
  web port (the B-193 seam). It is the check `OU-WI-02` says is missing. The standard's two "not built yet" lines
  (`OU-WI-02`'s engines, `OU-WI-08`'s `.env` ignored) change in the same pull request.

## Success criteria

1. On a clone of the client gallery with only make, git and a compose engine installed, `make up` starts the
   product and `/api/healthz` answers through the web port, on Docker and on Podman.
2. Every service image in the rendered `compose.yaml` equals the runtime pack's, digest and all.
3. `ygg starter` run again writes nothing, and never changes a file without `--replace`.
4. The sandbox's generated compose file is unchanged.
5. The gallery's hand-made `compose.yaml`, `Makefile` and Dockerfiles are gone, replaced by rendered ones.

## Work, in outline

The plan comes after approval. In order, each a pull request in the repo it changes:

1. Gungnir: `local:` on a service; the unchanged-sandbox test.
2. `niflheim-local`: the `local:` blocks, the compose version, the root templates.
3. `helheim-go` and `midgard-react`: `settings:`, `leaf.make`, the `Containerfile`, the realm tests.
4. Odin: the renderer and `ygg starter`; `init` calls it.
5. `ouroboric`: the smoke script, its test, the standards lines.
6. Pointers move in Yggdrasil's umbrella (Odin does this; stacked on the above).
7. The gallery's leaves and umbrella take the files.
