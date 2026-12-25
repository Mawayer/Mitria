# Shared by godot.ps1, play.ps1 and run_autotest.ps1 (dot-source it): only one Godot runs at a time on this PC.
#
# The lock is an open handle on Mitria-wt\.godot.lock, so it goes away with the process that holds it:
# there is no stale lock to clear. Godot started without it (the editor's own Play, a double click)
# is seen as a running process and waited for too.
# $env:MITRIA_GODOT_WAIT: seconds to wait before giving up (default 1200).

function Get-GodotPath {
    $found = @($env:GODOT_PATH, "$env:USERPROFILE\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe") |
        Where-Object { $_ -and (Test-Path $_ -PathType Leaf) } | Select-Object -First 1
    if ($found) { return $found }
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

# One lock file for the main folder and every worktree.
function Get-GodotLockFile {
    param([string]$Project)
    if ($env:MITRIA_GODOT_LOCK) { return $env:MITRIA_GODOT_LOCK }
    $main = ((git -C $Project worktree list --porcelain) | Select-Object -First 1) -replace '^worktree ', ''
    if (-not $main) { $main = $Project }
    $root = Join-Path (Split-Path $main -Parent) 'Mitria-wt'
    New-Item -ItemType Directory -Force $root | Out-Null
    return Join-Path $root '.godot.lock'
}

# Waits for the lock and returns its handle (give it to Exit-GodotLock). Returns $null when this
# process already runs under the lock. Throws after the wait runs out.
function Enter-GodotLock {
    param([string]$Project, [string]$What)
    if ($env:MITRIA_GODOT_HELD) { return $null }
    $file = Get-GodotLockFile -Project $Project
    $wait = 1200
    if ($env:MITRIA_GODOT_WAIT) { $wait = [int]$env:MITRIA_GODOT_WAIT }
    $deadline = (Get-Date).AddSeconds($wait)
    $said = ''
    while ($true) {
        $stream = $null
        try { $stream = [System.IO.File]::Open($file, 'OpenOrCreate', 'ReadWrite', 'Read') } catch { }
        if ($stream) {
            $others = @(Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue)
            if ($others.Count -eq 0) {
                $text = "PID $PID, $What, in $Project, since $(Get-Date -Format 'HH:mm:ss')"
                $bytes = [System.Text.Encoding]::UTF8.GetBytes($text)
                $stream.SetLength(0); $stream.Write($bytes, 0, $bytes.Length); $stream.Flush()
                $env:MITRIA_GODOT_HELD = "$PID"
                return $stream
            }
            $stream.Dispose()
            $busy = "Godot is already running (PID $(($others | ForEach-Object Id) -join ', '))"
        }
        else {
            $owner = ''
            try {
                $read = [System.IO.File]::Open($file, 'Open', 'Read', 'ReadWrite')
                $owner = (New-Object System.IO.StreamReader($read)).ReadToEnd()
                $read.Dispose()
            }
            catch { }
            $busy = "Godot is locked by $owner"
        }
        if ((Get-Date) -ge $deadline) { throw "$busy. Gave up after $wait s." }
        if ($busy -ne $said) { Write-Host "[godot] $busy. Waiting (Ctrl+C to stop)..."; $said = $busy }
        Start-Sleep -Seconds 2
    }
}

function Exit-GodotLock {
    param($Lock)
    if ($Lock) {
        $Lock.Dispose()
        Remove-Item Env:\MITRIA_GODOT_HELD -ErrorAction SilentlyContinue
    }
}

# new_task.ps1 copies another folder's import cache and leaves .godot/seeded: one import brings the
# copy up to date with this worktree's assets (Godot re-imports only what differs).
function Update-SeededImport {
    param([string]$Godot, [string]$Project)
    $mark = Join-Path $Project '.godot/seeded'
    if (-not (Test-Path $mark)) { return }
    Write-Host '[godot] Checking the copied import cache against this worktree...'
    & $Godot --headless --path $Project --import | Out-Null
    if ($LASTEXITCODE -eq 0) { Remove-Item $mark }
}
