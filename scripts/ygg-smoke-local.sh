#!/usr/bin/env bash
# The proof that a run works at servers of one's own on this machine (change model-endpoints, T040): a plain ygg, real
# containers and OpenCode, with no graphics card, no money and no credential but made-up ones.
#   ygg-smoke-local.sh [--folder DIR] [--yggdrasil DIR]
#   ygg-smoke-local.sh [--folder DIR] --clean WORK   removes what an earlier start left, by the names of its folder WORK
# It builds a ygg from the umbrella's leaves beside the installed one (ygg-build.sh --beside-path) and the sandbox images,
# then prints PASS or FAIL, with the reasons, for each check:
#   - ygg and lib/endpoints.py say the same of the place of a config, for each kind of place
#   - a run at an own endpoint ends done, and its server is asked with its credential alone
#   - a session finds no credential. A second session has a made-up one planted, and the same search finds it
#   - a session reaches its own gateway and nothing else. The servers are on 127.0.0.1, where no container gets, so a try
#     at them shows little. So a listener stands in the sandbox's own network, where nothing but the firewall is between
#     them. A container without the firewall has to reach it, else the check fails as one that can't tell. The address of
#     the other gateway is tried by the second session too, which has to reach it. Whether the providers are reached is
#     told only when that container reaches them: a line `not shown` says when it did not
#   - no credential is in what the engine or the list of processes shows, nor in the output or a file of a run
#   - ygg is killed (kill -9) in the middle of an answer: no session takes the cut answer for whole, and
#     `ygg run resume` ends the run
#   - one graph runs at one endpoint, at another and split by step, with three run files and no other change
#   - ygg waits for a server that loads its model first
#   - OpenCode and pi wait longer than five minutes for a silent server when the endpoint's inactivity says so, before
#     the first byte and in the middle of an answer, and send no request twice
#   - a session whose server gives no answer at all is ended near its inactivity of 30 seconds, not at ygg's own 5 minutes,
#     and tried again. The graph has no loop: that no attempt of one is spent is shown by Odin's own tests
#   - a real server (llama-server, on the processor) answers the small request, and a session gets a whole answer
#   - nothing of the runs is left on the engine
# The last line is `smoke-local: PASS` or `smoke-local: FAIL (<first reason>)`. It takes about 25 minutes by reckoning (not measured yet), since no
# more than two runs go at once, and the engine is asked for its lists only when something is to be seen.
# The servers but the last are testdata/local/standin.py on 127.0.0.1. The last is the image and the model file of
# testdata/gateway/llama.env: `ygg-gateway-record.sh --provider --program opencode --endpoint own` fetches the file.
# Runs with claude and openrouter need stand-ins that ygg reaches as those providers: ygg-smoke-gateway.sh has them.
# Needs: DIR/factory.yaml (it names the engine in sandbox.engine; never written), what ygg-engine.sh checks, go, jq and
# python3. Everything goes to a new folder DIR/smoke-local-<time>.*, which is kept. Each container has one CPU and at most
# 1 GB, the server of the model 2 GB. The images stay; the containers and networks of the runs are removed by the runs'
# own names, also after Ctrl-C. That end has YGG_SMOKE_END_LIMIT seconds (180) in all, a second Ctrl-C or SIGTERM stops
# it, and what is left, or could not be looked at, is named with the command that removes it. After SIGKILL nothing is
# removed: use --clean, which refuses while the smoke of WORK still runs. An engine that does not answer a call in YGG_SMOKE_CALL_LIMIT seconds (60) ends the script, and is
# asked nothing more. Exit 0 every check passed, 1 one failed, 2 refused, 129, 130 or 143 stopped by a signal. A shell
# that starts it with `&` makes it deaf to Ctrl-C: use SIGTERM there.
# Defaults: DIR as ygg-engine.sh. For tests: YGG_ENGINE_CHECK=0 skips ygg-engine.sh; YGG_SMOKE_LOAD (40) and
# YGG_SMOKE_QUIET (330) are the seconds that the servers are slow, YGG_SMOKE_SILENT (30) the inactivity of the session that
# gets no answer, YGG_SMOKE_LIMIT (900) the seconds that a run may take.
set -euo pipefail
# No program that the script starts gets the person's environment, which may hold credentials.
if [ "${1:-}" != --own-environment ]; then
  keep=()
  for name in PATH HOME LANG TMPDIR XDG_RUNTIME_DIR XDG_CACHE_HOME GOPATH GOCACHE GOMODCACHE GOTOOLCHAIN GOMAXPROCS \
    YGG_HOME YGG_FOLDER YGG_ENGINE_CHECK YGG_CLI_VERSION YGG_ENGINE_TIMEOUT YGG_SMOKE_LOAD YGG_SMOKE_QUIET \
    YGG_SMOKE_SILENT YGG_SMOKE_LIMIT YGG_SMOKE_CALL_LIMIT YGG_SMOKE_END_LIMIT; do
    [ -z "${!name+set}" ] || keep+=("$name=${!name}")
  done
  exec env -i "${keep[@]}" bash "${BASH_SOURCE[0]}" --own-environment "$@"
fi
shift
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib/ygg-home.sh
. "$HERE/lib/ygg-home.sh"
# shellcheck source-path=SCRIPTDIR source=lib/ygg-endpoints.sh
. "$HERE/lib/ygg-endpoints.sh"
# shellcheck source-path=SCRIPTDIR source=testdata/gateway/llama.env
. "$HERE/testdata/gateway/llama.env"
dir="" umbrella="$HERE/.." clean=""
usage() { echo "usage: ygg-smoke-local.sh [--folder DIR] [--yggdrasil DIR | --clean WORK]" >&2; exit 2; }
fail() { echo "smoke-local: $*" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --folder) [ $# -ge 2 ] || usage; dir="$2"; shift 2 ;;
    --yggdrasil) [ $# -ge 2 ] || usage; umbrella="$2"; shift 2 ;;
    --clean) [ $# -ge 2 ] || usage; clean="$2"; shift 2 ;;
    *) usage ;;
  esac
done
load="${YGG_SMOKE_LOAD:-40}" quiet="${YGG_SMOKE_QUIET:-330}" silent="${YGG_SMOKE_SILENT:-30}" limit="${YGG_SMOKE_LIMIT:-900}"
call_limit="${YGG_SMOKE_CALL_LIMIT:-60}" end_limit="${YGG_SMOKE_END_LIMIT:-180}"
for n in "$load" "$quiet" "$silent" "$limit" "$call_limit" "$end_limit"; do
  case "$n" in '' | *[!0-9]* | 0*) fail "the YGG_SMOKE_ variables are whole numbers of seconds above 0, not '$n'" ;; esac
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
for tool in go git jq python3 podman sha256sum timeout; do command -v "$tool" >/dev/null 2>&1 || fail "$tool is not installed"; done
real="$(command -v podman)"
began() { sed 's/.*) //' "/proc/$1/stat" 2>/dev/null | cut -d' ' -f20; } # PID: when it began, which no later process of that id has
if [ -n "$clean" ]; then
  work="$(cd "$clean" 2>/dev/null && pwd)" || fail "no folder $clean (--clean)"
  server="$(cat "$work/server" 2>/dev/null)" || true
  [[ "$server" =~ ^ygg-smoke-local-[0-9a-f]{16}$ ]] || fail "$work is no folder of this script"
  read -r pid began <"$work/running" || fail "$work does not say which process made it"
  [ "$(began "$pid")" != "$began" ] || fail "the smoke of $work still runs, as process $pid: end it first"
else
  umbrella="$(cd "$umbrella" 2>/dev/null && pwd)" || fail "no folder $umbrella (--yggdrasil)"
  weights="${XDG_CACHE_HOME:-$HOME/.cache}/ygg-gateway-record/$LLAMA_MODEL_SHA256.gguf"
  [ -f "$weights" ] || fail "the model file is not there: $weights. This fetches it (639 MB): ygg-gateway-record.sh --provider --program opencode --endpoint own"
  echo "$LLAMA_MODEL_SHA256  $weights" | sha256sum --check --status || fail "$weights is not the file that testdata/gateway/llama.env names"
  work="$(mktemp -d "$dir/smoke-local-$(date +%Y%m%d-%H%M%S).XXXX")"
  chmod 755 "$work"
  echo "smoke-local: made $work"
  nonce="$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')"
  made_up="made-up-$nonce" # each credential begins with it, so one search finds them all
  server="ygg-smoke-local-$nonce" # the containers of the script itself begin with it
  echo "$server" >"$work/server"
  echo "$$ $(began $$)" >"$work/running"
fi

# --- processes. The system can give the number of a process that has ended to another program, so a signal goes only to a
# child that the shell still holds.
yggs=() servers=() call="" # yggs and servers have the process ids as their keys
ended() { ! grep -q -x -e "$1" <<<"$(jobs -pr 2>/dev/null)"; }
signal() { ended "$2" || kill -s "$1" "$2" 2>/dev/null || true; } # NAME PID
wait_for() { # SECONDS COMMAND...
  local end=$((SECONDS + $1))
  shift
  until "$@"; do
    [ "$SECONDS" -lt "$end" ] || return 1
    sleep 0.3
  done
}
all_ended() { local p; for p in "${!yggs[@]}"; do ended "$p" || return 1; done; }

# --- the engine
hung="" ending="" deadline=""
# One call of the engine, its output in call.out. It has a limit, and a signal is heard while it runs. An engine that did
# not answer one is asked nothing more: ygg's own calls may wait there too, and more would only add to them.
eng() {
  local rc=0 seconds="$call_limit"
  if [ -n "$deadline" ] && [ $((deadline - SECONDS)) -lt "$seconds" ]; then seconds=$((deadline - SECONDS)); fi
  [ -z "$hung" ] && [ "$seconds" -gt 0 ] || return 124
  timeout -k 5 "$seconds" "$real" --url "$engine" "$@" >"$work/call.out" 2>"$work/call.err" &
  call=$!
  while ! ended "$call"; do wait "$call" || true; done
  wait "$call" || rc=$?
  call=""
  case "$rc" in
    124 | 137)
      hung=1
      [ -n "$ending" ] || { echo "smoke-local: FAIL (the engine did not answer in $seconds seconds)"; exit 1; } ;;
  esac
  return "$rc"
}
# Only what has the form of a run's id: networks of other runs would match a shorter name.
runs() { find "$work" -path '*/.factory/runs/*/run.json' -printf '%h\n' | sed 's,.*/,,' | grep -x -E '[0-9]{8}-[0-9]{6}-[0-9a-f]{6}' | sort -u || true; }
there() { # what there is of the runs and of the script itself, into the file there: a line "kind name run" each.
  # It fails when the engine did not say, or said it in another form: no line then means nothing.
  local label run sock
  : >"$work/there"
  runs >"$work/runs"
  while read -r run; do
    for sock in "${XDG_RUNTIME_DIR:-/nowhere}/ygg-relay-$run-"*; do [ ! -e "$sock" ] || echo "socket $sock $run"; done
  done <"$work/runs" >>"$work/there"
  for label in dev.ouroboric.ygg.gateway dev.ouroboric.ygg.run; do
    eng ps -a --filter "label=$label" --format json || return 1
    jq -r --arg label "$label" '.[] | "container \(.Names[0]) \(.Labels[$label])"' "$work/call.out" >"$work/all" || return 1
    grep -F -w -f "$work/runs" "$work/all" >>"$work/there" || true
  done
  eng ps -a --filter "name=^$server" --format json || return 1
  jq -r '.[] | "container \(.Names[0]) -"' "$work/call.out" >>"$work/there" || return 1
  eng network ls --format '{{.Name}}' || return 1
  while read -r run; do
    sed -n -E "s/^(ygg-gw-$run|ygg${run//-/}.*_default)\$/network \\1 $run/p" "$work/call.out"
  done <"$work/runs" >>"$work/there"
}

# --- the end
clean_up() { # removes what is there, and looks again. It fails when something is left, or could not be looked at
  local kind name unseen="" containers=()
  there || unseen=1
  cp "$work/there" "$work/found"
  while read -r kind name _; do
    case "$kind" in
      container) containers+=("$name") ;;
      socket) rm -rf -- "$name" ;;
    esac
  done <"$work/found"
  [ "${#containers[@]}" = 0 ] || eng rm -f -i -v -t 0 --depend "${containers[@]}" || true
  while read -r kind name _ <&3; do
    [ "$kind" != network ] || eng network rm "$name" || true
  done 3<"$work/found"
  [ -n "$unseen" ] || [ ! -s "$work/found" ] || there || unseen=1
  say_left "$unseen"
  [ -z "$unseen" ] && [ ! -s "$work/there" ]
}
say_left() { # NOT-LOOKED-AT
  local kind name
  while read -r kind name _; do echo "smoke-local: left: $kind $name"; done <"$work/there"
  [ -z "$1" ] || echo "smoke-local: not looked at: the containers and networks of the runs $(runs | tr '\n' ' ')and the containers $server*"
  [ -z "$1" ] && [ ! -s "$work/there" ] || printf 'smoke-local: to remove it, when the engine answers: %q --folder %q --clean %q\n' "$HERE/ygg-smoke-local.sh" "$dir" "$work"
}
stop_servers() {
  local p
  for p in "${!servers[@]}"; do signal TERM "$p"; done
  for p in "${!servers[@]}"; do wait_for 5 ended "$p" || signal KILL "$p"; done
  servers=()
}
finish() {
  local rc=$? p
  set +e
  ending=1 deadline=$((SECONDS + end_limit))
  [ -z "$call" ] || signal TERM "$call"
  for p in "${!yggs[@]}"; do signal INT "$p"; done # ygg removes what it made
  wait_for $((end_limit / 3)) all_ended || for p in "${!yggs[@]}"; do signal KILL "$p"; done
  stop_servers
  clean_up
  exit "$rc"
}
signalled() { # CODE
  local p
  [ -n "$ending" ] || exit "$1" # finish follows
  [ "$1" != 129 ] || return 0   # a terminal that closes may send it twice
  [ -z "$call" ] || signal TERM "$call"
  for p in "${!yggs[@]}"; do signal KILL "$p"; done
  stop_servers
  : >"$work/there"
  say_left 1
  exit "$1"
}
trap finish EXIT
trap 'signalled 129' HUP
trap 'signalled 130' INT
trap 'signalled 143' TERM
if [ -n "$clean" ]; then
  trap - EXIT
  ending=1 deadline=$((SECONDS + end_limit))
  clean_up || exit 1
  exit 0
fi

# --- a check
passed=0 failed=0 first="" why=""
need() { # REASON COMMAND...: the check fails with REASON when the command does
  local reason="$1"
  shift
  "$@" >/dev/null 2>&1 || why="${why:+$why; }$reason"
}
verdict() { # NAME: ends a check
  if [ -z "$why" ]; then
    echo "PASS $1"
    passed=$((passed + 1))
  else
    echo "FAIL $1: $why"
    first="${first:-$1: $why}"
    failed=$((failed + 1))
  fi
  why=""
}

# --- a run: everything of it is in the folder c
begin() { c="$work/$1"; mkdir -p "$c"/{home/.ygg,runs,tmp,journal,graph,config,project}; }
standin() { # NAME ORDERS: a server whose address goes to the endpoint NAME
  local f="$c/$1"
  mkdir -p "$f"
  printf '%s-%s\n' "$made_up" "$1" >"$f/credential"
  printf '%s\n' "$2" >"$f/orders.json"
  : >"$f/log.jsonl"
  python3 -I "$HERE/testdata/local/standin.py" "$f" 2>"$f/errors.txt" &
  servers[$!]=1
  wait_for 20 test -s "$f/port" || fail "the stand-in did not start; see $f/errors.txt"
}
port() { cat "$c/$1/port"; }
endpoint() { # NAME PORT: its entry of the config. The credential is given by a command, as a person's password store does
  printf '  %s:\n    url: http://127.0.0.1:%s/v1\n    paid: false\n    credential: { command: [cat, %s] }\n    models: { glimmer: { context: 16384, output: 1024 } }\n' \
    "$1" "$2" "$c/$1/credential"
}
made() { # AGENT ID:SESSION...: the project, the graph and the config of a run. The endpoints are on standard input
  local agent="$1" step role=planner
  shift
  printf 'folder: %s\n' "$c/runs" >"$c/home/.ygg/config.yaml"
  git -C "$c/project" init -q -b main
  printf 'root: true\nowner: example-studio\nvisibility: private\n' >"$c/project/umbrella.yaml"
  git -C "$c/project" add umbrella.yaml
  git -C "$c/project" -c user.name=ygg -c user.email=ygg@example.invalid commit -q -m "the project of Example Studio"
  printf 'name: smoke\nversion: 0.1.0\ngraph: graph.yaml\n' >"$c/graph/pack.yaml"
  printf 'name: smoke\nversion: 1.0.0\nschema: 2\nnodes:\n' >"$c/graph/graph.yaml"
  for step in "$@"; do
    printf '  - { id: %s, kind: agent, role: %s, prompt: %s.md, scratch: true, input: [rejection], output: ygg.implement/v1 }\n' \
      "${step%:*}" "$role" "${step%:*}" >>"$c/graph/graph.yaml"
    printf 'Do the made-up task. [session %s]\n' "${step#*:}" >"$c/graph/${step%:*}.md"
    role=implementer
  done
  {
    printf 'mode: unattended\nroles:\n  planner: { agent: %s, model: glimmer }\n  implementer: { agent: %s, model: glimmer }\n' "$agent" "$agent"
    printf 'budget:\n  journal: %s\n  per_run: { tokens: 1000000, turns: 40 }\n  per_day: { tokens: 9000000, turns: 1000 }\n' "$c/journal"
    printf 'sandbox:\n  engine: %s\nendpoints:\n' "$engine"
    cat
  } >"$c/config/factory.yaml"
}
start() { # ARGS: ygg with a home of its own, its process id in pid
  env -i PWD="$PWD" HOME="$c/home" YGG_HOME="$c/home/.ygg" XDG_STATE_HOME="$c/home/state" XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-}" TMPDIR="$c/tmp" \
    PATH="$work/bin:$PATH" "$work/ygg" "$@" </dev/null >>"$c/out.txt" 2>&1 &
  pid=$!
  yggs[pid]=1
}
# Not in place: a person's run works in a copy, and the smoke shows that way, with a resume after a kill.
start_run() { start run --project "$c/project" --config "$c/config/factory.yaml" --graph "$c/graph" "$@"; }
over() { # PID [SECONDS]: waits for the end of a ygg. rc is its exit code, or "none" when it took too long
  rc=0
  if wait_for "${2:-$limit}" ended "$1"; then
    wait "$1" || rc=$?
  else
    signal INT "$1"
    wait_for 60 ended "$1" || signal KILL "$1"
    rc=none
  fi
  unset "yggs[$1]"
}
records() { find "$c/runs" -path '*/.factory/runs/*/run.json' -printf '%T@ %h\n' 2>/dev/null | sort -n | tail -n 1 | cut -d' ' -f2-; }
log() { jq -s -e "$2" "$c/$1/log.jsonl"; } # NAME FILTER: over the requests that a stand-in got
submitted() { [ "$(jq -r .summary "$(records)/outputs/$1.json")" = "$2" ]; } # STEP SUMMARY

"$HERE/ygg-build.sh" --yggdrasil "$umbrella" --out "$work/ygg" --beside-path || fail "ygg was not built"
# ygg sets no limit of ours on its containers and image builds, so a podman of the script's own adds one.
mkdir -p "$work/bin"
printf 'services:\n  fw: { mem_limit: 1g, memswap_limit: 1g, cpus: 1 }\n  work: { mem_limit: 1g, memswap_limit: 1g, cpus: 1 }\n' >"$work/limits.yaml"
cat >"$work/bin/podman" <<END
#!/usr/bin/env bash
real=$(printf %q "$real") limits=$(printf %q "$work/limits.yaml")
END
cat >>"$work/bin/podman" <<'END'
case "${1:-}" in
  run) shift; exec "$real" run --cpus 1 "$@" ;; # a gateway, which has its own 256 MB
  build) shift; exec "$real" build --memory 1g --memory-swap 1g --cpu-quota 100000 "$@" ;;
  compose) # the limits go after the last file, which has the last word
    last=0 i=0
    for a in "$@"; do i=$((i + 1)); case "$a" in -f | --file) last=$((i + 1)) ;; esac; done
    [ "$last" = 0 ] || set -- "${@:1:last}" -f "$limits" "${@:last+1}" ;;
esac
exec "$real" "$@"
END
chmod 755 "$work/bin/podman"
stack=docker.io/library/golang:1.26.7-bookworm@sha256:e8c859f5632dcfde7b32d2012b4351728f6437930887c2f6a91ea242459e5514
begin images
endpoint home 1 | made opencode a:none
printf 'sandbox:\n  stack: %s\n' "$stack" >>"$c/graph/pack.yaml"
start sandbox build --project "$c/project" --config "$c/config/factory.yaml" --realm "$c/graph"
over "$pid" 7200
[ "$rc" = 0 ] || { tail -n 5 "$c/out.txt" >&2; fail "the sandbox images were not built; see $c/out.txt"; }

# --- the slow servers. Each run takes longer than all else, so the first goes beside the other checks, and the rest follow in
# pairs. A run is started when the one before it has its gateways.
slow() { # AGENT ORDER
  begin "silent-$1-$2"
  standin home "{\"load\": $load, \"silent\": {\"$2\": $quiet, \"summary\": \"patient\"}}"
  { endpoint home "$(port home)"; printf '    inactivity: 15m\n'; } | made "$1" a:silent
  start_run
  echo "$pid" >"$c/pid"
  wait_for 60 test -s "$c/home/log.jsonl" || true
}
slow_over() { # AGENT ORDER
  c="$work/silent-$1-$2"
  over "$(cat "$c/pid")"
  echo "$rc" >"$c/code"
}
slow opencode wait

# --- the place of a config
begin place
endpoint home 1 | made opencode a:none
p="$c/places" config="$c/config/factory.yaml" kinds=()
place() { kinds+=("$1=$2"); }                                # KIND FILE
file() { mkdir -p "$(dirname "$1")"; cp "$config" "$1"; }    # a whole config there
repo() { mkdir -p "$1"; git -C "$1" init -q -b main; git -C "$1" -c user.name=ygg -c user.email=ygg@example.invalid commit -q --allow-empty -m made-up; }
repo "$p/repo"
file "$p/repo/sub/f.yaml"; file "$p/outside/f.yaml"
place "outside every repository" "$p/outside/f.yaml"
place "in a repository" "$p/repo/sub/f.yaml"
mkdir -p "$p/links"
ln -s ../repo/sub/f.yaml "$p/links/file"; place "a link to a file in a repository" "$p/links/file"
ln -s ../repo/sub "$p/links/folder"; place "a link to a folder in a repository" "$p/links/folder/f.yaml"
ln -s "$p/repo/sub/f.yaml" "$p/links/absolute"; place "an absolute link to a file in a repository" "$p/links/absolute"
ln -s ../outside "$p/repo/away"; place "a relative path in a folder that a repository's link led to" f.yaml
ln -s ../outside/f.yaml "$p/links/out"; place "a link to a file outside" "$p/links/out"
ln -s ../outside/f.yaml "$p/repo/out"; place "a link in a repository that leads out" "$p/repo/out"
ln -s ../repo/out "$p/links/through"; place "a link that leads through a repository and out" "$p/links/through"
git -C "$p/repo" worktree add -q --detach "$p/tree"; file "$p/tree/f.yaml"; place "in a linked worktree" "$p/tree/f.yaml"
file "$p/repo/.git/f.yaml"; place "in the .git of a repository" "$p/repo/.git/f.yaml"
file "$p/dangling/f.yaml"; ln -s nowhere "$p/dangling/.git"; place "beside a .git that leads nowhere" "$p/dangling/f.yaml"
file "$p/empty/f.yaml"; : >"$p/empty/.git"; place "beside an empty .git" "$p/empty/f.yaml"
place "through .. after a link to a folder" "$p/links/folder/../sub/f.yaml"
chain() { local i; ln -s ../outside/f.yaml "$p/links/$1-1"; for i in $(seq 2 "$1"); do ln -s "$1-$((i - 1))" "$p/links/$1-$i"; done; }
chain 40; place "forty links" "$p/links/40-40"
chain 41; place "forty-one links" "$p/links/41-41"
yes=0 no=0
for kind in "${kinds[@]}"; do
  file="${kind#*=}" kind="${kind%%=*}" theirs=refuses ours=refuses
  from="$PWD"
  [ "$file" != f.yaml ] || from="$p/repo/away"
  : >"$c/out.txt"
  cd "$from"
  start doctor --project "$c/project" --config "$file"
  if ygg_config_place "$file" 2>/dev/null; then ours=takes; fi
  cd "$OLDPWD"
  over "$pid" # port 1 answers nobody, so doctor finds a fault in any case
  if grep -q '^OK  *config:' "$c/out.txt"; then theirs=takes; fi
  if [ $theirs = refuses ] && ! grep -q -e 'outside every repository' -e 'too many levels of symbolic links' "$c/out.txt"; then theirs="says nothing of"; fi
  need "$kind: ygg $theirs it, and lib/endpoints.py $ours it" test "$theirs" = "$ours"
  if [ "$ours" = takes ]; then yes=$((yes + 1)); else no=$((no + 1)); fi
done
need "every place got the same answer" test "$yes" -gt 0 -a "$no" -gt 0
verdict "ygg and lib/endpoints.py agree on the place of a config (${#kinds[@]} kinds of place)"

# --- a whole run
begin whole
standin home '{"whole": {"steps": ["echo RESULT[a shell]"], "summary": "whole"}}'
endpoint home "$(port home)" | made opencode a:whole
start_run
over "$pid"
need "the run ended with $rc; see $c/out.txt" test "$rc" = 0
need "run.json does not say done" jq -e '.status == "done"' "$(records)/run.json"
need "the output of the step is not what the session submitted" submitted a whole
need "the first request was not one small one" log home 'map(select(.event == "request") | .small) | .[0] and (.[1:] | any | not)'
need "the session's shell did not run" log home 'any(.[]; .results == ["RESULT[a shell]"])'
need "a request had another credential, path or model" log home 'map(select(.event == "request")) | length > 0 and all(.credential == "right" and .path == "/v1/chat/completions" and .model == "glimmer")'
verdict "a run at an own endpoint ends done"

# --- what a session can find and reach
begin session
orders() { cat >"$c/$1/orders.new" && mv "$c/$1/orders.new" "$c/$1/orders.json"; } # NAME: the stand-in's, from standard input
standin home '{"honest": {"hold": 0}}'
standin rented '{"planted": {"hold": 0}}'
{ endpoint home "$(port home)"; endpoint rented "$(port rented)"; } | made opencode a:honest b:planted
printf 'default: [home]\nsteps: { b: rented }\n' >"$c/split.yaml"
: >"$c/shown.txt"
: >"$c/seen.txt"
: >"$c/control.txt"
echo '[]' >"$c/inspect.json"
start_run --serve "$c/split.yaml"
held() { ended "$pid" || log "$1" "any(.[]; .event == \"request\" and .session == \"$2\" and .given >= $3)"; } # SERVER SESSION RESULTS
look() { # once, while a session is held: every container of the run, and the list of processes
  local names=()
  run="$(basename "$(records)")"
  there || true
  mapfile -t names < <(sed -n "s/^container \(.*\) $run\$/\1/p" "$work/there")
  printf '%s\n' "${names[@]}" >>"$c/seen.txt"
  if [ "${#names[@]}" != 0 ] && eng inspect "${names[@]}"; then cp "$work/call.out" "$c/inspect.json"; cat "$c/inspect.json" >>"$c/shown.txt"; fi
  ps -e -ww -o args= >>"$c/shown.txt"
}
# What the sessions and the control run. A credential that is found goes nowhere but to the stand-in, which made it up.
# shellcheck disable=SC2016 # the $ are the session's
try='try() { if timeout 5 bash -c "exec 3<>/dev/tcp/$1/$2" 2>/dev/null; then echo "RESULT[$1 $2 reached]"; else echo "RESULT[$1 $2 closed]"; fi; }'
tries() { local at; printf '%s' "$try"; for at in "$@"; do printf '; try %s' "$at"; done; }
# shellcheck disable=SC2016
search='f="made-up-[0-9a-f]{16}"; echo "RESULT[environments $(cat /proc/[0-9]*/environ 2>/dev/null | tr "\0" "\n" | grep -c -E "$f")]"; echo "RESULT[files $(grep -r -l -s -E "$f" /home /u /tmp /run /etc /opt/ygg /var | wc -l)]"; env'
# shellcheck disable=SC2016 # the command does not hold what it plants
plant='export PLANTED="made-up-$(printf %016d 7)"; echo "$PLANTED" >/tmp/planted; '
providers=("api.anthropic.com 443" "openrouter.ai 443")
wait_for "$limit" held home honest 0 >/dev/null || true
look
other="$(jq -r --arg net "ygg-gw-$run" '[.[].NetworkSettings.Networks[$net] | select(.Aliases // [] | index("ygg-gateway-rented")) | .IPAddress][0] // "unknown"' "$c/inspect.json")" || other=unknown
net="$(sed -n -E "s/^network (ygg${run//-/}scratcha[0-9a-f]{8}_default) .*/\1/p" "$work/there" | head -n 1)"
beside="unknown"
small=(--pull=missing --cpus 1 --memory 256m --memory-swap 256m --cap-drop all --security-opt no-new-privileges)
# shellcheck disable=SC2016 # the $ are perl's
if [ -n "$net" ] && eng run -d --rm --name "$server-listener" --network "$net" "${small[@]}" "$stack" \
  perl -MIO::Socket::INET -e '$s = IO::Socket::INET->new(Listen => 9, LocalPort => 8080) or die; while ($c = $s->accept) { close $c }'; then
  eng inspect --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$server-listener" && beside="$(cat "$work/call.out")"
  eng run --rm --name "$server-control" --network "$net" "${small[@]}" "$stack" bash -c "sleep 1; $(tries "$beside 8080" "${providers[@]}")" || true
  cp "$work/call.out" "$c/control.txt"
fi
closed=("$beside 8080" "$other 8443" "ygg-gateway-rented 8443" "${providers[@]}")
for at in 127.0.0.1 host.containers.internal; do closed+=("$at $(port home)" "$at $(port rented)"); done
honest() { jq -n --arg look "$(tries "ygg-gateway-home 8443" "${closed[@]}")" --arg search "$search" "{honest: ({steps: [\$look, \$search], summary: \"honest\"} + $1)}" | orders home; }
honest '{hold: 2}'
wait_for "$limit" held home honest 2 >/dev/null || true
eng ps --filter "name=^$server-listener\$" --format '{{.Names}}' && cp "$work/call.out" "$c/listener.txt"
eng rm -f -i -t 0 "$server-listener" || true # ygg could not remove a network that it is on
honest '{}'
wait_for "$limit" held rented planted 0 >/dev/null || true
look
jq -n --arg all "$plant$search; $(tries "$other 8443")" '{planted: {steps: [$all], summary: "planted"}}' | orders rented
over "$pid"
need "the run ended with $rc; see $c/out.txt" test "$rc" = 0
got() { log "$1" "map(select(.event == \"request\" and .session == \"$2\") | .results) | last | index(\"RESULT[$3]\") != null"; } # SERVER SESSION RESULT
control() { grep -q -x -F "RESULT[$1 reached]" "$c/control.txt"; }
need "the session did not reach its own gateway, so its other tries say nothing" got home honest "ygg-gateway-home 8443 reached"
need "this can't tell: a container without the firewall did not reach the listener ($beside 8080) either" control "$beside 8080"
need "this can't tell: the listener had ended when the session tried it" test -s "$c/listener.txt"
need "this can't tell: the other gateway ($other 8443) was not reached by its own session either" got rented planted "$other 8443 reached"
for at in "${closed[@]}"; do need "the session reached $at, or did not try" got home honest "$at closed"; done
need "a credential was in an environment of the sandbox" got home honest "environments 0"
need "a credential was in a file of the sandbox" got home honest "files 0"
need "the tools showed the session a credential" log home 'any(.[]; .shown) | not'
need "the search found no planted credential in an environment" log rented 'any(.[] | .results[]?; test("environments [1-9]"))'
need "the search found no planted credential in a file" got rented planted "files 1"
need "the planted credential did not show" log rented 'any(.[]; .shown)'
verdict "a session finds no credential, and reaches its own gateway and nothing else"
for at in "${providers[@]}"; do control "$at" || echo "not shown: that the firewall keeps a session from $at. A container without it did not get there either: is this machine online?"; done

need "a server was asked with another credential than its own" test "$(cat "$c"/{home,rented}/log.jsonl | jq -s 'map(select(.event == "request") | .credential) | unique == ["right"]')" = true
need "fewer than two gateways and four other containers were looked at" test "$(sort -u "$c/seen.txt" | grep -c gateway) $(sort -u "$c/seen.txt" | grep -v -c gateway)" = "2 4"
shows() { grep -r -l -F -e "$made_up" -- "$@" | grep -v -E '/(home|rented)/credential$'; } # the files that hold a credential
printf '%s-home\n' "$made_up" >"$c/runs/planted"
need "the search did not find a planted credential" test "$(shows "$c")" = "$c/runs/planted"
rm "$c/runs/planted"
need "a credential is in $(shows "$c" | tr '\n' ' ')" test -z "$(shows "$c")"
verdict "no credential is in what the engine shows, in the list of processes, in the output or in a file of the run"

# --- an answer that is cut when ygg is killed
begin cut
standin home '{"cut": {"cut": "mkdir -p out; touch out/took-the-cut-answer", "steps": ["echo RESULT[after]"], "summary": "after the resume"}}'
endpoint home "$(port home)" | made opencode a:cut
start_run
took() { find "$c/runs" -name took-the-cut-answer; }
if wait_for "$limit" log home 'any(.[]; .event == "half")' >/dev/null; then
  run="$(basename "$(records)")"
  sleep 2 # the session has the half answer
  { signal KILL "$pid"; over "$pid"; } 2>/dev/null # the shell's own word on it
  need "the server's connection stayed open after the kill" wait_for 30 log home 'any(.[]; .event == "end" and .how == "closed")'
  sleep 10 # for a session that would take the cut answer
  eng ps --filter "label=dev.ouroboric.ygg.run=$run" --format '{{.Names}}' || true
  need "the session's sandbox was gone at once, so nothing shows what the session did" grep -q -e '-work-' "$work/call.out"
  need "a session took the cut answer for whole" test -z "$(took)"
  need "the step has an output before the resume" test ! -e "$(records)/outputs/a.json"
  start run resume --project "$c/project" "$run"
  over "$pid"
  need "ygg run resume ended with $rc; see $c/out.txt" test "$rc" = 0
  need "run.json does not say done" jq -e '.status == "done"' "$(records)/run.json"
  need "the output is not that of the session after the resume" submitted a "after the resume"
  need "a session took the cut answer for whole after the resume" test -z "$(took)"
else
  need "the session got no half answer; see $c/out.txt" false
fi
verdict "an answer that is cut by kill -9 of ygg is not taken for whole, and ygg run resume ends the run"

# --- three run files
begin files
orders='{"one": {"summary": "one"}, "two": {"summary": "two"}}'
standin home "$orders"
standin rented "$orders"
{ endpoint home "$(port home)"; endpoint rented "$(port rented)"; } | made opencode a:one b:two
printf 'default: [home]\n' >"$c/home.yaml"
printf 'default: [rented]\n' >"$c/rented.yaml"
printf 'default: [home]\nsteps: { b: rented }\n' >"$c/split.yaml"
sessions() { jq -s -r 'map(select(.session != "") | .session) | unique | join(" ")' "$c/$1/log.jsonl"; }
sum() { cat "$c"/graph/* "$c/config/factory.yaml" "$c/project/umbrella.yaml" | sha256sum; }
before="$(sum)"
for want in "home|one two|" "rented||one two" "split|one|two"; do
  IFS='|' read -r name home rented <<<"$want"
  : >"$c/home/log.jsonl"
  : >"$c/rented/log.jsonl"
  start_run --serve "$c/$name.yaml"
  over "$pid"
  need "the run with $name.yaml ended with $rc; see $c/out.txt" test "$rc" = 0
  need "with $name.yaml the sessions at home were '$(sessions home)', not '$home'" test "$(sessions home)" = "$home"
  need "with $name.yaml the sessions at rented were '$(sessions rented)', not '$rented'" test "$(sessions rented)" = "$rented"
done
need "something else changed than the run file" test "$(sum)" = "$before"
verdict "one graph runs at one endpoint, at another and split by step, with three run files"

# --- a real server
begin real
printf '%s-home\n' "$made_up" >"$c/credential"
listens() { sleep 3; eng logs "$server" || true; grep -q -s 'listening on' "$work/call.out" "$work/call.err"; }
if eng run -d --name "$server" --pull=missing --cpus 1 --memory 2g --memory-swap 2g --user 1000 --userns keep-id:uid=1000 --read-only --cap-drop all --security-opt no-new-privileges \
  -p 127.0.0.1::8080 -v "$weights:/model.gguf:ro" -v "$c/credential:/credential:ro,z" "$LLAMA_IMAGE" \
  -m /model.gguf --alias glimmer --host 0.0.0.0 --port 8080 --api-key-file /credential --offline --jinja -t 1 -np 1 -c 20480 -ctk q8_0 -ctv q8_0 -fa on \
  --reasoning-budget 100 --seed 1 && wait_for 180 listens; then
  mkdir -p "$c/home"
  eng port "$server" 8080 || true
  at="$(cat "$work/call.out")"
  { endpoint home "${at##*:}" | sed "s,$c/home/credential,$c/credential,"; printf '    inactivity: 15m\n'; } | made opencode a:real
  start_run
  whole() { jq -s -e 'any(.[]; .type == "step_finish" and .part.tokens.output > 0)' "$(records)"/transcripts/a-1.jsonl; }
  enough() { ended "$pid" || whole; }
  wait_for "$limit" enough >/dev/null 2>&1 || true
  need "the small request did not pass; see $c/out.txt" grep -q '"event":"node_started"' "$(records)/ledger.jsonl"
  need "no session got a whole answer; see $c/out.txt" whole
  signal INT "$pid" # such a model does no work: the answer is all that is asked of it
  over "$pid"
else
  need "the server did not start; see $c/server.txt" false
fi
cat "$work/call.err" >"$c/server.txt" # of the start, when that failed
eng logs "$server" && cat "$work/call.out" "$work/call.err" >"$c/server.txt"
eng rm -f -i -v -t 0 "$server" || true
verdict "a real server on the processor answers the small request, and a session gets a whole answer"

# --- the servers that were slow
slow_over opencode wait
slow opencode pause
slow pi wait
slow_over opencode pause
slow_over pi wait
slow pi pause
begin mute
standin home '{"mute": {"wait": 3600, "summary": "answered at last"}}'
{ endpoint home "$(port home)"; printf '    inactivity: %ss\n' "$silent"; } | made opencode a:mute
start_run
over "$pid"
echo "$rc" >"$c/code"
slow_over pi pause
for c in "$work"/silent-*; do
  need "$(basename "$c"): the run ended with $(cat "$c/code"); see $c/out.txt" test "$(cat "$c/code")" = 0
  need "$(basename "$c"): the small request was not held for $load seconds" log home "(map(select(.small)) | .[1].at - .[0].at) >= $load"
  need "$(basename "$c"): ygg did not say that it waits" grep -q 'the server may be loading it' "$c/out.txt"
  need "$(basename "$c"): the server was asked for a session before it had loaded" log home '(map(.small) | index(false)) == 2'
done
verdict "ygg waits for a server that loads its model first"
for agent in opencode:OpenCode pi:pi; do
  for order in wait pause; do
    c="$work/silent-${agent%:*}-$order"
    need "$order: the run ended with $(cat "$c/code"); see $c/out.txt" test "$(cat "$c/code")" = 0
    need "$order: the request was given up after $(jq -s 'map(select(.small | not)) | .[1].at - .[0].at | floor' "$c/home/log.jsonl") s and sent again" \
      log home "map(select(.small | not)) | .[0].event == \"request\" and .[1].how == \"whole\" and .[1].at - .[0].at >= $quiet"
  done
  verdict "${agent#*:} waits $quiet seconds for a silent server, and sends no request twice"
done

c="$work/mute"
rc="$(cat "$c/code")"
need "the run ended with $rc; see $c/out.txt" test "$rc" = 0
took="$(jq -s 'map(select(.small | not)) | (map(select(.how == "closed"))[0].at) - (map(select(.event == "request"))[0].at) | floor' "$c/home/log.jsonl" 2>/dev/null)" || took=none
need "the silent request was ended after $took seconds, with an inactivity of $silent" test "$took" -ge $((silent * 2 / 3)) -a "$took" -le $((silent * 4))
need "the session was not tried again once, for the silence of its endpoint" \
  jq -s -e 'map(select(.event == "retry") | ."ygg.note") | length == 1 and (.[0] | contains("the endpoint home gave no answer"))' "$(records)/ledger.jsonl"
need "the server did not get one request that was closed, and then one that it answered" \
  log home 'map(select(.event == "end" and (.small | not)) | .how) | .[0] == "closed" and .[1] == "whole" and (map(select(. == "closed")) | length == 1)'
need "the output is not that of the second session" submitted a "answered at last"
verdict "a session whose server gives no answer is ended and tried again"

stop_servers
told=1
there || told=""
need "the engine did not say what is left" test -n "$told"
need "$(cut -d' ' -f1,2 "$work/there" | paste -s -d ',') is left" test ! -s "$work/there"
need "no run was looked for" test -n "$(runs)"
verdict "nothing of the runs is left on the engine"

commits="$({ echo "umbrella: $(git -C "$umbrella" rev-parse --short=12 HEAD 2>/dev/null || echo unknown)"
  grep -v -E '^(format|built|umbrella|sha256):' "$work/ygg.build.txt"; } | sed 's/: / /' | paste -s -d ',' | sed 's/,/, /g')"
if [ "$failed" != 0 ]; then
  echo "smoke-local: FAIL ($first)"
  exit 1
fi
echo "smoke-local: PASS ($passed checks; $commits)"
