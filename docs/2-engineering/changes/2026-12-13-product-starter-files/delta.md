---
title: Delta for the product's starter files
status: proposed
date: 2026-12-13
related: [proposal.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: v0 spec §9.3 and §9.4

Each rule below takes effect when the proposal is approved and its tasks merge. Until then the spec stands as it is.

## v0 spec §9.4 Pack layout

**Added**, after the layout of a runtime realm:

> A runtime realm's pack MAY give a service a `local` block. The block holds what a local run needs and a sandbox
> does not: named volumes with their mount paths, a healthcheck, an entrypoint and command that MAY use `$`, and the
> names of the secrets that the local run generates, with the service environment that reads them. Gleipnir's sandbox
> MUST ignore it. The rule that refuses `$` in a service's environment and command applies to the fields outside
> `local`. A runtime pack MUST name the Docker Compose version its files need.

**Added**, to the layout of a build realm:

> A build realm's pack MUST list the leaf's runtime `settings`. Each is a fixed value, a value wired from a service
> the realm `needs`, a value wired from a leaf that the leaf consumes, or a generated secret. A realm's test MUST
> check that the leaf's code reads each setting listed, and no other. The leaf recipe MUST name the commands of its
> `lint` and `test` in a `make` block, and a realm's test MUST check that they are the commands that the template's
> `ci.yml` runs.
>
> A build realm's template MUST hold a `Containerfile` at the leaf's root. It MUST have two stages. The first MUST be
> the image of the leaf's `.devcontainer/devcontainer.json`, by digest; it MUST run `release.sh` with `OUT` set. The
> second MUST be a runtime image, by digest, that copies `OUT` and runs its `run.sh`. A realm's test MUST check that
> every image carries its digest.

**Modified**, the paragraph "The product start": it ends with this sentence.

> The runtime realm also ships the root files of a product: `compose.yaml`, `Makefile`, `.env.example`, the
> `.gitignore` lines for `.env` and `.data/`, and `.devcontainer/devcontainer.json`. Odin's `init` node and the
> command `ygg starter` MUST render them from `umbrella.yaml` and the packs, and MUST write only a file that is
> missing, unless `--replace` is given. After the render the product owns the files. `init` MUST still write
> `start.sh`.

## v0 spec §9.3 Infrastructure target

**Modified**, the "Development" column of the database and the photos rows: a person's `make up` runs the same
images as the sandbox, by digest. The spec's `docker compose` is Docker Compose v2.

## Not changed

The sandbox's generated files, the grader and `start.sh`'s place in grading stay as they are. The rule "No agent task
MAY change the project root" stays; the proposal's first question asks the founder to confirm that.
