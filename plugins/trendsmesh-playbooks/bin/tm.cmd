@echo off
rem Runs tm through bootstrap\tm.ps1 with -ExecutionPolicy Bypass. tm.ps1 is kept out of bin\,
rem so PowerShell never resolves "tm" to a script that its execution policy would refuse.
rem The arguments go in TM_CMD_ARGS, as cmd got them: on powershell's own command line -File reads -c:v as a
rem parameter with a value and splits it in two (issue #151). No quotes around the value: it then has the same quotes,
rem so the same protected signs, as the caller's line. Never call this line or expand the variable here: cmd would
rem read the percent signs and carets in it once more.
setlocal EnableExtensions DisableDelayedExpansion
set TM_CMD_ARGS=%*
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\bootstrap\tm.ps1"
exit /b %ERRORLEVEL%
