  @echo off
  setlocal EnableExtensions DisableDelayedExpansion

  set "SCRIPT_NAME=%~nx0"
  set "LIST=%~dp0services.txt"
  set "DRYRUN=0"
  set "HAS_LIST=0"

  :PARSE_ARGS
  if "%~1"=="" goto ARGS_OK

  if /i "%~1"=="/dry-run" (
      set "DRYRUN=1"
      shift
      goto PARSE_ARGS
  )

  if "%HAS_LIST%"=="1" (
      >&2 echo ERROR: Unexpected argument: "%~1"
      >&2 echo Usage: %SCRIPT_NAME% [services-file] [/dry-run]
      set "RC=2"
      goto END
  )

  set "LIST=%~1"
  set "HAS_LIST=1"
  shift
  goto PARSE_ARGS

  :ARGS_OK

  if not exist "%LIST%" (
      >&2 echo ERROR: Services file not found:
      >&2 echo "%LIST%"
      set "RC=2"
      goto END
  )

  rem Previewing services is read-only and does not require elevation.
  if "%DRYRUN%"=="1" goto RUN_SERVICES

  rem Request elevation through UAC when needed.
  net session >nul 2>&1
  set "RC=%ERRORLEVEL%"
  if "%RC%"=="0" goto RUN_SERVICES

  echo Requesting Administrator permission...
  rem Run the batch through cmd.exe. Passing the script path directly avoids
  rem relying on an inherited environment variable for the UAC hand-off.
  powershell -NoProfile -Command "Start-Process -FilePath '%ComSpec%' -ArgumentList '/d /c call ""%~f0"" %*' -Verb RunAs"
  set "RC=%ERRORLEVEL%"
  if "%RC%"=="0" exit /b 0

  >&2 echo ERROR: Administrator permission was not granted.
  set "RC=5"
  goto END

  :RUN_SERVICES
  setlocal EnableDelayedExpansion
  set /a TOTAL=0,STOPPED=0,FAILED=0,SKIPPED=0

  echo.
  echo Services file: "%LIST%"
  if "%DRYRUN%"=="1" (
      echo DRY-RUN MODE: no services will be stopped.
  ) else (
      echo WARNING: the listed services will be stopped.
  )
  echo.

  for /f "usebackq eol=; delims=" %%S in ("%LIST%") do (
      set "SERVICE=%%S"

      if not "!SERVICE!"=="" (
          set /a TOTAL+=1

          sc query "!SERVICE!" >nul 2>&1
          set "RC=!ERRORLEVEL!"

          if not "!RC!"=="0" (
              >&2 echo [SKIPPED] Service not found: !SERVICE!
              set /a SKIPPED+=1
          ) else if "%DRYRUN%"=="1" (
              echo [DRY RUN] Would stop service: !SERVICE!
          ) else (
              echo [STOPPING] !SERVICE!
              sc stop "!SERVICE!" >nul 2>&1
              set "RC=!ERRORLEVEL!"

              if "!RC!"=="0" (
                  echo [OK] Stop command sent: !SERVICE!
                  set /a STOPPED+=1
              ) else if "!RC!"=="1062" (
                  echo [SKIPPED] Already stopped: !SERVICE!
                  set /a SKIPPED+=1
              ) else (
                  >&2 echo [FAILED] Could not stop !SERVICE! ^(code !RC!^)
                  set /a FAILED+=1
              )
          )
      )
  )

  echo.
  echo Total: %TOTAL% ^| Stopped: %STOPPED% ^| Skipped: %SKIPPED% ^| Failed: %FAILED%

  if not "!FAILED!"=="0" (
      set "RC=1"
  ) else (
      set "RC=0"
  )
  goto END

  :END
  echo.
  pause
  exit /b %RC%
