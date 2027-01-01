# QQ飞车离线版 Mac mini + Parallels Desktop 实机测试交接文档

- 生成时间：2026-12-19
- 目标读者：Mac 上的测试 agent
- 源环境：Windows 11 x64 主机，游戏目录位于 `D:\TXTrash\QQ飞车 最新熔炉系列 单机版 已修复紫钻训练场+影子挑战`
- 当前状态：文档生成时 Windows 源主机上的服务器、启动器、游戏正在运行；2026-12-20 已从源主机和游戏目录彻底清除 ACE（AntiCheatExpert）组件，当前源主机未运行游戏/服务器。**不要修改或停止源主机上的任何进程/文件**，本文件用于把游戏复制到 Mac 虚拟机后做独立实机测试。

---

## 0. 给 Mac Agent 的任务摘要

在 Mac mini（Apple Silicon，用户称 M6）+ Parallels Desktop 的 **Windows 11 ARM64 虚拟机**里：

1. 复制整个离线游戏目录（约 55.5GB，ACE 清理前约 55.95GB）到虚拟机内部磁盘；
2. 重新做 Defender 排除、VC++ 运行库、MySQL 初始化；
3. 启动本地服务器，确认监听 `27015` / `27016`；
4. 启动离线启动器，确认能登录、进大厅、进房间、开始比赛；
5. 记录成功/失败点、日志、截图、进程树、网络连接；
6. 如果失败，按本文档的排查顺序定位是：`version.dll` 保护壳兼容性、图形 DX9/PhysX、MySQL、启动器注册表/权限、还是其他问题。

**核心结论：这个离线版是用户态实现，不依赖 x86 内核反作弊驱动，理论上适合 Windows 11 ARM64 的 x64/x86 仿真；最大风险是 `version.dll` 的商业保护壳和 Parallels 的 DX9/PhysX 图形兼容性。**

---

## 1. 不要做的事

- 不要在 Apple Silicon 的 Parallels Desktop 里尝试安装 x86/x64 Windows；PD 在 Apple Silicon 上只能运行 **Windows 11 ARM64**。
- 不要把游戏放在 macOS 共享目录里运行；56GB 的 VFS 文件和文件锁在共享目录下容易出问题，必须放进虚拟机内部虚拟磁盘。
- 不要在复制前跳过 Defender 排除；`version.dll` 会被 Windows Defender 识别为 `Trojan:Win32/Ravartar!rfn` 并隔离。
- 不要注入或运行 `服务器\bin\myHookConnect_64.dll`；它的目标 IP 是外网 `101.43.73.50`，不是离线版使用的 `127.0.0.1`。
- 不要关闭服务器黑窗口；启动后它会停在“启动飞车服务端”约 90 秒，这是建立 MySQL 连接池，不是卡死。
- 不要在服务器控制台里点击/拖拽选中文本；会触发 QuickEdit 暂停服务器。测试前先关闭 QuickEdit。
- 不要只启动 `GameApp.exe` 而关掉启动器；启动器负责账号、事件、共享内存和注册/登录通信，必须保持运行。
- 不要修改 Windows 源主机上的任何内容；所有测试在 Mac 虚拟机副本中进行。

---

## 2. 源环境与关键文件

### 2.1 目录结构

```text
游戏根目录/
├─ QQ飞车单机版/
│  ├─ 点这个 别乱点.exe              # x64 启动器/账号界面/注入器
│  ├─ QQSpeedLauncher.exe           # 官方启动器（离线流程主要用上面的“点这个”）
│  ├─ DirSvrInfo1.ini               # 离线账号配置 [ServerInfo1] user/pwd
│  ├─ User.db / Player.db           # 加密/非明文本地数据库（不是主数据源）
│  ├─ Releasephysx27_64/
│  │  ├─ GameApp.exe                # x64 游戏客户端
│  │  ├─ version.dll                # x64 加壳代理 DLL，离线补丁核心
│  │  ├─ CefProcess109/             # CEF 聊天/网页
│  │  └─ ...
│  ├─ Errors/脚本错误.txt            # 客户端 Lua 错误日志
│  └─ ...
├─ 服务器/
│  ├─ 环境配置器.exe                  # x64，.NET，安装/配置 MySQL
│  ├─ 所需替换的数据库/
│  │  ├─ player.sql                 # 13MB，玩家库
│  │  └─ user.sql                   # 51KB，账号库
│  └─ bin/
│     ├─ 点我启动服务器 别乱点.exe     # x86 32 位本地服务器
│     ├─ mysql.ini                  # MySQL 连接池配置（当前 poolsize=20）
│     ├─ Config/
│     │  ├─ config.yml              # 服务器 IP/端口配置
│     │  └─ ASpeedConfig.yml        # 游戏配置
│     ├─ Logs/                      # 服务器日志，GBK 编码
│     ├─ myHookConnect_64.dll       # x64 旧 hook，指向外网 101.43.73.50，不要用
│     └─ myHookConnect2_64.dll      # x64 MinHook 测试版，指向 1.2.3.4
└─ GMTool/
   └─ operation_log.json            # GM 发道具日志
```

### 2.2 关键文件哈希（SHA-256）

| 文件 | 大小 | SHA-256 |
|---|---:|---|
| `QQ飞车单机版\Releasephysx27_64\version.dll` | 16,822,272 | `82BB1933F98A96367784D62F8B40C635C30B9A3D70280463868A8803E3A8CC3B` |
| `QQ飞车单机版\Releasephysx27_64\GameApp.exe` | 977,024 | `4028BC93F1264699177BD17B70867C27335F2F8F34A4ADF494221E239E91D90B` |
| `QQ飞车单机版\QQSpeedLauncher.exe` | 5,520,936 | `1ADDB2D9F6E7F81D66F9FF6C6499BD2A4280E82866073F744E54177F4BF8098C` |
| `QQ飞车单机版\点这个 别乱点.exe` | 410,112 | `DE7AF38A14FC71545F867E2752F194A2DBA4FBF25B318573216DA8656AEB4025` |
| `服务器\bin\点我启动服务器 别乱点.exe` | 3,267,584 | `E02A6591A9973B804BBE8533F415A06C9E54E6EF80D5B77ADAD0CCE5CBFD9633` |
| `服务器\bin\myHookConnect_64.dll` | 159,232 | `5E4988190BA2D327281382161363228A037A211904D1C80DAC8FF7955BFA13F9` |
| `服务器\bin\myHookConnect2_64.dll` | 181,760 | `6CFE0E2E8FBA5B1876B08A601CB73F13BEDED578880626B2B5D34DFB78B5689F` |

### 2.3 文件大小

- 整个游戏目录约 **55.5 GB**（2026-12-20 清理 ACE 前约 55.95 GB，游戏目录内 ACE 残留约 498 MB 已删除）。
- 虚拟机磁盘建议至少 **100GB**，实际建议 **120GB+**。

---

## 3. 已确认的离线工作原理

### 3.1 总体链路

```text
点这个 别乱点.exe（x64，启动器/账号界面）
   ├─ 读写 .\DirSvrInfo1.ini 的 [ServerInfo1] user/pwd
   ├─ 检查当前目录/注册表 HKCU\Software\Tencent\QQ飞车\SYS
   ├─ 创建事件 RunSpeedGameEvent_<PID>
   ├─ 创建共享内存映射
   ├─ ShellExecuteExW 启动 GameApp.exe
   ├─ 尝试注入 MySpeedHook.dll（当前不存在，实际是空操作）
   └─ 账号对话框通过 TCP 连接 127.0.0.1:27015 做注册/登录通信

GameApp.exe（x64）
   ├─ 加载同目录 version.dll（代理 + 离线补丁）
   ├─ version.dll 引用 Network.dll / Top-Kart.dll / ws2_32.dll / connect / 127.0.0.1
   └─ 把客户端网络重定向到本地服务器 127.0.0.1:27015

点我启动服务器 别乱点.exe（x86 32 位）
   ├─ HPSocket TCP/UDP：27015 游戏协议
   ├─ HTTP：27016（CEF 聊天/网页）
   └─ MySQL 127.0.0.1:3306
        ├─ user 库：账号、封禁、注册码
        └─ player 库：玩家、背包、车辆、排位等
```

### 3.2 `version.dll`：离线补丁核心

文件：`QQ飞车单机版\Releasephysx27_64\version.dll`

- 架构：x64。
- 大小：16,822,272 字节。
- 导出：17 个标准 `version.dll` API，都是 `jmp qword ptr [rip+...]` 形式的转发桩，说明它代理系统 `version.dll`。
- 节区：`.text`/`.rdata`/`.data`/`.pdata` 原始大小为 0（运行时解包），`.cTS` 约 10MB 虚拟化代码，`.Ep` 约 16.8MB 高熵保护节。
- 解包后的 `.rdata` 关键字符串（RVA）：

| 字符串 | RVA | 含义 |
|---|---|---|
| `Network.dll` | `0x6428` | 游戏网络模块 |
| `Top-Kart.dll` | `0x6440` | 游戏核心引擎模块 |
| `127.0.0.1` | `0x6460` | 本地重定向目标 |
| `ws2_32.dll` | `0x6470` | Winsock |
| `connect` | `0x6488` | Winsock connect 函数名 |
| `version.dll` | `0x6498` | 系统代理 DLL 名 |

- 解包后的字符串里没有 `101.43.73.50` 或其他外网 IP。
- 核心逻辑在 `.cTS` 虚拟化节中，静态无法直接看到具体 hook 的函数；但字符串组合高度表明：它 hook/修改 `Network.dll`、`Top-Kart.dll` 和 Winsock `connect`，把官方网络连接重定向到 `127.0.0.1`，并可能处理登录/校验绕过。
- 因为 `version.dll` 是商业保护壳/虚拟化代码，在 Windows 11 ARM64 的 x64 仿真下是否能正常解包、反调试/反 VM 检查是否通过，是 Mac 实机测试的最大未知项。

### 3.3 启动器 `点这个 别乱点.exe` 的细节

文件：`QQ飞车单机版\点这个 别乱点.exe`，x64，410,112 字节。

反汇编确认：

1. **游戏目录检查**
   - 检查当前目录是否有游戏文件；
   - 不对则读取 `HKCU\Software\Tencent\QQ飞车\SYS` 的 `path` 值，弹“运行目录不正确, 但我们找到了正确的目录”；
   - 找不到则弹“无法找到游戏”。
   - 迁移到新虚拟机时，若启动器报目录错误，把注册表 `path` 指向离线 `QQ飞车单机版` 目录。

2. **事件与共享内存**
   - 创建事件 `RunSpeedGameEvent_<启动器PID>`；
   - 创建共享内存映射，失败会弹“共享内存建立失败 / 共享内存映射失败”。

3. **启动游戏**
   - 用 `ShellExecuteExW` 启动 `GameApp.exe`；
   - 启动器本身会一直运行，不能关。

4. **尝试注入 `MySpeedHook.dll`**
   - `VirtualAllocEx` + `WriteProcessMemory` 写入字符串 `MySpeedHook.dll`；
   - `GetModuleHandleW` / `GetProcAddress` 找 `LoadLibraryW`；
   - `CreateRemoteThread` 让目标进程加载 `MySpeedHook.dll`；
   - **但 `MySpeedHook.dll` 实际不存在**：游戏目录、System32、SysWOW64、Temp、用户目录均未找到；
   - 启动器只检查 `CreateRemoteThread` 是否成功，不检查远程线程 `LoadLibraryW` 的返回值，所以 DLL 不存在时不会弹“注入失败”，游戏继续运行；
   - 因此这个注入是死代码/遗留逻辑，真正离线补丁是 `version.dll`。

5. **账号对话框**
   - 打开时用 `GetPrivateProfileStringA` 从 `.\DirSvrInfo1.ini` 的 `[ServerInfo1]` 读取 `user` / `pwd` 填入界面；
   - 点击确定时用 `WritePrivateProfileStringA` 写回 `DirSvrInfo1.ini`；
   - 创建 TCP socket，连接 `127.0.0.1:27015`，用 `WSAAsyncSelect` 监听窗口消息 `0x8001`，用于向本地服务器发送注册/登录请求；
   - 服务器端对应 `UserDB_Register` / `UserDB_Register2` 逻辑；
   - 启动器还会扫描 `GameApp.exe` 进程，配合事件/共享内存与游戏同步。

6. **启动器必须保持运行**
   - 当前 Windows 主机上 `点这个 别乱点.exe` 与 `GameApp.exe` 同时在运行；
   - 只启动 `GameApp.exe` 而不运行启动器，可能导致账号/事件/共享内存状态缺失。

### 3.4 本地服务器

文件：`服务器\bin\点我启动服务器 别乱点.exe`，x86 32 位，3,267,584 字节。

- 导入：`HPSocket.dll`、`mysqlcppconn-7-vs14.dll`、`WinHTTP.dll`、`sqlite3.dll`、`libcrypto-1_1.dll` 等。
- 监听：
  - `27015`：游戏 TCP/UDP 协议；
  - `27016`：HTTP，给 CEF 聊天/网页使用。
- 连接 MySQL：`127.0.0.1:3306`。
- 服务器日志字符串中可见：`ConnectionPool Error`、`getConnection Error`、`SELECT VipFlag... FROM Player WHERE Uin=?`、`UserDB_Register`、`INSERT INTO User ...`、`http://127.0.0.1:27016/chatroom_enhanced.html?uin=%u` 等。
- 日志目录：`服务器\bin\Logs\YYYYMMDDHHMMSS_log.txt`，**GBK 编码**，服务器运行时会保持文件打开。

### 3.5 MySQL 数据与账号

当前 Windows 主机上的 MySQL 8.0（`MySQL80`，127.0.0.1:3306）数据：

- `user` 库 `user` 表只有一条账号：
  ```text
  Uin=105
  Name=1
  Password=1
  IP=127.0.0.1
  isban=0
  ```
- `player` 库 `baseinfo` / `player` 表的玩家 Uin 是 `10105`，对应账号 Uin `105` 加 `10000` 的映射。
- 服务器日志登录行示例：
  ```text
  [玩家登陆][Uin:10105][账号:1][密码:1][Ip:127.0.0.1]
  ```
- `player.item` 表存背包/车辆；`GMTool` 直接向 `item` 表插入车辆/道具，`operation_log.json` 记录发放日志；游戏通过服务器推送的 `OnNotifyAddItem` 更新背包。
- `User.db` / `Player.db` 文件头是随机字节，不是明文 SQLite，疑似 SQLCipher 或自定义加密；实际主数据在 MySQL。

### 3.6 `DirSvrInfo1.ini`

当前内容：

```ini
[ServerInfo1]
user=1
pwd=1
```

- 启动器账号对话框会读写这两个值；
- 客户端登录使用账号 `1` / 密码 `1`；
- 如果登录失败，先确认这两个值没有被改掉。

### 3.7 `mysql.ini`（当前已调整）

文件：`服务器\bin\mysql.ini`

```ini
[database_player]
poolsize=20
host=localhost
user=root
password=123456
database=player
[database_user]
poolsize=20
host=localhost
user=root
password=123456
database=user
```

- 原始值是 `poolsize=10`；
- 之前出现 `[数据库缺失连接:player]`（MySQL 连接池耗尽），已改为 20；
- 备份文件：`mysql.ini.bak-before-pool20`；
- 连接池建立是逐条进行的，`poolsize=20` 启动约 **90 秒** 才能开始监听 27015/27016；
- 不要把 poolsize 改得更大（如 50）——启动会线性变慢，之前 poolsize=50 时启动超过数分钟仍未监听。

### 3.8 反作弊情况（ACE 已清除）

2026-12-20 已在源主机彻底清除 ACE（AntiCheatExpert）组件：

- 删除服务/驱动：
  - `ACE-ADVT`
  - `ACE-BASE`
  - `ACE-CORE104`
  - `ace-game-0`
  - `ACE-SSC-DRV64`
  - `AntiCheatExpert Protection`
  - `AntiCheatExpert Service`
- 删除目录：
  - `C:\Program Files\AntiCheatExpert`
  - `C:\ProgramData\AntiCheatExpert`
- 删除驱动文件：
  - `C:\Windows\System32\drivers\ACE-ADVT.sys`
  - `C:\Windows\System32\drivers\ACE-BASE.sys`
- 删除卸载注册表项：
  - `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\AntiCheatExpert`
- 删除游戏目录内 ACE 残留：
  - `QQ飞车单机版\Releasephysx27\AntiCheatExpert`
  - `QQ飞车单机版\Releasephysx27_64\AntiCheatExpert`
  - `ACE-Helper.exe` / `ACE-Helper.dat`
  - `ACE-*.dll` / `ace-ats32.dll`
  - `TGuard\ace-ats32.dll`、`TGuard\aceats.dll`、`TGuard\ACECheck.dll`
  - 合计约 **498 MB**

清理后验证：

- ACE 服务/驱动注册表键：0 个；
- `C:\Program Files` / `C:\ProgramData` / `C:\Windows\System32\drivers` 中 ACE 文件：0 个；
- 游戏目录 ACE 残留：0 个；
- Temp、Prefetch、DriverStore、INF、事件日志源、用户目录中未发现 ACE 残留；
- 运行中的 ACE 进程：无；
- 计划任务中无 ACE 项。

当前源主机上剩余的非 ACE 旧腾讯反作弊文件（离线版不加载）：

- `TGuard` 目录中的 `TGuard.exe`、`TerSafe.dll`、`BugTrace.dll`、`TP3Helper.exe` 等（TGuard/TerSafe，不属于 ACE）；
- `KeyCrypt.sys` / `ServiceInstaller.exe`（旧版 x86 驱动，未安装/未运行）；
- 如果也要清除这些非 ACE 残留，需要另行确认。

离线版运行时不依赖反作弊：实际进程树只有 `GameApp.exe`、`QQSpeedMonitor.exe`、`QQSpeedCefProcess.exe`、`QQSpeedChatBrowser.exe`、启动器、服务器。

注意：Mac 虚拟机复制的是清理后的游戏目录，不应再出现 `AntiCheatExpert`、`ACE-Helper`、`ACE-*.dll`、`SGuard` 文件；如果出现，说明复制的是旧副本。

待确认：`GameApp.exe` 的模块列表在源主机上即使提权读取也显示 `N/A`，可能有系统保护限制访问；但从启动链看离线版不依赖独立反作弊进程。

### 3.9 关于 `服务器\bin\myHookConnect_64.dll` 的重要警告

`服务器\bin\myHookConnect_64.dll` 是一个未加壳的 MinHook `connect` 钩子，反汇编确认其逻辑：

- 钩住 `connect`；
- 只处理 `AF_INET`；
- 对端口 **10000～27015** 的连接重定向到 `101.43.73.50:27015`；
- 对端口 **10159** 和 **10443** 直接返回 `WSAECONNREFUSED`（10061）；
- 目标 IP `101.43.73.50` 是外网地址。

结论：

- 这是旧版/远程版遗留的 hook，**不是当前离线版使用的补丁**；
- 当前服务器是 x86，无法加载 x64 DLL；启动器也不引用它；
- 当前离线版实际使用的是 `version.dll`，其目标字符串只有 `127.0.0.1`；
- 迁移到 Mac 时不要把 `myHookConnect_64.dll` 注入任何进程，避免把游戏连接导向外网；
- `myHookConnect2_64.dll` 是 MinHook 测试版，目标字符串为 `1.2.3.4`，同样不是离线版依赖。

---

## 4. Windows 源主机上已做的改动（仅记录，不要重复改源主机）

1. **Defender 排除**
   - 已给游戏根目录添加文件夹排除；
   - 已给主要 exe 添加进程排除；
   - `version.dll` 曾被杀毒隔离为 `Trojan:Win32/Ravartar!rfn`，已从隔离区恢复；
   - 源主机上 `version.dll` 可读、游戏可运行。
   - 这些排除不会随游戏文件夹复制到新虚拟机，**Mac 虚拟机里要重新添加**。

2. **MySQL 连接池**
   - `服务器\bin\mysql.ini` 的 `poolsize` 从 10 改为 20；
   - 备份：`mysql.ini.bak-before-pool20`。

3. **控制台快速编辑**
   - 已设置 `HKCU\Console\QuickEdit=0`；
   - 当前服务器控制台模式已清除 `ENABLE_QUICK_EDIT_MODE`；
   - 新虚拟机里需要重新关闭 QuickEdit。

4. **网络锁定**
   - 之前做过防火墙出站封锁，但用户要求回退，已经移除相关规则/脚本/配置；
   - 当前源主机没有 `QQSpeedOffline` 防火墙规则；
   - `服务器\bin\Config\config.yml` 已恢复原配置：第 17/33 行 `IP: "127.0.0.1"`，第 26/36 行 `IP: "0.0.0.0"`；
   - 不要把这个离线版当成“已经强制零外联”；CEF 代码里仍有 `game.gtimg.cn`、`speed.qq.com`、`update.googleapis.com` 等外网 URL，只是离线游玩不依赖它们。

5. **当前运行状态（交接时）**
   - `GameApp.exe` PID 36596；
   - 启动器 `点这个 别乱点.exe` PID 33376；
   - 服务器 `点我启动服务器 别乱点.exe` PID 13332；
   - 服务器已监听 27015/27016，在线人数 1，用户正在正常游玩。
   - PID 会变化，仅说明交接时状态；**不要操作源主机**。

---

## 5. Mac 虚拟机准备

### 5.1 虚拟机配置

- 主机：Mac mini（Apple Silicon，用户称 M6）。
- 虚拟化：Parallels Desktop 最新版。
- 客户机：**Windows 11 ARM64**（24H2 或更新版本，带 x64 仿真/Prism）。
- 内存：建议 16GB；最低 8GB（8GB 会比较紧张）。
- CPU：4～6 个 vCPU。
- 磁盘：100GB 以上，建议 120GB+。
- 不要把游戏放在 macOS 共享目录；放进虚拟机内部磁盘。

### 5.2 确认 Windows 架构

在 Windows 虚拟机 PowerShell 中：

```powershell
Get-CimInstance Win32_OperatingSystem | Select-Object OSArchitecture
$env:PROCESSOR_ARCHITECTURE
[Environment]::Is64BitOperatingSystem
```

预期：`ARM64`、`ARM64`、`True`。

如果显示 `AMD64`/`x64`，说明不是 Windows 11 ARM64，方案不适用。

### 5.3 复制游戏前：先加 Defender 排除

**先加排除，再复制游戏**，否则 `version.dll` 可能在复制/解压时被隔离。

以管理员 PowerShell 执行（路径按实际调整）：

```powershell
Add-MpPreference -ExclusionPath 'C:\Games\QQSpeed'
```

然后把整个游戏目录复制到虚拟机内部路径，例如：

```text
C:\Games\QQSpeed\
├─ QQ飞车单机版\
├─ 服务器\
├─ GMTool\
└─ ...
```

复制完成后验证 `version.dll` 存在且哈希匹配：

```powershell
$p = 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\version.dll'
Get-Item -LiteralPath $p | Select-Object FullName,Length
Get-FileHash -Algorithm SHA256 -LiteralPath $p
```

预期：

```text
Length = 16822272
SHA256 = 82BB1933F98A96367784D62F8B40C635C30B9A3D70280463868A8803E3A8CC3B
```

如果 `version.dll` 缺失或被杀毒隔离：

1. 先确认排除路径已生效；
2. 从源副本重新复制 `version.dll`；
3. 如果使用 Windows Defender，可尝试：
   ```powershell
   & "$env:ProgramFiles\Windows Defender\MpCmdRun.exe" -Restore -FilePath "C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\version.dll"
   ```
   （路径/隔离记录按实际调整）

### 5.4 安装运行库

- 运行游戏目录里自带的 VC++ 运行库安装包（`VC_redist.x64.exe`、`VC_redist.x86.exe`，如有）；
- 如果缺少，安装 Microsoft Visual C++ 2015-2022 Redistributable x64 和 x86；
- `服务器\环境配置器.exe` 是 x64 .NET 程序；Windows 11 通常自带 .NET Framework 4.8，如提示缺少 .NET 再安装。

### 5.5 MySQL 初始化

首选方案：以管理员身份运行：

```text
C:\Games\QQSpeed\服务器\环境配置器.exe
```

它通常会：

- 安装/配置 MySQL 8.0；
- 设置 `root` 密码为 `123456`；
- 创建/导入 `player` 和 `user` 数据库。

验证 MySQL：

```powershell
Get-Service -Name MySQL80 -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue |
  Where-Object { $_.LocalPort -eq 3306 }
```

#### 如果 x64 MySQL 在 ARM64 下安装/启动失败

改用原生 ARM64 MySQL 8.0（或 MariaDB ARM64），手动导入：

```powershell
$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
& $mysql -uroot -p123456 -e "CREATE DATABASE IF NOT EXISTS player CHARACTER SET utf8mb4; CREATE DATABASE IF NOT EXISTS user CHARACTER SET utf8mb4;"
cmd /c "`"$mysql`" -uroot -p123456 player < `"C:\Games\QQSpeed\服务器\所需替换的数据库\player.sql`""
cmd /c "`"$mysql`" -uroot -p123456 user < `"C:\Games\QQSpeed\服务器\所需替换的数据库\user.sql`""
```

导入后确认：

```powershell
& $mysql -uroot -p123456 -e "SELECT Uin,Name,Password,IP,isban FROM user;" user
& $mysql -uroot -p123456 -e "SELECT COUNT(*) FROM baseinfo; SELECT COUNT(*) FROM player;" player
```

预期至少能看到账号 `Uin=105, Name=1, Password=1`，玩家 Uin `10105`。

### 5.6 注册表游戏路径

启动器会检查当前目录；若当前目录不对，会读：

```text
HKCU\Software\Tencent\QQ飞车\SYS
```

如果启动器提示“运行目录不正确”或“无法找到游戏”，设置：

```powershell
$gameDir = 'C:\Games\QQSpeed\QQ飞车单机版'
New-Item -Path 'HKCU:\Software\Tencent\QQ飞车\SYS' -Force | Out-Null
Set-ItemProperty -Path 'HKCU:\Software\Tencent\QQ飞车\SYS' -Name path -Value $gameDir
Set-ItemProperty -Path 'HKCU:\Software\Tencent\QQ飞车\SYS' -Name setup -Value (Join-Path $gameDir 'QQSpeedLauncher.exe')
```

并尽量直接从 `C:\Games\QQSpeed\QQ飞车单机版` 目录运行启动器。

### 5.7 关闭控制台快速编辑

在启动服务器前执行：

```powershell
Set-ItemProperty -Path 'HKCU:\Console' -Name QuickEdit -Value 0 -Type DWord
```

也可以在服务器控制台窗口标题栏右键 → 属性 → 取消“快速编辑模式”。

### 5.8 网络/防火墙

- 本地服务器监听 `0.0.0.0:27015/27016`，客户端连接 `127.0.0.1:27015`；
- Windows 防火墙可能弹窗，功能测试时允许专用网络即可；
- 功能测试不要求断网；
- 源主机之前的防火墙封锁已按要求回退，当前没有 `QQSpeedOffline` 规则；
- 如果测试目标是“零外联”，按 **8A 节** 用 `QQSpeedOffline` 规则组只阻断游戏/服务器/MySQL 出站，必须保留 loopback（127.0.0.1）通信；
- 注意：`version.dll` 解包字符串只有 `127.0.0.1`，没有外网 IP；CEF 代码里仍有外网 URL，是否会尝试外联取决于 `version.dll` 是否拦截。离线游玩本身不依赖这些外网请求。

---

## 6. 启动与验证

### 6.1 启动服务器

以管理员身份运行：

```text
C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe
```

注意事项：

- 服务器会停留在“启动飞车服务端”约 **90 秒**，因为要建立 20+20 个 MySQL 连接池连接；这是正常现象，不要关闭；
- 等它出现在线人数窗口/端口监听后再进游戏；
- 不要点击/拖拽服务器控制台；
- 服务器窗口标题如果出现 `Select ` 前缀，说明控制台进入选择/暂停模式，需要按 Esc 取消或重新关闭 QuickEdit。

验证端口：

```powershell
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue |
  Where-Object { $_.LocalPort -in 27015,27016 } |
  Select-Object LocalAddress,LocalPort,OwningProcess
```

预期看到 `0.0.0.0:27015` 和 `0.0.0.0:27016`。

验证 MySQL 连接数：

```powershell
$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
& $mysql -uroot -p123456 -e "SHOW GLOBAL STATUS WHERE Variable_name IN ('Threads_connected','Max_used_connections'); SHOW PROCESSLIST;" 2>$null
```

预期：

- `Threads_connected` 约 41（20 player + 20 user + 当前查询）；
- `SHOW PROCESSLIST` 里能看到多个 `player` 和 `user` 的 `Sleep` 连接；
- 不应持续出现 `[数据库缺失连接:player]`。

### 6.2 读取服务器日志

服务器日志是 GBK 编码且运行中保持打开，建议用共享读：

```powershell
$log = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' -File |
  Sort-Object LastWriteTime -Descending | Select-Object -First 1
$fs = [IO.File]::Open($log.FullName, 'Open', 'Read', 'ReadWrite')
try {
  $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::GetEncoding(936))
  $text = $sr.ReadToEnd()
  $sr.Close()
} finally {
  $fs.Close()
}
$text
```

预期开头：

```text
[初始化日志库]
[启动飞车服务端]
```

登录后应出现：

```text
[OnAccept][...][IP:127.0.0.1]
[玩家登陆][Uin:10105][账号:1][密码:1][Ip:127.0.0.1]
```

### 6.3 启动游戏

以管理员身份运行：

```text
C:\Games\QQSpeed\QQ飞车单机版\点这个 别乱点.exe
```

注意事项：

- 如果 UAC 弹窗，请允许；
- 启动器会读取 `DirSvrInfo1.ini` 的 `[ServerInfo1] user/pwd`，当前应为 `user=1`、`pwd=1`；
- 启动器会启动 `GameApp.exe`，并保持自身运行；
- 不要关闭 `点这个 别乱点.exe`；
- 如果弹“注入失败”，通常是启动器权限不足/无法创建远程线程；以管理员身份运行启动器再试。注意：`MySpeedHook.dll` 不存在本身不会导致“注入失败”（启动器不检查远程 LoadLibrary 返回值），所以正常流程下不应看到这个弹窗；
- 如果弹“运行目录不正确”，按 5.6 设置注册表 `path`；
- 如果弹“无法找到游戏”，确认启动器位于 `QQ飞车单机版` 目录，且 `GameApp.exe` 存在于 `Releasephysx27_64` 下。

### 6.4 进程树验证

```powershell
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.Name -match 'GameApp|QQSpeed|点我启动服务器|点这个 别乱点|ACE|TGuard|QQSafeGuarder|GameMaster|ServiceInstaller' } |
  Select-Object ProcessId,ParentProcessId,Name |
  Format-Table -AutoSize
```

预期至少看到：

```text
点我启动服务器 别乱点.exe
点这个 别乱点.exe
GameApp.exe
QQSpeedMonitor.exe
QQSpeedCefProcess.exe
QQSpeedChatBrowser.exe
```

不要求看到 ACE/TGuard/QQSafeGuarder/GameMaster/ServiceInstaller。

### 6.5 功能测试项目

按顺序测试并截图：

1. 启动服务器，确认 27015/27016 监听；
2. 启动启动器，确认账号对话框出现、账号 `1`/密码 `1` 已填入；
3. 点击确定/进入游戏，观察是否能进入大厅；
4. 进入“快速进入/创建房间/高级/立即竞速”等入口；
5. 选择地图（例如“英伦古堡”或其他已有地图），加载并开始比赛；
6. 比赛内操作：起步、漂移、加速、完成一局；
7. 返回大厅，检查背包/车库/车辆显示；
8. 打开聊天/CEF 页面（确认 27016 HTTP 正常）；
9. 连续游玩至少 15 分钟，观察是否掉线/卡死/闪退；
10. 退出游戏，再重新启动一次，确认可重复进入。

### 6.6 已知问题/需要特别观察

1. **`OnResponseMatchLoginSuccess` Lua 错误**
   - 日志：`QQ飞车单机版\Errors\脚本错误.txt`
   - 历史记录：
     ```text
     attempt to index a nil value (field 'integer index')
     ?: in field 'OnResponseMatchLoginSuccess'
     __tmpfunc = UI.children.AppEventHandle.OnResponseLogin2;
     __tmpfunc_ret = -1; if __tmpfunc then __tmpfunc_ret = __tmpfunc(100) end;
     ```
   - 在 Windows 源主机上，2026-12-19 01:01:48 出现过，2026-06-04 旧日志里也出现过；
   - 它可能是客户端原有的 Lua 脚本问题，可能和进入房间/匹配有关，不一定是 MySQL 连接池导致；
   - Mac 测试时记录：是否出现、出现时机、是否导致卡住/掉线/无法开始比赛。

2. **`[数据库缺失连接:player]`**
   - 这是 MySQL 连接池耗尽错误（不是缺数据/缺表）；
   - 源主机之前 poolsize=10 时在 01:02:16、01:03:31、01:06:01、01:06:03 出现；
   - 已改 poolsize=20；
   - Mac 测试时记录是否仍出现、出现频率、当时正在做什么操作；
   - 如果仍频繁出现，可考虑 poolsize=30（注意启动会更慢），或进一步分析连接泄漏/并发峰值。

3. **CEF 外网请求**
   - `QQ飞车单机版\Releasephysx27_64\CefProcess109\debug.log` 曾出现：
     - `http://127.0.0.1:27016/api/heartbeat`
     - `get_private_unread`
     - `chatroom_enhanced.html`
     - 外网 URL：`game.gtimg.cn`、`speed.qq.com`、`update.googleapis.com`
   - 离线游玩不依赖外网 URL；如果测试目标要求零外联，需要额外防火墙/hosts 验证。

4. **`FindPhantomSuitHas` / `UpdatePreScreenSeasonName` / `NewBigEntryInfo`**
   - 这些 Lua 错误在源主机历史日志中也出现过，属于已知客户端脚本问题，记录是否在 Mac 虚拟机复现即可。

5. **GameApp 模块列表不可读**
   - 源主机上即使提权，`tasklist /m /fi "pid eq <GameApp PID>"` 仍显示 `N/A`，`Get-Process ...Modules` 返回 0；
   - 可能有内核驱动/系统保护限制进程访问；
   - 不影响当前离线游玩；Mac 虚拟机中如果同样出现，不要强行注入/调试，先记录现象。

---

## 7. 验收标准

### PASS

- Windows 11 ARM64 虚拟机内 `version.dll` 存在且哈希匹配；
- 服务器成功监听 27015/27016；
- 启动器正常打开，`DirSvrInfo1.ini` 为 `user=1` / `pwd=1`；
- `GameApp.exe` 启动并进入大厅；
- 能进入房间/加载地图/开始比赛，无崩溃；
- 服务器日志出现 `玩家登陆 Uin:10105 账号:1 密码:1`；
- 连续游玩 15 分钟无明显掉线/卡死；
- 没有反复出现 `[数据库缺失连接:player]`；
- 没有 `version.dll` 加载失败、黑屏、DirectX 设备创建失败等致命错误。

### PARTIAL

- 能登录、进大厅，但：
  - 进入房间/匹配时出现 `OnResponseMatchLoginSuccess` 等 Lua 错误导致无法比赛；
  - 图形有花屏/低帧率/PhysX 报错；
  - MySQL 需要手动 ARM64 替代方案；
  - 需要关闭某些画质/特效才能稳定；
- 记录具体卡在哪一步、错误日志、截图、是否可绕过。

### FAIL

- `version.dll` 在 ARM64 仿真下无法加载/解包，游戏启动即崩溃；
- `GameApp.exe` 无法创建图形设备/黑屏；
- 启动器无法找到游戏/无法启动 GameApp；
- 本地服务器无法监听/MySQL 无法运行且 ARM64 替代方案也失败；
- 游戏无法登录或无法进入大厅。

---

## 8. 失败排查与回退

### 8.1 `version.dll` 相关

- 先确认 Defender 排除已生效、文件大小 16,822,272、SHA-256 匹配；
- 检查 Windows 事件查看器 → Windows 日志 → 应用程序，看 `GameApp.exe` 崩溃模块是否涉及 `version.dll`；
- 尝试窗口化/低分辨率启动（如果游戏配置可改）；
- 不要把 `myHookConnect_64.dll` 当作替代补丁注入：它指向外网 `101.43.73.50`，且不包含登录绕过逻辑；
- `myHookConnect2_64.dll` 只是 MinHook 测试版（目标 `1.2.3.4`），也不应当作离线补丁；
- 如果 `version.dll` 确实无法在 ARM64 下运行，记录具体失败点（加载失败/解包崩溃/反调试退出/连接不到 27015），不要盲目替换文件。

### 8.2 MySQL 相关

- 如果 `环境配置器.exe` 失败：改用原生 ARM64 MySQL 8.0，手动导入 `服务器\所需替换的数据库\player.sql` 和 `user.sql`；
- 确认 `mysql.ini` 中 `host=localhost`、`user=root`、`password=123456`、`database=player/user`；
- 确认 `user` 库有账号 `Name=1, Password=1`，`player` 库有 Uin 10105 的数据；
- 如果连接池报错，确认 `poolsize=20` 已生效，且启动后等待 90 秒以上。

### 8.3 图形相关

- 确认 Parallels 的 3D 加速开启；
- 尝试窗口化、降低分辨率、关闭抗锯齿/特效/PhysX；
- 如果黑屏，检查 `GameApp.exe` 是否仍在运行、是否有 DirectX 错误弹窗、事件日志中的崩溃模块；
- 记录 Parallels 版本、macOS 版本、Windows 版本、显卡/显存设置。

### 8.4 启动器/注册表相关

- 确认从 `QQ飞车单机版` 目录运行启动器；
- 按 5.6 设置 `HKCU\Software\Tencent\QQ飞车\SYS` 的 `path`/`setup`；
- 以管理员身份运行启动器；
- 确认 `DirSvrInfo1.ini` 存在且为：
  ```ini
  [ServerInfo1]
  user=1
  pwd=1
  ```

### 8.5 网络隔离（可选）

如果测试要求零外联，见 **8A 节** 的完整 Windows 防火墙配置、验证和回退命令。核心原则：

- 只阻断游戏/服务器/MySQL 相关 exe 的出站，不要全局阻断；
- 不要禁用 Windows 防火墙；
- 必须保留 loopback（127.0.0.1）通信，否则游戏连不上本地服务器；
- 不要把 `myHookConnect_64.dll` 注入到客户端；
- 记录 CEF 是否仍尝试访问 `game.gtimg.cn`、`speed.qq.com`、`update.googleapis.com`。

---

## 8A. Windows 防火墙配置与历史操作记录

### 8A.1 当前源主机状态

- 源主机上之前的网络封锁已经按要求**回退**；
- 当前源主机**没有** `QQSpeedOffline` / `QQSpeedOffline-Test` 防火墙规则组；
- `服务器\bin\Config\config.yml` 已恢复原配置：
  - 第 17/33 行：`IP: "127.0.0.1"`
  - 第 26/36 行：`IP: "0.0.0.0"`
- `C:\ProgramData\MySQL\MySQL Server 8.0\my.ini` 已恢复原配置；
- 之前的 `Lock-Down-GameNetwork.ps1`、`network-lockdown-result.txt`、`网络锁定说明.txt` 已删除；
- 不要在源主机上重新添加这些规则；Mac 虚拟机是全新环境，源主机的防火墙规则不会随游戏目录复制过去。

### 8A.2 之前做过的防火墙操作（历史记录）

为满足“确保不向外部发送内容，同时保留自带服务器内部通信”的要求，曾在源主机上做过一次封锁测试：

- 创建规则组：`QQSpeedOffline`、`QQSpeedOffline-Test`；
- 添加了约 **410 条出站 Block 规则**，覆盖约 **205 个 exe**（游戏相关 exe + `mysqld.exe`）；
- 移除了 4 条 Public Allow 规则；
- 验证结果：
  - 用测试副本 `curl.exe` 访问外网 `1.1.1.1` 被阻断；
  - 同一测试程序访问 `127.0.0.1` 的本地 HTTP 返回 200；
- 随后用户要求回退网络改动：
  - 删除 `QQSpeedOffline` / `QQSpeedOffline-Test` 规则组；
  - 恢复当前服务器 exe 的 2 条 Public Allow 规则；
  - 旧副本路径 `D:\txtrash\飞车\qq马车单机\...` 已不存在，其对应的 2 条规则没有重建；
  - 恢复 `config.yml`、`my.ini` 等配置；
  - 删除封锁脚本、结果日志和说明文件。

> 说明：以上历史只用于解释为什么文档里提到过 `QQSpeedOffline`；当前源主机和 Mac 虚拟机都不应默认启用这些规则，除非测试目标明确要求“零外联”。

### 8A.3 功能测试阶段建议

如果 Mac 上的目标只是验证“能不能正常玩”，**先不要加出站封锁**：

1. 启动服务器，允许 Windows 防火墙对本地服务器 exe 的提示（仅专用网络即可）；
2. 启动启动器和游戏；
3. 确认客户端连接 `127.0.0.1:27015`、CEF 连接 `127.0.0.1:27016`；
4. 如果游戏能登录/进大厅/比赛，再按需做零外联测试。

本地回环（loopback）通常不受 Windows 防火墙出站规则影响；但为了减少变量，功能测试阶段保持默认防火墙即可。

### 8A.4 可选：零外联出站封锁（只阻断游戏相关 exe）

如果测试目标明确要求“游戏/服务器/MySQL 不向外部发送内容”，在 Windows 虚拟机里以管理员 PowerShell 执行。

先定义路径和规则组：

```powershell
$gameRoot = 'C:\Games\QQSpeed'
$group    = 'QQSpeedOffline'

# 清理旧的同名规则，避免重复
Get-NetFirewallRule -Group $group -ErrorAction SilentlyContinue | Remove-NetFirewallRule

# 自动枚举游戏目录内当前用到的 exe
$exeList = @()
$names = @(
  'GameApp.exe',
  'QQSpeedLauncher.exe',
  'QQSpeedMonitor.exe',
  'QQSpeedCefProcess.exe',
  'QQSpeedChatBrowser.exe',
  '点这个 别乱点.exe',
  '点我启动服务器 别乱点.exe'
)
foreach ($n in $names) {
  $exeList += Get-ChildItem -LiteralPath $gameRoot -Recurse -File -Filter $n -ErrorAction SilentlyContinue |
    Select-Object -ExpandProperty FullName
}

# MySQL 也加入出站阻断（只影响它主动外联，不影响本地 3306 监听）
$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysqld.exe'
if (Test-Path -LiteralPath $mysql) { $exeList += $mysql }

$exeList = $exeList | Sort-Object -Unique

foreach ($exe in $exeList) {
  if (Test-Path -LiteralPath $exe) {
    New-NetFirewallRule `
      -DisplayName ("QQSpeedOffline-BlockOut-" + (Split-Path $exe -Leaf)) `
      -Group $group `
      -Direction Outbound `
      -Action Block `
      -Program $exe `
      -Profile Any `
      -Enabled True | Out-Null
  } else {
    Write-Warning "missing: $exe"
  }
}

Get-NetFirewallRule -Group $group |
  Select-Object DisplayName, Direction, Action, Enabled, Profile, Program |
  Format-Table -AutoSize
```

注意：

- 只对游戏/服务器/MySQL 的 exe 添加出站 Block，**不要**全局设置 `DefaultOutboundAction Block`；
- 不要阻断 `powershell.exe`、`curl.exe`、`svchost.exe`、`explorer.exe` 等系统/测试进程；
- 不要禁用 Windows 防火墙服务；
- 如果游戏通过 `127.0.0.1` 连接本地服务器，loopback 不受影响；
- 如果游戏使用虚拟机局域网 IP（而不是 127.0.0.1）连接服务器，出站阻断可能影响连接；此时先确认 `version.dll` 的目标是 `127.0.0.1`，并检查 `Get-NetTCPConnection`；
- 测试副本使用单独规则组（例如 `QQSpeedOffline-Test`），测完删除。

### 8A.5 可选：入站允许（通常不需要）

离线游玩时客户端和服务器都在同一台虚拟机内，客户端走 `127.0.0.1`，**通常不需要入站允许规则**。

只有在需要从虚拟机局域网访问 `27015/27016` 时，才添加仅限专用网络的入站规则：

```powershell
$group = 'QQSpeedOffline'

New-NetFirewallRule -DisplayName 'QQSpeed-27015-TCP-In' -Group $group `
  -Direction Inbound -Action Allow -Protocol TCP -LocalPort 27015 -Profile Private -Enabled True

New-NetFirewallRule -DisplayName 'QQSpeed-27015-UDP-In' -Group $group `
  -Direction Inbound -Action Allow -Protocol UDP -LocalPort 27015 -Profile Private -Enabled True

New-NetFirewallRule -DisplayName 'QQSpeed-27016-TCP-In' -Group $group `
  -Direction Inbound -Action Allow -Protocol TCP -LocalPort 27016 -Profile Private -Enabled True
```

不要给 `Public` 配置文件开放这些端口，除非你明确需要并且知道风险。

### 8A.6 验证防火墙与回环

查看防火墙配置：

```powershell
Get-NetFirewallProfile | Select-Object Name, Enabled, DefaultInboundAction, DefaultOutboundAction
Get-NetFirewallRule -Group 'QQSpeedOffline' -ErrorAction SilentlyContinue |
  Select-Object DisplayName, Direction, Action, Enabled, Profile, Program |
  Format-Table -AutoSize
```

验证本地 27016 HTTP：

```powershell
try {
  $r = Invoke-WebRequest -Uri 'http://127.0.0.1:27016/' -UseBasicParsing -TimeoutSec 5
  "HTTP $($r.StatusCode)"
} catch {
  "HTTP error: $($_.Exception.Message)"
}
```

验证“外网被阻断但 loopback 正常”（使用临时 curl 副本，避免影响系统 curl）：

```powershell
$testDir = 'C:\Games\QQSpeed\_fwtest'
New-Item -ItemType Directory -Path $testDir -Force | Out-Null
Copy-Item "$env:SystemRoot\System32\curl.exe" "$testDir\curl.exe" -Force

New-NetFirewallRule -DisplayName 'QQSpeedOffline-TestBlockOut' `
  -Group 'QQSpeedOffline-Test' `
  -Direction Outbound -Action Block `
  -Program "$testDir\curl.exe" -Profile Any -Enabled True | Out-Null

Write-Output '--- 外网（应失败）---'
& "$testDir\curl.exe" -I --max-time 5 https://1.1.1.1

Write-Output '--- loopback（应能返回 HTTP 状态行）---'
& "$testDir\curl.exe" -I --max-time 5 http://127.0.0.1:27016/

# 清理测试规则和副本
Get-NetFirewallRule -Group 'QQSpeedOffline-Test' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
Remove-Item -LiteralPath $testDir -Recurse -Force
```

预期：

- 外网 `1.1.1.1` 连接被阻断（超时/失败）；
- `127.0.0.1:27016` 返回 HTTP 状态行（404/200 都说明本地通信正常）；
- 如果 loopback 也失败，先删除出站规则，检查服务器是否监听、客户端是否真的连 `127.0.0.1`。

### 8A.7 回退/删除防火墙规则

测试完成后，或如果防火墙规则影响游戏，执行：

```powershell
Get-NetFirewallRule -Group 'QQSpeedOffline' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
Get-NetFirewallRule -Group 'QQSpeedOffline-Test' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
```

确认已删除：

```powershell
Get-NetFirewallRule -Group 'QQSpeedOffline' -ErrorAction SilentlyContinue
Get-NetFirewallRule -Group 'QQSpeedOffline-Test' -ErrorAction SilentlyContinue
```

如果没有输出，说明规则已清除。

### 8A.8 防火墙相关的禁止事项

- 不要执行 `Set-NetFirewallProfile -DefaultOutboundAction Block` 之类的全局封锁；
- 不要禁用 Windows Firewall 服务；
- 不要阻断 `System`、`svchost.exe`、`explorer.exe`、`powershell.exe`、`curl.exe` 等系统/测试进程；
- 不要把 `myHookConnect_64.dll` 或任何指向 `101.43.73.50` 的 hook 当作网络修复方案；
- 不要修改 Windows 源主机的防火墙；所有测试在 Mac 虚拟机的副本里进行；
- 如果只是验证可玩性，优先保持默认防火墙，确认游戏可玩后再做可选的零外联测试。

---

## 9. 需要采集并回报的证据

请 Mac Agent 在测试结束时提供：

### 9.1 环境信息

- macOS 版本、Mac 型号/芯片、内存；
- Parallels Desktop 版本；
- Windows 版本/build、`OSArchitecture`、`PROCESSOR_ARCHITECTURE`；
- 虚拟机 CPU/内存/磁盘配置；
- 游戏所在路径。

### 9.2 文件校验

```powershell
Get-FileHash -Algorithm SHA256 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\version.dll'
Get-FileHash -Algorithm SHA256 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\GameApp.exe'
Get-FileHash -Algorithm SHA256 'C:\Games\QQSpeed\QQ飞车单机版\点这个 别乱点.exe'
Get-FileHash -Algorithm SHA256 'C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe'
```

### 9.3 运行证据

- 服务器端口：
  ```powershell
  Get-NetTCPConnection -State Listen | Where-Object { $_.LocalPort -in 27015,27016 }
  ```
- 进程树：
  ```powershell
  Get-CimInstance Win32_Process |
    Where-Object { $_.Name -match 'GameApp|QQSpeed|点我启动服务器|点这个 别乱点|ACE|TGuard|QQSafeGuarder|GameMaster' } |
    Select-Object ProcessId,ParentProcessId,Name
  ```
- MySQL 状态：
  ```powershell
  & 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe' -uroot -p123456 -e "SHOW GLOBAL STATUS WHERE Variable_name IN ('Threads_connected','Max_used_connections'); SHOW PROCESSLIST;"
  ```
- 服务器日志：最新 `服务器\bin\Logs\*_log.txt` 的开头 50 行 + 所有包含 `数据库缺失连接`、`Error`、`玩家登陆` 的行；
- 客户端错误日志：`QQ飞车单机版\Errors\脚本错误.txt`；
- CEF 日志：`QQ飞车单机版\Releasephysx27_64\CefProcess109\debug.log`；
- 截图：登录界面、大厅、房间、地图加载、比赛中、报错弹窗；
- 如果崩溃：Windows 事件查看器应用程序日志中的 `GameApp.exe` 错误/崩溃模块；
- 如果网络异常：`Get-NetTCPConnection` 中 GameApp 到 127.0.0.1:27015 的连接、是否有到 `101.43.73.50` 的连接（应为无）；
- 如果做了零外联测试：
  ```powershell
  Get-NetFirewallRule -Group 'QQSpeedOffline' -ErrorAction SilentlyContinue |
    Select-Object DisplayName,Direction,Action,Enabled,Profile,Program
  Get-NetFirewallRule -Group 'QQSpeedOffline-Test' -ErrorAction SilentlyContinue |
    Select-Object DisplayName,Direction,Action,Enabled,Profile,Program
  ```
  并回报：外网 `1.1.1.1` 是否被阻断、`127.0.0.1:27016` 是否仍可访问、测试后规则是否已删除。

### 9.4 回报模板

```text
测试环境：
- macOS / Mac 型号：
- Parallels Desktop 版本：
- Windows 版本/架构：
- VM CPU/RAM/磁盘：
- 游戏路径：

文件校验：
- version.dll SHA256：
- GameApp.exe SHA256：
- 启动器 SHA256：
- 服务器 SHA256：

启动结果：
- MySQL 是否成功：
- 服务器是否监听 27015/27016：
- 启动器是否正常打开：
- 游戏是否进入大厅：
- 是否能进房间：
- 是否能开始比赛：
- 连续运行时间：

防火墙/网络（如测试）：
- 是否创建 QQSpeedOffline 规则组：
- 外网是否被阻断：
- loopback 127.0.0.1:27015/27016 是否正常：
- 是否观察到 101.43.73.50 连接（应为无）：
- 测试后规则是否已删除：

发现的问题：
1.
2.

关键日志/截图路径：
-
```

---

## 10. 静态分析附录

### 10.1 `version.dll` 关键证据

- 架构：x64（machine `0x8664`）。
- 入口点 RVA：`0xa1c5a5`（位于 `.Ep` 保护节）。
- 节区：
  - `.text`：VA `0x1000`，虚拟大小 `0x46e4`，原始大小 0；
  - `.rdata`：VA `0x6000`，虚拟大小 `0x1e18`，原始大小 0；
  - `.data`：VA `0x8000`，虚拟大小 `0xb00`，原始大小 0；
  - `.cTS`：VA `0xa000`，虚拟大小 `0x9ed7e9`（约 10.4MB 虚拟化代码），原始大小 0；
  - `.Ep`：VA `0x9f9000`，原始大小 `0x100a600`，熵约 7.76；
- 导出 17 个标准 `version.dll` API（`GetFileVersionInfo*`、`VerQueryValue*` 等），函数体为 `jmp [rip+...]` 转发桩；
- 解包后 `.rdata` 关键字符串：`Network.dll`、`Top-Kart.dll`、`127.0.0.1`、`ws2_32.dll`、`connect`、`version.dll`；
- 未发现 `101.43.73.50` 或其他外网 IP；
- `.cTS` 虚拟化代码使具体 hook 函数无法直接静态还原；需要动态跟踪/脱壳才能进一步确认。

### 10.2 启动器关键证据

- 文件：`QQ飞车单机版\点这个 别乱点.exe`，x64；
- 导入：`CreateRemoteThread`、`VirtualAllocEx`、`WriteProcessMemory`、`CreateFileMappingW`、`MapViewOfFile`、`CreateToolhelp32Snapshot`、`ShellExecuteExW`、`RegGetValueW`、`GetPrivateProfileStringA`、`WritePrivateProfileStringA`、`WSAAsyncSelect`、`WSAStartup`、`WSACleanup` 等；
- 关键字符串：
  - `127.0.0.1`
  - `.\DirSvrInfo1.ini`
  - `ServerInfo1`
  - `SOFTWARE\Tencent\QQ飞车\SYS`
  - `RunSpeedGameEvent_%d`
  - `MySpeedHook.dll`
  - `QQSpeed`
  - `GameApp.exe`
  - “运行目录不正确, 但我们找到了正确的目录”
  - “注入失败”
  - “共享内存建立失败”
  - “共享内存映射失败”
  - “账号已被封禁”
  - “注册成功”
  - “注册码找管理获取”
- 函数级：
  - `0x1e10-0x24ee`：主流程/目录检查/启动游戏/注入/共享内存/对话框；
  - `0x2b50-0x2c1a`：创建 TCP socket，连接 `127.0.0.1:27015`，`WSAAsyncSelect`；
  - `0x3190-0x32c3`：扫描 `GameApp.exe` 进程并同步；
  - `0x3590-0x39c0`：账号对话框，读写 `DirSvrInfo1.ini` 的 `[ServerInfo1] user/pwd`。

### 10.3 `myHookConnect_64.dll` 关键证据

- 文件：`服务器\bin\myHookConnect_64.dll`，x64，159,232 字节；
- 导入：`MinHook`、`GetProcAddress`、`VirtualProtect`、`LoadLibraryExW`、`WS2_32` 的 `inet_ntop` 等；
- 字符串：
  - `[Connect][IP:%s][Port:%d]`
  - `connect`
  - `101.43.73.50`
  - `WS2_32.dll`
  - `E:\myHookConnect\x64\Release\myHookConnect_64.pdb`
- `connect` hook 逻辑：
  - 非 `AF_INET`：调用原始 connect；
  - 端口 `10159` / `10443`：返回 `WSAECONNREFUSED`（10061）；
  - 端口 `10000..27015`：改为连接 `101.43.73.50:27015`；
  - 其他端口：调用原始 connect；
- `myHookConnect2_64.dll` 是 MinHook 测试版，目标字符串 `1.2.3.4`；
- 两者都不是当前离线版实际加载的补丁。

### 10.4 服务器关键证据

- 文件：`服务器\bin\点我启动服务器 别乱点.exe`，x86 32 位；
- 导入：`HPSocket.dll`、`mysqlcppconn-7-vs14.dll`、`WinHTTP.dll`、`sqlite3.dll`、`libcrypto-1_1.dll` 等；
- 字符串：
  - `ConnectionPool Error`
  - `getConnection Error`
  - `SELECT VipFlag... FROM Player WHERE Uin=?`
  - `UserDB_Register`
  - `INSERT INTO User ...`
  - `http://127.0.0.1:27016/chatroom_enhanced.html?uin=%u`
- 日志：`服务器\bin\Logs\*_log.txt`（GBK）。

---

## 11. 给 Mac Agent 的一页执行清单

- [ ] 确认 Mac 为 Apple Silicon，Parallels Desktop 最新版；
- [ ] 创建 Windows 11 ARM64 虚拟机：16GB RAM、4～6 vCPU、100GB+ 磁盘；
- [ ] 确认 Windows 为 ARM64；
- [ ] 先执行 `Add-MpPreference -ExclusionPath 'C:\Games\QQSpeed'`；
- [ ] 复制整个游戏目录到 `C:\Games\QQSpeed`（不要用共享目录）；
- [ ] 校验 `version.dll` 大小 16,822,272、SHA-256 `82BB...CC3B`；
- [ ] 安装 VC++ x64/x86 运行库；
- [ ] 以管理员运行 `服务器\环境配置器.exe`，确认 MySQL80 运行、3306 监听；
- [ ] 如 MySQL 失败，安装原生 ARM64 MySQL 8.0，导入 `player.sql` / `user.sql`；
- [ ] 确认 `user` 表有账号 `1/1`、`player` 有 Uin 10105 数据；
- [ ] 设置 `HKCU\Console\QuickEdit=0`；
- [ ] 如启动器报目录错误，设置 `HKCU\Software\Tencent\QQ飞车\SYS` 的 `path`/`setup`；
- [ ] 以管理员运行 `服务器\bin\点我启动服务器 别乱点.exe`；
- [ ] 等待约 90 秒，确认 27015/27016 监听；
- [ ] 以管理员运行 `QQ飞车单机版\点这个 别乱点.exe`，保持启动器运行；
- [ ] 确认账号对话框 `user=1` / `pwd=1`，进入游戏；
- [ ] 进入大厅 → 房间 → 地图 → 比赛；
- [ ] 连续测试 15 分钟，截图并采集日志；
- [ ] 检查 `Errors\脚本错误.txt`、服务器日志、CEF 日志；
- [ ] 确认没有连接到 `101.43.73.50`；
- [ ] 功能测试阶段保持默认 Windows 防火墙，不先加出站封锁；
- [ ] 如果测试零外联，按 **8A 节** 创建 `QQSpeedOffline` 出站 Block 规则，并验证外网被阻断、loopback 正常；
- [ ] 测试结束后删除 `QQSpeedOffline` / `QQSpeedOffline-Test` 规则（如果创建过）；
- [ ] 按第 9 节模板回报 PASS / PARTIAL / FAIL 及证据。

---

## 12. 最终提醒

- 当前 Windows 源主机上用户正在正常游玩，**不要动源主机**；
- Mac 虚拟机里的测试是独立副本；
- 如果测试成功，后续可以把“必须保留的文件/可删除的残留文件”整理成精简版目录；
- 如果测试失败，最重要的是记录**失败发生在哪一步**：Defender、MySQL、服务器启动、`version.dll` 加载、启动器、DirectX/PhysX、登录、房间/比赛；
- 不要用 `myHookConnect_64.dll` 或任何指向外网 IP 的 hook 来“修复”离线版。
