@echo off
rem Builds the demo and the debug version of the replacement BorlndMM.dll into
rem the "bin" folder. Run it from a RAD Studio Command Prompt.
setlocal
cd /d "%~dp0"
set "DEBUGDLL=..\..\FullDebugMode DLL\Precompiled\FastMM_FullDebugMode.dll"

where dcc32 >nul 2>nul || (
  echo ERROR: dcc32 was not found. Use a RAD Studio Command Prompt.
  exit /b 1
)
if not exist "%DEBUGDLL%" (
  echo ERROR: FastMM_FullDebugMode.dll was not found. Download it from
  echo https://github.com/Rtrevisan20/FastMM4/releases
  echo and save it in the "FullDebugMode DLL\Precompiled" folder.
  exit /b 1
)
if not exist bin mkdir bin

pushd "..\..\Replacement BorlndMM DLL\Delphi"
dcc32 -Q -B "-NSSystem;Winapi" "-Dborlndmmdll;debugdll" -I..\..\src "-E%~dp0bin" "-NU%~dp0bin" BorlndMM.dpr || exit /b 1
popd
dcc32 -Q -B "-NSSystem;Vcl;Winapi" -Ebin -NUbin FullDebugModeDemo.dpr || exit /b 1
copy /y "%DEBUGDLL%" bin >nul || exit /b 1
echo Done. Run bin\FullDebugModeDemo.exe
