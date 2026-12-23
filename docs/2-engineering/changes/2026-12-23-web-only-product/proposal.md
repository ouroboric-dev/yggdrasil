---
title: "A product that is only a web app: proposal"
status: draft
date: 2026-12-23
related: ["tasks.md"]
---

## Why

A person wants a small site with mostly fixed content, such as a site that presents their work and their prices. No
graph builds it. The `spec` step gives every web app an API leaf, and `midgard-react` asks for a store and wires the
app to an API. The person pays to build, run and keep an API, a database and storage that the site does not use.

The first product that needs this is a photographer's public site: one home page, one page for each story (the stories
are pages of a separate app, which the site only links to), two legal pages, in two languages, with links to message the photographer. Its one
outside data is a public list of stories from that separate app, which does not exist yet. The graph is for any such
product, not only this one.

## Goals

- A new product that is one web leaf, built from a brief and a design input, with the approval points of `software`.
- Pages that a search engine and a link preview can read without scripts.
- A public, read-only API that another party runs, built and tested against a mock of its contract.
- A later rework of such a product with `redesign`.

## Non-goals

- Forms that send data, accounts, uploads, payments and any data of the product's own. These are a product for
  `software`.
- A graph for small changes to a web app. `change` serves `nidavellir-go` only, and stays so.
- A plain static host. The product runs as one small container.
- Outside APIs that need a key or a session.
- Pages whose address has a parameter, such as `/story/:id`.

## What changes

### The web realm has a second shape

A web leaf of `midgard-react` that consumes no other leaf is **standalone**. The leaves file does not change for it:
no new field says so.

| | with an API leaf (today) | standalone (new) |
| --- | --- | --- |
| Template | `templates/web` | a second template |
| Needs | `s3` | none |
| Settings | `PORT`, `HOST`, `API_URL` from the API leaf, `S3_ENDPOINT`, `S3_BUCKET` | `PORT`, `HOST` |
| Contract | a copy of the API leaf's | none, or a copy of the outside API's |
| Pages | built by the browser | written as HTML at build time |

- The pack gains a block for the second shape, inside `leaf`. It names its template, needs, settings, make commands
  and the checks that differ. Its needs and settings are its own. Its make commands and checks are those of `leaf`
  where it names none.
- The standalone template holds no API call. Its home page and its first browser test need no server. Its build writes
  an HTML file for each address of the app, and `serve.mjs` answers an address with that file.
- What writes the pages is the realm's: it is in the template's guarded build config and in the checks image, which
  keeps its own copy, as for the build today. The leaf supplies only the list of addresses. The checks, the release
  and the product start build the same way. No task can change it.
- The standalone template has its own `AGENTS.md`. It says where the content lives, how a page is added so that the
  build writes it, and how to read the outside API.
- The checks are the same scripts. A check knows the shape from the command the pack gives it, **never from a file in
  the leaf**. So a leaf with an API cannot drop a check by deleting its contract.
- With no contract, the contract check passes and says so, and the browser check starts no mock. With a contract, both
  work as today.
- A new check of the standalone shape opens each page with scripts off and fails a page with no heading or no text.
- The acceptance run serves a standalone app with the realm's own `serve.mjs`, not with the preview server, so it
  tests what the product runs.

### The outside API

- The operator puts its contract, as OpenAPI text, in what the run takes: the brief, or a resource file once
  `ygg run --resources` exists (B-558). The spec holds it, the plan copies it into the tasks, and the implementer
  writes it to `contracts/api.openapi.yaml`. This is the path a task's contract takes today.
- The app calls it through its own server, as it calls an API leaf today: `serve.mjs` forwards `/api/...` to
  `API_URL`. So the outside service needs no change for browsers, and its paths start with `/api/`.
- The outside service's address is part of the product: a file of the leaf names it, and `API_URL`, when set, takes
  its place. The pack needs no new kind of setting. A product with no outside API has no such file, and its server
  forwards nothing.
- Nothing in the factory requires the leaf to hold the contract that the brief gave. The person checks the spec and
  the plan, and the spec compliance reviewer treats a missing or different contract as a blocker, as today.
- The app reads it when a page is opened, not at build time. An item the service withdraws is gone at the next view.
- A page stays readable when the service does not answer.

### A new step and a new graph

- `jormungandr/web-spec` reads the approved design and writes a `ygg.spec/v1` spec with one leaf, `repos/web`, that
  consumes nothing, and a runtime line. It answers `blocked`, with the reason, for a brief that needs what the
  non-goals name.
- `voluspa/software-web` is `software` with `web-spec` in place of `spec`. It serves `midgard-react` and needs a
  design input. Every other step, gate and prompt is used as it is.

### Odin and the runtime realm

- Where Odin reads a leaf's template, rules, needs, settings, make commands or checks, it reads the shape that the
  leaf's `consumes` selects. This covers `init`, the starter files, the checks and the sandboxes.
- A session that runs before any leaf exists (`web-spec`, `plan`) is given the rules of both shapes, each under its
  own heading.
- The product start of `niflheim-local` starts a web leaf alone, with no database and no store. Today it stops when
  `repos/api` is missing.

### Rework with `redesign`

`redesign` stays as its own proposal says while B-551 builds it. After B-551 is merged, a last step of this change
lets it take a standalone product:

- `redesign-spec` states no data model where there is none.
- It may add a new read of an outside API when the proposal asks for it. Today's rule keeps the calls as they are.

A rework writes the whole product again and marks every screen redesigned or removed. It is no way to make one small
change.

## What does not change

- A web leaf that consumes an API leaf: same template, checks, settings and prompts.
- `software`, its copies, `change`, `change-small` and `ui-design`.
- The steps `spec`, `conformance`, `plan` and `reuse-review`, unless a run shows that `plan` cannot plan a standalone
  product. That would be its own item.

## What this replaces

The acceptance run already has a path for a web app with no API leaf: a preview server, with a mock of the app's own
contract or with no API. No graph makes such a product today. The standalone shape takes its place: from the new realm
version on, **every** web leaf that consumes no leaf is standalone, and the old path and its tests go. A project that
has such a leaf stays on its old realm version, or moves its app to the new template.

## Leaves

In this order. Each starts after the one before is merged and its pin has moved.

1. `engine/gungnir`: the second shape in the pack format.
2. `engine/odin`: choosing the shape.
3. `realms/midgard-react`: the template, the server, the checks and the pack block.
4. `realms/niflheim-local`: the product start.
5. `engine/jormungandr`: `web-spec`.
6. `libraries/voluspa`: `software-web`.
7. After B-551: `redesign` takes a standalone product (`jormungandr`, `voluspa`).

`libraries/voluspa` waits for B-559, which moves its pins.

By the founder's decision of 2026-12-23, step 5 (`jormungandr`, B-576) is built early, beside steps 2 to 4. Its pin
still moves in its place, after them, and its text is checked again then.

## Success criteria

- `ygg run --graph voluspa/software-web` with a brief and a design input ends done, with one leaf, `repos/web`, and no
  API leaf. No sandbox of the run starts a database or a store.
- `make up` in the product starts one service. Its pages answer with their heading and text to a request that runs no
  script.
- With an outside contract in the brief, the leaf holds its copy, the browser tests pass against its mock, and the
  built app reads it through its own server.
- A brief that asks for accounts or for a form that sends data stops at the spec with the reason.
- A run of `software` on a product with an API leaf gives the same template, checks and settings as before.
- After step 7, `redesign` on a standalone product reaches its plan approval point.
- Each repo's tests are written first and fail before their change. A scripted-agent run on a real engine shows the
  first three criteria before B-566 is called done.

## Risks

- **A realm version.** The new shape is a new version of `midgard-react`. A project pinned to an older version stops at
  its start until its pin moves.
- **Libraries reach runs at once.** A moved pointer of a library or a realm is used by the next run. Odin must accept
  the pack block before the realm ships it.
- **A contract in the brief can be copied wrong.** A model retypes it through spec, plan and task. A person reads it at
  the spec and plan approval points. Nothing compares it with the outside service.
- **Prerendering and the screen model.** A hook that reads browser state (the language, the theme) must not break the
  build. The template must show how, and the first run must prove it.
- **The screen sessions know one address per screen.** A product in two languages has two addresses for one screen.
  The plan builds both; the pictures compare one.
- **Photos and copy.** Until B-558 and B-559 land, a run takes only the brief and the design input. The site has
  placeholder text and pictures until a person adds them.

## Approaches

| | How | Trade-off |
| --- | --- | --- |
| **A** (chosen 2026-12-23) | A second shape inside `midgard-react` | Each check is written once, and `redesign` uses the same realm. The pack format and Odin learn that a realm has two shapes. |
| B | A new realm with its own template and checks | Today's realm and Odin stay as they are. Most checks are copied, each fix is made twice, and a new repo is needed. |

A graph that only leaves out the API leaf was dropped: the realm still asks for a store and wires the app to an API.

## Decisions

- **Decided 2026-12-23:** A, a second shape inside `midgard-react`.
- **Decided 2026-12-23:** the graph is generic, and must fit the photographer's site.
- **Decided 2026-12-23:** rework with `redesign` is in scope. B-551 keeps its own proposal (web app with an API).
- **Proposed:** a web leaf that consumes no leaf is standalone, with no new field in the leaves file.
- **Proposed:** the outside API is in the first version. No graph can add it later to a built web app until step 7.
- **Proposed:** the app forwards to the outside API through its own server.
- **Proposed:** the graph is `software-web` and the step `web-spec`.
- **Proposed:** a standalone product still pins the runtime realm, so that it gets `start.sh` and the starter files.

## Notes

- A smoke of `software-web` in the umbrella's `scripts/` is made by hand, in its own pull request.
