@echo off
rem ---------------------------------------------------------------------------
rem Builds the standard zlib 1.2.3 DLL (zlib1.dll) and its import library
rem (zdll.lib) that libpng links against (see libpng.vcxproj:
rem   AdditionalDependencies = zdll.lib, AdditionalLibraryDirectories = ..\..\..\src\libpng\zlib).
rem
rem *.lib / *.dll are git-ignored, so these binaries are not in the repo and
rem must be generated once per checkout. Sources: Client\Source\BugTrap\source\zlib
rem (zlib 1.2.3, same version as include\libpng\zlib.h).
rem
rem Usage: just run this file (double-click or from any prompt).
rem ---------------------------------------------------------------------------
setlocal
for %%I in ("%~dp0.") do set "OUT=%%~fI"
for %%I in ("%~dp0..\..\..\..\Source\BugTrap\source\zlib") do set "ZSRC=%%~fI"

if not exist "%ZSRC%\src\deflate.c" (
    echo [build_zlib1] zlib sources not found at "%ZSRC%"
    exit /b 1
)

where cl >nul 2>nul
if not errorlevel 1 goto have_cl
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -products * -property installationPath`) do set "VSDIR=%%i"
if not defined VSDIR echo [build_zlib1] Visual Studio not found.& exit /b 1
call "%VSDIR%\VC\Auxiliary\Build\vcvarsall.bat" x86 >nul
:have_cl

set "OBJ=%OUT%\obj"
if not exist "%OBJ%" mkdir "%OBJ%"

cl /nologo /c /MD /O2 /W3 /Z7 /D WIN32 /D NDEBUG /D _CRT_SECURE_NO_DEPRECATE /D _CRT_NONSTDC_NO_DEPRECATE ^
   /I "%ZSRC%\include" /Fo"%OBJ%\\" ^
   "%ZSRC%\src\adler32.c" "%ZSRC%\src\compress.c" "%ZSRC%\src\crc32.c" "%ZSRC%\src\deflate.c" ^
   "%ZSRC%\src\gzio.c" "%ZSRC%\src\infback.c" "%ZSRC%\src\inffast.c" "%ZSRC%\src\inflate.c" ^
   "%ZSRC%\src\inftrees.c" "%ZSRC%\src\trees.c" "%ZSRC%\src\uncompr.c" "%ZSRC%\src\zutil.c"
if errorlevel 1 exit /b 1

link /nologo /DLL /MACHINE:X86 /DEBUG /DEF:"%ZSRC%\zlib.def" ^
     /OUT:"%OUT%\zlib1.dll" /IMPLIB:"%OUT%\zdll.lib" /PDB:"%OUT%\zlib1.pdb" "%OBJ%\*.obj"
if errorlevel 1 exit /b 1

echo [build_zlib1] OK: "%OUT%\zlib1.dll" and "%OUT%\zdll.lib"
endlocal
