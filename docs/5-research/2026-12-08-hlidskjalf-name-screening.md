---
title: Hlidskjalf name screening
status: draft
date: 2026-12-08
related: [../1-product/design/2026-12-08-graph-editor-design.md, 2026-10-19-voluspa-name-screening.md]
style: research
---

# Hlidskjalf name screening

The screening of the name `hlidskjalf` (Old Norse `Hliðskjálf`, Odin's high seat, from where he sees all the
worlds) for the graph editor, a local page that draws a factory graph as a map. It is the first
screening of this name, before it is used in a package, a repo or a page. It follows the method of the
[Voluspa name screening](2026-10-19-voluspa-name-screening.md), and so the company's name checks of 2026-10-12.
The tool is described in the [graph editor design](../1-product/design/2026-12-08-graph-editor-design.md).
Everything was checked on 2026-12-08. The trademark part is a web screening, **not a clearance search**.

## Forms screened

- `hlidskjalf` and `hlidskjalf-cli`: the forms a repo, a package or an image would use.
- `hliðskjálf`: the Old Norse spelling. npm, PyPI, crates.io, Docker Hub and Homebrew allow only ASCII names, so
  it can't be a package name there. It was searched on GitHub and the web.
- `hlidskialf`: a likely misspelling.

## Registries and GitHub

Each registry's public API, queried on 2026-12-08 with a generic client name. Only the names being screened were
sent. "Free" means the lookup found no such name. Each lookup was first tried with a name known to be taken
(`yggdrasil` on npm, `asgard` on PyPI, `mimir` on crates.io, `gleipnir` on Docker Hub, `odin` on Homebrew and on
GitHub), and each answered "taken" (HTTP 200).

| Where | Lookup | Result |
| --- | --- | --- |
| npm | `https://registry.npmjs.org/hlidskjalf` | **taken** (200): a terminal UI for monitoring Turborepo tasks, built with Ink. MIT, a single author, created 2026-03-15, version 0.4.5 published 2026-09-29. 10,917 downloads from 2026-11-07 to 2026-12-06 (`https://api.npmjs.org/downloads/point/last-month/hlidskjalf`) |
| npm | `https://registry.npmjs.org/hlidskjalf-cli`, `/hlidskialf` | free (404) |
| npm search | `https://registry.npmjs.org/-/v1/search?text=hlidskjalf` | 2 packages: `hlidskjalf` (above) and a package under a personal scope, `hlidskjalf-mobile` (no description, created 2026-09-16, 21 downloads in the same month) |
| npm search | `https://registry.npmjs.org/-/v1/search?text=hlidskialf` | 0 packages |
| PyPI | `https://pypi.org/pypi/hlidskjalf/json`, `/hlidskjalf-cli/json`, `/hlidskialf/json` | free (404) |
| crates.io | `https://crates.io/api/v1/crates/hlidskjalf`, `/hlidskjalf-cli`, `/hlidskialf`, and a search for `hlidskjalf` | free (404); the search finds no crate |
| Docker Hub | `https://hub.docker.com/v2/users/hlidskjalf/` | **taken** (200): a user account joined 2019-07-17, no profile details |
| Docker Hub | `https://hub.docker.com/v2/users/hlidskjalf-cli/`, `https://hub.docker.com/v2/orgs/hlidskjalf-cli/` and the same without the trailing slash | free (404 on all three), unconfirmed (see below) |
| Docker Hub search | `https://hub.docker.com/v2/search/repositories/?query=hlidskjalf` | 0 repos |
| Homebrew | `https://formulae.brew.sh/api/formula/hlidskjalf.json`, `/api/cask/hlidskjalf.json`, `/api/formula/hlidskjalf-cli.json` | free (404) |
| GitHub account | `https://api.github.com/users/hlidskjalf` | taken: a personal account created 2014-05-27, 16 public repos, last profile update 2020-11-08, bio "IT, App developer, Indie Game developer" |
| GitHub, our org | `https://api.github.com/repos/ouroboric-dev/hlidskjalf` | free (404) |
| GitHub repos | `https://api.github.com/search/repositories?q=hlidskjalf+in:name` | 34 repos; the largest has 2 stars |
| GitHub repos | the same search for `hlidskialf` | 4 repos; the largest is an Android alarm clock with 17 stars |
| GitHub repos | `https://api.github.com/search/repositories?q=hliðskjálf` (URL-encoded) | 6 repos, the largest with 3 stars |

Method notes:

- Docker Hub's `users` endpoint misses organisations and reserved names (found on 2026-10-12). The `orgs` endpoint
  was asked for `hlidskjalf-cli` with and without the trailing slash (`https://hub.docker.com/v2/orgs/hlidskjalf-cli/`
  and `.../hlidskjalf-cli`) and answered 404 both times. For the taken names it answers 308, a redirect to the
  `users` endpoint (`orgs/hlidskjalf/` and `orgs/gleipnir/`), so it does answer "taken" in its own way. Even so,
  reserved names are not excluded, so the "free" for `hlidskjalf-cli` on Docker Hub stays unconfirmed.
  Ouroboric publishes images on GHCR only, so this does not matter for us.
- The GitHub repos are small personal projects. A few are close to our field: the source of the npm package (no
  stars), a desktop-app add-on that shows Hlidskjalf as a job list in a pane, and an edge co-processor with a
  HUD (3 stars). They are found by the search addresses above. Others are a Wi-Fi planner, a media viewer for open directories and a
  Magma computation tool.
- The `hlidskialf` hits are an old Android developer's personal account and a blog engine, not a product with the
  Hlidskjalf spelling.

## The npm package

The one live software use of the exact name is the npm package `hlidskjalf`, a terminal UI that shows Turborepo
task progress (`https://registry.npmjs.org/hlidskjalf`; a web search found only its npm listing at
`https://www.pkgstats.com/pkg:hlidskjalf`). It is a developer tool, it shows a view of running work, and it is
actively published and used (about 11,000 downloads a month). It is the nearest neighbour found, in the same
field as a graph editor for a factory. It was not read beyond its registry entry, so what it does inside is
unconfirmed.

## The web

A web search for "Hlidskjalf software tool github" found no project of that name. A search for the npm package
found only its own listings. Web searches for the name are dominated by the myth.

The domains `hlidskjalf.com`, `hlidskjalf.io` and `hlidskjalf.dev` each answered HTTP 200 on 2026-12-08. What they
hold was not read, so who owns them and what they show is unconfirmed.

## Trademarks

A web search for "HLIDSKJALF trademark" on 2026-12-08, made with the web search tool of the agent tooling (a
general web index, no single site), found no trademark record for HLIDSKJALF. It returned only
Norse-themed marks of others (for example ÚLFHÉÐNAR, VANADIS, HRÍMNIR), none the same. This is an absence in a
web search, not a finding that no mark exists.

What could not be checked: none of the official registers was queried. The earlier screening found that TMview,
the USPTO search and the WIPO Global Brand Database do not answer a plain script, and that the UK register
refused a fetch. This screening did not try them again. A web search is no substitute: a mark could exist that it
did not surface.

## Analysis

[ANALYSIS] Hlidskjalf is a word from myth, like Voluspa. No trademark turned up and none of the three registers a
legal check would use was read, so there is no legal finding either way. The word is also hard to spell: the
misspelling `hlidskialf` already exists as someone's name for an unrelated account, and a reader will often type
`hlidskjalf` wrongly.

[ANALYSIS] The bare name is taken on npm by an active developer tool, a Turborepo monitor with about 11,000
downloads a month, and on Docker Hub and on GitHub as a personal account. That differs from Voluspa, which had
every registry name free. For us it matters little in practice: the factory publishes no npm package and no
Docker Hub image, and `ouroboric-dev/hlidskjalf` is free. It would matter if the tool were ever published on npm
as `hlidskjalf`, which is not possible without a scope, because the unscoped name is taken, or promoted under this name beside the Turborepo tool,
which a developer searching the name would meet first.

[ANALYSIS] `hlidskjalf-cli` is free on every registry checked except unconfirmed Docker Hub, but a name that
differs from a live tool's only by a suffix does not give a separate identity.

## Verdict

**Not clear to use as a free-standing name.** It is usable as a component name under the Ouroboric umbrella only
if the founder accepts the npm overlap. The exact name `hlidskjalf` is taken on npm by an active, used developer tool
in an adjacent field, and by accounts on Docker Hub and GitHub. No trademark was found in a web search, but the
official registers were not read. It would be clear for a repo `ouroboric-dev/hlidskjalf` and a Go module,
as `voluspa` is, and not clear for an npm package or a product brand. The decision is the founder's, as it was
for Voluspa: accept the name for the component only, or choose another. If it is ever marketed on its own, a
formal search in the official registers comes first, as the 2026-10-12 decisions require.

**Decided 2026-12-08:** the founder accepted Hlidskjalf as the name of the component, with the npm overlap. It is
not a product brand and not an npm package.
