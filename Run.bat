@echo off
rem Double-click, then accept the administrator prompt.
set "SCRIPT=%~dp0Debloat.ps1"
powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -ArgumentList ('-NoExit -NoProfile -ExecutionPolicy Bypass -File {0}{1}{0}' -f [char]34, $env:SCRIPT)"
