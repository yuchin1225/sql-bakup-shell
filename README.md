
# MySQL Backup Manager

Windows MySQL 自動備份工具，支援 Docker MySQL 與 Windows Local MySQL，並自動偵測 PowerShell 版本。

## Features

- 支援 Docker MySQL 備份
- 支援 Windows Local MySQL 備份
- 支援 MySQL 5.7
- 自動偵測 PowerShell 7
- 未安裝 PowerShell 7 時，自動使用 Windows PowerShell 5.1
- 支援互動式選擇備份模式
- 支援命令列參數呼叫
- 支援自訂 MySQL 安裝路徑
- 支援 UTF-8 / utf8mb4
- 備份 Stored Procedures、Triggers、Events
- 自動檢查備份檔案
- 自動清除指定天數以前的舊備份
- 支援註冊為 Windows 排程工作，每日自動執行備份
- 支援從備份檔案還原（回滾）資料庫

## 1. Project Structure

```text
\
├── shell
|    ├── backup-mysql-ps7.ps1
|    ├── backup-mysql-ps5.ps1
|    ├── restore-mysql-ps7.ps1
|    └── restore-mysql-ps5.ps1
├── backup
├── README.md
├── README.zh-tw.md
└── backup_mysql.bat
```

| File | Description |
|------|-------------|
| backup_mysql.bat | Main launcher and configuration |
| backup-mysql-ps7.ps1 | PowerShell 7 backup script |
| backup-mysql-ps5.ps1 | Windows PowerShell 5.1 backup script |
| restore-mysql-ps7.ps1 | PowerShell 7 restore script |
| restore-mysql-ps5.ps1 | Windows PowerShell 5.1 restore script |
| README.md | Documentation |
| backup | Backup storage directory |

## 2. Requirements

### Windows

- Windows 10 / 11
- Windows Server

### PowerShell

| Version | Support |
|---------|---------|
| PowerShell 7 | Preferred |
| Windows PowerShell 5.1 | Fallback |

The BAT file automatically detects PowerShell 7:

- If `pwsh.exe` exists, execute PowerShell 7.
- Otherwise, execute Windows PowerShell 5.1.

### MySQL

Recommended: MySQL 5.7

Docker mode:
- Docker Desktop or Docker Engine
- Running MySQL container
- `mysqldump` available inside the container

Local mode:
- MySQL installed on Windows
- `mysqldump.exe` available in the MySQL bin directory

## 3. Configuration

All configurations are managed in `backup_mysql.bat`.

```bat
REM MySQL Configuration

set "MYSQL_CONTAINER=mysql"
set "MYSQL_HOST=127.0.0.1"
set "MYSQL_PORT=3306"
set "MYSQL_DATABASE=db"
set "MYSQL_USER=root"
set "MYSQL_PASSWORD=xxxx"

REM Local MySQL Configuration

set "MYSQL_BIN_PATH=C:\Program Files\MySQL\MySQL Server 5.7\bin"

REM Backup Configuration

set "BACKUP_FOLDER=C:\backup"
set "DAYS_TO_KEEP=30"

REM Scheduled Task Configuration

set "TASK_NAME=MySQLBackupManager"
```

### Configuration Parameters

| Parameter | Description |
|-----------|-------------|
| MYSQL_CONTAINER | Docker MySQL container name |
| MYSQL_HOST | MySQL server hostname or IP |
| MYSQL_PORT | MySQL server port |
| MYSQL_DATABASE | Database to back up |
| MYSQL_USER | MySQL username |
| MYSQL_PASSWORD | MySQL password |
| MYSQL_BIN_PATH | Local MySQL bin directory |
| BACKUP_FOLDER | Backup destination |
| DAYS_TO_KEEP | Backup retention period in days |
| TASK_NAME | Windows scheduled task name |

**Note:**

`MYSQL_HOST` refers to the connection address used by mysqldump.

- Docker mode: Address accessible from inside the container.
- Local mode: Address accessible from Windows.

## 4. Usage

### Command Line Parameters

| Parameter | Description |
|-----------|-------------|
| --mode=docker | Docker MySQL mode |
| --mode=local | Local MySQL mode |
| --local-mysql=PATH | Local MySQL bin directory |
| --install | Register as daily scheduled task |
| --uninstall | Remove scheduled task |
| --time=HHMM | Daily backup time (used with --install) |
| --rollback | Restore a backup SQL file to database |
| --rollback=FILE | Restore a specific SQL file to database |

### 4.1 Interactive Mode

Run:

```bat
backup_mysql.bat
```

The following action menu will appear first:

```text
==========================================
         MySQL Backup Manager
==========================================

Please select action:

  0 : Backup MySQL
  1 : Restore backup SQL

Select action [0/1]:
```

Options:

- `0`: Proceed to backup
- `1`: Restore a backup SQL file to database

Then select MySQL connection mode:

```text
==========================================
       Select MySQL Connection Mode
==========================================

Please select backup mode:

  0 : Docker MySQL
  1 : Local MySQL

Select mode [0/1]:
```

Options:

- `0`: Docker MySQL
- `1`: Local MySQL

In Local mode, if the default MySQL path is invalid, the program asks for the MySQL bin directory.

After selecting the mode (and path), the program asks whether to register as a scheduled task:

```text
==========================================
       Scheduled Task Setup
==========================================

Register as a daily scheduled task?

  Y : Yes, register and exit
  N : No, run backup now

Register scheduled task? [Y/N]:
```

If you choose `Y`, enter the daily backup time in HHMM format:

```text
Enter daily backup time in HHMM format:
  Example: 0000 = 12:00 AM (midnight)
  Example: 0300 = 03:00 AM
  Example: 1430 = 02:30 PM

Backup time (HHMM):
```

If you choose `N`, the backup runs immediately.

### 4.2 Docker Mode

```bat
backup_mysql.bat --mode=docker
```

Alternative:

```bat
backup_mysql.bat --mode=0
```

### 4.3 Local MySQL Mode

Use the default MySQL path:

```bat
backup_mysql.bat --mode=local
```

Alternative:

```bat
backup_mysql.bat --mode=1
```

### 4.4 Specify Local MySQL Path

```bat
backup_mysql.bat --mode=local --local-mysql="C:\Program Files\MySQL\MySQL Server 5.7\bin"
```

Another example:

```bat
backup_mysql.bat --mode=local --local-mysql=C:\mysql\bin
```

`--local-mysql` must point to the directory containing `mysqldump.exe`.

### 4.5 Restore Backup (Interactive)

```bat
backup_mysql.bat --rollback --mode=docker
```

The program will list all available SQL files in the backup folder and let you select one to restore:

```text
==========================================
        Available Backup Files
==========================================

    0 : db_20261204_120000_123.sql  (1024.5 KB, 2026-12-04 12:00:00)
    1 : db_20261203_030000_456.sql  (980.2 KB, 2026-12-03 03:00:00)

Select file number to restore:
```

After selecting a file, you must type `YES` to confirm the restore.

### 4.6 Restore Specific Backup File

```bat
backup_mysql.bat --rollback="C:\backup\db_20261204_120000_123.sql" --mode=docker
```

For Local MySQL:

```bat
backup_mysql.bat --rollback="C:\backup\db_20261204_120000_123.sql" --mode=local
```

**Note:** The restore operation will overwrite data in the target database. A confirmation prompt (`YES`) is required before execution.

### 4.7 Install Scheduled Task (Command Line)

Register a daily scheduled task for Docker mode at 03:00 AM:

```bat
backup_mysql.bat --install --mode=docker --time=0300
```

Register for Local MySQL mode at midnight:

```bat
backup_mysql.bat --install --mode=local --time=0000
```

With custom MySQL path:

```bat
backup_mysql.bat --install --mode=local --local-mysql="C:\Program Files\MySQL\MySQL Server 5.7\bin" --time=0300
```

The task runs with highest privileges and starts automatically at the scheduled time every day.

Re-running `--install` with a different `--time` will update the existing schedule.

**Note:** Administrator privileges are required to register the scheduled task.

### 4.8 Uninstall Scheduled Task

```bat
backup_mysql.bat --uninstall
```

This removes the registered scheduled task from Windows Task Scheduler.

**Note:** Administrator privileges are required to remove the scheduled task.

## 5. Backup Process

```text
backup_mysql.bat
       |
       v
Parse Command Line Arguments
       |
       +-- --uninstall? --> Remove Task --> Exit
       |
       v
Select Action (Backup / Restore)
       |
       v
Select Docker / Local Mode
       |
       v
Validate Configuration
       |
       +-- --rollback? --> Restore SQL --> Exit
       |
       +-- --install / Interactive Install?
       |       |
       |       v
       |   Register Scheduled Task --> Exit
       |
       v
Detect PowerShell Version
       |
       +----------------------+
       |                      |
       v                      v
 PowerShell 7          PowerShell 5.1
       |                      |
       +----------+-----------+
                  |
                  v
             Execute Backup
                  |
                  v
           Verify Backup File
                  |
                  v
            Cleanup Old Files
                  |
                  v
               Complete
```

## 6. Backup Filename

Backup files use the following naming convention:

```text
DatabaseName_YYYYMMDD_HHMMSS.sql
```

Example:

```text
db_20261204_120000.sql
```

Backup destination:

```text
D:\sql_backup\
```

## 7. Backup Options

The following mysqldump options are used:

| Option | Description |
|--------|-------------|
| --default-character-set=utf8mb4 | UTF-8 MB4 character set |
| --single-transaction | Consistent transaction snapshot for InnoDB |
| --quick | Retrieve rows one at a time |
| --routines | Backup stored procedures and functions |
| --triggers | Backup triggers |
| --events | Backup events |
| --hex-blob | Export binary data as hexadecimal |

**Note:** `--single-transaction` does not guarantee consistent backups for non-transactional storage engines such as MyISAM. Avoid schema changes during backup.

## 8. Automatic Cleanup

Default setting:

```bat
set "DAYS_TO_KEEP=30"
```

Old SQL files exceeding the configured retention period are automatically deleted after a successful backup.

Example: Keep backups for 60 days.

```bat
set "DAYS_TO_KEEP=60"
```

## 9. Scheduled Task

### Automatic Registration

Use `--install` to automatically register a Windows scheduled task:

```bat
backup_mysql.bat --install --mode=docker --time=0300
```

The command creates a task named `MySQLBackupManager` (configurable via `TASK_NAME`) that runs daily at the specified time with highest privileges.

To change the schedule, run `--install` again with a new `--time` value. The existing task will be overwritten.

To remove the task:

```bat
backup_mysql.bat --uninstall
```

### Manual Registration

The backup script can also be scheduled manually using Windows Task Scheduler.

Program:

```text
D:\backup_mysql.bat
```

Arguments for Docker:

```text
--mode=docker
```

Arguments for Local MySQL:

```text
--mode=local --local-mysql="C:\Program Files\MySQL\MySQL Server 5.7\bin"
```

### Recommended Settings

- Configure a daily schedule.
- Ensure Docker is running before backup.
- Ensure the scheduled account has Docker access.
- Ensure the backup directory is writable.
- Use an account with appropriate permissions.
- Run with highest privileges for Docker access.

## 10. Troubleshooting

### PowerShell 7 Not Installed

The program automatically falls back to Windows PowerShell 5.1.

### Docker Container Not Running

Check Docker containers:

```bat
docker ps
```

Verify the container name in `MYSQL_CONTAINER`.

### mysqldump.exe Not Found

Verify `MYSQL_BIN_PATH`.

The directory must contain:

```text
mysqldump.exe
```

### Backup Failed

Check:

- MySQL username and password
- MySQL host and port
- Database name
- Docker container status
- MySQL permissions
- Backup directory permissions

### Backup File Is Empty

Check whether mysqldump completed successfully and whether the MySQL account has sufficient permissions.

### Scheduled Task Registration Failed

- Ensure you are running as Administrator.
- Verify the time format is valid HHMM (e.g., `0300` for 03:00 AM).
- Check if the task already exists: `schtasks /query /tn "MySQLBackupManager"`

### Scheduled Task Not Running

- Open Task Scheduler and verify the task is enabled.
- Check the task history for error details.
- Ensure the user account has permission to run the task.
- For Docker mode, ensure Docker Desktop starts automatically with Windows.

## 11. Security Notes

1. `MYSQL_PASSWORD` is stored as plain text in the BAT file. Restrict access to the configuration file.
2. Avoid using unnecessary administrative privileges for routine backups.
3. Backup files may contain sensitive database information. Protect them appropriately.
4. Regularly test database restoration.
5. Keep additional copies on another disk or remote storage.
6. Avoid exposing MySQL credentials in shared scripts or logs.

## 12. Version Information

| Component | Version |
|-----------|---------|
| MySQL | 5.7 |
| PowerShell | 7 / 5.1 |
| Platform | Windows |
| Backup Engine | mysqldump |
| Storage | SQL |

---

**MySQL Backup Manager**

Docker MySQL / Local MySQL

PowerShell 7 / Windows PowerShell 5.1
