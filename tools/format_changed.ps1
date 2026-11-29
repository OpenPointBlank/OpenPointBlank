<#
.SYNOPSIS
    Runs clang-format on Git-modified C/C++/HLSL files (or a specified path).
    Defaults to -Check (dry-run); pass -Apply to format files in-place.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\format_changed.ps1
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\format_changed.ps1 -Apply
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\format_changed.ps1 -Path Client\Source\ClientSource\Source\UI_V10 -Apply
#>
param(
    [string]$Path = '',
    [switch]$Apply,
    [int]$BatchSize = 50
)

$ErrorActionPreference = 'Continue'
$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

# Locate clang-format.exe (PATH first, then Visual Studio LLVM bundle)
$clangFormat = $null
$cmd = Get-Command clang-format -ErrorAction SilentlyContinue
if ($cmd) {
    $clangFormat = $cmd.Source
} else {
    $vsCandidates = @(
        'C:\Program Files\Microsoft Visual Studio\18\Community\VC\Tools\Llvm\x64\bin\clang-format.exe',
        'C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Tools\Llvm\x64\bin\clang-format.exe',
        'C:\Program Files\Microsoft Visual Studio\2022\Professional\VC\Tools\Llvm\x64\bin\clang-format.exe',
        'C:\Program Files\LLVM\bin\clang-format.exe'
    )
    foreach ($c in $vsCandidates) {
        if (Test-Path $c) { $clangFormat = $c; break }
    }
}
if (-not $clangFormat) {
    Write-Error 'clang-format.exe not found in PATH or Visual Studio LLVM directories.'
    exit 1
}

$exts = @('.c', '.cc', '.cpp', '.cxx', '.h', '.hh', '.hpp', '.hxx', '.inl', '.hlsl')
$excludeRegex = '(^|\\|/)(boost|PhysX|DirectX9|FMOD|libpng|lua|zlib|BugTrap|Arario|Themida|LeucoShell|Old|DevBin|Debug|Release|Distribute[^\\/]*|Debug_[^\\/]*|Debug PB)(\\|/)|(Steam|TwitchTV)(\\|/)include(\\|/)|i3Base(\\|/)itl(\\|/)'

$files = New-Object System.Collections.Generic.List[string]
if ($Path) {
    $target = if ([System.IO.Path]::IsPathRooted($Path)) { $Path } else { Join-Path $repoRoot $Path }
    $prefixLen = $repoRoot.TrimEnd('\', '/').Length + 1
    Get-ChildItem -Path $target -Recurse -File | ForEach-Object {
        $ext = $_.Extension.ToLower()
        if ($exts -contains $ext) {
            $rel = if ($_.FullName.StartsWith($repoRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
                $_.FullName.Substring($prefixLen)
            } else {
                $_.FullName
            }
            if ($rel -notmatch $excludeRegex) {
                $files.Add($rel)
            }
        }
    }
} else {
    $changed = & git -c core.quotepath=false -c core.safecrlf=false diff --name-only --diff-filter=ACMR 2>$null
    $untracked = & git -c core.quotepath=false ls-files --others --exclude-standard 2>$null
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($rel in (@($changed) + @($untracked))) {
        if ([string]::IsNullOrWhiteSpace($rel)) { continue }
        $clean = $rel.Trim('"')
        $ext = [System.IO.Path]::GetExtension($clean).ToLower()
        if ($exts -notcontains $ext) { continue }
        if ($clean -match $excludeRegex) { continue }
        $winRel = $clean -replace '/', '\'
        if (-not $seen.Add($winRel)) { continue }
        if (Test-Path -LiteralPath $winRel) {
            $files.Add($winRel)
        }
    }
}

$total = $files.Count
if ($total -eq 0) {
    Write-Host 'No matching C/C++/HLSL files to format.'
    exit 0
}

Write-Host "Using: $clangFormat"
Write-Host ("Mode : {0} ({1} file(s), batch={2})" -f ($(if ($Apply) { 'APPLY (-i)' } else { 'CHECK (--dry-run)' }), $total, $BatchSize))

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$needsFormat = 0
$processed = 0
$batchNum = 0

for ($i = 0; $i -lt $total; $i += $BatchSize) {
    $end = [Math]::Min($i + $BatchSize - 1, $total - 1)
    $batch = @()
    for ($j = $i; $j -le $end; $j++) {
        $batch += $files[$j]
    }
    $batchNum++

    if ($Apply) {
        & $clangFormat -i --style=file @batch
        if ($LASTEXITCODE -ne 0) {
            Write-Error "clang-format failed in batch $batchNum (exit code $LASTEXITCODE)."
            exit $LASTEXITCODE
        }
    } else {
        & $clangFormat --dry-run --Werror --style=file @batch 2>$null
        if ($LASTEXITCODE -ne 0) {
            foreach ($f in $batch) {
                & $clangFormat --dry-run --Werror --style=file "$f" 2>$null
                if ($LASTEXITCODE -ne 0) {
                    Write-Host "  [NEEDS FORMAT] $f"
                    $needsFormat++
                }
            }
        }
    }

    $processed += $batch.Count
    if (($batchNum % 10 -eq 0) -or ($processed -eq $total)) {
        Write-Host ("  Progress: {0}/{1} ({2:N1}s)" -f $processed, $total, $sw.Elapsed.TotalSeconds)
    }
}

$sw.Stop()
if ($Apply) {
    Write-Host ("Formatted {0} file(s) in {1:N1}s." -f $total, $sw.Elapsed.TotalSeconds)
} elseif ($needsFormat -gt 0) {
    Write-Host "$needsFormat file(s) need formatting. Re-run with -Apply to fix."
    exit 1
} else {
    Write-Host 'All checked files are properly formatted.'
}
