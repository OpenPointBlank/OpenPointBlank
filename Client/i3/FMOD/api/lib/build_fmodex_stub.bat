@echo off
rem Builds a temporary stub fmodex_vc.lib (x86) so i3SoundDx and ClientSource
rem can link and run without audio while waiting for the official FMOD Ex SDK.
rem Overwrite fmodex_vc.lib with the real SDK library when available.
setlocal
for %%I in ("%~dp0.") do set "OUT=%%~fI"

where cl >nul 2>nul
if not errorlevel 1 goto have_cl
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -products * -property installationPath`) do set "VSDIR=%%i"
if not defined VSDIR echo [build_fmodex_stub] Visual Studio not found.& exit /b 1
call "%VSDIR%\VC\Auxiliary\Build\vcvarsall.bat" x86 >nul
:have_cl

cl /nologo /c /MD /O2 /W3 /Z7 /D WIN32 /D NDEBUG /Fo"%OUT%\fmodex_stub.obj" "%OUT%\fmodex_stub.cpp"
if errorlevel 1 exit /b 1

lib /nologo /MACHINE:X86 /OUT:"%OUT%\fmodex_vc.lib" "%OUT%\fmodex_stub.obj"
if errorlevel 1 exit /b 1

del /q "%OUT%\fmodex_stub.obj" >nul 2>nul
echo [build_fmodex_stub] OK: "%OUT%\fmodex_vc.lib"
endlocal
