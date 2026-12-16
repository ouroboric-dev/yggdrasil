---
title: Tasks for the product's starter files
status: accepted
date: 2026-12-13
related: [proposal.md, delta.md]
style: spec
---

# Tasks: the product's starter files

The founder approved the proposal on 2026-12-13 (both questions as proposed: the project root stays guarded; the
compose version is the newest 2.x that is at least two weeks old, confirmed at SF-T04's pull request).

How every task works:

- It starts from its repository's `origin/main`, in a fresh worktree under `.worktrees/`.
- It writes its named test first and sees it fail.
- It runs the repository's whole suite and pre-commit.
- It ends with one pull request, pushed with `scripts/as-bot.sh` and opened with `scripts/pr-open.sh`. A pin moves in
  its own task's pull request. A pull request on a repo where one of mine is open stacks on it.
- Fixtures use "Example Studio" and the content smoke's `GET /api/version`. Nothing names an operator.

Sizes: S is under 100 changed lines, M is 100 to 400, L is more. No task needs a paid run.

```text
SF-T00 (fold)
SF-T01 ─┐
SF-T02 ─┴─ SF-T03 ──┬── SF-T04 (niflheim-local) ─┐
                    ├── SF-T05 (helheim-go) ─────┼── SF-T07 ── SF-T08 ──┐
                    └── SF-T06 (midgard-react) ──┘                      ├── SF-T10 ── SF-T11 ── SF-T12
                                  SF-T04..T07 ────── SF-T09 (smoke) ────┘
```

## Decisions the plan makes

These are the plan's own calls, not the founder's. Each has its reason.

- **The renderer lives in Gungnir** (`starter` package), with the model it renders. The realm repos depend on
  Gungnir only, and a realm's test must render its own templates to check them. Odin builds the model and writes the
  files. Gungnir holds interfaces, and a renderer for a template folder is one.
- **Templates are Go `text/template` files** named `<target path>.tmpl` under a realm's `templates/starter/` (the
  runtime realm) or beside the leaf template (`Containerfile` is a plain file of the leaf template, copied by `init`
  as the template is; it needs no rendering, because the leaf's own `release.sh` is the only variable part).
- **`ygg starter` finds realms as `ygg pin` does:** `factory.yaml`'s `realms.dir` store, at the versions the
  umbrella pins.

## Yggdrasil

- [x] **SF-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's approval (given).
  - Done: the PR of this branch.
  - Accept: the v0 spec §9.3 and §9.4 hold `delta.md`; the proposal and delta are `accepted`.
  - Test: the repository's pre-commit passes on the changed files (documents only).

## The schema and the renderer

- [x] **SF-T01 A service's `local:` block, and the compose version.** Layer `gungnir`. Size M. Depends on: nothing.
  - Done: gungnir#101.
  - Accept: `PackService` takes an optional `local` block: `volumes` (name and mount path), `healthcheck` (test,
    interval, timeout, retries), `entrypoint` and `command` (argument vectors that MAY hold `$`), `secrets` (names the
    local run generates) and `env` (values that MAY name a secret as `${NAME}`). A runtime pack takes `compose_version`
    (a `2.x.y` string; a build realm's pack with one is refused). `Pack.ServiceList` and `gungnir.Service` do not
    change, and the existing `$` rule still applies to `env` and `command`. `pack.schema.json` has both.
  - Test, first: a pack with a `local:` block parses; the same pack's `ServiceList` equals the one without the block;
    a `$` in `command` is still refused and one in `local.command` is not; a build realm's `compose_version` is
    refused; a bad version string is refused.
- [x] **SF-T02 A build realm's `settings` and `leaf.make`.** Layer `gungnir`. Size M. Depends on: nothing.
  - Done: gungnir#102.
  - Accept: a build realm's pack takes `settings`, a map from a name (`PORT`) to one of: `{value: "8080"}`;
    `{need: postgres, format: "postgres://postgres@{host}:{port}/app?sslmode=disable"}` (`need` is one of the pack's
    `needs`; `{host}` and `{port}` are the only placeholders); `{consumes: api, format: "http://{host}:{port}"}`
    (wired from the leaf the umbrella lists in `consumes`, by the leaf's directory name); `{secret: true}`. The recipe
    takes `make: {lint: "...", test: "..."}`, two shell command lines run in the leaf's folder. A runtime pack with
    either is refused.
  - Test, first: one case for each of the four forms; an unknown `need`; a placeholder other than `{host}` and
    `{port}`; `make` missing `lint` or `test`; a runtime pack with `settings`.
- [x] **SF-T03 The renderer.** Layer `gungnir`. Size M. Depends on: SF-T01, SF-T02.
  - Done: gungnir#103 (merged).
  - Accept: package `starter` holds `type Model` and `func Render(templates fs.FS, m Model) (map[string][]byte,
    error)`. The model holds the project name, the compose version, the services (with their `local` blocks), the
    leaves (directory, service name, realm, resolved settings, published port or none, its dev container's image, its
    `make` commands, and the consumed leaves) and the secrets. `Render` returns each file by its path in the
    umbrella, in a stable order; it refuses a template that writes outside the umbrella, a template that names a
    field the model lacks, and a leaf with two settings of one name. It reads only `templates`.
  - Test, first: a fixture model (Example Studio, one Go leaf, one web leaf that consumes it) renders a fixed
    template set to golden files; each refusal; two renders are byte-identical.

## The realms

- [x] **SF-T04 The runtime realm ships the root files.** Layer `niflheim-local`. Size L. Depends on: SF-T03.
  - Done: niflheim-local#6.
  - Accept: `pack.yaml` gives `postgres` and `s3` a `local:` block that reproduces the client gallery's hand-made
    services (data volume, `pg_isready` and S3-plus-master healthchecks, SeaweedFS's identity written from the key
    pair, `S3_ACCESS_KEY_ID` and `S3_SECRET_ACCESS_KEY` as secrets), at the pack's own images; and `compose_version`.
    `templates/starter/` holds `compose.yaml.tmpl`, `Makefile.tmpl`, `.env.example.tmpl`, `.gitignore.tmpl` (the lines
    `.env` and `.data/`) and `.devcontainer/devcontainer.json.tmpl`. The Makefile has `help` as the default goal,
    `up`, `down`, `logs`, `ps`, `test`, `lint`, `check`, `reset-volumes`; `up` writes `.env` with random keys when it
    is missing, fetches submodules in a fresh checkout and stops with a message when the machine's compose is older
    than `compose_version`; `test` and `lint` run each leaf's `make` command in a container of that leaf's dev image,
    with the leaf mounted. Only a leaf with a published port is published. `product.start` stays.
  - Test, first (`pack_test.go` and a new `starter_test.go`): rendered with the fixture model, `compose.yaml` parses
    and every service image equals the pack's; no image lacks a digest; one host port is published; `.env.example`
    holds each secret with a placeholder and no real key; the Makefile has the four run targets and the shared four,
    with `help` the default goal; `.gitignore` lines hold `.env`.
  - Founder's hand check at the pull request: the compose version.
- [x] **SF-T05 The Go realm: settings, make, Containerfile.** Layer `helheim-go`. Size M. Depends on: SF-T02.
  - Done: helheim-go#30.
  - Accept: `pack.yaml` lists `PORT` (8080), `DATABASE_URL` (from `postgres`), `DATA_DIR`, `S3_ENDPOINT`, `S3_REGION`,
    `S3_BUCKET`, `S3_ACCESS_KEY_ID` and `S3_SECRET_ACCESS_KEY` (secrets), and `leaf.make` with the commands the
    template's `ci.yml` runs. `templates/api/Containerfile` has the two stages of the proposal: the first is the
    `.devcontainer/devcontainer.json` image running `release.sh`; the second is distroless, nonroot, by digest, runs
    `/api`. `templates/api/.dockerignore` keeps the context small.
  - Test, first: each setting is read by the template's code (`DATABASE_URL`, `PORT`, `HOST`) or named in the
    realm's settings test as read by the product's code, never absent from both; the `Containerfile`'s images carry
    digests; its first image equals the dev container's; `leaf.make` equals the `ci.yml` run lines.
- [x] **SF-T06 The web realm: settings, make, Containerfile.** Layer `midgard-react`. Size M. Depends on: SF-T02.
  - Done: midgard-react#67.
  - Accept: `pack.yaml` lists `PORT` (3000), `HOST` (0.0.0.0), `API_URL` (consumes the API leaf), `S3_ENDPOINT` and
    `S3_BUCKET`, and `leaf.make`. `templates/web/Containerfile`: stage one is the dev container's Node image running
    `release.sh`; stage two is the same Node image by digest, user `node`, `CMD ["./run.sh"]`. `.dockerignore` as
    the gallery's.
  - Test, first: each setting is a name `serve.mjs` reads; digests; first image equals the dev container's;
    `leaf.make` equals `ci.yml`.

## Odin

- [x] **SF-T07 `ygg starter`.** Layer `odin`. Size L. Depends on: SF-T03, SF-T04, SF-T05, SF-T06 (its Gungnir pin).
  - Done: odin#195.
  - Accept: `ygg starter [--replace] [--dry-run] [UMBRELLA]` reads `umbrella.yaml`, loads the pinned realms from
    `factory.yaml`'s `realms.dir`, builds the model (settings resolved from the packs and the `consumes` edges, the
    dev image read from each leaf's `.devcontainer/devcontainer.json`) and renders the runtime realm's
    `templates/starter/` into the umbrella and each leaf template's `Containerfile` and `.dockerignore` into a leaf
    that lacks them. It writes only a missing file, or any file with `--replace`; it stages and commits nothing; it
    refuses a symlink in the way, a path outside the umbrella and a dirty file under `--replace`; it prints one
    line per file (`wrote`, `kept`, `replaced`, or `would write` with `--dry-run`); a second run prints "nothing to
    write". Exit 0 done, 1 refused, 2 usage.
  - Test, first: a golden render for Example Studio's `umbrella.yaml`; idempotence; `--dry-run` writes nothing;
    `--replace` and the refusals; an umbrella with no runtime realm exits 1 with a message; a leaf with no dev
    container exits 1 naming it.
- [x] **SF-T08 `init` calls the same code.** Layer `odin`. Size M. Depends on: SF-T07.
  - Done: odin#196.
  - Accept: `init` renders the starter files after the first leaves exist and commits them in one commit
    (`ygg init: write the starter files of the runtime realm niflheim-local 0.1.0`), as `writeProductStart` commits
    `start.sh`; it still writes `start.sh`. A project with no runtime realm renders nothing. A resumed `init` adds no
    commit. `docs/architecture.md` says so.
  - Test, first: a scripted run: the project root holds the files and `start.sh` after `init`; a resume adds no
    commit; an `init` over a gallery-shaped umbrella that has its own `compose.yaml` keeps it.

## Ouroboric

- [x] **SF-T09 The starter smoke.** Layer `ouroboric`. Size L. Depends on: SF-T04, SF-T05, SF-T06, SF-T07.
  - Done: ouroboric#141.
  - Accept: `scripts/ygg-smoke-starter.sh [--engine docker|podman|both] [--yggdrasil DIR]` copies a gallery-shaped
    umbrella (fixtures in `scripts/testdata/starter/`: Example Studio's umbrella, one Go leaf and one web leaf from
    the realms' templates), runs `ygg starter` on it, starts it with `make up`, waits until healthy, fetches
    `/api/healthz` through the web port and expects 200 and the contract's body, then `make down`. It prints PASS or
    FAIL per check; it never prints `.env`. A `--build` flag builds `ygg` first as the other smokes do. `OU-WI-02`'s
    "Check (not built yet)" line and `OU-WI-08`'s ignored-`.env` line in `standards/one-way-in.md` change to say what
    now checks them. AGENTS.md's scripts table gets its row.
  - Test, first: `scripts/tests/` covers the options and the output format with a fake engine; `make up` against a
    missing compose version fails with the version message.
  - Founder's hand check: run it on Docker and on the Podman machine.
- [x] **SF-T10 The pointers move.** Layer `yggdrasil`. Size S. Depends on: SF-T04 to SF-T08.
  - Accept: Yggdrasil's pointers to `gungnir`, the three realms and `odin` move to the merged commits, through the
    pointer-move flow; nothing else changes.
  - Test: the pointer move's own gate (acceptance run, checks) passes.
  - Done: the PR of this branch.

## The client gallery

- [x] **SF-T11 The gallery takes the files.** Layer `tali-photo/client-gallery`, `repos/api`, `repos/web`. Size M.
  Depends on: SF-T09 passing on both engines, SF-T10. The founder opens these pull requests if the bot has no access
  to `tali-photo`.
  - Accept: in each leaf, a pull request adds the rendered `Containerfile` and `.dockerignore`. In the umbrella, a pull
    request replaces `compose.yaml`, `Makefile`, `.gitignore`, `.dockerignore`, `compose/` with the rendered files
    (`ygg starter --replace`), keeps the gallery's host targets (`start`, `doctor`, `init`, `status`,
    `clean-data`) in a second file the rendered Makefile includes (`-include host.mk`), and says in its description that
    an old Postgres 17 volume needs `make reset-volumes CONFIRM=yes`. `start.sh` stays.
  - Test: on a fresh clone with only make, git and a compose engine, `make up` starts the product and
    `/api/healthz` answers through the web port; `make check` passes.
  - Done: tali-photo/client-gallery-api #1 and #2, client-gallery-web #1 and #2, and the umbrella's pull request,
    merged 2026-12-13 and 2026-12-14. The `.gitignore` was merged by lines, not replaced (see the final review's I1).
- [x] **SF-T12 The hand check.** Layer none. Size S. Depends on: SF-T11.
  - Accept: the founder runs `make up` and `make check` on a fresh clone of the client gallery, on the workstation's
    engine, and clicks through a gallery. The result goes to this change and to the one-way-in design's piece 2.
  - Done: the founder's hand check on a fresh clone, on Podman, passed: `make up`, `/api/healthz` and `make check`.

## Changed while building

Rulings made while executing, each with its reason. The proposal and delta stand.

- **SF-T01 to SF-T03 are merged** (gungnir#101 to #103). Gungnir's `local.env` refuses a `${NAME}` that names no declared secret; `make` stays optional in the pack schema until SF-T05 and SF-T06 are merged, then a small Gungnir change makes it required (follow-up **SF-T06b**).
- **`starter.Model.Check`** refuses unsafe characters in every field a template prints raw (folder, images, realm, durations, volume paths, env names). A template writes `$$` for a literal `$`.
- **SF-T04:** the Makefile also has `-include host.mk` (SF-T11 needs it). `make up` adds to an existing `.env` only the secrets it lacks. The port override is `HOST_PORT_<port>`. Compose version `2.40.3` is the last 2.x release (2025-10-30); Docker Compose is now 5.x and Gungnir's schema accepts 2.x only: the founder decides at niflheim-local#6. `podman-compose` is refused.
- **SF-T05/T06:** `leaf.make` covers only the steps that run in the plain dev image (`gofmt` and `go vet`, `go test -race`; for the web leaf the install, boundaries, lint, typecheck and test steps). The web pack gains `needs: [s3]`.
- **SF-T07:** `Model.Project` is the umbrella folder's name. `--replace` overwrites only a file git tracks that has no uncommitted change.
- **SF-T08:** `init` checks every leaf realm before it creates a leaf, whenever the runtime realm ships `templates/starter/`. A runtime realm without them behaves as before.
- **The final review's two Important findings** are fixed in a last wave. **I1:** `ygg starter` kept an existing `.gitignore` whole, so a product that had one (every factory-made product has `.factory/`) never got the `.env` line, and `--replace` would have dropped its own lines. Now `.gitignore` is merged by lines in every mode (`starter.MergeLines`, shared with `init`): the rendered lines it lacks are appended once each, the product's lines stay, a missing file is created, CRLF is respected, and `--replace` does not replace it (odin `starter-gitignore-lines`). **I2:** a leaf's dev image reaches a host `run` line, and the pattern let a value starting with `-` through. Now the image takes the digest-pinned form the sandbox already requires (gungnir `starter-image-form`).
- **The gallery's API route changed:** the gallery's health route is now `/api/healthz`, a contract change in the gallery API (client-gallery-api #1/#2).
- **Go version alignment:** the gallery's dev container is on Go 1.26.12, as helheim-go's.
- **Podman findings:** Podman's `compose ps` table has no `(healthy)` text, so the Makefile reads health from `compose ps --format json`.
- **The Docker leg stayed unverified:** the founder's machine has no Docker engine (he uses Podman), so the smokes' Docker leg was skipped. `compose_version` 2.40.3 is a floor; the product ran on Compose 5.8.1 (Podman provider), and the schema accepts `2.x.y` values only.
- **Follow-ups not in this change:** **SF-T03b** a leaf data folder in the model and pack (the gallery's `api:/data` outbox is not kept today); the devcontainer needs `initializeCommand: make .env`; nidavellir-go has no `make` or `Containerfile` and is refused once a runtime realm ships starter files; the three realms keep version 0.1.0.

## Review focus

Inputs and conditions the proposal implies that no single task owns end to end. The first five are the likeliest to
bite a person, and each has its test in the task named.

1. **A leaf with no `.devcontainer`** gives `ygg starter` nothing to build `make test` on: it exits 1 and names the
   leaf (SF-T07).
2. **An existing `.env`** is never overwritten by `make up` and its keys are never printed (SF-T04's Makefile test
   runs `make up` twice with a fake compose and compares).
3. **A Postgres 17 volume** meeting Postgres 18 fails at start; the gallery's pull request says how to clear it
   (SF-T11), and the Makefile's `reset-volumes` refuses without `CONFIRM=yes` (SF-T04).
4. **A machine with the `docker` CLI and no engine**, or with Podman only: the Makefile picks the compose program
   that answers, as the gallery's does, and says which it chose (SF-T04).
5. **Ports in use** on the web port: `make up` fails with compose's message and `HOST_PORT_3000` (the published port's own name; no variable is built from a service name) overrides it (SF-T04,
   SF-T09).
6. A web leaf whose API was renamed: `API_URL` is wired from the consumed leaf's directory name, so a rename shows
   as a render error, never as a wrong address (SF-T03, SF-T07).
