@echo off
rem Neovim IDE with sessions that you can leave and come back to, like tmux.
setlocal EnableExtensions DisableDelayedExpansion
set "NV_ROOT=%~dp0"
set "NV_ROOT=%NV_ROOT:~0,-1%"
set "NV_VERSION=0.13.0"
set "NV_SUM=9d740f043722c2c400d36d8ca3fd2e56b8b4438c2dc52e4070111a91194537b8"
set "NV_EXE=%NV_ROOT%\tools\nvim-%NV_VERSION%\bin\nvim.exe"
set "NV_ZIP=%NV_ROOT%\cache\nvim-win64.zip"

rem Neovim itself. It then runs lib\setup.lua, which fetches everything else.
if exist "%NV_EXE%" goto have_nvim
echo nv: downloading Neovim %NV_VERSION%
if not exist "%NV_ROOT%\cache" mkdir "%NV_ROOT%\cache"
if not exist "%NV_ROOT%\tools\nvim-%NV_VERSION%" mkdir "%NV_ROOT%\tools\nvim-%NV_VERSION%"
curl.exe -fsSL --retry 3 -o "%NV_ZIP%" "https://github.com/neovim/neovim/releases/download/v%NV_VERSION%/nvim-win64.zip"
if errorlevel 1 (echo nv: could not download Neovim& exit /b 1)
certutil -hashfile "%NV_ZIP%" SHA256 | findstr /i /c:"%NV_SUM%" >nul
if errorlevel 1 (echo nv: the Neovim download does not match its expected checksum& exit /b 1)
"%SystemRoot%\System32\tar.exe" -xf "%NV_ZIP%" --strip-components=1 -C "%NV_ROOT%\tools\nvim-%NV_VERSION%"
if errorlevel 1 (echo nv: could not unpack Neovim& exit /b 1)
:have_nvim

if "%~1"=="-l" (call :lib list & goto :eof)
if "%~1"=="--update" (call :lib update & goto :eof)
if "%~1"=="--doctor" (call :lib doctor & goto :eof)
set "NV_SESSION=%~1"
if not defined NV_SESSION set "NV_SESSION=main"
if defined NVIM (echo nv: already inside Neovim; press Ctrl-\ w to switch sessions& exit /b 1)
call :lib ensure
if errorlevel 1 exit /b 1
call :lib check-name
if errorlevel 1 exit /b 2

set "NV_ADDRESS=\\.\pipe\nv-%USERNAME%-%NV_SESSION%"
call :lib alive
if errorlevel 1 (
  call "%NV_ROOT%\bin\nvim.cmd" --listen "%NV_ADDRESS%" +NvShell
) else (
  call "%NV_ROOT%\bin\nvim.cmd" --remote-ui --server "%NV_ADDRESS%"
)
exit /b %errorlevel%

:lib
"%NV_EXE%" --clean -l "%NV_ROOT%\lib\setup.lua" %1
exit /b %errorlevel%
