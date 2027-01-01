# The runs by a person with three real endpoints

The graph, the run file and the script of model-endpoints T045. One step runs at each of `claude`, `openrouter` and `home`, a server of your own. [The proposal](../../../docs/2-engineering/changes/2026-12-29-model-endpoints/proposal.md#a-person-ran-it-with-real-providers) has the result.

- `graph/`: the graph `three-places`. Its prompts give the script port 8088; change it to the port of your server.
- `run.yaml`: where the steps run. In the runs of 2027-01-01 the same choice stood as `serve` in the config.
- `ygg-look`: what each session runs. It belongs at the top of the project, in a commit. It looks for the forms of a Claude and an OpenRouter credential in the environments, the command lines and the usual folders of the sandbox, and tries the addresses that a session must not reach. It prints counts and words, never what it found.

The config gives the roles `planner` (Claude Code), `implementer` and `reviewer` (OpenCode), and a cap in dollars. Only a person starts such a run: it needs real credentials and costs money.

`ygg-look` waits up to 65 seconds for a file, `out/searched`. In those runs a second search, from outside the sandbox, wrote it. Without that search the script goes on by itself.
