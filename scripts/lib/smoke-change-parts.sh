#!/usr/bin/env bash
# shellcheck disable=SC2030,SC2031,SC2034,SC2154 # ygg-smoke-change.sh has set, or reads, what this file does not; the subshells of "two" have their own label
# Sourced by ygg-smoke-change.sh: its form --parts (one request changes several repositories). parts_smoke CASE... runs
# each case in $work/CASE; parts_nested makes the company of the proposal's example. Both use what ygg-smoke-change.sh
# has set (work, cfg, ygg, engine, the realms) and its functions verdict, commit, copy_head and version.
# A case acts as a person does: it pushes a branch, merges it in a clone of the bare remote, and pastes the command that
# the status prints. It never writes a command of its own at a wait, but for the commit that --merged asks for.

# The libraries of the runs: Voluspa as it is at HEAD, with `parts: true` at the node of kind tasks of its graph change.
# The switch goes with the flag: once the graph has it, the copy is the graph.
parts_library() { # parts_library FROM TO
  copy_head "$1" "$2"
  local g="$2/graphs/change/graph.yaml"
  if ! grep -q '^    parts: true' "$g"; then
    sed -i 's/^    kind: tasks$/&\n    parts: true/' "$g"
  fi
  [ "$(grep -c '^    parts: true$' "$g")" -eq 1 ] || { echo "smoke-change: graphs/change/graph.yaml has no one node of kind tasks" >&2; return 1; }
  git -C "$2" init -q -b main
  git -C "$2" add -A
  commit "$2" "the change graph asks for parts"
}

as_person() { git -C "$1" -c user.name="Example Reviewer" -c user.email=reviewer@example.invalid "${@:2}"; }

parts_repo() { # parts_repo PATH: what is in $src/seed/PATH becomes the bare remote $src/<last name>.git, a submodule of the company
  local name="${1##*/}"
  git -C "$src/seed/$1" init -q -b main
  git -C "$src/seed/$1" add -A
  commit "$src/seed/$1" "$name of Example Studio"
  git clone -q --bare "$src/seed/$1" "$src/$name.git"
  git -C "$src/company" submodule add -q "$src/$name.git" "$1"
}

# parts_company DIR: the bare remotes in DIR/src, and the operator's checkout DIR/company, cloned from them.
parts_company() {
  src="$1/src" company="$1/company"
  mkdir -p "$src/seed/tools" "$src/company"
  git -C "$src/company" init -q -b main
  copy_head "$helheim/templates/api" "$src/seed/repos/api"
  copy_head "$midgard/templates/web" "$src/seed/repos/web"
  copy_head "$midgard/testdata/design-input" "$src/seed/repos/web/design"
  cp -R -- "$kit/project/leaf" "$src/seed/tools/report"
  parts_repo repos/api
  parts_repo repos/web
  parts_repo tools/report
  parts_versions "$parts_data/company.yaml" >"$src/company/umbrella.yaml"
  git -C "$src/company" add -A
  commit "$src/company" "Example Studio, with its three repositories"
  git clone -q --bare "$src/company" "$src/company.git"
  git clone -q --recurse-submodules "$src/company.git" "$company"
}

parts_versions() { # parts_versions FILE: FILE with the version of each realm
  sed -e '/^#/d' -e "s|\"@VERSION:helheim-go@\"|$(version "$helheim")|" -e "s|\"@VERSION:midgard-react@\"|$(version "$midgard")|" \
    -e "s|\"@VERSION:niflheim-local@\"|$(version "$niflheim")|" -e "s|\"@VERSION:nidavellir-go@\"|$(version "$realm")|" "$1"
}

# What must not change in the operator's checkout: the commit, the branch and what `git status` says of each repository. That does not
# look at ignored files, nor at the other branches: a run delivers one of its own.
parts_standing() {
  local r
  for r in . repos/api repos/web tools/report; do
    git -C "$company/$r" status --porcelain=v1 --branch
    git -C "$company/$r" rev-parse HEAD
  done
}

parts_ygg() { # parts_ygg LOG ARG...: runs ygg from a folder that is none of the project's; its exit code
  local log="$1" rc
  shift
  set +e
  (cd "$work" && ygg "$@") 2>&1 | tee "$log"
  rc="${PIPESTATUS[0]}"
  set -e
  return "$rc"
}

# parts_status RUN: what the status says. One that fails says so and ends nothing: the check that reads it then fails.
parts_status() { (cd "$work" && ygg view status "$1" --project "$company") 2>&1 || echo "ygg view status: exit $?"; }

# parts_line RUN [WORD]: the command at the end of the first line of the status that has WORD (default: an approval).
parts_line() {
  local status # whole before awk reads it: awk stops at the first line, and a pipe would then break
  status="$(parts_status "$1")"
  awk -v word="${2:-ygg run approve}" '(/^to do: / || /^  - /) && index($0, word) && match($0, /[Rr]un: /) {
    while (match($0, /[Rr]un: /)) $0 = substr($0, RSTART + RLENGTH)
    print; exit }' <<<"$status"
}

parts_paste() { # parts_paste LOG COMMAND: what a person does with a printed command
  local rc=0
  printf '$ %s\n' "$2" >"$1"
  if [ -z "$2" ]; then echo "no command was printed" >>"$1"; return 99; fi
  (cd "$work" && bash -c "$2") >>"$1" 2>&1 || rc=$?
  return "$rc"
}

parts_expect() { # parts_expect WANT DESCRIPTION LOG COMMAND...: PASS when the command ends with the exit code WANT
  local want="$1" said="$2" log="$3" rc=0
  shift 3
  "$@" || rc=$?
  if [ "$rc" -eq "$want" ]; then verdict 0 "$said (exit $rc)"; else verdict 1 "$said: exit $rc, want $want (its output is $log)"; fi
}

parts_state() { parts_status "$1" | sed -n "s|^part:  *$2: \([a-z ]*\).*|\1|p"; } # parts_state RUN REPOSITORY

# parts_start CASE SCRIPT BRIEF: starts a run and approves its plan. Sets run, its id; the run then waits before the report.
parts_start() {
  local log="$dir_case/$1" config="$dir_case/$1.yaml"
  sed "s|$kit/script.yaml|$2|g" "$cfg" >"$config"
  # A path that a printed command does not name: the run finds its config by its record.
  parts_expect 3 "$label: a plan of several parts stops at the plan gate, in the mode unattended" "$log-run.txt" \
    parts_ygg "$log-run.txt" run --project "$company" --config "$config" --graph voluspa/change --brief "$3"
  run="$(sed -n 's/^Run \([^ ]*\) stopped at approval point plan-gate\..*/\1/p' "$log-run.txt" | tail -n 1)"
  if [ -z "$run" ]; then verdict 1 "$label: the run did not stop at the plan gate (its output is $log-run.txt)"; return 1; fi
  parts_held "$run" "while it waits at the plan gate"
  # The approval is the operator's, as the output names it.
  local approve
  approve="$(sed -n "s/^  \(ygg run approve $run plan-gate[^\[]*\) \[.*/\1/p" "$log-run.txt" | tail -n 1)"
  parts_expect 3 "$label: the run waits before tools/report" "$log-build.txt" parts_paste "$log-build.txt" "$approve"
  parts_held "$run" "while it waits before the report"
}

# parts_waits RUN: what holds while a run waits.
parts_waits() {
  local api report got
  api="$(parts_state "$1" repos/api)" report="$(parts_state "$1" tools/report)"
  got="${api:-nothing}/${report:-nothing}"
  if [ "$got" = "delivered/waiting" ]; then verdict 0 "$label: the status says that repos/api is delivered and tools/report waits"
  else verdict 1 "$label: the status says $got of repos/api and tools/report, want delivered/waiting"; fi
  if git -C "$company/repos/api" rev-parse -q --verify "refs/heads/ygg/$1" >/dev/null &&
    ! git -C "$company/tools/report" rev-parse -q --verify "refs/heads/ygg/$1" >/dev/null; then
    verdict 0 "$label: the branch of repos/api is in the operator's repository, and tools/report has none"
  else
    verdict 1 "$label: ygg/$1 is not in repos/api alone"
  fi
}

# parts_held RUN WHEN: PASS when the engine has no container of a run that waits, looked at once, at WHEN.
parts_held() {
  local held
  if held="$(parts_engine ps -a --filter "label=dev.ouroboric.ygg.run=$1" --format '{{.Names}}')"; then
    if [ -z "$held" ]; then verdict 0 "$label: no container of the run is there $2"
    else verdict 1 "$label: $2, the engine has: ${held//$'\n'/ }"; fi
  else
    verdict 1 "$label: $2, the engine did not say which containers of the run it has"
  fi
}

parts_engine() { podman --url "$engine" "$@"; }

# parts_watch FILE: until it is stopped, writes the mounts of each container of the runs of this smoke into FILE, a line each:
# the container's id and the folder of the host. The runs are told by their copies, which are in $work.
parts_watch() {
  local id seen=" "
  while sleep 0.5; do
    for id in $(parts_engine ps --no-trunc --filter label=dev.ouroboric.ygg.run --format '{{.ID}}' 2>/dev/null || true); do
      case "$seen" in *" $id "*) continue ;; esac
      # shellcheck disable=SC2016 # a Go template
      parts_engine inspect --type container --format '{{$id := .Id}}{{range .Mounts}}{{$id}} {{.Source}}{{"\n"}}{{end}}' "$id" >>"$1" 2>/dev/null || continue
      seen="$seen$id "
    done
  done
}

parts_mounts() { # parts_mounts FILE: PASS when containers were seen and none had the checkout, a folder in it or one above it
  local id source at bad=""
  at="$(cd "$company" && pwd -P)"
  while read -r id source; do
    source="$(realpath -m -- "$source")"
    case "$at/" in "${source%/}/"*) bad="$id $source" ;; esac
    case "$source/" in "$at/"*) bad="$id $source" ;; esac
  done < <(cat "$1" 2>/dev/null || true)
  if ! grep -q -F " $work/" "$1" 2>/dev/null; then verdict 1 "$label: no container of the runs was seen, so nothing says what they mount"
  elif [ -n "$bad" ]; then verdict 1 "$label: a container mounted the checkout, a folder in it or one above it: $bad"
  else verdict 0 "$label: of $(cut -d' ' -f1 "$1" | sort -u | wc -l | tr -d ' ') containers seen, none mounted the checkout, a folder in it or one above it"; fi
}

# parts_push RUN: pushes what the run delivered, with the command that the status prints; a run that is done prints none.
parts_push() {
  local command
  command="$(parts_line "$1" "ygg run push")"
  [ -n "$command" ] || command="ygg run push $1"
  parts_expect 0 "$label: ygg run push pushes what was delivered" "$dir_case/push-$1.txt" parts_paste "$dir_case/push-$1.txt" "$command"
}

# parts_merge RUN REPOSITORY HOW: merges the run's branch in a clone of the remote, as a person does. HOW is squash, or altered: a
# squash with one more line, as a reviewer adds it. Sets merged, the commit; exit 1 when it could not be merged.
parts_merge() {
  local name="${2##*/}" wc
  wc="$src/merge-$name" merged=""
  if { [ -d "$wc" ] || git clone -q "$src/$name.git" "$wc"; } &&
    as_person "$wc" fetch -q origin &&
    as_person "$wc" merge -q --ff-only origin/main &&
    as_person "$wc" merge -q --squash "origin/ygg/$1" >/dev/null &&
    { [ "$3" != altered ] || parts_review "$wc"; } &&
    as_person "$wc" commit -q -m "$name: the change of the run (#1)" &&
    as_person "$wc" push -q origin main; then
    merged="$(git -C "$wc" rev-parse HEAD)"
  else
    verdict 1 "$label: the branch ygg/$1 of $2 could not be merged"
    return 1
  fi
}

parts_review() { # parts_review CLONE: what a reviewer adds to the contract
  grep -q '^  description: The contract of this API\.' "$1/openapi.yaml" || { echo "smoke-change: openapi.yaml has no line for the reviewer to change" >&2; return 1; }
  sed -i 's/^  description: The contract of this API\./& Reviewed./' "$1/openapi.yaml"
  as_person "$1" add openapi.yaml
}

# parts_ends RUN FILE COPY COMMIT...: the run is done, and the report has FILE of the API as it is at COMMIT, as its COPY.
parts_ends() {
  local got
  got="$(parts_status "$1" | sed -n 's/^status:  *//p')"
  if [ "$got" = "done" ]; then verdict 0 "$label: the run is done"; else verdict 1 "$label: the status of the run is ${got:-not there}, want done"; fi
  if git -C "$company/tools/report" show "ygg/$1:$3" >"$dir_case/copy" 2>/dev/null &&
    git -C "$src/api.git" show "$4:$2" 2>/dev/null | cmp -s - "$dir_case/copy"; then
    verdict 0 "$label: the report was built with $2 as it was merged"
  else
    verdict 1 "$label: $3 of the report's branch is not $2 of the merged commit $4"
  fi
}

parts_case() { # parts_case squash|review|live
  local want="$1" script="$dir_case/script.yaml" command order live="The page of the API is up."
  if [ "$want" = live ]; then sed "s|@LIVE@|$live|" "$parts_data/script.yaml" >"$script"; else sed '/"live": "@LIVE@"/d' "$parts_data/script.yaml" >"$script"; fi
  parts_start a "$script" "$parts_data/brief.md" || return 0
  parts_waits "$run"
  order="$(parts_status "$run" | sed -n 's/^part:  *\([^:]*\): .*/\1/p' | tr '\n' ' ')"
  order="${order% }"
  if [ "$order" = "repos/api repos/web tools/report" ]; then verdict 0 "$label: the status lists the parts as $order, which is not the plan's order"
  else verdict 1 "$label: the status lists the parts as ${order:-nothing}"; fi
  if [ "$(parts_state "$run" repos/web)" = delivered ]; then verdict 0 "$label: the website is delivered at the first wait for a merge"
  else verdict 1 "$label: the website is not delivered at the first wait"; fi

  command="$(parts_line "$run")"
  parts_expect 3 "$label: after the printed command, before the merge, the run still waits" "$dir_case/before.txt" parts_paste "$dir_case/before.txt" "$command"
  parts_held "$run" "after the printed command before the merge"
  parts_push "$run"
  if grep -q '^repos/web was built on repos/api, so merge repos/api first' "$dir_case/push-$run.txt"; then verdict 0 "$label: the push says that repos/api is merged before repos/web"
  else verdict 1 "$label: the push does not say that repos/api is merged before repos/web (its output is $dir_case/push-$run.txt)"; fi
  if parts_ygg "$dir_case/again.txt" run push "$run" && grep -q "already pushed" "$dir_case/again.txt"; then verdict 0 "$label: a second push says that it is already pushed"
  else verdict 1 "$label: a second push does not say that it is already pushed (its output is $dir_case/again.txt)"; fi
  if [ "$want" = review ]; then parts_merge "$run" repos/api altered || return 0; else parts_merge "$run" repos/api squash || return 0; fi
  command="$(parts_line "$run")"
  case "$want" in
    squash) ;;
    review)
      parts_expect 3 "$label: a merge that review altered keeps the run at the gate" "$dir_case/altered.txt" parts_paste "$dir_case/altered.txt" "$command"
      parts_held "$run" "after the altered merge"
      command="$(parts_line "$run" '<commit>')"
      command="${command//<commit>/$merged}" # what the line asks a person for
      ;;
    live)
      parts_expect 3 "$label: the merge alone is not enough where the plan asks for what is live" "$dir_case/merged.txt" \
        parts_ygg "$dir_case/merged.txt" run approve "$run" part-done --project "$company"
      parts_held "$run" "after the merge alone"
      git -C "$company/repos/api" fetch -q origin
      parts_expect 3 "$label: the merge that was fetched is not enough either" "$dir_case/fetched.txt" \
        parts_ygg "$dir_case/fetched.txt" run approve "$run" part-done --project "$company"
      parts_held "$run" "after the fetch"
      command="$(parts_line "$run" "$live")"
      ;;
  esac
  parts_expect 0 "$label: the printed command after the merge ends the run" "$dir_case/after.txt" parts_paste "$dir_case/after.txt" "$command"
  parts_ends "$run" openapi.yaml internal/api/openapi.yaml "$merged"
}

parts_two() { # two runs at once on the same repositories, of which the second changes other files
  local first second m1 m2 script="$dir_case/script.yaml" base
  sed '/"live": "@LIVE@"/d' "$parts_data/script.yaml" >"$script"
  (label="$label, the first run"; results=() reasons=(); parts_start a "$script" "$parts_data/brief.md"; parts_save a) >"$dir_case/a.txt" 2>&1 &
  local one=$!
  (label="$label, the second run"; results=() reasons=(); parts_start b "$parts_data/region.yaml" "$parts_data/region.md"; parts_save b) >"$dir_case/b.txt" 2>&1 || true
  wait "$one" || true
  parts_take a; first="$run"
  parts_take b; second="$run"
  if [ -z "$first" ] || [ -z "$second" ]; then verdict 1 "$label: the two runs did not both start"; return 0; fi
  parts_push "$first"
  parts_merge "$first" repos/api squash || return 0; m1="$merged"
  parts_expect 3 "$label: the merge of the first run does not end the wait of the second" "$dir_case/b-other.txt" parts_paste "$dir_case/b-other.txt" "$(parts_line "$second")"
  parts_held "$second" "after the merge of the first run"
  parts_expect 0 "$label: the first run goes on after its own merge" "$dir_case/a-after.txt" parts_paste "$dir_case/a-after.txt" "$(parts_line "$first")"
  label="$label, the first run" parts_ends "$first" openapi.yaml internal/api/openapi.yaml "$m1"
  parts_push "$first"
  parts_merge "$first" tools/report squash || return 0
  parts_push "$second"
  parts_merge "$second" repos/api squash || return 0; m2="$merged"
  git -C "$company/tools/report" fetch -q origin
  parts_expect 0 "$label: the second run goes on after its own merge" "$dir_case/b-after.txt" parts_paste "$dir_case/b-after.txt" "$(parts_line "$second")"
  label="$label, the second run" parts_ends "$second" internal/region/region.go internal/region/region.txt "$m2"
  base="ygg/$second"
  if git -C "$company/tools/report" cat-file -e "$base:internal/api/openapi.yaml" 2>/dev/null && git -C "$company/tools/report" cat-file -e "$base:internal/region/region.txt" 2>/dev/null; then
    verdict 0 "$label: the report of the run that started last has the work of both"
  else
    verdict 1 "$label: the report of the run that started last lacks the work of one of them"
  fi
}

# The lines and the run of a start in a subshell, for the shell that waits for it.
parts_save() {
  printf '%s\n' "${run:-}" >"$dir_case/$1.id"
  [ "${#results[@]}" -eq 0 ] || printf '%s\n' "${results[@]}" >"$dir_case/$1.results"
}
parts_take() {
  local line
  run="$(cat "$dir_case/$1.id" 2>/dev/null || true)"
  while IFS= read -r line; do
    case "$line" in PASS*) verdict 0 "${line#PASS  }" ;; FAIL*) verdict 1 "${line#FAIL  }" ;; esac
  done < <(cat "$dir_case/$1.results" 2>/dev/null || true)
}

parts_smoke() { # parts_smoke CASE...
  local before
  for label in "$@"; do
    echo; echo "smoke-change: the case $label"
    dir_case="$work/$label" run="" merged=""
    mkdir -p "$dir_case"
    parts_company "$dir_case"
    before="$(parts_standing)"
    parts_watch "$dir_case/mounts.txt" & watcher=$!
    trap 'kill "$watcher" 2>/dev/null || true' EXIT # an end in the middle leaves no watcher
    if [ "$label" = two ]; then parts_two; else parts_case "$label"; fi
    kill "$watcher" 2>/dev/null || true
    wait "$watcher" 2>/dev/null || true
    trap - EXIT
    parts_mounts "$dir_case/mounts.txt"
    # A fetch, which a person ran, moves only what `status` says of origin.
    # shellcheck disable=SC2001 # a line each
    if [ "$(sed 's/ \[.*\]$//' <<<"$before")" = "$(parts_standing | sed 's/ \[.*\]$//')" ]; then
      verdict 0 "$label: each repository of the operator's checkout has the commit, the branch and the \`git status\` that it had"
    else
      verdict 1 "$label: a repository of the operator's checkout has another commit, branch or \`git status\`"
    fi
  done
}

# The company of the proposal's example. A run in it is refused until odin takes a project below a project.
parts_nested() {
  local rc=0 made
  label=nested dir_case="$work/nested"
  src="$dir_case/src" company="$dir_case/company"
  mkdir -p "$src/seed" "$src/shop" "$src/company"
  git -C "$src/shop" init -q -b main
  printf 'root: true\nowner: example-studio\nvisibility: private\n' >"$src/shop/umbrella.yaml"
  git -C "$src/shop" add -A
  commit "$src/shop" "the shop of Example Studio"
  git clone -q --bare "$src/shop" "$src/shop.git"
  git -C "$src/company" init -q -b main
  git -C "$src/company" submodule add -q "$src/shop.git" products/shop
  copy_head "$midgard/templates/web-standalone" "$src/seed/products/site"
  parts_repo products/site
  parts_versions "$parts_data/nested.yaml" >"$src/company/umbrella.yaml"
  git -C "$src/company" add -A
  commit "$src/company" "Example Studio, with a shop and a site"
  git clone -q --recurse-submodules "$src/company" "$company"
  parts_ygg "$dir_case/run.txt" run --project "$company" --config "$cfg" --graph voluspa/change --brief "$parts_data/brief.md" || rc=$?
  made="$(find "$YGG_HOME" "$work/runs" "$company/.factory" -mindepth 1 -maxdepth 1 -name '2*' 2>/dev/null | head -n 1 || true)"
  if [ "$rc" -eq 2 ] && grep -q -F "products/shop" "$dir_case/run.txt" && grep -q -F "a project of its own" "$dir_case/run.txt" && [ -z "$made" ]; then
    verdict 0 "nested: a run in a company whose product has repositories of its own is refused, and nothing is made (exit 2)"
  else
    verdict 1 "nested: the run was not refused for products/shop before anything was made (exit $rc; its output is $dir_case/run.txt)"
  fi
}
