param(
    [string]$Version = "2.0.1"
)
$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
$Dist = Join-Path $Root "dist-windows"
if (Test-Path $Dist) { Remove-Item -Recurse -Force $Dist }
New-Item -ItemType Directory -Force -Path $Dist | Out-Null

Write-Host "==> Building NovaPad Ultimate Windows x64 v$Version..."
Set-Location $Root
cargo test --workspace
cargo build --release -p novapad-win

$Exe = Join-Path $Root "target\release\novapad-win.exe"
$PortableDir = Join-Path $Dist "NovaPad-Windows-x64-Portable"
New-Item -ItemType Directory -Force -Path $PortableDir | Out-Null
Copy-Item $Exe (Join-Path $PortableDir "novapad-win.exe")
Copy-Item (Join-Path $Root "README.md") $PortableDir
Copy-Item (Join-Path $Root "LICENSE") $PortableDir

$PortableZip = Join-Path $Dist "NovaPad-Windows-x64-Portable.zip"
Compress-Archive -Path "$PortableDir\*" -DestinationPath $PortableZip -Force
Write-Host "==> Created $PortableZip"

# Build real Windows Setup.exe + Uninstaller via NSIS if makensis is available
$Makensis = (Get-Command makensis -ErrorAction SilentlyContinue).Source
if (-not $Makensis -and (Test-Path "C:\Program Files (x86)\NSIS\makensis.exe")) {
    $Makensis = "C:\Program Files (x86)\NSIS\makensis.exe"
}
if ($Makensis) {
    $NsisScript = Join-Path $Dist "novapad.nsi"
    $OutSetup = Join-Path $Dist "NovaPad-Windows-x64-Setup.exe"
    @"
Name "NovaPad Ultimate $Version"
OutFile "$OutSetup"
InstallDir "`$PROGRAMFILES64\NovaPad"
RequestExecutionLevel admin
Page directory
Page instfiles
UninstPage uninstConfirm
UninstPage instfiles

Section "Install"
    SetOutPath "`$INSTDIR"
    File "$Exe"
    File "$Root\README.md"
    File "$Root\LICENSE"
    WriteUninstaller "`$INSTDIR\Uninstall.exe"
    CreateShortcut "`$SMPROGRAMS\NovaPad Ultimate.lnk" "`$INSTDIR\novapad-win.exe"
SectionEnd

Section "Uninstall"
    Delete "`$SMPROGRAMS\NovaPad Ultimate.lnk"
    Delete "`$INSTDIR\novapad-win.exe"
    Delete "`$INSTDIR\README.md"
    Delete "`$INSTDIR\LICENSE"
    Delete "`$INSTDIR\Uninstall.exe"
    RMDir "`$INSTDIR"
SectionEnd
"@ | Set-Content -Path $NsisScript -Encoding UTF8
    & $Makensis $NsisScript
    if (-not (Test-Path $OutSetup)) { throw "NSIS failed to create $OutSetup" }
    Write-Host "==> Created $OutSetup"

    # Real silent install -> verify binary -> clean uninstall smoke test
    $TestDir = Join-Path $env:TEMP "NovaPad-CI-SmokeTest"
    if (Test-Path $TestDir) { Remove-Item -Recurse -Force $TestDir }
    Start-Process -FilePath $OutSetup -ArgumentList "/S", "/D=$TestDir" -Wait
    $InstalledExe = Join-Path $TestDir "novapad-win.exe"
    if (-not (Test-Path $InstalledExe)) { throw "Smoke test FAILED: $InstalledExe missing after install" }
    Write-Host "==> Smoke test version: $(& $InstalledExe --version)"
    Write-Host "==> Smoke test diagnostics:"
    & $InstalledExe --diagnostics
    $Uninstaller = Join-Path $TestDir "Uninstall.exe"
    Start-Process -FilePath $Uninstaller -ArgumentList "/S" -Wait
    Start-Sleep -Seconds 2
    if (Test-Path $InstalledExe) { throw "Smoke test FAILED: $InstalledExe still present after uninstall" }
    Write-Host "==> Smoke test PASSED: Setup.exe installed, executed, and uninstalled cleanly!"
} else {
    throw "ERROR: makensis not found; cannot produce NovaPad-Windows-x64-Setup.exe"
}

Get-ChildItem $Dist -File | Where-Object { $_.Extension -in ".exe", ".zip" } | ForEach-Object {
    $hash = (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower()
    "$hash  $($_.Name)"
} | Set-Content -Path (Join-Path $Dist "SHA256SUMS-windows.txt") -Encoding UTF8

Write-Host "==> Windows build complete."
