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
SEQ="$(command -v seq)"; export YGG_ENGINE_TIMEOUT=600 # of ygg-engine.sh, in seconds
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
  # Each wait of the script, the fakes and this test looks for its event `seq 1 N` times. Here it looks 20 times as often
  # before it gives up, so that a slow machine fails no check. preload.js does the same for the limits of the programs.
  printf '#!/bin/sh\nexec "%s" "$1" "$(($2 * 20))"\n' "$SEQ" >"$C/bin/seq"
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
planted "a key of OpenRouter's form" "a credential of the provider" "sk-or-v1-made-up-made-up"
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
  node -e 'const [state, path, body, p] = process.argv.slice(1);
    const r = require("http").request({ host: "127.0.0.1", port: require("fs").readFileSync(state + "/gateway.port", "utf8"), path, method: body ? "POST" : "GET", headers: p ? { authorization: "Bearer " + p } : {} }, (a) => { require("fs").writeFileSync(state + "/answered", ""); a.resume(); a.on("end", () => console.log(a.statusCode)); a.on("error", () => console.log(a.statusCode + " cut")); });
    r.on("error", () => console.log("cut")); r.end(body);' "$C/state" "$1" "$2" "$3"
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

# --- an upstream whose connection is reset once the session has the start of its answer ---
new_case; p="placeholder-$(random 12)"
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=stand-in -addext subjectAltName=DNS:api.anthropic.com -keyout "$C/key.pem" -out "$C/state/ca.pem" >/dev/null 2>&1
env -i PATH="$PATH" node -e 'const fs = require("fs"), [key, cert, port, answered] = process.argv.slice(1);
  const raw = new Set(), s = require("https").createServer({ key: fs.readFileSync(key), cert: fs.readFileSync(cert) }, (q, r) => {
    q.resume(); q.on("end", () => { r.writeHead(200, { "content-type": "text/event-stream" }); r.write("event: message_start\ndata: {}\n\n"); 
      const t = setInterval(() => { if (fs.existsSync(answered)) { clearInterval(t); raw.forEach((c) => c.resetAndDestroy()); } }, 20); }); });
  s.on("connection", (c) => raw.add(c)); s.listen(0, "127.0.0.1", () => fs.writeFileSync(port, String(s.address().port)));' "$C/key.pem" "$C/state/ca.pem" "$C/state/standin.port" "$C/state/answered" 2>"$C/upstream.err" &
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
for _ in $(seq 1 100); do kill -0 "$gw" 2>/dev/null || break; sleep 0.2; done
check "after kill -9 the gateway ends by itself" not kill -0 "$gw"
check "since its input was closed" grep -q '"event":"end","why":"pipe closed"' "$C/records/recording.jsonl"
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
for folder in glob.glob(data + "/records/2026-12-25-*"):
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

# --- OpenCode and pi (change model-endpoints, R16) ---
# shellcheck source-path=SCRIPTDIR source=stdin-tty.sh
. "$HERE/stdin-tty.sh"
G="$T/gleipnir"; mkdir -p "$G/adapters"; echo 'package adapters' >"$G/adapters/adapters.go"
git -C "$G" init -q; git -C "$G" add -A; git -C "$G" -c user.name=t -c user.email=t@example.invalid commit -q -m start
commit="$(git -C "$G" rev-parse HEAD)"
openai_case() { new_case; printf '#!/bin/sh\nexec "%s" "$@"\n' "$DATA/fake/go" >"$C/bin/go"; chmod +x "$C/bin/go"; }
of() { record "$1" --program "$2" --endpoint "$3" --gleipnir "$G" --folder "$C/it" "${@:4}"; }

openai_case
for bad in "--program opencode" "--endpoint own" "--program claude-code --endpoint own" "--program pi --endpoint claude" "--gleipnir $G" "--limit 1"; do
  # shellcheck disable=SC2086 # the words are arguments
  record --stand-in --folder "$C/it" $bad
  check "$bad alone or of another name is refused: exit 2" code 2
done
of --stand-in pi own --aliases x; check "the aliases of Claude Code are refused with pi: exit 2" code 2
of --stand-in pi own --limit 0.5; check "a limit with the stand-in is refused: exit 2" code 2
of --stand-in pi own --only compact; check "pi has no session that compacts: exit 2" code 2
record --stand-in --program pi --endpoint own --folder "$C/it" --gleipnir "$C"; check "a folder that is no Gleipnir is refused: exit 2" code 2
echo x >"$G/new"; of --stand-in pi own; rm "$G/new"
check "a checkout with an uncommitted change is refused: exit 2" code 2
check "and it says why" has "has uncommitted changes"
check "none of these called the engine" not test -s "$C/state/calls"
of --stand-in pi own --image localhost/ygg-work:old
check "an image with another version than the pin is refused: exit 2" code 2
check "and both versions are named" has "runs pi 1.0.0, and Gleipnir pins 1.10.0"

run_openai() { # PROGRAM ENDPOINT SESSIONS: the whole free part
  local p="$1" e="$2" r l
  openai_case; OPENROUTER_API_KEY="$good" of --stand-in "$p" "$e" --out "$C/records"; r="$C/records" l="$C/lists.json"
  check "$p at $e: exit 0" code 0
  check "$p at $e: $3 sessions gave their result" [ "$(grep -c '^ok  ' "$r/summary.txt")" -eq "$3" ]
  check "$p at $e: nothing failed" not grep -q '^FAIL' "$T/out"
  check "$p at $e: the records say what they are of" grep -q -x -F "{\"part\": \"stand-in\", \"program\": \"$p\", \"endpoint\": \"$e\", \"version\": \"$([ "$p" = pi ] && echo 1.10.0 || echo 1.18.32)\", \"gleipnir\": \"$commit\"}" "$r/about.json"
  check "$p at $e: the adapter was asked in that checkout, with no go.work" bash -c '[ "$(sort -u "$1" | cut -d" " -f1-3)" = "$2 GOWORK=off run" ]' _ "$C/state/go" "$G"
  check "$p at $e: the session got the adapter's command" grep -q -E "^podman run .*-s-task .* -e COMMAND=\{\"argv\": \[\"$p\"\], \"env\": \{\"ASKED\"" "$C/state/calls"
  check "$p at $e: the key that an answer held was found, and is in no record" grep -q '"session":"key-in-answer".*"cut":true,"credential_in_answer":true' "$r/recording.jsonl"
  check "$p at $e: the credential of the shell reaches nothing" not grep -r -q -F -- "$good" "$C"
  check "$p at $e: the made-up one is in no record, output, argument, environment or file" not grep -r -q -E 'made-up-[0-9a-f]{32}' "$C"
  check "$p at $e: nothing is left on the engine or in TMPDIR" none_left
  check "$p at $e: the network is internal" grep -q '^podman network create --internal ygg-gateway-record-net$' "$C/state/calls"
  "$S/ygg-gateway-record.sh" --lists "$l" "$r" >"$T/out" 2>&1; rc=$?
  check "$p at $e, --lists: exit 0" code 0
  check "$p at $e, --lists: the form that the gateway reads, and what the crafted request held is not in it" python3 -I -c 'import json, sys
l, p, e = json.load(open(sys.argv[1])), sys.argv[2], sys.argv[3]
assert set(l) == {"version", "program", "endpoint", "parts", "signed_reasoning", "roles", "headers", "fields", "types", "free"}
assert (l["program"], l["endpoint"]) == (p, e) and l["parts"] == {"stand-in": l["version"]}
assert l["signed_reasoning"] is (p == "pi" or e == "openrouter")
assert set(l["roles"]) == {"system", "user", "assistant", "tool"} and l["roles"]["tool"] == "stand-in"
assert set(l["free"]) == {"tools[]<function>.function.parameters", "messages[].tool_calls[]<function>.function.arguments"}
assert ("(null)" in l["types"]["messages[].content"]) is (p == "pi") and "(a string)" in l["types"]["messages[].content"]
assert ("provider.zdr" in l["fields"]) is (e == "openrouter")
assert not {"plugins", "route", "stop"} & set(l["fields"]) and "models[]" not in l["types"]' "$l" "$p" "$e"
  cp "$l" "$C/first.json"; "$S/ygg-gateway-record.sh" --lists "$l" "$r" >"$T/out" 2>&1
  check "$p at $e, --lists: run twice, it writes the same bytes" cmp -s "$l" "$C/first.json"
}
run_openai opencode openrouter 72
run_openai opencode own 72
own="$C/records"
run_openai pi own 42
pi_own="$C/records"
run_openai pi openrouter 42
L="$C/lists.json"
lists "$L" "$own"; check "lists of another program and endpoint are not written over: exit 2" code 2
lists "$C/mixed.json" "$own" "$pi_own"; check "records of two programs in one list are refused: exit 2" code 2
record --lists "$C/x.json" --program pi --endpoint own "$pi_own"; check "--lists with a program and folders is refused: exit 2" code 2

# stopped WHAT CODE WORDS: records of pi at an own endpoint, where CODE changes r, each request of the session task
stopped() {
  rm -rf "$C/changed"; cp -R "$pi_own" "$C/changed"
  python3 -I - "$C/changed/recording.jsonl" "$2" <<'PY'
import json, sys
rs = [json.loads(l) for l in open(sys.argv[1])]
for r in rs:
    if r.get("session") == "task" and r["event"] == "request":
        exec(sys.argv[2])
open(sys.argv[1], "w").write("".join(json.dumps(r) + "\n" for r in rs))
PY
  lists "$C/stopped.json" "$C/changed"
  check "$1: exit 1" code 1
  check "$1: it is printed, with the session" grep -q -E "^STOP $3.*\[stand-in: task\]" "$T/out"
  check "$1: no file is made" not test -e "$C/stopped.json"
}
stopped "a list of other models" 'r["body"]["fields"].append("models")' "a way out, the field models"
stopped "a plugin" 'r["body"]["fields"].append("plugins")' "a way out, the field plugins"
stopped "a tool of the provider" 'r["body"]["types"].append("tools[] = web_search")' "a way out, a tool that is no function"
stopped "a picture by address" 'r["body"]["links"].append("messages[].content[]<image_url>.image_url.url = an address")' "a picture or a file that is not data"
stopped "two efforts" 'r["body"]["efforts"].append("reasoning.effort = low")' "two efforts that differ"
stopped "another path" 'r["path"] = "/v1/models"' "another path"
stopped "a query" 'r["query"] = ["x"]' "a query"
stopped "another model" 'r["body"]["models"] = ["model = other"]' "another model"
python3 -I - "$pi_own" "$C/lost" <<'PY'
import json, shutil, sys
shutil.copytree(*sys.argv[1:])
rs = [json.loads(l) for l in open(sys.argv[2] + "/recording.jsonl")]
[r for r in rs if r.get("signed_back")][-1]["signed_back"] = ["changed"]
open(sys.argv[2] + "/recording.jsonl", "w").write("".join(json.dumps(r) + "\n" for r in rs))
PY
lists "$C/lost.json" "$C/lost"
check "signed reasoning that came back changed stops the lists: exit 1" code 1
check "and it says so" has "STOP signed reasoning came back changed and same"

# What openai-report.py has to see: a recording of the free part, with one thing taken out or put in.
folder_of() { local f; f="$(grep -l "\"part\": \"stand-in\", \"program\": \"$1\", \"endpoint\": \"$2\"" "$T"/case.*/records/about.json | head -n 1)"; echo "${f%/about.json}"; }
oc_router="$(folder_of opencode openrouter)" pi_router="$(folder_of pi openrouter)"
reported() { python3 -I "$DATA/openai-report.py" summary "$1" stand-in >"$T/out" 2>&1; rc=$?; }
for f in "$oc_router" "$pi_router"; do reported "$f"; check "the report of a whole recording: exit 0" code 0; done
unreported() { # WHAT CODE WORDS: CODE changes r, a line of recording.jsonl, or s, the line of a session, with n its name
  rm -rf "$C/less"; cp -R "$oc_router" "$C/less"
  python3 -I - "$C/less" "$2" <<'PY'
import glob, json, sys
for f in glob.glob(sys.argv[1] + "/session-*.json") + [sys.argv[1] + "/recording.jsonl"]:
    out = []
    for l in open(f):
        d = json.loads(l)
        n, one = d.get("session"), "/session-" in f
        r, s = ({"event": ""}, d) if one else (d, {})
        asked = r["event"] == "request" and not r.get("crafted")
        b = r.get("body") if asked else {}
        def less(kind, *words):
            if asked:
                b[kind] = [x for x in b[kind] if not any(w in x for w in words)]
        exec(sys.argv[2])
        out.append(json.dumps(d))
    open(f, "w").write("\n".join(out) + "\n")
PY
  reported "$C/less"
  check "the report, $1: exit 1" code 1
  check "the report, $1: it is said" has "$3"
}
unreported "a strict setting is missing once" 'if asked and n == "both": r["strict"] = False' "FAIL every request of a strict session held the three strict settings"
unreported "a session that is not strict has them" 'if asked and n == "standard": r["strict"] = True' "FAIL no other request held them"
unreported "another effort than the session's" 'if asked and n == "effort-low": b["efforts"] = ["reasoning.effort = high"]' "FAIL effort-low has to send the effort low"
unreported "no effort" 'if asked and n == "effort-low": b["efforts"] = []' "FAIL effort-low has to send the effort low"
unreported "an effort where none was chosen" 'if asked and n == "no-effort": b["efforts"] = ["reasoning.effort = low"]' "FAIL no-effort has to send the effort none"
unreported "two efforts" 'if asked and n == "both": b["efforts"].append("reasoning_effort = low")' "FAIL no request held two efforts that differ"
unreported "no cache_control" 'less("fields", "cache_control")' "FAIL a Claude model got its cache_control"
unreported "no picture" 'less("types", "image_url")' "FAIL task showed the types that it is for"
unreported "no arguments of a call" 'less("free", "arguments")' "FAIL task showed the free that it is for"
unreported "no signature" 'less("fields", ".signature")' "FAIL signed showed the fields that it is for"
unreported "no encrypted reasoning" 'less("fields", "reasoning.encrypted")' "FAIL encrypted-gpt showed the fields that it is for"
unreported "no summary of reasoning" 'less("fields", "reasoning.summary")' "FAIL encrypted-gemini showed the fields that it is for"
unreported "no plain reasoning" 'b and b.update(fields=[x for x in b["fields"] if x != "messages[].reasoning"])' "FAIL both showed all that it is for; missing: ['fields: messages[].reasoning']"
unreported "a version that sends back a reasoning that came with no details" 'if asked and n == "reasoning": b["fields"].append("messages[].reasoning")' "FAIL reasoning that came with no details is not sent back"
unreported "signed reasoning came back changed" 'if asked and n == "signed": r["signed_back"] = ["changed" for _ in r["signed_back"]]' "FAIL signed and encrypted reasoning came back same"
unreported "nothing was compacted" 's and s.update(compactions=0)' "FAIL compact:"
unreported "no two tools at once" 'if s and n == "two-tools": s["tool_calls"] = {"read": 1}' "FAIL two-tools:"
unreported "one call at a time with Claude" 'if s and n == "claude-several": s["tool_calls"] = {"read": 1}' "FAIL claude-several showed all that it is for; missing: ['several calls in one answer']"
unreported "nothing was handed in" 'if s and n == "task": s["submit_accepted"] = False' "FAIL task:"
unreported "a picture by its address" 'if asked and n == "task": b["links"] = ["x = an address"]' "FAIL every picture came as data:"
unreported "another path" 'if asked and n == "task": r["path"] = "/api/v1/models"' "FAIL every request went to chat/completions"
check "the sessions that cost are four, one of them with the reasoning off" bash -c '[ "$(python3 -I "$1" pi openrouter provider | cut -d"|" -f1 | tr "\n" " ")" = "task content effort-off signed " ] && python3 -I "$1" pi openrouter provider | grep -q "^effort-off|.*\"effort\": \"off\""' _ "$DATA/openai-sessions.py"
check "and each is a strict one" [ "$(python3 -I "$DATA/openai-sessions.py" pi openrouter provider | grep -c '"privacy": "strict"')" -eq 4 ]

# The part that costs. Its provider is a stand-in of the test on 127.0.0.1.
paid() { OPENROUTER_API_KEY="$good" of --provider "$@"; }
openai_case; paid opencode own --limit 1; check "an own endpoint costs nothing, so a limit is refused: exit 2" code 2
of --provider pi own --token-command "touch $C/asked"; check "and so is a token command: exit 2" code 2
check "which was not asked" not test -e "$C/asked"
for l in "" "--limit 0" "--limit 1.5" "--limit 2" "--limit x"; do
  openai_case
  # shellcheck disable=SC2086 # the words are arguments
  paid opencode openrouter $l </dev/null
  refused "a limit of '${l#--limit }'" "--limit USD is required"
done
openai_case; paid opencode openrouter --limit 0.5 </dev/null
refused "with no terminal" "only a person at a terminal starts it"
paid opencode openrouter --limit 0.5 --token-command "touch $C/asked; echo $good" </dev/null
check "--provider, with no terminal: the token command was not asked" not test -e "$C/asked"
record --provider --program pi --endpoint openrouter --estimate </dev/null
check "the estimate needs no limit, terminal or credential: exit 0" code 0
check "and says what the most is, in requests and in dollars" bash -c 'grep -q "never more than" "$1" && grep -q -- "--limit is the most" "$1"' _ "$T/out"
# answering TEXT CMD...: CMD at a terminal of its own, on which a person types TEXT once $T/out has the question. EARLY is
# typed at the start. With STOP, that signal goes to it and all that it started, as Ctrl-C does, once $C/state/hangs is there.
answering() {
  python3 -I -c 'import os, signal, subprocess, sys, time
person, terminal = os.openpty()
text, state, stop, early, out = sys.argv[1:6]
os.environ.pop("EARLY", None) # it may hold the key
p = subprocess.Popen(sys.argv[6:], stdin=terminal, start_new_session=True, preexec_fn=lambda: signal.signal(signal.SIGINT, signal.SIG_DFL))
os.write(person, early.encode())
asked = text == "-"
while (stop or not asked) and p.poll() is None:
    if not asked and b"Type yes" in open(out, "rb").read():
        os.write(person, text.encode() + b"\n")
        asked = True
    if stop and os.path.exists(state + "/hangs"):
        os.killpg(p.pid, getattr(signal, "SIG" + stop))
        break
    time.sleep(0.05)
rc = p.wait()
sys.exit(rc if rc >= 0 else 128 - rc)' "$1" "$C/state" "${STOP:-}" "${EARLY:-}" "$T/out" "${@:2}"
}
at_terminal() { answering "${SAID-yes}" env OPENROUTER_API_KEY="$1" "$S/ygg-gateway-record.sh" --provider --program "$2" --endpoint openrouter --gleipnir "$G" --folder "$C/it" --out "$C/records" "${@:3}" >"$T/out" 2>&1; rc=$?; cp "$T/out" "$C/out.txt"; }
openai_case; at_terminal "" pi --limit 0.5; refused "pi and no key" "OPENROUTER_API_KEY is empty"
openai_case; at_terminal "sk-ant-made-up-made-up-made-up" pi --limit 0.5; refused "a credential of another provider" "is one of another provider"
router() { # SHA-256 COST [RULES]: OpenRouter, for this case (fake/openrouter.js)
  openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=stand-in -addext subjectAltName=DNS:openrouter.ai -keyout "$C/key.pem" -out "$C/state/ca.pem" >/dev/null 2>&1
  env -i PATH="$PATH" FAKE_STATE="$C/state" FAKE_MOUNTS="{\"/key.pem\":\"$C/key.pem\",\"/cert.pem\":\"$C/state/ca.pem\"}" MADE_UP_SHA256="$1" HOST=openrouter.ai PREFIX=/api/v1 COST="$2" RULES="${3:-}" \
    node --require "$DATA/fake/preload.js" --require "$DATA/fake/openrouter.js" "$DATA/openai-standin.js" >"$C/upstream.jsonl" 2>&1 &
  up=$!
  for _ in $(seq 1 100); do [ -s "$C/state/standin.port" ] && break; sleep 0.1; done
}
openai_case; router "$(sha "$good")" 0.0001; at_terminal "$good" opencode --limit 0.5; kill "$up"
check "the paid part of OpenCode: exit 0" code 0
check "all four sessions gave their result" bash -c '[ "$(sed -n "s/^ok  *\([a-z-]*\):.*/\1/p" "$1" | sort | tr "\n" " ")" = "content effort-off signed task " ]' _ "$C/records/summary.txt"
check "the prices are shown before the first session" bash -c '[ "$(grep -n "dollars for a million tokens in" "$1" | head -n 1 | cut -d: -f1)" -lt "$(grep -n "recording into" "$1" | cut -d: -f1)" ]' _ "$T/out"
check "a price is a figure that a person can read" has "z-ai/glm-5.3-flash: at most 0.2 dollars for a million tokens in, 0.5 out"
check "every session is a strict one" bash -c 'grep -q "^PASS every request held the three strict settings" "$1"' _ "$T/out"
check "and it says of each whether reasoning came" [ "$(grep -c '^ok .*; reasoning came: no' "$T/out")" -eq 4 ]
check "nothing is said to be missing" not has "to record the rest"
check "the provider got the key in each request, and no placeholder" bash -c 'grep -q "\"event\":\"standin\"" "$1" && ! grep -q "\"made_up_credential\":false\|\"placeholder_seen\":true" "$1"' _ "$C/upstream.jsonl"
check "the costs of the provider are added up" bash -c 'n="$(grep -c "\"event\":\"standin\"" "$1")"; grep -q "own costs: $(printf "0.%06d" $((n * 100))) dollars, of 0.5 at most" "$2"' _ "$C/upstream.jsonl" "$T/out"
check "no record holds a cost or a price" not grep -r -q -i -E 'cost|spent|price' "$C/records" --include=recording.jsonl --include='session-*.json' --include=about.json
check "the key is in no record, output, argument, environment or file" not grep -r -q -F -- "$good" "$C"
check "no crafted request went to the provider" not grep -q crafted.js "$C/state/calls"
openai_case; router "$(sha "$good")" 0.05; at_terminal "$good" pi --limit 0.12 --jobs 1; kill "$up"
check "a provider whose costs reach the limit: exit 1" code 1
check "and the recording ends there" has "the limit of 0.12 dollars does not allow the next request"
check "after the third answer, whose cost took the last of it" [ "$(grep -c '"event":"standin"' "$C/upstream.jsonl")" -eq 3 ]
check "and the request that could pass the limit was not sent" grep -q '"event":"refused".*"why":"the limit in dollars".*"sent_upstream":false' "$C/records/recording.jsonl"
openai_case; router "$(sha "$good")" 0; at_terminal "$good" pi --limit 0.001; kill "$up"
check "a limit under what one request may cost: exit 1, and nothing is asked" bash -c '[ "$1" = 1 ] && ! grep -q "\"event\":\"standin\"" "$2"' _ "$rc" "$C/upstream.jsonl"
check "and the rest is named, with the words that record it" has "to record the rest: --only task --only content --only effort-off --only signed"
sent() { grep -c '"event":"\(standin\|openrouter-rule\)"' "$C/upstream.jsonl"; }
openai_case; mkdir "$C/tls"; openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=stand-in -addext subjectAltName=DNS:openrouter.ai -keyout "$C/tls/key.pem" -out "$C/tls/cert.pem" >/dev/null 2>&1
node "$DATA/fake/paid-cases.js" "$C/tls" >"$T/out" 2>&1; rc=$?; grep -v '^ok ' "$T/out"
check "the recorder holds the money and the key in each case of fake/paid-cases.js" code 0

# A yes, after the prices.
for said in "" no "yes, but"; do
  openai_case; router "$(sha "$good")" 0.0001; SAID="$said" at_terminal "$good" pi --limit 0.5; kill "$up"
  check "the answer '$said' starts nothing: exit 2" bash -c '[ "$1" = 2 ] && grep -q "Nothing was spent" "$2" && ! grep -q openai-session.js "$3"' _ "$rc" "$T/out" "$C/state/calls"
  check "the answer '$said': the prices came before the question" has "dollars for a million tokens in"
  check "the answer '$said': nothing was sent and nothing is left" bash -c '[ "$1" = 0 ] && [ -z "$2" ]' _ "$(sent)" "$(on_engine)"
done

for early in $'yes\n' $'yes\nyes\n' $'yes\nye'; do
  openai_case; router "$(sha "$good")" 0.0001; EARLY="$early" SAID=no at_terminal "$good" pi --limit 0.5; kill "$up"
  check "a yes typed before the question, ${early@Q}, does not answer it: exit 2" bash -c '[ "$1" = 2 ] && [ "$2" = 0 ]' _ "$rc" "$(sent)"
done
openai_case; router "$(sha "$good")" 0.0001
EARLY="$good"$'\nyes\n' SAID=yes at_terminal "" pi --limit 0.5 --only content --token-command 'IFS= read -r k; echo "$k"'; kill "$up"
check "the key and a yes in one go: the yes after the question starts it, exit 0" code 0
check "the key and a yes in one go: the key is nowhere" not grep -r -q -F -- "$good" "$C"

# Models that the key cannot reach.
claude=anthropic/claude-haiku-5.5 others='["z-ai/glm-5.3-flash", "deepseek/deepseek-v4.1-flash-1017"]'
while IFS='|' read -r what rules words; do
  openai_case; router "$(sha "$good")" 0.0001 "$rules"; at_terminal "$good" pi --limit 0.5; kill "$up"
  check "$what: exit 0, and the other sessions gave their result" bash -c '[ "$1" = 0 ] && [ "$(grep -c "^ok " "$2")" = 3 ]' _ "$rc" "$C/records/summary.txt"
  check "$what: it is said" has "$words"
  check "$what: the summary says it too, and it is said again after the sessions" bash -c 'grep -q -F "$1" "$2" && sed "1,/^== Sessions ==/d" "$3" | grep -q -F "$1"' _ "$words" "$C/records/summary.txt" "$T/out"
  check "$what: it is not among the rest" not has "to record the rest"
  check "$what: it was asked once at most" bash -c '[ "$(grep -c "\"session\":\"signed\"" "$1")" -le 1 ]' _ "$C/upstream.jsonl"
done <<EOF
a model that the key may not use|{"user": $others}|left out: signed, since this key may not use $claude
a model that only providers that keep data serve|{"zdr": $others}|left out: signed, since no provider that keeps no data serves $claude
a model that the lists have and nobody serves, 404|{"chat": [{"session": "signed", "status": 404}]}|left out signed: $claude is not served to this key (404)
the same, 403|{"chat": [{"session": "signed", "status": 403}]}|left out signed: $claude is not served to this key (403)
the same, 503|{"chat": [{"session": "signed", "status": 503}]}|left out signed: $claude is not served to this key (503)
EOF
openai_case; router "$(sha "$good")" 0.0001 '{"user": 403, "zdr": 503}'; at_terminal "$good" pi --limit 0.5; kill "$up"
check "lists that this key may not read leave no session out, and it is said: exit 0" bash -c '[ "$1" = 0 ] && grep -q "could not be read (403)" "$2" && grep -q "could not be read (503)" "$2" && [ "$(grep -c "^ok " "$2")" = 4 ]' _ "$rc" "$T/out"
openai_case; router "$(sha "$good")" 0.0001 '{"user": []}'; at_terminal "$good" pi --limit 0.5; kill "$up"
check "a key that may use none of the models: exit 1, with nothing spent" bash -c '[ "$1" = 1 ] && grep -q "Nothing was spent" "$2" && ! grep -q openai-session.js "$3"' _ "$rc" "$T/out" "$C/state/calls"

# Reasoning in a form that the kept records do not have: the gateway would refuse the session, so a person has to know.
detail='"type": "reasoning.text", "text": "planted", "id": "x"'
for p in opencode pi; do
  while IFS='|' read -r what more words; do
    openai_case; router "$(sha "$good")" 0.0001 "{\"chat\": [{\"session\": \"content\", \"nth\": 1, \"details\": [{$more}]}]}"; at_terminal "$good" "$p" --limit 0.5 --only content; kill "$up"
    check "$p, a detail of reasoning with $what: exit 0" code 0
    if [ -n "$words" ]; then check "$p, a detail of reasoning with $what: it is said, with the session" has "NOTE no kept record has $words    [content]"
    else check "$p, a detail of reasoning with $what: nothing is said" not has "NOTE no kept record"; fi
  done <<EOF
known keys|$detail|
a new key|$detail, "made_up": 1|messages[].reasoning_details[]<reasoning.text>.made_up
a new type|"type": "reasoning.new"|messages[].reasoning_details[] = reasoning.new
a null in a new place|$detail, "format": null|messages[].reasoning_details[]<reasoning.text>.format = (null)
EOF
done

# The end by the provider, and by the last answer.
openai_case; router "$(sha "$good")" 0.0001 '{"chat": [{"session": "content", "nth": 2, "status": 402}]}'; at_terminal "$good" pi --limit 0.5 --jobs 1; kill "$up"
check "402 ends it: exit 1, with the reason" bash -c '[ "$1" = 1 ] && grep -q "ended early: the provider answered 402" "$2"' _ "$rc" "$T/out"
check "402: the session that finished is not among the rest" has "to record the rest: --only content --only effort-off --only signed"
openai_case; router "$(sha "$good")" 0.0001 '{"chat": [{"session": "content", "nth": 3, "usage": {"prompt_tokens": 9, "completion_tokens": 99999, "cost": 0.0001}}]}'; at_terminal "$good" pi --limit 0.5 --only content; kill "$up"
check "a last answer over its bound: exit 1, though the session has its result" bash -c '[ "$1" = 1 ] && grep -q "^ok  *content" "$2" && grep -q "ended early: an answer used more tokens" "$2"' _ "$rc" "$T/out"

# Ctrl-C while a session waits for its answer.
for STOP in INT TERM HUP; do
  openai_case; router "$(sha "$good")" 0.0001 '{"chat": [{"session": "content", "nth": 2, "hang": true}]}'; at_terminal "$good" pi --limit 0.5 --jobs 1; kill "$up"
  check "$STOP: it ends with the code of the signal" code "$([ "$STOP" = INT ] && echo 130 || echo 143)"
  check "$STOP: what was spent is said, with the open request as the most" bash -c 's="$(sed -n "s/^the provider.s own costs: \([0-9.]*\) dollars.*/\1/p" "$1")"; [ -n "$s" ] && awk "BEGIN { exit !($s > 0.0025 && $s < 0.005) }"' _ "$T/out"
  check "$STOP: the rest is named, without the session that finished" has "to record the rest: --only content --only effort-off --only signed"
  check "$STOP: nothing is left on the engine or in TMPDIR" none_left
  check "$STOP: the key is nowhere" not grep -r -q -F -- "$good" "$C"
  check "$STOP: the records were searched for the key" has "PASS no credential, placeholder"
  cp -R "$pi_router" "$C/free"; lists "$C/lists.json" "$C/records" "$C/free"
  check "$STOP: the session that finished can be used: --lists, exit 0" code 0
  check "$STOP: and the one that was cut is left out with a note" has "NOTE provider: content was stopped before its end, so its requests are left out"
done
# The same at the question, and with an output that nobody reads any more, as when Ctrl-C ends the tee behind it too.
STOP=INT
openai_case; router "$(sha "$good")" 0.0001; : >"$T/out"
(for _ in $(seq 1 300); do ! grep -q "Type yes" "$T/out" || break; sleep 0.1; done; : >"$C/state/hangs") & SAID=- at_terminal "$good" pi --limit 0.5; kill "$up"
check "Ctrl-C at the question: exit 130, with nothing spent, sent or left" bash -c '[ "$1" = 130 ] && grep -q "Nothing was spent" "$2" && [ "$3" = 0 ] && [ -z "$4" ]' _ "$rc" "$T/out" "$(sent)" "$(on_engine)"
openai_case; router "$(sha "$good")" 0.0001 '{"chat": [{"session": "content", "nth": 2, "hang": true}]}'
: >"$T/out"; answering yes env OPENROUTER_API_KEY="$good" "$S/ygg-gateway-record.sh" --provider --program pi --endpoint openrouter --gleipnir "$G" --folder "$C/it" --out "$C/records" --limit 0.5 --jobs 1 2>&1 | { cat <&3 >"$T/out" & for _ in $(seq 1 600); do [ ! -e "$C/state/hangs" ] || break; sleep 0.05; done; kill $!; } 3<&0; kill "$up"
check "Ctrl-C with an output that is gone: nothing is left on the engine or in TMPDIR" none_left
check "Ctrl-C with an output that is gone: the rest is in the summary" grep -q "^to record the rest: --only content" "$C/records/summary.txt"
unset STOP
sed -i 's/, *"version":"[^"]*"//' "$C/free/session-task.json"; lists "$C/lists2.json" "$C/free"
check "a session of the free part that does not say its version is refused still: exit 2" code 2

# The key does not get into a program's environment by a name that the shell exports already, nor by allexport.
openai_case; router "$(sha "$good")" 0.0001
cred=x router=x made=x token=x SHELLOPTS=allexport at_terminal "$good" pi --limit 0.5 --only content; kill "$up"
check "exported names and allexport: exit 0" code 0
check "exported names and allexport: the key is in no environment, argument or file" not grep -r -q -F -- "$good" "$C"
openai_case; router "$(sha "$good")" 0.0001 "{\"chat\": [{\"session\": \"content\", \"nth\": 9, \"status\": 500}]}"
printf '#!/bin/sh\ncase "$*" in *-s-content*) echo "%s" >>"$FAKE_STATE/../records/session-planted.json" ;; esac\nexec "%s" "$@"\n' "$good" "$DATA/fake/podman" >"$C/bin/podman"; at_terminal "$good" pi --limit 0.5 --only content; kill "$up"
check "a key of any form that got into a record is found: exit 1" code 1
check "and it says so" has "FAIL the value given on standard input is in"
openai_case; router "$(sha another)" 0; at_terminal "$good" pi --limit 0.5; kill "$up"
check "a key that the provider refuses: exit 1, with no session" bash -c '[ "$1" = 1 ] && grep -q "Nothing was spent" "$2" && ! grep -q openai-session.js "$3"' _ "$rc" "$T/out" "$C/state/calls"
check "and the key is nowhere" not grep -r -q -F -- "$good" "$C"

# The part at an own endpoint with a server that the script starts. The script runs from a copy, whose llama.env names a
# file of the test in place of the model.
mkdir "$T/copy"; cp -R "$S" "$T/copy/scripts"; echo "a made-up model" >"$T/model"
sed -i -e "s|^LLAMA_MODEL_URL=.*|LLAMA_MODEL_URL=\"file://$T/model\"|" -e "s|^LLAMA_MODEL_SHA256=.*|LLAMA_MODEL_SHA256=\"$(sha256sum "$T/model" | cut -d' ' -f1)\"|" \
  -e 's|^LLAMA_IMAGE=.*|LLAMA_IMAGE="example.invalid/llama:absent"|' "$T/copy/scripts/testdata/gateway/llama.env"
served() { XDG_CACHE_HOME="$C/cache" "$T/copy/scripts/ygg-gateway-record.sh" --provider --program "$1" --endpoint own --gleipnir "$G" --folder "$C/it" --out "$C/records" "${@:2}" >"$T/out" 2>&1 </dev/null; rc=$?; cp "$T/out" "$C/out.txt"; }
sed -i 's/(\[a-z0-9.-\]+); (/([a-z0-9-]+); (/' "$T/copy/scripts/testdata/gateway/openai-standin.js"
DATA="$T/copy/scripts/testdata/gateway" openai_case; "$T/copy/scripts/ygg-gateway-record.sh" --stand-in --program opencode --endpoint own --gleipnir "$G" --folder "$C/it" --out "$C/records" --only name-glm-4.6 --only name-glm-4.7 >"$T/out" 2>&1; rc=$?
check "a stand-in that does not know the name of a session fails the recording: exit 1" code 1
check "and it names each session that did not take its steps" bash -c 'grep -q "^FAIL name-glm-4.6 took all its steps" "$1" && grep -q "^FAIL name-glm-4.7 showed all that it is for" "$1"' _ "$T/out"
for p in opencode pi; do
  openai_case; served "$p"; r="$C/records"
  check "$p with a server of its own: exit 0, with no terminal, limit or credential" code 0
  check "$p with a server: 3 sessions gave their result" [ "$(grep -c '^ok  ' "$r/summary.txt")" -eq 3 ]
  check "$p with a server: the record names the version, the server, the model, and why it is no tiny one" python3 -I -c 'import json, sys
a = json.load(open(sys.argv[1])); assert (a["part"], a["program"], a["endpoint"]) == ("provider", sys.argv[2], "own")
assert a["version"] == {"opencode": "1.18.32", "pi": "1.10.0"}[sys.argv[2]] and a["server"].startswith("llama.cpp b") and "Qwen3" in a["model_file"] and "tried first" in a["why"]
assert a["image"] == "example.invalid/llama:absent" and a["model_sha256"] == sys.argv[3]' "$r/about.json" "$p" "$(sha256sum "$T/model" | cut -d' ' -f1)"
  check "$p with a server: the image was pulled by its name in llama.env" grep -q '^podman pull .*example.invalid/llama:absent$' "$C/state/calls"
  check "$p with a server: it is on the internal network alone, with no card" bash -c 'l="$(grep "^podman run .*-llama " "$1")"; [[ $l == *"--network ygg-gateway-record-net "* && $l != *"--network podman"* && $l != *--device* && $l != *--gpus* ]]' _ "$C/state/calls"
  check "$p with a server: no crafted request went to it" bash -c '! grep -q crafted.js "$1"' _ "$C/state/calls"
  check "$p with a server: nothing is left on the engine or in TMPDIR" none_left
  check "$p with a server: the made-up credential is nowhere" not grep -r -q -E 'made-up-[0-9a-f]{32}' "$C"
  beside="$own"; [ "$p" = opencode ] || beside="$pi_own"
  lists "$C/lists.json" "$r" "$beside"
  check "$p with a server, --lists: with the records of the stand-in, a role has both origins" grep -q -E '^new +both +/chat/completions roles tool ' "$T/out"
done
echo "another file" >"$C/cache/ygg-gateway-record/$(sha256sum "$T/model" | cut -d' ' -f1).gguf"; rm -rf "$C/records"; : >"$C/state/calls"; served pi
check "a model file that was changed since is refused: exit 2" code 2
check "and it says so, and no server started" bash -c 'grep -q "has another hash" "$1" && ! grep -q "^podman run .*-llama " "$2"' _ "$T/out" "$C/state/calls"
openai_case; echo changed >"$T/model"; served pi
check "a download with another hash is refused, and not kept: exit 2" bash -c '[ "$1" = 2 ] && [ -z "$(ls -A "$2/cache/ygg-gateway-record")" ]' _ "$rc" "$C"
openai_case; echo "a made-up model" >"$T/model"; mkdir -p "$C/state"; : >"$C/state/no-tools"; served pi
check "a model that calls no tool: exit 1" code 1
check "and it says so" has "FAIL the model called a tool"

# The records of the free parts (T018) and of the paid one (T019), which the lists of the gateway are made from.
check "llama.env names the image by digest and the file by hash" bash -c '. "$1"; [[ $LLAMA_IMAGE =~ @sha256:[0-9a-f]{64}$ && $LLAMA_MODEL_SHA256 =~ ^[0-9a-f]{64}$ && $LLAMA_MODEL_URL =~ ^https://huggingface.co/.*/resolve/[0-9a-f]{40}/ ]]' _ "$DATA/llama.env"
check "the records of each part are whole" python3 -I - "$DATA" <<'PY'
import collections, glob, json, sys
data, seen, commits = sys.argv[1], collections.Counter(), set()
for f in glob.glob(data + "/records/*/about.json"):
    a, folder = json.load(open(f)), f[:-len("/about.json")]
    if "program" not in a:
        continue
    rs = [json.loads(l) for l in open(folder + "/recording.jsonl")]
    runs = [json.load(open(s)) for s in glob.glob(folder + "/session-*.json")]
    assert rs[-1]["event"] == "end" and not [r for r in rs if r["event"] in ("fault", "halted", "limit")], folder
    assert runs and all(r["version"] == a["version"] and r["finished"] for r in runs), folder
    asked = {r["session"] for r in rs if r["event"] == "request" and not r.get("crafted")}
    assert asked == {r["session"] for r in runs}, folder
    whole = [r for r in rs if r["event"] == "request" and r.get("status") == 200 and not r.get("cut")]
    assert any("tool" in r["body"]["roles"] for r in whole if isinstance(r["body"], dict)), folder
    assert (a["part"], a["endpoint"]) != ("provider", "own") or a["server"] and a["model_file"] and a["why"] and "@sha256:" in a["image"] and len(a["model_sha256"]) == 64, folder
    seen[a["program"], a["endpoint"], a["part"]] += len(runs)
    commits.add(a["gleipnir"])
assert seen == {("opencode", "own", "stand-in"): 72, ("opencode", "openrouter", "stand-in"): 72, ("pi", "own", "stand-in"): 42, ("pi", "openrouter", "stand-in"): 42,
                ("opencode", "own", "provider"): 3, ("pi", "own", "provider"): 3, ("opencode", "openrouter", "provider"): 4, ("pi", "openrouter", "provider"): 3}, seen
assert len(commits) == 1, commits
PY
check "each name on which a program changes a request has a session at each kind, of the version whose source was read" python3 -I - "$DATA" <<'PY'
import glob, json, sys
sys.dont_write_bytecode = True
sys.path.insert(0, sys.argv[1])
import families
WORDS = {"opencode": "claude gemini-2.5 gemini-3- gemini-3.1 gemini-3.5-flash gpt-4 gpt-oss gpt-5 gpt-5-pro minimax-m2 minimax-m2. kimi-k2 kimi-k2-thinking kimi-k2.5 deepseek deepseek-v4-flash-0731 "
         "devstral glm-4.6 glm-4.7 north-mini-code trinity muse gpt-6 codex o1 o3 muse-glimmer gpt-5-chat", "pi": "anthropic/ claude deepseek/ deepseek-"}
kinds = set()
for f in glob.glob(sys.argv[1] + "/records/*/about.json"):
    a, folder = json.load(open(f)), f[:-len("/about.json")]
    if "program" not in a or a["part"] != "stand-in":
        continue
    program, kind = a["program"], a["endpoint"]
    assert a["version"] == families.READ_AT[program], f"read the source of {program} {a['version']} again: families.py is of {families.READ_AT[program]}"
    sent = {}
    for r in map(json.loads, open(folder + "/recording.jsonl")):
        if r["event"] == "request" and not r.get("crafted"):
            sent.setdefault(r["session"], []).append(r["body"])
    names = {n: m for n, (m, _, _) in families.NAMES[program].items()}
    for name, model in names.items():
        assert {m for b in sent[name] for m in b["models"]} == {"model = " + model}, (folder, name)
        got = {f for b in sent[name] for f in b["fields"]} & families.SAMPLING
        assert got == families.sampling(program, kind, model), (folder, name, got)
    for w in WORDS[program].split():
        assert any(w in m for m in names.values()), (program, w)
    kinds.add((program, kind))
assert len(kinds) == 4, kinds
PY
# SITUATIONS: what each session has to show, and that a session which lost it is noticed.
check "each session of the records showed all that it is for, and one that lost it is noticed" python3 -I - "$DATA" <<'PY'
import collections, glob, json, sys
sys.dont_write_bytecode = True
sys.path.insert(0, sys.argv[1])
import shown
for f in glob.glob(sys.argv[1] + "/records/*/about.json"):
    a, folder = json.load(open(f)), f[:-len("/about.json")]
    if "program" not in a or (a["part"], a["endpoint"]) == ("provider", "own"):  # a small model, which may lose its way
        continue
    of, by = (a["program"], a["endpoint"]), collections.defaultdict(list)
    for r in map(json.loads, open(folder + "/recording.jsonl")):
        if r["event"] == "request" and not r.get("crafted"):
            by[r["session"]].append(r)
    run = {n: json.load(open(f"{folder}/session-{n}.json")) for n in by}
    def lost(n, rs, calls=None):
        return shown.lost(*of, n, run[n]["model"], rs, sum(run[n]["tool_calls"].values()) if calls is None else calls)
    for n, rs in by.items():
        if a["part"] == "provider" and [(r["status"], r["body"]["efforts"]) for r in rs] == [(400, ["reasoning.effort = none"])]:  # refused by the provider: see the next check
            continue
        assert not lost(n, rs), (folder, n, lost(n, rs))
        assert lost(n, rs[:1]), (folder, n, "with its first request alone")
        if a["part"] == "stand-in" and (n in ("task", "reviewer") or n.endswith("no-call")):  # a real model takes more steps
            assert lost(n, rs[:-1]), (folder, n, "without its last request")
        if n in ("two-tools", "claude-several"):
            assert lost(n, rs, 1), (folder, n, "with one call in each answer")
        if of[1] == "openrouter" and n != "standard":
            for field in ("data_collection", "zdr", "allow_fallbacks"):
                less = {**rs[-1], "body": {**rs[-1]["body"], "fields": [x for x in rs[-1]["body"]["fields"] if x != "provider." + field]}}
                assert lost(n, [*rs[:-1], less]), (folder, n, "without " + field)
            assert lost(n, [{**rs[0], "strict": False}, *rs[1:]]), (folder, n, "with other settings")
    for n in {"task", "read-picture", "claude-picture"} & set(by):
        rs = [r for r in by[n] if shown.PICTURE not in r["body"]["types"]]
        assert lost(n, rs), (folder, n, "with no picture")
PY
check "no paid session turns the reasoning off for a model that a record shows refusing it" python3 -I - "$DATA" <<'PY'
import glob, json, subprocess, sys
refused = set()
for f in glob.glob(sys.argv[1] + "/records/*-openrouter-provider*/recording.jsonl"):
    for r in map(json.loads, open(f)):
        if r["event"] == "request" and r["status"] == 400 and r["body"]["efforts"] == ["reasoning.effort = none"]:
            refused |= set(r["body"]["models"])
assert refused == {"model = z-ai/glm-5.3-flash"}, refused
for program in ("opencode", "pi"):
    for l in subprocess.run([sys.executable, "-I", sys.argv[1] + "/openai-sessions.py", program, "openrouter", "provider"], capture_output=True, text=True, check=True).stdout.splitlines():
        assert '"effort": "off"' not in l or "model = " + l.split("|")[2] not in refused, l
PY
# What the paid recording was for: does a real provider lead a program to a place that the stand-in does not?
check "the paid records hold no place that the free ones lack" python3 -I - "$DATA" <<'PY'
import collections, glob, json, sys
places = collections.defaultdict(set)
for f in glob.glob(sys.argv[1] + "/records/*-openrouter-*/about.json"):
    a = json.load(open(f))
    for r in map(json.loads, open(f[:-len("about.json")] + "recording.jsonl")):
        if r["event"] == "request" and not r.get("crafted"):
            places[a["program"], a["part"]] |= {("headers", h) for h in r["headers"]} | {(k, x) for k in ("roles", "fields", "types", "free", "links") for x in r["body"][k]}
for p in ("opencode", "pi"):
    assert places[p, "provider"] and places[p, "provider"] <= places[p, "stand-in"], (p, places[p, "provider"] - places[p, "stand-in"])
PY
# Such a line says what the key's account may use, and such a word what a session cost.
check "no record says what a key may use, or a price or a cost" not grep -r -q -i -E '"event":"model"|reachable|no_retention|cost|spent|price' "$DATA"/records/*-openrouter-*
check "no file of the records is another than the three kinds" bash -c '[ -z "$(find "$1/records" -type f ! -name about.json ! -name recording.jsonl ! -name "session-*.json")" ]' _ "$DATA"
for p in opencode pi; do for e in own openrouter; do
  "$S/ygg-gateway-record.sh" --lists "$C/$p-$e.json" --program "$p" --endpoint "$e" >"$T/out" 2>&1; rc=$?
  check "$p at $e: the lists are made from the committed records: exit 0" code 0
  check "$p at $e: both parts are in it" python3 -I -c 'import json, sys
l = json.load(open(sys.argv[1])); assert set(l["parts"]) == {"provider", "stand-in"} and l["roles"]["tool"] == "both"' "$C/$p-$e.json"
done; done
# Signed and encrypted reasoning, and cache marks: OpenRouter itself was not seen with them (the README says so).
check "at openrouter, the lists have signed and encrypted reasoning from the stand-in alone" python3 -I - "$C" <<'PY'
import json, sys
for p in ("opencode", "pi"):
    l = json.load(open(f"{sys.argv[1]}/{p}-openrouter.json"))
    assert l["signed_reasoning"] is True, p
    assert l["fields"]["messages[].reasoning_details[]<reasoning.text>.text"] == "both", p
    for f in ("text>.signature", "encrypted>.data", "summary>.summary"):
        assert l["fields"]["messages[].reasoning_details[]<reasoning." + f] == "stand-in", (p, f)
PY

export PATH="$BASEPATH"
hermetic_done
if [ "$fail" -ne 0 ]; then echo "ygg-gateway-record.test: FAILED (the folder $T is left)"; exit 1; fi
rm -rf -- "$T"
echo "ygg-gateway-record.test: ok"
