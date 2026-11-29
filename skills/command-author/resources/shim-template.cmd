@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0<command-name>.ps1" %*
