#!/usr/bin/env bash
# The proof of the credential gateway on a real engine with a made-up token (change credential-gateway-claude-code,
# T017). It costs no money: the provider is a stand-in that the check starts, and no real token is read or sent.
#   ygg-smoke-gateway.sh [--folder DIR] [--yggdrasil DIR] [--long]
# It builds a ygg from the umbrella's leaves beside the installed one (ygg-build.sh --beside-path), builds the sandbox
# images, and runs Odin's TestGatewaySmoke against that ygg. It prints PASS, FAIL or SKIP with its name for each
# check, then `smoke-gateway: PASS` or `smoke-gateway: FAIL (<first reason>)`. A check that was skipped is not a pass
# of it. --long also runs the check of a gateway that ends every four minutes, which takes 40 minutes.
# Needs: DIR/factory.yaml (it names the engine in sandbox.engine; never written), what ygg-engine.sh checks, go and
# taskset. Everything goes to a new folder DIR/smoke-gateway-<time>.*, which is kept: the ygg, the output (go-test.txt).
# Each container and each image build gets one CPU and 1 GB. The check of five minutes under load keeps one processor
# busy. The last lines say what the check does not show. Exit 0 every check passed, 1 one failed, 2 refused.
# Defaults: DIR as ygg-engine.sh. For tests: YGG_ENGINE_CHECK=0 skips ygg-engine.sh.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib/ygg-home.sh
. "$HERE/lib/ygg-home.sh"
# shellcheck source-path=SCRIPTDIR source=lib/ygg-leaf.sh
. "$HERE/lib/ygg-leaf.sh"
dir="" umbrella="$(ygg_default_umbrella "$HERE")" long=""
usage() { echo "usage: ygg-smoke-gateway.sh [--folder DIR] [--yggdrasil DIR] [--long]" >&2; exit 2; }
fail() { echo "smoke-gateway: $*" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --folder) [ $# -ge 2 ] || usage; dir="$2"; shift 2 ;;
    --yggdrasil) [ $# -ge 2 ] || usage; umbrella="$2"; shift 2 ;;
    --long) long=1; shift ;;
    *) usage ;;
  esac
done
dir="$(ygg_folder "$dir")" || exit 2
export PATH="$dir/dc/node_modules/.bin:$PATH"
if [ "${YGG_ENGINE_CHECK:-1}" = 1 ]; then
  engine_env="$("$HERE/ygg-engine.sh" env --folder "$dir")" || exit 2
  eval "$engine_env"
fi
dir="$(cd "$dir" 2>/dev/null && pwd)" || fail "no folder $dir (--folder)"
[ -f "$dir/factory.yaml" ] || fail "$dir/factory.yaml is missing; it names the engine (sandbox.engine)"
engine="$(sed -n 's/^[[:space:]]*engine:[[:space:]]*\([^[:space:]#]*\).*/\1/p' "$dir/factory.yaml" | head -n 1)"
case "$engine" in unix://*) ;; *) fail "sandbox.engine in $dir/factory.yaml is '${engine:-missing}'; it must be a unix:// URL" ;; esac
for tool in go git taskset; do command -v "$tool" >/dev/null 2>&1 || fail "$tool is not installed"; done
umbrella="$(cd "$umbrella" 2>/dev/null && pwd)" || fail "no folder $umbrella (--yggdrasil)"
odin="$(ygg_leaf "$umbrella" odin)"
[ -f "$odin/internal/cli/gateway_smoke_e2e_test.go" ] || fail "$odin has no TestGatewaySmoke (--yggdrasil)"

work="$(mktemp -d "$dir/smoke-gateway-$(date +%Y%m%d-%H%M%S).XXXX")"
chmod 755 "$work"
echo "smoke-gateway: made $work"
mkdir -p "$work/tree" "$work/project" "$work/realm"
"$HERE/ygg-build.sh" --yggdrasil "$umbrella" --out "$work/ygg" --beside-path || fail "ygg was not built"
# The images that the checks need: the factory's, and the stack of the checks that work in a leaf.
stack="docker.io/library/golang:1.26.7-bookworm@sha256:e8c859f5632dcfde7b32d2012b4351728f6437930887c2f6a91ea242459e5514"
printf 'name: smoke\nversion: 0.1.0\ngraph: graph.yaml\nsandbox:\n  stack: %s\n' "$stack" >"$work/realm/pack.yaml"
printf 'name: smoke\nversion: 1.0.0\nschema: 2\nnodes:\n  - { id: a, kind: agent, role: planner, prompt: p.md, scratch: true, input: [rejection], output: ygg.implement/v1 }\n' >"$work/realm/graph.yaml"
echo "Nothing." >"$work/realm/p.md"
# No session runs with this config; ygg wants a role and the caps all the same.
printf 'mode: unattended\nroles:\n  planner: { agent: claude-code, model: sonnet }\nbudget:\n  per_run: { tokens: 1, turns: 1 }\n  per_day: { tokens: 1, turns: 1 }\nsandbox:\n  engine: %s\n' "$engine" >"$work/build.yaml"
# `ygg sandbox build` sets no limit on an image build, so a podman of the check's own gives it one.
mkdir -p "$work/bin"
podman="$(command -v podman)" || fail "podman is not installed"
# shellcheck disable=SC2016 # the $ are the wrapper's own
printf '#!/usr/bin/env bash\nif [ "${1:-}" = build ]; then shift; exec %q build --memory 1g --memory-swap 1g --cpu-quota 100000 "$@"; fi\nexec %q "$@"\n' \
  "$podman" "$podman" >"$work/bin/podman"
chmod 755 "$work/bin/podman"
PATH="$work/bin:$PATH" "$work/ygg" sandbox build --project "$work/project" --config "$work/build.yaml" --realm "$work/realm" || fail "the sandbox images were not built"

# The check of a gateway that ends every four minutes takes 40 minutes more.
timeout=115m
[ -z "$long" ] || timeout=180m
code=0
(cd "$odin" && YGG_SANDBOX_ENGINE="$engine" YGG_SANDBOX_TREE="$work/tree" YGG_SMOKE_YGG="$work/ygg" YGG_SMOKE_LONG="$long" \
  go test -tags sandbox -run '^TestGatewaySmoke$' -count=1 -v -timeout "$timeout" ./internal/cli) >"$work/go-test.txt" 2>&1 || code=$?

# One line for each check: a subtest of TestGatewaySmoke, or of its group.
lines="$(sed -n 's/^ *--- \(PASS\|FAIL\|SKIP\): TestGatewaySmoke\/\([^ ]*\) .*/\1 \2/p' "$work/go-test.txt" | tr '_' ' ')"
[ -z "$lines" ] || printf '%s\n' "$lines"
first="$(printf '%s\n' "$lines" | sed -n 's/^FAIL //p' | head -n 1)"
if [ -z "$first" ] && [ "$code" != 0 ]; then first="go test ended with $code and named no check; see $work/go-test.txt"; fi
if [ -z "$first" ] && ! grep -q '^PASS ' <<<"$lines"; then first="no check ran; see $work/go-test.txt"; fi
echo "not shown: the gateway container's own /proc, which is not read"
echo "not shown: two sessions with a shell at once in one run (a fanout with parallel above 1)"
echo "not shown: an answer of the provider that repeats the token, which the gateway would pass on unchanged"
if [ -n "$first" ]; then
  echo "smoke-gateway: FAIL ($first)"
  exit 1
fi
echo "smoke-gateway: PASS"
