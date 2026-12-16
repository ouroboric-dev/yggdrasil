---
title: Delta for the product's starter files
status: accepted
date: 2026-12-13
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: v0 spec §9.3 and §9.4

The founder approved the proposal on 2026-12-13, and the v0 spec holds this delta since SF-T00 folded it. The text below
matches what the tasks built (tasks.md, "Changed while building").

## v0 spec §9.4 Pack layout

**Added**, after the layout of a runtime realm:

> A runtime realm's pack MAY give a service a `local` block. The block holds what a local run needs and a sandbox
> does not: named volumes with their mount paths, a healthcheck, an entrypoint and command that MAY use `$`, and the
> names of the secrets that the local run generates, with the service environment that reads them. Gleipnir's sandbox
> MUST ignore it. The rule that refuses `$` in a service's environment and command applies to the fields outside
> `local`. A `${NAME}` in `local`'s environment that names no declared secret is refused. A runtime pack MUST name
> the Docker Compose version its files need (`compose_version`, a `2.x.y` string; a build realm's pack with one is
> refused). The value is a floor, not a pin: the schema accepts `2.x.y` values only, the pinned 2.40.3 itself was never
> run, and the product has been run on Compose 5.8.1 with Podman as the provider.

**Added**, to the layout of a build realm:

> A build realm's pack MUST list the leaf's runtime `settings`. Each is a fixed value, a value wired from a service
> the realm `needs`, a value wired from a leaf that the leaf consumes, or a generated secret. A realm's test MUST
> check that the leaf's code reads each setting listed, and no other. The leaf recipe SHOULD name the commands of its
> `lint` and `test` in a `make` block (`leaf.make`), covering the steps that run in the plain dev image; `make` is
> optional in the pack schema until the realms carry it, and a later change makes it required. A realm's test MUST
> check that the commands are the ones that the template's `ci.yml` runs.
>
> A build realm's template MUST hold a `Containerfile` and a `.dockerignore` at the leaf's root. The `Containerfile`
> MUST have two stages. The first MUST be
> the image of the leaf's `.devcontainer/devcontainer.json`, by digest; it MUST run `release.sh` with `OUT` set. The
> second MUST be a runtime image, by digest, that copies `OUT` and starts it with `run.sh`, or with the binary `run.sh`
> would start when the image has no shell (helheim-go's distroless image has `ENTRYPOINT ["/api"]` and no `run.sh`;
> midgard-react's Node image has `CMD ["./run.sh"]`). A realm's test MUST check that
> every image carries its digest.

**Modified**, the paragraph "The product start": it ends with this sentence.

> The runtime realm also ships the root files of a product: `compose.yaml`, `Makefile`, `.env.example`, the
> `.gitignore` lines for `.env` and `.data/` (a template file whose lines are merged into the product's own
> `.gitignore`, never replacing it), and `.devcontainer/devcontainer.json`. Odin's `init` node and the
> command `ygg starter` MUST render them from `umbrella.yaml` and the packs, and MUST write only a file that is
> missing, unless `--replace` is given (which overwrites only a file that git tracks and that has no uncommitted
> change). After the render the product owns the files. `init` MUST still write `start.sh`. When the runtime realm
> ships `templates/starter/`, `init` MUST check every leaf realm before it creates a leaf, and MUST refuse, naming the
> realm, when a leaf realm lacks what the files need (`leaf.make`, a `Containerfile`, a dev container in the leaf
> template or on disk for an existing leaf, a realm pin); a runtime realm without starter files behaves as before.

## v0 spec §9.3 Infrastructure target

**Modified**, the "Development" column of the database and the photos rows: a person's `make up` runs the same
images as the sandbox, by digest.
The first draft's sentence "`docker compose` is Docker Compose v2" is dropped: `compose_version` now says it.

## Not changed

The sandbox's generated files, the grader and `start.sh`'s place in grading stay as they are. The rule "No agent task
MAY change the project root" stays; the founder confirmed it on 2026-12-13.
