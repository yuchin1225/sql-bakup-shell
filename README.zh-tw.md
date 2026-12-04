
# MySQL 備份管理工具

Windows MySQL 自動備份工具，支援 Docker MySQL 與 Windows 本機 MySQL，並自動偵測 PowerShell 版本。

## 功能特色

- 支援 Docker MySQL 備份
- 支援 Windows 本機 MySQL 備份
- 支援 MySQL 5.7
- 自動偵測 PowerShell 7
- 未安裝 PowerShell 7 時，自動使用 Windows PowerShell 5.1
- 支援互動式選擇備份模式
- 支援命令列參數呼叫
- 支援自訂 MySQL 安裝路徑
- 支援 UTF-8 / utf8mb4
- 備份預存程序（Stored Procedures）、觸發器（Triggers）、排程事件（Events）
- 自動檢查備份檔案
- 自動清除指定天數以前的舊備份
- 支援註冊為 Windows 排程工作，每日自動執行備份
- 支援從備份檔案還原（回滾）資料庫

## 1. 專案結構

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

| 檔案 | 說明 |
|------|------|
| backup_mysql.bat | 主啟動檔與設定檔 |
| backup-mysql-ps7.ps1 | PowerShell 7 備份腳本 |
| backup-mysql-ps5.ps1 | Windows PowerShell 5.1 備份腳本 |
| restore-mysql-ps7.ps1 | PowerShell 7 還原腳本 |
| restore-mysql-ps5.ps1 | Windows PowerShell 5.1 還原腳本 |
| README.md | 說明文件 |
| backup | 備份儲存目錄 |

## 2. 系統需求

### Windows

- Windows 10 / 11
- Windows Server

### PowerShell

| 版本 | 支援狀態 |
|------|----------|
| PowerShell 7 | 優先使用 |
| Windows PowerShell 5.1 | 備援方案 |

BAT 檔會自動偵測 PowerShell 7：

- 若 `pwsh.exe` 存在，則執行 PowerShell 7。
- 否則，執行 Windows PowerShell 5.1。

### MySQL

建議版本：MySQL 5.7

Docker 模式：
- Docker Desktop 或 Docker Engine
- 執行中的 MySQL 容器
- 容器內可使用 `mysqldump`

本機模式：
- Windows 上已安裝 MySQL
- MySQL bin 目錄中有 `mysqldump.exe`

## 3. 設定

所有設定皆在 `backup_mysql.bat` 中管理。

```bat
REM MySQL 設定

set "MYSQL_CONTAINER=mysql"
set "MYSQL_HOST=127.0.0.1"
set "MYSQL_PORT=3306"
set "MYSQL_DATABASE=db"
set "MYSQL_USER=root"
set "MYSQL_PASSWORD=xxxx"

REM 本機 MySQL 設定

set "MYSQL_BIN_PATH=C:\Program Files\MySQL\MySQL Server 5.7\bin"

REM 備份設定

set "BACKUP_FOLDER=C:\backup"
set "DAYS_TO_KEEP=30"

REM 排程工作設定

set "TASK_NAME=MySQLBackupManager"
```

### 設定參數

| 參數 | 說明 |
|------|------|
| MYSQL_CONTAINER | Docker MySQL 容器名稱 |
| MYSQL_HOST | MySQL 伺服器主機名稱或 IP |
| MYSQL_PORT | MySQL 伺服器連接埠 |
| MYSQL_DATABASE | 要備份的資料庫 |
| MYSQL_USER | MySQL 使用者名稱 |
| MYSQL_PASSWORD | MySQL 密碼 |
| MYSQL_BIN_PATH | 本機 MySQL bin 目錄 |
| BACKUP_FOLDER | 備份目的地 |
| DAYS_TO_KEEP | 備份保留天數 |
| TASK_NAME | Windows 排程工作名稱 |

**注意：**

`MYSQL_HOST` 是 mysqldump 所使用的連線位址。

- Docker 模式：容器內部可存取的位址。
- 本機模式：Windows 上可存取的位址。

## 4. 使用方式

### 命令列參數

| 參數 | 說明 |
|------|------|
| --mode=docker | Docker MySQL 模式 |
| --mode=local | 本機 MySQL 模式 |
| --local-mysql=PATH | 本機 MySQL bin 目錄 |
| --install | 註冊為每日排程工作 |
| --uninstall | 移除排程工作 |
| --time=HHMM | 每日備份時間（搭配 --install 使用） |
| --rollback | 從備份檔案還原資料庫 |
| --rollback=FILE | 指定備份檔案還原資料庫 |

### 4.1 互動模式

執行：

```bat
backup_mysql.bat
```

首先會顯示動作選單：

```text
==========================================
         MySQL Backup Manager
==========================================

Please select action:

  0 : Backup MySQL
  1 : Restore backup SQL

Select action [0/1]:
```

選項：

- `0`：執行備份
- `1`：從備份檔案還原資料庫

接著選擇 MySQL 連線模式：

```text
==========================================
       Select MySQL Connection Mode
==========================================

Please select backup mode:

  0 : Docker MySQL
  1 : Local MySQL

Select mode [0/1]:
```

選項：

- `0`：Docker MySQL
- `1`：本機 MySQL

在本機模式中，若預設 MySQL 路徑無效，程式會要求輸入 MySQL bin 目錄。

選擇模式（及路徑）後，程式會詢問是否註冊為排程工作：

```text
==========================================
       Scheduled Task Setup
==========================================

Register as a daily scheduled task?

  Y : Yes, register and exit
  N : No, run backup now

Register scheduled task? [Y/N]:
```

選擇 `Y` 後，輸入每日備份時間（HHMM 格式）：

```text
Enter daily backup time in HHMM format:
  Example: 0000 = 12:00 AM (midnight)
  Example: 0300 = 03:00 AM
  Example: 1430 = 02:30 PM

Backup time (HHMM):
```

選擇 `N` 則立即執行備份。

### 4.2 Docker 模式

```bat
backup_mysql.bat --mode=docker
```

替代寫法：

```bat
backup_mysql.bat --mode=0
```

### 4.3 本機 MySQL 模式

使用預設 MySQL 路徑：

```bat
backup_mysql.bat --mode=local
```

替代寫法：

```bat
backup_mysql.bat --mode=1
```

### 4.4 指定本機 MySQL 路徑

```bat
backup_mysql.bat --mode=local --local-mysql="C:\Program Files\MySQL\MySQL Server 5.7\bin"
```

其他範例：

```bat
backup_mysql.bat --mode=local --local-mysql=C:\mysql\bin
```

`--local-mysql` 必須指向包含 `mysqldump.exe` 的目錄。

### 4.5 還原備份（互動式）

```bat
backup_mysql.bat --rollback --mode=docker
```

程式會列出備份目錄中所有可用的 SQL 檔案，讓您選擇要還原的檔案：

```text
==========================================
        Available Backup Files
==========================================

    0 : db_20261204_120000_123.sql  (1024.5 KB, 2026-12-04 12:00:00)
    1 : db_20261203_030000_456.sql  (980.2 KB, 2026-12-03 03:00:00)

Select file number to restore:
```

選擇檔案後，必須輸入 `YES` 確認還原。

### 4.6 還原指定備份檔案

```bat
backup_mysql.bat --rollback="C:\backup\db_20261204_120000_123.sql" --mode=docker
```

本機 MySQL 模式：

```bat
backup_mysql.bat --rollback="C:\backup\db_20261204_120000_123.sql" --mode=local
```

**注意：** 還原操作會覆寫目標資料庫中的資料。執行前需要輸入 `YES` 確認。

### 4.7 安裝排程工作（命令列）

註冊 Docker 模式的每日排程工作，於凌晨 3 點執行：

```bat
backup_mysql.bat --install --mode=docker --time=0300
```

註冊本機 MySQL 模式，於凌晨 12 點（午夜）執行：

```bat
backup_mysql.bat --install --mode=local --time=0000
```

指定自訂 MySQL 路徑：

```bat
backup_mysql.bat --install --mode=local --local-mysql="C:\Program Files\MySQL\MySQL Server 5.7\bin" --time=0300
```

工作以最高權限執行，每日於指定時間自動啟動。

重新執行 `--install` 並指定不同的 `--time`，將會更新現有排程。

**注意：** 註冊排程工作需要系統管理員權限。

### 4.8 移除排程工作

```bat
backup_mysql.bat --uninstall
```

此命令會從 Windows 工作排程器中移除已註冊的排程工作。

**注意：** 移除排程工作需要系統管理員權限。

## 5. 備份流程

```text
backup_mysql.bat
       |
       v
解析命令列參數
       |
       +-- --uninstall? --> 移除排程工作 --> 結束
       |
       v
選擇動作（備份 / 還原）
       |
       v
選擇 Docker / 本機模式
       |
       v
驗證設定
       |
       +-- --rollback? --> 還原 SQL --> 結束
       |
       +-- --install / 互動式安裝?
       |       |
       |       v
       |   註冊排程工作 --> 結束
       |
       v
偵測 PowerShell 版本
       |
       +----------------------+
       |                      |
       v                      v
 PowerShell 7          PowerShell 5.1
       |                      |
       +----------+-----------+
                  |
                  v
             執行備份
                  |
                  v
           驗證備份檔案
                  |
                  v
            清除舊檔案
                  |
                  v
               完成
```

## 6. 備份檔案命名

備份檔案使用以下命名規則：

```text
資料庫名稱_YYYYMMDD_HHMMSS.sql
```

範例：

```text
db_20261204_120000.sql
```

備份目的地：

```text
D:\sql_backup\
```

## 7. 備份選項

使用以下 mysqldump 選項：

| 選項 | 說明 |
|------|------|
| --default-character-set=utf8mb4 | UTF-8 MB4 字元集 |
| --single-transaction | InnoDB 一致性交易快照 |
| --quick | 逐列擷取資料 |
| --routines | 備份預存程序與函式 |
| --triggers | 備份觸發器 |
| --events | 備份排程事件 |
| --hex-blob | 以十六進位匯出二進位資料 |

**注意：** `--single-transaction` 無法保證非交易式儲存引擎（如 MyISAM）的一致性備份。備份期間應避免結構變更。

## 8. 自動清除

預設設定：

```bat
set "DAYS_TO_KEEP=30"
```

備份成功後，超過設定保留天數的舊 SQL 檔案會自動刪除。

範例：保留 60 天的備份。

```bat
set "DAYS_TO_KEEP=60"
```

## 9. 排程工作

### 自動註冊

使用 `--install` 自動註冊 Windows 排程工作：

```bat
backup_mysql.bat --install --mode=docker --time=0300
```

此命令會建立名為 `MySQLBackupManager`（可透過 `TASK_NAME` 設定）的排程工作，每日於指定時間以最高權限執行。

若要變更排程時間，重新執行 `--install` 並指定新的 `--time` 值，現有排程將被覆寫。

移除排程工作：

```bat
backup_mysql.bat --uninstall
```

### 手動註冊

備份腳本也可透過 Windows 工作排程器手動設定排程。

程式：

```text
D:\backup_mysql.bat
```

Docker 模式參數：

```text
--mode=docker
```

本機 MySQL 模式參數：

```text
--mode=local --local-mysql="C:\Program Files\MySQL\MySQL Server 5.7\bin"
```

### 建議設定

- 設定每日排程。
- 確保備份前 Docker 已啟動。
- 確保排程帳號有 Docker 存取權限。
- 確保備份目錄可寫入。
- 使用具備適當權限的帳號。
- 以最高權限執行，確保 Docker 存取。

## 10. 疑難排解

### PowerShell 7 未安裝

程式會自動改用 Windows PowerShell 5.1。

### Docker 容器未執行

檢查 Docker 容器：

```bat
docker ps
```

確認 `MYSQL_CONTAINER` 中的容器名稱。

### 找不到 mysqldump.exe

確認 `MYSQL_BIN_PATH`。

該目錄必須包含：

```text
mysqldump.exe
```

### 備份失敗

請檢查：

- MySQL 使用者名稱與密碼
- MySQL 主機與連接埠
- 資料庫名稱
- Docker 容器狀態
- MySQL 權限
- 備份目錄權限

### 備份檔案為空

檢查 mysqldump 是否成功完成，以及 MySQL 帳號是否具備足夠權限。

### 排程工作註冊失敗

- 確認以系統管理員身分執行。
- 確認時間格式為有效的 HHMM（例如 `0300` 表示凌晨 3 點）。
- 檢查排程工作是否已存在：`schtasks /query /tn "MySQLBackupManager"`

### 排程工作未執行

- 開啟工作排程器，確認工作已啟用。
- 檢查工作歷程記錄中的錯誤詳情。
- 確認使用者帳號有權限執行該工作。
- Docker 模式下，確保 Docker Desktop 隨 Windows 自動啟動。

## 11. 安全注意事項

1. `MYSQL_PASSWORD` 以明文儲存在 BAT 檔中。請限制設定檔的存取權限。
2. 日常備份避免使用不必要的管理員權限。
3. 備份檔案可能包含敏感的資料庫資訊，請妥善保護。
4. 定期測試資料庫還原。
5. 在其他磁碟或遠端儲存保留額外副本。
6. 避免在共用腳本或日誌中暴露 MySQL 憑證。

## 12. 版本資訊

| 元件 | 版本 |
|------|------|
| MySQL | 5.7 |
| PowerShell | 7 / 5.1 |
| 平台 | Windows |
| 備份引擎 | mysqldump |
| 儲存格式 | SQL |

---

**MySQL 備份管理工具**

Docker MySQL / 本機 MySQL

PowerShell 7 / Windows PowerShell 5.1
