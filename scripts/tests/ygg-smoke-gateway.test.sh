#!/usr/bin/env bash
# Tests for ygg-smoke-gateway.sh (credential-gateway-claude-code T017): the refusals, what it runs, and the PASS, FAIL
# and SKIP lines.   scripts/tests/ygg-smoke-gateway.test.sh
# A stand-in go, ygg-build.sh and taskset: no engine, no network, no token.
# shellcheck disable=SC2329,SC2016 # check calls has and hasnt by name; the $ in the patterns is literal
set -uo pipefail
# The checks of signals need them heard: a shell that started with one ignored cannot trap it, and nor can what it
# starts. Such a shell starts this file again with the three at their defaults.
if [ -n "$(trap -p INT TERM HUP)" ]; then
  exec env --default-signal=INT,TERM,HUP bash "${BASH_SOURCE[0]}" "$@"
fi
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
S="$HERE/.."
T="$(mktemp -d)"
trap 'rm -rf -- "$T"' EXIT
fail=0
check() {
  local d="$1"; shift
  if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fail=1; [ -z "${VERBOSE:-}" ] || sed 's/^/     | /' "$T/out"; fi
}
run() { "$@" >"$T/out" 2>&1; rc=$?; }
has() { grep -q -F -- "$1" "$T/out"; }
hasnt() { ! grep -q -F -- "$1" "$T/out"; }
inlog() { grep -q -F -- "$1" "$T/calls"; }
export HOME="$T/home"; mkdir -p "$HOME"
export YGG_ENGINE_CHECK=0
: >"$T/calls"; : >"$T/envs"
# What a stand-in is told is in files: the script hands its children no variable that it does not name.
told() { printf '%b' "$2" >"$T/$1"; }

mkdir -p "$T/tree/scripts/lib" "$T/bin" "$T/work" "$T/yggdrasil/odin/internal/cli"
cp "$S/ygg-smoke-gateway.sh" "$T/tree/scripts/"
mkdir -p "$T/tree/scripts/testdata/gateway"
cp "$S/testdata/gateway/smoke-checks.txt" "$T/tree/scripts/testdata/gateway/"
cp "$S/lib/ygg-leaf.sh" "$S/lib/ygg-home.sh" "$T/tree/scripts/lib/"
cat >"$T/tree/scripts/ygg-build.sh" <<EOF2
#!/usr/bin/env bash
env >>"$T/envs"
env >"$T/build-env"
echo "build \$*" >>"$T/calls"
[ ! -e "$T/build-fails" ] || exit 2
[ ! -e "$T/build-signal" ] || kill -TERM \$PPID
while [ \$# -gt 0 ]; do [ "\$1" != --out ] || out="\$2"; shift; done
printf '#!/bin/sh\nenv >>"$T/envs"\necho "ygg \$*" >>"$T/calls"\npodman build -t made-up .\npodman image exists made-up\n' >"\$out"
chmod +x "\$out"
printf 'format: 1\\nbuilt: now\\numbrella: /made/up\\nodin: 0dd1n0000000\\ngleipnir: 9161e1000000\\nsha256: made-up\\n' >"\$out.build.txt"
EOF2
cat >"$T/bin/go" <<EOF2
#!/usr/bin/env bash
env >>"$T/envs"
echo "go only=\${YGG_SMOKE_ONLY:-} long=\${YGG_SMOKE_LONG:-} ygg=\${YGG_SMOKE_YGG##*/} \$*" >>"$T/calls"
# The names that the test would write, and then an end by a signal or a failure.
[ ! -e "$T/names" ] || cat "$T/names" >>"\$YGG_SMOKE_NAMES"
[ ! -e "$T/go-leaves" ] || { sleep 20 >/dev/null 2>&1 & }
if [ -e "$T/go-waits" ]; then
  # It runs until a signal, and takes a moment to end, as the test does with its cleanups.
  got() { [ -e "$T/go-deaf" ] && return 0; echo "go got a signal" >>"$T/calls"; sleep 1; echo "go ended" >>"$T/calls"; exit 1; }
  trap got INT TERM HUP
  echo "go waits" >>"$T/calls"
  for _ in \$(seq 200); do sleep 0.1; done
  echo "go ran out" >>"$T/calls"
fi
cat "$T/go-output"
exit "\$(cat "$T/go-code")"
EOF2
printf '#!/bin/sh\n' >"$T/bin/taskset"
# It lists what a file says is there, and takes off it what it is asked to remove.
cat >"$T/bin/podman" <<EOF2
#!/usr/bin/env bash
env >>"$T/envs"
echo "podman \$*" >>"$T/calls"
ours=""; [ "\${1:-}" != --url ] || { shift 2; ours=1; }
touch "$T/engine"
# Slow are the calls of the script's own alone, which name the engine.
[ -z "\$ours" ] || [ ! -e "$T/slow" ] || sleep "\$(cat "$T/slow")"
if [ -e "$T/fail-list" ]; then case "\$1 \${2:-}" in "ps "* | "images "* | "network ls") exit 125 ;; esac; fi
case "\$1 \${2:-}" in
  "ps "*) sed -n 's/^container //p' "$T/engine" | grep -e "\$(printf '%s' "\${*: -1}" | sed 's/^name=^//; s/^label=.*=//')" || true ;;
  "images "*) sed -n 's/^image //p' "$T/engine" ;;
  "network ls") sed -n 's/^network //p' "$T/engine" ;;
  "rm "* | "rmi "* | "network rm") [ -e "$T/stuck" ] || for a in "\$@"; do grep -v -x -e "[a-z]* \$a" "$T/engine" >"$T/engine.new" || true; mv "$T/engine.new" "$T/engine"; done ;;
esac
EOF2
chmod +x "$T/bin/podman"
chmod +x "$T/tree/scripts/ygg-build.sh" "$T/bin/go" "$T/bin/taskset"
export PATH="$T/bin:$PATH"
SCRIPT="$T/tree/scripts/ygg-smoke-gateway.sh"
smoke() { run "$SCRIPT" --folder "$T/work" --yggdrasil "$T/yggdrasil" "$@"; }
told go-code 0
# What go test writes of the checks that the script waits for. all RESULT NAME: one of them has another result.
list="$S/testdata/gateway/smoke-checks.txt"
three="one run with three stand-ins, each credential planted, found and in its own gateway alone"
places="one graph wholly at home, wholly at openrouter and split by step, with three run files"
long="a gateway that ends every four minutes stops the run at the tenth end"
number="$(grep -c -v '^#' "$list")"
line() { local n="${2//\\/\\\\}"; printf '    --- %s: TestGatewaySmoke/%s (1s)\\n' "$1" "${n// /_}"; }
all() {
  local name
  while read -r name; do
    if [ "$name" != "${2:-}" ]; then line PASS "$name"; elif [ "$1" != none ]; then line "$1" "$name"; fi
  done < <(grep -v '^#' "$list")
}
told go-output "smoke-gateway-checks: $number\n--- PASS: TestGatewaySmoke (1.00s)\n$(all SKIP "$long")"

smoke
check "without factory.yaml it is refused" test "$rc" = 2
printf 'sandbox:\n  engine: unix:///made/up.sock\n' >"$T/work/factory.yaml"
smoke
check "an odin without the test is refused" test "$rc" = 2
check "and it says which" has "has no TestGatewaySmoke"
: >"$T/yggdrasil/odin/internal/cli/gateway_smoke_e2e_test.go"
smoke
check "every check that ran passed: exit 0" test "$rc" = 0
check "a line for a pass" has "PASS a session that looks for the token finds none"
check "a line for a skip" has "SKIP $long"
check "the last line" has "smoke-gateway: PASS"
check "with the number of checks beside it" has "smoke-gateway: PASS ($((number - 1)) of $number checks, 1 skipped;"
check "and the commits" has "odin 0dd1n0000000, gleipnir 9161e1000000"
check "ygg is built beside the installed one" inlog "--beside-path"
check "the sandbox images are built with that ygg" inlog "ygg sandbox build"
check "the test is run with that ygg" inlog "ygg=ygg test -tags sandbox"
check "the build's config has the budget caps that ygg wants" grep -q 'per_day' "$T"/work/smoke-gateway-*/build.yaml
check "and the roles that it wants" grep -q 'planner:' "$T"/work/smoke-gateway-*/build.yaml
check "and the endpoint of its role, without which ygg refuses it" grep -q -x '  claude: {}' "$T"/work/smoke-gateway-*/build.yaml
check "an image build of the sandbox gets one CPU and 1 GB" inlog "podman build --memory 1g --memory-swap 1g --cpu-quota 100000 -t made-up ."
check "another engine call passes as it is" inlog "podman image exists made-up"
check "the test's own limit is under two hours without --long" inlog "-timeout 115m"
smoke --long
check "--long reaches the test" inlog "long=1 ygg="
check "and the test gets the 40 minutes of that check more" inlog "-timeout 180m"
check "with --long a check that was skipped fails the run" has "smoke-gateway: FAIL (did not pass: $long"
check "and exit 1" test "$rc" = 1
: >"$T/calls"
smoke --nested
check "--nested with an odin that has no such check is refused" test "$rc" = 2
check "and it says why" has "has no check \"a session in a repository of a project below"
check "and builds nothing" sh -c "! grep -q . '$T/calls'"
echo '	{"a session in a repository of a project below, with reviewers, a kill and a resume", aProjectBelow},' >"$T/yggdrasil/odin/internal/cli/gateway_smoke_e2e_test.go"
told go-output 'smoke-gateway-checks: 1\n    --- PASS: TestGatewaySmoke/a_session_in_a_repository_of_a_project_below,_with_reviewers,_a_kill_and_a_resume (1s)\n'
smoke --nested
check "--nested names its check to the test" inlog "go only=a session in a repository of a project below, with reviewers, a kill and a resume long= "
check "with a limit of its own" inlog "-timeout 25m"
check "it passes with that check alone" has "smoke-gateway: PASS (1 of 1 checks, "
check "the last line says that it is that check alone" has "with --nested, so that check alone"
check "and so do the lines of what is not shown" has "not shown: with --nested, what the other checks show"
smoke --nested --long
check "--nested and --long are refused together" test "$rc" = 2
: >"$T/calls"
smoke
check "without --nested the test runs every check" inlog "go only= long= "
check "and the last line names no --nested" hasnt "--nested"
told go-output "smoke-gateway-checks: $((number + 1))\n$(all)"
smoke
check "a check that did not run at all fails the run" has "smoke-gateway: FAIL ($number of $((number + 1)) checks ran"
# Odin's own number says nothing of a check that Odin no longer has, and a check that was skipped has not passed.
for name in "$three" "$places" "a session that looks for the token finds none" "429 and 529" "a refused path that holds quota does not pause the run" \
  "a session refused GET /v1/models that fails for its own reason spends its attempt"; do
  told go-output "smoke-gateway-checks: $((number - 1))\n$(all none "$name")"
  smoke
  check "an odin without the check \"$name\" fails by its name" has "smoke-gateway: FAIL (did not pass: $name)"
  told go-output "smoke-gateway-checks: $number\n$(all SKIP "$name")"
  smoke
  check "and so does one that skips it" has "smoke-gateway: FAIL (did not pass: $name)"
done
check "with exit 1" test "$rc" = 1
told go-output "smoke-gateway-checks: $number\n$(all none "$places")        --- PASS: TestGatewaySmoke/a_group/${places// /_} (1s)\n    --- PASS: TestGatewaySmoke/a_group (1s)\n"
smoke
check "a part of another check with the name is not the check" has "smoke-gateway: FAIL (did not pass: $places)"
# A check with checks of its own counts once, also one with a / in its name. Odin may have one more than the list.
told go-output "smoke-gateway-checks: $((number + 1))\n    --- PASS: TestGatewaySmoke/a_group (1s)\n        --- PASS: TestGatewaySmoke/a_group/one (1s)\n        --- PASS: TestGatewaySmoke/a_group/two (1s)\n$(all)"
smoke
check "checks of a check are not counted" has "smoke-gateway: PASS ($((number + 1)) of $((number + 1)) checks;"
check "and a check that is not on the list is named" has "smoke-gateway: not in testdata/gateway/smoke-checks.txt: a group"
told go-output "$(all)"
smoke
check "as does a test that does not say how many there are" has "smoke-gateway: FAIL (the test did not say how many checks there are"
told go-code 1; told go-output '    --- PASS: TestGatewaySmoke/one (1s)\n    --- FAIL: TestGatewaySmoke/the_second (1s)\n    --- FAIL: TestGatewaySmoke/the_third (1s)\n'
smoke
check "a failed check: exit 1" test "$rc" = 1
check "the first reason" has "smoke-gateway: FAIL (the second)"
check "no PASS at the end" hasnt "smoke-gateway: PASS"
check "what is not shown is said, after a failure too" has "not shown: "
check "the containers of the firewall and the gateway among it" has "not shown: the file systems of the firewall's and the gateway's containers"
check "and the engine's own" has "not shown: the engine's own processes and storage"
told go-output 'build failed\n'
smoke
check "a test that did not build fails" has "smoke-gateway: FAIL (go test ended with 1"
told go-code 0; told go-output 'ok\n'
smoke
check "no check that ran is no pass" has "smoke-gateway: FAIL (no check ran"
touch "$T/build-fails"
smoke
check "no ygg: refused" test "$rc" = 2
rm "$T/build-fails"

# A credential of the person's, a made-up one here, reaches no program that the script starts.
: >"$T/envs"
MADE_UP_API_KEY=made-up-value-of-a-key ANTHROPIC_API_KEY=made-up-value-of-another smoke
check "the children were looked at" grep -q '^PATH=' "$T/envs"
check "and none has a credential of the person's" sh -c "! grep -q made-up-value '$T/envs'"

# What a test that was interrupted or failed left is removed by the run's own names, and what stays is named.
told names 'prefix oj-t015-0000aaaa\nrun 20261226-100000-abc123\nrun ../../nothing\nprefix made\n'
left() {
  told engine 'container oj-t015-0000aaaa-standin\ncontainer 20261226-100000-abc123\ncontainer made-by-another\nimage localhost/oj-t015-0000aaaa-gateway:test\nimage localhost/made-by-another:1\nnetwork ygg-gw-20261226-100000-abc123\nnetwork ygg20261226100000abc123scratch_default\nnetwork podman\n'
}
others() { printf 'container made-by-another\nimage localhost/made-by-another:1\nnetwork podman\n'; }
left; told go-code 1
smoke
check "after a failure, what the run made is gone, and nothing else" diff <(others) "$T/engine"
check "after a failure, nothing is said to be left" hasnt "smoke-gateway: left:"
left; touch "$T/stuck"
smoke
check "what cannot be removed is named" has "smoke-gateway: left: network ygg-gw-20261226-100000-abc123"
check "a container too" has "smoke-gateway: left: container oj-t015-0000aaaa-standin"
left; told go-code 0; told go-output "smoke-gateway-checks: $number\n$(all)"
smoke
check "what cannot be removed fails a run whose checks passed" test "$rc" = 1
check "with no PASS line" hasnt "smoke-gateway: PASS"
rm "$T/stuck"

# A listing that fails says nothing about what is there.
left; touch "$T/fail-list"
smoke
check "a listing that fails: the exit code is not 0" test "$rc" != 0
check "and each name is said to be unchecked" has "smoke-gateway: could not be checked: run 20261226-100000-abc123"
check "a prefix too" has "smoke-gateway: could not be checked: prefix oj-t015-0000aaaa"
check "with no PASS line" hasnt "smoke-gateway: PASS"
rm "$T/fail-list"

# An engine that does not answer holds a call for its limit, and after one that ran out no other is made.
left; told slow 30
start=$SECONDS
YGG_SMOKE_CALL_LIMIT=1 smoke
check "a hung engine does not hold the script" test $((SECONDS - start)) -lt 10
check "and what was not looked at is named" has "smoke-gateway: could not be checked: run 20261226-100000-abc123"
check "and the exit code is not 0" test "$rc" != 0
rm "$T/slow"

# The limits are whole numbers above 0.
for bad in 0 -1 1.5 ten 08 ''; do
  for name in YGG_SMOKE_CALL_LIMIT YGG_SMOKE_END_LIMIT; do
    : >"$T/calls"
    [ -n "$bad" ] || continue
    export "$name=$bad"; smoke; unset "$name"
    check "$name=$bad is refused" test "$rc" = 2
    check "and nothing is started" sh -c "! grep -q . '$T/calls'"
  done
done

# The cleanup has a limit in all, also where each call of it stays under its own.
left; told go-code 1; told slow 2
start=$SECONDS
YGG_SMOKE_CALL_LIMIT=5 YGG_SMOKE_END_LIMIT=3 smoke
check "a slow engine does not hold the cleanup past its limit" test $((SECONDS - start)) -lt 12
check "and what was not looked at is named" has "smoke-gateway: could not be checked: run 20261226-100000-abc123"
rm "$T/slow"

# A process that the test leaves in its group is ended at the limit, and named.
left; told go-code 0; told go-output "smoke-gateway-checks: $number\n$(all)"; touch "$T/go-leaves"
start=$SECONDS
YGG_SMOKE_END_LIMIT=2 smoke
rm "$T/go-leaves"
check "a process that the test leaves does not hold the script" test $((SECONDS - start)) -lt 12
check "it is named" has "smoke-gateway: left: process "
check "and the run fails" test "$rc" = 1

# A signal that came while ygg was built stops the script before the next step.
left; : >"$T/calls"; touch "$T/build-signal"
smoke
rm "$T/build-signal"
check "a signal during the build of ygg ends the script" test "$rc" = 143
check "before the sandbox images" sh -c "! grep -q '^ygg sandbox build' '$T/calls'"

# Signals. The script runs in a process group of its own, as under a person's shell.
begin() { : >"$T/calls"; set -m; "$SCRIPT" --folder "$T/work" --yggdrasil "$T/yggdrasil" >"$T/out" 2>&1 & script=$!; set +m; }
seen() { for _ in $(seq 100); do grep -q -e "$1" "$T/calls" && return 0; sleep 0.1; done; return 1; }
ended() { for _ in $(seq $(($1 * 10))); do kill -0 "$script" 2>/dev/null || { wait "$script"; rc=$?; return 0; }; sleep 0.1; done; kill -KILL "$script"; wait "$script"; rc=999; return 1; }
touch "$T/go-waits"
for signal in INT TERM HUP; do
  left; begin
  check "$signal: the test runs" seen "go waits"
  kill -s "$signal" "$script"
  check "$signal: the script ends" ended 15
  check "$signal: the test is told" grep -q 'go got a signal' "$T/calls"
  check "$signal: the cleanup starts after the test has ended" sh -c "sed -n '/go ended/,\$p' '$T/calls' | grep -q '^podman .* rm '"
  check "$signal: nothing is removed before that" sh -c "! sed -n '1,/go ended/p' '$T/calls' | grep -q '^podman .* rm '"
  check "$signal: what the run made is gone" diff <(others) "$T/engine"
  check "$signal: the exit code is not 0" test "$rc" != 0
done
# A test that does not end at the signal is ended at a limit.
left; touch "$T/go-deaf"; export YGG_SMOKE_END_LIMIT=2; begin
seen "go waits"; kill -s INT "$script"
check "a test that does not end is ended at the limit" ended 12
check "and the cleanup follows" diff <(others) "$T/engine"
rm "$T/go-deaf" "$T/go-waits"; unset YGG_SMOKE_END_LIMIT
# A second signal ends the script, in the middle of a call too.
left; told go-code 1; told slow 20; YGG_SMOKE_CALL_LIMIT=60 begin
check "the cleanup has begun" seen "^podman --url"
kill -s INT "$script"; sleep 0.5
check "one signal does not end a cleanup" kill -0 "$script"
kill -s HUP "$script"; sleep 0.3; kill -s HUP "$script"; sleep 0.5
check "a hangup, and another, do not end it" kill -0 "$script"
kill -s TERM "$script"
check "a second interrupt or termination ends the script" ended 5
check "and says what was not looked at" has "smoke-gateway: could not be checked: run 20261226-100000-abc123"
# A hangup never ends it, and it counts as the first signal: one interrupt after it does.
left; begin
check "the cleanup has begun again" seen "^podman --url"
kill -s HUP "$script"; sleep 0.5
check "a hangup does not end a cleanup" kill -0 "$script"
kill -s INT "$script"
check "one interrupt after a hangup ends the script" ended 5
rm "$T/slow" "$T/names"

# The names that a child gets, to the letter. With the engine check on, which these stand-ins leave out, a child has
# three names more, which ygg-engine.sh sets: CONTAINER_HOST, DOCKER_CONFIG and REGISTRY_AUTH_FILE.
# Here: A value is set for each name that the script passes, and for some that it
# must not. The child is ygg-build.sh; its shell adds PWD, SHLVL and _ of its own.
: >"$T/engine"; told go-code 0
env -i PATH="$PATH" HOME="$HOME" LANG=C TMPDIR="$T" XDG_RUNTIME_DIR="$T" XDG_CACHE_HOME="$T/cache" GOPATH="$T/gopath" GOCACHE="$T/gocache" \
  GOMODCACHE="$T/gomod" GOTOOLCHAIN=local GOMAXPROCS=2 YGG_HOME="$T/ygghome" YGG_FOLDER="$T/work" YGG_ENGINE_CHECK=0 YGG_CLI_VERSION=1 \
  YGG_ENGINE_TIMEOUT=1 YGG_SMOKE_CALL_LIMIT=5 YGG_SMOKE_END_LIMIT=5 \
  DBUS_SESSION_BUS_ADDRESS=unix:path=/made-up XDG_CONFIG_HOME="$T/config" XDG_DATA_HOME="$T/data" GOFLAGS=-mod=mod MADE_UP_API_KEY=made-up-value \
  "$SCRIPT" --folder "$T/work" --yggdrasil "$T/yggdrasil" >"$T/out" 2>&1
names() { sed -n 's/^\([A-Za-z_][A-Za-z0-9_]*\)=.*/\1/p' "$T/build-env" | grep -v -x -E 'PWD|OLDPWD|SHLVL|_' | LC_ALL=C sort; }
check "a child gets these names and no other" diff <(printf '%s\n' GOCACHE GOMAXPROCS GOMODCACHE GOPATH GOTOOLCHAIN HOME LANG PATH TMPDIR XDG_CACHE_HOME XDG_RUNTIME_DIR \
  YGG_CLI_VERSION YGG_ENGINE_CHECK YGG_ENGINE_TIMEOUT YGG_FOLDER YGG_HOME YGG_SMOKE_CALL_LIMIT YGG_SMOKE_END_LIMIT | LC_ALL=C sort) <(names)
exit $fail
