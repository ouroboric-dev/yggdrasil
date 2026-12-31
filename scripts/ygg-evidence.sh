#!/usr/bin/env bash
# Collect the evidence of one ygg run into one report you can paste, with secrets removed.
#   ygg-evidence.sh [--config FILE] [--output FILE] [--ygg COMMAND] [--clip] PROJECT [RUN_ID]
# PROJECT is the project folder. RUN_ID defaults to the newest run in PROJECT/.factory/runs.
# A thin wrapper of `ygg run report RUN --redact [--config FILE]` (B-522): the report holds ygg view status, ygg doctor (with
# --config) and the ledger lines that matter (node results, loop attempts, findings, retries, pauses, failures,
# sandboxes, realms and leaves, published documents, tasks); this script adds, with --output, the end of a captured run output.
# A failed session shows up as a retry, run_paused, node_failed or run_failed line: paste those lines when a failure is not the agent's, so gleipnir/failure/failure.go can learn its words.
# Redaction: the value of every environment variable whose name has TOKEN, KEY, SECRET, PASSWORD or
# CREDENTIAL (8 characters or more) is replaced, and so are common token shapes (sk-..., ghp_...,
# github_pat_..., Bearer ...). A credential that comes from a command in the config is in no variable, so this script does
# not know it: only `ygg run report --redact` hides it, in its own part of the report (with --config), and the end of
# the run output (--output) is covered by the token shapes alone. Read the report before you paste it anyway.
# The report has no host and no address of an endpoint: the endpoint's name stands there (ygg_endpoints_hide in
# lib/ygg-endpoints.sh). The endpoints are those of --config, else of the config that the run's run.json names. When
# neither can be read, the script says so, and hides the addresses and the known hosts only. It warns too when the config
# is not the one that the run used (config_sha256 in run.json), or has a url in a form that it can't read.
# A run that was resumed with another config has the earlier ones in run.json (earlier_configs): the endpoints of each that
# can still be read are hidden too, and the script names each, since one that changed can have had another host.
# YGG_CMD (or --ygg) is the command that runs ygg; the default is `ygg` if it is on PATH, otherwise
# `go run ./cmd/ygg` in $YGG_ODIN (default: the odin folder next to this repo in the umbrella).
# --clip also copies the report to the clipboard (wl-copy in a Wayland session, xclip in an X one).
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib/clipboard.sh
. "$HERE/lib/clipboard.sh"
# shellcheck source-path=SCRIPTDIR source=lib/ygg-leaf.sh
. "$HERE/lib/ygg-leaf.sh"
# shellcheck source-path=SCRIPTDIR source=lib/ygg-endpoints.sh
. "$HERE/lib/ygg-endpoints.sh"
config='' output='' clip=0 ygg="${YGG_CMD:-}"
usage() { echo "usage: ygg-evidence.sh [--config FILE] [--output FILE] [--ygg COMMAND] [--clip] PROJECT [RUN_ID]" >&2; exit 2; }
pos=()
while [ $# -gt 0 ]; do
  case "$1" in
    --config) [ $# -ge 2 ] || usage; config="$2"; shift 2 ;;
    --output) [ $# -ge 2 ] || usage; output="$2"; shift 2 ;;
    --ygg) [ $# -ge 2 ] || usage; ygg="$2"; shift 2 ;;
    --clip) clip=1; shift ;;
    -h|--help) usage ;;
    -*) echo "ygg-evidence: unknown flag $1" >&2; usage ;;
    *) pos+=("$1"); shift ;;
  esac
done
[ "${#pos[@]}" -ge 1 ] && [ "${#pos[@]}" -le 2 ] || usage
project="$(cd "${pos[0]}" && pwd)" || { echo "ygg-evidence: no project folder ${pos[0]}" >&2; exit 2; }
runs="$project/.factory/runs"
run="${pos[1]:-}"
if [ -z "$run" ]; then
  [ -d "$runs" ] || { echo "ygg-evidence: $runs does not exist: no run yet" >&2; exit 2; }
  for r in "$runs"/*; do [ -e "$r" ] && run="${r##*/}"; done   # the glob sorts, so the last one is the latest
  [ -n "$run" ] || { echo "ygg-evidence: $runs holds no run" >&2; exit 2; }
fi
ledger="$runs/$run/ledger.jsonl"
[ -f "$ledger" ] || { echo "ygg-evidence: no ledger at $ledger" >&2; exit 2; }
if [ -z "$ygg" ]; then
  if command -v ygg >/dev/null 2>&1; then
    ygg=ygg
  else
    odin="${YGG_ODIN:-$(ygg_leaf "$(ygg_default_umbrella "$HERE")" odin)}"
    ygg="cd '$odin' && go run ./cmd/ygg"
  fi
fi

# redact: read stdin, write stdout. The secret values come from this shell's environment.
redact() {
  python3 -I -c '
import os, re, sys
text = sys.stdin.read()
name = re.compile(r"TOKEN|KEY|SECRET|PASSWORD|CREDENTIAL", re.I)
vals = sorted({v for k, v in os.environ.items() if name.search(k) and len(v) >= 8}, key=len, reverse=True)
for v in vals:
    text = text.replace(v, "[REDACTED]")
for pat in (r"sk-[A-Za-z0-9_-]{16,}", r"gh[pousr]_[A-Za-z0-9]{20,}", r"github_pat_[A-Za-z0-9_]{20,}",
            r"(?i)bearer\s+[A-Za-z0-9._~+/=-]{16,}"):
    text = re.sub(pat, "[REDACTED]", text)
sys.stdout.write(text)
'
}

report() {
  # The report is odin's (B-522): status, doctor with --config, and the ledger lines that matter.
  local cfg=''
  [ -z "$config" ] || cfg=" --config '$config'"
  (eval "$ygg run report '$run' --redact --project '$project'$cfg") 2>&1 || echo "(ygg run report exited $?)"
  if [ -n "$output" ]; then
    echo
    echo "## run output (last 80 lines)"
    echo '```'
    tail -n 80 "$output"
    echo '```'
  fi
}

of_run() { python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1])).get(sys.argv[2]) or "")' "$runs/$run/run.json" "$1" 2>/dev/null || true; }
hosts="${config:-$(of_run config_path)}" used="$(of_run config_sha256)" now='' configs=()
if [ ! -f "$hosts" ] || [ ! -r "$hosts" ]; then
  echo "ygg-evidence: no config of the run can be read (--config), so the host of an endpoint of yours can be in the report: read it before you paste it" >&2
else
  configs+=("$hosts") now="$(sha256sum <"$hosts")" now="${now%% *}"
  [ -z "$used" ] || [ "$used" = "$now" ] ||
    echo "ygg-evidence: $hosts is not the config that the run used, or it changed since, so the host of an endpoint of then can be in the report: read it before you paste it" >&2
fi
while IFS= read -r -d '' sum && IFS= read -r -d '' earlier; do
  [ "$sum" != "$now" ] || continue # the same text, wherever it stood
  is='' # what the file is now
  if [ -f "$earlier" ] && [ -r "$earlier" ]; then
    is="$(sha256sum <"$earlier")"
    [ "$earlier" = "$hosts" ] || configs+=("$earlier")
  fi
  if [ "${is%% *}" = "$sum" ]; then
    echo "ygg-evidence: the run used $earlier too, before another config: the hosts of its endpoints are hidden as well" >&2
  else
    echo "ygg-evidence: the run used $earlier too, which changed since or can't be read, so the host of an endpoint of then can be in the report: read it before you paste it" >&2
  fi
done < <(python3 -I -c '
import json, sys
for c in json.load(open(sys.argv[1])).get("earlier_configs") or []:
    print(c["sha256"], c["path"], sep="\0", end="\0")' "$runs/$run/run.json" 2>/dev/null)
text="$(report | ygg_endpoints_hide "${configs[@]}" | redact)"
printf '%s\n' "$text"
if [ "$clip" -eq 1 ]; then
  if printf '%s\n' "$text" | ygg_clip; then echo "(copied to the clipboard)" >&2
  else echo "ygg-evidence: --clip needs wl-copy or xclip; the report is above" >&2; fi
fi
