#!/usr/bin/env bash
# Tests for lib/ygg-endpoints.sh.   scripts/tests/ygg-endpoints.test.sh
# No ygg, no engine, no network. The hosts and the secrets are made up.
# shellcheck disable=SC2016,SC2034,SC2329 # the $1 of the small programs is theirs; gives, says, quiet and warning run through eval
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB="$HERE/../lib/ygg-endpoints.sh"
T="$(cd "$(mktemp -d)" && pwd -P)"
trap 'rm -rf -- "$T"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
fail=0
check() {
  local d="$1"; shift
  if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fail=1; [ -z "${VERBOSE:-}" ] || sed 's/^/     | /' "$T/out" "$T/err"; fi
}
# Each call is made as another program makes it.
call() { bash -c '. "$1" || exit 99; shift; "$@"' _ "$LIB" "$@" >"$T/out" 2>"$T/err"; rc=$?; }
gives() { [ "$rc" -eq "$1" ] || { echo "     exit $rc, want $1"; return 1; }; }
says() { grep -q -F -- "$1" "$T/err"; }
quiet() { [ ! -s "$T/out" ] && [ ! -s "$T/err" ]; }

mkdir -p "$T/safe" "$T/repo/deep" "$T/worktree"
git init -q "$T/repo"
echo "gitdir: $T/elsewhere" >"$T/worktree/.git"
C="$T/safe/factory.yaml"
cat >"$C" <<'EOF'
mode: unattended
endpoints: # mine
  claude: {}
  # an old one: sk-made-up-inside
  spark:
    url: http://spark:8080/v1
    credential: { command: [pass, show, spark] }
  "lab": { url: "https://Models.Example:8443/v1", paid: false }

  six: { url: "http://[fd00:aa::15]:9000/v1" }
  four:
    url: http://10.20.30.40/v1
  near: { url: http://127.0.0.1:4321/v1 }
# of the next key: sk-made-up-neighbour

# and more
serve: { default: [spark] }
EOF

# --- ygg_config_place
call ygg_config_place "$C"
check "a config outside every repository passes, with no word" eval 'gives 0 && quiet'
refused() { call ygg_config_place "$2"; check "$1 is refused, with the reason" eval 'gives 2 && says "git repository" && [ ! -s "$T/out" ]'; }
cp "$C" "$T/repo/factory.yaml"; cp "$C" "$T/repo/deep/factory.yaml"; cp "$C" "$T/worktree/factory.yaml"
refused "a config in a repository" "$T/repo/factory.yaml"
refused "a config in a folder below one" "$T/repo/deep/factory.yaml"
refused "a config in a worktree, whose .git is a file" "$T/worktree/factory.yaml"
ln -s "$T/repo/factory.yaml" "$T/safe/into"; refused "a link into a repository" "$T/safe/into"
ln -s ../safe/factory.yaml "$T/repo/out"; refused "a link in a repository to a file outside" "$T/repo/out"
ln -s "$T/repo/out" "$T/safe/through"; refused "a link through a repository and out again" "$T/safe/through"
ln -s "$T/safe" "$T/repo/folder"; refused "a folder's link in a repository" "$T/repo/folder/factory.yaml"
ln -s "$T/repo" "$T/safe/folder"; refused "a folder's link into a repository" "$T/safe/folder/factory.yaml"
refused "a path with .. out of a linked folder" "$T/repo/folder/../repo/factory.yaml"
(cd "$T/repo/folder" && call ygg_config_place factory.yaml && exit "$rc"); rc=$?
check "a relative path in a folder that was reached through a repository's link is refused" gives 2
(cd "$T/safe" && call ygg_config_place factory.yaml && exit "$rc"); rc=$?
check "a relative path outside passes" gives 0
ln -s "$C" "$T/safe/link"; call ygg_config_place "$T/safe/link"; check "a link outside every repository passes" gives 0
ln -s loop "$T/safe/loop"; call ygg_config_place "$T/safe/loop"; check "links in a circle are refused" eval 'gives 2 && says "too many links"'
call ygg_config_place "$T/safe/none"; check "a file that is not there is refused, by name" eval 'gives 2 && says "$T/safe/none: No such file"'
call ygg_config_place ""; check "an empty name is refused" gives 2
call ygg_config_place; check "no name is refused" eval 'gives 2 && says usage'
mkfifo "$T/safe/pipe"; call timeout 5 bash -c '. "$1"; ygg_config_place "$2"' _ "$LIB" "$T/safe/pipe"
check "a pipe is refused, and not waited for" eval 'gives 2 && says "not a regular file"'
odd="$T/safe/-a 'b\" \$(touch ran) *"$'\n''é;'
cp "$C" "$odd"; call ygg_config_place "$odd"; check "any character can be in the path" gives 0
mkdir -p "$T/repo/$(basename "$odd")"; cp "$C" "$T/repo/$(basename "$odd")/f"; refused "and such a path in a repository" "$T/repo/$(basename "$odd")/f"
(cd "$T/safe" && cp "$C" ./-f && call ygg_config_place -f && exit "$rc"); rc=$?
check "a name that begins with a dash is a name" gives 0
check "and no word of a path was run" test ! -e ran -a ! -e "$T/safe/ran"
place_of() { printf '%b' "$1" >"$T/repo/x.yaml"; call ygg_config_place "$T/repo/x.yaml"; }
place_of 'roles:\n  planner: { agent: scripted, model: none }\nbudget:\n  per_run: { tokens: 1 }\n'
check "a config in a repository with no endpoints and no command of a credential passes, as with ygg" gives 0
# The words count in a comment too: a line that looks like one can be a part of a text.
for t in 'x: 1\n# endpoints: none\n' 'x: "a\n # b", endpoints: {}\n' 'x: 1\n\xc2\xa0# endpoints\n' '"end\\\\x70oints": {}\n' 'x: 1\n? endpoints\n: {}\n' '{endpoints: {}}\n' 'trackers:\n  - { token: { command: [x] } }\n' 'credentials: {}\n' '\\xff\\xfee\\x00\n'; do
  place_of "$t"; check "in a repository, $t is refused" gives 2
done

# --- ygg_endpoints_copy
(umask 000; call ygg_endpoints_copy "$C" "$T/safe/copy"; exit "$rc"); rc=$?
check "the block is copied, with no word" eval 'gives 0 && quiet'
check "with mode 600, whatever the umask" test "$(stat -c %a "$T/safe/copy")" = 600
(umask 777; call ygg_endpoints_copy "$C" "$T/safe/copy2"; exit "$rc"); rc=$?
check "also with a umask that takes all" test "$(stat -c %a "$T/safe/copy2")" = 600
check "it is the block alone, with no comment line" diff - "$T/safe/copy" <<'EOF'
endpoints: # mine
  claude: {}
  spark:
    url: http://spark:8080/v1
    credential: { command: [pass, show, spark] }
  "lab": { url: "https://Models.Example:8443/v1", paid: false }
  six: { url: "http://[fd00:aa::15]:9000/v1" }
  four:
    url: http://10.20.30.40/v1
  near: { url: http://127.0.0.1:4321/v1 }
EOF
# Only the plain form is taken, in which each line can be judged by itself.
takes() { # NAME TEXT WANT
  printf '%b' "$2" >"$T/safe/form"; printf '%b' "$3" >"$T/want"; rm -f "$T/safe/form.copy"
  call ygg_endpoints_copy "$T/safe/form" "$T/safe/form.copy"
  check "taken: $1" eval 'gives 0 && quiet && diff "$T/want" "$T/safe/form.copy"'
}
unplain() { # NAME LINE WORDS TEXT
  printf '%b' "$4" >"$T/safe/form"; call ygg_endpoints_copy "$T/safe/form" "$T/safe/no"
  check "refused: $1, with its line and what to write" eval 'gives 2 && says "form: line '"$2"': " && says "'"$3"'" && [ ! -e "$T/safe/no" ] && ! grep -q made-up "$T/err"'
}
takes "one document that begins with ---" '--- # one\nendpoints: { claude: {} }\nb: 1\n' 'endpoints: { claude: {} }\n'
takes "an end of the line as Windows writes it" 'endpoints:\r\n  # x\r\n  claude: {}\r\nb: 1\r\n' 'endpoints:\r\n  claude: {}\r\n'
takes "a value in brackets on the line below its key" 'endpoints:\n  a:\n    models:\n      m-1.5:\n        {as: x/m-1.5, efforts: [low, high]}\n' 'endpoints:\n  a:\n    models:\n      m-1.5:\n        {as: x/m-1.5, efforts: [low, high]}\n'
takes "a command as a list, with a # and a \\\\ in a text" 'endpoints:\n  a:\n    credential:\n      command:\n      - sh\n      - -c\n      - "x # \\\\t"\nb:\n- 1\n' 'endpoints:\n  a:\n    credential:\n      command:\n      - sh\n      - -c\n      - "x # \\\\t"\n'
takes "a config whose other keys are not plain" 'a: |\n  x: "\n  # y\nb: {\n  c: 1\n}\nendpoints:\n  claude: {}\n' 'endpoints:\n  claude: {}\n'
B='endpoints:\n  a:\n    credential:\n      command:\n'
unplain "a text after |" 7 "several lines: write it on the line of its key" "$B"'      - python3\n      - -c\n      - |\n        made-up\n\n        # b\n'
unplain "a text after >-" 5 "several lines" "$B"'      - >-\n        made-up\n'
unplain "a quoted text of two lines" 5 "several lines" "$B"'      - "made-up\n\n        # b"\n'
unplain "a line that ends with a \\\\" 5 "several lines" "$B"'      - "made-up\\\\\n        # b"\n'
unplain "a text that goes on in the next line" 6 "several lines" "$B"'      - made-up\n        - more\n'
unplain "a bracket that goes on in the next line" 3 "with no bracket around them" 'endpoints:\n  a:\n    credential: { command: [x,\n      # b\n      made-up] }\n'
unplain "a quote within a word, in brackets" 2 "put the whole value in quotes" "endpoints:\n  a: [it's, \"b's, ]\n  # b\n  c: \"]\n"
unplain "a list over several lines" 3 "or one \\\`- value" 'endpoints:\n  a:\n    command: [ # x\n      made-up,\n    ]\n'
unplain "a # within a value in brackets" 2 "put the whole value in quotes" 'endpoints:\n  a: { url: https://made-up/v1#a }\n'
unplain "an entry that takes the keys of another" 3 "an alias" 'endpoints:\n  a:\n    <<: *a\n'
unplain "an end of the document" 3 "take the line out" 'endpoints:\n  a: {}\n...\n'
unplain "a byte order mark" 1 "save the file without one" '\xef\xbb\xbfendpoints:\n  a: {}\n'
unplain "an anchor" 2 "write the value itself" 'endpoints:\n  a: &x { url: http://made-up }\n'
unplain "an alias" 3 "write the value itself" 'a: &x http://made-up\nendpoints:\n  a: { url: *x }\n'
unplain "a tag" 1 "write the value itself" 'endpoints: !!map\n  a: {}\n'
unplain "a tab" 2 "write spaces" 'endpoints:\n\ta: {}\n'
unplain "a line break that only YAML knows" 2 "write spaces" 'endpoints:\n  a: { x: "\xe2\x80\xa8 # b" }\n'
unplain "a second document" 3 "one document" 'endpoints:\n  a: {}\n---\nb: 1\n'
unplain "a second block" 3 "write one" 'endpoints:\n  a: {}\nendpoints:\n  b: {}\n'
unplain "a config in brackets" 1 "each key of the top on a line" '{ endpoints: { a: {} } }\n'
unplain "a key after ?" 2 "each key of the top on a line" 'b: 1\n? endpoints\n: {}\n'
unplain "a key in quotes" 1 'write \`endpoints:\`' '"endpoints":\n  a: {}\n'
unplain "a key with a sign by its number" 1 "each key of the top on a line" '"end\\\\x70oints":\n  a: {}\n'
unplain "a key with a tag" 1 "each key of the top on a line" '!!str endpoints:\n  a: {}\n'
unplain "a config that takes keys from another place" 2 "each key of the top on a line" 'a: &x {}\n<<: *x\n'
printf '\377\376' >"$T/safe/form"; call ygg_endpoints_copy "$T/safe/form"; check "refused: bytes that are no UTF-8" eval 'gives 2 && says "not UTF-8"'
# Many made-up blocks: a plain one comes out line by line as it was, and one with a text of several lines never does.
cat >"$T/many.py" <<'EOF'
import random, sys
sys.dont_write_bytecode = True
sys.path.insert(0, sys.argv[1])
import endpoints as e

r = random.Random(41)
SCALARS = ["x", "a b", "-c", "http://h:1/v1", '"a: # b"', "'it''s'", '"\\"\\t"', "a#b", "{}", "[a, 'b # c', \"d\"]", "{ k: [1, { l: m }] }"]
def several(pad):
    noise = [r.choice(["", "  # b", "# c", pad + "# d", pad + "k: v", pad + "- w"]) for _ in range(r.randint(1, 3))]
    return r.choice([["|", pad + "t", *noise, pad + "u"], [">-", pad + "t", *noise, pad + "u"], ['"t', *noise, pad + 'u"'],
                     ["'t", *noise, pad + "u'"], ["t", pad + "u"], ["t", pad + "- u"], ["[t,", *noise, pad + "u]"], ["{ t: 1,", pad + "u: 2 }"],
                     ['"t\\', *noise, pad + 'u"'], ["[it's, \"b's, ]", *noise, pad + 'u"]']])
def noise():
    return [r.choice(["", "   ", "# n", "    # n: |", "  #- 'n"]) for _ in range(r.choice([0, 0, 1, 2]))]
def block(bad):
    out, spots = ["endpoints:" + r.choice(["", " ", " # t"])], []
    for i in range(r.randint(1, 4)):
        out += noise() + [f"  {r.choice(['e', chr(34) + 'q', 'a.b-'])}{i}".replace(f'"q{i}', f'"q{i}"') + ":"]
        for k in range(r.randint(1, 3)):
            out += noise()
            if r.random() < 0.5:
                spots.append((len(out), "      ")); out += [f"    k{k}: " + r.choice(SCALARS)]
            else:
                out += [f"    k{k}:"]
                for _ in range(r.randint(1, 3)):
                    out += noise(); spots.append((len(out), "        ")); out += ["      - " + r.choice(SCALARS)]
    if bad:
        at, pad = r.choice(spots)
        text = several(pad)
        head = out[at][: len(pad)] if out[at].lstrip().startswith("- ") else out[at].split(": ")[0] + ": "
        out[at : at + 1] = [head + text[0], *text[1:]]
    return out
for n in range(4000):
    bad = n % 2 == 1
    lines = block(bad)
    data = "\n".join(["a: 1", *lines, "# after", "b: 2", ""]).encode()
    try:
        got = e.block_of(data)
    except e.Refused as why:
        got = None if bad else why
    want = None if bad else [x for x in lines if x.strip(" ") and not x.lstrip(" ").startswith("#")]
    if got != want:
        sys.exit(f"{data.decode()}\n--- gave {got}")
EOF
check "4000 made-up blocks: a plain one is the same line by line, a text of several lines is refused" python3 -I "$T/many.py" "$HERE/../lib"
echo mine >"$T/safe/there"; call ygg_endpoints_copy "$C" "$T/safe/there"
check "a file that is there is refused, and stays" eval 'gives 2 && says "File exists" && [ "$(cat "$T/safe/there")" = mine ]'
ln -s "$T/safe/new" "$T/safe/dangling"; call ygg_endpoints_copy "$C" "$T/safe/dangling"
check "a link is not written through" eval 'gives 2 && [ ! -e "$T/safe/new" ]'
call ygg_endpoints_copy "$T/safe/into" "$T/safe/no"
check "a source that ygg refuses for its place is refused, and nothing is made" eval 'gives 2 && says "git repository" && [ ! -e "$T/safe/no" ]'
printf 'mode: x\n# endpoints: {}\nb:\n- { endpoints: 1 }\n' >"$T/safe/bare"; call ygg_endpoints_copy "$T/safe/bare" "$T/safe/no"
check "a source with no block gives 3 and no word, and nothing is made" eval 'gives 3 && quiet && [ ! -e "$T/safe/no" ]'
call ygg_endpoints_copy "$C" "$T/none/no"; check "a folder that is not there is refused" eval 'gives 2 && says "No such file"'
call bash -c '. "$1"; ulimit -f 0; trap "" XFSZ; ygg_endpoints_copy "$2" "$3"' _ "$LIB" "$C" "$T/safe/full"
check "a write that fails leaves nothing behind" eval '[ "$rc" -ne 0 ] && [ ! -e "$T/safe/full" ]'
# The file is opened as the one that was judged: a link that takes its place meanwhile is not followed.
check "a file that becomes a link after its place was judged is not read" python3 -I -c '
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, sys.argv[1])
import endpoints as e
e.resolve = lambda p: (p, None)
try: e.read(sys.argv[2])
except OSError: sys.exit(0)
sys.exit(1)' "$HERE/../lib" "$T/safe/link"
check "a terminal that closes while the file is written leaves nothing behind" python3 -I -c '
import os, runpy, signal, sys
sys.dont_write_bytecode = True
lib, source, to = sys.argv[1:]
real = os.fchmod
def hang_up(*a):
    real(*a); os.kill(os.getpid(), signal.SIGHUP)
os.fchmod = hang_up
sys.argv = ["endpoints.py", "copy", source, to]
try: runpy.run_path(lib + "/endpoints.py", run_name="__main__")
except SystemExit as e: sys.exit(not (e.code == 129 and not os.path.exists(to)))' "$HERE/../lib" "$C" "$T/safe/hup"
ls -A "$T/safe" >"$T/before"; call ygg_endpoints_copy "$C"
check "without a second file it only checks" eval 'gives 0 && quiet && ls -A "$T/safe" | diff "$T/before" -'
call ygg_endpoints_copy "$T/safe/into"; check "and refuses the place too" gives 2

# --- ygg_endpoints_hide
hides() { # NAME INPUT WANT
  printf '%b' "$2" | bash -c '. "$1"; ygg_endpoints_hide "$2"' _ "$LIB" "$C" >"$T/out" 2>"$T/err"; rc=$?
  printf '%b' "$3" >"$T/want"
  check "hide: $1" eval 'gives 0 && diff "$T/want" "$T/out"'
}
hides "a host, with its port" 'dial http://spark:8080/v1 and spark: no\n' 'dial http://spark/v1 and spark: no\n'
hides "upper case, in the config and in the text" 'https://models.example:8443/v1 MODELS.EXAMPLE.\n' 'https://lab/v1 lab.\n'
hides "a host in quotes, brackets and a colour" '"models.example" (models.example) \033[31mmodels.example\033[0m\n' '"lab" (lab) \033[31mlab\033[0m\n'
hides "a host after an escape in JSON" '{"note":"a\\\\nmodels.example\\\\t10.20.30.40"}\n' '{"note":"a\\\\nlab\\\\tfour"}\n'
hides "a name below a host, and one with a domain after it" 'eu.models.example models.example.lan:53\n' 'lab lab\n'
hides "a host that is part of a longer word stays" 'sparkling my-spark spark-2 spark_x spark.js a.spark supermodels.example models.examples\n' 'sparkling my-spark spark-2 spark_x spark.js a.spark supermodels.example models.examples\n'
hides "a one-word host in a path stays" '/srv/spark/x ./spark\n' '/srv/spark/x ./spark\n'
hides "an address of the config, with and without its port" '10.20.30.40 10.20.30.40:80, 10.20.30.40.\n' 'four four, four.\n'
hides "an IPv6 address of the config, in each form" '[fd00:aa::15]:9000 fd00:aa::15 FD00:00AA:0:0:0:0:0:15 dial fd00:aa::15: refused\n' 'six six six dial six: refused\n'
hides "what a name leads to gets the name on its line" 'looking up models.example: [192.168.7.9 fe80::1%eth0 ::ffff:192.168.7.9]\n' 'looking up lab: [lab lab lab]\n'
hides "a one-word host with the domain of the network after it, where a host stands" 'lookup spark.home.arpa on 10.0.0.1:53 http://spark.lan:8080/v1\n' 'lookup spark on spark http://spark/v1\n'
hides "an IPv6 address after a colon" 'addr:fd00:aa::15 node:fd00:aa::16, std::fs::add\n' 'addr:six node:[address], std::fs::add\n'
hides "a version of four parts stays" '1.2.3.4 lib-1.2.3.4.jar "version":"8.8.4.4"\n' '1.2.3.4 lib-1.2.3.4.jar "version":"8.8.4.4"\n'
hides "an address of a home network goes, whatever its line says" 'it is 192.168.7.9\n' 'it is [address]\n'
hides "but not an address, by its port or the words of its line" '8.8.4.4:443\ndial tcp 8.8.4.4\nmodels.example 8.8.4.4\n' '[address]\ndial tcp [address]\nlab lab\n'
hides "an address alone, or beside two names, is hidden all the same" 'dial tcp 192.168.7.9:443: refused\nspark models.example 192.168.7.9\n' 'dial tcp [address]: refused\nspark lab [address]\n'
hides "the known hosts" 'https://api.anthropic.com/v1 openrouter.ai:443 @openrouter/ai-sdk-provider\n' 'https://claude/v1 openrouter @openrouter/ai-sdk-provider\n'
hides "this machine stays" 'localhost:4321 http://127.0.0.1:4321/v1 [::1]:80 ::1 0.0.0.0:80\n' 'localhost:4321 http://127.0.0.1:4321/v1 [::1]:80 ::1 0.0.0.0:80\n'
hides "versions, times, hashes and code stay" 'v1.18.32 0.89.0 12:30:45 2026-12-31T10:00:00Z std::fs a1b2c3 server.js:3:4: 1.2.3.4.5\n' 'v1.18.32 0.89.0 12:30:45 2026-12-31T10:00:00Z std::fs a1b2c3 server.js:3:4: 1.2.3.4.5\n'
hides "bytes that are no text, and a last line with no end, stay as they are" '\0377\0376 spark\r\nend' '\0377\0376 spark\r\nend'
printf 'models.example openrouter.ai 192.168.7.9\n' | bash -c '. "$1"; ygg_endpoints_hide' _ "$LIB" >"$T/out"
check "hide: with no config, the known hosts and every address go" test "$(cat "$T/out")" = 'models.example openrouter openrouter'
printf 'endpoints:\n  old: { url: http://old.example }\n  then: { url: https://models.example }\n' >"$T/safe/earlier"
printf 'models.example old.example openrouter.ai\n' | bash -c '. "$1"; shift; ygg_endpoints_hide "$@"' _ "$LIB" "$C" "$T/safe/earlier" >"$T/out" 2>"$T/err"
check "hide: the hosts of each config go, and the first gives the name" test "$(cat "$T/out")" = 'lab old openrouter'
printf 'x\n' | bash -c '. "$1"; shift; ygg_endpoints_hide "$@"' _ "$LIB" "$C" "$T/none" >"$T/out" 2>"$T/err"; rc=$?
check "hide: a second config that can't be read gives no output, and is named" eval 'gives 2 && [ ! -s "$T/out" ] && says "$T/none"'
# The urls are those of the whole file, and a config that can't be read well gets a warning.
reads() { # NAME CONFIG INPUT WANT WARNING, which is empty for none
  printf '%b' "$2" >"$T/safe/form"; printf '%b' "$3" | bash -c '. "$1"; ygg_endpoints_hide "$2"' _ "$LIB" "$T/safe/form" >"$T/out" 2>"$T/err"; rc=$?
  printf '%b' "$4" >"$T/want"; warning="$5"
  check "hide: $1" eval 'gives 0 && diff "$T/want" "$T/out" && if [ -n "$warning" ]; then says "$warning" && says "read it before you paste it"; else [ ! -s "$T/err" ]; fi'
}
reads "a url that stands outside the block" 'x: &u http://models.example/v1\nendpoints:\n  lab: { url: *u }\n' 'at models.example\n' 'at [host]\n' ''
reads "a block in brackets with entries in the first column" 'endpoints: {\nlab: { url: "http://models.example" }\n}\n' 'at models.example\n' 'at [host]\n' ''
reads "a key with a sign by its number" '"end\\x70oints":\n  lab: { url: http://models.example }\n' 'at models.example\n' 'at [host]\n' 'line 1 has a'
reads "the block's name comes before another url of the same host" 'a: http://models.example\nendpoints:\n  lab:\n    # was http://old.example\n    url: http://models.example\n' 'models.example old.example\n' 'lab [host]\n' ''
reads "a host with a sign by its number" 'endpoints:\n  lab: { url: "http://mod\\x65ls.example" }\n' 'x\n' 'x\n' 'line 2 has a'
reads "a url of two lines" 'endpoints:\n  lab:\n    url: "http://models.\\\n      example"\n' 'x\n' 'x\n' 'line 3 has a'
reads "a url in no known form" 'endpoints:\n  lab:\n    url: models.example\n' 'x\n' 'x\n' 'the url in line 3 is no plain'
reads "a url on the line below its key" 'endpoints:\n  lab:\n    url:\n      http://models.example\n' 'models.example\n' 'lab\n' ''
reads "a config that is no UTF-8" '\0377\0376u\0000' 'x\n' 'x\n' 'not UTF-8'
printf 'models.example\n' | bash -c '. "$1"; ygg_endpoints_hide "$2"' _ "$LIB" "$T/none" >"$T/out" 2>"$T/err"; rc=$?
check "hide: a config that can't be read gives no output" eval 'gives 2 && [ ! -s "$T/out" ] && says "$T/none"'
[ "$fail" -eq 0 ] && echo "ygg-endpoints.test.sh: all ok" || echo "ygg-endpoints.test.sh: FAILURES"
exit "$fail"
