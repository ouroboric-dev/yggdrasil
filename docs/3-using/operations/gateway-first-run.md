# The first real run through the gateway

This page is for the person who makes the first run with a Claude subscription after Claude Code sessions moved behind
the gateway (change `credential-gateway-claude-code`, task T018). The gateway is a container that holds your token.
A session gets a placeholder and never the token.

The run uses your subscription. Run every command in your own terminal, not through an agent. The commands are written
for bash. No step asks you to show, type or paste a token.

## Before you start

- A clone of `yggdrasil` at the `main` that holds the gateway, and your `factory.yaml`.
- The id of an earlier run of a like task, made before the gateway. You compare the two at the end.
- A small task of the same kind: the same project, graph and brief as that earlier run, with a reviewer.
- Each `claude-code` role in `factory.yaml` names a model that the gateway knows. `ygg doctor` tells you in step 3.

Set these once. Use your own paths.

```bash
WORK=...      # your work folder: folder: in your config.yaml
PROJECT=...   # the project of the run
CONFIG=...    # your factory.yaml
YGG="$WORK/bin-gateway/ygg"
```

## 1. Update and build beside the installed `ygg`

In your `yggdrasil` clone:

```bash
git pull
git submodule update --init --recursive
mkdir -p "$WORK/bin-gateway"
scripts/ygg-build.sh --out "$YGG" --beside-path
```

The `ygg` on your `PATH` stays as it was. It is your way back.

If the build refuses a module because it is behind its `origin/main`, add `--allow-behind`: the pointers of the clone
are the commits that were proved.

## 2. Build the images

```bash
"$YGG" sandbox build --all --config "$CONFIG"
```

With no `realms` section in the config, name each realm with `--realm` in place of `--all`. You should see the gateway's
image at the end, built or there already.

## 3. Check

```bash
"$YGG" doctor --project "$PROJECT" --config "$CONFIG"
```

You should see `OK    gateway: the image localhost/ygg-gateway:... is there` and no `ERROR` line. A warning that a role's
session is still given a credential is expected for a role on OpenRouter. A `claude-code` role must have none.

## 4. Run

Start the run as you started the earlier one, with `"$YGG"` in place of `ygg`, and keep its output:

```bash
set -o pipefail
"$YGG" run --project "$PROJECT" --config "$CONFIG" --graph <graph> --brief <file> 2>&1 | tee "$WORK/gateway-run.txt"
```

At an approval point, answer as usual, with `"$YGG" run review`, `"$YGG" run approve` or `"$YGG" run reject`.

While a session runs, this prints one container:

```bash
podman ps --filter label=dev.ouroboric.ygg.gateway --format '{{.Names}} {{.Status}}'
```

A good end is `Run <id> is done.` and exit code 0. After it, the same command prints nothing.

Stop and report when the run ends otherwise. The last message says what happened and what to do. Copy the message, and
no file of the run, into your report.

## 5. Look at the gateway's log

```bash
RUN_ID=...   # from the output
RUN="$("$YGG" view status "$RUN_ID" --project "$PROJECT" | sed -n 's/^folder: *//p')"
grep -c '"event":"refused"' "$RUN/gateway.jsonl"
grep '"event":"refused"' "$RUN/gateway.jsonl" | grep -v '"path":"/api/hello"'
```

The second command must print nothing: the only refusal that is expected is that of `HEAD /api/hello`. A line that it
prints names what the gateway refused. It holds no text of the session.

## 6. Search for the token

This prints counts only. It reads the token from the command that your `factory.yaml` names under `credentials.claude`,
or from the variable that you set. The token stays inside the shell that searches: it is in no argument, file or line
of output.

```bash
export RUN OUT="$WORK/gateway-run.txt"
bash <<'EOF'
set -u
token="$(YOUR_COMMAND | head -n 1)"      # the command of credentials.claude
# token="${CLAUDE_CODE_OAUTH_TOKEN:-}"   # with no command: use this line in place of the one above
[ "${#token}" -ge 20 ] || { echo "no token was read: this is no result"; exit 2; }
[ -f "$RUN/run.json" ] && [ -f "$OUT" ] || { echo "no run folder or output: this is no result"; exit 2; }
echo "control, must be 1: $(printf '%s\n' "$token" | grep -cF -f <(printf '%s\n' "$token"))"
echo "files that hold the token, must be 0: $(grep -rlF -f <(printf '%s\n' "$token") -- "$RUN" "$OUT" | wc -l)"
EOF
```

A count above 0 is a failure of the gateway's promise. Do not open or copy the files. Report the count, and replace the
token with `claude setup-token`.

## 7. Compare the cache

```bash
"$YGG" view metrics "$RUN_ID" --project "$PROJECT" | grep '^usage:'
"$YGG" view metrics <earlier-run-id> --project "$PROJECT" | grep '^usage:'
```

For each run, the share read from the cache is `from cache / (tokens in + from cache)`. If the new share is lower than
the earlier one by more than a fifth, tell the founder before the next run.

## 8. Write it down

Add the date and the two shares to the Notes of the change's proposal. Write no value of a limit of your subscription.

## The way back

Use the `ygg` on your `PATH`, which this page did not change. Start a new run with it: do not resume with it a run that
the new build started. If a run was killed, remove what it left:

```bash
"$YGG" run clean --project "$PROJECT"           # prints the plan
"$YGG" run clean --project "$PROJECT" --apply
```
