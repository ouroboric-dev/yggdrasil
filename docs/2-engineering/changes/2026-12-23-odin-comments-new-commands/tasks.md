---
title: "Odin's comments name the new ygg commands tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## odin-comments-new-commands-T001: The old-names test reads Go comments, and every comment names the new command

- **Acceptance criteria:**
  - [ ] On the parent commit 9a357cc, with only oldnames_test.go changed, `go test -run '^TestNoTextNamesAnOldCommand$' ./internal/cli/` fails, and its output names `../../internal/cli/runview_test.go holds "ygg status"` and the old names in internal/cli/board.go, internal/cli/leftovers.go, internal/run/prepare.go and internal/services/services.go.
  - [ ] After the change, `go test -run '^TestNoTextNamesAnOldCommand$' ./internal/cli/` and `go test -run '^TestOldCommandIn$' ./internal/cli/` pass.
  - [ ] `go test ./internal/cli/ ./internal/run/ ./internal/services/ ./internal/engine/` and `go vet ./...` pass in engine/odin.
  - [ ] The diff touches only .go files under internal/ and cmd/. Apart from internal/cli/oldnames_test.go, every changed line is a comment line. No file under testdata or .impeccable/records changes, and no string literal changes.
- **Named test:** internal/cli/oldnames_test.go: TestNoTextNamesAnOldCommand
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Goal: odin's old-names test also reads Go comments, and no Go comment names an old ygg command any more. Change only comments, plus the test in internal/cli/oldnames_test.go. No code, string literal, message, help text, flag, exit code or output changes.

```text
    ## 1. The test first: internal/cli/oldnames_test.go, func TestNoTextNamesAnOldCommand
```

Today the WalkDir callback parses only non-test `.go` files, with mode 0, and checks their string literals. Change it like this:

- Every `.go` file under internal/ and cmd/, `*_test.go` included, is parsed with `parser.ParseFile(token.NewFileSet(), path, nil, parser.ParseComments)`.
- For each `cg` in `f.Comments`, call `check(path, cg.Text())`. `Text()` joins the lines of the group, so a name split over two lines (`ygg` at the end of one line, `status` at the start of the next) is caught by `\s+` in the pattern.
- String literals are still checked only in non-test files, as today, so the tests that hold old names as data keep passing.
- Keep the rest as it is: the skips (folders named `testdata`, and paths under `.impeccable/records/`), the `.html`/`.tmpl`/`.js` files under internal/, the four docs (README.md, docs/architecture.md, DESIGN.md, PRODUCT.md), the failure line `t.Errorf("%s holds %q", path, m)`, and `t.Parallel()` first. Do not change `oldCommandIn`, `oldTopLevelRe`, `oldRunsRmRe`, `oldDashboardRe` or `dashboardSubRe`. Drop no name and add no skip.
- If you add a case to TestOldCommandIn, make it a split name such as "ygg\nstatus". Any new top-level test calls `t.Parallel()` as its first statement.

Run `go test -run '^TestNoTextNamesAnOldCommand$' ./internal/cli/` and see it fail on the comments below before you change them.

```text
    ## 2. The comments
```

Apply this table. Flags and arguments after the name stay:

- `ygg starter` → `ygg project init`
- `ygg pin` → `ygg library pin`
- `ygg deps` (and `ygg deps bump`) → `ygg project deps bump`
- `ygg runs rm` → `ygg run rm`
- `ygg resume|approve|reject|retry|review|grade|score|record|report` → `ygg run <same>`
- `ygg status|metrics|board` → `ygg view <same>`
- `ygg workspace <sub>` → `ygg dashboard workspace <sub>`
- a bare `ygg dashboard` → `ygg dashboard serve`

The comments that hold an old name at engine/odin commit 9a357cc, by file and line:

- internal/cli/board.go:13 (doc of board): `board runs ygg view board: ...`
- internal/cli/cli.go:386: `as ygg view status prints it`
- internal/cli/doctor.go:460: `ygg run rm calls it`
- internal/cli/graph.go:51: `--run names a run as ygg view status does`
- internal/cli/leftovers.go:26: `applied by ygg run rm (and ygg run clean)`. Line 180: `as ygg run rm prints them`
- internal/cli/metrics.go:81: `the same document ygg run record writes`
- internal/cli/score.go:20: `the clock of ygg run score`. Line 23: `judgements.json for ygg run score`
- internal/cli/cli_test.go:539: `names ygg run record, not ygg doctor` (ygg doctor is not old)
- internal/cli/dashboard_test.go:20: `ygg dashboard serve (run-dashboard-workspaces spec §3.5, acceptance 4)`
- internal/cli/grade_test.go:197: `is graded by ygg run grade`
- internal/cli/overrule_test.go:37: `ygg run reject --overrule is refused`
- internal/cli/pin_test.go:224: `ygg library pin moves the project's pin`
- internal/cli/realms_content_test.go:396: `ygg run approve reads`
- internal/cli/record_test.go:52: `ygg view metrics --json prints`. Line 155: `recordOf runs ygg run record`
- internal/cli/retry_test.go:13: `ygg run retry (spec §7.3, ...)`
- internal/cli/review_test.go:71: `serves the review with ygg run review`. Line 149: `ygg run review saves ...; ygg run approve and ygg run reject read them`
- internal/cli/runs_test.go:26: `a test of ygg run rm`
- internal/cli/runview_test.go:21: `the figures ygg view status and ygg view metrics give`. Line 114: `what ygg view status prints`. Line 179: `what ygg view metrics --json gives`
- internal/cli/score_test.go:18: `the clock of ygg run score`
- internal/cli/starter_test.go:32: `ygg project init renders ...`
- internal/run/prepare.go:32: `the grader's and ygg project deps bump's never do`
- internal/services/services.go:3: `a run and ygg project deps bump, which has none`
- internal/engine/uigate.go:28-29: `ygg\n// reject reads` is split over two lines. It becomes `ygg run approve or ygg run reject reads`.
- internal/engine/taskretry_test.go:482-483: `ygg\n// retry refuses it` is split over two lines. It becomes `ygg run retry refuses it`.

This list came from a search. The test is the judge: fix every file and old name it reports, and nothing it does not report. Rewrap a line that grows too long, but keep each new name whole. Where a comment explains that an old name is refused, reword it so it does not write the old name as `ygg <old>`, for example `the old top-level name approve is refused`.

```text
    ## Leave alone
- `ygg runs` where it means `ygg runs rename`. `ygg` where it means the program (`a killed ygg`, `ygg runs one command`). A bare `ygg run` or `ygg run <graph>` that starts a run.
- Comments that already use the new names, such as `ygg dashboard workspace add` in internal/workspace and internal/runindex.
- Every string literal, including the old names kept as test data in internal/cli/oldnames_test.go, the alias cases in internal/cli/cli_test.go, internal/engine/gates_test.go and internal/runclean/plan_test.go.
- Every file under testdata (the fixture waiting-contract-gate included) and under .impeccable/records. Every file that guardrails.yaml guards (internal/engine/gates.go, internal/engine/land.go and the others it lists).
```

```text
    ## Done
Run `go test -run '^TestNoTextNamesAnOldCommand$' ./internal/cli/`, then `go test` on internal/cli, internal/run, internal/services and internal/engine, then `go vet ./...`.
```
