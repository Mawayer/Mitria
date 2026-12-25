<#
.SYNOPSIS
  Run Godot on this folder's project, one Godot at a time (see godot_lock.ps1).
  Use it for every direct run; run_autotest.ps1, play.ps1 and run_mitria.bat already go through the lock.

  Typed in PowerShell, quote Godot's "--" or PowerShell swallows it.

.EXAMPLE
  .\tools\godot.ps1 '--' --check=rules
  .\tools\godot.ps1 -s tools/x.gd
#>
# No param() block on purpose: every argument goes to Godot.
. (Join-Path $PSScriptRoot 'godot_lock.ps1')
$project = Split-Path $PSScriptRoot -Parent
$godot = Get-GodotPath
if (-not $godot) {
    Write-Host '[godot] Godot 4.8 not found. Set $env:GODOT_PATH to the Godot console .exe.'
    exit 2
}
try { $lock = Enter-GodotLock -Project $project -What "godot.ps1 $args" }
catch { Write-Host "[godot] $_"; exit 6 }
$code = 1
try {
    Update-SeededImport -Godot $godot -Project $project
    $global:LASTEXITCODE = 1
    # piped, so PowerShell waits even for the non-console Godot, and the output can still be redirected
    & $godot --path $project @args | Write-Output
    $code = $LASTEXITCODE
}
finally { Exit-GodotLock $lock }
exit $code
