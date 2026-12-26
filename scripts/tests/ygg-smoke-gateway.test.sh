#!/usr/bin/env bash
# Tests for ygg-smoke-gateway.sh (credential-gateway-claude-code T017): the refusals, what it runs, and the PASS, FAIL
# and SKIP lines.   scripts/tests/ygg-smoke-gateway.test.sh
# A stand-in go, ygg-build.sh and taskset: no engine, no network, no token.
# shellcheck disable=SC2329,SC2016 # check calls has and hasnt by name; the $ in the patterns is literal
set -uo pipefail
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
cp "$S/lib/ygg-leaf.sh" "$S/lib/ygg-home.sh" "$T/tree/scripts/lib/"
cat >"$T/tree/scripts/ygg-build.sh" <<EOF2
#!/usr/bin/env bash
env >>"$T/envs"
echo "build \$*" >>"$T/calls"
[ ! -e "$T/build-fails" ] || exit 2
while [ \$# -gt 0 ]; do [ "\$1" != --out ] || out="\$2"; shift; done
printf '#!/bin/sh\nenv >>"$T/envs"\necho "ygg \$*" >>"$T/calls"\npodman build -t made-up .\npodman image exists made-up\n' >"\$out"
chmod +x "\$out"
EOF2
cat >"$T/bin/go" <<EOF2
#!/usr/bin/env bash
env >>"$T/envs"
echo "go long=\${YGG_SMOKE_LONG:-} ygg=\${YGG_SMOKE_YGG##*/} \$*" >>"$T/calls"
# The names that the test would write, and then an end by a signal or a failure.
[ ! -e "$T/names" ] || cat "$T/names" >>"\$YGG_SMOKE_NAMES"
[ ! -e "$T/interrupt" ] || { kill -INT \$PPID; sleep 1; }
cat "$T/go-output"
exit "\$(cat "$T/go-code")"
EOF2
printf '#!/bin/sh\n' >"$T/bin/taskset"
# It lists what a file says is there, and takes off it what it is asked to remove.
cat >"$T/bin/podman" <<EOF2
#!/usr/bin/env bash
env >>"$T/envs"
echo "podman \$*" >>"$T/calls"
[ "\${1:-}" != --url ] || shift 2
touch "$T/engine"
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
told go-output '--- PASS: TestGatewaySmoke (1.00s)\n    --- PASS: TestGatewaySmoke/a_first_check (1.00s)\n    --- SKIP: TestGatewaySmoke/a_long_check (0.00s)\n'

smoke
check "without factory.yaml it is refused" test "$rc" = 2
printf 'sandbox:\n  engine: unix:///made/up.sock\n' >"$T/work/factory.yaml"
smoke
check "an odin without the test is refused" test "$rc" = 2
check "and it says which" has "has no TestGatewaySmoke"
: >"$T/yggdrasil/odin/internal/cli/gateway_smoke_e2e_test.go"
smoke
check "every check that ran passed: exit 0" test "$rc" = 0
check "a line for a pass" has "PASS a first check"
check "a line for a skip" has "SKIP a long check"
check "the last line" has "smoke-gateway: PASS"
check "ygg is built beside the installed one" inlog "--beside-path"
check "the sandbox images are built with that ygg" inlog "ygg sandbox build"
check "the test is run with that ygg" inlog "ygg=ygg test -tags sandbox"
check "the build's config has the budget caps that ygg wants" grep -q 'per_day' "$T"/work/smoke-gateway-*/build.yaml
check "and the roles that it wants" grep -q 'planner:' "$T"/work/smoke-gateway-*/build.yaml
check "an image build of the sandbox gets one CPU and 1 GB" inlog "podman build --memory 1g --memory-swap 1g --cpu-quota 100000 -t made-up ."
check "another engine call passes as it is" inlog "podman image exists made-up"
check "the test's own limit is under two hours without --long" inlog "-timeout 115m"
smoke --long
check "--long reaches the test" inlog "go long=1"
check "and the test gets the 40 minutes of that check more" inlog "-timeout 180m"
told go-code 1; told go-output '    --- PASS: TestGatewaySmoke/one (1s)\n    --- FAIL: TestGatewaySmoke/the_second (1s)\n    --- FAIL: TestGatewaySmoke/the_third (1s)\n'
smoke
check "a failed check: exit 1" test "$rc" = 1
check "the first reason" has "smoke-gateway: FAIL (the second)"
check "no PASS at the end" hasnt "smoke-gateway: PASS"
check "what is not shown is said, after a failure too" has "not shown: "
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
for how in a-failure an-interrupt; do
  left; : >"$T/calls"; told go-code 1
  [ "$how" != an-interrupt ] || touch "$T/interrupt"
  smoke
  rm -f "$T/interrupt"
  check "after $how, what the run made is gone, and nothing else" diff <(printf 'container made-by-another\nimage localhost/made-by-another:1\nnetwork podman\n') "$T/engine"
  check "after $how, nothing is said to be left" hasnt "smoke-gateway: left:"
done
left; touch "$T/stuck"
smoke
check "what cannot be removed is named" has "smoke-gateway: left: network ygg-gw-20261226-100000-abc123"
check "a container too" has "smoke-gateway: left: container oj-t015-0000aaaa-standin"
rm "$T/stuck" "$T/names"
exit $fail
