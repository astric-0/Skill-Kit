@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0close-issue.ps1" %*
