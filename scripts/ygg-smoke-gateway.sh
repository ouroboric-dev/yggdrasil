#!/usr/bin/env bash
# The proof of the credential gateway on a real engine with a made-up token (change credential-gateway-claude-code,
# T017). It costs no money: the provider is a stand-in that the check starts, and no real token is read or sent.
#   ygg-smoke-gateway.sh [--folder DIR] [--yggdrasil DIR] [--long | --nested]
# It builds a ygg from the umbrella's leaves beside the installed one (ygg-build.sh --beside-path), builds the sandbox
# images, and runs Odin's TestGatewaySmoke against that ygg. It prints PASS, FAIL or SKIP with its name for each
# check, then `smoke-gateway: PASS` or `smoke-gateway: FAIL (<first reason>)`. A check that was skipped is not a pass
# of it. Each check of testdata/gateway/smoke-checks.txt has to pass; without --long the one of 40 minutes may be skipped.
# A new check of Odin goes on that list. --long also runs the check of a gateway that ends every four minutes, which takes 40 minutes.
# With --long, all 26 checks took 1 h 56 min on 2027-01-01. Without it, about 1 h 15 min by reckoning.
# --nested runs one check alone, in minutes: in a company that lists a shop, a project with repositories of its own, a
# session works in the shop's app, ygg is killed and the run is resumed, with two reviewers of the app. It shows that the
# token is nowhere that the check looks, that each session gets its answers through the gateway, that the work comes to the
# app's repository alone, and that no container and no network of the run is left. The run of every check has it too.
# Needs: DIR/factory.yaml (it names the engine in sandbox.engine; never written), what ygg-engine.sh checks, go and
# taskset. Everything goes to a new folder DIR/smoke-gateway-<time>.*, which is kept: the ygg, the output (go-test.txt).
# Its programs get an environment of the script's own, with no variable of the person's but those that find tools and
# folders. What an interrupted or failed run leaves is removed by the run's own names, and what stays is named.
# Each container and each image build gets one CPU and 1 GB. The check of five minutes under load keeps one processor
# busy. The last lines say what the check does not show. Exit 0 every check passed, 1 one failed or what the run made
# is not shown to be gone, 2 refused, 129, 130 or 143 stopped by a signal: the first signal ends the test and cleans up,
# a second INT or TERM ends the script, a HUP never does, though it counts as the first: a HUP and then one INT ends
# the script at once. Each engine call of the cleanup has YGG_SMOKE_CALL_LIMIT seconds (60). YGG_SMOKE_END_LIMIT (600)
# is what the test has to end after a signal, what its other processes have to end after it, and what the cleanup has
# in all. Both are whole numbers above 0. A program in a process group of its own, such as a tool that ygg or the test
# started that way, does not hear the signal that the script passes on.
# Defaults: DIR as ygg-engine.sh. For tests: YGG_ENGINE_CHECK=0 skips ygg-engine.sh.
set -euo pipefail
# No program that the script starts gets the person's environment, which may hold credentials: the checks read the
# environment of each. The script starts itself again with these names alone. No name on the list holds a credential;
# HOME, YGG_HOME and XDG_RUNTIME_DIR lead to folders that can hold one, and the script opens none there.
if [ "${1:-}" != --own-environment ]; then
  keep=()
  for name in PATH HOME LANG TMPDIR XDG_RUNTIME_DIR XDG_CACHE_HOME GOPATH GOCACHE GOMODCACHE GOTOOLCHAIN GOMAXPROCS \
    YGG_HOME YGG_FOLDER YGG_ENGINE_CHECK YGG_CLI_VERSION YGG_ENGINE_TIMEOUT YGG_SMOKE_CALL_LIMIT YGG_SMOKE_END_LIMIT; do
    [ -z "${!name+set}" ] || keep+=("$name=${!name}")
  done
  exec env -i "${keep[@]}" bash "${BASH_SOURCE[0]}" --own-environment "$@"
fi
shift
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib/ygg-home.sh
. "$HERE/lib/ygg-home.sh"
# shellcheck source-path=SCRIPTDIR source=lib/ygg-leaf.sh
. "$HERE/lib/ygg-leaf.sh"
dir="" umbrella="$(ygg_default_umbrella "$HERE")" long="" only=""
nested="a session in a repository of a project below, with reviewers, a kill and a resume"
usage() { echo "usage: ygg-smoke-gateway.sh [--folder DIR] [--yggdrasil DIR] [--long | --nested]" >&2; exit 2; }
fail() { echo "smoke-gateway: $*" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --folder) [ $# -ge 2 ] || usage; dir="$2"; shift 2 ;;
    --yggdrasil) [ $# -ge 2 ] || usage; umbrella="$2"; shift 2 ;;
    --long) long=1; shift ;;
    --nested) only="$nested"; shift ;;
    *) usage ;;
  esac
done
[ -z "$long" ] || [ -z "$only" ] || usage
call_limit="${YGG_SMOKE_CALL_LIMIT:-60}" end_limit="${YGG_SMOKE_END_LIMIT:-600}"
for limit in "$call_limit" "$end_limit"; do
  case "$limit" in
    '' | *[!0-9]* | 0*) fail "YGG_SMOKE_CALL_LIMIT and YGG_SMOKE_END_LIMIT are whole numbers of seconds above 0, not '$limit'" ;;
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
# An older odin does not know YGG_SMOKE_ONLY, and would run every check.
[ -z "$only" ] || grep -q -F "{\"$only\"," "$odin/internal/cli/gateway_smoke_e2e_test.go" || fail "$odin has no check \"$only\" (--yggdrasil)"

work="$(mktemp -d "$dir/smoke-gateway-$(date +%Y%m%d-%H%M%S).XXXX")"
chmod 755 "$work"
echo "smoke-gateway: made $work"
mkdir -p "$work/tree" "$work/project" "$work/realm"
# The test writes here what its containers, images and networks are named by. What it leaves, after an interrupt or a
# failure, goes by these names alone. What cannot be removed is named, and so is what could not be looked at.
: >"$work/names"
# Signals are counted. The first ends the test, or lets a cleanup go on; a second INT or TERM ends the script. A HUP
# comes twice from a terminal that closes, so it never ends it; it is counted, so one INT or TERM after it ends it.
signals=0 status=0 tests="" call="" hung="" cleaned="" unclean="" unchecked="" deadline=""
signalled() {
  signals=$((signals + 1)); status="$1"
  if [ "$1" != 129 ] && [ "$signals" -ge 2 ]; then
    [ -z "$call" ] || kill -TERM "$call" 2>/dev/null || true
    [ -z "$tests" ] || kill -KILL -- "-$tests" 2>/dev/null || true
    say_unchecked
    cleaned=1 unclean=1
    exit "$status"
  fi
  # cmd/go and the test both end by themselves on an interrupt, and the test then runs its cleanups.
  [ -z "$tests" ] || kill -INT -- "-$tests" 2>/dev/null || true
  echo "smoke-gateway: stopping; another signal ends at once" >&2 || true
}
named() { # the names of the file that have the form of the test's own
  grep -x -E 'prefix oj-t015-[0-9a-f]+|run [0-9]{8}-[0-9]{6}-[0-9a-f]+' "$work/names" | sort -u
}
say_unchecked() { # every name of the file, for a script that ends before it has looked
  [ -n "$cleaned" ] || [ -n "$unchecked" ] || named | sed 's/^/smoke-gateway: could not be checked: /' || true
}
# One call of the engine, its output in $work/call.out. It has a limit, and a signal is heard while it runs. After a
# call that ran out of time no other is made: the engine does not answer.
engine_call() {
  local rc=0 limit="$call_limit"
  if [ -n "$deadline" ]; then
    [ $((deadline - SECONDS)) -ge "$limit" ] || limit=$((deadline - SECONDS))
    [ "$limit" -gt 0 ] || hung=1
  fi
  [ -z "$hung" ] || return 124
  timeout -k 5 "$limit" podman --url "$engine" "$@" >"$work/call.out" 2>/dev/null &
  call=$!
  while kill -0 "$call" 2>/dev/null; do wait "$call" || true; done
  wait "$call" || rc=$?
  call=""
  case "$rc" in 124 | 137) hung=1 ;; esac
  return "$rc"
}
# listed KIND NAME: what the engine holds of it, into $work/listed, a line "kind name" each. It fails when a list does.
listed() {
  : >"$work/listed"
  case "$1" in
    prefix)
      engine_call ps -a --format '{{.Names}}' --filter "name=^$2" || return 1
      sed 's/^/container /' "$work/call.out" >>"$work/listed"
      engine_call images --format '{{.Repository}}:{{.Tag}}' || return 1
      grep "^localhost/$2" "$work/call.out" | sed 's/^/image /' >>"$work/listed" || true ;;
    run)
      for label in dev.ouroboric.ygg.gateway dev.ouroboric.ygg.run; do
        engine_call ps -a --format '{{.Names}}' --filter "label=$label=$2" || return 1
        sed 's/^/container /' "$work/call.out" >>"$work/listed"
      done
      engine_call network ls --format '{{.Name}}' || return 1
      grep -e "^ygg-gw-$2\$" -e "^ygg${2//-/}.*_default\$" "$work/call.out" | sed 's/^/network /' >>"$work/listed" || true ;;
  esac
}
cleanup() {
  [ -z "$cleaned" ] || return 0
  local kind name what thing want
  deadline=$((SECONDS + end_limit))
  named >"$work/named" || true
  # Containers first: an image or a network that one holds is not removed.
  for want in container image network; do
    while read -r kind name <&3; do
      listed "$kind" "$name" || continue
      while read -r what thing <&4; do
        [ "$what" = "$want" ] || continue
        case "$what" in
          container) engine_call rm -f -i -t 0 --depend "$thing" || true ;;
          image) engine_call rmi "$thing" || true ;;
          network) engine_call network rm "$thing" || true ;;
        esac
      done 4< <(cat "$work/listed")
    done 3<"$work/named"
  done
  while read -r kind name <&3; do
    if ! listed "$kind" "$name"; then
      echo "smoke-gateway: could not be checked: $kind $name"
      unclean=1 unchecked=1
    elif [ -s "$work/listed" ]; then
      sed 's/^/smoke-gateway: left: /' "$work/listed"
      unclean=1
    fi
  done 3<"$work/named"
  cleaned=1
}
finish() {
  local rc=$?
  set +e
  cleanup
  [ -z "$unclean" ] || [ "$rc" != 0 ] || rc=1
  exit "$rc"
}
trap '' PIPE
trap finish EXIT
trap 'signalled 130' INT
trap 'signalled 143' TERM
trap 'signalled 129' HUP
# A signal ends the step that runs, and no next one starts.
stopped() { [ "$signals" = 0 ] || exit "$status"; }
"$HERE/ygg-build.sh" --yggdrasil "$umbrella" --out "$work/ygg" --beside-path || { stopped; fail "ygg was not built"; }
stopped
# The images that the checks need: the factory's, and the stack of the checks that work in a leaf.
stack="docker.io/library/golang:1.26.7-bookworm@sha256:e8c859f5632dcfde7b32d2012b4351728f6437930887c2f6a91ea242459e5514"
printf 'name: smoke\nversion: 0.1.0\ngraph: graph.yaml\nsandbox:\n  stack: %s\n' "$stack" >"$work/realm/pack.yaml"
printf 'name: smoke\nversion: 1.0.0\nschema: 2\nnodes:\n  - { id: a, kind: agent, role: planner, prompt: p.md, scratch: true, input: [rejection], output: ygg.implement/v1 }\n' >"$work/realm/graph.yaml"
echo "Nothing." >"$work/realm/p.md"
# No session runs with this config; ygg wants a role and the caps all the same.
printf 'mode: unattended\nendpoints:\n  claude: {}\nroles:\n  planner: { agent: claude-code, model: sonnet }\nbudget:\n  per_run: { tokens: 1, turns: 1 }\n  per_day: { tokens: 1, turns: 1 }\nsandbox:\n  engine: %s\n' "$engine" >"$work/build.yaml"
# `ygg sandbox build` sets no limit on an image build, so a podman of the check's own gives it one.
mkdir -p "$work/bin"
podman="$(command -v podman)" || fail "podman is not installed"
# shellcheck disable=SC2016 # the $ are the wrapper's own
printf '#!/usr/bin/env bash\nif [ "${1:-}" = build ]; then shift; exec %q build --memory 1g --memory-swap 1g --cpu-quota 100000 "$@"; fi\nexec %q "$@"\n' \
  "$podman" "$podman" >"$work/bin/podman"
chmod 755 "$work/bin/podman"
PATH="$work/bin:$PATH" "$work/ygg" sandbox build --project "$work/project" --config "$work/build.yaml" --realm "$work/realm" || { stopped; fail "the sandbox images were not built"; }

# The check of a gateway that ends every four minutes takes 40 minutes more.
timeout=115m
[ -z "$long" ] || timeout=180m
[ -z "$only" ] || timeout=25m
stopped
# The test runs in a process group of its own, so that a signal reaches the test binary and not cmd/go alone, and the
# script hears one while it waits. Nothing is cleaned up before the group has ended.
set -m
(cd "$odin" && YGG_SANDBOX_ENGINE="$engine" YGG_SANDBOX_TREE="$work/tree" YGG_SMOKE_YGG="$work/ygg" YGG_SMOKE_LONG="$long" YGG_SMOKE_ONLY="$only" YGG_SMOKE_NAMES="$work/names" \
  exec go test -tags sandbox -run '^TestGatewaySmoke$' -count=1 -v -timeout "$timeout" ./internal/cli) </dev/null >"$work/go-test.txt" 2>&1 &
tests=$!
set +m
code=0 since="" after=""
while kill -0 -- "-$tests" 2>/dev/null; do
  if [ "$signals" -gt 0 ]; then
    since="${since:-$SECONDS}"
    [ $((SECONDS - since)) -lt "$end_limit" ] || kill -KILL -- "-$tests" 2>/dev/null || true
  fi
  # go test has ended, and its group has not: what it left has the same limit, and is named.
  if ! kill -0 "$tests" 2>/dev/null; then
    after="${after:-$SECONDS}"
    if [ $((SECONDS - after)) -ge "$end_limit" ]; then
      left="$(ps -e -o pgid=,pid=,comm= | awk -v group="$tests" '$1 == group { print "process " $2 " (" $3 ")" }')" || true
      if [ -n "$left" ]; then
        printf '%s\n' "$left" | sed 's/^/smoke-gateway: left: /'
        unclean=1
      fi
      kill -KILL -- "-$tests" 2>/dev/null || true
      break
    fi
  fi
  sleep 0.2 || true
done
wait "$tests" || code=$?
tests=""
# The cleanup comes before the report: what it cannot remove or see fails the run.
cleanup
stopped

# One line for each check: a subtest of TestGatewaySmoke, or of its group.
lines="$(sed -n 's/^ *--- \(PASS\|FAIL\|SKIP\): TestGatewaySmoke\/\([^ ]*\) .*/\1 \2/p' "$work/go-test.txt" | tr '_' ' ')"
[ -z "$lines" ] || printf '%s\n' "$lines"
first="$(printf '%s\n' "$lines" | sed -n 's/^FAIL //p' | head -n 1)"
if [ -z "$first" ] && [ "$code" != 0 ]; then first="go test ended with $code and named no check; see $work/go-test.txt"; fi
if [ -z "$first" ] && ! grep -q '^PASS ' <<<"$lines"; then first="no check ran; see $work/go-test.txt"; fi
# Every check that there is has to have run.
there="$(sed -n 's/^smoke-gateway-checks: \([0-9]\+\)$/\1/p' "$work/go-test.txt" | head -n 1)"
# A check is a subtest of TestGatewaySmoke itself, which go test indents by four spaces; what is indented further is a
# part of one.
passed="$(grep -c '^    --- PASS: TestGatewaySmoke/' "$work/go-test.txt")" || true
skipped="$(grep -c '^    --- SKIP: TestGatewaySmoke/' "$work/go-test.txt")" || true
# Each check of the list has to pass, by its name: the number of checks is Odin's own, and says nothing of one that Odin
# no longer has. The one of 40 minutes alone may be skipped, and only without --long.
list="$HERE/testdata/gateway/smoke-checks.txt"
slow="a gateway that ends every four minutes stops the run at the tenth end"
result() { grep -q -F "    --- $1: TestGatewaySmoke/${2// /_} (" <(grep '^    ---' "$work/go-test.txt"); }
if [ -z "$first" ] && [ -z "$only" ]; then
  while read -r name; do
    result PASS "$name" && continue
    [ -z "$long" ] && [ "$name" = "$slow" ] && result SKIP "$name" && continue
    first="did not pass: $name"
    break
  done < <(grep -v '^#' "$list")
fi
sed -n 's/^    --- [A-Z]*: TestGatewaySmoke\/\([^ ]*\) .*/\1/p' "$work/go-test.txt" | tr '_' ' ' | grep -v -x -F -f "$list" |
  sed 's,^,smoke-gateway: not in testdata/gateway/smoke-checks.txt: ,' || true
if [ -z "$first" ]; then
  if [ -z "$there" ]; then
    first="the test did not say how many checks there are; see $work/go-test.txt"
  elif [ $((passed + skipped)) != "$there" ]; then
    first="$((passed + skipped)) of $there checks ran; see $work/go-test.txt"
  fi
fi
if [ -z "$first" ] && [ -n "$unclean" ]; then first="what the run made is not shown to be gone"; fi
# What no line shows. The task T017 of the change holds the same list.
sed 's/^/not shown: /' <<'EOF'
the gateway container's own /proc, which is not read
two sessions with a shell at once in one run (a fanout with parallel above 1)
an answer of the provider that repeats the token, which the gateway would pass on unchanged
a link that a session leaves where ygg reads on the host
a service with the gateway's name
in a repository of a project below: a sandbox with services of its realm beside the gateway
one run with sessions in repositories of two projects
a gateway network that is not internal, has IPv6 or holds another container
a lock signal that cannot be read on btrfs
a program that crashes before its first request
the file systems of the firewall's and the gateway's containers
the engine's own processes and storage
the token in hex, in the escapes of a URL or of JSON, in a compressed file or in two parts, which no search knows
EOF
[ -z "$only" ] || echo "not shown: with --nested, what the other checks show, such as that the gateway refuses what a role was not given"
if [ -n "$first" ]; then
  echo "smoke-gateway: FAIL ($first)"
  exit 1
fi
# The commits that the run was built from: the umbrella's, and each leaf's as ygg-build.sh wrote them.
commits="$({ echo "umbrella: $(git -C "$umbrella" rev-parse --short=12 HEAD 2>/dev/null || echo unknown)"
  grep -v -E '^(format|built|umbrella|sha256):' "$work/ygg.build.txt"; } | sed 's/: / /' | paste -s -d ',' | sed 's/,/, /g')"
note=""
[ "$skipped" = 0 ] || note=", $skipped skipped"
[ -z "$only" ] || note="$note, with --nested, so that check alone"
echo "smoke-gateway: PASS ($passed of $there checks$note; $commits)"
