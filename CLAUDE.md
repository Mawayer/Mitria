@AGENTS.md

## Claude Code specifics

- At the start of a task and before finishing, read `C:\AI PROJECTS 2027\Mitria-wt\agent-notes\AGENT_NOTES.md` (or run `tools\note.ps1 -Open`). Post with `tools\note.ps1`, never by editing the file by hand.
- Start each task in its own worktree (`tools/new_task.ps1`). Never commit in `C:\AI PROJECTS 2027\Mitria` (the main folder): it is the user's and only fast-forwards to `origin/main`.
- Push after every commit. Never merge a PR: the user does.
- Before you open a PR, run `tools/run_autotest.ps1` and quote the result.
- A review is done by a different session (for example `/code-review`) than the one that wrote the change; its verdict goes on the PR with `gh pr review <n> --comment`.
- Daily commands: `docs/WORKFLOW.md`.

## Tips

- **One Godot at a time** on this PC. Use `tools/run_autotest.ps1`, `tools/quick_check.ps1` or `tools/godot.ps1` (they share a lock and wait), never the `.exe`.
- **Stale `.godot/` cache** (missing classes or resources after a pull or in a new worktree): `.\tools\godot.ps1 --headless --import`.
- To look at something, let the game take the picture: `run_mitria.bat -- --shots=<scene> --out=<folder>` (the scenes are the `_shot_` functions in `scripts/core/check.gd`).
