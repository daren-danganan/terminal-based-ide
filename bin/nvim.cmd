@echo off
rem Runs the Neovim in this folder, with its config and data kept in this folder.
setlocal EnableExtensions DisableDelayedExpansion
for %%I in ("%~dp0..") do set "NV_ROOT=%%~fI"
rem Remember what is about to change, so that shells inside get it back.
set "NV_OUTER_PATH=%PATH%"
set "NV_OUTER_JAVA_HOME=%JAVA_HOME%"
set "NV_OUTER_XDG_CONFIG_HOME=%XDG_CONFIG_HOME%"
set "NV_OUTER_XDG_DATA_HOME=%XDG_DATA_HOME%"
set "NV_OUTER_XDG_STATE_HOME=%XDG_STATE_HOME%"
set "NV_OUTER_XDG_CACHE_HOME=%XDG_CACHE_HOME%"
set "XDG_CONFIG_HOME=%NV_ROOT%\config"
set "XDG_DATA_HOME=%NV_ROOT%\data"
set "XDG_STATE_HOME=%NV_ROOT%\state"
set "XDG_CACHE_HOME=%NV_ROOT%\cache"
rem JAVA_HOME, PATH and NV_EXE, written by lib\setup.lua
call "%NV_ROOT%\state\env.cmd"
"%NV_EXE%" %*
