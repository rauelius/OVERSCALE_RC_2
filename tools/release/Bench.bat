@echo off
rem Overscale RC 2 graphics bench (Early Access, Windows).
rem Put this file next to OverscaleRC2.exe and double-click it.
rem The game opens at 1920x1080 and plays a fixed script for about 15 minutes
rem (stills and a short 8-car race on each setting, a bot drives). It starts the
rem game again for every step, so a step that closes the game only costs that
rem step. Don't touch the mouse or keyboard; Esc stops the run. Results go to
rem the Bench folder next to the game: open index.html in the newest folder.
rem If this window is closed in the middle, start Bench.bat again and it
rem carries on where it was.
cd /d "%~dp0"
if not exist "OverscaleRC2.exe" (
  echo Put Bench.bat in the same folder as OverscaleRC2.exe, then run it again.
  pause
  exit /b 1
)
if not exist "Bench" mkdir "Bench"
echo Overscale RC 2 bench: it takes about 15 minutes. Please leave the mouse and keyboard alone (Esc stops it).
set /a tries=0
:again
set /a tries+=1
start "" /wait "OverscaleRC2.exe" -- --bench-loop
if %tries% GEQ 60 goto done
if exist "Bench\continue.flag" goto again
:done
echo.
echo Bench finished. Open index.html in the newest folder inside Bench.
pause
