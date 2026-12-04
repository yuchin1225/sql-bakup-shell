
# ==========================================
# MySQL Backup Script
# Windows PowerShell 5.1
# Docker / Local MySQL
# MySQL 5.7 Compatible
# ==========================================

$ErrorActionPreference = "Stop"

# ==========================================
# UTF-8 Encoding
# ==========================================

$Utf8 = New-Object System.Text.UTF8Encoding($false)

[Console]::InputEncoding  = $Utf8
[Console]::OutputEncoding = $Utf8
$OutputEncoding = $Utf8

# ==========================================
# Read Configuration from BAT
# ==========================================

$MySQLMode     = $env:MYSQL_MODE
$ContainerName = $env:MYSQL_CONTAINER
$MySQLHost     = $env:MYSQL_HOST
$MySQLPort     = $env:MYSQL_PORT
$DatabaseName  = $env:MYSQL_DATABASE
$MySQLUser     = $env:MYSQL_USER
$MySQLPassword = $env:MYSQL_PASSWORD

$MySQLBinPath  = $env:MYSQL_BIN_PATH
$BackupFolder  = $env:BACKUP_FOLDER
$DaysToKeep    = $env:DAYS_TO_KEEP

# ==========================================
# Validate Configuration
# ==========================================

$RequiredSettings = @{
    MYSQL_MODE     = $MySQLMode
    MYSQL_HOST     = $MySQLHost
    MYSQL_PORT     = $MySQLPort
    MYSQL_DATABASE = $DatabaseName
    MYSQL_USER     = $MySQLUser
    MYSQL_PASSWORD = $MySQLPassword
    BACKUP_FOLDER  = $BackupFolder
    DAYS_TO_KEEP   = $DaysToKeep
}

foreach ($Setting in $RequiredSettings.GetEnumerator()) {

    if ([string]::IsNullOrWhiteSpace([string]$Setting.Value)) {
        Write-Host "ERROR: Missing configuration: $($Setting.Key)" -ForegroundColor Red
        exit 1
    }
}

$MySQLMode = $MySQLMode.ToUpperInvariant()

if (($MySQLMode -ne "DOCKER") -and ($MySQLMode -ne "LOCAL")) {
    Write-Host "ERROR: Invalid MYSQL_MODE." -ForegroundColor Red
    exit 1
}

$DaysToKeepNumber = 0

if (-not [int]::TryParse($DaysToKeep, [ref]$DaysToKeepNumber) -or $DaysToKeepNumber -lt 0) {
    Write-Host "ERROR: DAYS_TO_KEEP must be a non-negative integer." -ForegroundColor Red
    exit 1
}

$DaysToKeep = $DaysToKeepNumber

if (($MySQLMode -eq "DOCKER") -and [string]::IsNullOrWhiteSpace($ContainerName)) {
    Write-Host "ERROR: MYSQL_CONTAINER is required." -ForegroundColor Red
    exit 1
}

if (($MySQLMode -eq "LOCAL") -and [string]::IsNullOrWhiteSpace($MySQLBinPath)) {
    Write-Host "ERROR: MYSQL_BIN_PATH is required." -ForegroundColor Red
    exit 1
}

# ==========================================
# Initialize Backup
# ==========================================

$Date = Get-Date -Format "yyyyMMdd_HHmmss_fff"

$BackupFile = Join-Path $BackupFolder "${DatabaseName}_${Date}.sql"

$TempName = "backup_$([guid]::NewGuid().ToString('N')).sql"

$ContainerTemp = "/tmp/$TempName"

$BackupSuccess = $false

$DockerAvailable = $false

try {

    # ======================================
    # Create Backup Folder
    # ======================================

    if (!(Test-Path $BackupFolder)) {

        New-Item -ItemType Directory -Path $BackupFolder -Force |
            Out-Null
    }

    # ======================================
    # Prepare mysqldump Arguments
    # ======================================

    $DumpArgs = @(
        "--host=$MySQLHost"
        "--port=$MySQLPort"
        "--default-character-set=utf8mb4"
        "--single-transaction"
        "--quick"
        "--routines"
        "--triggers"
        "--events"
        "--hex-blob"
        "--user=$MySQLUser"
        $DatabaseName
    )

    # ======================================
    # Docker MySQL Backup
    # ======================================

    if ($MySQLMode -eq "DOCKER") {

        Write-Host ""
        Write-Host "Mode: Docker MySQL" -ForegroundColor Yellow

        if (!(Get-Command docker -ErrorAction SilentlyContinue)) {
            throw "Docker command not found."
        }

        # Check container status

        $ContainerStatus = docker inspect -f '{{.State.Running}}' $ContainerName 2>$null

        if ($LASTEXITCODE -ne 0 -or $ContainerStatus -ne "true") {
            throw "MySQL Docker container is not running."
        }

        $DockerAvailable = $true

        Write-Host "Docker container: $ContainerName" -ForegroundColor Cyan
        Write-Host "Database: $DatabaseName" -ForegroundColor Cyan

        # Execute mysqldump

        Write-Host "Starting MySQL backup..." -ForegroundColor Cyan

        docker exec -e "MYSQL_PWD=$MySQLPassword" $ContainerName mysqldump `
            @DumpArgs "--result-file=$ContainerTemp"

        if ($LASTEXITCODE -ne 0) {
            throw "Docker mysqldump failed."
        }

        # Copy backup to Windows

        Write-Host "Copying backup to Windows..." -ForegroundColor Cyan

        docker cp "${ContainerName}:$ContainerTemp" "$BackupFile"

        if ($LASTEXITCODE -ne 0) {
            throw "Docker backup copy failed."
        }
    }

    # ======================================
    # Local MySQL Backup
    # ======================================

    elseif ($MySQLMode -eq "LOCAL") {

        Write-Host ""
        Write-Host "Mode: Local MySQL" -ForegroundColor Yellow

        $MySQLDump = Join-Path $MySQLBinPath "mysqldump.exe"

        if (!(Test-Path $MySQLDump)) {
            throw "mysqldump.exe not found: $MySQLDump"
        }

        Write-Host "MySQL BIN: $MySQLBinPath" -ForegroundColor Cyan
        Write-Host "Database: $DatabaseName" -ForegroundColor Cyan

        # Set MySQL password temporarily

        $env:MYSQL_PWD = $MySQLPassword

        try {

            Write-Host "Starting MySQL backup..." -ForegroundColor Cyan

            & $MySQLDump @DumpArgs "--result-file=$BackupFile"

            if ($LASTEXITCODE -ne 0) {
                throw "Local mysqldump failed."
            }
        }
        finally {

            Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
        }
    }

    # ======================================
    # Verify Backup File
    # ======================================

    if (!(Test-Path $BackupFile)) {
        throw "Backup file not found."
    }

    $BackupSize = (Get-Item $BackupFile).Length

    if ($BackupSize -eq 0) {
        throw "Backup file is empty."
    }

    # Backup successful

    $BackupSuccess = $true

    Write-Host ""
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "MySQL backup completed successfully!" -ForegroundColor Green
    Write-Host "Backup file: $BackupFile" -ForegroundColor Green
    Write-Host "File size: $BackupSize Bytes" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green

}
catch {

    Write-Host ""
    Write-Host "========================================" -ForegroundColor Red
    Write-Host "BACKUP FAILED!" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host "========================================" -ForegroundColor Red

    if (Test-Path $BackupFile) {
        Remove-Item $BackupFile -Force -ErrorAction SilentlyContinue
    }

    exit 1
}
finally {

    # ======================================
    # Cleanup Docker Temporary File
    # ======================================

    if ($DockerAvailable) {

        docker exec $ContainerName rm -f $ContainerTemp 2>$null

        if ($LASTEXITCODE -ne 0) {
            Write-Host "WARNING: Cannot remove Docker temporary file." -ForegroundColor Yellow
        }
    }

    # Clear password environment variable

    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}

# ==========================================
# Cleanup Old Backup Files
# ==========================================

if ($BackupSuccess) {

    Write-Host ""
    Write-Host "Cleaning old backup files..." -ForegroundColor Cyan

    try {

        $DeleteDate = (Get-Date).AddDays(-$DaysToKeep)

        $OldBackups = Get-ChildItem $BackupFolder -Filter "*.sql" -File |
            Where-Object {
                $_.LastWriteTime -lt $DeleteDate
            }

        foreach ($File in $OldBackups) {

            Remove-Item $File.FullName -Force

            Write-Host "Deleted: $($File.Name)" -ForegroundColor DarkGray
        }

        Write-Host "Old backup cleanup completed." -ForegroundColor Green

    }
    catch {

        Write-Host "WARNING: Old backup cleanup failed." -ForegroundColor Yellow
        Write-Host $_.Exception.Message
    }
}

# ==========================================
# Completed
# ==========================================

Write-Host ""
Write-Host "All tasks completed successfully!" -ForegroundColor Green

exit 0
