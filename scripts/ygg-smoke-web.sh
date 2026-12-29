#!/usr/bin/env bash
# The web-only smoke (B-566; change 2026-12-23-web-only-product): the library graph voluspa/software-web on a new
# project, with SCRIPTED agents on a real container engine. No model, no credentials, no money.
#   ygg-smoke-web.sh [--folder DIR] [--yggdrasil DIR] [--library DIR] [--no-build] [--any-ygg]
# The product (testdata/smoke-web) is a home page that reads the stories of an outside API, and an About page. The smoke
# checks that
#   - the run ends done;
#   - the product is one leaf, repos/web, that consumes nothing;
#   - the web leaf holds the outside contract and the service's address;
#   - no sandbox of the run started a database or a store;
#   - the product's compose file has one service (the dev container's aside), and `make up` starts it;
#   - / and /about answer with their heading and text to a request that runs no script;
#   - the built app reads the outside API through its own server;
#   - voluspa/redesign then takes the product to its plan approval point, with no leaf added.
# For the last, a copy of the product gets a compose.override.yaml with a stand-in for the service, and API_URL names
# it. What the sessions say is scripted, so this proves the graph and the engine, not the prompts; that a brief that
# asks for accounts stops at the spec is the prompt's part and is not checked. Needs what ygg-smoke-content.sh needs
# (DIR/factory.yaml for sandbox.engine, ygg-engine.sh's checks, jq and git), and make, curl, python3 and Docker
# Compose. --yggdrasil holds odin, voluspa, jormungandr and the realms (default: this checkout); --library replaces
# only voluspa. Everything goes to a new folder DIR/smoke-web-<time>.*, which is kept; the product is stopped and its
# volumes removed when the script ends. Exit 0 PASS, 1 a check failed, 2 refused before any run. For tests: YGG_CMD
# (how ygg runs) and YGG_ENGINE_CHECK=0.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib/ygg-home.sh
. "$HERE/lib/ygg-home.sh"
# shellcheck source-path=SCRIPTDIR source=ygg-build-facts.sh
. "$HERE/ygg-build-facts.sh"
# shellcheck source-path=SCRIPTDIR source=lib/ygg-leaf.sh
. "$HERE/lib/ygg-leaf.sh"
# shellcheck source-path=SCRIPTDIR source=lib/smoke-seen.sh
. "$HERE/lib/smoke-seen.sh"
# shellcheck source-path=SCRIPTDIR source=lib/ygg-config.sh
. "$HERE/lib/ygg-config.sh"
dir="" umbrella="$(ygg_default_umbrella "$HERE")" library="" build=1 any_ygg=0
usage() { echo "usage: ygg-smoke-web.sh [--folder DIR] [--yggdrasil DIR] [--library DIR] [--no-build] [--any-ygg]" >&2; exit 2; }
fail() { echo "smoke-web: $*" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --folder) [ $# -ge 2 ] || usage; dir="$2"; shift 2 ;;
    --yggdrasil) [ $# -ge 2 ] || usage; umbrella="$2"; shift 2 ;;
    --library) [ $# -ge 2 ] || usage; library="$2"; shift 2 ;;
    --no-build) build=0; shift ;;
    --any-ygg) any_ygg=1; shift ;;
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
for tool in jq git make curl python3; do command -v "$tool" >/dev/null 2>&1 || fail "$tool is not installed"; done
umbrella="$(cd "$umbrella" 2>/dev/null && pwd)" || fail "no folder $umbrella (--yggdrasil)"
odin="$(ygg_leaf "$umbrella" odin)" midgard="$(ygg_leaf "$umbrella" midgard-react)" jormungandr="$(ygg_leaf "$umbrella" jormungandr)"
realms_dir="$(dirname "$midgard")"
voluspa="$(ygg_leaf "$umbrella" voluspa)"
[ -z "$library" ] || voluspa="$(cd "$library" 2>/dev/null && pwd)" || fail "no folder $library (--library)"
[ -f "$voluspa/library.yaml" ] && [ -f "$voluspa/graphs/software-web/graph.yaml" ] && [ -f "$voluspa/graphs/redesign/graph.yaml" ] ||
  fail "$voluspa holds no library.yaml and the graphs software-web and redesign (--library, or the umbrella's voluspa)"
kit="$odin/testdata/smoke-content" answers="$HERE/testdata/smoke-web"
for f in "$kit/factory.example.yaml" "$answers/brief.md" "$answers/script.yaml" \
  "$answers/redesign-brief.md" "$answers/redesign.yaml" "$midgard/testdata/design-input/tokens.css"; do
  [ -f "$f" ] || fail "$f is missing (--yggdrasil)"
done
ygg_guard smoke-web "$odin" "$any_ygg" 0 "${YGG_CMD:-}" || exit 2
ygg="${YGG_CMD:-ygg}"
case "$umbrella$dir$engine$voluspa$answers" in *[\&\|\\\']*) fail "a folder or the engine holds one of ' & | \\" ;; esac

work="$(mktemp -d "$dir/smoke-web-$(date +%Y%m%d-%H%M%S).XXXX")"
chmod 755 "$work"
echo "smoke-web: made $work"
mkdir -p "$work/state"
export XDG_STATE_HOME="$work/state"
p="$work/project" cfg="$work/factory.yaml"
# The content kit's example with this machine's folders and this smoke's script.
sed -e "s|/home/OPERATOR/yggdrasil/engine/odin|$odin|g" -e "s|/home/OPERATOR/yggdrasil/odin|$odin|g" \
  -e "s|/home/OPERATOR/yggdrasil/libraries/voluspa|$voluspa|g" -e "s|/home/OPERATOR/yggdrasil/voluspa|$voluspa|g" \
  -e "s|/home/OPERATOR/yggdrasil/engine/jormungandr|$jormungandr|g" -e "s|/home/OPERATOR/yggdrasil/jormungandr|$jormungandr|g" \
  -e "s|/home/OPERATOR/yggdrasil/realms|$realms_dir|g" -e "s|/home/OPERATOR/yggdrasil|$umbrella|g" -e "s|/home/OPERATOR/ygg|$dir|g" \
  -e "s|^\([[:space:]]*engine:\)[[:space:]]*unix://[^[:space:]#,}]*|\1 $engine|" -e "s|script: $kit/script\.yaml|script: $answers/script.yaml|g" "$kit/factory.example.yaml" >"$cfg"
ygg_strip_mounts "$cfg"
# The redesign's config: its own scripted answers; step-by-step refuses a gate set to auto, so the kit's gates: go.
cfg2="$work/factory-redesign.yaml"
sed -e "s|script: $answers/script\.yaml|script: $answers/redesign.yaml|g" -e 's|^mode:.*|mode: step-by-step|' \
  -e '/^gates:/,/^[^[:space:]]/{/^gates:/d;/^[[:space:]]/d;}' "$cfg" >"$cfg2"

mkdir -p "$p"
git -C "$p" init -q -b main
printf 'root: true\nowner: example-studio\nvisibility: private\n' >"$p/umbrella.yaml"
git -C "$p" add umbrella.yaml
git -C "$p" -c user.name=ygg -c user.email=ygg@example.invalid commit -q -m "the project of Example Studio"

results=() reasons=()
verdict() { # verdict RC DESCRIPTION: PASS when RC is 0
  local line="PASS  $2"
  [ "$1" -eq 0 ] || { line="FAIL  $2"; reasons+=("$2"); }
  echo "$line"
  results+=("$line")
}
finish() {
  echo
  echo "smoke-web: the folder is $work"
  printf '%s\n' "${results[@]}" >"$work/report.txt"
  if [ "${#reasons[@]}" -ne 0 ]; then echo "smoke-web: FAIL (${reasons[0]})"; exit 1; fi
  echo "smoke-web: PASS"
  exit 0
}

if [ "$build" -eq 1 ]; then
  echo "smoke-web: building the sandbox images (a built stack is skipped)"
  eval "$ygg sandbox build --config '$cfg' --all" || { verdict 1 "the sandbox build ran"; finish; }
fi

runs() { find "$p/.factory/runs" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort || true; }
R="" rc=0
ygg_run() { # ygg_run LOG CONFIG GRAPH [ARGS]: one `ygg run` in the project; sets R to its new run folder and rc
  local log="$1" config="$2" graph="$3" before
  shift 3
  before="$(runs)"
  set +e
  eval "$ygg run --project '$p' --config '$config' --graph '$graph' $* --disposable-clone" </dev/null 2>&1 | tee "$work/$log"
  rc="${PIPESTATUS[0]}"
  set -e
  R="$(comm -13 <(printf '%s\n' "$before") <(runs) | grep . | tail -n 1 || true)"
}
# approve_stops LOG PATTERN: approves, with no note, as the operator would, each approval point the run R stops at whose
# name matches the pattern. Any other stop ends the loop.
approve_stops() {
  local gate n=0
  while [ "$rc" -eq 3 ] && [ -n "$R" ] && [ "$n" -lt 10 ]; do
    gate="$(sed -n 's/^Run [^ ]* stopped at approval point \([a-z0-9.-]*\)\..*/\1/p' "$work/$1" | tail -n 1)"
    [[ -n "$gate" && "$gate" =~ $2 ]] || break
    echo "smoke-web: approving $gate"
    set +e
    eval "$ygg run approve '${R##*/}' '$gate' $(seen_flag "${R##*/}" "$gate" "$work/$1") --project '$p'" </dev/null 2>&1 | tee -a "$work/$1"
    rc="${PIPESTATUS[0]}"
    set -e
    n=$((n + 1))
  done
}

ygg_run run.txt "$cfg" voluspa/software-web "--brief '$answers/brief.md' --design '$midgard/testdata/design-input'"
approve_stops run.txt '-contract-gate$' # a task that changes its API contract stops for a person
[ "$rc" -eq 0 ] && [ -d "$p/repos/web" ] && ok=0 || ok=1
verdict "$ok" "the run ended done, with a web leaf (exit $rc; $work/run.txt)"
[ "$ok" -eq 0 ] || finish

leaves="$(grep -o 'repos/[a-z0-9-]*' "$p/umbrella.yaml" | sort -u | paste -s -d ' ' || true)"
[ "$leaves" = repos/web ] && ! grep -q 'consumes: *\[ *[a-z]' "$p/umbrella.yaml" && ok=0 || ok=1
verdict "$ok" "the product is one leaf, repos/web, that consumes nothing (leaves: ${leaves:-none})"
git -C "$p/repos/web" cat-file -e HEAD:contracts/api.openapi.yaml 2>/dev/null &&
  git -C "$p/repos/web" cat-file -e HEAD:outside-api.url 2>/dev/null && ok=0 || ok=1
verdict "$ok" "the web leaf holds the outside contract and the service's address"
mapfile -t boxes < <(find "$R/sandbox" -name compose.yaml 2>/dev/null)
[ "${#boxes[@]}" -gt 0 ] && ! grep -q -E '^ +(postgres|s3):[[:space:]]*$' "${boxes[@]}" && ok=0 || ok=1
verdict "$ok" "no sandbox of the run started a database or a store ($R/sandbox)"
# services FILE prints the names under services:, the dev container's aside.
services() { sed -n '/^services:/,/^[^[:space:]#]/{s/^  \([A-Za-z0-9_-]*\):[[:space:]]*$/\1/p;}' "$1" | grep -v -x work | paste -s -d ' ' || true; }
found="$(services "$p/compose.yaml")"
[ "$found" = web ] && ok=0 || ok=1
verdict "$ok" "the product's compose file has one service, web (services: ${found:-none})"

# A copy of the product is started, so the project keeps no override.
up="$work/up"
cp -a "$p" "$up"
cat >"$up/compose.override.yaml" <<'OVERRIDE'
services:
  web:
    environment:
      API_URL: "http://stories:8000"
  stories:
    build: { context: "repos/web", dockerfile: Containerfile }
    entrypoint: ["node", "-e", "require('http').createServer((q,r)=>{r.setHeader('content-type','application/json');r.end(JSON.stringify(['A story from the stub']))}).listen(8000,'0.0.0.0')"]
OVERRIDE
port="$(python3 -I -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1])')"
export HOST_PORT_3000="$port" COMPOSE_PROJECT_NAME="ygg-smoke-web-$$"
# shellcheck disable=SC2329 # the EXIT trap calls it
down() { make -C "$up" down ENGINE=podman COMPOSE="podman compose" >>"$work/up.txt" 2>&1 || true
  make -C "$up" reset-volumes CONFIRM=yes ENGINE=podman >>"$work/up.txt" 2>&1 || true; }
trap down EXIT
make -C "$up" up ENGINE=podman >"$work/up.txt" 2>&1 && ok=0 || ok=1
verdict "$ok" "make up starts the product ($work/up.txt)"
[ "$ok" -eq 0 ] || finish
# page PATH: the server's answer, with no script run.
page() { curl -sS -f --retry 60 --retry-delay 1 --retry-all-errors --max-time 10 "http://127.0.0.1:$port$1" 2>/dev/null; }
reads() { # reads PATH HEADING TEXT
  local got
  got="$(page "$1")" || got=""
  [[ "$got" == *"<h1"*">$2</h1>"* && "$got" == *"$3"* ]] && ok=0 || ok=1
  verdict "$ok" "$1 answers with its heading and text to a request that runs no script"
}
reads / "Example Studio" "Photographs of weddings."
reads /about "About" "One photographer."
got="$(page /api/stories)" || got=""
[[ "$got" == *"A story from the stub"* ]] && ok=0 || ok=1
verdict "$ok" "the built app reads the outside API through its own server"

# A rework of the product (the change's step 7). It is left at its plan approval point: nothing is built again.
ygg_run redesign-run.txt "$cfg2" voluspa/redesign "--brief '$answers/redesign-brief.md' --design '$midgard/testdata/design-input'"
approve_stops redesign-run.txt '^(proposal|spec|ui)-gate$'
[ "$rc" -eq 3 ] && grep -q -E 'stopped at approval point plan-gate\.' <<<"$(tail -n 3 "$work/redesign-run.txt")" &&
  [ "$(grep -o 'repos/[a-z0-9-]*' "$p/umbrella.yaml" | sort -u | paste -s -d ' ' || true)" = repos/web ] && ok=0 || ok=1
verdict "$ok" "a redesign of the product reaches its plan approval point, with one leaf (exit $rc; $work/redesign-run.txt)"
finish
