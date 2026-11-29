<#
.SYNOPSIS
    Collects local proprietary Client/Dedi SDKs and runtime DLLs into a standalone
    folder ready to push to your private GitHub repository (OpenPointBlank/PB-Legacy-SDKs).

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\prepare_private_sdks.ps1 -OutDir ..\PB-Legacy-SDKs
#>
param(
    [string]$OutDir = '..\PB-Legacy-SDKs',
    [string]$DxSdkLibDir = 'C:\Program Files (x86)\Microsoft DirectX SDK (June 2010)\Lib\x86',
    [string]$PhysXBinDir = 'C:\Program Files (x86)\NVIDIA Corporation\NVIDIA PhysX SDK\v2.8.4_win\Bin\win32'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

$dest = if ([System.IO.Path]::IsPathRooted($OutDir)) { $OutDir } else { [System.IO.Path]::GetFullPath((Join-Path $repoRoot $OutDir)) }
New-Item -ItemType Directory -Path $dest -Force | Out-Null

function Copy-Tree([string]$srcAbs, [string]$dstRel) {
    if (-not (Test-Path -LiteralPath $srcAbs)) {
        Write-Host "  [SKIP] Not found: $srcAbs"
        return
    }
    $dstAbs = Join-Path $dest $dstRel
    New-Item -ItemType Directory -Path $dstAbs -Force | Out-Null
    Copy-Item -Path (Join-Path $srcAbs '*') -Destination $dstAbs -Recurse -Force
    Write-Host "  [OK] Copied $dstRel"
}

Write-Host "Collecting proprietary SDKs into: $dest"
Copy-Tree (Join-Path $repoRoot 'Client\i3\PhysX\SDKs')               'Client\i3\PhysX\SDKs'
Copy-Tree (Join-Path $repoRoot 'Client\i3\PhysX\tools')              'Client\i3\PhysX\tools'
Copy-Tree (Join-Path $repoRoot 'Client\i3\DirectX9\Lib\X86')         'Client\i3\DirectX9\Lib\X86'
Copy-Tree (Join-Path $repoRoot 'Client\i3\Crypto\openssl\lib')       'Client\i3\Crypto\openssl\lib'
Copy-Tree (Join-Path $repoRoot 'Client\i3\Project\I3_DX\libpng\zlib') 'Client\i3\Project\I3_DX\libpng\zlib'
Copy-Tree (Join-Path $repoRoot 'Client\i3\src\libpng\zlib')          'Client\i3\src\libpng\zlib'

if (Test-Path -LiteralPath $DxSdkLibDir) {
    $dxDst = Join-Path $dest 'Client\i3\DirectX9\Lib\X86'
    New-Item -ItemType Directory -Path $dxDst -Force | Out-Null
    foreach ($lib in @('d3d9.lib','d3dx9.lib','d3dx9d.lib','dinput8.lib','dxguid.lib','dsound.lib','dxerr.lib')) {
        $f = Join-Path $DxSdkLibDir $lib
        if (Test-Path -LiteralPath $f) { Copy-Item -LiteralPath $f -Destination $dxDst -Force }
    }
    Write-Host "  [OK] Added DirectX 9 June 2010 x86 libs"
}

$fmodLib = Join-Path $repoRoot 'Client\i3\FMOD\api\lib\fmodex_vc.lib'
if (Test-Path -LiteralPath $fmodLib) {
    $fmodDst = Join-Path $dest 'Client\i3\FMOD\api\lib'
    New-Item -ItemType Directory -Path $fmodDst -Force | Out-Null
    Copy-Item -LiteralPath $fmodLib -Destination $fmodDst -Force
    Write-Host "  [OK] Copied fmodex_vc.lib"
}

$rtDst = Join-Path $dest 'runtime'
New-Item -ItemType Directory -Path $rtDst -Force | Out-Null
$rtCandidates = @(
    (Join-Path $repoRoot 'Client\i3\bin\fmodex.dll'),
    (Join-Path $repoRoot 'Client\i3\bin\zlib1.dll'),
    (Join-Path $repoRoot 'Server\DevBin\Dedi\PhysXCore.dll'),
    (Join-Path $repoRoot 'Server\DevBin\Dedi\PhysXLoader.dll'),
    (Join-Path $repoRoot 'Server\DevBin\Dedi\PhysXCooking.dll'),
    (Join-Path $repoRoot 'Server\DevBin\Dedi\cudart32_30_9.dll'),
    (Join-Path $PhysXBinDir 'NxCharacter.dll'),
    (Join-Path $PhysXBinDir 'PhysXDevice.dll')
)
foreach ($dll in $rtCandidates) {
    if (Test-Path -LiteralPath $dll) {
        Copy-Item -LiteralPath $dll -Destination $rtDst -Force
        Write-Host "  [OK] Copied runtime\$(Split-Path -Leaf $dll)"
    }
}

$totalMb = ((Get-ChildItem -LiteralPath $dest -Recurse -File | Measure-Object -Property Length -Sum).Sum) / 1MB
Write-Host ("Done! Private SDK bundle ready ({0:N2} MB) at: {1}" -f $totalMb, $dest)
