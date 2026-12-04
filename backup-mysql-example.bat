
@echo off
chcp 65001 >nul
setlocal DisableDelayedExpansion

title MySQL Backup Manager

REM ==========================================
REM MySQL Configuration
REM ==========================================

set "MYSQL_CONTAINER=mysql"
set "MYSQL_HOST=localhost"
set "MYSQL_PORT=3306"
set "MYSQL_DATABASE=db"
set "MYSQL_USER=root"
set "MYSQL_PASSWORD=password"

REM Default Local MySQL path
set "MYSQL_BIN_PATH=C:\Program Files\MySQL\MySQL Server 5.7\bin"

REM Backup Configuration
set "BACKUP_FOLDER=%~dp0backup"
set "DAYS_TO_KEEP=30"

REM Scheduled Task Configuration
set "TASK_NAME=MySQLBackupManager"

REM Script directory
set "SCRIPT_DIR=%~dp0shell\"

REM ==========================================
REM Parse command line arguments
REM ==========================================

set "MYSQL_MODE="
set "SCHEDULE_TIME="
set "DO_INSTALL="
set "DO_UNINSTALL="
set "HAS_ARGS="
if not "%~1"=="" set "HAS_ARGS=1"

:PARSE_ARGS

if "%~1"=="" goto ARGS_DONE

set "ARG=%~1"

if /i "%ARG%"=="--install" (
    set "DO_INSTALL=1"
    shift
    goto PARSE_ARGS
)

if /i "%ARG%"=="--uninstall" (
    set "DO_UNINSTALL=1"
    shift
    goto PARSE_ARGS
)

REM Handle --mode (CMD splits --mode=VAL into --mode and VAL)
if /i "%ARG%"=="--mode" goto PARSE_MODE
if /i "%ARG:~0,7%"=="--mode=" goto PARSE_MODE_EQ

REM Handle --local-mysql
if /i "%ARG%"=="--local-mysql" goto PARSE_LOCAL
if /i "%ARG:~0,14%"=="--local-mysql=" goto PARSE_LOCAL_EQ

REM Handle --time
if /i "%ARG%"=="--time" goto PARSE_TIME
if /i "%ARG:~0,7%"=="--time=" goto PARSE_TIME_EQ

shift
goto PARSE_ARGS

:PARSE_MODE
shift
set "MYSQL_MODE=%~1"
shift
goto PARSE_ARGS

:PARSE_MODE_EQ
set "MYSQL_MODE=%ARG:~7%"
shift
goto PARSE_ARGS

:PARSE_LOCAL
shift
set "MYSQL_BIN_PATH=%~1"
shift
goto PARSE_ARGS

:PARSE_LOCAL_EQ
set "MYSQL_BIN_PATH=%ARG:~14%"
shift
goto PARSE_ARGS

:PARSE_TIME
shift
set "SCHEDULE_TIME=%~1"
shift
goto PARSE_ARGS

:PARSE_TIME_EQ
set "SCHEDULE_TIME=%ARG:~7%"
shift
goto PARSE_ARGS

:ARGS_DONE

REM ==========================================
REM Uninstall Scheduled Task
REM ==========================================

if not defined DO_UNINSTALL goto SKIP_UNINSTALL

echo.
echo ==========================================
echo       Uninstall Scheduled Task
echo ==========================================
echo.

schtasks /query /tn "%TASK_NAME%" >nul 2>&1

if %ERRORLEVEL% NEQ 0 (
    echo [INFO] Scheduled task "%TASK_NAME%" not found.
    goto UNINSTALL_DONE
)

schtasks /delete /tn "%TASK_NAME%" /f >nul 2>&1

if %ERRORLEVEL% EQU 0 (
    echo [SUCCESS] Scheduled task "%TASK_NAME%" removed.
) else (
    echo [ERROR] Failed to remove scheduled task.
    echo Please run as Administrator.
)

:UNINSTALL_DONE

echo.
if not defined HAS_ARGS pause
exit /b 0

:SKIP_UNINSTALL

REM ==========================================
REM Interactive Mode Selection
REM ==========================================

if defined MYSQL_MODE goto SKIP_MODE_SELECT

echo.
echo ==========================================
echo          MySQL Backup Manager
echo ==========================================
echo.
echo Please select backup mode:
echo.
echo   0 : Docker MySQL
echo   1 : Local MySQL
echo.

choice /c 01 /n /m "Select mode [0/1]: "

if errorlevel 2 (
    set "MYSQL_MODE=LOCAL"
) else (
    set "MYSQL_MODE=DOCKER"
)

:SKIP_MODE_SELECT

REM ==========================================
REM Validate Mode
REM ==========================================

if /i "%MYSQL_MODE%"=="0" set "MYSQL_MODE=DOCKER"
if /i "%MYSQL_MODE%"=="1" set "MYSQL_MODE=LOCAL"

if /i not "%MYSQL_MODE%"=="DOCKER" if /i not "%MYSQL_MODE%"=="LOCAL" (
    echo.
    echo [ERROR] Invalid mode: %MYSQL_MODE%
    echo Use --mode=docker or --mode=local
    exit /b 1
)

REM ==========================================
REM Local MySQL Configuration
REM ==========================================

if /i "%MYSQL_MODE%"=="LOCAL" (

    echo.
    echo ==========================================
    echo          Local MySQL Configuration
    echo ==========================================
    echo.
    echo Current MySQL BIN path:
    echo %MYSQL_BIN_PATH%
    echo.

    if not exist "%MYSQL_BIN_PATH%\mysqldump.exe" (

        echo Default mysqldump.exe not found.
        echo.

        set /p "MYSQL_BIN_PATH=Please enter MySQL BIN path: "
    )

    if not exist "%MYSQL_BIN_PATH%\mysqldump.exe" (
        echo.
        echo [ERROR] mysqldump.exe not found!
        echo Path: %MYSQL_BIN_PATH%
        exit /b 1
    )

    echo.
    echo [INFO] Local MySQL path verified.
)

REM ==========================================
REM Interactive Scheduled Task Setup
REM ==========================================

if defined HAS_ARGS goto SKIP_SCHEDULE_ASK

echo.
echo ==========================================
echo       Scheduled Task Setup
echo ==========================================
echo.
echo Register as a daily scheduled task?
echo.
echo   Y : Yes, register and exit
echo   N : No, run backup now
echo.

choice /c YN /n /m "Register scheduled task? [Y/N]: "

if errorlevel 2 goto SKIP_SCHEDULE_ASK

set "DO_INSTALL=1"

echo.
echo Enter daily backup time in HHMM format:
echo   Example: 0000 = 12:00 AM ^(midnight^)
echo   Example: 0300 = 03:00 AM
echo   Example: 1430 = 02:30 PM
echo.

set /p "SCHEDULE_TIME=Backup time (HHMM): "

:SKIP_SCHEDULE_ASK

REM ==========================================
REM Install Scheduled Task
REM ==========================================

if not defined DO_INSTALL goto SKIP_INSTALL

if not defined SCHEDULE_TIME (
    echo.
    echo [ERROR] --time is required for --install.
    echo Example: backup-mysql.bat --install --mode=docker --time=0300
    exit /b 1
)

setlocal EnableDelayedExpansion

set "SCH_HOUR=!SCHEDULE_TIME:~0,2!"
set "SCH_MIN=!SCHEDULE_TIME:~2,2!"
set "SCH_TIME=!SCH_HOUR!:!SCH_MIN!"

set TASK_CMD=\"%~f0\" --mode=!MYSQL_MODE!
if /i "!MYSQL_MODE!"=="LOCAL" set TASK_CMD=!TASK_CMD! --local-mysql=\"!MYSQL_BIN_PATH!\"

echo.
echo ==========================================
echo       Install Scheduled Task
echo ==========================================
echo.
echo Task Name   : %TASK_NAME%
echo Schedule    : Daily at !SCH_TIME!
echo Mode        : !MYSQL_MODE!
echo Script      : %~f0
echo.

schtasks /create /tn "%TASK_NAME%" /tr "!TASK_CMD!" /sc daily /st !SCH_TIME! /rl HIGHEST /f

if !ERRORLEVEL! EQU 0 (
    echo.
    echo [SUCCESS] Scheduled task "%TASK_NAME%" registered.
    echo The backup will run daily at !SCH_TIME!.
    echo.
    echo To remove: backup-mysql.bat --uninstall
) else (
    echo.
    echo [ERROR] Failed to register scheduled task.
    echo Please run as Administrator.
)

endlocal

echo.
if not defined HAS_ARGS pause
exit /b 0

:SKIP_INSTALL

REM ==========================================
REM Create Backup Folder
REM ==========================================

if not exist "%BACKUP_FOLDER%" (
    mkdir "%BACKUP_FOLDER%"
    if %ERRORLEVEL% EQU 0 (
        echo [INFO] Created backup folder: %BACKUP_FOLDER%
    ) else (
        echo [ERROR] Failed to create backup folder: %BACKUP_FOLDER%
        exit /b 1
    )
)

REM ==========================================
REM Show Configuration
REM ==========================================

echo.
echo ==========================================
echo          MySQL Backup Configuration
echo ==========================================
echo.
echo Mode        : %MYSQL_MODE%
echo Database    : %MYSQL_DATABASE%
echo Host        : %MYSQL_HOST%
echo Port        : %MYSQL_PORT%
echo Backup Path : %BACKUP_FOLDER%
echo Keep Days   : %DAYS_TO_KEEP%

if /i "%MYSQL_MODE%"=="LOCAL" (
    echo MySQL BIN   : %MYSQL_BIN_PATH%
)

echo.
echo ==========================================
echo.

REM ==========================================
REM Detect PowerShell Version
REM ==========================================

where.exe pwsh.exe >nul 2>&1

if %ERRORLEVEL% EQU 0 (

    echo [INFO] PowerShell 7 detected.
    echo [INFO] Running PS7 script...
    echo.

    pwsh.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%backup-mysql-ps7.ps1"

) else (

    echo [INFO] PowerShell 7 not found.
    echo [INFO] Using Windows PowerShell 5.1...
    echo.

    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%backup-mysql-ps5.ps1"

)

set "BACKUP_RESULT=%ERRORLEVEL%"

REM ==========================================
REM Result
REM ==========================================

echo.
echo ==========================================

if "%BACKUP_RESULT%"=="0" (
    echo [SUCCESS] MySQL backup completed!
) else (
    echo [ERROR] MySQL backup failed!
    echo Exit Code: %BACKUP_RESULT%
)

echo ==========================================
echo.

REM Pause only for interactive usage
if not defined HAS_ARGS pause

exit /b %BACKUP_RESULT%
