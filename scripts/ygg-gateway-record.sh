#!/usr/bin/env bash
# The recording that the gateway of Claude Code gets its lists from (change credential-gateway-claude-code, R17): the
# pinned program, with the flags of Gleipnir's adapter, through a gateway that records what passes.
#   ygg-gateway-record.sh --stand-in            the part with a made-up credential and a stand-in provider. It costs
#                                               nothing, nothing leaves the machine, and it proves the protections too
#   ygg-gateway-record.sh --provider --token-command 'CMD ARGS'
#                                               the part with the subscription: it COSTS, and prints an estimate first.
#                                               The credential is the first line that CMD prints
#   ygg-gateway-record.sh --provider            the same; the credential is CLAUDE_CODE_OAUTH_TOKEN of this shell
#   ygg-gateway-record.sh --provider --estimate print the estimate for the chosen sessions and stop
#   ygg-gateway-record.sh --lists FILE [DIR...] write the lists into FILE from the records in each DIR (default: every
#                                               folder of scripts/testdata/gateway/records) and print what is new, what
#                                               is gone and which session showed each entry. It needs no engine
#   ygg-gateway-record.sh --clean               remove what a killed recording left: containers, network and work
#                                               folder, by name. It ends a recording that still runs under that name too.
#                                               It keeps the model file in ~/.cache/ygg-gateway-record and the image of the
#                                               server (LLAMA_IMAGE in testdata/gateway/llama.env): remove them by hand
# OpenCode and pi, at one kind of endpoint (change model-endpoints, R16):
#   ygg-gateway-record.sh --stand-in --program opencode|pi --endpoint openrouter|own [--gleipnir DIR]
#                                               the free part: the program with its command from Gleipnir's adapter, against
#                                               a stand-in that answers in each known style of reasoning
#   ygg-gateway-record.sh --provider --program opencode|pi --endpoint openrouter --limit USD [--gleipnir DIR]
#                                               the part against OpenRouter: it COSTS. Only a person at a terminal starts it,
#                                               and types yes once the prices are there. The credential is
#                                               OPENROUTER_API_KEY of this shell, or --token-command. Each end, Ctrl-C
#                                               included, says what was spent and which sessions are still to be recorded
#   ygg-gateway-record.sh --provider --program opencode|pi --endpoint own [--gleipnir DIR]
#                                               the free part with a real server: a llama-server that this script starts on the
#                                               internal network, with no graphics card and at most 2 GB. Its image and its
#                                               model are in testdata/gateway/llama.env. The model file is kept in
#                                               ~/.cache/ygg-gateway-record. No credential of yours is read
#   ygg-gateway-record.sh --lists FILE --program opencode|pi --endpoint openrouter|own
#                                               the lists of that program there. With DIRs, those say which program it is
#   --gleipnir DIR             the checkout of Gleipnir whose adapter gives the flags and the config (default: the leaf of
#                              this umbrella). It must have no uncommitted change, since the record keeps its commit. The
#                              image must run the version that it pins
#   --limit USD                the most that the recording may cost, 1 dollar at most; no default. A request that could pass
#                              it is not sent, and the recording ends there. An error that may have cost something counts as the
#                              most that the request may cost. It holds for one start: a second one has its own
#   --only, --skip, --jobs, --image, --out, --folder, --name and --estimate are as below, and so is --model, which takes the
#   endpoint's own name for a model with plain reasoning. --aliases and --full-names are Claude Code's alone. The names of
#   the sessions are in testdata/gateway/openai-sessions.py
# With --stand-in and --provider:
#   --only NAME, --skip NAME   choose sessions, repeatable: pair picture task reviewer compact alias-<name> full-<name>
#                              subagent no-oauth. The part with the stand-in has more, which only made-up answers can
#                              cause: thinking redacted two-tools empty-text read-pdf read-pdf-pages read-notebook
#                              tool-fails broken-stream refuse-<status> refuse-413-picture long compact-twice tools-<model> large-<model>
#   --model M (sonnet)         the model of the sessions that name none
#   --aliases A,B (sonnet,opus) and --full-names A,B (claude-sonnet-5; with the stand-in also
#                              claude-opus-5-5,claude-sonnet-5-5): one short session for each
#   --jobs N (3)               how many sessions run at once: 1, 2 or 3. The two of the pair always run together
#   --image REF                the sandbox image that holds the program (default: the newest localhost/ygg-work
#                              that runs it). When the pin moves, name the one that was built with the new version
#   --out DIR                  an empty or new folder for the records (default: a new folder under $TMPDIR)
# With all but --lists:
#   --folder DIR               the work folder (ygg-engine.sh)
#   --name NAME (ygg-gateway-record)  what the containers and the network are called, so that two can run side by side
# No agent and no model can get the credential. It is written to one pipe and nowhere else: never to a file, an argument,
# an environment of a container or the output. One that is empty, short, malformed or an API key is refused here, before
# the gateway starts, and by the gateway too. Records hold names, types, model names and statuses; no body, text, usage
# figure, address or identifier (testdata/gateway/recorder.js). A 401 from the provider ends the recording at once.
# A credential that comes from the shell's variable also stays in the first environment of this script, which programs of
# the same user can read while it runs. --token-command avoids that.
# Exit: 0 every chosen session gave its result, or the lists are written; 1 a session or a proof failed, or the lists need
# a person's decision (nothing is written then); 2 refused before a session was started.
set -uo pipefail; set +xa; ulimit -c 0
# The credential leaves the environment first, so that no program started below inherits it. A shell may have exported one
# of the names that hold it here.
unset cred router made token
cred="${CLAUDE_CODE_OAUTH_TOKEN:-}"; unset CLAUDE_CODE_OAUTH_TOKEN
router="${OPENROUTER_API_KEY:-}"; unset OPENROUTER_API_KEY
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA="$HERE/testdata/gateway"
die() { echo "ygg-gateway-record: $1" >&2; exit "${2:-2}"; }
usage() { sed -n '2,/^set /p' "$0" | sed -n 's/^# \{0,1\}//p' >&2; exit 2; }
part="" estimate_only="" cmd="" only=" " skip=" " model="" full="" jobs=3 aliases="" program="" endpoint="" gleipnir="" limit="" OUT="" IMG="" folder=() P=ygg-gateway-record lists="" dirs=()
need() { [ -n "${2:-}" ] || die "$1 needs a value"; }
choose() { [ -z "$part" ] || die "choose one of --stand-in, --provider, --lists and --clean"; part="$1"; }
while [ $# -gt 0 ]; do
  case "$1" in
  --stand-in | --provider | --clean) choose "${1#--}"; shift ;;
  --lists) need "$@"; choose lists; lists="$2"; shift 2 ;;
  --estimate) estimate_only=1; shift ;;
  --token-command) need "$@"; cmd="$2"; shift 2 ;;
  --only) need "$@"; only+="$2 "; shift 2 ;;
  --skip) need "$@"; skip+="$2 "; shift 2 ;;
  --model) need "$@"; model="$2"; shift 2 ;;
  --full-names) need "$@"; full="$2"; shift 2 ;;
  --jobs) need "$@"; jobs="$2"; shift 2 ;;
  --aliases) need "$@"; aliases="$2"; shift 2 ;;
  --program) need "$@"; program="$2"; shift 2 ;;
  --endpoint) need "$@"; endpoint="$2"; shift 2 ;;
  --gleipnir) need "$@"; gleipnir="$2"; shift 2 ;;
  --limit) need "$@"; limit="$2"; shift 2 ;;
  --image) need "$@"; IMG="$2"; shift 2 ;;
  --out) need "$@"; OUT="$2"; shift 2 ;;
  --folder) need "$@"; folder=(--folder "$2"); shift 2 ;;
  --name) need "$@"; P="$2"; shift 2 ;;
  -*) usage ;;
  *) dirs+=("$1"); shift ;;
  esac
done
[ -n "$part" ] || usage
if [ -n "$program$endpoint" ]; then
  [[ $program == opencode || $program == pi ]] || die "--program is opencode or pi, and goes with --endpoint"
  [[ $endpoint == openrouter || $endpoint == own ]] || die "--endpoint is openrouter or own, and goes with --program"
  [ -z "$aliases$full" ] || die "--aliases and --full-names are for Claude Code alone"
  cred="$router" what="$program" token=OPENROUTER_API_KEY
  # An endpoint of the operator's own has no name of its own here: the stand-in takes this one.
  if [ "$endpoint" = openrouter ]; then HOST=openrouter.ai PREFIX=/api/v1; else HOST=endpoint.internal PREFIX=/v1; fi
else
  [ -z "$gleipnir$limit" ] || die "--gleipnir and --limit go with --program"
  what="Claude Code" token=CLAUDE_CODE_OAUTH_TOKEN HOST=api.anthropic.com PREFIX=""
  : "${model:=sonnet}" "${aliases:=sonnet,opus}"
fi
unset router
server="" # with a server of its own the credential is made up, as with the stand-in
if [ -n "$program" ] && [ "$part$endpoint" = providerown ]; then server=1 jobs=1; : "${model:=local-model}"; fi
[ "$part" = provider ] && [ -z "$server" ] || cred=""
[ -z "$cmd" ] || { [ "$part" = provider ] && [ -z "$server" ]; } || die "--token-command goes with --provider alone"
[ ${#dirs[@]} -eq 0 ] || [ "$part" = lists ] || usage

if [ "$part" = lists ]; then
  [ ${#dirs[@]} -eq 0 ] || [ -z "$program" ] || die "the records of a folder say which program they are of: leave out --program and --endpoint"
  if [ ${#dirs[@]} -eq 0 ]; then
    for d in "$DATA"/records/*/; do
      of="$(sed -nE 's/.*"program": "([a-z]+)", "endpoint": "([a-z]+)".*/\1 \2/p' "${d}about.json" 2>/dev/null)"
      [ ! -d "$d" ] || [ "$of" != "${program:+$program $endpoint}" ] || dirs+=("${d%/}")
    done
  fi
  [ ${#dirs[@]} -gt 0 ] || die "there are no such records in $DATA/records"
  exec python3 -I "$DATA/lists.py" "$lists" "${dirs[@]}"
fi

[[ $P =~ ^[a-z0-9][a-z0-9-]{0,40}$ ]] || die "--name has only small letters, digits and -"
[[ $P- != *-s-* ]] || die "--name must not hold -s-, nor end in -s: that is how a session's container is told from another recording"
NET="$P-net"; GW="$P-gateway"; SI="$P-standin"
[[ $jobs == [123] ]] || die "--jobs is 1, 2 or 3"
if [ -n "$program" ] && [ "$part" = provider ] && [ -z "$server" ]; then
  [[ $limit =~ ^(0?\.[0-9]{1,4}|0|1|1\.0+)$ ]] && [[ $limit == *[1-9]* ]] || [ -n "$estimate_only" ] || die "--limit USD is required: the most that this may cost, above 0 and at most 1. Nothing was sent."
  [ -n "$estimate_only" ] || [ -t 0 ] || die "this part costs money, so only a person at a terminal starts it. Nothing was sent."
else
  [ -z "$limit" ] || die "--limit goes with the part that costs alone"
fi
# The last two are what the aliases become, so they need this part alone.
[ -n "$full$program" ] || { full=claude-sonnet-5; [ "$part" != stand-in ] || full+=,claude-opus-5-5,claude-sonnet-5-5; }
if [ -n "$program" ]; then
  [[ $model =~ ^([a-z0-9][A-Za-z0-9._:/-]*)?$ ]] || die "a model's name has only letters, digits and . _ - : /"
else for m in "$model" ${full//,/ } ${aliases//,/ }; do [[ $m =~ ^[A-Za-z0-9][][A-Za-z0-9._-]*$ ]] || die "a model's name has only letters, digits and . _ - [ ]"; done; fi
# name|unit|model|turns|minutes|most requests|about: requests, thousand input tokens sent in all (most of it read again
# from the cache), thousand output tokens. From the sizes of a part with the stand-in; see --estimate.
if [ -n "$program" ]; then # and the last field is what the adapter is asked with
  table="$(python3 -I "$DATA/openai-sessions.py" "$program" "$endpoint" "$part" "$model")" || die "no table of sessions" 1
else
table="pair-a|pair|$model|4|4|8|3|18|0.3
pair-b|pair|$model|4|4|8|3|18|0.3
picture|picture|$model|4|4|8|2|11|0.2
task|task|$model|16|8|28|10|65|2
reviewer|reviewer|$model|8|5|16|4|24|0.6
compact|compact|$model|8|8|16|6|75|1.5
"
short() { # KIND NAMES: one short session for each name
  local a n; local -a l; IFS=, read -ra l <<<"$2"
  for a in "${l[@]}"; do n="$1-${a//[^A-Za-z0-9._-]/-}"; table+="$n|$n|$a|1|3|4|1|10|0.1"$'\n'; done
}
short alias "$aliases"; short full "$full"
if [ "$part" = stand-in ]; then
  for n in thinking redacted two-tools empty-text read-pdf read-pdf-pages read-notebook tool-fails; do table+="$n|$n|$model|8|3|12|3|18|0"$'\n'; done
  for n in broken-stream refuse-400 refuse-408 refuse-413 refuse-413-picture refuse-503; do table+="$n|$n|$model|8|5|24|5|30|0"$'\n'; done
  table+="long|long|$model|60|8|70|45|900|0"$'\n'"compact-twice|compact-twice|$model|12|8|24|9|120|0"$'\n'
  for m in opus claude-sonnet-5; do table+="tools-$m|tools-$m|$m|16|8|28|10|65|0"$'\n'; done
  for m in sonnet opus claude-sonnet-5; do table+="large-$m|large-$m|$m|6|4|10|3|18|0"$'\n'; done
fi
table+="subagent|subagent|$model|3|4|6|2|11|0.2
no-oauth|no-oauth|$model|1|3|1|1|6|0"
fi
chosen=(); units=" "
while IFS='|' read -r n u rest; do
  units+="$u "
  [ "$only" = " " ] || [[ $only == *" $u "* ]] || continue
  [[ $skip != *" $u "* ]] || continue
  chosen+=("$n|$u|$rest")
done <<<"$table"
for u in $only $skip; do [[ $units == *" $u "* ]] || die "no session is named $u; the names:$units"; done
[ "${#chosen[@]}" -gt 0 ] || die "no session is left to run"
[ "${#chosen[@]}" -le 90 ] || die "too many sessions"
estimate() {
  printf '%s\n' "${chosen[@]}" | awk -F'|' '{r+=$7; i+=$8; o+=$9; m+=$6; printf "  %-22s %-20s about %d requests, %d k input, %s k output (caps: %d turns, %d minutes, %d requests)\n", $1, $3, $7, $8, $9, $4, $5, $6}
    END {printf "  in all: about %d requests, %d k input tokens (much of it from the cache), %.1f k output; never more than %d requests\n", r, i, o, m}'
}
[ -z "$estimate_only" ] || { estimate; [ -z "$program" ] || echo "  in dollars: --limit is the most; with the models of the proof of 2026-12-29, 88 requests cost 0.0127"; exit 0; }

# good_token: whether $cred may be used. It uses no program, and says neither the value nor its length.
good_token() {
  local LC_ALL=C why=""
  if [ -z "$cred" ]; then why="is empty"
  elif [ ${#cred} -lt 20 ]; then why="is too short"
  elif [[ $cred == *[!$'\x21'-$'\x7e']* ]]; then why="holds a space, a line break or another character that no token has"
  elif [ -n "$program" ]; then [[ $cred != sk-ant-* ]] || why="is one of another provider"
  elif [[ $cred == sk-ant-api* || $cred == sk-ant-admin* ]]; then why="is an API key, which bills for each token; use the one of: claude setup-token"
  fi
  [ -z "$why" ] || { cred=""; die "the credential $why. Nothing was sent."; }
}
if [ "$part" = provider ] && [ -z "$cmd$server" ]; then
  [ -n "$cred" ] || die "there is no credential: $token is empty or not set in this shell. Use --token-command 'CMD'. Nothing was sent."
  good_token
fi

plan() { (cd "$gleipnir" && GOWORK=off GOFLAGS=-mod=readonly go run "$DATA/plan/main.go" "$program"); } # sessions in, commands out
if [ -n "$program" ] && [ "$part" != clean ]; then
  # shellcheck source-path=SCRIPTDIR source=lib/ygg-leaf.sh
  . "$HERE/lib/ygg-leaf.sh"
  gleipnir="$(cd "${gleipnir:-$(ygg_leaf "$(ygg_default_umbrella "$HERE")" gleipnir)}" 2>/dev/null && pwd)" && [ -f "$gleipnir/adapters/adapters.go" ] || die "there is no checkout of Gleipnir: name one with --gleipnir DIR"
  if ! commit="$(git -C "$gleipnir" rev-parse HEAD)" || ! changes="$(git -C "$gleipnir" status --porcelain)"; then die "$gleipnir is no git checkout"; fi
  [ -z "$changes" ] || die "$gleipnir has uncommitted changes, so its commit would not say what was recorded"
  pin="$(plan </dev/null | sed -n 's/^{"pin":"\([0-9A-Za-z.-]*\)"}$/\1/p')"; [ -n "$pin" ] || die "Gleipnir's adapter for $program did not answer" 1
fi

engine="$("$HERE/ygg-engine.sh" env "${folder[@]}")" || exit 2
eval "$engine"
eng() { podman "$@"; }
# Only containers of these names are ever removed, and only the network and the work folder of this name.
ours() { eng ps -a --filter "name=^$P-" --format '{{.Names}}' | grep -E "^$P-(gateway|standin|llama|probe|outsider|crafted|empty|version|s-[A-Za-z0-9._-]+)\$"; }
remove_all() {
  local -a l; mapfile -t l < <(ours)
  [ ${#l[@]} -eq 0 ] || eng rm -f -i -t 0 "${l[@]}" >/dev/null 2>&1
  if eng network exists "$NET" 2>/dev/null; then eng network rm "$NET" >/dev/null 2>&1; fi
}
WORK="${TMPDIR:-/tmp}/$P-work" # and a random end; it holds the pipe and the stand-in's certificate, never the credential
if [ "$part" = clean ]; then
  remove_all
  for d in "$WORK".??????; do [ ! -d "$d" ] || [ -L "$d" ] || [ ! -O "$d" ] || rm -rf -- "$d"; done
  left="$(ours | tr '\n' ' ')"; if eng network exists "$NET"; then left+="$NET"; fi
  [ -z "$left" ] || die "still there: $left" 1
  echo "nothing named $P- is left on the engine"; exit 0
fi
box=(--log-driver none --cpus 1 --memory 1g --cap-drop all --ulimit core=0 --security-opt no-new-privileges --user node)
version_of() { eng run --rm --name "$P-version" --network none "${box[@]}" --entrypoint "${program:-claude}" "$1" --version </dev/null 2>/dev/null | sed -n '1s/^\([0-9][0-9A-Za-z.-]*\).*/\1/p'; }
version=""
if [ -n "$IMG" ]; then
  eng image exists "$IMG" || die "the image $IMG is not on the engine; this script never pulls or builds one"
  version="$(version_of "$IMG")"
  [ -n "$version" ] || die "the image $IMG gives no version of $what for a user node"
  [ -z "$program" ] || [ "$version" = "$pin" ] || die "the image $IMG runs $what $version, and Gleipnir pins $pin"
else
  # The newest one that has the user node: the image of a Go realm has none.
  mapfile -t images < <(eng images --filter reference=localhost/ygg-work --format '{{.Repository}}:{{.Tag}}' 2>/dev/null | grep -v '<none>' | sed -n 1,10p)
  for IMG in "${images[@]}"; do version="$(version_of "$IMG")"; [ -z "$program" ] || [ "$version" = "$pin" ] || version=""; [ -z "$version" ] || break; done
  [ -n "$version" ] || die "none of the newest localhost/ygg-work images runs $what${program:+ $pin} for a user node: run ygg sandbox build, or name an image with --image"
fi
if eng network exists "$NET"; then die "the network $NET exists already: another recording runs, or one was interrupted: ygg-gateway-record.sh --clean --name $P"; fi
if [ -n "$OUT" ]; then
  mkdir -p "$OUT" || die "$OUT cannot be made"
  [ -z "$(ls -A "$OUT")" ] || die "$OUT is not empty"
fi
echo "$what $version in $IMG"
if [ -n "$server" ]; then
  # shellcheck source-path=SCRIPTDIR source=testdata/gateway/llama.env
  . "$DATA/llama.env"
  file="${XDG_CACHE_HOME:-$HOME/.cache}/ygg-gateway-record/$LLAMA_MODEL_SHA256.gguf"
  hashed() { [ "$(sha256sum <"$1")" = "$LLAMA_MODEL_SHA256  -" ]; }
  if [ ! -e "$file" ]; then
    echo "getting the model file: $LLAMA_MODEL"
    mkdir -p "${file%/*}"; new="$(mktemp "${file%/*}/new.XXXXXX")" || die "no folder for the model file"
    curl -sfL -o "$new" "$LLAMA_MODEL_URL" || { rm -f "$new"; die "the model file could not be got"; }
    hashed "$new" || { rm -f "$new"; die "the model file that came has another hash than llama.env"; }
    chmod 644 "$new"; mv "$new" "$file"
  fi
  hashed "$file" || die "$file has another hash than llama.env: remove it"
  eng image exists "$LLAMA_IMAGE" || eng pull -q "$LLAMA_IMAGE" >/dev/null || die "the image of the server could not be pulled"
fi
echo "the sessions, with what they may cost$([ "$part$server" = provider ] || echo " (nothing)"):"; estimate
[ -z "$limit" ] || echo "  never more than $limit dollars; the dearest prices of the models come next, before anything is spent"
if [ -n "$cmd" ]; then
  echo "waiting for the token command (at most two minutes)"
  cred="$(timeout --foreground 120 sh -c "$cmd" 2>/dev/null)" || { cred=""; die "the token command failed. Nothing was sent."; }
  cred="${cred%%$'\n'*}"
  good_token
fi

[ -n "$OUT" ] || OUT="$(mktemp -d "${TMPDIR:-/tmp}/ygg-gateway-records.XXXXXX")" || die "no folder for the records" 1
OUT="$(cd "$OUT" && pwd)"
T="$(mktemp -d "$WORK.XXXXXX")" || die "no work folder" 1
fpid=""
made_net="" # until this script has made the network, what has its name belongs to another recording
# shellcheck disable=SC2329 # the trap below calls it
cleanup() { trap - EXIT; [ -z "$fpid" ] || kill "$fpid" 2>/dev/null; [ -z "$made_net" ] || remove_all; rm -rf -- "$T"; }
running="" pids=() # set once a session of the part that costs may have started
left=() # the lines of the sessions that were left out before the question
# shellcheck disable=SC2329 # the traps below call it
stopped() { # CODE: a signal. What was paid for is kept, and what it cost is said
  trap '' INT TERM HUP
  if [ -n "$running" ]; then
    end_gateway # first, so that no session can spend more
    local -a l
    for _ in $(seq 1 10); do
      mapfile -t l < <(ours | grep -F -- "$P-s-"); [ ${#l[@]} -eq 0 ] || eng rm -f -i -t 0 "${l[@]}" >/dev/null 2>&1
      kill -0 "${pids[@]}" 2>/dev/null || break
      sleep 0.5
    done
    finish
  elif [ -n "$limit" ]; then echo "ygg-gateway-record: stopped. Nothing was spent." >&2
  fi
  exit "$1"
}
trap cleanup EXIT; trap 'stopped 130' INT; trap 'stopped 143' TERM HUP
mkfifo "$T/pipe" || die "no pipe" 1
eng network create --internal "$NET" >/dev/null || die "the network $NET could not be made; another recording may have started under this name" 1
made_net=1
SUBNET="$(eng network inspect "$NET" --format '{{(index .Subnets 0).Subnet}}')"; [ -n "$SUBNET" ] || die "no subnet for $NET" 1
if [ -z "$program" ]; then printf '{"part": "%s"}\n' "$part"
else printf '{"part": "%s", "program": "%s", "endpoint": "%s", "version": "%s", "gleipnir": "%s"%s}\n' "$part" "$program" "$endpoint" "$version" "$commit" \
  "${server:+, \"server\": \"llama.cpp $LLAMA_VERSION\", \"image\": \"$LLAMA_IMAGE\", \"model_file\": \"$LLAMA_MODEL\", \"model_sha256\": \"$LLAMA_MODEL_SHA256\", \"why\": \"$LLAMA_WHY\"}"; fi >"$OUT/about.json"

gwextra=()
if [ "$part" = stand-in ] || [ -n "$server" ]; then
  # Made up here, and handled as a real one is: the stand-in gets its SHA-256 alone.
  cred="made-up-$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"; made="$cred"
  hash="$(printf '%s' "$made" | sha256sum)"; hash="${hash%% *}"
  openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=stand-in -addext subjectAltName=DNS:$HOST -keyout "$T/key.pem" -out "$T/cert.pem" >/dev/null 2>&1 || die "openssl could not make a certificate" 1
  chmod 644 "$T/key.pem" "$T/cert.pem"
  if [ -n "$server" ]; then
    SI="$P-llama"
    # One thread for its one processor. The context is a little above what the sessions are told, and the reasoning is short.
    eng run --rm --name "$SI" --network "$NET" "${box[@]}" --memory 2g --user 1000 --read-only --sysctl net.ipv4.ip_unprivileged_port_start=0 -v "$file:/model.gguf:ro" -v "$T/key.pem:/key.pem:ro" -v "$T/cert.pem:/cert.pem:ro" \
      "$LLAMA_IMAGE" -m /model.gguf --alias "$model" --host 0.0.0.0 --port 443 --ssl-key-file /key.pem --ssl-cert-file /cert.pem --offline --jinja -t 1 -np 1 -c 20480 -ctk q8_0 -ctv q8_0 -fa on --reasoning-budget 100 --seed 1 </dev/null >"$T/llama.log" 2>&1 &
    for _ in $(seq 1 240); do grep -q 'listening on https' "$T/llama.log" && break; kill -0 $! 2>/dev/null || break; sleep 0.5; done
    grep -q 'listening on https' "$T/llama.log" || { tail -n 5 "$T/llama.log" >&2; die "the server did not start" 1; }
  else
    eng run --rm --name "$SI" --network "$NET" "${box[@]}" --sysctl net.ipv4.ip_unprivileged_port_start=0 -e MADE_UP_SHA256="$hash" \
      -e HOST="$HOST" -e PREFIX="$PREFIX" \
      -v "$DATA/${program:+openai-}standin.js:/${program:+openai-}standin.js:ro" -v "$T/key.pem:/key.pem:ro" -v "$T/cert.pem:/cert.pem:ro" --entrypoint node "$IMG" "/${program:+openai-}standin.js" </dev/null >"$OUT/standin.jsonl" 2>"$OUT/standin.err" &
    for _ in $(seq 1 60); do grep -q standin-ready "$OUT/standin.jsonl" && break; sleep 0.5; done
  fi
  UPIP="$(eng inspect "$SI" --format "{{(index .NetworkSettings.Networks \"$NET\").IPAddress}}")"
  gwextra=(-e NODE_EXTRA_CA_CERTS=/cert.pem -v "$T/cert.pem:/cert.pem:ro")
else
  # The internal network's name server does not know the provider's name, so its address is found here.
  UPIP="$(getent ahostsv4 "$HOST" | awk 'NR==1{print $1}')"
fi
[ -n "$UPIP" ] || die "the address of the provider was not found" 1

declare -A ph; sessions="" models="" specs=""
for s in "${chosen[@]}" "crafted|||||2"; do
  IFS='|' read -r n _ m _ _ max _ _ _ spec <<<"$s"
  [ "$n" != crafted ] || [ "$part" = stand-in ] || continue
  ph[$n]="placeholder-$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')"
  sessions+="$n:${ph[$n]}:$max:$([ "$n" = no-oauth ] && echo drop-oauth),"
  [ -n "$spec" ] || continue
  models+="${models:+, }\"$n\": \"$m\""
  specs+="{\"url\": \"http://$GW:8080$PREFIX\", \"placeholder\": \"${ph[$n]}\", ${spec#\{}"$'\n'
done
if [ -n "$program" ]; then
  mkdir "$T/plan" && plan <<<"${specs%$'\n'}" | python3 -I -c 'import json, sys
for line in sys.stdin:
    s = json.loads(line)
    if "command" in s: json.dump(s["command"], open(sys.argv[1] + "/" + s["name"], "w"))' "$T/plan"
  [ "$(find "$T/plan" -type f | wc -l)" -eq ${#chosen[@]} ] || die "Gleipnir's adapter did not give the command of each session" 1
  gwextra+=(-e PROTOCOL=openai -e UPSTREAM="{\"host\": \"$HOST\", \"prefix\": \"$PREFIX\"}" -e MODELS="{$models}" -e LIMIT_USD="${limit:-0}")
fi
gateway() { # NAME: the gateway, its first line and beats on standard input
  eng run -i --rm --read-only --name "$1" --network "$NET" --network podman "${box[@]}" --add-host "$HOST:$UPIP" -e SESSIONS="$sessions" -e BIND_SUBNET="$SUBNET" \
    "${gwextra[@]}" -v "$DATA/recorder.js:/recorder.js:ro" --entrypoint node "$IMG" /recorder.js
}
if [ "$part" = stand-in ]; then # a gateway that gets no real first line must end before it can send anything
  for bad in "" beat "two words that are long enough" sk-ant-api-made-up-made-up; do printf '%s\nbeat\nbeat\n' "$bad" | gateway "$P-empty" 2>&1 | grep -v listening; done >"$OUT/empty.txt"
fi
[ -z "$limit" ] || made="$cred" # the last check looks for it in the records
gateway "$GW" <"$T/pipe" >"$OUT/recording.jsonl" 2>"$OUT/gateway.err" &
# The feeder: the credential as the first line, then a beat every two seconds while this script lives.
{
  trap - EXIT INT TERM HUP
  printf '%s\n' "$cred"; unset cred made
  while kill -0 $$ 2>/dev/null; do echo beat; sleep 2; done
} >"$T/pipe" 2>/dev/null &
fpid=$!; unset cred
for _ in $(seq 1 120); do grep -qE '"ready"|"no credential"|"end"' "$OUT/recording.jsonl" && break; grep -qvE '^(price|note) ' "$OUT/gateway.err" && break; sleep 0.5; done
if grep -q '"no credential"' "$OUT/recording.jsonl"; then
  why="$(sed -n 's/.*"no credential","why":"\([^"]*\)".*/\1/p' "$OUT/recording.jsonl")"
  die "the gateway refused the credential: $why. Nothing was sent to the provider."
fi
grep -q '"ready"' "$OUT/recording.jsonl" || { head -5 "$OUT/gateway.err" >&2; die "the gateway did not start" 1; }
if [ -n "$limit" ]; then # the models that the key can reach, with their dearest prices
  ! grep -q '"halted"' "$OUT/recording.jsonl" || die "the provider refused the key (401). Nothing was spent." 1
  sed -n 's/^note /  /p' "$OUT/gateway.err"
  sed -n 's/^price \([^ ]*\) \([^ ]*\) \([^ ]*\)$/  \1: at most \2 dollars for a million tokens in, \3 out/p' "$OUT/gateway.err"
  kept=()
  for s in "${chosen[@]}"; do
    IFS='|' read -r n _ m _ <<<"$s"; why=""
    case "$(grep -F "\"event\":\"model\",\"model\":\"$m\"" "$OUT/recording.jsonl")" in
    *'"reachable":"no"'*) why="this key may not use $m" ;;
    *'"reachable":"no price"'*) why="the provider names no price for $m" ;;
    *'"no_retention":"no"'*) [[ $s != *'"privacy": "strict"'* ]] || why="no provider that keeps no data serves $m" ;;
    *'"reachable":'*) ;;
    *) why="nothing is known of $m" ;;
    esac
    if [ -z "$why" ]; then kept+=("$s"); else left+=("left out: $n, since $why"); echo "  ${left[-1]}"; fi
  done
  chosen=("${kept[@]}"); [ ${#chosen[@]} -gt 0 ] || die "no session is left. Nothing was spent." 1
  # What was typed before the question does not answer it.
  python3 -I -c 'import termios; termios.tcflush(0, termios.TCIFLUSH)' || die "what was typed before the question could not be dropped. Nothing was spent." 1
  read -r -p "Spend at most $limit dollars on ${#chosen[@]} sessions? Type yes: " answer
  [ "$answer" = yes ] || die "that was no yes. Nothing was spent."
fi

inside() { # NAME PLACEHOLDER, then more arguments of podman run
  local name="$1" p="$2"; shift 2
  if [ -n "$program" ]; then
    eng run --rm --name "$name" --network "$NET" "${box[@]}" -e PLACEHOLDER="$p" -e BASE_URL="http://$GW:8080$PREFIX" -e PROVIDER="$HOST" "$@" </dev/null
    return
  fi
  eng run --rm --name "$name" --network "$NET" "${box[@]}" -e CLAUDE_CODE_OAUTH_TOKEN="$p" -e ANTHROPIC_BASE_URL="http://$GW:8080" "$@" </dev/null
}
# Before anything is spent: no way out of a session, no answer without a live placeholder, a closed port outside.
inside "$P-probe" placeholder-none -v "$DATA/probe.js:/probe.js:ro" --entrypoint node "$IMG" /probe.js >"$OUT/probe.jsonl" 2>/dev/null
outside=ANTHROPIC_BASE_URL; [ -z "$program" ] || outside=BASE_URL
GWIP="$(eng inspect "$GW" --format '{{(index .NetworkSettings.Networks "podman").IPAddress}}')"
eng run --rm --name "$P-outsider" --network podman "${box[@]}" -e "$outside=http://$GWIP:8080$PREFIX" -v "$DATA/probe.js:/probe.js:ro" --entrypoint node "$IMG" /probe.js outsider </dev/null >>"$OUT/probe.jsonl" 2>/dev/null
held=0; [ -z "$GWIP" ] || { python3 -I "$DATA/report.py" probe "$OUT" && held=1; }
[ "$held" = 1 ] || die "a protection does not hold (see $OUT/probe.jsonl); no session was started" 1

[ "$part" != stand-in ] || inside "$P-crafted" "${ph[crafted]}" -v "$DATA/${program:+openai-}crafted.js:/${program:+openai-}crafted.js:ro" --entrypoint node "$IMG" "/${program:+openai-}crafted.js" >"$OUT/crafted.txt" 2>&1
run_one() { # one line of the table
  local js=session.js more=(); IFS='|' read -r n _ m turns minutes _ <<<"$1"
  [ -z "$program" ] || js=openai-session.js more=(-e PROGRAM="$program" -e COMMAND="$(cat "$T/plan/$n")")
  inside "$P-s-$n" "${ph[$n]}" -e NAME="$n" -e MODEL="$m" -e TURNS="$turns" -e MINUTES="$minutes" "${more[@]}" -v "$DATA/$js:/$js:ro" \
    --init --entrypoint node "$IMG" "/$js" >"$OUT/session-$n.json" 2>"$T/$n.err" || true
  [ -s "$OUT/session-$n.json" ] || printf '{"session":"%s","error":"the container gave no line"}\n' "$n" >"$OUT/session-$n.json"
  echo "  ended: $n"
}
# At most --jobs at once. The pair comes first in the list, and both of it are in one group; no-oauth runs alone, last,
# so that its answer stands beside sessions that passed.
group=(); flush() { local s; pids=(); for s in "${group[@]}"; do run_one "$s" & pids+=($!); done; [ ${#pids[@]} -eq 0 ] || wait "${pids[@]}"; group=(); }
end_gateway() { kill "$fpid" 2>/dev/null; for _ in $(seq 1 8); do grep -q '"end"' "$OUT/recording.jsonl" && break; sleep 0.5; done; }
finish() { # the summary, the search for what no file may hold, and what it cost. It sets rc
  local names=() s why
  [ -z "$limit" ] || for s in "${chosen[@]}"; do names+=("${s%%|*}"); done
  rc=0; python3 -I "$DATA/${program:+openai-}report.py" summary "$OUT" "$part" "${names[@]}" >"$OUT/summary.txt" || rc=1
  [ ${#left[@]} -eq 0 ] || printf '%s\n' "${left[@]}" >>"$OUT/summary.txt" # the line before the question is far up by now
  cat "$OUT/summary.txt"
  printf '%s\n' "${made:-}" | python3 -I "$DATA/report.py" leaks "$OUT" >"$T/leaks" || rc=1
  tee -a "$OUT/summary.txt" <"$T/leaks"
  grep -qE '"halted"|"event":"limit"' "$OUT/recording.jsonl" && rc=1
  if [ -n "$limit" ]; then
    why="$(sed -nE 's/.*"event":"(halted|limit)","why":"([^"]*)".*/\2/p' "$OUT/recording.jsonl" | head -n 1)"
    [ "$why" != "the limit in dollars" ] || why="the limit of $limit dollars does not allow the next request"
    [ -z "$why" ] || echo "ygg-gateway-record: it ended early: $why. Nothing more was sent." >&2
    echo "the provider's own costs: $(sed -n 's/^spent //p' "$OUT/gateway.err" | tail -n 1 | grep . || echo 0) dollars, of $limit at most (a request with no cost counts as the most that it may cost)"
  fi
  echo "ygg-gateway-record: the records are in $OUT (summary.txt, recording.jsonl, session-*.json)"
}
echo "recording into $OUT"
running="$limit"
for s in "${chosen[@]}"; do
  if [ -n "$limit" ] && grep -qE '"halted"|"event":"limit"' "$OUT/recording.jsonl"; then group=(); break; fi # finish says why
  if grep -q '"halted"' "$OUT/recording.jsonl"; then echo "ygg-gateway-record: the provider refused the credential (401). Nothing more was started." >&2; group=(); break; fi
  [[ $s != no-oauth* ]] || flush
  group+=("$s"); [ "${#group[@]}" -lt "$jobs" ] || [[ $s == pair-a* ]] || flush
done
flush
end_gateway
finish
exit "$rc"
