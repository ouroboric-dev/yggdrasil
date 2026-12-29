#!/usr/bin/env bash
# Tests for ygg-smoke-redesign.sh (B-551).   scripts/tests/ygg-smoke-redesign.test.sh
# A stub `ygg` stands in for the factory and its engine: it makes the product on the first run, stops the redesign
# run at its approval points and changes the project as a redesign would, with the faults a case asks for. No model,
# no engine, no network, no money.
# shellcheck disable=SC2329,SC2016 # check calls the helpers by name; the $ in the stub's text is literal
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
  with_tty "$S/ygg-smoke-redesign.sh" --folder "$C/it" --yggdrasil "$T/umbrella" --any-ygg "$@" >"$T/out" 2>&1; rc=$?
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
printf '# Brief\n' >"$K/brief.md"
printf 'steps: {}\n' >"$K/script.yaml"
cat >"$K/factory.example.yaml" <<'CFG'
mode: unattended
privacy: strict
gates:
  design: auto
  ui: auto
roles:
  planner: { agent: scripted, options: { script: /home/OPERATOR/yggdrasil/odin/testdata/smoke-content/script.yaml } }
sandbox:
  engine: unix:///mnt/wsl/podman-sockets/podman-machine-default/podman-user.sock
realms:
CFG

# The stub. `run` of voluspa/software makes the product; `run` of voluspa/redesign stops at the first approval point,
# and each `run approve` goes on to the next; the last changes the project. FAULT names one thing to do wrong.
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
p="" graph="" design="" prev=""
for a in "$@"; do
  case "$prev" in --project) p="$a" ;; --graph) graph="$a" ;; --design) design="$a" ;; esac
  prev="$a"
done
save() { git -C "$1" add -A; git -C "$1" commit -q --allow-empty -m "$2"; }
gates=(proposal-gate spec-gate redesign-contract-gate ui-gate plan-gate)
[ "$FAULT" != no-spec-stop ] || gates=(proposal-gate ui-gate plan-gate)
stop() {
  echo "Run r2 stopped at approval point $1. Read r, then run one of:"
  echo "  ygg run approve r2 $1$(flag "c0de000$n") --project $p [--note \"...\" | --decisions <file>]"
  exit 3
}
finish() {
  local web="$p/repos/web" r="$p/.factory/runs/r2"
  local change="$p/docs/2-engineering/changes/2026-12-23-redesign"
  [ "$FAULT" != no-proposal ] || change="$p/docs/2-engineering/specs/redesign"
  mkdir -p "$web/design" "$web/src/screens/home" "$r/transcripts" "$change"
  [ "$FAULT" = old-design ] || cp "$design/tokens.css" "$web/design/tokens.css"
  [ "$FAULT" = mixed-design-commit ] && echo x >"$web/other"
  save "$web" "design: install the design input"
  [ "$FAULT" = screen-unchanged ] || echo '<p>Galleries, redrawn.</p>' >>"$web/src/screens/home/view.tsx"
  save "$web" "redraw home"
  local prompt="spec: Galleries, redrawn. ui-design: One column: the heading, the new line"
  local screens='[{"screen": "home"}]'
  [ "$FAULT" != plan-without-screens ] || prompt="spec: Galleries, redrawn."
  [ "$FAULT" != task-without-screens ] || screens='[]'
  mkdir -p "$p/.factory"
  jq -n --argjson s "$screens" '{tasks: [{id: "redesign-T001", layer: "repos/web", screens: $s}]}' >"$p/.factory/features.json"
  jq -n --arg p "$prompt" '{prompt: $p}' >"$r/transcripts/plan-1.json"
  echo '# Proposal' >"$change/proposal.md"
  [ "$FAULT" != no-proposal ] || mv "$change/proposal.md" "$change/spec.md"
  [ "$FAULT" != new-leaf ] || printf '  repos/extra: {}\n' >>"$p/umbrella.yaml"
  save "$p" "redesign"
  exit 0
}
product() {
  mkdir -p "$p/repos/web/design" "$p/repos/web/src/screens/home"
  printf '  repos/web: {}\n' >>"$p/umbrella.yaml"
  git -C "$p/repos/web" init -q -b main
  echo ':root {}' >"$p/repos/web/design/tokens.css"
  echo '<h1>Gallery</h1>' >"$p/repos/web/src/screens/home/view.tsx"
  save "$p/repos/web" "the product"
  echo /repos/ >>"$p/.git/info/exclude"
  save "$p" "the product"
  exit 0
}
case "$1 $2" in
  "run approve")
    if [ "$3" = r1 ]; then took c0de0100 "$*"; product; fi
    n="$(cat "$FAKE_DIR/stop")"; took "c0de000$n" "$*"; n=$((n + 1)); echo "$n" >"$FAKE_DIR/stop"
    [ "$n" -lt "${#gates[@]}" ] && stop "${gates[$n]}"
    design="$(cat "$FAKE_DIR/design")"
    finish ;;
esac
if [ "$graph" = voluspa/redesign ]; then
  if [ -z "$design" ]; then
    [ "$FAULT" != no-design-accepted ] || exit 0
    [ "$FAULT" != refused-otherwise ] || { echo "ygg: gates.design: auto is allowed only in unattended mode" >&2; exit 2; }
    echo "ygg: the graph redesign needs a design input: name the folder with --design" >&2
    exit 2
  fi
  mkdir -p "$p/.factory/runs/r2"
  echo 0 >"$FAKE_DIR/stop"; printf '%s\n' "$design" >"$FAKE_DIR/design"
  n=0; stop "${gates[0]}"
fi
[ "$FAULT" != no-product ] || exit 1
mkdir -p "$p/.factory/runs/r1"
echo "Run r1 stopped at approval point version-t001-contract-gate. Read r, then run one of:"
echo "  ygg run approve r1 version-t001-contract-gate$(flag c0de0100) --project $p [--note \"...\" | --decisions <file>]"
exit 3
STUB
chmod +x "$T/bin/ygg"

new_case; smoke
check "a redesign that does what it should passes (exit $rc)" test "$rc" -eq 0
check "it says PASS at the end" has "smoke-redesign: PASS"
check "it runs software, then redesign" bash -c 'grep -q -- "--graph voluspa/software" "$1" && grep -q -- "--graph voluspa/redesign" "$1"' _ "$C/args"
check "it approves the product's contract gate" grep -q "run approve r1 version-t001-contract-gate" "$C/args"
check "the redesign's config sets no gate to auto" bash -c '! grep -q "auto" "$1"/smoke-redesign-*/factory-redesign.yaml && grep -q "^privacy: strict" "$1"/smoke-redesign-*/factory-redesign.yaml' _ "$C/it"
check "it approves with no note: a note is a decision every later spec must cite" bash -c '! grep -q -- "--note" "$1"' _ "$C/args"
check "it approves the contract gate with the rest" grep -q "run approve r2 redesign-contract-gate" "$C/args"

check "each approval has the code that its stop printed" bash -c 'grep -q "run approve r1 version-t001-contract-gate --seen c0de0100 " "$1" && grep -q "run approve r2 proposal-gate --seen c0de0000 " "$1" && grep -q "run approve r2 plan-gate --seen c0de0004 " "$1"' _ "$C/args"
new_case; FAKE_OLD=1 smoke
check "an older ygg: approved with no code, exit 0" bash -c '[ "$1" -eq 0 ] && ! grep -q -- "--seen" "$2"' _ "$rc" "$C/args"

for case_ in "no-product:the product run ended done" "no-design-accepted:without --design is refused" \
  "no-spec-stop:stopped, in order" "refused-otherwise:without --design is refused" "new-leaf:created no leaf" "old-design:holds the run's design input" \
  "mixed-design-commit:holds the run's design input" "plan-without-screens:plan session received" \
  "screen-unchanged:home screen is rebuilt" "task-without-screens:web task lists" "no-proposal:proposal is published"; do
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
