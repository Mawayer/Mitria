<#
.SYNOPSIS
  Start a task: new branch <agent>/<task> from a fresh origin/main, in its own worktree.

.EXAMPLE
  .\tools\new_task.ps1 -Agent claude -Task hit-stop
  # branch claude/hit-stop, worktree C:\AI PROJECTS 2027\Mitria-wt\hit-stop
#>
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('claude', 'antigravity', 'fix', 'chore', 'docs')]
    [string]$Agent,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-z0-9][a-z0-9-]*$')]
    [string]$Task,

    # Folder that holds all worktrees. Default: a "Mitria-wt" folder next to the main repo.
    [string]$Root
)

# Not 'Stop': git writes progress to stderr, and a caller that redirects stderr would then end the
# script halfway. Every git call below is checked by its exit code.
$ErrorActionPreference = 'Continue'

# The main repo folder (the first entry in "git worktree list"), so this works from any worktree.
$mainRepo = ((git worktree list --porcelain) | Select-Object -First 1) -replace '^worktree ', ''
if (-not $mainRepo) { throw 'Run this inside the Mitria repo or one of its worktrees.' }
if (-not $Root) { $Root = Join-Path (Split-Path $mainRepo -Parent) 'Mitria-wt' }

$branch = "$Agent/$Task"
$path = Join-Path $Root $Task

if (Test-Path $path) { throw "Folder already exists: $path" }
git show-ref --verify --quiet "refs/heads/$branch"
if ($LASTEXITCODE -eq 0) { throw "Branch already exists: $branch" }

git fetch origin main
if ($LASTEXITCODE -ne 0) { throw 'git fetch failed.' }

New-Item -ItemType Directory -Force $Root -ErrorAction Stop | Out-Null
# --no-track: the branch tracks origin/<branch> after the first "git push -u", not origin/main.
git worktree add --no-track -b $branch $path origin/main
if ($LASTEXITCODE -ne 0) { throw 'git worktree add failed.' }

# Start with the main folder's import cache, so the first run imports only what differs.
# The mark makes the first locked Godot run check the copy (godot_lock.ps1).
$cache = Join-Path $mainRepo '.godot'
if (Test-Path (Join-Path $cache 'imported')) {
    $new = Join-Path $path '.godot'
    New-Item -ItemType Directory -Force $new | Out-Null
    Copy-Item (Join-Path $cache 'imported') $new -Recurse
    foreach ($f in 'uid_cache.bin', 'global_script_class_cache.cfg') {
        if (Test-Path (Join-Path $cache $f)) { Copy-Item (Join-Path $cache $f) $new }
    }
    New-Item -ItemType File (Join-Path $new 'seeded') | Out-Null
    Write-Host 'Import cache: copied from the main folder.'
}

Write-Host ''
Write-Host "Branch:   $branch"
Write-Host "Worktree: $path"
Write-Host "Next:     open that folder in a new agent session; first push with: git push -u origin $branch"
