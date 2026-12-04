
# ==========================================
# MySQL Restore Script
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
$RestoreFile   = $env:RESTORE_FILE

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

if (($MySQLMode -eq "DOCKER") -and [string]::IsNullOrWhiteSpace($ContainerName)) {
    Write-Host "ERROR: MYSQL_CONTAINER is required." -ForegroundColor Red
    exit 1
}

if (($MySQLMode -eq "LOCAL") -and [string]::IsNullOrWhiteSpace($MySQLBinPath)) {
    Write-Host "ERROR: MYSQL_BIN_PATH is required." -ForegroundColor Red
    exit 1
}

# ==========================================
# Determine Restore File
# ==========================================

if ([string]::IsNullOrWhiteSpace($RestoreFile)) {

    # List available backup files

    if (!(Test-Path $BackupFolder)) {
        Write-Host "ERROR: Backup folder not found: $BackupFolder" -ForegroundColor Red
        exit 1
    }

    $SqlFiles = Get-ChildItem $BackupFolder -Filter "*.sql" -File |
        Sort-Object LastWriteTime -Descending

    if ($SqlFiles.Count -eq 0) {
        Write-Host "ERROR: No SQL backup files found in: $BackupFolder" -ForegroundColor Red
        exit 1
    }

    Write-Host ""
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "        Available Backup Files" -ForegroundColor Cyan
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host ""

    for ($i = 0; $i -lt $SqlFiles.Count; $i++) {

        $File = $SqlFiles[$i]
        $SizeKB = [math]::Round($File.Length / 1024, 1)
        $DateStr = $File.LastWriteTime.ToString("yyyy-MM-dd HH:mm:ss")

        Write-Host ("  {0,3} : {1}  ({2} KB, {3})" -f $i, $File.Name, $SizeKB, $DateStr)
    }

    Write-Host ""

    $Selection = Read-Host "Select file number to restore"

    $Index = 0

    if (-not [int]::TryParse($Selection, [ref]$Index) -or $Index -lt 0 -or $Index -ge $SqlFiles.Count) {
        Write-Host "ERROR: Invalid selection." -ForegroundColor Red
        exit 1
    }

    $RestoreFile = $SqlFiles[$Index].FullName
}

# ==========================================
# Validate Restore File
# ==========================================

if (!(Test-Path $RestoreFile)) {
    Write-Host "ERROR: Restore file not found: $RestoreFile" -ForegroundColor Red
    exit 1
}

$FileSize = (Get-Item $RestoreFile).Length

if ($FileSize -eq 0) {
    Write-Host "ERROR: Restore file is empty." -ForegroundColor Red
    exit 1
}

$FileName = [System.IO.Path]::GetFileName($RestoreFile)
$FileSizeKB = [math]::Round($FileSize / 1024, 1)

Write-Host ""
Write-Host "==========================================" -ForegroundColor Yellow
Write-Host "        MySQL Restore Configuration" -ForegroundColor Yellow
Write-Host "==========================================" -ForegroundColor Yellow
Write-Host ""
Write-Host "Mode        : $MySQLMode" -ForegroundColor Cyan
Write-Host "Database    : $DatabaseName" -ForegroundColor Cyan
Write-Host "Host        : $MySQLHost" -ForegroundColor Cyan
Write-Host "Port        : $MySQLPort" -ForegroundColor Cyan
Write-Host "File        : $FileName" -ForegroundColor Cyan
Write-Host "File Size   : $FileSizeKB KB" -ForegroundColor Cyan
Write-Host ""

# ==========================================
# Confirm Restore
# ==========================================

Write-Host "WARNING: This will overwrite data in database '$DatabaseName'!" -ForegroundColor Red
Write-Host ""

$Confirm = Read-Host "Type 'YES' to confirm restore"

if ($Confirm -ne "YES") {
    Write-Host ""
    Write-Host "Restore cancelled." -ForegroundColor Yellow
    exit 0
}

# ==========================================
# Execute Restore
# ==========================================

$DockerAvailable = $false

try {

    # ======================================
    # Prepare mysql Arguments
    # ======================================

    $MySQLArgs = @(
        "--host=$MySQLHost"
        "--port=$MySQLPort"
        "--default-character-set=utf8mb4"
        "--user=$MySQLUser"
        $DatabaseName
    )

    # ======================================
    # Docker MySQL Restore
    # ======================================

    if ($MySQLMode -eq "DOCKER") {

        Write-Host ""
        Write-Host "Mode: Docker MySQL Restore" -ForegroundColor Yellow

        if (!(Get-Command docker -ErrorAction SilentlyContinue)) {
            throw "Docker command not found."
        }

        # Check container status

        $ContainerStatus = docker inspect -f '{{.State.Running}}' $ContainerName 2>$null

        if ($LASTEXITCODE -ne 0 -or $ContainerStatus -ne "true") {
            throw "MySQL Docker container is not running."
        }

        $DockerAvailable = $true

        # Copy SQL file to container

        $TempName = "restore_$([guid]::NewGuid().ToString('N')).sql"
        $ContainerTemp = "/tmp/$TempName"

        Write-Host "Copying SQL file to container..." -ForegroundColor Cyan

        docker cp "$RestoreFile" "${ContainerName}:$ContainerTemp"

        if ($LASTEXITCODE -ne 0) {
            throw "Failed to copy SQL file to container."
        }

        # Execute restore

        Write-Host "Restoring database..." -ForegroundColor Cyan

        docker exec -e "MYSQL_PWD=$MySQLPassword" $ContainerName mysql `
            @MySQLArgs -e "source $ContainerTemp"

        if ($LASTEXITCODE -ne 0) {
            throw "Docker mysql restore failed."
        }

        # Cleanup temp file

        docker exec $ContainerName rm -f $ContainerTemp 2>$null
    }

    # ======================================
    # Local MySQL Restore
    # ======================================

    elseif ($MySQLMode -eq "LOCAL") {

        Write-Host ""
        Write-Host "Mode: Local MySQL Restore" -ForegroundColor Yellow

        $MySQLExe = Join-Path $MySQLBinPath "mysql.exe"

        if (!(Test-Path $MySQLExe)) {
            throw "mysql.exe not found: $MySQLExe"
        }

        Write-Host "MySQL BIN: $MySQLBinPath" -ForegroundColor Cyan

        # Set MySQL password temporarily

        $env:MYSQL_PWD = $MySQLPassword

        try {

            Write-Host "Restoring database..." -ForegroundColor Cyan

            Get-Content $RestoreFile -Raw -Encoding UTF8 |
                & $MySQLExe @MySQLArgs

            if ($LASTEXITCODE -ne 0) {
                throw "Local mysql restore failed."
            }
        }
        finally {

            Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
        }
    }

    # ======================================
    # Restore Successful
    # ======================================

    Write-Host ""
    Write-Host "==========================================" -ForegroundColor Green
    Write-Host "MySQL restore completed successfully!" -ForegroundColor Green
    Write-Host "Database : $DatabaseName" -ForegroundColor Green
    Write-Host "File     : $FileName" -ForegroundColor Green
    Write-Host "==========================================" -ForegroundColor Green

}
catch {

    Write-Host ""
    Write-Host "==========================================" -ForegroundColor Red
    Write-Host "RESTORE FAILED!" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host "==========================================" -ForegroundColor Red

    exit 1
}
finally {

    # Clear password environment variable

    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}

# ==========================================
# Completed
# ==========================================

Write-Host ""
Write-Host "All tasks completed successfully!" -ForegroundColor Green

exit 0
