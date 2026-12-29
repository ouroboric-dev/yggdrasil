#!/usr/bin/env bash
# Tests for ygg-smoke-web.sh (B-566).   scripts/tests/ygg-smoke-web.test.sh
# A stub `ygg` makes the product a run of voluspa/software-web would make, a stub `make` stands for `make up`, and a
# stub `curl` for the running product, each with the fault a case asks for. No model, no engine, no network, no money.
# shellcheck disable=SC2329,SC2016 # check calls the helpers by name; the $ in the stubs' text is literal
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source-path=SCRIPTDIR source=hermetic.sh
. "$HERE/hermetic.sh"
HERMETIC_TOOLS="git jq sed python3" hermetic_enter "$@"
# shellcheck source-path=SCRIPTDIR source=stdin-tty.sh
. "$HERE/stdin-tty.sh"
S="$HERE/.."
fail=0
check() {
  local d="$1"; shift
  if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fail=1; [ -z "${VERBOSE:-}" ] || sed 's/^/     | /' "$T/out"; fi
}
new_case() { C="$(mktemp -d "$T/case.XXXXXX")"; mkdir -p "$C/it"; printf 'sandbox:\n  engine: unix://%s/engine.sock\n' "$C" >"$C/it/factory.yaml"; export FAKE_DIR="$C" FAULT=""; : >"$C/args"; : >"$C/make"; }
smoke() {
  hermetic_path_ok "$PATH" || { echo "FAIL the test's PATH leaves its folder: $PATH"; exit 3; }
  with_tty "$S/ygg-smoke-web.sh" --folder "$C/it" --yggdrasil "$T/umbrella" --any-ygg "$@" >"$T/out" 2>&1; rc=$?
}
has() { grep -q -F -- "$1" "$T/out"; }
fails() { grep -q -E -- "^FAIL  .*$1" "$T/out"; }
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
export YGG_ENGINE_CHECK=0

U="$T/umbrella"
K="$U/odin/testdata/smoke-content"
mkdir -p "$K" "$U/midgard-react/testdata/design-input" "$U/voluspa/graphs/software-web" "$U/voluspa/graphs/redesign" "$U/jormungandr"
printf ':root {}\n' >"$U/midgard-react/testdata/design-input/tokens.css"
printf 'name: software-web\n' >"$U/voluspa/graphs/software-web/graph.yaml"
printf 'name: redesign\n' >"$U/voluspa/graphs/redesign/graph.yaml"
printf 'name: voluspa\n' >"$U/voluspa/library.yaml"
cat >"$K/factory.example.yaml" <<'CFG'
mode: unattended
gates:
  design: auto
roles:
  planner: { agent: scripted, options: { script: /home/OPERATOR/yggdrasil/engine/odin/testdata/smoke-content/script.yaml } }
sandbox:
  engine: unix:///mnt/wsl/podman-sockets/podman-machine-default/podman-user.sock
CFG

cat >"$T/bin/ygg" <<'STUB'
#!/usr/bin/env bash
case "${1:-} ${2:-}" in "run --"* | "run approve" | "run reject" | "run resume" | "run retry") [ -z "${STDIN_LOG:-}" ] || { t=none; [ ! -t 0 ] || t=tty; echo "$2 $t" >>"$STDIN_LOG"; } ;; esac
set -euo pipefail
echo "$*" >>"$FAKE_DIR/args"
flag() { [ -n "${FAKE_OLD:-}" ] || printf ' --seen %s' "$1"; } # the code, as a printed command has it
took() { # took CODE ARGS: refuses an answer that does not carry CODE
  local got want="$1"
  got="$(sed -n 's/.* --seen \([^ ]*\).*/\1/p' <<<" $2 ")"
  [ -z "${FAKE_OLD:-}" ] || want=""
  [ "$got" = "$want" ] || { echo "ygg: --seen '$got' is not the code of the stop" >&2; exit 2; }
}
[ "$1 $2" != "sandbox build" ] || exit 0
# The redesign stops at its approval points one by one: run, then an approve for each.
if [ "$1 $2" = "run approve" ] || [[ "$*" == *"--graph voluspa/redesign"* ]]; then
  gates=(proposal-gate spec-gate ui-gate plan-gate)
  if [ "$2" = approve ]; then n=$(cat "$FAKE_DIR/stop"); took "c0de000$n" "$*"; n=$((n + 1)); else
    n=0; p="" prev=""
    for a in "$@"; do [ "$prev" != --project ] || p="$a"; prev="$a"; done
    mkdir -p "$p/.factory/runs/r2"
    [ "$FAULT" != redesign-new-leaf ] || printf '  repos/api: {kind: leaf}\n' >>"$p/umbrella.yaml"
  fi
  [ "$FAULT" != redesign-blocked ] || [ "$n" -lt 1 ] || { echo "Run r2 failed."; exit 1; }
  echo "$n" >"$FAKE_DIR/stop"
  echo "Run r2 stopped at approval point ${gates[$n]}. Read r, then run one of:"
  echo "  ygg run approve r2 ${gates[$n]}$(flag "c0de000$n") [--note \"...\" | --decisions <file>]"
  exit 3
fi
p="" prev=""
for a in "$@"; do [ "$prev" != --project ] || p="$a"; prev="$a"; done
[ "$FAULT" != not-done ] || exit 1
web="$p/repos/web" box="$p/.factory/runs/r1/sandbox/box"
mkdir -p "$web/contracts" "$box"
printf '  repos/web: {kind: leaf}\n' >>"$p/umbrella.yaml"
[ "$FAULT" != api-leaf ] || printf '  repos/api: {kind: leaf}\n' >>"$p/umbrella.yaml"
echo 'openapi: 3.1.0' >"$web/contracts/api.openapi.yaml"
echo 'https://stories.example.org' >"$web/outside-api.url"
[ "$FAULT" != no-contract ] || rm "$web/contracts/api.openapi.yaml"
git -C "$web" init -q -b main; git -C "$web" add -A; git -C "$web" commit -q -m web
printf 'services:\n    fw:\n        image: x\n    work:\n        image: y\n' >"$box/compose.yaml"
[ "$FAULT" != sandbox-database ] || printf '    postgres:\n        image: z\n' >>"$box/compose.yaml"
printf 'services:\n  web:\n    build: .\n  work:\n    image: y\n' >"$p/compose.yaml"
[ "$FAULT" != product-store ] || printf 'services:\n  s3:\n    image: z\n  web:\n    build: .\n  work:\n    image: y\nvolumes:\n  s3-data: {}\n' >"$p/compose.yaml"
STUB
cat >"$T/bin/make" <<'STUB'
#!/usr/bin/env bash
echo "$* port=${HOST_PORT_3000:-} name=${COMPOSE_PROJECT_NAME:-}" >>"$FAKE_DIR/make"
[ "$FAULT" != no-up ] || [[ "$*" != *" up "* ]] || exit 2
STUB
cat >"$T/bin/curl" <<'STUB'
#!/usr/bin/env bash
url="${!#}"
case "$url" in
  */api/stories) [ "$FAULT" != not-forwarded ] || exit 22; echo '["A story from the stub"]' ;;
  */about) [ "$FAULT" != no-about ] || exit 22
    [ "$FAULT" != empty-page ] || { echo '<div id="root"></div>'; exit 0; }
    echo '<h1>About</h1><p>One photographer.</p>' ;;
  *) echo '<h1>Example Studio</h1><p>Photographs of weddings.</p>' ;;
esac
STUB
chmod +x "$T/bin/ygg" "$T/bin/make" "$T/bin/curl"

new_case; smoke
check "a product that does what it should passes (exit $rc)" test "$rc" -eq 0
check "it says PASS at the end" has "smoke-web: PASS"
check "it runs software-web" grep -q -- "--graph voluspa/software-web" "$C/args"
check "it then runs redesign on the product" grep -q -- "--graph voluspa/redesign" "$C/args"
check "it leaves the redesign at its plan approval point" bash -c 'grep -q "run approve r2 ui-gate" "$1" && ! grep -q "run approve r2 plan-gate" "$1"' _ "$C/args"
check "the redesign's config sets no gate to auto" bash -c '! grep -q "auto" "$1"/smoke-web-*/factory-redesign.yaml && grep -q "^mode: step-by-step" "$1"/smoke-web-*/factory-redesign.yaml' _ "$C/it"
check "it starts the product and stops it" bash -c 'grep -q " up " "$1" && grep -q " down" "$1"' _ "$C/make"
check "it starts the product under a name of its own" grep -q "name=ygg-smoke-web-" "$C/make"

check "each approval has the code that its stop printed" bash -c 'grep -q "run approve r2 proposal-gate --seen c0de0000 " "$1" && grep -q "run approve r2 ui-gate --seen c0de0002 " "$1"' _ "$C/args"
new_case; FAKE_OLD=1 smoke
check "an older ygg: approved with no code, exit 0" bash -c '[ "$1" -eq 0 ] && ! grep -q -- "--seen" "$2"' _ "$rc" "$C/args"

for case_ in "not-done:the run ended done" "api-leaf:one leaf" "no-contract:holds the outside contract" \
  "sandbox-database:no sandbox" "product-store:one service" "no-up:make up" "no-about:/about" "empty-page:/about" \
  "not-forwarded:through its own server" "redesign-blocked:plan approval point" "redesign-new-leaf:plan approval point"; do
  new_case; export FAULT="${case_%%:*}"; smoke
  check "$FAULT fails (exit $rc)" test "$rc" -eq 1
  check "$FAULT is named" fails "${case_#*:}"
done

new_case; rm "$C/it/factory.yaml"; smoke
check "no factory.yaml is refused (exit $rc)" test "$rc" -eq 2
new_case; smoke --library "$T"
check "a library with no software-web graph is refused (exit $rc)" test "$rc" -eq 2

check "no run is started or answered with a terminal on standard input" stdin_none
[ -n "${SHARD:-}" ] || check "and the runs this test is about were made: --project approve" stdin_none --project approve
hermetic_done
exit "$fail"
