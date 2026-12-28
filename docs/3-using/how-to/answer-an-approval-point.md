---
title: Answer an approval point
status: draft
date: 2026-12-28
related: [change-several-repositories.md, watch-your-runs.md, ../../2-engineering/changes/2026-12-28-a-run-that-waits/proposal.md]
---

# Answer an approval point

A run stops at an approval point and waits for you. `ygg` prints the commands that answer the stop, and writes them in
the gate file. Each one has `--seen <code>`, the code of that stop.

1. Read the gate file and the documents that it names.
2. Copy the command that `ygg` printed, add your decisions or your reason, and run it:

   ```zsh
   ygg run approve <run-id> <gate> --seen <code>
   ygg run reject <run-id> <gate> --seen <code> --reason "..."
   ```

`--seen` says which stop your answer is for. `ygg` takes the answer only while the run waits at that stop, and only
while what the stop showed is unchanged. Without the code, with another one, or after a change, it refuses the answer
with exit code 2 and changes nothing. So a command that you send twice counts once. The code is no proof of who
answers: any program that reads the gate file has it.

If you no longer have the command, run `ygg view status <run-id>`. Its line `seen:` has the code. Read the stop before
you answer it.

- **Something changed.** If `ygg` refuses because something that the stop showed has changed, run
  `ygg run resume <run-id>`, read the stop again, and answer with the new code.
- **The run stopped before you updated `ygg`.** It takes no answer until you run `ygg run resume <run-id>`.
