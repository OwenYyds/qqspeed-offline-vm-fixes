# QQ飞车离线版（Parallels Windows 11 ARM64 VM）逆向与修复记录

「QQ飞车单机/离线版」在 Parallels Windows 11 ARM64 虚拟机上的排障、逆向分析、补丁源码（`archhook.c`）与关键实测证据归档。

> **先读 [`AGENTS.md`](AGENTS.md)**：它是唯一"最新状态"入口，按时间倒序记录每一次迭代（根因、改动、构建哈希、实测证据）。
> 文件逐个说明 + 遇到的问题与修复记录见 [`docs/FILES_AND_ISSUES.md`](docs/FILES_AND_ISSUES.md)。
> `Mac-PD-实机测试交接文档.md`、`work/context.md` 是早期文档，已过时，只保留环境/路径/历史背景价值。

## 环境

- 宿主：macOS + Parallels Desktop；客体：Windows 11 ARM64 VM（`prlctl` 控制）
- 游戏：`C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64`（GameApp.exe + Top-Kart.dll 等，**游戏本体不在本仓库**）
- 服务端：`C:\Games\QQSpeed\服务器\bin\offline_server_437.exe`
- 注入：把 `work/tests/archhook_new_vNNN.dll` 作为 `libtcmalloc_minimal.dll` 放进游戏目录（由 `work/tests/archhook.c` 编译）
- 运行：`bash work/scripts/run_owen2.sh work/scripts/_vNNN_flow.ps1 <timeout>`（经计划任务 `agent_task_run` 在 VM 内跑 PowerShell 流程并回传日志）

## 仓库内容（关键文件）

| 路径 | 内容 |
|---|---|
| `AGENTS.md` | **最新状态与完整迭代记录**（v1–v171 的根因/改动/证据；本仓库最重要文件） |
| `README.md` | 本说明 |
| `Mac-PD-实机测试交接文档.md`、`work/context.md` | 早期交接/背景文档（已过时） |
| `work/tests/archhook.c` | 当前注入 DLL 源码（最新 = v171） |
| `work/tests/archhook.c.bak_v*` | 各版本源码快照（迭代历史，纯文本） |
| `work/tests/*.c`、`*.ps1`、`*.def`、`*.h`、`*.py`、`*.md`、`*.txt` | 探针/桩/测试程序源码 |
| `work/tests/archhook_new_v171.dll` | 当前版本构建产物 |
| `work/scripts/` | 全部构建脚本（`build_archhook_v*.sh`）、VM 运行流程脚本（`_v*_run.ps1` / `_v*_flow.ps1`）、逆向辅助 Python（`dis_*.py`、`phys_*.py`、`lua54dis.py`、`kartphys_build.py` 等） |
| `work/evidence/kartphys_rows.bin` | 从 VM 1966 个 Kart yml 提取的逐车物理行数据（`KPHY`，n=1964，供 v162+ 注入使用） |
| `work/evidence/kart_ymls.zip` | 车辆 yml 提取包 |
| `work/evidence/mapsel_1483.luc`、`maps_200092.luc` | 地图选择界面 / 地图表 Lua 字节码（地图问题逆向用） |
| `work/evidence/v163_esc7.png`、`v169_*`、`v170_*`、`v171_*` | 最近几个关键版本（ESC 回房、背包预加载、逐车物理修复、赛后回房）的关键日志与截图 |

## 关键里程碑（详见 AGENTS.md）

| 版本 | 内容 |
|---|---|
| v134/v135 | 修 `GetKartPhysParam` 调用点（GetNxNpc→GetPlayer）+ 用服务端 818B msg100 修补客户端 playerdbinfo（等级 201/点券/创建房间成功） |
| v143–v145 | 车能开（`my_PhysLookup` 假对象 lev=1）；修比赛中大厅 UI 覆盖（`GAMEUI-ARM/SWITCH` 自动 `GotoUIScreen('gameui')`） |
| v146/v147 | 定位 28346 物理包 `bad conversion`（Kart28346 yml 缺 ByteY/ByteP）；回退 mode28346=1 原版路径 |
| v151–v160 | 逐字段逆向物理表：表 A/B/C、25066(0x61ea) 配置包、551(0x227) 物理行（EncryptKart/&lt;id&gt;.yml Data） |
| v162 | `my_GetKartPhysParam` 按车 id 交换表 B row0 注入逐车物理行（`kartphys_rows.bin`） |
| v163 | 修 ESC 退出比赛后回不到房间（原生 `o_GotoScreen(root,"room")` 强制切屏 + 发 24465） |
| v169 | 修背包按钮首次点击提示「正在更新背包数据」：登录进大厅后自动发 437 拉物品列表（`CheckGetPlayerItemAfterLogin`，重试到回包清零） |
| v170 | 修「车物理又不对」：物理行注入改用 dress/active kart id（日志 `id = N`），不再用 `db_id`（129099 vs 10020 错配） |
| v171 | 赛后 104 房主/可开局问题排查（服务端 104 房主字段、客户端 `my_IfaceDispatch` 探针、FINFAKE 等） |

## 构建与运行

```bash
bash work/scripts/build_archhook_v170.sh        # 产出 work/tests/archhook_new_v170.dll
bash work/scripts/run_owen2.sh work/scripts/_v170_flow.ps1 480
```

> 在已验证可玩的 VM 状态上，任何新 DLL/配置改动前先备份并先确认，不要把在用环境当试验场。

## 未入库内容

本仓库只保留关键源码、脚本、说明和少量关键证据。以下**完整归档仍在本机磁盘上**（`/Users/owen/Downloads/PJs/TXtrash/work/`），只是被 `.gitignore` 排除：

- 游戏本体与二进制拷贝（GameApp / Top-Kart.dll / 服务端程序 / 系统 DLL / VFS / Lua dump 等）
- `work/evidence/` 其余全部迭代日志、截图、抓包、`dumps/` 22 GB 进程内存 dump
- `work/tests/` 中其余 `archhook_new_v*.dll`（175 个历史构建产物）、`.exe`、`.o`
- `work/agent_dumps/`、`work/logs/`、`work/tools/`、`work/for_windows/` 等中间文件

需要某个历史版本的日志或 DLL 时，直接到本机 `work/evidence/`、`work/tests/` 里找（文件名即 `vNNN_*`）。

## 推送到远程仓库

```bash
cd /Users/owen/Downloads/PJs/TXtrash
git remote add origin <你的远程仓库地址>
git push -u origin main
```
