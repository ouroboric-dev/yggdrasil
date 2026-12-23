#!/usr/bin/env bash
# Sourced: company_script HERE NAME prints the path of the script NAME in the scripts/ folder of the company umbrella
# that holds this checkout (HERE/../../../scripts, as in ouroboric/products/yggdrasil/scripts), or in the folder
# OUROBORIC_SCRIPTS names (when it is set, it is the only place looked in). Exit 1, printing nothing, when the file is
# not there: a few proofs run the company's backlog flow or research scripts, and a checkout of this repository alone
# does not have them. The caller says so and stops, or skips the case.
#   . "$HERE/lib/company-scripts.sh"
company_script() {
  local d="${OUROBORIC_SCRIPTS-$1/../../../scripts}"
  [ -f "$d/$2" ] || return 1
  printf '%s\n' "$d/$2"
}
