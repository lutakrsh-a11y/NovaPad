param(
    [string]$Version = "2.0.0"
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
    Write-Host "==> Created $OutSetup"
} else {
    Write-Host "NOTE: makensis not found; skipping Setup.exe"
}

Get-ChildItem $Dist -File | Where-Object { $_.Extension -in ".exe", ".zip" } | ForEach-Object {
    $hash = (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower()
    "$hash  $($_.Name)"
} | Set-Content -Path (Join-Path $Dist "SHA256SUMS-windows.txt") -Encoding UTF8

Write-Host "==> Windows build complete."
