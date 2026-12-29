#!/usr/bin/env bash
# The redesign smoke (B-551; change 2026-12-23-redesign-graph): the library graph voluspa/redesign on a product that
# already exists, with SCRIPTED agents on a real container engine. No model, no credentials, no money.
#   ygg-smoke-redesign.sh [--folder DIR] [--yggdrasil DIR] [--library DIR] [--no-build] [--any-ygg]
# It first builds the product: a made-up Example Studio project run through voluspa/software, unattended, with the
# content smoke's kit (odin/testdata/smoke-content: an API and a web app). Then it takes a copy of the design input with
# one line more, and checks that a redesign of that project
#   - without --design is refused, with nothing changed;
#   - in mode step-by-step, stops, in order, at the design, spec, UI and plan approval points (the smoke approves each
#     stop, as the operator would; a task's own gates are approved too and are not part of the order);
#   - ends done, with no leaf created;
#   - puts the run's design input into the web leaf in a commit of its own;
#   - gives the plan session the approved screens, publishes the proposal, and rebuilds the home screen.
# What the specs and screens say is scripted (testdata/smoke-redesign), so it proves the graph and the engine, not the
# prompts. Needs what ygg-smoke-content.sh needs: DIR/factory.yaml (for sandbox.engine), ygg-engine.sh's checks, jq and
# git. --yggdrasil holds odin, voluspa, jormungandr and the realms (default: this checkout); --library replaces only
# voluspa. Everything goes to a new folder DIR/smoke-redesign-<time>.*, which is kept. Exit 0 PASS, 1 a check failed,
# 2 refused before any run. For tests: YGG_CMD (how ygg runs) and YGG_ENGINE_CHECK=0.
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
usage() { echo "usage: ygg-smoke-redesign.sh [--folder DIR] [--yggdrasil DIR] [--library DIR] [--no-build] [--any-ygg]" >&2; exit 2; }
fail() { echo "smoke-redesign: $*" >&2; exit 2; }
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
kit="$odin/testdata/smoke-content" answers="$HERE/testdata/smoke-redesign"
for f in "$kit/factory.example.yaml" "$kit/brief.md" "$kit/script.yaml" "$midgard/testdata/design-input/tokens.css"; do
  [ -f "$f" ] || fail "$f is missing (--yggdrasil)"
done
ygg_guard smoke-redesign "$odin" "$any_ygg" 0 "${YGG_CMD:-}" || exit 2
ygg="${YGG_CMD:-ygg}"
case "$umbrella$dir$engine$voluspa$answers" in *[\&\|\\\']*) fail "a folder or the engine holds one of ' & | \\" ;; esac

work="$(mktemp -d "$dir/smoke-redesign-$(date +%Y%m%d-%H%M%S).XXXX")"
chmod 755 "$work"
echo "smoke-redesign: made $work"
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
sed -e "s|script: $kit/script\.yaml|script: $answers/script.yaml|g" -e 's|^mode:.*|mode: step-by-step|' \
  -e '/^gates:/,/^[^[:space:]]/{/^gates:/d;/^[[:space:]]/d;}' "$cfg" >"$cfg2"
design="$work/design"
cp -R "$midgard/testdata/design-input" "$work/design-product"
cp -R "$midgard/testdata/design-input" "$design"
marker='/* the design of the redesign smoke */'
printf '\n%s\n' "$marker" >>"$design/tokens.css"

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
  echo "smoke-redesign: the folder is $work"
  printf '%s\n' "${results[@]}" >"$work/report.txt"
  if [ "${#reasons[@]}" -ne 0 ]; then echo "smoke-redesign: FAIL (${reasons[0]})"; exit 1; fi
  echo "smoke-redesign: PASS"
  exit 0
}

if [ "$build" -eq 1 ]; then
  echo "smoke-redesign: building the sandbox images (a built stack is skipped)"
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
    echo "smoke-redesign: approving $gate"
    set +e
    eval "$ygg run approve '${R##*/}' '$gate' $(seen_flag "${R##*/}" "$gate" "$work/$1") --project '$p'" </dev/null 2>&1 | tee -a "$work/$1"
    rc="${PIPESTATUS[0]}"
    set -e
    n=$((n + 1))
  done
}
leaves() { grep -o 'repos/[a-z0-9-]*' "$p/umbrella.yaml" | sort -u | paste -s -d ' ' || true; }
heads() { # the commits of the project and of each of its leaves
  local d
  for d in "$p" "$p"/repos/*/; do git -C "$d" rev-parse HEAD 2>/dev/null || true; done
}

ygg_run product-run.txt "$cfg" voluspa/software "--brief '$kit/brief.md' --design '$work/design-product'"
approve_stops product-run.txt '-contract-gate$' # a task that changes its API contract stops for a person
[ "$rc" -eq 0 ] && [ -f "$p/repos/web/design/tokens.css" ] && ok=0 || ok=1
verdict "$ok" "the product run ended done, with a web leaf (exit $rc; $work/product-run.txt)"
[ "$ok" -eq 0 ] || finish
had_leaves="$(leaves)" had_heads="$(heads)" web_before="$(git -C "$p/repos/web" rev-parse HEAD)"

ygg_run refused-run.txt "$cfg2" voluspa/redesign "--brief '$answers/brief.md'"
[ "$rc" -ne 0 ] && [ "$rc" -ne 3 ] && [ "$(heads)" = "$had_heads" ] && grep -q -F "needs a design input" "$work/refused-run.txt" && ok=0 || ok=1
verdict "$ok" "a redesign without --design is refused, with nothing changed (exit $rc; $work/refused-run.txt)"

ygg_run redesign-run.txt "$cfg2" voluspa/redesign "--brief '$answers/brief.md' --design '$design'"
approve_stops redesign-run.txt '.*'
# The order of the run's own approval points; a task's gates (contract, feature, merge, pointer) are not part of it.
order="$(printf '%s\n' "${stops[@]:-}" | grep -v -E '(contract|feature|merge|pointer)-gate$' | paste -s -d ' ' || true)"
[[ "$order" =~ ^proposal-gate\ spec-gate\ ([a-z.-]*)ui-gate\ plan-gate$ ]] && ok=0 || ok=1
verdict "$ok" "the redesign stopped, in order, at the design, spec, UI and plan approval points (stops: ${stops[*]:-none})"
verdict "$([ "$rc" -eq 0 ] && echo 0 || echo 1)" "the redesign run ended done (exit $rc, run ${R##*/}; $work/redesign-run.txt)"
[ "$rc" -eq 0 ] || finish

[ "$(leaves)" = "$had_leaves" ] && ok=0 || ok=1
verdict "$ok" "init created no leaf (before: $had_leaves; after: $(leaves))"
ok=1
while read -r c; do
  [ -n "$c" ] || continue
  files="$(git -C "$p/repos/web" show --name-only --format= "$c")"
  if [ -n "$files" ] && ! grep -q -v '^design/' <<<"$files" &&
    grep -q -F "$marker" <<<"$(git -C "$p/repos/web" show "$c:design/tokens.css" 2>/dev/null)"; then ok=0; fi
done < <(git -C "$p/repos/web" rev-list "$web_before..HEAD")
verdict "$ok" "the web leaf holds the run's design input, in a commit of its own"
prompt="$(jq -r '.prompt // ""' "$R/transcripts/plan-1.json" 2>/dev/null)" || prompt=""
# The layout of the scripted UI design: words only the screen design holds, not the spec or the brief.
grep -q -F "One column: the heading, the new line" <<<"$prompt" && ok=0 || ok=1
verdict "$ok" "the plan session received the approved screens ($R/transcripts/plan-1.json)"
jq -e 'any(.tasks[]; .layer == "repos/web" and any(.screens[]?; .screen == "home"))' "$p/.factory/features.json" >/dev/null 2>&1 && ok=0 || ok=1
verdict "$ok" "a web task lists the screen it builds ($p/.factory/features.json)"
[ -n "$(find "$p/docs" -type f -path '*/changes/*redesign/proposal.md' 2>/dev/null)" ] && ok=0 || ok=1
verdict "$ok" "the proposal is published under $p/docs, in its change folder"
git -C "$p/repos/web" merge-base --is-ancestor "$web_before" HEAD &&
  grep -q -F "Galleries, redrawn." <<<"$(git -C "$p/repos/web" show HEAD:src/screens/home/view.tsx)" && ok=0 || ok=1
verdict "$ok" "the home screen is rebuilt in the web leaf, on top of the product's history"
finish
