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
export YGG_ENGINE_CHECK=0 FAKE_CALLS="$T/calls"
: >"$T/calls"

mkdir -p "$T/tree/scripts/lib" "$T/bin" "$T/work" "$T/yggdrasil/odin/internal/cli"
cp "$S/ygg-smoke-gateway.sh" "$T/tree/scripts/"
cp "$S/lib/ygg-leaf.sh" "$S/lib/ygg-home.sh" "$T/tree/scripts/lib/"
cat >"$T/tree/scripts/ygg-build.sh" <<'EOF2'
#!/usr/bin/env bash
echo "build $*" >>"$FAKE_CALLS"
[ "${FAKE_BUILD_FAIL:-}" != 1 ] || exit 2
while [ $# -gt 0 ]; do [ "$1" != --out ] || out="$2"; shift; done
printf '#!/bin/sh\necho "ygg $*" >>"$FAKE_CALLS"\npodman build -t made-up .\npodman image exists made-up\n' >"$out"
chmod +x "$out"
EOF2
cat >"$T/bin/go" <<'EOF2'
#!/usr/bin/env bash
echo "go long=${YGG_SMOKE_LONG:-} ygg=${YGG_SMOKE_YGG##*/} $*" >>"$FAKE_CALLS"
printf '%b' "$FAKE_GO_OUTPUT"
exit "${FAKE_GO_CODE:-0}"
EOF2
printf '#!/bin/sh\n' >"$T/bin/taskset"
printf '#!/bin/sh\necho "podman $*" >>"$FAKE_CALLS"\n' >"$T/bin/podman"
chmod +x "$T/bin/podman"
chmod +x "$T/tree/scripts/ygg-build.sh" "$T/bin/go" "$T/bin/taskset"
export PATH="$T/bin:$PATH"
SCRIPT="$T/tree/scripts/ygg-smoke-gateway.sh"
smoke() { run "$SCRIPT" --folder "$T/work" --yggdrasil "$T/yggdrasil" "$@"; }
export FAKE_GO_OUTPUT='--- PASS: TestGatewaySmoke (1.00s)\n    --- PASS: TestGatewaySmoke/a_first_check (1.00s)\n    --- SKIP: TestGatewaySmoke/a_long_check (0.00s)\n'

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
FAKE_GO_CODE=1 FAKE_GO_OUTPUT='    --- PASS: TestGatewaySmoke/one (1s)\n    --- FAIL: TestGatewaySmoke/the_second (1s)\n    --- FAIL: TestGatewaySmoke/the_third (1s)\n' smoke
check "a failed check: exit 1" test "$rc" = 1
check "the first reason" has "smoke-gateway: FAIL (the second)"
check "no PASS at the end" hasnt "smoke-gateway: PASS"
check "what is not shown is said, after a failure too" has "not shown: "
FAKE_GO_CODE=1 FAKE_GO_OUTPUT='build failed\n' smoke
check "a test that did not build fails" has "smoke-gateway: FAIL (go test ended with 1"
FAKE_GO_OUTPUT='ok\n' smoke
check "no check that ran is no pass" has "smoke-gateway: FAIL (no check ran"
FAKE_BUILD_FAIL=1 smoke
check "no ygg: refused" test "$rc" = 2
exit $fail
