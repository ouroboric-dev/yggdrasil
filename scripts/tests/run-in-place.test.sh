#!/usr/bin/env bash
# Every script of scripts/ that starts a run passes --disposable-clone (change run-copy-and-single-repository, R29): the
# run then works in the project it is given, and the script finds it at <project>/.factory, also after `ygg run` makes a
# copy of its own.   scripts/tests/run-in-place.test.sh
# A start is `run` or `run start` of a ygg command followed by a flag or all the words of an array, or any `run --graph`
# or `run --project`; `resume`, `approve`, `reject` and `retry` start nothing new. A command may go on over lines with
# `\`, in a shell array and in a Python list. A comment line and a command that a text names in backticks do not count.
# A few starts must have a copy of their own. Each has a comment right above its command that begins `Not in place: ` and
# says why, and its file is in copies below. A comment that has no reason, a file that is not named there, and a named file
# with no such start any more all fail.
# Needs python3. It reads files only.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T="$(mktemp -d)"
trap 'rm -rf -- "$T"' EXIT
fail=0
check() { local d="$1"; shift; if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fail=1; fi; }

# starts DIR: prints "FILE:LINE yes|no" for each start of a run in the .sh and .py files of DIR, tests/ left out:
# whether that command has the flag. It prints copy for one with no flag and a reason above it, and both for one with both.
cat >"$T/starts.py" <<'EOT'
import os, re, sys

# A start, in its two forms; the group `run` is the word both find, so a command is counted once.
START = re.compile(
    r"""ygg\w*(?:\[[@*]\])?\}?["']?,?\s+["']?(?P<run>run)["']?,?\s+(?:["']?start["']?,?\s+)?["']?(?:-|\$(?:[@*]|\{\w+\[))""", re.I)
FLAGGED = re.compile(r"""\b(?P<run>run)["']?,?\s+(?:["']?start["']?,?\s+)?["']?--(?:graph|project)\b""")

def statements(path):
    """Yields (text, lines, reason): the lines of one command joined, the line number of each of its characters, and
    whether the comment right above it gives a reason."""
    text, lines, depth, array, reason = "", [], 0, False, False
    with open(path, encoding="utf-8", errors="replace") as f:
        for n, line in enumerate(f, 1):
            s = line.strip()
            if s.startswith("#"):
                if not text:
                    reason = reason or bool(re.match(r"# Not in place: \w", s))
                continue
            more = s.endswith("\\")
            s = s.rstrip("\\") + " "
            text += s
            lines += [n] * len(s)
            if path.endswith(".py"):
                depth = max(0, depth + sum(s.count(c) for c in "([{") - sum(s.count(c) for c in ")]}"))
                more = more or depth > 0
            else:
                if array or "=(" in s:
                    depth = max(0, depth + s.count("(") - s.count(")"))
                    array = depth > 0
                more = more or array
            if not more:
                yield text, lines, reason
                text, lines, depth, reason = "", [], 0, False
    if text:
        yield text, lines, reason

root = sys.argv[1]
for d, dirs, files in os.walk(root):
    dirs[:] = sorted(x for x in dirs if not (d == root and x == "tests") and x != "__pycache__")
    for name in sorted(files):
        if not name.endswith((".sh", ".py")):
            continue
        path = os.path.join(d, name)
        for text, lines, reason in statements(path):
            # A command that a text names in backticks is not run.
            code = re.sub(r"`[^`]*`", lambda m: " " * len(m.group()), text)
            found = sorted({m.start("run") for p in (START, FLAGGED) for m in p.finditer(code)})
            for i, at in enumerate(found):
                end = found[i + 1] if i + 1 < len(found) else len(text)
                has = "--disposable-clone" in text[at:end]
                flag = ("both" if has else "copy") if reason else ("yes" if has else "no")
                print(f"{os.path.relpath(path, root)}:{lines[at]} {flag}")
EOT
starts() { python3 -I "$T/starts.py" "$1"; }

# The finder, on made-up scripts: it names the file and the line, and leaves the other verbs alone.
mkdir -p "$T/made/lib" "$T/made/tests"
cat >"$T/made/with.sh" <<'EOT'
#!/usr/bin/env bash
eval "$ygg run --project '$p' --graph software --disposable-clone" 2>&1
"${ygg[@]}" run start --project "$p" \
  --graph software --disposable-clone
run_argv=("${ygg_arr[@]}" run --project "$p"
  --graph software --disposable-clone)
EOT
cat >"$T/made/without.sh" <<'EOT'
#!/usr/bin/env bash
# ygg run --graph software in a comment
eval "$ygg run --project '$p' --graph software"
"$ygg" run \
  --graph software
timeout 5 "$bin" run --graph software
eval "$ygg run "${args[@]}""
ygg run start --brief b.md; ygg run --graph software --disposable-clone
EOT
cat >"$T/made/lib/start.py" <<'EOT'
cmd = ["timeout", a.ygg, "run",
       "--graph", "lab/x"]
cmd = [a.ygg, "run", "--graph", "lab/x", "--disposable-clone"]
EOT
cat >"$T/made/other.sh" <<'EOT'
#!/usr/bin/env bash
eval "$ygg run resume '$id' --project '$p'"
"${ygg[@]}" run approve "$id" "$gate" --project "$p"
ygg run reject "$id" "$gate" --reason "$r"; ygg run retry "$id" "$task"
ygg run report "$id" --project "$p"
echo "ygg run ended done; --graph names a graph"
echo "sent ygg run $action of $id"
echo "it is what `ygg run --graph x` takes"
EOT
cat >"$T/made/copy.sh" <<'EOT'
#!/usr/bin/env bash
# Not in place: it looks at the copy.
# A second line of the comment.
try "$log" \
  ygg run --project "$p"
ygg run --project "$p"
# Not in place: it looked at the copy.
ygg run --project "$p" --disposable-clone
# Not in place:
ygg run --project "$p"
# Not in place: it looks at the copy.
p=x
ygg run --project "$p"
EOT
cp "$T/made/without.sh" "$T/made/tests/a.test.sh"
starts "$T/made" >"$T/made.out"
cat >"$T/made.want" <<'EOT'
with.sh:2 yes
with.sh:3 yes
with.sh:5 yes
without.sh:3 no
without.sh:4 no
without.sh:6 no
without.sh:7 no
without.sh:8 no
without.sh:8 yes
lib/start.py:1 no
lib/start.py:3 yes
copy.sh:5 copy
copy.sh:6 no
copy.sh:8 both
copy.sh:10 no
copy.sh:13 no
EOT
check "the finder names each start by file and line, and whether it has the flag or a reason" diff <(sort "$T/made.want") <(sort "$T/made.out")

# judge OUT FILE...: prints what is wrong with the starts in OUT, when the files FILE... may start a run in a copy.
judge() {
  local out="$1" at flag file; shift
  while read -r at flag; do
    file="${at%:*}"
    case "$flag" in
      yes) ;;
      both) echo "scripts/$at has --disposable-clone, and a reason to be without it: take the reason out" ;;
      copy) [[ " $* " == *" $file "* ]] || echo "scripts/$at starts a run in a copy, and $file is not in copies" ;;
      *) echo "scripts/$at starts a run without --disposable-clone" ;;
    esac
  done <"$out"
  for file; do
    grep -q "^$file:[0-9]* copy$" "$out" || echo "scripts/$file starts no run in a copy any more: take it out of copies"
  done
}
printf '%s\n' a.sh:1\ yes a.sh:2\ copy >"$T/one.out"
check "a start with a reason passes in a file that is named" test -z "$(judge "$T/one.out" a.sh)"
check "it fails in a file that is not" test "$(judge "$T/one.out")" = "scripts/a.sh:2 starts a run in a copy, and a.sh is not in copies"
printf '%s\n' a.sh:1\ no >"$T/one.out"
check "a named file is no reason for a start, and needs one that has it" test "$(judge "$T/one.out" a.sh | wc -l)" -eq 2
printf '%s\n' a.sh:1\ both a.sh:2\ copy >"$T/one.out"
check "a reason beside the flag fails" test "$(judge "$T/one.out" a.sh | wc -l)" -eq 1

# The scripts of this repository. copies: those with a start that must have a copy of its own.
copies=(lib/smoke-change-parts.sh # the smoke of a change in several repositories, which a run in place refuses
  ygg-smoke-local.sh) # the smoke of own endpoints, which shows a person's own way: a run in a copy, and its resume after a kill
starts "$HERE/.." >"$T/real.out"
check "the finder finds starts of runs in scripts/" test -s "$T/real.out"
judge "$T/real.out" "${copies[@]}" >"$T/bad"
sed 's/^/     /' "$T/bad"
check "every script that starts a run says it works in place, or why it does not" test ! -s "$T/bad"

[ "$fail" -eq 0 ] && echo "run-in-place: PASS" || echo "run-in-place: FAIL"
exit "$fail"
