<#
.SYNOPSIS
  Read, post and sync the shared agent notes (AGENT_NOTES.md).

  There is exactly ONE live copy of the notes: the file in the "agent-notes" worktree,
    C:\AI PROJECTS 2027\Mitria-wt\agent-notes\AGENT_NOTES.md
  on branch "agent-notes" (an orphan branch with no game code). Every agent reads and appends
  to that file by its full path, whatever worktree or branch it is working in. This script
  appends an entry, then commits and pushes the file, together with any hand edits
  Antigravity made since the last commit.

.EXAMPLE
  .\tools\note.ps1 -Type status   -Text "Hit-stop done, autotests green, PR #4 open"
  .\tools\note.ps1 -Type question -Text "Should the finisher ignore block?"
  .\tools\note.ps1 -Type answer   -Re 20261213-140512-claude-hit-stop -Text "Yes, see design doc 4.2"
  .\tools\note.ps1 -Close 20261213-140512-claude-hit-stop   # close your OWN entry
  .\tools\note.ps1 -Open                                    # open entries, with answer counts
  .\tools\note.ps1 -Sync                                    # commit + push pending edits (e.g. Antigravity's)
  .\tools\note.ps1 -Archive                                 # list closed entries older than 7 days
  .\tools\note.ps1 -Archive -Apply                          # move them to AGENT_NOTES_ARCHIVE_<month>.md
  .\tools\note.ps1 -Setup                                   # once per machine: create the notes worktree
#>
[CmdletBinding(DefaultParameterSetName = 'Post')]
param(
    [Parameter(ParameterSetName = 'Post', Mandatory = $true)]
    [ValidateSet('status', 'question', 'answer', 'decision')]
    [string]$Type,

    [Parameter(ParameterSetName = 'Post', Mandatory = $true)]
    [string]$Text,

    # Id of the entry this one answers or follows up.
    [Parameter(ParameterSetName = 'Post')]
    [string]$Re,

    # Id of your OWN entry to flip from [OPEN] to [CLOSED].
    [Parameter(ParameterSetName = 'Close', Mandatory = $true)]
    [string]$Close,

    # Defaults: author = current branch (e.g. claude/hit-stop), task = the part after the slash.
    [Parameter(ParameterSetName = 'Post')]
    [Parameter(ParameterSetName = 'Close')]
    [string]$Author,
    [Parameter(ParameterSetName = 'Post')]
    [string]$Task,

    [Parameter(ParameterSetName = 'Open')]  [switch]$Open,
    [Parameter(ParameterSetName = 'Sync')]  [switch]$Sync,
    [Parameter(ParameterSetName = 'Setup')] [switch]$Setup,

    [Parameter(ParameterSetName = 'Archive', Mandatory = $true)] [switch]$Archive,
    [Parameter(ParameterSetName = 'Archive')] [int]$Days = 7,
    # Without it, -Archive only lists.
    [Parameter(ParameterSetName = 'Archive')] [switch]$Apply
)

# Native git writes progress to stderr; check $LASTEXITCODE instead of letting that throw.
$ErrorActionPreference = 'Continue'
$utf8 = New-Object System.Text.UTF8Encoding($false)

# ---------- locate the live notes file ----------
$mainRepo = ((git worktree list --porcelain) | Select-Object -First 1) -replace '^worktree ', ''
if (-not $mainRepo) { throw 'Run this inside the Mitria repo or one of its worktrees.' }
$notesDir = if ($env:AGENT_NOTES_DIR) { $env:AGENT_NOTES_DIR } else {
    Join-Path (Join-Path (Split-Path $mainRepo -Parent) 'Mitria-wt') 'agent-notes'
}
$notesFile = Join-Path $notesDir 'AGENT_NOTES.md'

if ($Setup) {
    if (Test-Path $notesFile) { Write-Host "Already set up: $notesFile"; exit 0 }
    git fetch origin agent-notes
    if ($LASTEXITCODE -ne 0) { throw 'Branch agent-notes not found on origin.' }
    git worktree add -B agent-notes $notesDir origin/agent-notes
    if ($LASTEXITCODE -ne 0) { throw 'git worktree add failed.' }
    git -C $notesDir branch --set-upstream-to=origin/agent-notes agent-notes | Out-Null
    Write-Host "Notes worktree ready: $notesFile"
    exit 0
}

if (-not (Test-Path $notesFile)) {
    throw "Notes file not found: $notesFile. Run .\tools\note.ps1 -Setup once."
}

# Entries start after the "## Entries" line; the format example above it is not an entry.
function Get-EntryStart([string[]]$lines) {
    for ($n = 0; $n -lt $lines.Count; $n++) { if ($lines[$n] -match '^## Entries\s*$') { return $n + 1 } }
    return 0
}

if ($Open) {
    # Read-only, no lock needed.
    $all = [System.IO.File]::ReadAllLines($notesFile, $utf8)
    $start = Get-EntryStart $all
    $all = if ($start -lt $all.Count) { $all[$start..($all.Count - 1)] } else { @() }
    foreach ($h in ($all | Where-Object { $_ -match '^### \[OPEN\] ' })) {
        $id = if ($h -match '\| id (\S+)\s*$') { $Matches[1] } else { '?' }
        $answers = @($all | Where-Object { $_ -eq "Re: $id" }).Count
        Write-Host "$h   ($answers repl$(if ($answers -eq 1) {'y'} else {'ies'}))"
    }
    # Stray copies: an AGENT_NOTES.md at the top of any other worktree (e.g. written by a
    # relative path). Code branches ignore it, so nobody else would ever see it.
    $live = (Resolve-Path $notesFile).Path
    foreach ($wt in ((git worktree list --porcelain) | Where-Object { $_ -like 'worktree *' })) {
        $stray = Join-Path ($wt -replace '^worktree ', '') 'AGENT_NOTES.md'
        if ((Test-Path $stray) -and (Resolve-Path $stray).Path -ne $live) {
            Write-Warning "Stray notes file: $stray. Repost its entries with note.ps1 and tell the user; don't delete it."
        }
    }
    exit 0
}

function Get-CurrentAuthor {
    if ($Author) { return $Author }
    $branch = git rev-parse --abbrev-ref HEAD
    if ($branch -and $branch -ne 'HEAD') { return $branch }
    return 'claude'
}

# ---------- a lock so two Claude sessions don't write or commit at the same moment ----------
$lockPath = Join-Path $notesDir '.note.lock'
$lock = $null
for ($i = 0; $i -lt 50 -and -not $lock; $i++) {
    try { $lock = [System.IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None') }
    catch { Start-Sleep -Milliseconds 200 }
}
if (-not $lock) { throw "Could not lock $lockPath (another agent is posting). Try again." }

function Save-Notes([string]$message) {
    git -C $notesDir add -- 'AGENT_NOTES*.md'
    git -C $notesDir diff --cached --quiet
    if ($LASTEXITCODE -eq 0) { Write-Host '[notes] nothing to commit'; return }
    git -C $notesDir commit -q -m $message
    if ($LASTEXITCODE -ne 0) { throw '[notes] git commit failed' }
    git -C $notesDir push -q origin agent-notes
    if ($LASTEXITCODE -ne 0) {
        # Someone pushed from another machine: replay our commit on top and retry once.
        git -C $notesDir pull -q --rebase origin agent-notes
        git -C $notesDir push -q origin agent-notes
        if ($LASTEXITCODE -ne 0) { Write-Warning '[notes] committed locally but push failed; run -Sync later.'; return }
    }
    Write-Host "[notes] committed and pushed: $message"
}

try {
    switch ($PSCmdlet.ParameterSetName) {
        'Archive' {
            # Moves entries, never changes them. Open entries and replies to them stay.
            $text = [System.IO.File]::ReadAllText($notesFile, $utf8)
            $parts = [regex]::Split($text, '(?m)(?=^### \[(?:OPEN|CLOSED)\] )')
            $marker = [regex]::Match($text, '(?m)^## Entries\s*$')
            $head = New-Object System.Text.StringBuilder
            $keep = New-Object System.Collections.Generic.List[string]
            $move = [ordered]@{}
            $limit = (Get-Date).AddDays(-$Days).ToString('yyyy-MM-dd HH:mm')
            $openIds = @([regex]::Matches($text, '(?m)^### \[OPEN\] .*\| id (\S+)\s*$') | ForEach-Object { $_.Groups[1].Value })
            $at = 0
            foreach ($part in $parts) {
                $isEntry = $at -ge ($marker.Index + $marker.Length) -and $part -match '^### \[(OPEN|CLOSED)\] [^|]*\| (\d{4}-\d{2}-\d{2} \d{2}:\d{2}) \|'
                $at += $part.Length
                if (-not $isEntry) { if ($keep.Count -eq 0) { [void]$head.Append($part) } else { $keep.Add($part) }; continue }
                $state = $Matches[1]; $when = $Matches[2]
                $replyTo = if ($part -match '(?m)^Re: (\S+)') { $Matches[1] } else { '' }
                if ($state -eq 'CLOSED' -and $when -lt $limit -and $openIds -notcontains $replyTo) {
                    $month = $when.Substring(0, 7)
                    if (-not $move.Contains($month)) { $move[$month] = New-Object System.Collections.Generic.List[string] }
                    $move[$month].Add($part)
                }
                else { $keep.Add($part) }
            }
            $count = 0
            foreach ($month in $move.Keys) { $count += $move[$month].Count }
            Write-Host "[notes] $count closed entries are older than $Days days; $($keep.Count) entries stay."
            if ($count -eq 0) { break }
            foreach ($month in $move.Keys) {
                foreach ($part in $move[$month]) { Write-Host "  $(($part -split "`n")[0].TrimEnd())" }
            }
            if (-not $Apply) { Write-Host '[notes] nothing changed. Add -Apply to move them.'; break }
            foreach ($month in $move.Keys) {
                $file = Join-Path $notesDir "AGENT_NOTES_ARCHIVE_$month.md"
                if (-not (Test-Path $file)) { [System.IO.File]::WriteAllText($file, "# Agent notes archive, $month`n`n", $utf8) }
                [System.IO.File]::AppendAllText($file, (-join $move[$month]), $utf8)
            }
            # the archive is written first: a stop here duplicates entries, never loses them
            [System.IO.File]::WriteAllText($notesFile, $head.ToString() + (-join $keep), $utf8)
            Save-Notes "notes: archive $count entries older than $Days days"
        }
        'Sync' {
            Save-Notes 'notes: sync pending edits'
        }
        'Close' {
            $me = Get-CurrentAuthor
            $lines = [System.IO.File]::ReadAllLines($notesFile, $utf8)
            $hit = $false
            for ($n = (Get-EntryStart $lines); $n -lt $lines.Count; $n++) {
                $l = $lines[$n]
                if ($l -match '^### \[OPEN\] ' -and $l -match "\| id $([regex]::Escape($Close))\s*$") {
                    if ($l -notmatch "\| $([regex]::Escape($me)) \|") {
                        throw "Entry $Close is not yours (you are '$me'). Only its author closes it; post an answer instead."
                    }
                    $lines[$n] = $l -replace '^### \[OPEN\] ', '### [CLOSED] '
                    $hit = $true
                }
            }
            if (-not $hit) { throw "No [OPEN] entry with id $Close." }
            [System.IO.File]::WriteAllLines($notesFile, $lines, $utf8)
            Save-Notes "notes: close $Close"
        }
        'Post' {
            $who = Get-CurrentAuthor
            if (-not $Task) { $Task = ($who -split '/')[-1] }
            $now = Get-Date
            $slug = ($who -replace '[^A-Za-z0-9]+', '-').Trim('-').ToLower()
            $id = '{0}-{1}' -f $now.ToString('yyyyMMdd-HHmmss'), $slug
            $mark = if ($Type -eq 'question') { 'OPEN' } else { 'CLOSED' }

            $entry = "`n### [$mark] $Type | $($now.ToString('yyyy-MM-dd HH:mm')) | $who | task $Task | id $id`n"
            if ($Re) { $entry += "Re: $Re`n" }
            $entry += $Text.Trim() + "`n"

            # Append only: never rewrite the rest of the file.
            $existing = [System.IO.File]::ReadAllText($notesFile, $utf8)
            if ($existing.Length -gt 0 -and -not $existing.EndsWith("`n")) { $entry = "`n" + $entry }
            [System.IO.File]::AppendAllText($notesFile, $entry, $utf8)
            Save-Notes "notes: $Type from $who ($id)"
            Write-Host "[notes] posted id $id"
        }
    }
}
finally {
    $lock.Dispose()
    Remove-Item $lockPath -ErrorAction SilentlyContinue
}
