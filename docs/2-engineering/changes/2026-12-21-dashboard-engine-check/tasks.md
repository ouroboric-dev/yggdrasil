---
title: "Dashboard checks the engine before Approve or Reject tasks"
status: draft
date: 2026-12-21
related: ["proposal.md"]
---

## dashboard-engine-check-T001: serveAnswer refuses an approve or reject when the engine does not answer

- **Acceptance criteria:**
  - [ ] With a Server whose engine is "unix:///x.sock" and a probe that returns an error, a valid approve POST for a run pending at its gate answers 503 and the error text contains the engine name and "doesn't answer".
  - [ ] After that refusal the fake Starter was not called, the run's state still has the same Pending gate, no answer log file was opened, and a second POST is not refused as "being answered".
  - [ ] With a probe that returns nil, the same POST answers 202 with {run, gate, started: true} and the Starter is called once; the same holds for reject.
  - [ ] With an empty engine name, the probe is never called and the POST is accepted as before.
  - [ ] The refusals before the check (403, 404, 400, 422, 409) keep their order and answers, and the probe is not called for them.
- **Named test:** internal/graphserve/write_test.go: TestAnswerRefusedWhenEngineDoesNotAnswer
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Work in internal/graphserve.

In write.go add a type `EngineProbe func(ctx context.Context, engine string) error`: nil when the engine answers. Document it like Starter.

In server.go add `Probe EngineProbe` to `Options`, and the fields `engine string` and `probe EngineProbe` to `Server`. `NewServer` sets `engine` to `o.Config.Sandbox.Engine` when `o.Config.Sandbox` is not nil, and `probe` to `o.Probe`. The struct `Server` keeps the other fields.

In write.go change `serveAnswer`. After the `run.Locked(dir)` check and before `s.openOutput`, add: when `s.engine != ""` and `s.probe != nil`, call `s.probe(ctx, s.engine)` with `context.WithTimeout(r.Context(), 10*time.Second)`. When it returns an error, call `s.release(dir)` and `fail(w, http.StatusServiceUnavailable, fmt.Errorf("the container engine %s doesn't answer, so run %s was not answered and is still waiting at %s: %v", s.engine, id, b.Gate, err))`, then return. The text must name the engine and say it doesn't answer, as ygg doctor does. Do not log or show a path other than the engine name. Do not change the command, its arguments, the detached start or the answer log.

Security: the engine name comes from the operator's config, never from the request. The route keeps sameOrigin first.

Test first, in write_test.go (use the existing helpers and fake Starter there): TestAnswerRefusedWhenEngineDoesNotAnswer for approve and reject, plus the accepted case with a nil-returning probe and the case with no engine name. Existing tests in the package must still pass.

## dashboard-engine-check-T002: The dashboard finds each run's engine and probes it with the real engine driver

- **Acceptance criteria:**
  - [ ] A Dashboard built with a fake Probe, a workspace whose factory.yaml has a sandbox section, and a run whose run.json records that file as its config: an approve POST is refused with 503 naming the engine when the probe fails, and the fake Starter is not called.
  - [ ] The same POST, with a probe that succeeds, answers 202 and starts the process.
  - [ ] A run whose recorded config is not the workspace's factory.yaml, or whose config has no sandbox section, is never probed and is accepted as before.
  - [ ] The default probe, used when DashboardOptions.Probe is nil, opens the engine with sandbox.New and calls Info; it returns the Info error and does not check rootless.
- **Named test:** internal/graphserve/dashboard_test.go: TestDashboardAnswerRefusedWhenEngineDoesNotAnswer
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** dashboard-engine-check-T001

### What the plan says

Work in internal/graphserve and internal/cli.

In dashboard.go add `Probe EngineProbe` to `DashboardOptions`, and a `probe EngineProbe` field to `Dashboard`. `NewDashboard` sets it to `o.Probe`, or to `ProbeEngine` (below) when `o.Probe` is nil.

In dashboard.go change `Dashboard.server(project)` to a form that also takes the engine, or add a step in the `case "api/approve", "api/reject"` branch of the handler: after `d.runServer(...)` returns a server `s`, find the run's engine and set `s.engine` and `s.probe = d.probe` on that server. The engine is the second result of `cleanConfig(ws, dir)` in clean.go, where `dir` is the run's folder from `d.runRef(ws, id).Dir`. `runServer` already calls runRef; return the folder from it or call runRef again. When `cleanConfig` gives `why != ""`, leave `s.engine` empty: no check. Do not change cleanConfig. The other routes and `d.server` callers keep an empty engine.

Create internal/graphserve/engineprobe.go (new): `func ProbeEngine(ctx context.Context, engine string) error`. It makes a temporary folder with os.MkdirTemp, removes it on return, calls `sandbox.New(engine, sandbox.Config{}, work)` (package github.com/ouroboric-dev/gleipnir/sandbox, as internal/cli/doctor.go `engine` does) and returns the error of `d.Info(ctx)`. It reads the process's own environment: it sets none, because startYgg sets no cmd.Env. It does not check Info.Rootless: ygg doctor reports that.

In internal/cli/dashboard.go the call to `graphserve.NewDashboard` needs no change: the default probe applies. Do not touch the text of ygg doctor.

Test first, in dashboard_test.go: TestDashboardAnswerRefusedWhenEngineDoesNotAnswer. Follow the existing dashboard answer tests for the workspace, index and run.json set-up (ConfigPath = the workspace's factory.yaml, with a sandbox section whose engine is a made-up socket). Add the accepted case, and the case of a recorded config that is not the workspace's, which is not probed. The existing dashboard tests pass no Probe and their runs have no sandbox engine, so they must still pass; the default probe is not called in tests.
