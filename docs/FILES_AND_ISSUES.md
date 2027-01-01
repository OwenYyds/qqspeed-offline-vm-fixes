# 本仓库文件说明与问题记录

本仓库是「QQ飞车单机/离线版」在 Parallels Windows 11 ARM64 虚拟机上的逆向、修复与实测记录。
仓库只保留**关键文件**（源码、脚本、说明、少量关键证据）；完整历史日志/截图/DLL/内存 dump 仍在作者本机 `work/evidence/`、`work/tests/` 等目录，未入库。

---

## 一、文件说明

### 1. 文档

| 文件 | 说明 |
|---|---|
| `AGENTS.md` | **核心文档**。按时间倒序记录 v1–v171 每一次迭代：现象、根因、改动、构建哈希、实测证据、遗留问题。接手先读它。 |
| `README.md` | 仓库总览：环境、目录结构、关键里程碑表、构建/运行方式、未入库内容。 |
| `docs/FILES_AND_ISSUES.md` | 本文件：逐文件说明 + 遇到的问题与修复记录。 |
| `Mac-PD-实机测试交接文档.md` | 最早期的实机测试交接文档（已过时，仅保留环境/路径/历史背景）。 |
| `work/context.md` | 早期上下文笔记（v24 时期，已过时）。 |

### 2. 补丁源码与构建产物（`work/tests/`）

| 文件 | 说明 |
|---|---|
| `archhook.c` | 当前注入 DLL 源码（最新 = v171）。编译成 `archhook_new_vNNN.dll` 后改名 `libtcmalloc_minimal.dll` 放进游戏目录，由游戏加载时注入。 |
| `archhook.c.bak_v*` | 各版本源码快照（v1 → v170，共 125 个），记录每一步改动。 |
| `archhook_new_v171.dll` | 当前版本的构建产物（其余 174 个历史 DLL 未入库，保留在本机 `work/tests/`）。 |
| `*.c` / `*.h` / `*.def` | 各类探针/桩程序源码（ACE 相关 `ace_*.c`、`acever_proxy.c`、`vertest*`、`vtrace*`、`tcpproxy` 等）。 |
| `*.ps1` / `*.py` / `*.md` / `*.txt` | 测试辅助脚本与说明。 |

### 3. 脚本与工具（`work/scripts/`）

| 类别 | 说明 |
|---|---|
| `build_archhook_v*.sh` | 各版本 DLL 构建脚本（用 x86_64-w64-mingw32 交叉编译 `archhook.c`）。 |
| `run_owen2.sh` | 在 VM 内跑一轮 PowerShell 流程的总入口：`bash work/scripts/run_owen2.sh work/scripts/_vNNN_flow.ps1 <timeout>`，经计划任务 `agent_task_run` 执行并回传日志。 |
| `_vNNN_run.ps1` / `_vNNN_flow.ps1` | 各版本 VM 运行流程：备份/部署 DLL、重启服务端、启动游戏、登录、自动点击（UI 自动化）、抓日志/截图、拷回 `work/evidence/vNNN_*`。 |
| `dis_*.py`、`lua54dis.py` | 反汇编辅助：PE 按 VA 反汇编（`dis_srv.py`/`dis_tk.py`/`dis_pe64.py`）、Lua 5.4 字节码反汇编（含 GBK 解码版）。 |
| `phys_*.py`、`kartphys_build.py` | 车物理表逆向工具：字节变换模拟（`phys_emu.py`）、循环扫描、`kartphys_rows.bin` 生成与校验。 |
| `_shot*.ps1`、`_ui_*.ps1`、`_vfsfind.ps1` 等 | 截图、UI 点击、VFS 查找等一次性脚本（共 1141 个）。 |

### 4. 关键证据与数据（`work/evidence/`，仅保留 19 个关键文件）

| 文件 | 说明 |
|---|---|
| `kartphys_rows.bin` | 从 VM 的 1966 个 `Kart/*.yml` 提取的逐车物理行数据（`KPHY` 头，n=1964，每项 = u32 kartid + 0x973 字节行），v162 起注入使用。 |
| `kart_ymls.zip` | 车辆 yml 提取包（逆向对照用）。 |
| `mapsel_1483.luc`、`maps_200092.luc` | 地图选择界面（`mapsel.luc`）与地图表（`maps.luc`）的 Lua 5.4 字节码 dump，地图问题逆向用。 |
| `v163_esc7.png` | v163 ESC 退出比赛后成功回到房间的截图。 |
| `v169_archhook.log`、`v169_game_plain.log`、`v169_s2_bag_first.png` | v169（背包预加载修复）的实测日志与首次点击直接打开背包的截图。 |
| `v170_archhook.log`、`v170_game_plain.log`、`v170_srvlog.bin`、`v170_race0.png`、`v170_room_after_esc.png` | v170（逐车物理修复）的实测日志：`KARTID-SET`/`PHYS162` 物理字段、进比赛与 ESC 回房截图。 |
| `v171_archhook.log`、`v171_game_plain.log`、`v171_srvlog.bin`、`v171_room_after_race.png`、`v171_direct_map_selected.png`、`v171_gameover.png` | v171（赛后回房房主问题）的实测日志与截图。 |

### 5. 未入库内容（本机保留）

`work/evidence/` 其余全部历史日志/截图/抓包、`work/evidence/dumps/`（22 GB 进程内存 dump）、游戏本体与二进制拷贝（GameApp/Top-Kart.dll/服务端程序/系统 DLL/Lua dump 等）、`work/tests/` 其余历史 DLL/exe/o、`work/agent_dumps/`、`work/tools/`、`work/logs/`、`work/for_windows/`。

---

## 二、遇到的问题与修复记录

### 已解决

| # | 问题（现象） | 根因 | 修复版本 / 做法 | 关键证据 |
|---|---|---|---|---|
| 1 | 早期：VM 内游戏无法启动 / 注入 / 登录流程跑不通 | 离线服务端 + ACE/version.dll 代理环境问题 | v1–v130 逐步打通：代理注入、登录、创建房间、进赛道 | `AGENTS.md` 历史节 |
| 2 | 登录后等级 138/点券不对、创建房间提示「当前频道没有服务器」 | 服务端 818B 直发 msg100（带 DB 值）被 Network.dll `NetDispatch` 丢弃；客户端 `GetMyInfo` 读的加密 blob 来自 28346→100 模板（旧账号数据） | v134/v135：`my_NetDispatch` 保存 818B msg100，`db_apply_playerbase` 把 DB 值（昵称/License/Exp/SuperMoney/Money）补进展开后的 plain（`DBPATCH`）→ 等级 201、点券正常、可创建房间 | `AGENTS.md` v135 节 |
| 3 | 车不能开：`CarMotorControl.cpp:324 Assertion failed [size >= 2]`、`初始化赛车 InitTecentCar 异常10105` | `GetKartPhysParam` 第 2 步用 `GetNxNpc`（只认 type 5/6）查本地玩家（type 0）失败；本地玩家 `lev` 越界为 -1 | v134：调用点 tk+0x71f4b2 改调 `GetPlayer`（tk+0x3d0ec0）；v143：`my_PhysLookup` 越界时返回静态假对象（lev=1） | `AGENTS.md` v134/v143 节 |
| 4 | 比赛中大厅/房间 UI 覆盖（结算界面叠在房间 UI 上） | 比赛开始时应 `GotoUIScreen('gameui')` 加载 gameuiView/gameuiMediator，VM 里从未切到 gameui 屏 | v144/v145：`my_game_log` 见 `gameuiView.lua`/`gameuiMediator.lua`/`CNotifyRaceBeginPara End` 置 `g_want_gameui`，`my_FrameUpdate` 调 `o_GotoScreen(root,"gameui")` | `AGENTS.md` v144/v145 节 |
| 5 | 开局服务端控制台 `bad conversionWriteKartPhysParam28346 Error` | `mode28346: 2` 时服务端读 `Kart28346/<id>.yml` 的 `ByteY/ByteP`，但约 463 个 PhysInfo 风格文件没有这两个键 → yaml-cpp BadConversion | v146/v147 回退到原版默认 `mode28346: 1`（`EncryptKart/<id>.yml` 的 `Data`）；**教训：不要改 Kart yml 文件名/乱改数据** | `AGENTS.md` v147/v148 节 |
| 6 | 逐车手感/性能与原版不一致（所有车同一份物理参数） | 客户端 `GetKartPhysParam` 通用分支用表 B（`tk+0x2253f3c`，0x973 行）按 lev-1 取行，VM 里 cdc 状态从未到 (0x2a,0x0c)，551 数据解成表 A 后 key=1042431592≠uin 匹配不上 | v151–v162：逐字段逆向物理表；v162 `my_GetKartPhysParam` 调前把表 B row0 换成当前车行（`kartphys_rows.bin`）、调后恢复 | `AGENTS.md` v151–v162 节；`v162_*` 日志 |
| 7 | ESC「退出游戏」后回不到房间 | 进赛道由 archhook 直接切 gameui，Lua 侧当前屏仍是 room → ESC 时 Lua `GotoUIScreen('room')` no-op → room UI 不重建、不发 24465 | v163：Lua 侧 no-op 时由 archhook 用原生 `o_GotoScreen(root,"room")` 强制切回并维护 `g_gameui_active=0` | `work/evidence/v163_esc7.png`、`v163*` 日志 |
| 8 | 背包/装扮按钮首次点击只弹「正在为您更新背包数据，请稍后重试」，要点第二下才打开 | `navigation.luc` 见 `IsWaitForGetPlayerItem()`（`cdc+0x1431e0`）为真时调 `CheckGetPlayerItemAfterLogin()` 发 437 后直接 return；VM 里 `_GlobalLoginStatus` 为 nil → 登录后 `cmd_DoCheckGetSvrMsgAfterLogin` 直接返回、从不发 437，标志恒 1 | v169：登录进大厅（`OnResponseLogin2` 日志）后 Lua 探针自动调 `CheckGetPlayerItemAfterLogin()`，每 2 秒重试直到收到 185163B `CResponseGetPlayerItemPara` 清零，之后停止 | `v169_*` 日志、`v169_s2_bag_first.png` |
| 9 | 「车物理又不对了」（换装/换车后物理仍像新手车） | v162–v169 的 `my_game_log` 从日志 `初始化物理车: id = <dress_id>, type = %d, db_id = <db_id>` 取了 `db_id`（DB 里仍是 10020 新手赛车），而服务端 551 用 dress/active kart id（如 129099/74362） | v170：改用 `: id = ` 后的 dress id 作 `g_cur_kartid`（`db_id` 仅 fallback）；实测 `KARTID-SET 74362 db=10020` → `PHYS162 kid=74362`（BTR=1050/GRAV=-15000/ALZ=-2650/SLID=2700/SWEC=800 与 yml 一致） | `v170_archhook.log`、`v170_race0.png`、`v170_room_after_esc.png` |
| 10 | 地图选择弹窗 ESC 回房后所有地图灰色不可选 | 曾按 g_canplayflag/驾照等级方向排查（v164–v166，两边值一致未定位）；**用户实测 v169 之后该问题已自行消失**（ESC 回房可正常选图），原排查方向作废 | 不再追查 | 用户反馈 m11258 |

### 进行中 / 遗留

| # | 问题 | 现状 |
|---|---|---|
| A | 赛跑结束后回房：不是房主 / 不能选地图 / 不能开始游戏 | v171 正在排查：已确认服务端 104（`CResponseEnterRoomPara`）广播的房主字段来自 `room+0x4a`（`0x5aaeb0` 序列化写入），客户端 `MySeat.Refresh owner=0`；已加 `my_IfaceDispatch` 104 dump 探针与 `FINFAKE`（假冲线）试验。尚未修复。 |
| B | 皮肤不能应用到实际车辆；宠物 buff 不生效 | 历史遗留，未动（`kartrefit.ShapeSuitID/SkinSuitID` VM 全 NULL，Windows dump 有值；316/319 协议未发出）。 |
| C | 帧率下降（40–60 跳动） | 历史遗留，未动（dbg/log 量大时更明显）。 |

### 环境/工具踩坑（已记录在 `AGENTS.md`）

- 宿主 `prlctl capture` 偶发纯黑 → 改用 VM 内 `CopyFromScreen` 截屏；`C:\Windows\Temp` 在计划任务结束后会被清空，日志要在流程结束前拷到 `work/evidence/`。
- PowerShell 进程是 DPI-unaware：`SetCursorPos`/`mouse_event` 用**逻辑坐标**（如 1920x960），物理截屏 3840x1920；窗口被最大化/分辨率变化时坐标会变，流程脚本需 `SW_RESTORE` + `MoveWindow` 固定窗口几何。
- `vmwrap`/计划任务 `agent_task_run` 偶发不启动或卡死 → 用 `run_owen2.sh` 轮询 `agent_done.txt`，必要时 `taskkill /F /IM powershell.exe` 后重跑。
- 服务端/游戏/配置改动前必须备份；不要在已验证可玩的 VM 状态上做破坏性试验。
