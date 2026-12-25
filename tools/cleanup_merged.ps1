<#
.SYNOPSIS
  List the worktrees and branches whose pull request is merged. Removes nothing without -Remove.

  A branch counts as merged only when GitHub has a merged PR with its name, that PR's merge commit
  is in origin/main, and the branch holds nothing that PR did not. Kept as well: main, master, agent-notes, the folder this runs in, a
  branch with an open PR, and a worktree with uncommitted or untracked files.
  Deliverables folders in the main folder are only reported, never removed.

.EXAMPLE
  .\tools\cleanup_merged.ps1            # list only
  .\tools\cleanup_merged.ps1 -Remove    # remove what the list says
#>
param([switch]$Remove)

$ErrorActionPreference = 'Continue'
$here = (git -C $PSScriptRoot rev-parse --show-toplevel)
if (-not $here) { throw 'Run this from the Mitria repo or one of its worktrees.' }
git -C $here fetch -q --prune origin
if ($LASTEXITCODE -ne 0) { throw 'git fetch failed.' }

Push-Location $here
try {
    $json = gh pr list --state all --limit 500 --json number,state,headRefName,headRefOid,mergeCommit
    if ($LASTEXITCODE -ne 0) { throw 'gh pr list failed: without the PRs nothing can be called merged.' }
}
finally { Pop-Location }
$prs = ($json -join "`n") | ConvertFrom-Json

# The merged PR that covers this commit of this branch, or $null.
function Get-MergedPr {
    param([string]$Branch, [string]$Tip)
    if ($prs | Where-Object { $_.headRefName -eq $Branch -and $_.state -eq 'OPEN' }) { return $null }
    foreach ($pr in ($prs | Where-Object { $_.headRefName -eq $Branch -and $_.state -eq 'MERGED' })) {
        # merged into another branch (a stacked PR) is not merged until that reaches main
        if (-not $pr.mergeCommit) { continue }
        git -C $here merge-base --is-ancestor $pr.mergeCommit.oid origin/main 2>$null
        if ($LASTEXITCODE -ne 0) { continue }
        if ($pr.headRefOid -eq $Tip) { return $pr }
        git -C $here merge-base --is-ancestor $Tip $pr.headRefOid 2>$null
        if ($LASTEXITCODE -eq 0) { return $pr }
    }
    return $null
}

$protected = @('main', 'master', 'agent-notes', 'HEAD')

$trees = @{}
$path = $null
$main = $null
foreach ($line in (git -C $here worktree list --porcelain)) {
    if ($line -like 'worktree *') { $path = $line.Substring(9); if (-not $main) { $main = $path } }
    elseif ($line -like 'branch refs/heads/*') { $trees[$line.Substring(18)] = $path }
}

$plan = @()
$kept = @()
$held = @()  # kept here, so its branch on origin stays too
foreach ($line in (git -C $here for-each-ref --format='%(refname:short) %(objectname)' refs/heads)) {
    $branch, $tip = $line -split ' '
    if ($protected -contains $branch) { continue }
    $pr = Get-MergedPr $branch $tip
    if (-not $pr) { $kept += "$branch (no merged PR covers it)"; continue }
    $tree = $trees[$branch]
    $note = ''
    if ($tree) {
        if ((Resolve-Path $tree).Path -eq (Resolve-Path $here).Path) { $kept += "$branch (this folder)"; $held += $branch; continue }
        if ((Resolve-Path $tree).Path -eq (Resolve-Path $main).Path) { $kept += "$branch (checked out in the main folder)"; $held += $branch; continue }
        $dirty = @(git -C $tree status --porcelain)
        if ($LASTEXITCODE -ne 0 -or $dirty.Count -gt 0) { $kept += "$branch (merged, but $tree has uncommitted or untracked files)"; $held += $branch; continue }
        $lost = @(git -C $tree status --porcelain --ignored | Where-Object { $_ -like '!!*' -and $_ -notlike '!! .godot/*' } | ForEach-Object { $_.Substring(3) })
        if ($lost) { $note = "ignored files go too: $($lost -join ', ')" }
    }
    $plan += [pscustomobject]@{ Kind = 'local'; Branch = $branch; Tip = $tip; Tree = $tree; Pr = $pr.number; Note = $note }
}
foreach ($line in (git -C $here for-each-ref --format='%(refname) %(objectname)' refs/remotes/origin)) {
    $ref, $tip = $line -split ' '
    $branch = $ref -replace '^refs/remotes/origin/', ''
    if ($protected -contains $branch -or $held -contains $branch) { continue }
    $pr = Get-MergedPr $branch $tip
    if ($pr) { $plan += [pscustomobject]@{ Kind = 'remote'; Branch = $branch; Tip = $tip; Tree = $null; Pr = $pr.number; Note = '' } }
}

Write-Host "Merged ($($plan.Count)):"
foreach ($p in $plan) {
    $where = if ($p.Kind -eq 'remote') { 'origin branch' } elseif ($p.Tree) { "branch + worktree $($p.Tree)" } else { 'local branch' }
    Write-Host "  $($p.Branch)  [PR $($p.Pr)]  $where"
    if ($p.Note) { Write-Host "      $($p.Note)" }
}
Write-Host "Kept ($($kept.Count)):"
foreach ($k in $kept) { Write-Host "  $k" }

# Deliverables still in the main folder, compared with origin/main (line endings aside).
$deliverables = Join-Path $main 'Deliverables'
if (Test-Path $deliverables) {
    $state = [ordered]@{}
    foreach ($f in (Get-ChildItem $deliverables -Recurse -File)) {
        $rel = $f.FullName.Substring($main.Replace('/', '\').Length + 1).Replace('\', '/')
        $bits = $rel -split '/'
        if ($bits.Count -lt 4) { continue }  # loose files belong to no single delivery
        $folder = ($bits[0..2]) -join '/'
        if (-not $state.Contains($folder)) { $state[$folder] = 'same as origin/main' }
        $theirs = git -C $here rev-parse -q --verify "origin/main:$rel" 2>$null
        if (-not $theirs) { $state[$folder] = 'has files that are not in origin/main' }
        elseif ((git -C $here hash-object "--path=$rel" $f.FullName) -ne $theirs -and $state[$folder] -eq 'same as origin/main') {
            $state[$folder] = 'differs from origin/main'
        }
    }
    Write-Host 'Deliverables in the main folder (never removed by this script):'
    foreach ($d in $state.Keys) { Write-Host "  $d  $($state[$d])" }
}

if (-not $Remove) { Write-Host 'Nothing was removed. Add -Remove to remove the merged list.'; exit 0 }

$failed = 0
foreach ($p in $plan) {
    if ($p.Kind -eq 'local') {
        if ($p.Tree) {
            # no --force: git refuses if something appeared in the folder since the check
            git -C $here worktree remove $p.Tree
            if ($LASTEXITCODE -ne 0) { $failed++; continue }
        }
        git -C $here branch -D $p.Branch
    }
    else {
        # only if origin's branch is still the commit that was checked
        git -C $here push "--force-with-lease=refs/heads/$($p.Branch):$($p.Tip)" origin ":refs/heads/$($p.Branch)"
    }
    if ($LASTEXITCODE -ne 0) { $failed++ }
}
git -C $here worktree prune
if ($failed) { Write-Host "$failed could not be removed (see above)."; exit 1 }
exit 0
