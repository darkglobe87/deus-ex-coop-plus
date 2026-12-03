@echo off
rem Opens the modernized HX launcher configuration dialog (renderer, resolution, FOV,
rem borderless window, GUI scaling, and optional controller support).
cd /d "%~dp0"
start "" HX.exe -configonly %*
