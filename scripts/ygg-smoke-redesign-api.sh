#!/usr/bin/env bash
# The data and API redesign smoke (B-594; change 2026-12-23-redesign-data-and-api): voluspa/redesign changes the stored
# data and the API of a product that already exists (built by voluspa/software with the content smoke's kit: an API
# with GET /api/version and a web app that shows it), with SCRIPTED agents on a real container engine. No model, no
# credentials, no money.
#   ygg-smoke-redesign-api.sh [--folder DIR] [--yggdrasil DIR] [--library DIR] [--no-build] [--any-ygg]
# The redesign (testdata/smoke-redesign-api) works in three stages: it adds a table by a new migration and the
# operation /api/release, moves the web app to it, then removes /api/version. The smoke checks that
#   - the run ends done, so every check and every pointer move passed;
#   - the API leaf holds a new migration and changed none that was there;
#   - the API no longer serves /api/version and serves /api/release;
#   - the web app's copy of the contract has /api/release and no /api/version;
#   - on a copy of the product, a plan that removes first is refused at the pointer move, and the pointer stays.
# The leaves' checks, sqlc, oasdiff and the acceptance run are the real ones. What the sessions say is scripted, so this
# proves the graph and the engine, not the prompts. Needs what ygg-smoke-redesign-api.sh needs. Everything goes to a new
# folder DIR/smoke-redesign-api-<time>.*, which is kept. Exit 0 PASS, 1 a check failed, 2 refused before any run. For
# tests: YGG_CMD (how ygg runs) and YGG_ENGINE_CHECK=0.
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
usage() { echo "usage: ygg-smoke-redesign-api.sh [--folder DIR] [--yggdrasil DIR] [--library DIR] [--no-build] [--any-ygg]" >&2; exit 2; }
fail() { echo "smoke-redesign-api: $*" >&2; exit 2; }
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
for tool in jq git; do command -v "$tool" >/dev/null 2>&1 || fail "$tool is not installed"; done
umbrella="$(cd "$umbrella" 2>/dev/null && pwd)" || fail "no folder $umbrella (--yggdrasil)"
odin="$(ygg_leaf "$umbrella" odin)" midgard="$(ygg_leaf "$umbrella" midgard-react)" jormungandr="$(ygg_leaf "$umbrella" jormungandr)"
realms_dir="$(dirname "$midgard")"
voluspa="$(ygg_leaf "$umbrella" voluspa)"
[ -z "$library" ] || voluspa="$(cd "$library" 2>/dev/null && pwd)" || fail "no folder $library (--library)"
[ -f "$voluspa/library.yaml" ] && [ -f "$voluspa/graphs/redesign/graph.yaml" ] ||
  fail "$voluspa holds no library.yaml and graphs/redesign/graph.yaml (--library, or the umbrella's voluspa)"
kit="$odin/testdata/smoke-content" answers="$HERE/testdata/smoke-redesign-api"
for f in "$kit/factory.example.yaml" "$kit/brief.md" "$kit/script.yaml" "$midgard/testdata/design-input/tokens.css"; do
  [ -f "$f" ] || fail "$f is missing (--yggdrasil)"
done
ygg_guard smoke-redesign-api "$odin" "$any_ygg" 0 "${YGG_CMD:-}" || exit 2
ygg="${YGG_CMD:-ygg}"
case "$umbrella$dir$engine$voluspa$answers" in *[\&\|\\\']*) fail "a folder or the engine holds one of ' & | \\" ;; esac

work="$(mktemp -d "$dir/smoke-redesign-api-$(date +%Y%m%d-%H%M%S).XXXX")"
chmod 755 "$work"
echo "smoke-redesign-api: made $work"
mkdir -p "$work/state"
export XDG_STATE_HOME="$work/state"
p="$work/project"
# The product's config: the content kit's example with this machine's folders. The redesign's: the same, stopping at
# every approval point and answered by this smoke's script.
cfg="$work/factory.yaml" cfg2="$work/factory-redesign.yaml"
sed -e "s|/home/OPERATOR/yggdrasil/engine/odin|$odin|g" -e "s|/home/OPERATOR/yggdrasil/odin|$odin|g" \
  -e "s|/home/OPERATOR/yggdrasil/libraries/voluspa|$voluspa|g" -e "s|/home/OPERATOR/yggdrasil/voluspa|$voluspa|g" \
  -e "s|/home/OPERATOR/yggdrasil/engine/jormungandr|$jormungandr|g" -e "s|/home/OPERATOR/yggdrasil/jormungandr|$jormungandr|g" \
  -e "s|/home/OPERATOR/yggdrasil/realms|$realms_dir|g" -e "s|/home/OPERATOR/yggdrasil|$umbrella|g" -e "s|/home/OPERATOR/ygg|$dir|g" \
  -e "s|^\([[:space:]]*engine:\)[[:space:]]*unix://[^[:space:]#,}]*|\1 $engine|" "$kit/factory.example.yaml" >"$cfg"
ygg_strip_mounts "$cfg"
# step-by-step refuses a gate set to auto, so the kit's gates: block goes.
config() { # config SCRIPT OUT: the product's config, step by step, answered by SCRIPT
  sed -e "s|script: $kit/script\.yaml|script: $answers/$1|g" -e 's|^mode:.*|mode: step-by-step|' \
    -e '/^gates:/,/^[^[:space:]]/{/^gates:/d;/^[[:space:]]/d;}' "$cfg" >"$2"
}
cfg3="$work/factory-remove-first.yaml"
config script.yaml "$cfg2"
config remove-first.yaml "$cfg3"
design="$midgard/testdata/design-input"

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
  echo "smoke-redesign-api: the folder is $work"
  printf '%s\n' "${results[@]}" >"$work/report.txt"
  if [ "${#reasons[@]}" -ne 0 ]; then echo "smoke-redesign-api: FAIL (${reasons[0]})"; exit 1; fi
  echo "smoke-redesign-api: PASS"
  exit 0
}

if [ "$build" -eq 1 ]; then
  echo "smoke-redesign-api: building the sandbox images (a built stack is skipped)"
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
stops=()
# approve_stops LOG PATTERN: approves, with no note (a note is a decision the later sessions must cite, and the scripted
# ones cite none), as the operator would, each approval point the run R stops at whose name matches
# the pattern, and notes it in stops. Any other stop, and exit codes other than 3, end the loop.
approve_stops() {
  local gate n=0
  stops=()
  while [ "$rc" -eq 3 ] && [ -n "$R" ] && [ "$n" -lt 20 ]; do
    gate="$(sed -n 's/^Run [^ ]* stopped at approval point \([a-z0-9.-]*\)\..*/\1/p' "$work/$1" | tail -n 1)"
    [[ -n "$gate" && "$gate" =~ $2 ]] || break
    stops+=("$gate")
    echo "smoke-redesign-api: approving $gate"
    set +e
    eval "$ygg run approve '${R##*/}' '$gate' $(seen_flag "${R##*/}" "$gate" "$work/$1") --project '$p'" </dev/null 2>&1 | tee -a "$work/$1"
    rc="${PIPESTATUS[0]}"
    set -e
    n=$((n + 1))
  done
}
ygg_run product-run.txt "$cfg" voluspa/software "--brief '$kit/brief.md' --design '$design'"
approve_stops product-run.txt '-contract-gate$' # a task that changes its API contract stops for a person
api="$p/repos/api" web="$p/repos/web"
[ "$rc" -eq 0 ] && [ -f "$api/openapi.yaml" ] && [ -f "$web/design/tokens.css" ] && ok=0 || ok=1
verdict "$ok" "the product run ended done, with an API and a web app (exit $rc; $work/product-run.txt)"
[ "$ok" -eq 0 ] || finish
cp -a "$p" "$work/project-remove-first"
api_before="$(git -C "$api" rev-parse HEAD)" first="$p"

ygg_run redesign-run.txt "$cfg2" voluspa/redesign "--brief '$answers/brief.md' --design '$design'"
approve_stops redesign-run.txt '.*'
[ "$rc" -eq 0 ] && ok=0 || ok=1
verdict "$ok" "the redesign run ended done, with every pointer move accepted (exit $rc; $work/redesign-run.txt)"
[ "$ok" -eq 0 ] || finish

changed="$(git -C "$api" diff --name-status "$api_before..HEAD" -- internal/store/migrations)"
grep -q '^A' <<<"$changed" && ok=0 || ok=1
verdict "$ok" "the API leaf holds a new migration"
[ -z "$(grep -v '^A' <<<"$changed" || true)" ] && ok=0 || ok=1
verdict "$ok" "the redesign changed no migration that was there"
git -C "$api" show HEAD:openapi.yaml >"$work/openapi.yaml"
grep -q '^  /api/release:' "$work/openapi.yaml" && ! grep -q '^  /api/version:' "$work/openapi.yaml" && ok=0 || ok=1
verdict "$ok" "the API serves /api/release and no longer serves /api/version"
git -C "$web" show HEAD:contracts/api.openapi.yaml >"$work/copy.yaml"
grep -q '^  /api/release:' "$work/copy.yaml" && ! grep -q '^  /api/version:' "$work/copy.yaml" && ok=0 || ok=1
verdict "$ok" "the web app's copy of the contract moved to /api/release"

p="$work/project-remove-first"
pointer="$(git -C "$p" rev-parse HEAD:repos/api)"
ygg_run remove-first-run.txt "$cfg3" voluspa/redesign "--brief '$answers/brief.md' --design '$design'"
approve_stops remove-first-run.txt '.*' # a refused move sends the task back; its attempts run out and the run fails
# The run's output says a move was refused; the move's own log says which promise it broke.
[ "$rc" -ne 0 ] && grep -q -F 'pointer move refused' "$work/remove-first-run.txt" &&
  grep -r -q -F "breaks what the web app's copy of it promises" "$p"/.factory/runs/*/logs && ok=0 || ok=1
verdict "$ok" "a plan that removes first is refused at the pointer move (exit $rc; $work/remove-first-run.txt)"
[ "$(git -C "$p" rev-parse HEAD:repos/api)" = "$pointer" ] && ok=0 || ok=1
verdict "$ok" "after the refusal the API's pointer stays where it was"
p="$first"
finish
