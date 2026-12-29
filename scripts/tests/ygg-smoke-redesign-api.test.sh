#!/usr/bin/env bash
# Tests for ygg-smoke-redesign-api.sh (B-594).   scripts/tests/ygg-smoke-redesign-api.test.sh
# A stub `ygg` makes the product and the two redesigns as runs would, each with the fault a case asks for. No model, no
# engine, no network, no money.
# shellcheck disable=SC2329,SC2016 # check calls the helpers by name; the $ in the stubs' text is literal
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source-path=SCRIPTDIR source=hermetic.sh
. "$HERE/hermetic.sh"
HERMETIC_TOOLS="git jq sed" hermetic_enter "$@"
# shellcheck source-path=SCRIPTDIR source=stdin-tty.sh
. "$HERE/stdin-tty.sh"
S="$HERE/.."
fail=0
check() {
  local d="$1"; shift
  if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fail=1; [ -z "${VERBOSE:-}" ] || sed 's/^/     | /' "$T/out"; fi
}
new_case() { C="$(mktemp -d "$T/case.XXXXXX")"; mkdir -p "$C/it"; printf 'sandbox:\n  engine: unix://%s/engine.sock\n' "$C" >"$C/it/factory.yaml"; export FAKE_DIR="$C" FAULT=""; : >"$C/args"; }
smoke() {
  hermetic_path_ok "$PATH" || { echo "FAIL the test's PATH leaves its folder: $PATH"; exit 3; }
  with_tty "$S/ygg-smoke-redesign-api.sh" --folder "$C/it" --yggdrasil "$T/umbrella" --any-ygg "$@" >"$T/out" 2>&1; rc=$?
}
has() { grep -q -F -- "$1" "$T/out"; }
fails() { grep -q -E -- "^FAIL  .*$1" "$T/out"; }
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
export YGG_ENGINE_CHECK=0

U="$T/umbrella"
K="$U/odin/testdata/smoke-content"
mkdir -p "$K" "$U/midgard-react/testdata/design-input" "$U/voluspa/graphs/redesign" "$U/jormungandr"
printf ':root {}\n' >"$U/midgard-react/testdata/design-input/tokens.css"
printf 'name: redesign\n' >"$U/voluspa/graphs/redesign/graph.yaml"
printf 'name: voluspa\n' >"$U/voluspa/library.yaml"
echo brief >"$K/brief.md"; echo 'steps: {}' >"$K/script.yaml"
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
p="" cfg="" graph="" prev=""
for a in "$@"; do
  case "$prev" in --project) p="$a" ;; --config) cfg="$a" ;; --graph) graph="$a" ;; esac
  prev="$a"
done
api="$p/repos/api" web="$p/repos/web"
save() { git -C "$1" add -A; git -C "$1" commit -q -m "$2" --allow-empty; }
if [ "$graph" = voluspa/software ]; then
  mkdir -p "$api/internal/store/migrations" "$web/contracts" "$web/design"
  printf '  repos/api: {kind: leaf}\n  repos/web: {kind: leaf}\n' >>"$p/umbrella.yaml"
  echo '-- init' >"$api/internal/store/migrations/0001_init.sql"
  printf 'paths:\n  /api/version:\n' >"$api/openapi.yaml"; cp "$api/openapi.yaml" "$web/contracts/api.openapi.yaml"
  : >"$web/design/tokens.css"
  git -C "$api" init -q -b main; git -C "$web" init -q -b main; save "$api" api; save "$web" web
  git -C "$p" add umbrella.yaml repos 2>/dev/null; git -C "$p" commit -q -m "the leaves"
  exit 0
fi
# A redesign: step by step, stopping at one gate, so that the smoke approves it.
if [ "$2" != approve ]; then
  mkdir -p "$p/.factory/runs/r-$(basename "$cfg" .yaml)"; : >"$p/.factory/runs/r-$(basename "$cfg" .yaml)/ledger.jsonl"
  echo "$cfg" >"$FAKE_DIR/cfg"; echo "$p" >"$FAKE_DIR/project"
  echo "Run r stopped at approval point plan-gate. Read r, then run one of:"
  echo "  ygg run approve r-$(basename "$cfg" .yaml) plan-gate$(flag c0de0001) --project $p [--note \"...\" | --decisions <file>]"; exit 3
fi
took c0de0001 "$*"
p="$(cat "$FAKE_DIR/project")" cfg="$(cat "$FAKE_DIR/cfg")"
api="$p/repos/api" web="$p/repos/web"
if [[ "$cfg" == *remove-first* ]]; then
  [ "$FAULT" = removal-accepted ] && { echo "Run r is done."; exit 0; }
  # As Odin does: the run's output says a move was refused, and the move's log says why. The project keeps the old pointer.
  mkdir -p "$p/.factory/runs/r-remove-first/logs"
  log="$p/.factory/runs/r-remove-first/logs/release-t001-move-1-accept-midgard-react.log"
  if [ "$FAULT" = other-failure ]; then echo "npm ci failed" >"$log"; else
    echo "accept: the API's contract breaks what the web app's copy of it promises." >"$log"; fi
  if [ "$FAULT" = pointer-moved ]; then save "$api" moved; git -C "$p" add repos/api; git -C "$p" commit -q -m moved; fi
  echo "Run r failed: node release-t001-move: pointer move refused (acceptance): check accept failed (output: $log)"; exit 1
fi
[ "$FAULT" != not-done ] || { echo "Run r failed."; exit 1; }
printf 'paths:\n  /api/release:\n' >"$api/openapi.yaml"; cp "$api/openapi.yaml" "$web/contracts/api.openapi.yaml"
[ "$FAULT" = no-migration ] || echo 'CREATE TABLE releases ();' >"$api/internal/store/migrations/0002_release.sql"
[ "$FAULT" != old-operation-stays ] || printf '  /api/version:\n' >>"$api/openapi.yaml"
[ "$FAULT" != old-copy-stays ] || printf '  /api/version:\n' >>"$web/contracts/api.openapi.yaml"
[ "$FAULT" != migration-edited ] || echo '-- changed' >>"$api/internal/store/migrations/0001_init.sql"
save "$api" redesigned; save "$web" redesigned
echo "Run r is done."
STUB
chmod +x "$T/bin/ygg"

new_case; smoke
check "a redesign that adds, moves and removes passes (exit $rc)" test "$rc" -eq 0
check "it says PASS at the end" has "smoke-redesign-api: PASS"
check "it builds the product once and redesigns it twice" bash -c '[ "$(grep -c -- "--graph voluspa/software" "$1")" -eq 1 ] && [ "$(grep -c -- "--graph voluspa/redesign" "$1")" -eq 2 ]' _ "$C/args"
check "the case that removes first runs on a copy of the product" bash -c 'grep -- "--graph voluspa/redesign" "$1" | grep -q "/project-remove-first "' _ "$C/args"

check "each approval has the code that its stop printed" bash -c '[ "$(grep -c "^run approve r-[a-z0-9-]* plan-gate --seen c0de0001 " "$1")" -eq 2 ]' _ "$C/args"
new_case; FAKE_OLD=1 smoke
check "an older ygg: approved with no code, exit 0" bash -c '[ "$1" -eq 0 ] && ! grep -q -- "--seen" "$2"' _ "$rc" "$C/args"

for case_ in "not-done:the redesign run ended done" "no-migration:new migration" "migration-edited:no migration that was there" \
  "old-operation-stays:no longer serves" "old-copy-stays:copy of the contract" "removal-accepted:removes first" \
  "other-failure:removes first" "pointer-moved:pointer stays"; do
  new_case; export FAULT="${case_%%:*}"; smoke
  check "$FAULT fails (exit $rc)" test "$rc" -eq 1
  check "$FAULT is named" fails "${case_#*:}"
done

new_case; rm "$C/it/factory.yaml"; smoke
check "no factory.yaml is refused (exit $rc)" test "$rc" -eq 2
new_case; smoke --library "$T"
check "a library with no redesign graph is refused (exit $rc)" test "$rc" -eq 2

check "no run is started or answered with a terminal on standard input" stdin_none
[ -n "${SHARD:-}" ] || check "and the runs this test is about were made: --project approve" stdin_none --project approve
hermetic_done
exit "$fail"
