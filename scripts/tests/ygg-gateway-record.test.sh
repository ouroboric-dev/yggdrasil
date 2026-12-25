#!/usr/bin/env bash
# Tests for ygg-gateway-record.sh (change credential-gateway-claude-code, T001).   scripts/tests/ygg-gateway-record.test.sh
# A fake engine (testdata/gateway/fake) runs the real recorder, stand-in, probes and crafted request as processes of the
# host that can reach 127.0.0.1 alone, and a made-up session in place of the program. No engine, no network, no model and
# no real credential. The sessions themselves are shown by `ygg-gateway-record.sh --stand-in` on a real engine.
# shellcheck disable=SC2329,SC2016 # check calls has and hasnt by name; the $ in the patterns is literal
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source-path=SCRIPTDIR source=hermetic.sh
. "$HERE/hermetic.sh"
HERMETIC_TOOLS="git node openssl python3 sha256sum timeout" hermetic_enter "$@"
S="$HERE/.."
DATA="$(cd "$S/testdata/gateway" && pwd)"
fail=0
check() {
  local d="$1"; shift
  if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fail=1; [ -z "${VERBOSE:-}" ] || sed 's/^/     | /' "$T/out"; fi
}
not() { ! "$@"; }
has() { grep -q -F -- "$1" "$T/out"; }
new_case() { # a work folder, an engine with no state, and TMPDIR, each its own
  C="$(mktemp -d "$T/case.XXXXXX")"; mkdir -p "$C/it" "$C/bin" "$C/tmp" "$C/state/containers" "$C/state/networks"
  printf 'sandbox:\n  engine: unix://%s/engine.sock\n' "$C" >"$C/it/factory.yaml"
  python3 -I -c 'import socket,sys; socket.socket(socket.AF_UNIX).bind(sys.argv[1])' "$C/engine.sock"
  printf '#!/bin/sh\nexec "%s" "$@"\n' "$DATA/fake/podman" >"$C/bin/podman"
  printf '#!/bin/sh\necho 0.89.0\n' >"$C/bin/devcontainer"
  printf '#!/bin/sh\necho "127.0.0.1 STREAM api.anthropic.com"\n' >"$C/bin/getent"
  chmod +x "$C/bin/"*
  export FAKE_STATE="$C/state" TMPDIR="$C/tmp" PATH="$C/bin:$BASEPATH"
  : >"$C/state/calls"; : >"$C/state/environment"
  hermetic_path_ok "$PATH" || { echo "FAIL the test's PATH leaves its folder: $PATH"; exit 3; }
}
record() { "$S/ygg-gateway-record.sh" "$@" >"$T/out" 2>&1; rc=$?; cp "$T/out" "$C/out.txt"; }
code() { [ "$rc" -eq "$1" ]; }
on_engine() { find "$C/state/containers" "$C/state/networks" -type f -printf '%f\n' | sort | tr '\n' ' '; }
none_left() { [ -z "$(on_engine)" ] && [ -z "$(find "$C/tmp" -name '*-work.*')" ]; }
leaks() { python3 -I "$DATA/report.py" leaks "$@"; }
random() { od -An -N"$1" -tx1 /dev/urandom | tr -d ' \n'; }

# --- the usage and the choice of a part ---
new_case; record
check "no part is refused with the usage: exit 2" code 2
check "the usage names the four parts" bash -c 'for p in --stand-in --provider "--lists FILE" --clean; do grep -q -F -- "$p" "$1" || exit 1; done' _ "$T/out"
record --stand-in --provider
check "two parts are refused: exit 2" code 2
record --provider --estimate
check "--estimate prints and stops: exit 0" code 0
check "and says what the most is" has "never more than 103 requests"
record --stand-in --folder "$C/it" --only nobody
check "a session that is not there is refused: exit 2" code 2
for n in two-s-names ends-in-s; do
  record --clean --folder "$C/it" --name "$n"
  check "--name $n, which could name a session of another recording, is refused: exit 2" code 2
done
record --provider --estimate --only long
check "a session that only the stand-in can answer is not there with the provider: exit 2" code 2
record --stand-in --folder "$C/it" --jobs 4
check "more than three sessions at once are refused: exit 2" code 2
check "none of these called the engine" not test -s "$C/state/calls"

# --- --provider refuses a credential before anything is sent ---
nothing_sent() { ! grep -q 'recorder.js\|session.js\|network create' "$C/state/calls" && [ -z "$(find "$C/tmp" -mindepth 1)" ]; }
refused() { # DESCRIPTION WORDS: after a record
  check "--provider, $1: exit 2" code 2
  check "--provider, $1: it says why" has "$2"
  check "--provider, $1: nothing was sent and nothing is left" nothing_sent
}
good="made-up-$(random 16)"
new_case; record --provider --folder "$C/it"; refused "no credential" "there is no credential"
new_case; CLAUDE_CODE_OAUTH_TOKEN='' record --provider --folder "$C/it"; refused "an empty one" "there is no credential"
i=0
while IFS='|' read -r what value words; do
  i=$((i + 1)); value="$(printf '%b' "$value")"
  new_case; CLAUDE_CODE_OAUTH_TOKEN="$value" record --provider --folder "$C/it"; refused "$what, from the shell" "$words"
  check "--provider, $what: the engine was not asked" not test -s "$C/state/calls"
  check "--provider, $what: the output does not hold it" not has "${value%%$'\n'*}"
  mkdir "$C/secret"; printf '%s' "$value" >"$C/secret/value"
  # The first line of the command's output is the credential, so a line break in it cannot be tried here.
  [ "$what" != "one with a line break" ] || continue
  record --provider --folder "$C/it" --token-command "cat $C/secret/value"; refused "$what, from a command" "$words"
  check "--provider, $what, from a command: the output does not hold it" not has "$value"
done <<EOT
a short one|made-up-short|is too short
one with a space|made-up-with a-space-inside|holds a space
one with a carriage return|made-up-made-up-made-up\\r|holds a space
one with a line break|made-up-made-up-made-up\\nmade-up|holds a space
one with a letter that is not ASCII|made-up-made-up-made-up-é|holds a space
an API key|sk-ant-api-made-up-made-up|is an API key
EOT
check "six kinds of bad credential were tried" [ "$i" -eq 6 ]
new_case; record --provider --folder "$C/it" --token-command true; refused "a command that prints nothing" "is empty"
new_case; record --provider --folder "$C/it" --token-command "echo $good; exit 3"; refused "a command that fails" "the token command failed"
new_case; record --provider --folder "$C/it" --image localhost/ygg-work:absent --token-command "touch $C/asked; echo $good"; refused "an image that is not there" "is not on the engine"
check "and the token command was not asked" not test -e "$C/asked"

# --- --stand-in: the eleven sessions of both parts, and those that only a stand-in can answer ---
FREE="full-claude-opus-5-5 full-claude-sonnet-5-5 thinking redacted two-tools empty-text read-pdf read-pdf-pages read-notebook tool-fails
  broken-stream refuse-400 refuse-408 refuse-413 refuse-413-picture refuse-503 long compact-twice tools-opus tools-claude-sonnet-5
  large-sonnet large-opus large-claude-sonnet-5"
new_case; CLAUDE_CODE_OAUTH_TOKEN="$good" record --stand-in --folder "$C/it" --out "$C/records"
R="$C/records"
check "--stand-in: exit 0" code 0
check "--stand-in ran the eleven sessions and the $(wc -w <<<"$FREE") that only it can answer" [ "$(find "$R" -name 'session-*.json' | wc -l)" -eq $((11 + $(wc -w <<<"$FREE"))) ]
for n in $FREE; do check "the session $n gave its result" grep -q "^ok   $n: " "$R/summary.txt"; done
check "each gave its result" [ "$(grep -c '^ok  ' "$R/summary.txt")" -eq $((11 + $(wc -w <<<"$FREE"))) ]
check "a broken stream reaches the session as broken" grep -q '"session":"broken-stream".*"cut":true' "$R/recording.jsonl"
check "and the request that is not streamed is recorded as such, and answered" bash -c 'grep "\"session\":\"broken-stream\"" "$1" | grep "\"stream\":\"false\"" | grep -q "\"status\":200"' _ "$R/recording.jsonl"
for n in 400 408 413 503; do check "the refusal $n reached its session once" [ "$(grep "\"session\":\"refuse-$n\"" "$R/recording.jsonl" | grep -c "\"status\":$n")" -eq 1 ]; done
check "the long session has at least 40 turns" [ "$(grep '"session":"long"' "$R/recording.jsonl" | grep -c '"status":200')" -ge 40 ]
for n in sonnet opus claude-sonnet-5; do check "large-$n asked to count tokens" grep -q "\"session\":\"large-$n\".*count_tokens" "$R/recording.jsonl"; done
check "no proof failed" not grep -q '^FAIL' "$T/out"
check "the refusals of the gateway itself were tried" has "each end the gateway: too short; too short; holds a space or a control character; an API key"
check "it took the newest image that runs the program" has "Claude Code 2.1.284 in localhost/ygg-work:good"
check "the records say which part they are" grep -q '"stand-in"' "$R/about.json"
check "the crafted request is marked, and it is the only request that is" [ "$(grep '"event":"request"' "$R/recording.jsonl" | grep -c '"crafted":true')" -eq 1 ]
check "the probes are marked" [ "$(grep '"event":"refused"' "$R/recording.jsonl" | grep -c '"crafted":true')" -eq 2 ]
check "nothing is left on the engine or in TMPDIR" none_left
check "each container has its limits, and no log on the engine" bash -c '! grep "^podman run" "$1" | grep -v -- "--log-driver none --cpus 1 --memory 1g --cap-drop all"' _ "$C/state/calls"
check "no container may write a core dump" bash -c 'grep -q "^podman run" "$1" && ! grep "^podman run" "$1" | grep -v -- " --ulimit core=0 "' _ "$C/state/calls"
check "nor may the script and what it starts" bash -c '[ "$(sort -u "$1")" = 0 ]' _ "$C/state/core"
check "the records hold no address and no names of an answer's headers" not grep -r -q -E 'answer_headers|"address"' "$R" "$DATA/records"
check "the value of beta is recorded" [ "$(grep '"event":"request"' "$R/recording.jsonl" | grep -v '"crafted":true' | grep -v -c '"query_values":{"beta":"true"}')" -eq 0 ]
check "the network of the sessions is internal" grep -q '^podman network create --internal ygg-gateway-record-net$' "$C/state/calls"
check "the credential of the shell is not used, and reaches no program" not grep -r -q -F -- "$good" "$C"
check "the made-up one is in no record, output, argument, environment or file" not grep -r -q -E 'made-up-[0-9a-f]{32}' "$C"
check "no placeholder is in a record or the output" not grep -r -q -E 'placeholder-[0-9a-f]{16}' "$R" "$C/out.txt"
check "the check of the leaks passes on the records and the output" bash -c 'python3 -I "$1" leaks "$2" "$3" </dev/null >/dev/null' _ "$DATA/report.py" "$R" "$C/out.txt"
new_case
record --stand-in --folder "$C/it" --out "$C/records" --only pair --only thinking --only redacted --only no-oauth --jobs 1
check "--jobs 1: exit 0" code 0
check "--jobs 1 runs one session after another, and the pair together" bash -c '[ "$(sed -n "s/^  ended: \(.*\)/\1/p" "$1" | tail -n 3 | tr "\n" " ")" = "thinking redacted no-oauth " ]' _ "$T/out"
"$S/ygg-gateway-record.sh" --lists "$C/lists.json" "$R" >"$T/out" 2>&1; rc=$?
check "--lists takes the new records: exit 0" code 0
check "and says that the other part is missing" has "NOTE the part with the provider was not made for 2.1.284"
check "and nothing of the crafted request is in it" not grep -q -E 'fallbacks|helper|container|mcp_servers|"url"|organizations' "$C/lists.json"

# --- the check of the leaks finds each thing that is planted ---
planted() { # DESCRIPTION KIND TEXT [VALUE ON STANDARD INPUT]
  local d="$T/planted"; rm -rf "$d"; cp -R "$R" "$d"; printf '%s\n' "$3" >>"$d/recording.jsonl"
  printf '%s\n' "${4:-}" | leaks "$d" >"$T/out"; rc=$?
  check "planted, $1: found" code 1
  check "planted, $1: the kind and the file are named" has "FAIL $2 is in $d/recording.jsonl"
  check "planted, $1: the value is not printed" not has "$3"
}
planted "the made-up credential" "the value given on standard input" "x${good}x" "$good"
planted "a credential of the provider's form" "a credential of the provider" "sk-ant-oat01-made-up-made-up"
planted "a placeholder" "a placeholder" "placeholder-$(random 12)"
planted "a planted text" "a planted text" "a planted-text-9c1e here"
planted "an identifier" "an identifier" "99999999-8888-4777-8666-555555555555"
planted "an identifier of a request" "an identifier" "req_0123456789abcdef0123"
planted "an address" "an address" '"address":"10.89.6.2"'
planted "a limit's value" "a limit's value" '"anthropic-ratelimit-unified-5h-utilization":"0.31"'
echo '127.0.0.1 and 2.1.284 and 127.0.0.1:8080' >"$T/fine"; leaks "$T/fine" </dev/null >"$T/out" 2>&1; rc=$?
check "127.0.0.1 and a version are no address of the machine" code 0
leaks "$T/not-there" </dev/null >"$T/out" 2>&1; rc=$?
check "a file that is not there does not pass" not code 0

# --- --provider with a credential that is taken, against a stand-in of the test on 127.0.0.1 ---
upstream() { # SHA-256: the provider of this case; its certificate is the test's
  openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=stand-in -addext subjectAltName=DNS:api.anthropic.com -keyout "$C/key.pem" -out "$C/state/ca.pem" >/dev/null 2>&1
  env -i PATH="$PATH" FAKE_STATE="$C/state" FAKE_MOUNTS="{\"/key.pem\":\"$C/key.pem\",\"/cert.pem\":\"$C/state/ca.pem\"}" MADE_UP_SHA256="$1" \
    node --require "$DATA/fake/preload.js" "$DATA/standin.js" >"$C/upstream.jsonl" 2>&1 &
  up=$!
  for _ in $(seq 1 100); do [ -s "$C/state/standin.port" ] && break; sleep 0.1; done
}
sha() { printf '%s' "$1" | sha256sum | cut -d' ' -f1; }
command_for() { mkdir "$C/secret"; printf '#!/bin/sh\necho %s\necho a second line\n' "$good" >"$C/secret/print"; chmod +x "$C/secret/print"; }
only_in_secret() { [ "$(grep -r -l -F -- "$good" "$C")" = "$C/secret/print" ]; }
new_case; upstream "$(sha "$good")"; command_for
record --provider --folder "$C/it" --out "$C/records" --only task --only alias-opus --token-command "$C/secret/print"
kill "$up"
check "--provider, a good credential: exit 0" code 0
check "the estimate comes before the credential is asked for" bash -c '[ "$(grep -n "in all: about" "$1" | cut -d: -f1)" -lt "$(grep -n "waiting for the token command" "$1" | cut -d: -f1)" ]' _ "$T/out"
check "the provider got the credential in both requests" [ "$(grep -c '"made_up_credential":true' "$C/upstream.jsonl")" -eq 2 ]
check "the provider never saw a placeholder" not grep -q '"placeholder_seen":true' "$C/upstream.jsonl"
check "the credential is in no record, output, argument, environment or file" only_in_secret
check "no crafted request went to the provider" not grep -q crafted.js "$C/state/calls"
check "the records say which part they are" grep -q '"provider"' "$C/records/about.json"
check "nothing is left on the engine or in TMPDIR" none_left
new_case; upstream "$(sha "$good")"
CLAUDE_CODE_OAUTH_TOKEN="$good" record --provider --folder "$C/it" --out "$C/records" --only task
kill "$up"
check "--provider, the credential of the shell: exit 0" code 0
check "and it is in no record, output, argument, environment or file" not grep -r -q -F -- "$good" "$C"
new_case; upstream "$(sha another)"; command_for
record --provider --folder "$C/it" --out "$C/records" --skip pair --skip picture --token-command "$C/secret/print"
kill "$up"
check "--provider, the provider refuses the credential: exit 1" code 1
check "and the recording ends there" has "the provider refused the credential (401). Nothing more was started."
check "and no session of a later group ran" not test -e "$C/records/session-no-oauth.json"
check "and the credential is nowhere" only_in_secret

# --- a second start with the same name, made while the first one waits for its credential ---
new_case
cat >"$C/first" <<SH
#!/bin/sh
touch "$C/state/networks/ygg-gateway-record-net"
echo 999999999 >"$C/state/containers/ygg-gateway-record-gateway"
echo $good
SH
chmod +x "$C/first"; record --provider --folder "$C/it" --token-command "$C/first"
check "a second start with the same name is refused" not code 0
check "and leaves the gateway and the network of the first" [ "$(on_engine)" = "ygg-gateway-record-gateway ygg-gateway-record-net " ]

# --- the gateway by itself ---
new_case; p="placeholder-$(random 12)"; echo '[]' >"$C/state/none"
run_gateway() { # MAX: a gateway for one session of that many requests, with nothing behind it
  mkfifo "$C/pipe"
  env -i PATH="$PATH" FAKE_STATE="$C/state" ${NODE_EXTRA_CA_CERTS:+NODE_EXTRA_CA_CERTS="$NODE_EXTRA_CA_CERTS"} SESSIONS="one:$p:$1:" BIND_SUBNET=127.0.0.0/8 node --require "$DATA/fake/preload.js" "$DATA/recorder.js" <"$C/pipe" >"$C/recording.jsonl" 2>"$C/err" &
  gw=$!; exec 7>"$C/pipe"; echo "$good" >&7
  for _ in $(seq 1 100); do [ -s "$C/state/gateway.port" ] && break; sleep 0.1; done
}
ask() { # PATH BODY PLACEHOLDER: prints the status. The path goes out as it is written.
  node -e 'const [port, path, body, p] = process.argv.slice(1);
    const r = require("http").request({ host: "127.0.0.1", port, path, method: body ? "POST" : "GET", headers: p ? { authorization: "Bearer " + p } : {} }, (a) => { a.resume(); a.on("end", () => console.log(a.statusCode)); a.on("error", () => console.log(a.statusCode + " cut")); });
    r.on("error", () => console.log("cut")); r.end(body);' "$(cat "$C/state/gateway.port")" "$1" "$2" "$3"
}
echo 1 >"$C/state/standin.port"; run_gateway 1
check "GET // is answered" [ "$(ask // '' '')" = 401 ]
check "and does not end the gateway" kill -0 "$gw"
check "a request goes on to the provider while the limit is not reached" [ "$(ask '/v1/messages?beta=true' '{"model":"x"}' "$p")" = 502 ]
check "a request over the limit is refused" [ "$(ask '/v1/messages?beta=false&other=secret' '{"model":"x"}' "$p")" = 403 ]
check "and its body is not read" bash -c 'grep "request limit" "$1" | grep -v -q "\"body\""' _ "$C/recording.jsonl"
check "a query value is recorded when it is true or false, and no other" bash -c 'grep "request limit" "$1" | grep -q "\"query_values\":{\"beta\":\"false\"}"' _ "$C/recording.jsonl"
check "a request that breaks the gateway's own work is an error of that request" [ "$(rm "$C/state/standin.port"; kill -9 "$gw"; wait "$gw" 2>/dev/null; exec 7>&-; rm "$C/pipe" "$C/state/gateway.port"; run_gateway 5; ask '/v1/messages?beta=true' '{}' "$p"; kill -0 "$gw" && echo alive)" = "500
alive" ]
exec 7>&-; kill "$gw"; wait "$gw" 2>/dev/null

# --- an upstream whose connection is reset after the first event of its answer ---
new_case; p="placeholder-$(random 12)"
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=stand-in -addext subjectAltName=DNS:api.anthropic.com -keyout "$C/key.pem" -out "$C/state/ca.pem" >/dev/null 2>&1
env -i PATH="$PATH" node -e 'const fs = require("fs"), [key, cert, port] = process.argv.slice(1);
  const raw = new Set(), s = require("https").createServer({ key: fs.readFileSync(key), cert: fs.readFileSync(cert) }, (q, r) => {
    q.resume(); q.on("end", () => { r.writeHead(200, { "content-type": "text/event-stream" }); r.write("event: message_start\ndata: {}\n\n"); setTimeout(() => raw.forEach((c) => c.resetAndDestroy()), 200); }); });
  s.on("connection", (c) => raw.add(c)); s.listen(0, "127.0.0.1", () => fs.writeFileSync(port, String(s.address().port)));' "$C/key.pem" "$C/state/ca.pem" "$C/state/standin.port" 2>"$C/upstream.err" &
up=$!
for _ in $(seq 1 100); do [ -s "$C/state/standin.port" ] && break; sleep 0.1; done
export NODE_EXTRA_CA_CERTS="$C/state/ca.pem"; run_gateway 1; unset NODE_EXTRA_CA_CERTS
check "an answer that the provider's connection breaks is broken for the session too" [ "$(ask '/v1/messages?beta=true' '{"model":"x"}' "$p")" = "200 cut" ]
check "its record has the status that the session got, and that it was cut" bash -c 'grep "\"event\":\"request\"" "$1" | grep "\"status\":200" | grep -q "\"cut\":true"' _ "$C/recording.jsonl"
check "and it was a reset" grep -q '"upstream_error":"ECONNRESET"' "$C/recording.jsonl"
exec 7>&-; kill "$gw" "$up"; wait "$gw" "$up" 2>/dev/null

# --- a killed recording ---
new_case; touch "$C/state/slow" "$C/state/containers/another" "$C/state/containers/ygg-gateway-recorder" "$C/state/networks/another-net"
echo 999999999 | tee "$C/state/containers/another" >"$C/state/containers/ygg-gateway-recorder"
"$S/ygg-gateway-record.sh" --stand-in --folder "$C/it" --out "$C/records" >"$T/out" 2>&1 &
pid=$!
for _ in $(seq 1 300); do [ -e "$C/state/containers/ygg-gateway-record-s-picture" ] && break; sleep 0.1; done
gw="$(cat "$C/state/containers/ygg-gateway-record-gateway")"
check "the gateway runs while the sessions do" kill -0 "$gw"
kill -9 "$pid"; wait "$pid" 2>/dev/null
t0=$SECONDS; while kill -0 "$gw" 2>/dev/null && [ $((SECONDS - t0)) -lt 25 ]; do sleep 0.2; done
check "after kill -9 the gateway is gone within 20 seconds ($((SECONDS - t0)) s)" bash -c '! kill -0 "$1" 2>/dev/null && [ "$2" -lt 20 ]' _ "$gw" "$((SECONDS - t0))"
check "and something else is left" test -e "$C/state/containers/ygg-gateway-record-standin"
record --stand-in --folder "$C/it"
check "another recording is refused, and names --clean: exit 2" code 2
check "and says so" has "--clean"
record --clean --folder "$C/it"
check "--clean: exit 0" code 0
check "--clean leaves what is not its own, and nothing else" [ "$(on_engine)" = "another another-net ygg-gateway-recorder " ]
check "--clean removes the work folder" [ -z "$(find "$C/tmp" -name '*-work.*')" ]

# --- --lists on the records of 2026-12-25 ---
lists() { "$S/ygg-gateway-record.sh" --lists "$@" >"$T/out" 2>&1; rc=$?; }
new_case
L="$C/lists.json"; lists "$L"
check "--lists: exit 0" code 0
cat >"$C/entries.py" <<'PY'
"""Every entry of the program's own sessions, read with no code of lists.py, is in the lists with its origin."""
import collections, glob, json, os, sys
data, lists = sys.argv[1], json.load(open(sys.argv[2]))
want = collections.defaultdict(set)
for folder in glob.glob(data + "/records/*"):
    part = json.load(open(folder + "/about.json"))["part"]
    names = {json.load(open(f))["session"] for f in glob.glob(folder + "/session-*.json")}
    assert len(names) >= 11, names
    for line in open(folder + "/recording.jsonl"):
        r = json.loads(line)
        if r["event"] != "request" or r["session"] not in names or r.get("crafted"):
            continue
        for kind, items in [(k, r[k]) for k in ("query", "headers", "beta")] + [(k, r["body"][k]) for k in ("fields", "free", "types")]:
            for i in items:
                want[(r["path"], kind, i)].add(part)
have = {}
for path, kinds in lists["paths"].items():
    for kind, items in kinds.items():
        for k, v in items.items():
            for name, origin in ([(k, v)] if kind != "types" else [(f"{k} = {t}", o) for t, o in v.items()]):
                have[(path, kind, name)] = {"provider", "stand-in"} if origin == "both" else {origin}
assert len(want) > 100
if sys.argv[3:]:
    print(len(have) + len(lists["aliases"]) + len(lists["models"]))
assert have == dict(want), sorted(set(have) ^ set(want))
assert lists["aliases"] == {a: {"model": f"claude-{a}-5-5", "origin": "both"} for a in ("opus", "sonnet")}
assert lists["models"] == {"claude-sonnet-5": "both", "claude-opus-5-5": "stand-in", "claude-sonnet-5-5": "stand-in"} and lists["version"] == "2.1.284"
PY
check "the file holds every entry of the program's own sessions, by path, with its origin, and no other" python3 -I "$C/entries.py" "$DATA" "$L"
check "thinking contents are in it, and only the stand-in showed them" grep -q '"messages\[\].content\[\]<thinking>.signature": "stand-in"' "$L"
check "the crafted request and the probes gave no entry, and no path" not grep -q -E 'fallbacks|helper|container|mcp_servers|"url"|organizations|advisor|web_search|sec-fetch-mode' "$L"
check "each entry is printed with the sessions that showed it" grep -q -E '^new +both +/v1/messages fields messages\[\]\.content\[\]<image>\.source +\[provider: picture; stand-in: [a-z0-9, -]*picture' "$T/out"
cp "$L" "$C/first.json"; lists "$L"
check "run twice, it writes the same bytes" cmp -s "$L" "$C/first.json"
check "and prints that nothing is new and nothing is gone" has "new 0, same $(python3 -I "$C/entries.py" "$DATA" "$L" count), changed 0, kept 0, gone 0"
lists "$C/other.json" "$DATA/records/2026-12-25-stand-in-free" "$DATA/records/2026-12-25-stand-in" "$DATA/records/2026-12-25-provider"
check "the order of the records does not matter" cmp -s "$C/other.json" "$C/first.json"
two="$C/two.json"; "$S/ygg-gateway-record.sh" --lists "$two" "$DATA/records/2026-12-25-stand-in" "$DATA/records/2026-12-25-provider" >/dev/null
check "the lists of the first two recordings are a part of these" python3 -I -c 'import json,sys
def flat(v, k=()): return {x for a, b in v.items() for x in flat(b, k + (a,))} if isinstance(v, dict) else {k}
a, b = (flat(json.load(open(f))["paths"]) for f in sys.argv[1:]); assert a < b' "$two" "$L"
check "the records of 2026-12-25 hold no leak" bash -c 'python3 -I "$1/report.py" leaks "$1/records" </dev/null' _ "$DATA"

# change FOLDER CODE: a copy of the provider's records, where CODE changes r, each record of the session `task`.
change() {
  cp -R "$DATA/records/2026-12-25-${3:-provider}" "$C/$1"
  python3 -I - "$C/$1" "$2" <<'PY'
import json, sys
f = sys.argv[1] + "/recording.jsonl"
rs = [json.loads(l) for l in open(f)]
for r in rs:
    if r.get("session") == "task":
        exec(sys.argv[2])
open(f, "w").write("".join(json.dumps(r) + "\n" for r in rs))
PY
}
n=0
while IFS='|' read -r what code words; do
  n=$((n + 1)); change "stop$n" "$code"; cp "$C/first.json" "$L"
  lists "$L" "$C/stop$n"
  check "$what: exit 1" code 1
  check "$what: it is printed, with the session" grep -q -F -- "STOP $words" "$T/out"
  check "$what: the session is named" has "[provider: task]"
  check "$what: the file is as it was" cmp -s "$L" "$C/first.json"
  lists "$C/new$n.json" "$C/stop$n"
  check "$what: no file is made" not test -e "$C/new$n.json"
  change "crafted$n" "$code; r['crafted'] = True"
  lists "$C/crafted$n.json" "$C/crafted$n"
  check "$what, in a crafted request: exit 0" code 0
done <<'EOT'
a source by url|r["body"]["types"].append("messages[].content[]<image>.source = url")|a way out, a source of type url
a source by url in a tool's result|r["body"]["types"].append("messages[].content[]<tool_result>.content[]<document>.source = url")|a way out, a source of type url
a stored file|r["body"]["types"].append("messages[].content[]<document>.source = file")|a way out, a source of type file
a tool of the provider|r["body"]["types"].append("tools[] = web_search_20250305")|a way out, a tool that the provider runs
a container|r["body"]["fields"].append("container")|a way out, the field container
a remote MCP server|r["body"]["fields"].append("mcp_servers")|a way out, the field mcp_servers
a model in another place|r["body"]["models"].append("fallbacks[].model = claude-opus-5-5")|a model that is named in another place
a second model|r["body"]["models"].append("model = claude-haiku-4-5")|another model
another value of beta|r["query_values"] = {"beta": "false"}|a value of the query that is not beta=true
another path|r["path"] = "/v1/files"|another path: POST /v1/files
a name that was not written out|r["body"]["fields"].append("{id}")|a name that was not written out
EOT
check "eleven things that stop the lists were tried" [ "$n" -eq 11 ]

change over 'r.update(event="refused", status=403, why="request limit of this session"); r.pop("body")'
lists "$C/over.json" "$C/over" "$DATA/records/2026-12-25-stand-in" "$DATA/records/2026-12-25-stand-in-free"
check "requests over a session's limit, which nobody read, do not stop the lists: exit 0" code 0
check "and are named" has "NOTE provider: 9 requests of task were over its limit and were not read"

# What is new, what is gone, and what stays until a person takes it out.
change plus 'r["body"]["fields"].append("speed")'
lists "$L" "$C/plus" "$DATA/records/2026-12-25-stand-in" "$DATA/records/2026-12-25-stand-in-free"
check "a new entry is printed with its session" grep -q -E '^new +provider +/v1/messages fields speed +\[provider: task\]' "$T/out"
lists "$L"
check "an entry of the provider alone that it did not show again is printed" grep -q -E '^kept +provider +/v1/messages fields speed +\[no session\]' "$T/out"
check "and it stays" grep -q '"speed": "provider"' "$L"
change minus 'r["body"]["fields"].append("tier")' stand-in
cp "$C/first.json" "$L"; lists "$L" "$C/minus" "$DATA/records/2026-12-25-provider" "$DATA/records/2026-12-25-stand-in-free"
check "an entry of the stand-in alone is in the lists" grep -q '"tier": "stand-in"' "$L"
lists "$L"
check "and is printed as gone when it is not shown again" grep -q -E '^gone +- +/v1/messages fields tier ' "$T/out"
check "and is out of the file" cmp -s "$L" "$C/first.json"
newer() { cp -R "$DATA/records/2026-12-25-$1" "$C/newer-$1"; sed -i 's/2\.1\.284/2.1.999/' "$C/newer-$1/"session-*.json; }
newer stand-in; lists "$L" "$C/newer-stand-in"
check "a new version with the stand-in alone: the lists say that they do not load yet" has "NOTE the part with the provider was not made for 2.1.999: the lists do not load until it is"
check "and the file has the version of each part" python3 -I -c 'import json,sys; l=json.load(open(sys.argv[1])); assert l["version"]=="2.1.999" and l["parts"]=={"provider":"2.1.284","stand-in":"2.1.999"}' "$L"
rm "$L"; lists "$L" "$C/newer-stand-in" "$DATA/records/2026-12-25-provider"
check "records of two versions are refused: exit 2" code 2
check "and nothing is written" not test -e "$L"
cp -R "$DATA/records/2026-12-25-provider" "$C/unknown"; rm "$C/unknown/session-task.json"; lists "$L" "$C/unknown"
check "a request of a session that nobody knows is refused: exit 2" code 2
echo '{"version": "2.1.284", "version": "2.1.284"}' >"$L"; lists "$L"
check "a file with a key twice is refused: exit 2" code 2
sed 's/"stream": "both"/"stream": "someone"/' "$C/first.json" >"$L"; lists "$L"
check "a file with an entry of no origin is refused: exit 2" code 2
sed 's/"stream": "both"/"stream": "both", "container": "provider"/' "$C/first.json" >"$L"; lists "$L"
check "a file that holds a way out already is stopped: exit 1" code 1

export PATH="$BASEPATH"
hermetic_done
if [ "$fail" -ne 0 ]; then echo "ygg-gateway-record.test: FAILED (the folder $T is left)"; exit 1; fi
rm -rf -- "$T"
echo "ygg-gateway-record.test: ok"
