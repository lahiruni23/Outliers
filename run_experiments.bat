@echo off
rem Runs the experiments one after another without the NetLogo window.
rem Finished experiments are skipped, so you can stop and start again.
rem Results: results\E1_lane_relocation.csv and so on.
setlocal
cd /d "%~dp0"
set "NL=C:\Program Files\NetLogo 7.0.4\NetLogo_Console.exe"
if not exist "%NL%" (
  echo Cannot find "%NL%"
  pause
  exit /b 1
)
set /a THREADS=%NUMBER_OF_PROCESSORS%*3/4
if %THREADS% LSS 1 set THREADS=1
echo Using %THREADS% parallel runs. Keep the laptop plugged in and awake.
for %%E in (E1_lane_relocation E3_combined_measures E2_speed_reduction E1b_port_ships_stay E7_check_food_assumption E6_fewer_whales E4_detection_pressure E5_voluntary_adoption) do call :one %%E
echo.
echo All finished.
pause
exit /b 0

:one
if exist "results\%1.csv" (
  echo %1 is already done, skipping.
  exit /b 0
)
echo.
echo %time%  Starting %1 ...
"%NL%" --headless --model "%~dp0whale_strike.nlogo" --experiment %1 --table "%~dp0results\unfinished_%1.csv" --threads %THREADS%
if errorlevel 1 (
  echo %1 FAILED. Take a screenshot of this window.
  exit /b 1
)
ren "results\unfinished_%1.csv" "%1.csv"
echo %time%  Finished %1
exit /b 0
