---
title: The services probe's answers (RL-T09)
status: accepted
date: 2026-12-08
related: [tasks.md, proposal.md, delta.md, probe-resolver.md, ../../backlog.md]
style: spec
---

# The services probe's answers (RL-T09)

## Bottom line

**Yes: the implementer's session reaches the database and the store.** From the session, in the leaf's sandbox, the
names `postgres` and `s3` resolve, the ports 5432 and 8333 accept a connection, the Go template's test behind the
`integration` tag passes against the database, and the store answers an HTTP request with 200. The `integration`
check of the same attempt passes too.

Two limits go with the answer:

- A lookup through Go's resolver sometimes waits ten seconds or fails, in the session as in a check. It is the
  failure of backlog B-268. Its cause is in [probe-resolver.md](probe-resolver.md) and backlog B-292.
- The session does not have the database's address in its environment. The implementer must give it on the command
  line, as the check does.

## How it was run

On 2026-12-08, with `ouroboric/scripts/ygg-probe-services.sh`
([ouroboric#103](https://github.com/ouroboric-dev/ouroboric/pull/103)), on the real engine. Every agent was scripted:
no model, no credentials, no money. The realms and the engine were each repository's `main`: `odin` `9a30e0d`,
`gleipnir` `72e5d04`, `helheim-go` `85cb84c`, `niflheim-local` `8f21bf0`. The work image was
`localhost/ygg-work:036813d5c9cd` and the firewall image `localhost/ygg-fw:ff37f2323321`.

```sh
ouroboric/scripts/ygg-probe-services.sh --build --folder ~/ygg-it --yggdrasil <a snapshot of each main>
ouroboric/scripts/ygg-probe-services.sh --resolve-seconds 600 --folder ~/ygg-it --yggdrasil <the same>
```

The project is a made-up "Example Studio" with one leaf, `repos/api`, of the realm `helheim-go`. Its runtime realm
`niflheim-local` gives it `postgres` and `s3`. The one task adds the route `GET /version`. Before the scripted
implementer writes it, its session runs four commands in the leaf's sandbox, as a real implementer's commands run.
Then the realm's check ladder judges the task.

The probe has a graph of its own, because the `software` graph refuses a project with one Go leaf:

```text
Run 20261208-203924-2eabe4 failed: node leaves: node move runs the acceptance check accept, and no realm of this
project has an acceptance check accept: a move would check less than it does today
```

Three runs reached the session:

| Run | Folder under `~/ygg-it` | Lookup loop | The run |
| --- | --- | --- | --- |
| `20261208-204347-6f4504` | `probe-services-20261208-214346.xrBN` | none | done, 8 checks passed |
| `20261208-204930-e39540` | `probe-services-20261208-214930.Weqv` | 600 rounds | done, 8 checks passed |
| `20261208-211951-7ec984` | `probe-services-20261208-221951.ZQpy` | 120 seconds | done, 8 checks passed |

## The answers

| Question | From the implementer's session | From a check |
| --- | --- | --- |
| Does `postgres` resolve? | yes, 10.89.2.2, in 1 to 5 ms | yes |
| Does `postgres:5432` accept a connection? | yes, in 1 to 2 ms | yes (the check waits for it) |
| Does a query run? | yes, the template's test passes in 0.04 s | yes, `integration: exit 0` |
| Does `s3` resolve? | yes, 10.89.2.3, in 1 to 4 ms | not asked by this leaf's tests |
| Does `s3:8333` accept a connection? | yes, in 1 to 4 ms | not asked by this leaf's tests |
| Does the store answer HTTP? | yes, 200 in 2 ms, in two runs of three | not asked by this leaf's tests |

### The session's lines

The output of each command is kept beside the session's transcript
(`transcripts/version-t001-implement-1-run-<n>.log` in the run's folder), and the script copies it to `probe/`.
From run `20261208-204930-e39540`, the Go program that asks the two services:

```text
probe session lookup postgres: ok [10.89.2.2] (5 ms)
probe session tcp postgres:5432: ok (1 ms)
probe session lookup s3: ok [10.89.2.3] (1 ms)
probe session tcp s3:8333: ok (1 ms)
probe session http s3:8333: ok status 200 (2 ms)
```

The template's test behind the tag, with the address that the `integration` check uses:

```text
$ YGG_DATABASE_URL='postgres://postgres@postgres:5432/app?sslmode=disable' \
    go test -count=1 -tags integration -run TestTheStoreMigratesAndAnswersQueries -v ./internal/store/
go: downloading github.com/jackc/pgx/v5 v5.10.0
=== RUN   TestTheStoreMigratesAndAnswersQueries
--- PASS: TestTheStoreMigratesAndAnswersQueries (0.04s)
PASS
ok  	api/internal/store	0.044s
probe session query: go test exit 0
```

The container's resolver settings:

```text
== /etc/resolv.conf
search dns.podman dns.podman
nameserver 10.89.5.1
```

### The check's lines

From the ledger of the same run, attempt 1 of `version-t001-implement`:

```text
static: exit 0      unit: exit 0      tdd: exit 0       contract: exit 0
deps: exit 0        security: exit 0  authz: exit 0     integration: exit 0
```

## What the session does not have

- **The database's address.** The work container's environment holds `HOME` and four `XDG_*` variables, and no
  `YGG_DATABASE_URL`. The `integration` check sets the variable itself (`helheim-go`
  `devcontainer/checks/go-integration.sh`). The template's test skips itself when the variable is empty, so a plain
  `go test -tags integration ./...` from the session passes and proves nothing. The command above, with the
  address, is the one that runs the query.
- **A first answer from the store at once.** In run `20261208-204347-6f4504` the store accepted the connection and
  sent no answer in 5 seconds, the probe's limit then:

  ```text
  probe session tcp s3:8333: ok (4 ms)
  probe session http s3:8333: FAIL Get "http://s3:8333/": context deadline exceeded (Client.Timeout exceeded while awaiting headers)
  ```

  That request left a few seconds after the sandbox came up. In the next run the store answered 200 from inside its
  own container 10 seconds after its start, and the session's request got 200 in 2 ms. One slow first answer in
  three runs: it is not explained. No check waits for the store: `go-integration.sh` waits for `postgres` only.
- **A resolver that always answers.** In the lookup loop, about one lookup in eleven waited ten seconds, and about a
  third of those failed. See [probe-resolver.md](probe-resolver.md).

## What it means for RL-T10

- The implementer can run its data tests from its session. The prompt can name the command above: the tag, and
  `YGG_DATABASE_URL` with the address `postgres://postgres@postgres:5432/app?sslmode=disable`.
- The prompt of `helheim-go` says today "You do not need a database for these." The sentence can go, as the task
  says.
- A data test that the session runs can fail with `lookup postgres ... i/o timeout`, as a check can, until B-292 is
  fixed. The prompt should say that such a failure is the sandbox's and that the command is to be run again.

## Limits of this probe

- One realm (`helheim-go`), one engine, three runs.
- The session was scripted: the scripted adapter ran each command in the leaf's work container, as the user the
  agents run as, behind the same firewall. No real agent's CLI was started.
- The store was asked with one unsigned `GET /`. No object was written.
