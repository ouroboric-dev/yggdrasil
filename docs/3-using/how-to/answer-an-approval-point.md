---
title: Answer an approval point
status: draft
date: 2026-12-28
style: procedure
related: [change-several-repositories.md, watch-your-runs.md, ../../2-engineering/changes/2026-12-28-a-run-that-waits/proposal.md]
---

# Answer an approval point

A run stops at an approval point and waits for you. `ygg` prints the commands that answer the stop, and writes them in
the gate file. Each one has `--seen <code>`, the code of that stop.

1. Read the gate file, in the folder that `ygg` names, and the documents that it names.
2. Copy the command that `ygg` printed, up to the `[` or the `--reason`.
3. Add your words, and run it:

   ```zsh
   ygg run approve <run-id> <gate> --seen <code> --note "..."
   ygg run reject <run-id> <gate> --seen <code> --reason "..."
   ```

   You can leave out the note of an approval.

`--seen` says which stop your answer is for. `ygg` takes the answer only while the run waits at that stop, and only
while what the stop showed is unchanged. Without the code, with another one, or after a change, it refuses the answer
with exit code 2 and changes nothing. So a command that you send twice counts once. The code says which stop you
answer, not who you are.

If you no longer have the command, run `ygg view status <run-id>`. Its lines `waiting:` and `seen:` have the gate and
the code. Read the stop before you answer it.

- **Something changed.** `ygg` names what changed. Run `ygg run resume <run-id>`, read the stop again, and answer with
  the new code. If `resume` refuses, put back what it names, and send your answer again.
- **The run stopped before you updated `ygg`.** It takes no answer until you run `ygg run resume <run-id>`.
