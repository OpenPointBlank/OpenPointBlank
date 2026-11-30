<#
.SYNOPSIS
    Packages compiled Release Server binaries, required DLLs, default localhost
    configurations, SQL scripts (if present), and zero-effort service launchers
    matching the Server/DevBin layout.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\package_server_release.ps1 -OutDir _ci_artifacts\Server
#>
param(
    [string]$OutDir = '_ci_artifacts\Server',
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
$utf16Le   = New-Object System.Text.UnicodeEncoding($false, $true) # Required by Windows OLE DB .udl

function Write-TextFile([string]$relPath, [string]$content, [System.Text.Encoding]$enc = $utf8NoBom) {
    $full = Join-Path $outPath $relPath
    $dir = Split-Path -Parent $full
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $crlf = ($content -replace "`r?`n", "`r`n")
    [System.IO.File]::WriteAllText($full, $crlf, $enc)
}

function Copy-Required([string]$srcRel, [string]$dstRelDir) {
    $src = Join-Path $repoRoot $srcRel
    if (-not (Test-Path -LiteralPath $src -PathType Leaf)) {
        throw "Required build output not found: $srcRel"
    }
    $dstDir = Join-Path $outPath $dstRelDir
    if (-not (Test-Path -LiteralPath $dstDir)) { New-Item -ItemType Directory -Path $dstDir -Force | Out-Null }
    Copy-Item -LiteralPath $src -Destination $dstDir -Force
}

# 1. Create folder structure (mirrors Server\DevBin)
$folders = @(
    'Control', 'ZLog', 'SIA', 'SIA\services', 'Trans', 'Trans\Capsule',
    'Clan', 'Messenger', 'Cast', 'Game', 'Game1', 'Dedi', 'ControlTool', 'Admin',
    'Logs\Control', 'Logs\ServerLog', 'Logs\Hack', 'Logs\ZLog', 'Logs\SIA',
    'Logs\Trans', 'Logs\Clan', 'Logs\Messenger', 'Logs\Cast',
    'Logs\Game', 'Logs\Game1', 'Logs\Dedi'
)
foreach ($d in $folders) {
    New-Item -ItemType Directory -Path (Join-Path $outPath $d) -Force | Out-Null
}

# 2. Copy compiled Release executables and their required runtime DLLs
$i3_32 = 'Server\i3Server\lib\ReleaseDLL\i3Server_32bit.dll'
$i3_64 = 'Server\i3Server\lib\ReleaseDLL\i3Server_64bit.dll'
$s2mo  = 'Server\Source\S2MO\S2MO\Release\S2MO_32bit.dll'

$serviceMap = @(
    @{ Dir = 'Control';     Exe = 'Server\Source\Control\Control\Release\PBControls.exe';             Dlls = @($i3_32, $s2mo) },
    @{ Dir = 'ZLog';        Exe = 'Server\Source\ZLog\ZLog\Release\PBZLogs.exe';                      Dlls = @($i3_32) },
    @{ Dir = 'SIA';         Exe = 'Server\Source\ShopInvenAgent\SIA\Release\PBSIAs.exe';              Dlls = @($i3_32, $s2mo) },
    @{ Dir = 'Trans';       Exe = 'Server\Source\Trans\Trans\Release\PBTranss.exe';                   Dlls = @($i3_64) },
    @{ Dir = 'Clan';        Exe = 'Server\Source\Clan\Clan\Release\PBClans.exe';                      Dlls = @($i3_32) },
    @{ Dir = 'Messenger';   Exe = 'Server\Source\Messenger\Messenger\Release\PBMessengers.exe';       Dlls = @($i3_32) },
    @{ Dir = 'Cast';        Exe = 'Server\Source\Cast\Cast\Release\PBCast.exe';                       Dlls = @($i3_32) },
    @{ Dir = 'Game';        Exe = 'Server\Source\Game\Game\Release\PBGames.exe';                      Dlls = @($i3_32, $s2mo) },
    @{ Dir = 'Game1';       Exe = 'Server\Source\Game\Game\Release\PBGames.exe';                      Dlls = @($i3_32, $s2mo) },
    @{ Dir = 'ControlTool'; Exe = 'Server\Source\ControlTool\ControlTool\Release\ControlTool.exe';    Dlls = @($i3_32, $s2mo) },
    @{ Dir = 'Admin';       Exe = 'Server\Source\Admin\Release\ServiceAppController.exe';             Dlls = @($i3_32) }
)

foreach ($svc in $serviceMap) {
    Copy-Required $svc.Exe $svc.Dir
    foreach ($dll in $svc.Dlls) {
        Copy-Required $dll $svc.Dir
    }
}

# Optional DediServer (PBDedis.exe) when built with PhysX 2.8.4 SDK
$dediExeRel = 'Server\Source\Dedication\Dedi\Release\PBDedis.exe'
$hasDedi = Test-Path -LiteralPath (Join-Path $repoRoot $dediExeRel) -PathType Leaf
if ($hasDedi) {
    Copy-Required $dediExeRel 'Dedi'
    Copy-Required $i3_32 'Dedi'
    Copy-Required $s2mo 'Dedi'
    $rtPath = if ([System.IO.Path]::IsPathRooted($RuntimeDllDir)) { $RuntimeDllDir } else { Join-Path $repoRoot $RuntimeDllDir }
    if (Test-Path -LiteralPath $rtPath) {
        foreach ($dllName in @('PhysXCore.dll', 'PhysXLoader.dll', 'PhysXCooking.dll', 'PhysXDevice.dll', 'NxCharacter.dll', 'cudart32_30_9.dll')) {
            $srcDll = Join-Path $rtPath $dllName
            if (Test-Path -LiteralPath $srcDll -PathType Leaf) {
                Copy-Item -LiteralPath $srcDll -Destination (Join-Path $outPath 'Dedi') -Force
            }
        }
    }
}

# 3. Copy tracked XML runtime files for SIA and Trans
Copy-Required 'Server\Source\ShopInvenAgent\SIA\KeyWordId.xml' 'SIA'
Copy-Required 'Server\Source\Trans\Trans\KeyWordId.xml' 'Trans'
$siaServicesSrc = Join-Path $repoRoot 'Server\Source\ShopInvenAgent\SIA\services'
if (Test-Path -LiteralPath $siaServicesSrc) {
    Get-ChildItem -LiteralPath $siaServicesSrc -Filter '*.xml' -File | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $outPath 'SIA\services') -Force
    }
}

# Copy SQL DataBase scripts if present in repo
$dbSrc = Join-Path $repoRoot 'Server\Source\DataBase'
if (Test-Path -LiteralPath $dbSrc) {
    Copy-Item -LiteralPath $dbSrc -Destination (Join-Path $outPath 'DataBase') -Recurse -Force
}

# 4. Generate default portable localhost configs ({{SERVER_ROOT}} is auto-replaced on first launch)
Write-TextFile 'Control\Config.ini' @'
[Common]
IP = "0.0.0.0"
Port = 39120
UpdateTime = 5
WebAdminPort = 39020
LogFilePath = "{{SERVER_ROOT}}Logs\\Control"
ServerLogFilePach = "{{SERVER_ROOT}}Logs\\ServerLog"
HackLogFilePath = "{{SERVER_ROOT}}Logs\\Hack"

[MD5_KEY]
KEY = "00000000000000000000000000000000"

[CommonServerList]
SIA = "127.0.0.1"
TRANS = "127.0.0.1"
CLAN = "127.0.0.1"
MESSENGER = "127.0.0.1"
ZLOG = "127.0.0.1"

[GameServerList]
Count = 2
0IP = "127.0.0.1"
0GROUP = 0
0USG = 0
1IP = "127.0.0.2"
1GROUP = 0
1USG = 0

[CastServerList]
Count = 1
0IP = "127.0.0.1"

[BattleServerList]
RoomCount = 100
Count = 1
0IP = "127.0.0.1"
0GROUP = 0

[Hack]
USG = 0

[KnockServerAddress]
active = 0
'@

Write-TextFile 'Control\LoadOptionDataBase.udl' @'
[oledb]
; Everything after this line is an OLE DB initstring
Provider=SQLOLEDB.1;Password=YOUR_SQL_PASSWORD;Persist Security Info=True;User ID=sa;Initial Catalog=PBOption;Data Source=127.0.0.1
'@ $utf16Le

Write-TextFile 'Cast\Config.ini' @'
[Default]
Ip = "0.0.0.0"
Port = 39185
IOCPCount = 4
LogFilePath = "{{SERVER_ROOT}}Logs\\Cast"

[Control]
ControlServerIp = "127.0.0.1"
ControlServerPort = 39120
'@

Write-TextFile 'Trans\Config.ini' @'
[Default]
Ip = "0.0.0.0"
Port = 39160
LogFilePath = "{{SERVER_ROOT}}Logs\\Trans"
PCCafeActive = 0
IOCPCount = 8

[Control]
ControlServerIp = "127.0.0.1"
ControlServerPort = 39120

[SIA]
SIAActive = 1

[LogD]
LogDActive = 1
ZLogBackupKeep = 7

[Dev]
UC = 100
'@

Write-TextFile 'Trans\GeoIPCountryWhois.csv' @'
"0.0.0.0","255.255.255.255","0","4294967295","ID","Indonesia"
'@

Write-TextFile 'Trans\Capsule\Capsule_00.ini' @'
[Info]
ItemID = 1300001
Count = 1
Prob_Max = 100
Prob_00 = 100
CP_00_Count = 1
CP_00_Jackpot = 0
CP_00_00_Item = 1301001
CP_00_00_Arg = 1
'@

$siaConfig = @'
[Default]
NET_IP = "127.0.0.1"
NET_PORT = 39150
TRANS_IP = "127.0.0.1"
LogFilePath = "{{SERVER_ROOT}}Logs\\SIA"

[Link]
LoginThreadCount = 2
LoginBufferCount = 100
LoginMethod = 1
BillingThreadCount = 2
BillingBufferCount = 100
BillingMethod = 1
PCCafeThreadCount = 1
PCCafeBufferCount = 100
PCCafeMethod = 0

[Control]
IP = "127.0.0.1"
PORT = 39120
'@
Write-TextFile 'SIA\Config.ini' $siaConfig
Write-TextFile 'SIA\SIAConfig.ini' $siaConfig

Write-TextFile 'Clan\Config.ini' @'
[Default]
Ip = "0.0.0.0"
Port = 39170
LogFilePath = "{{SERVER_ROOT}}Logs\\Clan"

[Control]
ControlServerIp = "127.0.0.1"
ControlServerPort = 39120
'@

Write-TextFile 'Messenger\Config.ini' @'
[Default]
Ip = "0.0.0.0"
Port = 39220
LogFilePath = "{{SERVER_ROOT}}Logs\\Messenger"
ErrorLogFilePath = "{{SERVER_ROOT}}Logs\\Messenger"

[Control]
ControlServerIp = "127.0.0.1"
ControlServerPort = 39120

[Dev]
UC = 100
'@

Write-TextFile 'Game\Config.ini' @'
[Common]
Gateway = 1
UdpClientPort = 29890
GameGuard = 0
AbusingCheck = 0
LoginCheck = 3
LogFilePath = "{{SERVER_ROOT}}Logs\\Game"

[Control]
ControlServerIp = "127.0.0.1"
ControlServerPort = 39120

[Address]
Count = 1
Ip0 = "127.0.0.1"
ProxyIp0 = "127.0.0.1"
Port0 = 39190
TimeOut0 = 5

[Clan]
ClanActive = 1

[Messenger]
MessengerActive = 1

[LogD]
LogDActive = 1
ZLogBackupKeep = 7
ZLogWrite = 0

[Notice]
NormalText = "OpenPointBlank Localhost Server"
EmergencyText = ""

[OPTION]
MacAddressCheck = 0
HackKickType = 0
'@

Write-TextFile 'Game1\Config.ini' @'
[Common]
Gateway = 0
UdpClientPort = 29891
GameGuard = 0
AbusingCheck = 0
LoginCheck = 3
LogFilePath = "{{SERVER_ROOT}}Logs\\Game1"

[Control]
ControlServerIp = "127.0.0.1"
ControlServerPort = 39120

[Address]
Count = 1
Ip0 = "127.0.0.2"
ProxyIp0 = "127.0.0.2"
Port0 = 39190
TimeOut0 = 5

[Clan]
ClanActive = 1

[Messenger]
MessengerActive = 1

[LogD]
LogDActive = 1
ZLogBackupKeep = 7
ZLogWrite = 0

[Notice]
NormalText = "OpenPointBlank Localhost Server #1"
EmergencyText = ""

[OPTION]
MacAddressCheck = 0
HackKickType = 0
'@

$zlogConfig = @'
[Default]
NET_IP = "0.0.0.0"
NET_PORT = 39140
WriteDB_Thread_Count = 4
LogFilePath = "{{SERVER_ROOT}}Logs\\ZLog"

[Control]
Control_IP = "127.0.0.1"
Control_PORT = 39120
'@
Write-TextFile 'ZLog\Config.ini' $zlogConfig
Write-TextFile 'ZLog\ZLogConfig.ini' $zlogConfig

Write-TextFile 'Dedi\Config.ini' @'
[Default]
LogFilePath = "{{SERVER_ROOT}}Logs\\Dedi"
UdpIp = "127.0.0.1"
UdpIpActive = "127.0.0.1"
UpdateTime = 61
LogLevel = 0
RoomCount = 100
IoThreadCount = 4
TaskThreadCount = 4

[Control]
ControlServerIp = "127.0.0.1"
ControlServerPort = 39120

[HackCheck]
TRANS_METHOD = 1

[Raycast]
PhysicsActive = 0
PhysicsUpdateTime = 16
PhysicsEpsilonTime = 2
RayCount = 5
BothDirection = 1

[Debug]
RelayMode = 1
'@

if ($hasDedi) {
    Write-TextFile 'Dedi\README_DEDI.txt' @'
DediServer (PBDedis.exe) and its PhysX 2.8.4 runtime DLLs are included in this package.
Config.ini is pre-configured for localhost with RelayMode = 1.
Setup_And_Start_Services.bat will automatically register and start PBDedis.exe.
'@
} else {
    Write-TextFile 'Dedi\README_DEDI.txt' @'
DediServer (PBDedis.exe) was skipped in this build because PB_SDK_TOKEN was not configured.

To enable battle relay/dedicated server locally:
1. Build Server/Source/Dedication/Dedi/DediServer.vcxproj with PhysX 2.8.4 installed.
2. Copy PBDedis.exe, i3Server_32bit.dll, S2MO_32bit.dll, and
   PhysXCore.dll / PhysXLoader.dll / PhysXCooking.dll / PhysXDevice.dll / cudart32_30_9.dll into this folder.
3. Config.ini is already pre-configured for localhost with RelayMode = 1.
'@
}

# 5. Generate zero-effort launcher and cleanup scripts
Write-TextFile 'Setup_And_Start_Services.bat' @'
@echo off
setlocal
cd /d "%~dp0"

:: Verify Administrator privileges (required to register/start Windows Services)
net session >nul 2>&1
if not %errorlevel%==0 (
    echo [ERROR] Please right-click Setup_And_Start_Services.bat and choose "Run as administrator".
    pause
    exit /b 1
)

echo === [0/7] Configuring local LogFilePath to "%~dp0" ===
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$root = ('%~dp0').Replace('\', '\\'); Get-ChildItem -Path '%~dp0' -Recurse -Filter '*.ini' -File | ForEach-Object { $t = [System.IO.File]::ReadAllText($_.FullName); if ($t.Contains('{{SERVER_ROOT}}')) { [System.IO.File]::WriteAllText($_.FullName, $t.Replace('{{SERVER_ROOT}}', $root), (New-Object System.Text.UTF8Encoding($false))) } }"

echo.
echo === Installing OpenPointBlank Windows Services ===
"%~dp0Control\PBControls.exe" -i
"%~dp0ZLog\PBZLogs.exe" -i
"%~dp0SIA\PBSIAs.exe" -i
"%~dp0Trans\PBTranss.exe" -i
"%~dp0Clan\PBClans.exe" -i
"%~dp0Messenger\PBMessengers.exe" -i
"%~dp0Cast\PBCast.exe" -i
"%~dp0Game\PBGames.exe" -i
sc query _PBGameServer1Service >nul 2>&1 || sc create _PBGameServer1Service binPath= "\"%~dp0Game1\PBGames.exe\"" start= demand >nul
if exist "%~dp0Dedi\PBDedis.exe" "%~dp0Dedi\PBDedis.exe" -i

echo.
echo [1/6] Starting ControlServer (39120)...
"%~dp0Control\PBControls.exe" -s
call :WaitPort 39120 30

echo [2/6] Starting ZLogServer (39140) and SIAServer (39150)...
"%~dp0ZLog\PBZLogs.exe" -s
"%~dp0SIA\PBSIAs.exe" -s
call :WaitPort 39140 30
call :WaitPort 39150 30

echo [3/6] Starting TransServer (39160)...
"%~dp0Trans\PBTranss.exe" -s
call :WaitPort 39160 30

echo [4/6] Starting Clan (39170), Messenger (39220), and Cast (39185)...
"%~dp0Clan\PBClans.exe" -s
"%~dp0Messenger\PBMessengers.exe" -s
"%~dp0Cast\PBCast.exe" -s
call :WaitPort 39170 30
call :WaitPort 39220 30
call :WaitPort 39185 30
ping -n 3 127.0.0.1 >nul

echo [5/6] Starting GameServer Gateway (127.0.0.1:39190)...
"%~dp0Game\PBGames.exe" -s
call :WaitAddr 127.0.0.1:39190 30

echo [6/6] Starting GameServer #1 (127.0.0.2:39190)...
sc start _PBGameServer1Service >nul 2>&1
call :WaitAddr 127.0.0.2:39190 30

if exist "%~dp0Dedi\PBDedis.exe" (
    echo [7/7] Starting DediServer...
    "%~dp0Dedi\PBDedis.exe" -s
)

echo.
echo === Listening OpenPointBlank Ports ===
netstat -ano | findstr /C:":39" | findstr /C:"LISTENING"
echo.
echo All services started! Check Logs\ if any port timed out.
echo Note: See Dedi\README_DEDI.txt if you also want to run DediServer locally.
pause
goto :eof

:WaitPort
set "PORT=%~1"
set "MAXWAIT=%~2"
set /a COUNT=0
:WaitLoop
netstat -ano | findstr /C:":%PORT% " | findstr /C:"LISTENING" >nul 2>&1
if %errorlevel%==0 (
    echo     [OK] Port %PORT% is LISTENING.
    goto :eof
)
set /a COUNT+=1
if %COUNT% GEQ %MAXWAIT% (
    echo     [WARN] Timed out waiting for port %PORT% after %MAXWAIT%s!
    goto :eof
)
ping -n 2 127.0.0.1 >nul
goto WaitLoop

:WaitAddr
set "ADDR=%~1"
set "MAXWAIT=%~2"
set /a COUNT=0
:WaitAddrLoop
netstat -ano | findstr /C:"%ADDR% " | findstr /C:"LISTENING" >nul 2>&1
if %errorlevel%==0 (
    echo     [OK] %ADDR% is LISTENING.
    goto :eof
)
set /a COUNT+=1
if %COUNT% GEQ %MAXWAIT% (
    echo     [WARN] Timed out waiting for %ADDR% after %MAXWAIT%s!
    goto :eof
)
ping -n 2 127.0.0.1 >nul
goto WaitAddrLoop
'@

Write-TextFile 'Stop_And_Uninstall_Services.bat' @'
@echo off
setlocal
cd /d "%~dp0"

net session >nul 2>&1
if not %errorlevel%==0 (
    echo [ERROR] Please right-click Stop_And_Uninstall_Services.bat and choose "Run as administrator".
    pause
    exit /b 1
)

echo Stopping OpenPointBlank Windows Services...
if exist "%~dp0Dedi\PBDedis.exe" "%~dp0Dedi\PBDedis.exe" -e
sc stop _PBGameServer1Service >nul 2>&1
"%~dp0Game\PBGames.exe" -e
"%~dp0Cast\PBCast.exe" -e
"%~dp0Messenger\PBMessengers.exe" -e
"%~dp0Clan\PBClans.exe" -e
"%~dp0Trans\PBTranss.exe" -e
"%~dp0SIA\PBSIAs.exe" -e
"%~dp0ZLog\PBZLogs.exe" -e
"%~dp0Control\PBControls.exe" -e
ping -n 3 127.0.0.1 >nul

echo Uninstalling OpenPointBlank Windows Services...
if exist "%~dp0Dedi\PBDedis.exe" "%~dp0Dedi\PBDedis.exe" -u
sc delete _PBGameServer1Service >nul 2>&1
"%~dp0Game\PBGames.exe" -u
"%~dp0Cast\PBCast.exe" -u
"%~dp0Messenger\PBMessengers.exe" -u
"%~dp0Clan\PBClans.exe" -u
"%~dp0Trans\PBTranss.exe" -u
"%~dp0SIA\PBSIAs.exe" -u
"%~dp0ZLog\PBZLogs.exe" -u
"%~dp0Control\PBControls.exe" -u

echo Done! All OpenPointBlank services stopped and removed.
pause
'@

Write-TextFile 'README_QUICKSTART.txt' @'
OpenPointBlank - Localhost Server Quickstart
============================================

All services in this release are pre-configured for localhost (127.0.0.1 / 127.0.0.2)
with static Release runtime binaries (no Visual Studio installation required).

3-Step Setup:
1. Database (Microsoft SQL Server):
   - Run the SQL scripts in the DataBase\ folder (or Server/Source/DataBase/ from the repo)
     to create PBOption, PBUser, ShopInventoryAgent, PBClan, PBMessenger, ZLog, etc.
   - Make sure SQL Server TCP/IP is enabled on 127.0.0.1:1433 and SQL Authentication is active.

2. Set your SQL password:
   - Open Control\LoadOptionDataBase.udl in Notepad (or double-click it) and replace
     YOUR_SQL_PASSWORD with your SQL Server 'sa' password (and update the DB login rows
     inside PBOption if needed).

3. Start all servers:
   - Right-click Setup_And_Start_Services.bat -> "Run as administrator".
   - The script automatically configures LogFilePath to this folder, registers the Windows
     services, and starts them in dependency order:
       Control (39120) -> ZLog (39140) & SIA (39150) -> Trans (39160)
       -> Clan (39170), Messenger (39220), Cast (39185)
       -> Game Gateway (127.0.0.1:39190) -> Game1 (127.0.0.2:39190)

To stop and remove all registered services:
   - Right-click Stop_And_Uninstall_Services.bat -> "Run as administrator".

Notes:
- DediServer requires the proprietary NVIDIA PhysX 2.8.1 SDK; see Dedi\README_DEDI.txt.
- Client login config should point to 127.0.0.1:39190.
'@

Write-Host "Packaged OpenPointBlank Server release into: $outPath"
Get-ChildItem -LiteralPath $outPath -Recurse -File | ForEach-Object {
    $rel = $_.FullName.Substring($outPath.Length + 1)
    "{0,9:N1} KB  {1}" -f ($_.Length / 1KB), $rel
} | Sort-Object
