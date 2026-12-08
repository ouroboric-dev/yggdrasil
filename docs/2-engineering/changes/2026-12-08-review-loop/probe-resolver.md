---
title: Why the sandbox's resolver timed out (RL-T11)
status: accepted
date: 2026-12-08
related: [tasks.md, proposal.md, probe-services.md, ../../backlog.md, ../2026-10-27-firewall-resolvers/proposal.md]
style: spec
---

# Why the sandbox's resolver timed out (RL-T11)

## Bottom line

**The cause is in the sandbox's firewall, and it is common, not rare.** The firewall's `dnsmasq` forwards a
service's name to the engine's resolver from a random port. When that port is one a program in the work container
used for a lookup a moment before, the kernel redirects `dnsmasq`'s own question back to `dnsmasq`. The question
never reaches the engine's resolver. For about 40 seconds `dnsmasq` then gives no answer to that question, to any
program that asks from a new port. Go's resolver asks from a new port at each try, so it fails with `i/o timeout`
after 10 seconds. A program that asks through the C library is not caught, because it asks again from the same
port.

On the real engine, in a sandbox that did nothing else, a loop that looked up `postgres` and `s3` once a second
lost about one lookup in eleven. The first was lost 17 seconds after the loop began. The engine's resolver, asked
directly, answered 1,200 of 1,200 questions.

The fix is backlog B-292. It changes a guardrail, the egress firewall, so it needs the founder's approval.

## The failed check

Read on 2026-12-08, read-only: `logs/client-gallery-lite-t008-implement-5-integration.log` of run
`20261208-072415-eecfb4`, and that run's ledger.

- Five tests failed, in three packages (`store`, `photo`, `auth`). Each failed after 10.01 seconds with the same
  line, from another port each time:

  ```text
  failed to connect to `user=postgres database=app`: hostname resolving error: lookup postgres on 10.89.1.1:53: read udp 10.89.1.2:57366->10.89.1.1:53: i/o timeout
  ```

- The check ran from 12:59:13 to 13:00:26 (UTC). Before its tests the check waits for `postgres:5432` with bash,
  and that wait passed. The packages `gallery` and `image` passed in the same check.
- It is the only one of the run's 65 `integration` checks with a resolver error. Three others failed; their logs
  hold no resolver error.
- The leaf's sandbox had come up at 12:51:33. The firewall refreshes its rules every 300 seconds, so its nearest
  refreshes were near 12:56:33 and 13:01:33. The failures do not sit on one.
- The ledger shows no sandbox of that run that started or stopped between 12:51:33 and 13:03.

Ten seconds is Go's resolver: two tries of five seconds each.

## The path of a lookup

Read in `gleipnir` `72e5d04`: `sandbox/config.go` (the compose file) and `sandbox/assets/egress.sh` (the firewall),
and inside the probe's own sandbox.

- The compose project has two networks: `default`, and `services`, which is internal. `postgres` and `s3` are on
  `services` alone. The firewall container `fw` is on both. The work container shares `fw`'s network namespace
  (`network_mode: service:fw`).
- `egress.sh` takes as its one resolver the nameserver of the `default` network: the engine's resolver
  (aardvark-dns) at the network's gateway, `10.89.5.1` in the probe and `10.89.1.1` in the failed check. It rewrites
  `/etc/resolv.conf` to name it alone.
- Every DNS question of a process that is not root and not `nobody` is redirected to a `dnsmasq` in the same
  namespace:

  ```text
  -A OUTPUT -p udp -m udp --dport 53 -m owner --uid-owner 0 -j RETURN
  -A OUTPUT -p udp -m udp --dport 53 -m owner --uid-owner 65534 -j RETURN
  -A OUTPUT -p udp -m udp --dport 53 -j REDIRECT --to-ports 5353
  ```

- `dnsmasq` 2.90 answers the allowed outside hosts from a file. It keeps no cache, and it forwards each question
  about a service to the engine's resolver:

  ```text
  port=5353
  no-resolv
  cache-size=0
  addn-hosts=/run/ygg-fw/hosts
  server=/postgres/10.89.5.1
  server=/s3/10.89.5.1
  ```

So an error text that names `10.89.1.1:53` is an answer that `dnsmasq` did not give. The program believes it
asked the engine's resolver.

## The loop on the real engine

Run with `ouroboric/scripts/ygg-probe-services.sh --resolve-seconds N`
([ouroboric#103](https://github.com/ouroboric-dev/ouroboric/pull/103)): free, every agent scripted. The
implementer's session runs a Go program in the leaf's container that looks up `postgres` and `s3` with Go's own
resolver, once a second. Nothing else ran on the engine. The runs and their folders are in
[probe-services.md](probe-services.md).

### Run `20261208-204930-e39540`: 600 rounds

The first version of the loop counted rounds, not seconds. Its lost lookups took ten seconds each, so 600 rounds
took about 26 minutes and 40 seconds. The loop began at about 20:50:26 (UTC).

| | Lookups | Failed (`i/o timeout`) | Answered after 10 s | Lost in all |
| --- | --- | --- | --- | --- |
| `postgres` | 600 | 20 | 37 | 57 |
| `s3` | 600 | 17 | 36 | 53 |
| Both | 1,200 | 37 | 73 | 110 (9.2%) |

A lookup that is answered after 10 seconds lost its `AAAA` question and kept its `A` answer. A lookup that failed
lost its `A` question. A program that connects with a limit under 10 seconds fails on both.

Timing:

- In the first 10 minutes, 41 lookups were lost: 12 of `postgres` (4 failed) and 29 of `s3` (5 failed). The loop
  spent 410 of those 600 seconds waiting.
- The lost lookups come in blocks of one name. Before any command by hand there were 12 blocks: ten of four
  lookups in a row, which is 40 seconds, one of five and one of eight (91 seconds). A new block began about every
  60 seconds.
- The first block began 17 seconds into the loop: `s3`, five lookups. The next began at 1m26s (`postgres`), 2m24s,
  3m25s and 4m28s.
- The firewall's refreshes were at 20:54:59 and 20:59:59, which is 4m33s and 9m33s into the loop. Five blocks
  began before the first one.
- From 13m59s into the loop, commands were run by hand in the sandbox (below), and some asked the same questions.
  The counts of the first 10 minutes and the 12 blocks hold nothing of them.

The first lost lookup:

```text
probe session resolver s3 at 17s: FAIL lookup s3 on 10.89.5.1:53: read udp 10.89.5.2:45937->10.89.5.1:53: i/o timeout (10005 ms)
```

It is the line of the failed check, with another address.

### Run `20261208-211951-7ec984`: 120 seconds, a new sandbox, no command by hand

The loop now ends by the clock.

```text
probe session resolver: started 2026-12-08T21:20:54Z, each name once a second for 120 s
probe session resolver postgres at 11s: FAIL lookup postgres on 10.89.5.1:53: read udp 10.89.5.2:40777->10.89.5.1:53: i/o timeout (10007 ms)
probe session resolver postgres at 33s: FAIL lookup postgres on 10.89.5.1:53: read udp 10.89.5.2:54302->10.89.5.1:53: i/o timeout (10006 ms)
probe session resolver postgres at 43s: FAIL lookup postgres on 10.89.5.1:53: read udp 10.89.5.2:38351->10.89.5.1:53: i/o timeout (10003 ms)
probe session resolver postgres at 53s: FAIL lookup postgres on 10.89.5.1:53: read udp 10.89.5.2:58511->10.89.5.1:53: i/o timeout (10008 ms)
probe session resolver postgres at 1m3s: FAIL lookup postgres on 10.89.5.1:53: read udp 10.89.5.2:43902->10.89.5.1:53: i/o timeout (10006 ms)
probe session resolver s3 at 1m24s: slow (10006 ms)
probe session resolver s3 at 1m34s: slow (10008 ms)
probe session resolver s3 at 1m44s: slow (10006 ms)
probe session resolver s3 at 1m54s: slow (10006 ms)
probe session resolver postgres: 43 lookups in 120 s, 5 failed, 0 slower than 1 s, slowest 10008 ms
probe session resolver s3: 43 lookups in 120 s, 0 failed, 4 slower than 1 s, slowest 10008 ms
```

## What was seen by hand

While the first loop ran, commands were run in that sandbox's containers with `podman exec`, through
`ygg-engine.sh run`. They only asked questions and read `/proc`. One small program was copied to the work
container's `/tmp`: it sends one DNS question from a socket of its own and waits 3 seconds for the answer.

**Who loses the question.** The same questions, asked two ways from the work container:

| Asked | `postgres` `A` | `postgres` `AAAA` | `s3` `A` | `s3` `AAAA` |
| --- | --- | --- | --- | --- |
| as user 1000, so through `dnsmasq`, 40 rounds | 14 of 40 lost | 0 lost | 3 of 40 lost | 0 lost |
| as root, so straight to the engine's resolver, 300 rounds | 0 of 300 | 0 of 300 | 0 of 300 | 0 of 300 |
| as user 1000 again, 40 rounds | 14 of 40 lost | 3 of 40 lost | 0 lost | 0 lost |

Fourteen lost questions in a row, at 3 seconds each, is 42 seconds: one block.

**Who is not caught.** `getent`, which asks through the C library, answered 32 of 32 lookups in 1 to 2 ms in the
same minutes, as user 1000. The Go program, run 25 times in a row, waited 5 or 10 seconds in 5 of them.

**Where the question goes.** In the firewall container, `/proc/net/udp` lists the UDP sockets with their owners,
and `/proc/net/nf_conntrack` the tracked flows. One snapshot, with the addresses decoded:

```text
local=10.89.5.2:33111  remote=10.89.5.1:53  uid=1000    the program's question
local=127.0.0.1:5353                         uid=0       dnsmasq, listening
local=0.0.0.0:44585                          uid=65534   dnsmasq's socket for its question to the engine's resolver

udp 17 120 src=10.89.5.2 dst=10.89.5.1 sport=44585 dport=53 src=127.0.0.1 dst=10.89.5.2 sport=5353 dport=44585 [ASSURED]
```

The tracked flow says that what leaves port 44585 for the engine's resolver is answered by `127.0.0.1:5353`: it is
redirected to `dnsmasq`. Port 44585 is `dnsmasq`'s own socket. In 36 snapshots over six minutes, every socket
that `dnsmasq` kept open for more than a moment had such a flow (ports 44585, 33226, 48577, 49612, 47488, 45872,
48220, 60039). In a capture of 90 seconds with one round of questions a second, no question was lost while
`dnsmasq` held no such socket (17 seconds), the first was lost in the second before the first such socket was
seen, and 18 of 132 were lost from then on.

## The cause

1. A program in the work container asks from an ephemeral port P. The question is redirected to `dnsmasq`, and the
   kernel remembers the flow "from P to the resolver, port 53: redirected" for 30 seconds, or 120 seconds when
   more packets followed. The snapshots held 80 to 400 such flows.
2. `dnsmasq` forwards a question about a service from a socket of its own on a random port. Nothing keeps that port
   apart from the ports of step 1.
3. When the port is P, the packet matches the remembered flow. The rule that exempts `dnsmasq` (`--uid-owner
   65534 -j RETURN`) is not asked, because NAT rules are asked for a new flow only. The packet is redirected to
   `dnsmasq`'s port 5353.
4. The question never reaches the engine's resolver, so no answer comes. `dnsmasq` keeps the question as "asked,
   waiting". Each packet from that socket keeps the flow alive.
5. A question that is the same as one in flight is not forwarded again when it comes from a new address or port:
   `dnsmasq` adds the asker to the one in flight. So every new asker of that question waits for an answer that
   cannot come, until `dnsmasq` drops the stale one. The blocks of 40 seconds are that time.
6. Go's resolver opens a new socket for each try, and tries twice, 5 seconds each. Both tries are new askers. The
   C library asks again from the same socket, which `dnsmasq` treats as a retry and forwards again, from another
   port.

Steps 1 to 4 were seen (the sockets, their owners and the flows). Steps 5 and 6 explain the measurements (the
40-second blocks of one question, Go caught and `getent` not) with `dnsmasq`'s and Go's known behaviour;
`dnsmasq`'s log and source were not read.

The chance grows with the number of lookups, because each leaves a remembered flow. That fits the failed check: an
`integration` check runs many packages at once, each test connects to the database anew, `dnsmasq` caches nothing,
and five tests of three packages failed inside one minute.

## What was ruled out

- **The engine's resolver.** Asked directly from the same namespace, it answered 1,200 of 1,200 questions in at
  most 4 ms, while the same questions through `dnsmasq` were lost.
- **The firewall's refresh.** Lookups were lost 17 seconds after the loop began, four blocks before the first
  refresh. The failed check does not sit on a refresh either.
- **A service that was down.** In a block, the other name's lookups were answered and `getent` got the blocked
  name's address in 1 ms. The database and the store were up.
- **Load on the machine or another sandbox.** The probe's sandbox was alone on the engine, with one lookup of each
  name a second.
- **The search domain.** `dnsmasq` refuses `postgres.dns.podman` at once (REFUSED, 80 of 80), and Go goes on to
  `postgres`. No wait comes from it.
- **A start or stop of another sandbox** in the failed check's minute: the ledger has none.

## What was not done

- The failed check itself cannot be replayed. Its error text, its 10.01 seconds and its pattern (several tests,
  one minute, Go alone) are those of the probe.
- The engine's event log of that minute was not read: it holds other runs' containers.
- No fix was tried. Both fixes below change `egress.sh`, a guardrail.
- The same match the other way was not tried: a program's question from a port that `dnsmasq` used a moment before
  would match `dnsmasq`'s own flow, which is not redirected, and reach the engine's resolver directly. That would
  be a way past the list of names, of the kind of backlog B-216. The snapshots show the ingredients (42 to 105
  flows to the resolver that are not redirected); it was not seen to happen.

## The fix, for the backlog

In `gleipnir` `sandbox/assets/egress.sh`, with a test first:

1. **`dnsmasq` answers the services' names itself.** The script already resolves each service at the start and at
   every refresh, for the rules. It writes those addresses beside the allowed hosts' and drops the `server=`
   lines. `dnsmasq` then asks nobody, so no question of its own exists to be redirected, and a lookup of a service
   no longer needs the engine's resolver at each connection.
2. If forwarding must stay: give `dnsmasq` one fixed port for its questions (`query-port`), which it holds for its
   whole life. No program can then ask from that port, in either direction.

The test: gleipnir's integration test of the services looks a service's name up with Go's resolver once a second
for two minutes, and no lookup takes a second. In both loops of the probe the first lookup was lost in the first
20 seconds.

## What it means for this change

- **Step 5 stays.** A check that fails because a service did not answer is still the sandbox's failure, and the
  store's slow first answer ([probe-services.md](probe-services.md)) is another case. But the `lookup ...: i/o
  timeout` case can be removed at its source, which is cheaper than running the check again.
- **Step 9 (RL-T10).** An implementer that runs its data tests from its session meets the same lost lookups as a
  check. Until B-292 is fixed its prompt should say so.
- **How often.** One `integration` check in 65 failed this way in the build, and one lookup in eleven in the loop.
  The loop asks far more often than a check does, so the build's number is the one that says what a run meets
  today.
