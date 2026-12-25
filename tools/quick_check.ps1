<#
.SYNOPSIS
  The quick tier: headless checks to run after every change (run_autotest.ps1 -Quick).
  No window opens and the mouse is never touched. Exit code 0 = all checks passed.
  Run the full tools/run_autotest.ps1 before a merge.
#>
& (Join-Path $PSScriptRoot 'run_autotest.ps1') -Quick
exit $LASTEXITCODE
