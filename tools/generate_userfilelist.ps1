<#
.SYNOPSIS
    Generates, patches, verifies, or dumps Point Blank UserFileList.dat (Format v4).

.DESCRIPTION
    Exact binary-compatible implementation of CFileList::SaveAs() / CFileListLexer::Open()
    from Client/Source/ClientSource/FileList/FileList.cpp and CommonModule.cpp:
      - Format version 4 (4-byte little-endian int32 = 4)
      - Null-terminated ASCII text (*Header + sorted *FileInfo rows)
      - MD5 stored as 4 little-endian UINT32 words printed in reverse order: MD5[3..0]
      - File timestamps stored as UTC FILETIME (dwLowDateTime dwHighDateTime)
      - Entire payload encrypted with BitRotateEncript(buf, len, 4)

    Also prints the Client MD5 Key (lowercase 32-char hex of UserFileList.dat, matching
    GameEventHandler.cpp / i3MD5::GetMD5String) and checks CoreFileChecker.cpp entries.

.EXAMPLE
    # Generate UserFileList.dat for a Point Blank client directory:
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\generate_userfilelist.ps1 -TargetDir "C:\Games\PointBlank"

.EXAMPLE
    # Patch an existing UserFileList.dat with newly compiled binaries (fast, preserves untouched Pack files):
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\generate_userfilelist.ps1 -TargetDir "C:\Games\PointBlank" -OverlayDir "_ci_artifacts\Client" -PatchExisting

.EXAMPLE
    # Verify an existing UserFileList.dat against files on disk:
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\generate_userfilelist.ps1 -TargetDir "C:\Games\PointBlank" -Verify

.EXAMPLE
    # Generate while skipping unrelated sub-folders (e.g. extra asset sets stored inside the game folder):
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\generate_userfilelist.ps1 -TargetDir "C:\Games\PointBlank" -ExcludeDir "OldAssets","Backup"

.EXAMPLE
    # Dump decrypted contents of UserFileList.dat:
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\generate_userfilelist.ps1 -TargetDir "C:\Games\PointBlank" -Dump
#>
param(
    [string]$TargetDir = '.',
    [string]$OutFile = '',
    [string]$OverlayDir = '',
    [string]$Locale = 'Indonesia',
    [switch]$PatchExisting,
    [switch]$Verify,
    [switch]$VerifyAll,
    [switch]$Dump,
    [string]$DumpOut = '',
    [switch]$IncludeAll,
    [string[]]$ExcludeDir = @(),
    [switch]$QuietMissingCore
)

$ErrorActionPreference = 'Stop'

# Compile a small C# 5-compatible helper once per session (works in both Windows PowerShell 5.1 and PowerShell 7+)
if (-not ('OpenPointBlank.UserFileListCodec' -as [type])) {
    Add-Type -Language CSharp -TypeDefinition @'
using System;
using System.IO;
using System.Security.Cryptography;

namespace OpenPointBlank
{
    public static class UserFileListCodec
    {
        public static void BitRotateEncrypt(byte[] buf, int c)
        {
            if (buf == null || buf.Length == 0) return;
            int len = buf.Length;
            int rc = 8 - c;
            byte start = buf[0];
            for (int i = 0; i < len; i++)
            {
                byte d1 = buf[i];
                byte d2 = (i < len - 1) ? buf[i + 1] : start;
                buf[i] = (byte)(((d1 << c) & 0xFF) | ((d2 >> rc) & 0xFF));
            }
        }

        public static void BitRotateDecrypt(byte[] buf, int c)
        {
            if (buf == null || buf.Length == 0) return;
            int len = buf.Length;
            int rc = 8 - c;
            byte last = buf[len - 1];
            for (int i = len - 1; i >= 0; i--)
            {
                byte d1 = buf[i];
                byte d2 = (i > 0) ? buf[i - 1] : last;
                buf[i] = (byte)(((d1 >> c) & 0xFF) | ((d2 << rc) & 0xFF));
            }
        }

        public static byte[] ComputeFileMd5(string filePath)
        {
            using (var md5 = MD5.Create())
            using (var fs = new FileStream(filePath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite, 65536))
            {
                return md5.ComputeHash(fs);
            }
        }

        public static uint[] Md5BytesToWords(byte[] hash)
        {
            return new uint[]
            {
                BitConverter.ToUInt32(hash, 0),
                BitConverter.ToUInt32(hash, 4),
                BitConverter.ToUInt32(hash, 8),
                BitConverter.ToUInt32(hash, 12)
            };
        }

        public static string BytesToLowerHex(byte[] bytes)
        {
            char[] c = new char[bytes.Length * 2];
            const string hex = "0123456789abcdef";
            for (int i = 0; i < bytes.Length; i++)
            {
                int b = bytes[i];
                c[i * 2] = hex[b >> 4];
                c[i * 2 + 1] = hex[b & 0x0F];
            }
            return new string(c);
        }
    }
}
'@
}

$inv = [System.Globalization.CultureInfo]::InvariantCulture
$targetFull = (Resolve-Path -LiteralPath $TargetDir).Path.TrimEnd('\', '/')
$datPath = if ($OutFile) {
    if ([System.IO.Path]::IsPathRooted($OutFile)) { $OutFile } else { Join-Path $targetFull $OutFile }
} else {
    Join-Path $targetFull 'UserFileList.dat'
}

# Exact CheckingFileNames[] from Client/Source/ClientSource/Source/CoreFileChecker.cpp
# Each item is an array of acceptable candidate paths (primary, optional legacy fallback).
function Get-CoreCheckingFileNames([string]$Loc) {
    $list = New-Object System.Collections.Generic.List[object]
    $list.Add(@('Pack\String.i3Pack'))
    $list.Add(@('Pack\Script.i3Pack'))
    if ($Loc -eq 'Indonesia') {
        $list.Add(@('.\WinLockDll.dll'))
    }
    if ($Loc -eq 'NorthAmerica') {
        $list.Add(@('.\PiercingBlow.exe'))
    } else {
        $list.Add(@('.\PointBlank.exe'))
    }
    $list.Add(@('.\i3SceneDx_DISTRIBUTE.dll', '.\i3SceneDx.dll'))
    $list.Add(@('.\PhysXCore.dll', '.\PhysXCore.2.8.1.dll'))
    return $list
}

function Get-CurrentFileVersionUInt64() {
    $now = Get-Date
    [uint64]$ver =
        ([uint64]$now.Year * [uint64]10000000000) +
        ([uint64]$now.Month * [uint64]100000000) +
        ([uint64]$now.Day * [uint64]1000000) +
        ([uint64]$now.Hour * [uint64]10000) +
        ([uint64]$now.Minute * [uint64]100) +
        ([uint64]$now.Second)
    return $ver
}

function Split-UInt64ToVerPair([uint64]$Val) {
    $b = [System.BitConverter]::GetBytes($Val)
    [uint32]$lo = [System.BitConverter]::ToUInt32($b, 0)
    [uint32]$hi = [System.BitConverter]::ToUInt32($b, 4)
    return @($lo, $hi)
}

function Split-Int64ToFileTimePair([int64]$Val) {
    $b = [System.BitConverter]::GetBytes($Val)
    [uint32]$lo = [System.BitConverter]::ToUInt32($b, 0)
    [uint32]$hi = [System.BitConverter]::ToUInt32($b, 4)
    return @($lo, $hi)
}

function New-FileEntry([System.IO.FileInfo]$Fi, [string]$BaseDir, [uint64]$Version) {
    $rel = $Fi.FullName.Substring($BaseDir.Length).TrimStart('\', '/')
    $rel = $rel.Replace('/', '\')
    $dirPart = [System.IO.Path]::GetDirectoryName($rel)
    if ([string]::IsNullOrEmpty($dirPart)) {
        $fileDir = '.\'
    } else {
        $fileDir = $dirPart.TrimEnd('\') + '\'
    }
    $fileName = $Fi.Name
    $filePath = $fileDir + $fileName

    if ($Fi.Length -gt [uint32]::MaxValue) {
        throw "File exceeds UINT32 size limit (4 GB): $rel"
    }

    $hashBytes = [OpenPointBlank.UserFileListCodec]::ComputeFileMd5($Fi.FullName)
    $md5Words = [OpenPointBlank.UserFileListCodec]::Md5BytesToWords($hashBytes)

    $cPair = Split-Int64ToFileTimePair ($Fi.CreationTimeUtc.ToFileTimeUtc())
    $wPair = Split-Int64ToFileTimePair ($Fi.LastWriteTimeUtc.ToFileTimeUtc())

    $verPair = Split-UInt64ToVerPair $Version

    return [PSCustomObject]@{
        FileName      = $fileName
        FileDir       = $fileDir
        FilePath      = $filePath
        VerHi         = $verPair[1]
        VerLo         = $verPair[0]
        FileSize      = [uint32]$Fi.Length
        MD5_0         = $md5Words[0]
        MD5_1         = $md5Words[1]
        MD5_2         = $md5Words[2]
        MD5_3         = $md5Words[3]
        CTimeLo       = $cPair[0]
        CTimeHi       = $cPair[1]
        WTimeLo       = $wPair[0]
        WTimeHi       = $wPair[1]
        StartCheckOpt = [uint32]11  # CHECK_FLAG_DEFAULT = EXIST(1) | SIZE(2) | LASTWRITETIME(8)
        CmdCheckOpt   = [uint32]15  # CHECK_FLAG_FULL    = EXIST(1) | SIZE(2) | MD5(4) | LASTWRITETIME(8)
    }
}

function Read-UserFileListDat([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "UserFileList file not found: $Path"
    }
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    if ($bytes.Length -lt 5) {
        throw "Invalid UserFileList file (too small: $($bytes.Length) bytes): $Path"
    }
    [OpenPointBlank.UserFileListCodec]::BitRotateDecrypt($bytes, 4)

    $formatVer = [System.BitConverter]::ToInt32($bytes, 0)
    if ($formatVer -lt 1 -or $formatVer -gt 4) {
        throw "Unsupported or corrupted UserFileList format version: $formatVer"
    }

    # Stop at the first null byte after the 4-byte header (matches CFileListLexer::Open)
    $nullIdx = [Array]::IndexOf($bytes, [byte]0, 4)
    $textLen = if ($nullIdx -ge 4) { $nullIdx - 4 } else { $bytes.Length - 4 }
    $text = [System.Text.Encoding]::UTF8.GetString($bytes, 4, $textLen)

    $headerVerHi = [uint32]0
    $headerVerLo = [uint32]0
    $entries = New-Object System.Collections.Generic.List[object]

    $lines = $text -split "`r?`n"
    foreach ($rawLine in $lines) {
        $line = $rawLine.Trim()
        if (-not $line) { continue }

        if ($line -match '^\*Header\s+(\d+)\s+(\d+)$') {
            $headerVerHi = [uint32]$Matches[1]
            $headerVerLo = [uint32]$Matches[2]
            continue
        }

        if ($line -match '^\*FileInfo\s+"([^"]*)"\s+"([^"]*)"\s+(.*)$') {
            $fName = $Matches[1]
            $fDir = $Matches[2]
            $nums = ($Matches[3].Trim() -split '\s+')
            if ($nums.Count -lt 7) {
                throw "Malformed *FileInfo line in ${Path}: $line"
            }

            $cLo = [uint32]0; $cHi = [uint32]0
            $wLo = [uint32]0; $wHi = [uint32]0
            $sOpt = [uint32]11; $cOpt = [uint32]15

            if ($formatVer -ge 2 -and $nums.Count -ge 11) {
                $cLo = [uint32]$nums[7]
                $cHi = [uint32]$nums[8]
                $wLo = [uint32]$nums[9]
                $wHi = [uint32]$nums[10]
            }
            if ($formatVer -ge 3 -and $nums.Count -ge 12) {
                $sOpt = [uint32]$nums[11]
            }
            if ($formatVer -ge 4 -and $nums.Count -ge 13) {
                $cOpt = [uint32]$nums[12]
            }

            $entries.Add([PSCustomObject]@{
                FileName      = $fName
                FileDir       = $fDir
                FilePath      = ($fDir + $fName)
                VerHi         = [uint32]$nums[0]
                VerLo         = [uint32]$nums[1]
                FileSize      = [uint32]$nums[2]
                MD5_3         = [uint32]$nums[3]
                MD5_2         = [uint32]$nums[4]
                MD5_1         = [uint32]$nums[5]
                MD5_0         = [uint32]$nums[6]
                CTimeLo       = $cLo
                CTimeHi       = $cHi
                WTimeLo       = $wLo
                WTimeHi       = $wHi
                StartCheckOpt = $sOpt
                CmdCheckOpt   = $cOpt
            })
        }
    }

    return [PSCustomObject]@{
        FormatVer   = $formatVer
        HeaderVerHi = $headerVerHi
        HeaderVerLo = $headerVerLo
        RawText     = $text
        Entries     = $entries
    }
}

function Write-UserFileListDat([string]$Path, [uint32]$HeaderVerHi, [uint32]$HeaderVerLo, [System.Collections.Generic.List[object]]$Entries) {
    # Sort ascending by ordinal FilePath (matches CFileList::SortFileInfoList / CString::operator<)
    $sorted = [System.Linq.Enumerable]::OrderBy(
        [object[]]$Entries.ToArray(),
        [Func[object, string]]{ param($e) $e.FilePath },
        [System.StringComparer]::Ordinal
    )

    $sb = New-Object System.Text.StringBuilder(65536)
    [void]$sb.AppendFormat($inv, "*Header`t{0} {1}`n", $HeaderVerHi, $HeaderVerLo)
    foreach ($e in $sorted) {
        [void]$sb.AppendFormat(
            $inv,
            "*FileInfo`t`"{0}`"`t`"{1}`"`t{2} {3}`t{4}`t{5} {6} {7} {8}`t{9} {10}`t{11} {12}`t{13}`t{14}`n",
            $e.FileName,
            $e.FileDir,
            $e.VerHi, $e.VerLo,
            $e.FileSize,
            $e.MD5_3, $e.MD5_2, $e.MD5_1, $e.MD5_0,
            $e.CTimeLo, $e.CTimeHi,
            $e.WTimeLo, $e.WTimeHi,
            $e.StartCheckOpt, $e.CmdCheckOpt
        )
    }

    $textBytes = [System.Text.Encoding]::UTF8.GetBytes($sb.ToString())
    $totalSize = 4 + $textBytes.Length + 1
    $payload = New-Object byte[] $totalSize

    # Format version 4 (LAST_VER) in little-endian int32
    $verBytes = [System.BitConverter]::GetBytes([int32]4)
    [Array]::Copy($verBytes, 0, $payload, 0, 4)
    [Array]::Copy($textBytes, 0, $payload, 4, $textBytes.Length)
    $payload[$totalSize - 1] = 0  # trailing null terminator required by CFileListLexer::Open

    [OpenPointBlank.UserFileListCodec]::BitRotateEncrypt($payload, 4)

    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    [System.IO.File]::WriteAllBytes($Path, $payload)

    $datMd5Bytes = [OpenPointBlank.UserFileListCodec]::ComputeFileMd5($Path)
    return [OpenPointBlank.UserFileListCodec]::BytesToLowerHex($datMd5Bytes)
}

function Test-ShouldExcludeFile([System.IO.FileInfo]$Fi, [string]$BaseDir, [string]$OutFilePath) {
    if ($Fi.FullName.Equals($OutFilePath, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $true
    }
    if ($ExcludeDir.Count -gt 0) {
        $relUser = $Fi.FullName.Substring($BaseDir.Length).TrimStart('\', '/')
        $segUser = $relUser -split '[\\/]'
        for ($j = 0; $j -lt ($segUser.Length - 1); $j++) {
            foreach ($ed in $ExcludeDir) {
                if ($segUser[$j].Equals($ed, [System.StringComparison]::OrdinalIgnoreCase)) {
                    return $true
                }
            }
        }
    }
    if ($IncludeAll) {
        return $false
    }

    $excludedFileNames = @(
        'UserFileList.dat',
        'FileList.dat',
        'UserFileList.txt',
        'FileList.txt',
        'Generate_UserFileList.bat',
        'generate_userfilelist.ps1',
        'README_CLIENT.txt',
        'PBConfig.ini',
        'BC.log',
        'desktop.ini',
        'Thumbs.db'
    )
    if ($excludedFileNames -contains $Fi.Name) {
        return $true
    }

    $excludedExts = @('.log', '.dmp', '.pdb', '.ilk', '.tmp', '.bak', '.old')
    if ($excludedExts -contains $Fi.Extension.ToLowerInvariant()) {
        return $true
    }

    $rel = $Fi.FullName.Substring($BaseDir.Length).TrimStart('\', '/')
    $segments = $rel -split '[\\/]'
    $excludedDirs = @('.git', 'ScreenShot', 'Logs', 'Log')
    for ($i = 0; $i -lt ($segments.Length - 1); $i++) {
        if ($excludedDirs -contains $segments[$i]) {
            return $true
        }
    }

    return $false
}

function Invoke-CorePreflightCheck([System.Collections.Generic.List[object]]$Entries, [string]$Loc, [switch]$CheckDisk) {
    $map = @{}
    foreach ($e in $Entries) {
        $map[$e.FilePath.ToLowerInvariant()] = $e
    }

    $coreFiles = Get-CoreCheckingFileNames $Loc
    $missing = New-Object System.Collections.Generic.List[string]
    $mismatch = New-Object System.Collections.Generic.List[string]

    foreach ($candidates in $coreFiles) {
        $matchedName = $null
        $matchedEntry = $null
        foreach ($cand in $candidates) {
            $key = $cand.ToLowerInvariant()
            if ($map.ContainsKey($key)) {
                $matchedName = $cand
                $matchedEntry = $map[$key]
                break
            }
        }
        if ($null -eq $matchedEntry) {
            $missing.Add(($candidates -join ' (or ')) + $(if ($candidates.Count -gt 1) { ')' } else { '' })
            continue
        }
        if ($CheckDisk) {
            $cf = $matchedName
            $entry = $matchedEntry
            $relOnDisk = $cf.TrimStart('.').TrimStart('\', '/')
            $fullDisk = Join-Path $targetFull $relOnDisk
            if (-not (Test-Path -LiteralPath $fullDisk -PathType Leaf)) {
                $mismatch.Add("$cf (missing on disk)")
                continue
            }
            $fi = Get-Item -LiteralPath $fullDisk
            if ([uint32]$fi.Length -ne $entry.FileSize) {
                $mismatch.Add("$cf (size mismatch: disk=$($fi.Length), list=$($entry.FileSize))")
                continue
            }
            $hash = [OpenPointBlank.UserFileListCodec]::ComputeFileMd5($fullDisk)
            $words = [OpenPointBlank.UserFileListCodec]::Md5BytesToWords($hash)
            if ($words[0] -ne $entry.MD5_0 -or $words[1] -ne $entry.MD5_1 -or $words[2] -ne $entry.MD5_2 -or $words[3] -ne $entry.MD5_3) {
                $mismatch.Add("$cf (MD5 mismatch)")
            }
        }
    }

    return [PSCustomObject]@{
        Total    = $coreFiles.Count
        Missing  = $missing
        Mismatch = $mismatch
    }
}

# ============================================================================
# Mode 1: Dump
# ============================================================================
if ($Dump) {
    $parsed = Read-UserFileListDat $datPath
    if ($DumpOut) {
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($DumpOut, $parsed.RawText, $utf8NoBom)
        Write-Host "Dumped Format v$($parsed.FormatVer) ($($parsed.Entries.Count) entries) to: $DumpOut"
    } else {
        Write-Host "# File: $datPath (Format v$($parsed.FormatVer), Entries: $($parsed.Entries.Count))"
        Write-Output $parsed.RawText
    }
    exit 0
}

# ============================================================================
# Mode 2: Verify / VerifyAll
# ============================================================================
if ($Verify -or $VerifyAll) {
    $parsed = Read-UserFileListDat $datPath
    $datMd5 = [OpenPointBlank.UserFileListCodec]::BytesToLowerHex(
        [OpenPointBlank.UserFileListCodec]::ComputeFileMd5($datPath)
    )
    Write-Host "Loaded: $datPath (Format v$($parsed.FormatVer), $($parsed.Entries.Count) entries)"
    Write-Host "Client MD5 Key (UserFileList.dat): $datMd5"

    $coreRes = Invoke-CorePreflightCheck -Entries $parsed.Entries -Loc $Locale -CheckDisk
    $failed = 0
    if ($coreRes.Missing.Count -gt 0) {
        Write-Host "[FAIL] CoreFileChecker entries missing from UserFileList.dat ($($coreRes.Missing.Count)/$($coreRes.Total)):" -ForegroundColor Red
        foreach ($m in $coreRes.Missing) { Write-Host "  - $m" -ForegroundColor Red }
        $failed += $coreRes.Missing.Count
    }
    if ($coreRes.Mismatch.Count -gt 0) {
        Write-Host "[FAIL] CoreFileChecker disk mismatches:" -ForegroundColor Red
        foreach ($m in $coreRes.Mismatch) { Write-Host "  - $m" -ForegroundColor Red }
        $failed += $coreRes.Mismatch.Count
    }
    if ($coreRes.Missing.Count -eq 0 -and $coreRes.Mismatch.Count -eq 0) {
        Write-Host "[OK] All $($coreRes.Total) CoreFileChecker entries ($Locale) match disk (exist + size + MD5)." -ForegroundColor Green
    }

    if ($VerifyAll) {
        $checked = 0
        foreach ($e in $parsed.Entries) {
            $rel = $e.FilePath
            if ($rel.StartsWith('.\') -or $rel.StartsWith('./')) { $rel = $rel.Substring(2) }
            $full = Join-Path $targetFull $rel
            $checked++
            if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
                Write-Host "[FAIL] Missing on disk: $($e.FilePath)" -ForegroundColor Red
                $failed++
                continue
            }
            $fi = Get-Item -LiteralPath $full
            if ([uint32]$fi.Length -ne $e.FileSize) {
                Write-Host "[FAIL] Size mismatch: $($e.FilePath) (disk=$($fi.Length), list=$($e.FileSize))" -ForegroundColor Red
                $failed++
                continue
            }
            $hash = [OpenPointBlank.UserFileListCodec]::ComputeFileMd5($full)
            $words = [OpenPointBlank.UserFileListCodec]::Md5BytesToWords($hash)
            if ($words[0] -ne $e.MD5_0 -or $words[1] -ne $e.MD5_1 -or $words[2] -ne $e.MD5_2 -or $words[3] -ne $e.MD5_3) {
                Write-Host "[FAIL] MD5 mismatch: $($e.FilePath)" -ForegroundColor Red
                $failed++
            }
        }
        Write-Host "Full verification checked $checked file(s); failures: $failed."
    }

    if ($failed -gt 0) { exit 1 }
    exit 0
}

# ============================================================================
# Mode 3: PatchExisting or Full Generate
# ============================================================================
$verU64 = Get-CurrentFileVersionUInt64
$verPair = Split-UInt64ToVerPair $verU64
$entries = New-Object System.Collections.Generic.List[object]

if ($PatchExisting -and (Test-Path -LiteralPath $datPath -PathType Leaf)) {
    Write-Host "Patching existing UserFileList.dat: $datPath"
    $existing = Read-UserFileListDat $datPath
    $entryMap = New-Object 'System.Collections.Generic.Dictionary[string, object]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($e in $existing.Entries) {
        $entryMap[$e.FilePath] = $e
    }

    $scanRoot = if ($OverlayDir) { (Resolve-Path -LiteralPath $OverlayDir).Path.TrimEnd('\', '/') } else { $targetFull }
    $filesToPatch = Get-ChildItem -LiteralPath $scanRoot -Recurse -File
    $updatedCount = 0
    $addedCount = 0

    foreach ($fi in $filesToPatch) {
        if (Test-ShouldExcludeFile -Fi $fi -BaseDir $scanRoot -OutFilePath $datPath) { continue }
        # When OverlayDir is specified, hash the file from TargetDir if present, else from OverlayDir
        $rel = $fi.FullName.Substring($scanRoot.Length).TrimStart('\', '/')
        $targetFile = Join-Path $targetFull $rel
        $hashSource = if (Test-Path -LiteralPath $targetFile -PathType Leaf) { Get-Item -LiteralPath $targetFile } else { $fi }
        $baseForRel = if ($hashSource.FullName.StartsWith($targetFull, [System.StringComparison]::OrdinalIgnoreCase)) { $targetFull } else { $scanRoot }

        $newEntry = New-FileEntry -Fi $hashSource -BaseDir $baseForRel -Version $verU64
        if ($entryMap.ContainsKey($newEntry.FilePath)) {
            $updatedCount++
        } else {
            $addedCount++
        }
        $entryMap[$newEntry.FilePath] = $newEntry
    }

    foreach ($v in $entryMap.Values) {
        $entries.Add($v)
    }
    Write-Host "Patched $updatedCount existing entry(s), added $addedCount new entry(s), total: $($entries.Count)."
} else {
    Write-Host "Scanning directory: $targetFull"
    $allFiles = Get-ChildItem -LiteralPath $targetFull -Recurse -File
    $count = 0
    foreach ($fi in $allFiles) {
        if (Test-ShouldExcludeFile -Fi $fi -BaseDir $targetFull -OutFilePath $datPath) { continue }
        $entries.Add((New-FileEntry -Fi $fi -BaseDir $targetFull -Version $verU64))
        $count++
    }
    Write-Host "Hashed $count file(s)."
}

$clientMd5Key = Write-UserFileListDat -Path $datPath -HeaderVerHi $verPair[1] -HeaderVerLo $verPair[0] -Entries $entries
$datSize = (Get-Item -LiteralPath $datPath).Length

Write-Host ""
Write-Host "Generated: $datPath ($datSize bytes, Format v4, $($entries.Count) entries)" -ForegroundColor Cyan
Write-Host "Client MD5 Key (UserFileList.dat): $clientMd5Key" -ForegroundColor Yellow

# Preflight check against CoreFileChecker.cpp (CheckingFileNames[])
$coreRes = Invoke-CorePreflightCheck -Entries $entries -Loc $Locale
if ($coreRes.Missing.Count -eq 0) {
    Write-Host "[OK] All $($coreRes.Total) CoreFileChecker entries ($Locale) are present in UserFileList.dat." -ForegroundColor Green
} elseif (-not $QuietMissingCore) {
    Write-Host ""
    Write-Host "[WARN] $($coreRes.Missing.Count)/$($coreRes.Total) file(s) required by CoreFileChecker.cpp ($Locale) were NOT found in '$targetFull':" -ForegroundColor Yellow
    foreach ($m in $coreRes.Missing) {
        Write-Host "  - $m" -ForegroundColor Yellow
    }
    Write-Host "  Note: PointBlank.exe (Distribute_Indonesia with CHECK_CORE_FILE_MD5) will exit with '=1 : -4' (NOT_FOUND_INLIST)" -ForegroundColor DarkYellow
    Write-Host "        if any of these files are missing from your game directory and UserFileList.dat." -ForegroundColor DarkYellow
    Write-Host "        Run this tool inside your full Point Blank client folder (containing Pack\String.i3Pack, Pack\Script.i3Pack, etc.)." -ForegroundColor DarkYellow
}
