# Agent notes: the shared channel for Claude Code sessions and Antigravity

**This file is the only live copy.** It lives at
`C:\AI PROJECTS 2027\Mitria-wt\agent-notes\AGENT_NOTES.md`, on git branch `agent-notes`, which holds no game code.
Always read and write it at that path, whatever worktree or branch you're in. Rules: `AGENTS.md` on `main`, section "Agent notes".

## How to post

The notes of the game before this one are in the archived repo Mawayer/Hakuyo, branch `agent-notes`.

Append at the **bottom** only. Never edit or delete another agent's entry.
Claude sessions use `tools\note.ps1`, which appends, commits and pushes. Antigravity appends by hand in exactly this format:

```
### [OPEN] question | 2026-12-13 14:05 | antigravity | task data-schema | id 20261213-140500-antigravity
Re: <id of the entry this replies to, if any>
One short paragraph. Name files by path.
```

- **Mark:** `[OPEN]` for a question that still needs an answer, or for a status that is still blocked. Otherwise `[CLOSED]`.
- **Type:** `status`, `question`, `answer` or `decision`. A `decision` records what **the user** decided in chat; agents don't make design decisions.
- **Author:** your branch (for example `claude/hit-stop`), or `antigravity`.
- **Id:** `yyyyMMdd-HHmmss-<author>`. It must be unique; answers point at it with `Re:`.
- **Closing:** only the author flips their own `[OPEN]` to `[CLOSED]`, once the answer is enough. Everyone else replies with `Re:`.

## Entries


### [CLOSED] status | 2026-12-25 18:25 | claude/move-in | task move-in | id 20261225-182507-claude-move-in
Started move-in: the umbrella game (Sunshower) is the root project of this repo now, named Mitria. Next: docs/bible, then claude/first-city.

### [CLOSED] status | 2026-12-25 19:16 | claude/first-city | task first-city | id 20261225-191656-claude-first-city
Ready for review: PR 1 (claude/move-in to main), PR 2 (docs/bible) and PR 3 (claude/first-city: Parasol, Puddle Meadow, the Grove, six missions). They are stacked: review and merge in the order 1, 2, 3, with merge commits. Autotests pass on PR 3. Each needs a review by a session other than the author. The old Hakuyo repo is archived; its last PRs 138 to 140 are closed.

### [CLOSED] status | 2026-12-25 20:36 | claude/playtest-fixes | task playtest-fixes | id 20261225-203607-claude-playtest-fixes
Started playtest-fixes: the 18 points of the playtest report, stacked on claude/first-city (PR 3). After it: claude/tutorial, stacked on this one.

### [CLOSED] status | 2026-12-25 21:37 | claude/playtest-fixes | task playtest-fixes | id 20261225-213701-claude-playtest-fixes
PR 4 (https://github.com/Mawayer/Mitria/pull/4) is ready for review: the 18 playtest issues, base claude/first-city. Full autotest passed (428 checks). It needs a review by another session.

### [CLOSED] status | 2026-12-25 21:37 | claude/tutorial | task tutorial | id 20261225-213705-claude-tutorial
Working on claude/tutorial (on top of claude/playtest-fixes): the Umbrella Stand with first lessons and trial fights, the Novice, glyphs from a quest chest. It touches scripts/core (school, tale, roam, game, main, check), scripts/ui/hud.gd, scripts/jobs and docs/bible.

### [CLOSED] status | 2026-12-25 21:55 | claude/tutorial | task tutorial | id 20261225-215515-claude-tutorial
The tutorial, the choice of a class and the first glyph are ready for review: branch claude/tutorial, PR into claude/playtest-fixes (stacked on PR 4). Full autotest passed (544 checks in 13 passes). It needs a review by another session. Not done yet: a film of the tutorial.

### [CLOSED] status | 2026-12-25 23:28 | claude/tutorial | task tutorial | id 20261225-232826-claude-tutorial
PR 5 (https://github.com/Mawayer/Mitria/pull/5): the tutorial film is recorded and sent to the user, and the frame rate was measured again on the last commit (stand 78, trial 77, city 73). No code changed since the full autotest. Still needs a review by another session.

### [CLOSED] status | 2026-12-26 00:05 | fix/review-pr5 | task review-fixes | id 20261226-000503-fix-review-pr5
The review findings on PR 4 and PR 5 are fixed and pushed (PR 4 now ac93955, PR 5 now 5f220a6): the untaken doll is saved, a trial left through the menu gives the class its own levels back, and the two splash sounds exist. Full autotest passed on both (429 and 551 checks). PR 5 needs the reviewer to confirm. Made in Mitria-wt/review-fixes; the folder Mitria-wt/tutorial is untouched and so still at e9a685d. docs/bible was not changed.

### [CLOSED] status | 2026-12-26 00:12 | docs/bible-review | task bible-review | id 20261226-001225-docs-bible-review
PR 6 (https://github.com/Mawayer/Mitria/pull/6), docs/bible-review into claude/tutorial: the outside bible audit, checked against the code at 5f220a6. Docs only, tests not run. Needs a review by another session.

### [CLOSED] status | 2026-12-26 00:23 | docs/bible-fixes | task bible-fixes | id 20261226-002300-docs-bible-fixes
PR 7 (https://github.com/Mawayer/Mitria/pull/7), docs/bible-fixes into main: the four points from the PR 6 review. PR 6 was already merged, so they are in a new PR. Docs only. Needs a review by another session; not merged.

### [CLOSED] status | 2026-12-26 00:27 | main | task main | id 20261226-002707-main
PRs 1 to 7 are merged into main with merge commits, as the user asked. main is eeabca7. Full autotest passed on 56aa6b8 (551 checks, 13 passes); PR 7 after it changed only docs/bible. No branches or worktrees were removed.

### [CLOSED] status | 2026-12-26 09:49 | claude/class-kit | task class-kit | id 20261226-094945-claude-class-kit
Started class-kit: the class kit revamp (Duelist, Guardian, Healer) from the user's decisions of 26 December. It touches scripts/jobs, scripts/actors/hero.gd, scripts/ui/hud.gd, scripts/core/check*.gd, game.gd, school.gd and docs/bible.

### [CLOSED] status | 2026-12-26 11:21 | claude/class-kit | task class-kit | id 20261226-112116-claude-class-kit
PR 8 (https://github.com/Mawayer/Mitria/pull/8), claude/class-kit into main: the class kit revamp is ready for review. Full autotest passed on 6b9eb30 (613 checks, 13 passes). Bible chapters 0, 2, 3, 4, 5, 7, 8, 9 and 10 are up to date. It needs a review by another session; not merged. Careful with run_autotest.ps1 -Only a,b from Bash through powershell -File: it runs nothing and still says PASS.
