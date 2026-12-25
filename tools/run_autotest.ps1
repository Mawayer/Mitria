<#
.SYNOPSIS
  Run the tests in the worktree this script lives in. Exit code 0 = all checks passed.

  -Quick: headless only (no window, the mouse is never touched). Run it after a change.
  Without it, the checks that need a window run too (real key presses and mouse clicks): run that before a merge.
  -Only: just these passes, for example -Only maiden,keys.

  The run also fails when Godot logs a script error or a file that would not load, even if it exits 0,
  and when a check never reaches its closing line.

.EXAMPLE
  .\tools\run_autotest.ps1
  .\tools\run_autotest.ps1 -Quick
  .\tools\run_autotest.ps1 -Only body,duelist
#>
param(
    [switch]$Quick,
    [string[]]$Only = @()
)
# Godot writes warnings to stderr; with 'Stop' a 2>&1 run would end on the first one. The exit code decides.
$ErrorActionPreference = 'Continue'
$project = Split-Path $PSScriptRoot -Parent
. (Join-Path $PSScriptRoot 'godot_lock.ps1')
$godot = Get-GodotPath
if (-not $godot) { Write-Host '[autotest] Godot 4.8 not found. Set $env:GODOT_PATH to the Godot console .exe.'; exit 2 }

# Why the import cache cannot be used yet, or $null when it is complete.
function Test-ImportCurrent {
    if (-not (Test-Path (Join-Path $project '.godot'))) { return 'no .godot cache' }
    $files = Get-ChildItem -Path $project -Recurse -File -Include '*.import', '*.glb', '*.png', '*.wav', '*.ogg', '*.ttf' -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch '[\\/](\.godot|\.git|tools|docs|shots)[\\/]' }
    foreach ($f in $files) {
        if ($f.Extension -ne '.import') {
            if (-not (Test-Path ($f.FullName + '.import'))) { return "no .import for $($f.Name)" }
            continue
        }
        $m = Select-String -Path $f.FullName -Pattern '^path="res://(.godot/imported/[^"]+)"' | Select-Object -First 1
        if ($m -and -not (Test-Path (Join-Path $project $m.Matches[0].Groups[1].Value))) { return "missing cache for $($f.Name)" }
    }
    return $null
}

function Invoke-Pass {
    param([string]$Label, [string[]]$GodotArgs)
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $global:LASTEXITCODE = 1  # if Godot never starts, the old value must not count
    $bad = New-Object System.Collections.Generic.List[string]
    $good = 0; $done = $false
    & $godot --path $project @GodotArgs 2>&1 | ForEach-Object {
        $line = "$_"
        Write-Host $line
        if ($line -match '^ok ') { $good++ }
        if ($line -match '^WRONG|SCRIPT ERROR|Parse Error|Failed to load|Failed loading resource|Cannot open file') { $bad.Add($line) }
        if ($line -match '^CHECK DONE, 0 problem') { $done = $true }
    }
    $code = $LASTEXITCODE
    if ($code -eq 0 -and $bad.Count -gt 0) { $code = 4 }
    if ($code -eq 0 -and -not $done) { $bad.Add('it never reached its closing line'); $code = 5 }
    $script:summary += "[autotest] {0,-9} {1}  {2,4} ok  {3,4:n0} s" -f $Label, $(if ($code) { 'FAIL' } else { 'pass' }), $good, $sw.Elapsed.TotalSeconds
    foreach ($b in ($bad | Select-Object -First 15)) { $script:summary += "             $b" }
    return $code
}

$head = @('--headless', '--fixed-fps', '30', '--disable-vsync', '--quit-after', '60000', '--')
$view = @('--resolution', '640x360', '--fixed-fps', '60', '--disable-vsync', '--quit-after', '60000', '--')
$passes = [ordered]@{
    body     = $head + @('--check=rules', '--part=body')
    duelist  = $head + @('--check=rules', '--part=duelist')
    guardian = $head + @('--check=rules', '--part=guardian')
    maiden   = $head + @('--check=rules', '--part=maiden')
    glyph    = $head + @('--check=rules', '--part=glyph')
    storm    = $head + @('--check')
    idle     = $head + @('--check=idle')
    taught   = $head + @('--check=taught')
    school   = $head + @('--check=school')
    tale_d   = $head + @('--check=tale', '--job=duelist')
    tale_g   = $head + @('--check=tale', '--job=guardian')
    tale_m   = $head + @('--check=tale', '--job=maiden')
}
if (-not $Quick) { $passes['keys'] = $view + @('--check=keys') }

try { $lock = Enter-GodotLock -Project $project -What 'run_autotest.ps1' }
catch { Write-Host "[autotest] FAIL: $_"; exit 6 }
$code = 0
$summary = @()
try {
    Update-SeededImport -Godot $godot -Project $project
    $stale = Test-ImportCurrent
    if ($stale) {
        Write-Host "[autotest] Preparing the assets ($stale)..."
        & $godot --headless --path $project --import | Out-Null
        $stale = Test-ImportCurrent
        if ($stale) { Write-Host "[autotest] FAIL: still not prepared ($stale)."; exit 3 }
    }
    foreach ($p in $passes.GetEnumerator()) {  # not .Keys: that would be the pass called "keys"
        if ($Only.Count -and $p.Key -notin $Only) { continue }
        $c = Invoke-Pass -Label $p.Key -GodotArgs $p.Value
        if ($code -eq 0) { $code = $c }
    }
}
finally { Exit-GodotLock $lock }
$summary | ForEach-Object { Write-Host $_ }
if ($code -eq 0) { Write-Host '[autotest] PASS: all checks passed.' }
else { Write-Host "[autotest] FAIL: exit code $code. Read the output above." }
exit $code
