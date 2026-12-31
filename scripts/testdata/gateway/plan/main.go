// Command plan asks Gleipnir's adapter how it starts a session, for ygg-gateway-record.sh. It runs in a checkout of
// Gleipnir (go run FILE, from its folder), so the flags and the config of a recording are the adapter's own.
//
//	go run main.go PROGRAM <SESSIONS
//
// A line of standard input is one session as JSON (type session). The first line of the output holds the version that the
// checkout pins, and each later one a session's name and its command: {"name", "command": {"argv", "env", "stdin"}}.
package main

import (
	"bufio"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"os"

	"github.com/ouroboric-dev/gleipnir/adapters"
	"github.com/ouroboric-dev/gleipnir/sandbox"
	"github.com/ouroboric-dev/gungnir"
	"github.com/ouroboric-dev/gungnir/agent"
)

type session struct {
	Name, Kind, Model, Effort, Privacy, Prompt, Contract, URL, Placeholder string
	Efforts, Images                                                        []string
	Context, Output, Turns                                                 int
	ReadOnly                                                               bool `json:"read_only"`
}

type command struct {
	Argv  []string          `json:"argv"`
	Env   map[string]string `json:"env"`
	Stdin string            `json:"stdin"`
}

var errTaken = errors.New("the command was taken")

// taker is a sandbox that runs nothing and keeps the last command, which is the session's.
type taker struct{ last *command }

func (t taker) Run(_ context.Context, c gungnir.Cmd) (gungnir.ExecResult, error) {
	*t.last = command{Argv: c.Argv, Env: c.Env}
	if c.Stdin != nil {
		b, err := io.ReadAll(c.Stdin)
		if err != nil {
			return gungnir.ExecResult{}, err
		}
		t.last.Stdin = string(b)
	}
	return gungnir.ExecResult{}, errTaken
}

func plan(spec agent.Spec, s session, folder string) (command, error) {
	place := agent.Place{Kind: s.Kind, Model: s.Model, Context: s.Context, Output: s.Output, Images: true, Efforts: s.Efforts, Effort: s.Effort}
	a, err := spec.Make(agent.Settings{}, place, agent.Env{Privacy: s.Privacy, Getenv: func(string) string { return "" }})
	if err != nil {
		return command{}, err
	}
	var c command
	_, err = a.Run(context.Background(), gungnir.Task{Role: "recorder", Node: s.Name, Attempt: 1, Prompt: s.Prompt, Workdir: folder, Model: s.Model, ReadOnly: s.ReadOnly,
		MaxTurns: s.Turns, TranscriptDir: folder, Output: s.Contract, Images: s.Images, Sandbox: taker{&c},
		Gateway: &gungnir.SessionGateway{URL: s.URL, Placeholder: s.Placeholder}})
	if !errors.Is(err, errTaken) {
		return command{}, fmt.Errorf("the adapter started no session: %w", err)
	}
	return c, nil
}

func run(program string) error {
	spec, ok := adapters.All.Find(program)
	pin := map[string]string{"opencode": sandbox.OpenCode, "pi": sandbox.Pi}[program]
	if !ok || pin == "" {
		return fmt.Errorf("there is no adapter for %s", program)
	}
	folder, err := os.MkdirTemp("", "ygg-gateway-plan")
	if err != nil {
		return err
	}
	defer os.RemoveAll(folder)
	out := json.NewEncoder(os.Stdout)
	if err := out.Encode(map[string]string{"pin": pin}); err != nil {
		return err
	}
	in := bufio.NewScanner(os.Stdin)
	for in.Scan() {
		var s session
		if err := json.Unmarshal(in.Bytes(), &s); err != nil {
			return err
		}
		c, err := plan(spec, s, folder)
		if err != nil {
			return fmt.Errorf("%s: %w", s.Name, err)
		}
		if err := out.Encode(map[string]any{"name": s.Name, "command": c}); err != nil {
			return err
		}
	}
	return in.Err()
}

func main() {
	if err := run(os.Args[1]); err != nil {
		fmt.Fprintln(os.Stderr, "plan:", err)
		os.Exit(1)
	}
}
