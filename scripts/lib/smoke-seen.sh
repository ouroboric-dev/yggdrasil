#!/usr/bin/env bash
# Sourced by the smoke scripts that answer a stop of a run (change a-run-that-waits): the code of a stop is taken from
# what ygg printed for that stop, and is never asked for before an answer is sent.

# seen_flag RUN GATE FILE...: the words "--seen <code>" as the last command that ygg printed in the files for an answer at
# GATE of RUN has them. Nothing when ygg printed none, as an older ygg does. A line that begins with "$ " is a command
# that was pasted, not one that ygg printed. A file that is not there holds nothing.
seen_flag() {
  local run="$1" gate="$2"
  shift 2
  { cat -- "$@" 2>/dev/null || true; } | grep -v '^\$ ' |
    grep -E -o "ygg run (approve|reject) $run $gate --seen [0-9a-f]{8}" | tail -n 1 | grep -o -e '--seen .*' || true
}
