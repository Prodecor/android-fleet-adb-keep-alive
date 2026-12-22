# Exempt listed apps from battery optimization on all connected ADB devices (Windows).
# Usage: .\disable-battery-opt.ps1 [-PackagesFile packages.txt] [-DryRun] [-Undo]
param(
  [string]$PackagesFile = $(if ($env:PACKAGES_FILE) { $env:PACKAGES_FILE } else { "packages.txt" }),
  [switch]$DryRun,
  [switch]$Undo
)
$Adb = if ($env:ADB) { $env:ADB } else { "adb" }
if (-not (Test-Path $PackagesFile)) { Write-Error "Package file not found: $PackagesFile (copy packages.example.txt)"; exit 1 }
$Pkgs = Get-Content $PackagesFile | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith("#") } | ForEach-Object { ($_ -split '\s+')[0] }
if (-not $Pkgs) { Write-Error "No packages in $PackagesFile"; exit 1 }
if ($env:DEVICES) { $Devs = $env:DEVICES -split '\s+' }
else { $Devs = & $Adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\tdevice$' } | ForEach-Object { ($_ -split '\t')[0] } }
if (-not $Devs) { Write-Error "No authorized devices found."; exit 1 }
function Run([string[]]$ArgList) {
  if ($DryRun) { Write-Host "  [dry-run] $Adb $($ArgList -join ' ')" }
  else { & $Adb @ArgList *> $null; if ($LASTEXITCODE -ne 0) { Write-Warning "$($ArgList -join ' ') failed" } }
}
foreach ($d in $Devs) {
  Write-Host "== $d"
  foreach ($p in $Pkgs) {
    if ($Undo) {
      Run @("-s",$d,"shell","dumpsys","deviceidle","whitelist","-$p")
      Run @("-s",$d,"shell","cmd","appops","set",$p,"RUN_ANY_IN_BACKGROUND","default")
    } else {
      Run @("-s",$d,"shell","dumpsys","deviceidle","whitelist","+$p")
      Run @("-s",$d,"shell","cmd","appops","set",$p,"RUN_ANY_IN_BACKGROUND","allow")
    }
  }
  $v = if ($Undo) { "0" } else { "7" }
  Run @("-s",$d,"shell","settings","put","global","stay_on_while_plugged_in",$v)
}
Write-Host "Done ($(@($Devs).Count) device(s), $(@($Pkgs).Count) package(s))."
