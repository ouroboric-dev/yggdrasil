#!/usr/bin/env bash
# shellcheck disable=SC2030,SC2031,SC2034,SC2154 # ygg-smoke-change.sh has set, or reads, what this file does not; the subshells of "two" have their own label
# Sourced by ygg-smoke-change.sh: its form --parts (one request changes several repositories). parts_smoke CASE... runs
# each case in $work/CASE. The case nested is squash in the company of the proposal's example, which lists a shop with
# repositories of its own. They use what ygg-smoke-change.sh has set (work, cfg, ygg, engine, the realms) and its
# functions verdict, commit, copy_head and version.
# A case acts as a person does: it pushes a branch, merges it in a clone of the bare remote, and pastes the command that
# the status prints. It never writes a command of its own at a wait, but for the commit that --merged asks for, and for
# the two approvals of the case live, whose code is the one that ygg printed for the stop before (lib/smoke-seen.sh).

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

parts_repo() { # parts_repo PATH [UMBRELLA]: what is in $src/seed/PATH becomes the bare remote $src/<last name>.git, a submodule of $src/UMBRELLA (default: the company)
  local name="${1##*/}"
  git -C "$src/seed/$1" init -q -b main
  git -C "$src/seed/$1" add -A
  commit "$src/seed/$1" "$name of Example Studio"
  git clone -q --bare "$src/seed/$1" "$src/$name.git"
  git -C "$src/${2:-company}" submodule add -q "$src/$name.git" "$1"
}

# parts_names CASE: the repositories that the case changes, by their paths from the company: the API, the website that consumes it and the
# last one, which has a copy of the API's contract at $copy. $listed is every repository but the company.
parts_names() {
  api=repos/api web=repos/web last=tools/report copy=internal/api/openapi.yaml shop=""
  if [ "$1" = nested ]; then
    shop=products/shop api=products/shop/repos/api web=products/shop/repos/web last=products/site copy=docs/shop-api.yaml
  fi
  listed=(${shop:+"$shop"} "$api" "$web" "$last")
}

# parts_company DIR: the bare remotes in DIR/src, and the operator's checkout DIR/company, cloned from them.
parts_company() {
  src="$1/src" company="$1/company"
  if [ -n "$shop" ]; then parts_company_nested; return; fi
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

# The company of the proposal's example: its shop is a project of its own, with the API and the website, and its site is one repository.
parts_company_nested() {
  mkdir -p "$src/seed" "$src/shop" "$src/company"
  git -C "$src/shop" init -q -b main
  copy_head "$helheim/templates/api" "$src/seed/repos/api"
  copy_head "$midgard/templates/web" "$src/seed/repos/web"
  copy_head "$midgard/testdata/design-input" "$src/seed/repos/web/design"
  parts_repo repos/api shop
  parts_repo repos/web shop
  parts_versions "$parts_data/shop.yaml" >"$src/shop/umbrella.yaml"
  git -C "$src/shop" add -A
  commit "$src/shop" "the shop of Example Studio, with its two repositories"
  git clone -q --bare "$src/shop" "$src/shop.git"
  git -C "$src/company" init -q -b main
  git -C "$src/company" submodule add -q "$src/shop.git" products/shop
  copy_head "$midgard/templates/web-standalone" "$src/seed/products/site"
  copy_head "$midgard/testdata/design-input" "$src/seed/products/site/design"
  parts_repo products/site
  parts_versions "$parts_data/nested.yaml" >"$src/company/umbrella.yaml"
  git -C "$src/company" add -A
  commit "$src/company" "Example Studio, with a shop and a site"
  git clone -q --bare "$src/company" "$src/company.git"
  git clone -q --recurse-submodules "$src/company.git" "$company"
}

parts_versions() { # parts_versions FILE: FILE with the version of each realm
  sed -e '/^#/d' -e "s|\"@VERSION:helheim-go@\"|$(version "$helheim")|" -e "s|\"@VERSION:midgard-react@\"|$(version "$midgard")|" \
    -e "s|\"@VERSION:niflheim-local@\"|$(version "$niflheim")|" -e "s|\"@VERSION:nidavellir-go@\"|$(version "$realm")|" "$1"
}

# What must not change in the operator's checkout: the commit, the branch and what `git status` says of each repository. That does not
# look at ignored files, nor at the other branches: a run delivers one of its own. Exit 1 when git does not say it.
parts_standing() {
  local r
  for r in . "${listed[@]}"; do
    git -C "$company/$r" status --porcelain=v1 --branch || return 1
    git -C "$company/$r" rev-parse HEAD || return 1
  done
}

parts_ygg() { # parts_ygg LOG ARG...: runs ygg from a folder that is none of the project's; its exit code
  local log="$1" rc
  shift
  set +e
  (cd "$work" && ygg "$@") </dev/null 2>&1 | tee "$log"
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
  (cd "$work" && bash -c "$2") </dev/null >>"$1" 2>&1 || rc=$?
  return "$rc"
}

parts_expect() { # parts_expect WANT DESCRIPTION LOG COMMAND...: PASS when the command ends with the exit code WANT
  local want="$1" said="$2" log="$3" rc=0
  shift 3
  "$@" || rc=$?
  if [ "$rc" -eq "$want" ]; then verdict 0 "$said (exit $rc)"; else verdict 1 "$said: exit $rc, want $want (its output is $log)"; fi
}

parts_state() { parts_status "$1" | sed -n "s|^part:  *$2: \([a-z ]*\).*|\1|p"; } # parts_state RUN REPOSITORY

# parts_made: the folders of runs, in the operator's folders and in the project PROJECT (default: the checkout). Exit 1 when one that is there can't be read.
parts_made() { # parts_made [PROJECT]
  local dir dirs=()
  for dir in "$YGG_HOME" "$work/runs" "${1:-$company}/.factory/runs"; do
    [ ! -e "$dir" ] || dirs+=("$dir")
  done
  find "${dirs[@]}" -mindepth 1 -maxdepth 1 -name '2*'
}

# parts_start CASE SCRIPT BRIEF: starts a run and approves its plan. Sets run, its id; the run then waits before the report.
parts_start() {
  local log="$dir_case/$1" config="$dir_case/$1.yaml" approve made inside
  sed "s|$kit/script.yaml|$2|g" "$cfg" >"$config"
  # Not in place: a run in place refuses a plan of several parts, and the smoke looks at the copy.
  # A path that a printed command does not name: the run finds its config by its record.
  parts_expect 3 "$label: a plan of several parts stops at the plan gate, in the mode unattended" "$log-run.txt" \
    parts_ygg "$log-run.txt" run --project "$company" --config "$config" --graph voluspa/change --brief "$3"
  run="$(sed -n 's/^Run \([^ ]*\) stopped at approval point plan-gate\..*/\1/p' "$log-run.txt" | tail -n 1)"
  if [ -z "$run" ]; then verdict 1 "$label: the run did not stop at the plan gate (its output is $log-run.txt)"; return 1; fi
  # The run works in a copy, in a folder of its own.
  if made="$(parts_made)" && grep -q -x -F "$work/runs/$run" <<<"$made"; then verdict 0 "$label: the run has a folder in the operator's folder of the runs"
  else verdict 1 "$label: the run has no folder in the operator's folder of the runs"; fi
  inside="$work/runs/$run/company"
  if made="$(parts_made "$inside")" && grep -q -x -F "$inside/.factory/runs/$run" <<<"$made"; then verdict 0 "$label: the run has a folder in the project that it works in, its copy"
  else verdict 1 "$label: the run has no folder in the project that it works in"; fi
  parts_held "$run" "while it waits at the plan gate"
  # The approval is the operator's, as the output names it.
  approve="$(sed -n "s/^  \(ygg run approve $run plan-gate[^\[]*\) \[.*/\1/p" "$log-run.txt" | tail -n 1)"
  parts_expect 3 "$label: the run waits before $last" "$log-build.txt" parts_paste "$log-build.txt" "$approve"
  parts_held "$run" "while it waits before the report"
  parts_waits "$run"
}

# parts_waits RUN: what holds while a run waits.
parts_waits() {
  local first report got branch
  first="$(parts_state "$1" "$api")" report="$(parts_state "$1" "$last")"
  got="${first:-nothing}/${report:-nothing}"
  if [ "$got" = "delivered/waiting" ]; then verdict 0 "$label: the status says that $api is delivered and $last waits"
  else verdict 1 "$label: the status says $got of $api and $last, want delivered/waiting"; fi
  if git -C "$company/$api" rev-parse -q --verify "refs/heads/ygg/$1" >/dev/null &&
    branch="$(git -C "$company/$last" for-each-ref "refs/heads/ygg/$1")" && [ -z "$branch" ]; then
    verdict 0 "$label: the branch of $api is in the operator's repository, and $last has none"
  else
    verdict 1 "$label: ygg/$1 is not in $api alone"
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

# parts_watch FILE: until it is stopped, writes what it sees of each container of a run into FILE, a line each:
#   run ID RUN        the container ID was read, and RUN is the run that its label names
#   mount ID FOLDER   it mounts this folder of the host
#   unread ID         it is there and could not be read; a later `run ID` takes that back
#   gone ID           the engine says that a container that could not be read is gone
#   unlisted N        the engine did not list the containers, N times in a row by now
#   listed            it does again
parts_watch() {
  local id ids seen now=" " left=" " failed=0
  while sleep 0.5; do
    if ! ids="$(parts_engine ps --no-trunc --filter label=dev.ouroboric.ygg.run --format '{{.ID}}' 2>/dev/null)"; then
      failed=$((failed + 1)) ids=""
      echo "unlisted $failed" >>"$1"
    elif [ "$failed" -gt 0 ]; then
      failed=0
      echo listed >>"$1"
    fi
    for id in $left; do
      if ! parts_there "$id"; then
        echo "gone $id" >>"$1"
        left="${left/ $id / }"
      fi
    done
    for id in $ids; do
      case "$now" in *" $id "*) continue ;; esac
      # shellcheck disable=SC2016 # a Go template
      if seen="$(parts_engine inspect --type container --format \
        '{{$id := .ID}}run {{$id}} {{index .Config.Labels "dev.ouroboric.ygg.run"}}{{"\n"}}{{range .Mounts}}mount {{$id}} {{.Source}}{{"\n"}}{{end}}' "$id" 2>/dev/null)"; then
        printf '%s\n' "$seen" >>"$1"
        now="$now$id " left="${left/ $id / }"
      elif parts_there "$id"; then
        echo "unread $id" >>"$1"
        case "$left" in *" $id "*) ;; *) left="$left$id " ;; esac
      fi
    done
  done
}

parts_there() { # parts_there ID: false only when the engine says that the container is gone
  local rc=0
  parts_engine container exists "$1" 2>/dev/null || rc=$?
  [ "$rc" -ne 1 ]
}

parts_unread() { # parts_unread FILE: the containers that were there, and could not be read, a line each
  awk '$1 == "unread" { left[$2] = 1 } $1 == "run" || $1 == "gone" { delete left[$2] } END { for (id in left) print id }' "$1"
}

# parts_mounts FILE RUN...: PASS when a container of each run was seen with a mount in the smoke's folder, each container that stayed
# could be read, and none had the checkout, a folder in it or one above it. A run mounts its copy, which is in the smoke's folder: with no
# such mount, the engine tells the mounts in a way that this does not know. The engine may miss a few looks, but not five in a row, nor the
# last.
parts_mounts() {
  local file="$1" kind id rest at bad="" unread="" missing="" blind="" run count base
  shift
  at="$(cd "$company" && pwd -P)" base="$(cd "$work" && pwd -P)"
  if [ ! -s "$file" ]; then verdict 1 "$label: no container was seen, so nothing says what they mount"; return 0; fi
  if awk '$1 == "unlisted" { last = 1; if ($2 >= 5) many = 1 } $1 == "listed" { last = 0 } END { exit !(last || many) }' "$file"; then
    verdict 1 "$label: the engine did not list the containers, $(grep -c '^unlisted ' "$file") times"
    return 0
  fi
  while read -r kind id rest; do
    case "$kind" in
      mount)
        [ -n "$rest" ] || continue # no folder of the host
        rest="$(realpath -m -- "$rest")"
        case "$at/" in "${rest%/}/"*) bad="$id $rest" ;; esac
        case "$rest/" in "$at/"*) bad="$id $rest" ;; esac ;;
    esac
  done <"$file"
  unread="$(parts_unread "$file")" unread="${unread%%$'\n'*}"
  [ $# -gt 0 ] || missing="that was to start"
  for run in "$@"; do
    if ! grep -q "^run [^ ]* $run\$" "$file"; then missing="$run"
    elif ! awk -v run="$run" -v base="$base/" '$1 == "run" && $3 == run { of[$2] = 1 }
      $1 == "mount" && of[$2] && index(substr($0, length($1 $2) + 3), base) == 1 { found = 1 } END { exit !found }' "$file"; then blind="$run"; fi
  done
  count="$(awk '$1 == "run" && !seen[$2]++ { n++ } END { print n + 0 }' "$file")"
  if [ -n "$bad" ]; then verdict 1 "$label: a container mounted the checkout, a folder in it or one above it: $bad"
  elif [ -n "$unread" ]; then verdict 1 "$label: the engine did not say what a container mounts: $unread"
  elif [ -n "$missing" ]; then verdict 1 "$label: no container of the run $missing was seen, so nothing says what they mount"
  elif [ -n "$blind" ]; then verdict 1 "$label: no mount of the run $blind was seen in the smoke's folder, so nothing says what its containers mount"
  else verdict 0 "$label: of $count containers seen, none mounted the checkout, a folder in it or one above it"; fi
}

# parts_push RUN: pushes what the run delivered, with the command that the status prints. Only a run that is done prints none.
parts_push() {
  local command
  command="$(parts_line "$1" "ygg run push")"
  if [ -z "$command" ] && [ "$(parts_status "$1" | sed -n 's/^status:  *//p')" = "done" ]; then command="ygg run push $1"; fi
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
  if git -C "$company/$last" show "ygg/$1:$3" >"$dir_case/copy" 2>/dev/null &&
    git -C "$src/api.git" show "$4:$2" 2>/dev/null | cmp -s - "$dir_case/copy"; then
    verdict 0 "$label: the report was built with $2 as it was merged"
  else
    verdict 1 "$label: $3 of the report's branch is not $2 of the merged commit $4"
  fi
}

# parts_too_early RUN COMMAND: pastes a command that says that something is live before it is merged. It is refused, and says why.
parts_too_early() {
  local before after log="$dir_case/before.txt"
  if ! before="$(parts_record "$1")"; then verdict 1 "$label: the record of the run can't be read before the printed command"; return 0; fi
  parts_expect 2 "$label: before the merge the printed command is refused, as nothing can be live yet" "$log" parts_paste "$log" "$2"
  if grep -q -F -- "--live is refused for \"$api\", and nothing of your answer was recorded: it can be live only after its merge" "$log"; then
    verdict 0 "$label: the refusal says that it can be live only after the merge, and that nothing was recorded"
  else
    verdict 1 "$label: the refusal does not say that it can be live only after the merge (its output is $log)"
  fi
  if ! after="$(parts_record "$1")"; then verdict 1 "$label: the record of the run can't be read after the printed command"
  elif [ "$before" = "$after" ]; then verdict 0 "$label: the run waits as before: its status and its record are the same"
  else verdict 1 "$label: the run does not wait as before: its status or its record is another one"; fi
}

# parts_record RUN: the status of a run, and the sums of its state and its ledger. Exit 1 when one can't be read.
parts_record() {
  local dir="$work/runs/$1/company/.factory/runs/$1"
  parts_status "$1"
  sha256sum "$dir/run.json" "$dir/ledger.jsonl" 2>/dev/null
}

parts_case() { # parts_case squash|review|live|nested
  local want="$1" script="$dir_case/script.yaml" brief="$parts_data/brief.md" command order state branch live="The page of the API is up."
  if [ "$want" = live ]; then sed "s|@LIVE@|$live|" "$parts_data/script.yaml" >"$script"; else sed '/"live": "@LIVE@"/d' "$parts_data/script.yaml" >"$script"; fi
  if [ "$want" = nested ]; then parts_nested_script "$script"; brief="$parts_data/nested.md"; fi
  parts_start a "$script" "$brief" || return 0
  runs=("$run")
  order="$(parts_status "$run" | sed -n 's/^part:  *\([^:]*\): .*/\1/p' | tr '\n' ' ')"
  order="${order% }"
  if [ "$order" = "$api $web $last" ]; then verdict 0 "$label: the status lists the parts as $order, which is not the plan's order"
  else verdict 1 "$label: the status lists the parts as ${order:-nothing}"; fi
  if [ "$(parts_state "$run" "$web")" = delivered ]; then verdict 0 "$label: the website is delivered at the first wait for a merge"
  else verdict 1 "$label: the website is not delivered at the first wait"; fi

  command="$(parts_line "$run")"
  if [ "$want" = live ]; then parts_too_early "$run" "$command"
  else parts_expect 3 "$label: after the printed command, before the merge, the run still waits" "$dir_case/before.txt" parts_paste "$dir_case/before.txt" "$command"; fi
  parts_held "$run" "after the printed command before the merge"
  parts_push "$run"
  if grep -q -F "$web was built on $api, so merge $api first" "$dir_case/push-$run.txt"; then verdict 0 "$label: the push says that $api is merged before $web"
  else verdict 1 "$label: the push does not say that $api is merged before $web (its output is $dir_case/push-$run.txt)"; fi
  if parts_ygg "$dir_case/again.txt" run push "$run" && grep -q "already pushed" "$dir_case/again.txt"; then verdict 0 "$label: a second push says that it is already pushed"
  else verdict 1 "$label: a second push does not say that it is already pushed (its output is $dir_case/again.txt)"; fi
  if [ "$want" = review ]; then parts_merge "$run" "$api" altered || return 0; else parts_merge "$run" "$api" squash || return 0; fi
  command="$(parts_line "$run")"
  case "$want" in
    squash | nested) ;;
    review)
      parts_expect 3 "$label: a merge that review altered keeps the run at the gate" "$dir_case/altered.txt" parts_paste "$dir_case/altered.txt" "$command"
      parts_held "$run" "after the altered merge"
      command="$(parts_line "$run" '<commit>')"
      command="${command//<commit>/$merged}" # what the line asks a person for
      ;;
    live)
      # shellcheck disable=SC2046 # seen_flag gives two words, or none with an older ygg
      parts_expect 3 "$label: the merge alone is not enough where the plan asks for what is live" "$dir_case/merged.txt" \
        parts_ygg "$dir_case/merged.txt" run approve "$run" part-done \
        $(seen_flag "$run" part-done "$dir_case/a-build.txt" "$dir_case/before.txt") --project "$company"
      parts_held "$run" "after the merge alone"
      git -C "$company/$api" fetch -q origin
      # shellcheck disable=SC2046 # as above
      parts_expect 3 "$label: the merge that was fetched is not enough either" "$dir_case/fetched.txt" \
        parts_ygg "$dir_case/fetched.txt" run approve "$run" part-done \
        $(seen_flag "$run" part-done "$dir_case/merged.txt") --project "$company"
      parts_held "$run" "after the fetch"
      state="$(parts_state "$run" "$api")"
      if [ "$state" = merged ]; then verdict 0 "$label: the status says that $api is merged"
      else verdict 1 "$label: the status says ${state:-nothing} of $api, want merged"; fi
      command="$(parts_line "$run" "$live")"
      ;;
  esac
  parts_expect 0 "$label: the printed command after the merge ends the run" "$dir_case/after.txt" parts_paste "$dir_case/after.txt" "$command"
  parts_ends "$run" openapi.yaml "$copy" "$merged"
  if [ -n "$shop" ]; then
    # A person moves the pointers after the merge, so the run delivers nothing in the shop. The company is the project of the
    # run, so the run's documents and pins come there as a branch.
    if branch="$(git -C "$company/$shop" for-each-ref "refs/heads/ygg/$run")" && [ -z "$branch" ]; then
      verdict 0 "$label: $shop has no branch of the run"
    else verdict 1 "$label: $shop has a branch of the run"; fi
    parts_company_branch "refs/heads/ygg/$run"
  fi
}

# parts_company_branch REF: REF of the company holds the six documents of one change folder, new, and other library pins in
# umbrella.yaml, and it changes nothing else. What it changes is kept in $dir_case/company-branch.txt.
parts_company_branch() {
  local changed folder other lacks="" f
  if ! changed="$(git -C "$company" diff --name-only --no-renames --ignore-submodules=none HEAD "$1" -- 2>/dev/null)" ||
    ! folder="$(grep -m 1 -o '^docs/2-engineering/changes/[^/]*/' <<<"$changed")"; then
    verdict 1 "$label: the company has no documents of the run on a branch"
    return
  fi
  git -C "$company" diff --raw -p --no-renames --ignore-submodules=none HEAD "$1" -- >"$dir_case/company-branch.txt"
  other="$changed"
  for f in proposal.md proposal.json delta.md delta.json tasks.md plan.json; do
    git -C "$company" cat-file -e "$1:$folder$f" 2>/dev/null && ! git -C "$company" cat-file -e "HEAD:$folder$f" 2>/dev/null || lacks="$lacks, $f"
    other="$(grep -v -x -F -e "$folder$f" <<<"$other" || true)"
  done
  grep -q -x -F umbrella.yaml <<<"$changed" || lacks="$lacks, umbrella.yaml"
  other="$(grep -v -x -F -e umbrella.yaml <<<"$other" || true)"
  if [ -n "$other" ]; then
    verdict 1 "$label: the company's branch of the run changes ${other//$'\n'/, }, want its documents and pins alone"
  elif [ -n "$lacks" ]; then
    verdict 1 "$label: the company's branch of the run lacks ${lacks#, }"
  elif ! diff <(parts_no_pins HEAD) <(parts_no_pins "$1") >/dev/null; then
    verdict 1 "$label: the company's branch of the run changes more of umbrella.yaml than the pins of the libraries"
  else verdict 0 "$label: the company's branch of the run has its documents and pins, and moves no pointer"; fi
}

# parts_no_pins REF: umbrella.yaml of the company at REF without its block "libraries".
parts_no_pins() {
  git -C "$company" show "$1:umbrella.yaml" | awk '/^[^ ]/ { pins = /^libraries:/ } !pins'
}

# parts_nested_script FILE: writes into FILE the script of the case nested: nested-script.yaml, with the two tasks of the shop from the one
# in FILE at its line @SHOP@.
parts_nested_script() {
  awk '/^  version-t001-implement:/ { on = 1 } /^  version-t003-implement:/ { on = 0 } on' "$1" >"$1.shop"
  sed -e "/^  # @SHOP@/{r $1.shop" -e 'd}' "$parts_data/nested-script.yaml" >"$1"
}

parts_two() { # two runs at once on the same repositories, of which the second changes other files
  local first second m1 m2 script="$dir_case/script.yaml" base
  sed '/"live": "@LIVE@"/d' "$parts_data/script.yaml" >"$script"
  (label="$label, the first run"; results=() reasons=(); parts_start a "$script" "$parts_data/brief.md" || true; parts_save a) >"$dir_case/a.txt" 2>&1 &
  local one=$!
  (label="$label, the second run"; results=() reasons=(); parts_start b "$parts_data/region.yaml" "$parts_data/region.md" || true; parts_save b) >"$dir_case/b.txt" 2>&1 || true
  wait "$one" || true
  parts_take a; first="$run"
  parts_take b; second="$run"
  runs=(${first:+"$first"} ${second:+"$second"})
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

# The lines and the run of a start in a subshell, for the shell that waits for it. Lines that did not come are a FAIL.
parts_save() {
  printf '%s\n' "${run:-}" >"$dir_case/$1.id"
  [ "${#results[@]}" -eq 0 ] || printf '%s\n' "${results[@]}" >"$dir_case/$1.results"
}
parts_take() {
  local line
  run=""
  if [ ! -f "$dir_case/$1.id" ] || [ ! -f "$dir_case/$1.results" ]; then verdict 1 "$label: the lines of the run $1 are not there (its output is $dir_case/$1.txt)"; return 0; fi
  run="$(cat "$dir_case/$1.id")"
  while IFS= read -r line; do
    case "$line" in PASS*) verdict 0 "${line#PASS  }" ;; FAIL*) verdict 1 "${line#FAIL  }" ;; esac
  done <"$dir_case/$1.results"
}

# An end in the middle leaves no watch, and says so in the last line, as a FAIL does.
parts_cut() {
  local rc=$?
  [ -z "$watcher" ] || kill "$watcher" 2>/dev/null || true
  echo "smoke-change: the folder is $work"
  last_line "FAIL ($label: the smoke ended in the middle, with exit code $rc)"
}

parts_smoke() { # parts_smoke CASE...
  local before after id
  for label in "$@"; do
    echo; echo "smoke-change: the case $label"
    dir_case="$work/$label" run="" merged="" runs=() watcher=""
    trap parts_cut EXIT
    mkdir -p "$dir_case"
    parts_names "$label"
    parts_company "$dir_case"
    if ! before="$(parts_standing)"; then
      verdict 1 "$label: git does not say how the operator's checkout stands before the run"
      trap - EXIT
      continue
    fi
    parts_watch "$dir_case/mounts.txt" & watcher=$!
    if [ "$label" = two ]; then parts_two; else parts_case "$label"; fi
    if kill "$watcher" 2>/dev/null; then wait "$watcher" 2>/dev/null || true
    else verdict 1 "$label: the watch of the containers ended before the case did"; fi
    if [ -e "$dir_case/mounts.txt" ]; then # the watch may have ended before its next look
      for id in $(parts_unread "$dir_case/mounts.txt"); do
        parts_there "$id" || echo "gone $id" >>"$dir_case/mounts.txt"
      done
    fi
    parts_mounts "$dir_case/mounts.txt" "${runs[@]}"
    # A fetch, which a person ran, moves only what `status` says of origin.
    # shellcheck disable=SC2001 # a line each
    if ! after="$(parts_standing)"; then
      verdict 1 "$label: git does not say how the operator's checkout stands after the run"
    elif [ "$(sed '/^## /s/ \[.*\]$//' <<<"$before")" = "$(sed '/^## /s/ \[.*\]$//' <<<"$after")" ]; then
      verdict 0 "$label: each repository of the operator's checkout has the commit, the branch and the \`git status\` that it had"
    else
      verdict 1 "$label: a repository of the operator's checkout has another commit, branch or \`git status\`"
    fi
    trap - EXIT
  done
}
