#!/usr/bin/env bash
# Sourced, by bash: what a script needs that takes endpoints from the operator's factory.yaml, or makes a report of a run.
#   . "$(dirname "$0")/lib/ygg-endpoints.sh"
#   ygg_config_place FILE         0 when ygg takes FILE where it stands; else 2, with the reason on standard error. ygg
#                                 refuses a config that names endpoints, or a command that gives a credential, when the
#                                 file or a link that leads to it is in a git repository, since an agent can edit it.
#                                 Only a file with no such word at all, comments included, passes there: this can refuse
#                                 a file that ygg takes. A FILE that is not there, or is a pipe, is 2.
#   ygg_endpoints_copy FROM [TO]  writes the `endpoints` block of FROM, alone and with no empty or comment line, to the
#                                 new file TO, with mode 600. Every other line stays as it is, to the byte. 0 done; 2
#                                 refused, with the reason: the place of FROM, as above, a TO that is there, or a FROM
#                                 that is not in the plain form; 3, with no word, when FROM has no such block. Nothing
#                                 is left behind on 2 and 3, or by Ctrl-C, SIGTERM and SIGHUP; after SIGKILL a file with
#                                 mode 600 can stay. Without TO it only checks.
#                                 The plain form: one document; `endpoints:` alone in the first column; below it one
#                                 `key: value` or `- value` a line, where a value can be { } or [ ] that closes on its
#                                 line; no anchor, alias, tag, tab, or text of several lines. The reason names the line
#                                 and says what to write instead, and has nothing of what the line holds.
#   ygg_endpoints_hide [FILE...]  copies standard input to standard output, with the name of an endpoint in place of its
#                                 host and address. The hosts are those of every url in each FILE (the first that names
#                                 one gives its name), and of claude and openrouter; one that stands in no entry of the block becomes [host]. Other addresses go
#                                 too, since the config does not say where a name leads: they get the name of the one
#                                 endpoint of their line, else [address]. localhost and 127.0.0.1 stay, and so do four
#                                 numbers of a public address that can be a version: with no port, and with nothing of
#                                 the network in their line. A host that is a common word, as in http://build:1, is
#                                 replaced wherever that word stands alone. When a url of a FILE can have been missed, it
#                                 warns on standard error, and still gives the output and 0. 2, and no output, when a
#                                 FILE can't be read.
# From another program: bash -c '. "$1"; ygg_config_place "$2"' _ LIB FILE
# They need python3. The work is in endpoints.py beside this file.
_ygg_endpoints_py="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null && pwd)/endpoints.py"
ygg_config_place() { python3 -I "$_ygg_endpoints_py" place "$@"; }
ygg_endpoints_copy() { python3 -I "$_ygg_endpoints_py" copy "$@"; }
ygg_endpoints_hide() { python3 -I "$_ygg_endpoints_py" hide "$@"; }
