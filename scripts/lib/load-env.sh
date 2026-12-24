# shellcheck shell=bash
# Sourced: loads the credentials file, which is optional. A caller writes, in the subshell that runs ygg:
#   YGG_LOAD_ENV_FILE="$envfile" . "$HERE/lib/load-env.sh"
# It does what `set -a; . FILE; set +a` does at the caller's own level, `declare` and `typeset` lines included. That is
# why it is a file to source and not a function: in a function those lines would make locals, lost when it returns.
# A missing file, or anything that is not a regular file, is not loaded and nothing is said: ygg then has the credential
# from its config or its environment, or says itself that it has none. The answer is 0 when the file loaded or is not
# there, 1 when it did not load, 2 when YGG_LOAD_ENV_FILE is not set. It unsets YGG_LOAD_ENV_FILE and puts the shell
# options back as they were.
# Nothing of the file is shown: tracing is off while it loads, and what the shell would print about a line of it is
# dropped. So a name it uses and does not set is empty, not an error that would quote it. A file the shell cannot read
# or parse is named on standard error. Under `set -e` a line that fails stops the caller, as with a plain source.
{ _ygg_opts="$-"; set +xvu; } 2>/dev/null
if [ -z "${YGG_LOAD_ENV_FILE+set}" ]; then
  echo "ygg: lib/load-env.sh: set YGG_LOAD_ENV_FILE to the credentials file first" >&2
  _ygg_rc=2
else
  _ygg_rc=0
  if [ -f "$YGG_LOAD_ENV_FILE" ]; then
    _ygg_file="$YGG_LOAD_ENV_FILE"
    case "$_ygg_file" in */*) ;; *) _ygg_file="./$_ygg_file" ;; esac # `.` searches PATH for a name with no slash
    # Said before the load: under `set -e` a file that does not load stops the shell at the `.` below. -n runs nothing.
    if ! "$BASH" -n "$_ygg_file" >/dev/null 2>&1 || [ ! -r "$_ygg_file" ]; then
      echo "ygg: the credentials file $YGG_LOAD_ENV_FILE could not be loaded" >&2
      _ygg_rc=1
    fi
    set -a
    # shellcheck source=/dev/null
    . "$_ygg_file" >/dev/null 2>&1
    # shellcheck disable=SC2181 # `if !` or `||` on the line above would switch `set -e` off inside the file
    if [ "$?" -ne 0 ] && [ "$_ygg_rc" -eq 0 ]; then
      echo "ygg: the credentials file $YGG_LOAD_ENV_FILE could not be loaded" >&2
      _ygg_rc=1
    fi
    case "$_ygg_opts" in *a*) ;; *) set +a ;; esac
  fi
fi
unset YGG_LOAD_ENV_FILE _ygg_file
case "$_ygg_opts" in *u*) set -u ;; esac
case "$_ygg_opts" in *v*) set -v ;; esac
case "$_ygg_opts" in *x*) set -x ;; esac
# One eval, so that the two names are gone and the status is still given.
eval "unset _ygg_opts _ygg_rc; return $_ygg_rc"
