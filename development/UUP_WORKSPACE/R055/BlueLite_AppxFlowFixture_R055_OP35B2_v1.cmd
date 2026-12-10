@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Synthetic control-flow fixture only. No real servicing, cleanup, or rollback.
if not "%~1"=="A" if not "%~1"=="B" exit /b 74
set "route=%~1"
set "scenario=%~2"
echo MAIN
call :uups_update
if errorlevel 1 exit /b %errorlevel%
echo COMPLETE
exit /b 0

:uups_update
echo UPDATE
call :updt_mount
if errorlevel 1 exit /b %errorlevel%
echo UPDATE_RETURN
exit /b 0

:updt_mount
echo STAGE
call :dowork
if errorlevel 1 exit /b %errorlevel%
echo STAGE_RETURN
exit /b 0

:dowork
echo SOURCE_GATE
if "%scenario%"=="SOURCE_FAIL" exit /b 70
if "%route%"=="A" goto :routeA
goto :routeB

:routeA
echo CALLSITE_A
call :appx_stage
if errorlevel 1 exit /b %errorlevel%
echo COMMIT
echo UPDATES
exit /b 0

:routeB
echo CALLSITE_B
call :appx_stage
if errorlevel 1 exit /b %errorlevel%
echo DRIVERS
echo COMMIT
exit /b 0

:appx_stage
echo PROVISION_SIMULATED
echo INVENTORY_GATE
if "%scenario%"=="OK" exit /b 0
if "%scenario%"=="APPX_FAIL_UNKNOWN_OWNER" (
  echo OWNERSHIP_HOLD
  exit /b 73
)
if "%scenario%"=="APPX_FAIL_ROLLBACK_OK" (
  echo ROLLBACK_SIMULATED
  echo ROLLBACK_CONFIRMED_SIMULATED
  exit /b 71
)
if "%scenario%"=="APPX_FAIL_ROLLBACK_FAIL" (
  echo ROLLBACK_SIMULATED
  echo ROLLBACK_HOLD_SIMULATED
  exit /b 72
)
echo UNKNOWN_HOLD
exit /b 74
