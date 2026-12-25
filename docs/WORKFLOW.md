# Daily workflow for agents

The rules are in `AGENTS.md`; this page is the commands. All commands are PowerShell and run from the repo or a worktree.

## 1. Start a task

```powershell
.\tools\new_task.ps1 -Agent claude -Task market-day
```

This fetches `origin/main` and creates branch `claude/market-day` with its own worktree at
`C:\AI PROJECTS 2027\Mitria-wt\market-day`. For other kinds of work use `-Agent fix`, `chore`, `docs` or `antigravity`.
The worktree starts with a copy of the main folder's import cache; the first Godot run there imports only what differs.

```powershell
git worktree list            # who is working on what
.\tools\note.ps1 -Open       # open questions
.\tools\note.ps1 -Type status -Text "Started market-day: scripts/world/city.gd"
```

On a new machine, run `.\tools\note.ps1 -Setup` once to create the notes worktree.

## 2. Work and commit small

```powershell
git status
git add scripts/world/city.gd scripts/world/city.gd.uid
git commit -m "Open the market in the first city"
git push -u origin claude/market-day
```

## 3. Get up to date and run the tests

```powershell
git fetch origin
git rebase origin/main
.\tools\run_autotest.ps1
```

`.\tools\quick_check.ps1` is the part without a window. `.\tools\run_autotest.ps1 -Only maiden,keys` runs just those.
The full run ends with one line per part and `PASS` or `FAIL`; it opens a window for the real key presses, and nobody
should touch the mouse until it closes.

**One Godot at a time.** All tools take one shared lock (`Mitria-wt\.godot.lock`) and wait while another run, or any
Godot started another way, is up (20 minutes, or `$env:MITRIA_GODOT_WAIT` seconds). For any other direct run use the
wrapper, quoting Godot's `--`:

```powershell
.\tools\godot.ps1 '--' --check=rules --part=duelist
```

After a rebase, push with `git push --force-with-lease`, and only to your own task branch.

## 4. Open a PR and get it reviewed

```powershell
gh pr create --base main --fill
.\tools\note.ps1 -Type status -Text "market-day ready for review: <PR link>"
```

Then a **different** session reviews it, for example with `/code-review <PR number>`, and posts its verdict on the PR:

```powershell
gh pr review <number> --comment --body-file review.md   # first line: "Review (<session>): ready to merge" or "...: changes needed"
```

## 5. Merge (the user only)

```powershell
gh pr merge <number> --squash --delete-branch
git -C "C:\AI PROJECTS 2027\Mitria" pull --ff-only
```

When PRs are stacked (one built on another), merge them in order with `--merge` instead of `--squash`: a squash makes a
new commit and the next PR would then clash with it.

## 6. Clean up

```powershell
.\tools\cleanup_merged.ps1            # list merged worktrees and branches; removes nothing
.\tools\cleanup_merged.ps1 -Remove    # remove that list, after the user has seen it
.\tools\note.ps1 -Archive -Apply      # move closed notes older than 7 days into AGENT_NOTES_ARCHIVE_<month>.md
```
