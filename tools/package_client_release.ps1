<#
.SYNOPSIS
    Packages compiled Distribute Client binaries (PointBlank.exe, PBConfig.exe,
    i3Engine DLLs, S2MO, BugTrap, and optional private runtime DLLs) into a
    ready-to-drop client folder.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\package_client_release.ps1 -Locale Indonesia -OutDir _ci_artifacts\Client
#>
param(
    [string]$Locale = 'Indonesia',
    [string]$OutDir = '_ci_artifacts\Client',
    [string]$RuntimeDllDir = '_private_sdks\runtime'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

$outPath = if ([System.IO.Path]::IsPathRooted($OutDir)) { $OutDir } else { Join-Path $repoRoot $OutDir }
if (Test-Path -LiteralPath $outPath) {
    Remove-Item -LiteralPath $outPath -Recurse -Force
}
New-Item -ItemType Directory -Path $outPath -Force | Out-Null

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Copy-IfExists([string]$srcRel, [string]$dstName = '') {
    $src = if ([System.IO.Path]::IsPathRooted($srcRel)) { $srcRel } else { Join-Path $repoRoot $srcRel }
    if (Test-Path -LiteralPath $src -PathType Leaf) {
        $dst = if ($dstName) { Join-Path $outPath $dstName } else { Join-Path $outPath (Split-Path -Leaf $src) }
        Copy-Item -LiteralPath $src -Destination $dst -Force
        return $true
    }
    return $false
}

# 1. Core Client executables
$viewerDir = "Client\Source\ClientSource\i3Viewer\Distribute_$Locale"
$clientDistDir = "Client\Source\ClientSource\Distribute_$Locale"
$pbExeFound = (Copy-IfExists "$viewerDir\PointBlank.exe") -or (Copy-IfExists "$clientDistDir\PointBlank.exe")
if (-not $pbExeFound) {
    $anyExe = Get-ChildItem -Path 'Client\Source\ClientSource' -Recurse -Filter 'PointBlank.exe' -File -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match "Distribute_$Locale" } |
        Select-Object -First 1
    if ($anyExe) {
        Copy-Item -LiteralPath $anyExe.FullName -Destination (Join-Path $outPath 'PointBlank.exe') -Force
        $pbExeFound = $true
    }
}
if (-not $pbExeFound) {
    throw "PointBlank.exe not found for Distribute_$Locale!"
}

# Optional client companion binaries (PBConfig, KbdHook, WinLockDLL)
foreach ($pattern in @('PBConfig.exe', 'KbdHook.dll', 'WinLockDLL.dll')) {
    $found = Get-ChildItem -Path 'Client\Source\ClientSource' -Recurse -Filter $pattern -File -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match 'Distribute' } |
        Select-Object -First 1
    if ($found) {
        Copy-Item -LiteralPath $found.FullName -Destination (Join-Path $outPath $found.Name) -Force
    }
}

# 2. i3Engine & third-party DLLs built into Client/i3/bin
$i3Bin = Join-Path $repoRoot 'Client\i3\bin'
if (Test-Path -LiteralPath $i3Bin) {
    Get-ChildItem -LiteralPath $i3Bin -Filter '*.dll' -File | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $outPath $_.Name) -Force
    }
}

# 3. S2MO & BugTrap runtime DLLs
[void](Copy-IfExists 'Common\Library\bin\S2MO_32bit.dll')
[void](Copy-IfExists 'Server\Source\S2MO\S2MO\Release\S2MO_32bit.dll')
$btDll = Get-ChildItem -Path 'Client\Source\BugTrap' -Recurse -Filter 'BugTrap.dll' -File -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match 'Release' -and $_.FullName -notmatch 'x64' } |
    Select-Object -First 1
if ($btDll) {
    Copy-Item -LiteralPath $btDll.FullName -Destination (Join-Path $outPath 'BugTrap.dll') -Force
}

# 4. Private runtime DLLs (fmodex.dll, PhysXCore/Loader/Cooking, cudart32) if available
$rtPath = if ([System.IO.Path]::IsPathRooted($RuntimeDllDir)) { $RuntimeDllDir } else { Join-Path $repoRoot $RuntimeDllDir }
if (Test-Path -LiteralPath $rtPath) {
    Get-ChildItem -LiteralPath $rtPath -Filter '*.dll' -File | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $outPath $_.Name) -Force
    }
}

# 5. Bundle UserFileList.dat generator & generate initial UserFileList.dat for packaged binaries
$genScriptSrc = Join-Path $repoRoot 'tools\generate_userfilelist.ps1'
if (Test-Path -LiteralPath $genScriptSrc -PathType Leaf) {
    Copy-Item -LiteralPath $genScriptSrc -Destination (Join-Path $outPath 'generate_userfilelist.ps1') -Force

    $genBat = @"
@echo off
setlocal
cd /d "%~dp0"
echo ============================================================
echo  OpenPointBlank - UserFileList.dat Generator ($Locale)
echo ============================================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0generate_userfilelist.ps1" -TargetDir "%~dp0." -Locale "$Locale"
echo.
pause
"@
    [System.IO.File]::WriteAllText((Join-Path $outPath 'Generate_UserFileList.bat'), ($genBat -replace "`r?`n", "`r`n"), $utf8NoBom)

    Write-Host "Generating initial UserFileList.dat for packaged binaries..."
    & $genScriptSrc -TargetDir $outPath -Locale $Locale -QuietMissingCore
}

# 6. Quickstart README
$readme = @"
OpenPointBlank - Client Binaries (Distribute_$Locale | Win32)
=============================================================

This archive contains the compiled OpenPointBlank client executable and engine DLLs.
Game assets (maps, textures, packs, UI resources) are NOT included.

How to use:
1. Back up your existing Point Blank client folder.
2. Copy all files from this folder into your Point Blank game directory
   (replacing PointBlank.exe and engine DLLs).
3. Double-click Generate_UserFileList.bat inside your Point Blank game directory
   to regenerate UserFileList.dat with your Pack\*.i3Pack assets and compiled binaries.
   (Copy the printed Client MD5 Key to your server Config.ini if MD5 check is enabled.)
4. Configure your local server IP (127.0.0.1:39190) in your client config / launcher.
5. Launch PointBlank.exe (or PBConfig.exe first to adjust display settings).
"@
[System.IO.File]::WriteAllText((Join-Path $outPath 'README_CLIENT.txt'), ($readme -replace "`r?`n", "`r`n"), $utf8NoBom)

Write-Host "Packaged OpenPointBlank Client (Distribute_$Locale) into: $outPath"
Get-ChildItem -LiteralPath $outPath -File | Sort-Object Name | ForEach-Object {
    "{0,9:N1} KB  {1}" -f ($_.Length / 1KB), $_.Name
}
