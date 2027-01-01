# AGENTS.md — QQ飞车离线版（Parallels Windows 11 ARM64 / VM）排障交接

> 给后续接手的人/AI Agent：**先读完本文件再动手**。本文件是当前唯一"最新状态"的入口；
> 根目录 `Mac-PD-实机测试交接文档.md`（2026-12-26 00:48）和 `work/context.md` 前半部分（v24 时期）**已过时**，
> 只保留环境/路径/历史背景价值，结论一律以本文件 + `work/evidence/` 里的日志为准。
> 最后更新：2026-12-31 17:47（北京时间）

### 2026-12-31 17:47 v170 修「车物理又不对了」：物理行注入改用 dress/active kart id（`id = N`），不再用 `db_id` ✅ 实测通过

- **用户反馈（m11258）**：「地图选择弹窗 ESC 回房后全灰 的问题实测已经解决了，说明之前的方向全错！现在从游戏中退出到房间能正常选图！但是 车物理又不对了，请确保车的数据正确」→ **地图灰色问题用户实测已解决（v169 后），不再追查**（v164–v166 的 g_canplayflag/lic/经典 tab 方向作废）。
- **根因**：客户端日志行 `TencentCar.cpp:469 初始化物理车: id = <dress_id>, type = %d, db_id = <db_id>`（VA 0x181b91e20；`id` 来自 player+0x7bd8，`db_id` 来自 player+0x6bb8）。v162–v169 的 `my_game_log` 用 `strstr(msg,"db_id = ")` 取 `g_cur_kartid`；用户 17:01 现场（v169_live_game_plain.log）`[SetActiveKart] ...赛车ID=129099` 后开局行是 `id = 129099, type = 6, db_id = 10020`（129099 是服务端推送 130 装备响应，客户端只改 +0x7bd8，DB basegametypestatus.KartID 仍 10020）→ v162–v169 用 10020（新手赛车）物理开至尊·火麒麟：BTR=950 GRAV=-13420 ALZ=-3000 SLID=2450 SWEC=690。服务端 551 用 dress/active kart（控制台 `车辆ID: 129099`），原版应按 dress id。
- **v170 改动**（`work/tests/archhook.c`，备份 `archhook.c.bak_v169`）：
  1. 新增 `g_db_kartid`；`my_game_log` 里改为 `strstr(msg, ": id = ")`（+7 atoi）取 dress id 写 `g_cur_kartid`，`db_id = ` 存 `g_db_kartid` 仅作 fallback；日志 `KARTID-SET <dress> db=<db>`。
  2. `my_GetKartPhysParam`：先 `kp_find_row(g_cur_kartid)`，查不到再查 `g_db_kartid`（日志 `PHYS170 fallback kid=%d -> db=%d`）；其余 v162 表 B row0 交换/恢复不变。
- **构建/运行**：`work/scripts/build_archhook_v170.sh` → `work/tests/archhook_new_v170.dll`（573,239B，sha256 `fecced39254d27571fb2859bf6fbdc7af224930047aca816459818751b739fdd`）；`work/scripts/_v170_flow.ps1`（= _v166_flow 改版本号，去掉地图弹窗步骤；`bash work/scripts/run_owen2.sh work/scripts/_v170_flow.ps1 480`）。
- **实测（17:40–17:45，`work/evidence/v170_*`）**：本轮正好复现错配：`KARTID-SET 74362 db=10020 msg=初始化物理车: id = 74362, type = 6, db_id = 10020` → `PHYS162 #1..#5 kid=74362 id=10105 ret=1 BTR=1050 GRAV=-15000 ALZ=-2650 SLID=2700 SWEC=800 out4=92961a7b out10=404040a1 out28=7777780c`（与 /tmp/k_74362.yml 的 BaseTurnRate 1050/Gravity -15000/AdditionalLocalZSpeed -2650/SlidFricForce 2700/StartWec 800 一致；v169 用 db_id=10020 会得 BTR=950 等）→ 进比赛截图 `v170_race0.png` 爆天甲在赛道；ESC→离开→确定 → `GOTO-SCREEN #7 room`、`v170_room_after_esc.png` 房间正常；`V169 flag cleared msg=V169 DONE=1` 仍有；GameApp pid 8476 存活，VM 已装 v170 DLL（sha 校验一致）。`PHYS170 fallback` 0 次（74362 行存在）。
- **说明**：129099（至尊·火麒麟）行在 `kartphys_rows.bin`（n=1964）中存在（BTR 1110 等）；皮肤 id 若不在 blob 会 fallback 到 db_id 行。用户下次装备/开局应看到 `KARTID-SET <当前车> db=<DB值>` 与 `PHYS162 kid=<当前车>` 一致。

### 2026-12-31 17:05 v169 修「背包按钮首次点击提示正在更新背包数据」✅ 实测通过（登录进大厅即自动加载物品列表 437，首次点击直接打开背包）

- **用户需求（m10399）**：背包/仓库按钮每次要点第二下才打开，第一次总提示「正在更新背包数据」；要求在游戏启动后就赶紧加载，加载完成后本次游戏不再重新加载。同时用户指示：**地图灰色问题先暂停**（后续任务），先做背包。
- **根因（v166–v168 探针定位）**：
  - `navigation.luc` main.55（背包/装扮按钮 `NAV_BTN_avatar`）：`IsWaitForGetPlayerItem()` 为真 → `CheckGetPlayerItemAfterLogin()` 发 msgid 437 并直接 return（弹「正在为您更新背包数据，请稍后重试」）；`CResponseGetPlayerItemPara`(185163B) 处理器清 `cdc+0x1431e0`。
  - 该标志登录时置 1，正常应由登录后 `cmd_DoCheckGetSvrMsgAfterLogin`（uicmd main.748）走完 → `CheckGetPlayerItemAfterLogin`；VM 里 `_GlobalLoginStatus` 为 nil（`_GlobalLoginStatusPersistenceModel.lua` 只在 uicmd 读、无人写）→ 该函数直接返回，登录后从不发 437 → 标志恒 1 到首次点击。
  - v167 验证：探针在 startmenu 直调 `CheckGetPlayerItemAfterLogin()` → 发 437(gamesocket:1) → 收 185163B 回包 → 首次点击直接打开背包。v168 失败原因：`OnResponseLogin2` 日志打点时 GameSocket 还没连上（`RequestGameServer MsgID:437, gamesocket:0` 被丢）→ 需重试。
- **v169 做法**（`work/tests/archhook.c`，源码=v169；`archhook.c.bak_v166` 是 v167–v169 前的干净备份；注意曾误把 v169 代码插进 v166_try_probe 导致编译失败，已从 bak_v166 恢复重打补丁）：
  1. `my_game_log` 见 `OnResponseLogin2` → `g_v169_armed=1`（`V169 ARMED by log`）；见 `V169 ` + `DONE=1` → `g_v169_done=1`（`V169 flag cleared`）。
  2. `v169_try_loginfinish()`（`my_FrameUpdate` 里在 `v166_try_probe()` 之后调用，每 60 帧一次，最多 60 次探针）：Lua `dostr` 探针（`tk+0x13004f0`）：`w=IsWaitForGetPlayerItem()`；在 `startmenu`/`roomsel` 首次置 `__v169_ran`；`w==true` 时 `__v169_n++`，`__v169_n==1 or __v169_n%2==0` 就调 `CheckGetPlayerItemAfterLogin()`（即 1s 后开始每 2s 重试，直到 socket 连上发出并收到回包）；`w==false` 记 `DONE=1` 停止。`g_v169_done` 后不再探。
- **构建/运行**：`work/scripts/build_archhook_v169.sh` → `work/tests/archhook_new_v169.dll`（573,209B，sha256 `10f697ee393a6bd0dc6a3746066bc913b58d65831508586105c00714f0651ab1`）；`work/scripts/_v169_flow.ps1`（= _v168_flow 改版本号，`bash work/scripts/run_owen2.sh work/scripts/_v169_flow.ps1 300`）。
- **实测（17:00–17:03，`work/evidence/v169_*`）**：
  - archhook：`V169 ARMED by log: [jaafarshi] 登录 OnResponseLogin2 loginId:100 loginType:0`；`V169 PROBE #60..#2040 rr=0`；`V169 flag cleared msg=V169 DONE=1`；此后 0 条 PROBE（探针已停）。
  - game_plain（10,894 行）：`V169 scr=startmenu | wait=true | send=1` → `send=2,4,…,26`（这 13 次 `RequestGameServer MsgID:437, gamesocket:0` 被丢弃，无副作用/无弹窗）→ 行 10118 `MsgID:437, gamesocket:1` + `V169 send=28` → 行 10589 `CResponseGetPlayerItemPara(sizeof = 185163)` → 行 10605 `V169 DONE=1`。全日志 `MsgID:437` 共 15 行（14 发送 + 1 回包），DONE 之后 0 次；`更新背包` 0 命中。
  - 首次点击背包/装扮按钮（逻辑 1096,148，`v169_s2_bag_first.png`）：直接打开仓库/赛车页（`LoadLuaFile res/uires/garage/Actions/Actions.luc`、`AvatarTabComp.luc`、`shawnxhu MyGarageTabBtn bCheck:1`、`CResponseGetWareHouseStatusPara`、`CResponseDoBagItemShowOperatePara`、`CResponseGetWareHouseItemListPara(sizeof = 161003)`），无「正在为您更新背包数据」提示、无二次点击需求 ✓。
  - 说明：v169 只负责「登录后自动把 437 发出去并等标志清零」，不改游戏 Lua；`_v169_flow.ps1` 的关弹窗点击 (952,62) 本次没关掉「任务活动」弹窗（`v169_s1_lobby_clean.png` 里弹窗仍在），但不影响背包点击测试。
- **遗留/相关**：① 地图选择弹窗 ESC 回房后全灰（v164–v166 探针：正常建房 vs ESC 回房 `g_canplayflag=1000、lic=4`、经典 tab `dc=10/dlt=1/cs=61/m1=469` 两边一致，差异未定位；模板 `res/uires/maplisttemp*.lua` 在 VFS 内未 dump 到）— 用户已指示暂停；② v164 起 `my_LuaBufLoad` 的 `.luc` dump 上限 1700（mapsel.luc=#1483 可拿到）；③ 逐车物理 v162 已生效（见下）；皮肤/宠物 buff 仍遗留。

### 2026-12-31 14:05 v163 修「比赛中 ESC 退出后回不到房间」→ 改走 m_pGUI.vt+0x48("gameui") ✅ 实测通过（房间 UI 重建 + 仍是房主）

- **根因**：v144–v162 的 gameui 切换是 archhook 直接调 `o_GotoScreen(root,"gameui")`（tk+0x12b0968），绕过了 `m_pGUI(*(tk+0x216b300)).vt+0x48(name)` 的记账 → Lua 侧 `Win_GetCurScreen/GetCurUIScreen` 仍报 "room"（ESC 后日志 `OnGameOver screen:room` 证实）。ESC 离开比赛 → ProcGameOverNormalLogic → `GotoUIScreen('room')` → native GotoUIScreen(0x180dce0c0) 先 `[m_pGUI.vt+0x48]("room")` 判定"已在 room"返回非 0 → 直接 return（不重建 room UI）→ 卡死在 gameui 屏（widget not found / LuaError / 不发 24465）。
- **v163 改动**（`work/tests/archhook.c`，备份 `archhook.c.bak_v162`）：重写 `gameui_try_switch()`：`gui=*(tk+0x216b300)`、`gvt=*(void***)gui`、`fn48=gvt[0x48/8]`，调 `int fn48(void* self,const char* name)` 传 `"gameui"`；`rc==0` 才置 `g_gameui_active=1`；无 fn48 回退 `o_GotoScreen`；日志 `GAMEUI-SWITCH #n gui=.. vt=.. fn48=.. root=.. cur=..` / `rc=.. newcur=.. active=..`。构建 `work/scripts/build_archhook_v163.sh` → `work/tests/archhook_new_v163.dll` 569,431B sha256 `d642bb61f6a7bfd0fbf5f98884a694a8d19c25d9fba16f08d370ddc69809c4a4`；运行脚本 `work/scripts/_v163_race.ps1`（=v162 改版本号）。
- **实测（14:04–14:12，run_owen2.sh）**：
  - 进赛道：`GAMEUI-SWITCH #1 gui=0x0E4764E0 vt=0x7FFB3616BB20 fn48=0x7FFB3579FBE0` → `GOTO-SCREEN #6 name=gameui` → `rc=0 newcur=0x10A12AE00 active=1`。
  - ESC（`work/scripts/_v163_esc.ps1` 发 VK_ESCAPE）→「系统提示」框（重新登录/返回游戏/离开比赛）→ 点「离开比赛」(逻辑 760,285，`_v163_esc2.ps1`) → 二次确认「中途退出比赛将失去本局所有进度」→ 点「确定」(逻辑 545,404，`_v163_esc3.ps1`)：
    - game_plain 13326 `OnGameOver screen:gameui` → 13327 `[ProcGameOverNormalLogic][这里走到了GotoUIScreen--room]` → 13328 `szm GotoUIScreen room` → 13384 `RequestGameServer MsgID:24465` → 13792 收到 24465；全文件无 widget not found / LuaError；
    - archhook 30862 `GOTO-SCREEN #7 name=room`、30919 `ret=FFFFFFFF gameui_active=0`；
    - room UI 重建：gameui.OnDenit、`UpdateMoney Exp:100289999, Lvl:201, 点券:875000`、`MySeat.Refresh() ，此时Ob状态是0是不是房主呢1qq=10105`、`OnHostSeatRefresh hostUin=10105`、`Is In Room = 1`、`UI.room.MainFrame.PlayerListPanel.PlayerList0/1/2.NameLabel` 正常、`备份房间信息成功`；
    - 服务端 `20261231140151_log.txt`：`14:08:08.835 MsgID:424 BodyLen:25` → `14:08:10.316 MsgID:24465 BodyLen:21`；
    - 截图 `work/evidence/v163_esc7.png`：已回到房间界面（开始游戏/立即竞速/…/6 座位/等级201/点券875000），左上「开始游戏」= 房主 ✓。
  - 再开第二局（`_v163_esc4.ps1` 点 215,24）：`GAMEUI-SWITCH #2 ... rc=0`、`GOTO-SCREEN #8 name=gameui`、`KARTID-SET 129099`、`PHYS162 #6..#10 kid=129099 BTR=1110 GRAV=-15000 ALZ=-2740 SLID=2650 SWEC=800`（逐车物理仍生效）。
  - 证据：`work/evidence/v163_{archhook.log,game_plain.log,render.log,dbg.log,snap.log,s2c_dump.bin,c2s_dump.bin,srvlog.bin}`、`v163_esc0..7.png`、`v163esc_{archhook.log,game_plain.log,s2c_dump.bin,c2s_dump.bin}`、`v163final_{archhook.log,game_plain.log,s2c_dump.bin,c2s_dump.bin}`。
- **坐标/操作备忘（960x600@U(160,0) 窗口，逻辑坐标=物理/2）**：ESC 菜单「离开比赛」=(760,285)；二次确认「确定」=(545,404)；房间「开始游戏」=(215,24)。

### 2026-12-31 13:30 v162 逐车物理已生效（Kart/<id>.yml → 表B row0 交换 → 解码 out）✅ 用户实测通过

- **做法（v162，`work/tests/archhook.c`，备份 `archhook.c.bak_v161`；DLL `work/tests/archhook_new_v162.dll` 568,919B sha256 `e5bab61c…`）**：离线服务端 mode=1 的 551 数据（EncryptKart/0.yml）在客户端被解成表A一行，key=1042431592≠uin → 查不到 → 客户端走通用分支（`0x180728bee`）把**表B** `tk+0x2253f3c` 行解码进 out(0x1310)。v162 在 `my_GetKartPhysParam` 里：
  1. 读 DLL 同目录 `kartphys_rows.bin`（KPHY+ver1+count1964+每项 u32 kartid+0x973 明文行，4,758,784B，由 `work/scripts/kartphys_build.py` 从 VM `服务器\\bin\\Kart\<id>.yml` 1966 个 yml 生成，布局与 v157_tabB12.bin 仅差 135B NPC 字段）；
  2. 调用原函数前把表B row0（`tk+0x2253f3c`，0x973）换成当前车的行，调用后恢复；kp162 时跳过 v156 的 row0 硬拷贝；
  3. 车 id 来自游戏日志行「初始化物理车: id = N, type = 6, db_id = N」（`my_game_log` 用 GBK 字节串匹配，`KARTID-SET N`）。
- **实跑（2026-12-31 13:25–13:28，v162 + kartphys_rows.bin，服务端 mode28346=1）**：登录→大厅→多人游戏 tab(508,25)→跃动大闯关→创建房间(253,296)→确认(575,384)→进房→开始游戏(215,24)→`NotifyGameBeginAsync MapID:150`（飞跃长城II）→倒计时 2/1/0 → 比赛中（1/2 圈，码表 000，1'13"72，GameApp pid 5096 responding ws~490MB）。
  - archhook：`KARTID-SET 117936` → `PHYS162 #1..#5 kid=117936 id=10105 ret=1 BTR=1020 GRAV=-13420 ALZ=-3000 SLID=2600 SWEC=760 out4=92964496 out10=404040a1 out28=77777dd0`（与 `kartphys_rows.bin` 中 117936 行 BaseTurnRate 1020 / Gravity -13420 / AdditionalLocalZSpeed -3000 / SlidFricForce 2600 / StartWec 760 完全一致；默认 0.yml 行是 1100/-13550/-3005/2750/942 → 说明逐车行确实被用上）；`PHYS156 fill=0`。
  - game_plain：`初始化物理车: id = 117936, type = 6, db_id = 117936` → `InitTecentCar 正常 10105` → 倒计时 → `RequestGameServer MsgID:26114` 持续位置同步；无 Assertion/异常。
  - 证据：`work/evidence/v162_archhook.log`、`v162_game_plain.log`、`v162_race1.png`（加载页）、`v162_race2.png`（比赛中）。
- **UI 坐标（重要，本轮踩坑）**：VM 现在窗口 **960x600 @ U(160,0)**（未最大化）；屏幕物理 3840x1920，PowerShell（DPI-unaware）里 `GetWindowRect` 返回 160,0,1120,600 = **物理/2**；`W32U::Click(h, sx, sy)` 的 sx,sy 用 **物理/2** 即可命中（`ScreenToClient` 与 GetWindowRect 同一坐标系）。有效坐标（物理/2）：跃动大闯关 tab (508,25)、创建房间 (253,296)、创建房间对话框确认 (575,384)、房间内「开始游戏」(215,24)。**「快速开始」(545,300) 不可用（用户确认），必须先创建房间再开始游戏**。截图用 `CopyFromScreen(0,0,0,0,3840x1920)`，先把 `*服务器*`/`powershell*` 窗口 `ShowWindow(...,6)` 最小化否则遮挡。
- **注意**：本轮 5 次 GetKartPhysParam 都是 id=10105（本地玩家）；若以后出现对别的 id 的调用（如其他玩家），当前代码也会注入本地车的行，必要时加 `id==本地uin` 守卫。
- **用户实测（2026-12-31 13:42）**：「目前测试了几种不同车，手感和数据能感受到是不同的」→ v162 逐车物理验证通过 ✅（用户已测多辆不同车）。

### 2026-12-31 11:40 逐字段逆向（进行中；用户指令 m07134：「不要再考虑windows，直接逐字，注意及时更新关键数据到md」）

- **已证实**：客户端 `out`（0x1310）是「逐字段字节混淆」的 KartPhysParam；解码后与 `Kart/<id>.yml` 字段一一对应（PhysInfo PID 1/2001/2002/99999 已核对）。
- **工具（已存 work/scripts/）**：`phys_emu.py`（capstone 逐指令模拟解码循环的字节变换；表 0x181abcf30 映射到 0x100000，缓冲字节 0x200000；支持 mov/movzx/lea/xor/add/sub/and/or/shl/shr/sar/ror/rol/not/neg/inc/dec/imul）；`phys_loopscan.py`（找循环体并求 256 字节置换）；`phys_scan4.py`（按 .pdata 函数边界扫 27 个 GetKartPhysParam 调用点后的解码循环）；`disva3.py`（GBK 字符串注释反汇编）。
- **已解字段（table A row0，work/evidence/v157_tabA.bin[4:4+0x1310]）**：
  - `out+0x4`（变换 0x180730c40：not→sub 0x6e→not→ror7→ror3）→ 150525
  - `out+0x9`（变换 rol2→tab→add 0x1c→bitperm→ror3→xor 0x85）→ 4（PhysInfo 计数）
  - `out+0x10` 起 stride 0x74，PID 解码（0x180ac0640 变换：ror6→sub 0x2c→tab×3→bitperm→nibble swap→bitperm）→ 1、2001、2002、99999
  - 来自 consumer 0x180b1a75b（out=rbp-0x30）：`out+0x684`→-2604（perm 69,169,85,…）、`out+0x644`→1090（perm 111,71,120,…）、`out+0x6e4`→800（perm 182,214,155,…）
  - `out+0xee8`（0x1805ba590 变换：xor 0xd3→sub 0x6f→nibble swap→tab→ror6→add 0x74→ror3）→0；`out+0xe58` 同款变换（0x1805c9220）→0xc4c4c4c4（只取 bit0）
  - 注意：`0x1805c9030` 的 out 在 rsp+0x70，但 0x1805c9204 读的是 `[rbp+0xe58]`（rbp 是别的对象指针），src 偏移映射要按函数单独确认，不能直接当 out 偏移。
- **字段名注册表**（TopKart_vm.dll .rdata，文件偏移 0x1bd0540 起，RVA=文件偏移+0x1400）：m_iVolatileTurnRate、m_iMaxTurnSpeed、m_astTurnModify、m_iBaseTurnRate、m_iBaseAccuRate、m_iMaxAffectSpeed、m_iMinTurnSpeed、m_iMaxAccuTime、m_ucHasKartPhysParam、m_astKartPhysParam、m_iBannerKeyTwist、m_iBannerVecForce、m_iDirKeyTwist、m_iBannerTwist、m_iEndVecSecon、m_iDirKeyForce、m_iStartVec、m_iEndVecFist、m_iRollFricForce、m_iStartWec、m_iBannerHeadForce、m_iSlidFricForce、m_iDirUpKeyForce、m_iMaxWec、m_iSuaiJianTwist、m_astPhysInfo、m_uiPID、m_uchPhysInfoCount、m_iLifeTime、m_uiAffectID、m_iParam、m_ucPresentNum、m_iCommonPara、m_ucHasPhsyCfg；附近有 `szm n %s = %d`、`szm s %s = %s`。无直接 RIP 引用（疑虚拟化/运行时注册）。
- **Lua push 函数 0x180dc7bd0**（rsi=结构指针）：m_iDirKeyTwist←[rsi+0]、m_iBannerTwist←[rsi+4]、m_iBannerKeyTwist←[rsi+8]、m_iBannerVecForce←[rsi+0xc]、m_iStartVec←[rsi+0x10]、m_iEndVecFist←[rsi+0x14]、m_iEndVecSecon←[rsi+0x18]、m_iDirKeyForce←[rsi+0x1c]、m_iBannerHeadForce←[rsi+0x20]、m_iSlidFricForce←[rsi+0x24]、m_iRollFricForce←[rsi+0x28]、m_iStartWec←[rsi+0x2c]、m_iMaxWec←[rsi+0x30]、m_iSuaiJianTwist←[rsi+0x34]、m_iDirUpKeyForce←[rsi+0x38]；调用者 0x180dc852a（0x180dc84c0 附近另有 m_astKartPhysParam 计数 [rsi+0x174]、stride 0x3c 起 +0x175；m_uchPhysInfoCount [rsi+0x1b1]、m_astPhysInfo 起 +0x1b2 stride 0x39；m_ucConsumeNum [rsi+0x3ec]）——像是另一套「明文字段」结构（Lua 可见），与 out 的混淆布局不同。
- **27 个 GetKartPhysParam 调用点**：0x18024367b, 0x1804ff651, 0x1804ff95c, 0x1805ba566, 0x1805c91fb, 0x180730c1c, 0x180741efc, 0x180815f68, 0x18081ff91, 0x1808c0eda, 0x180ab9176, 0x180ac05c7, 0x180ada0c5, 0x180ada6e5, 0x180ada9c9, 0x180b1a75b, 0x180b1b88e, 0x180b90ae7, 0x180bafd16, 0x180bafe8f, 0x180d86227, 0x180ee9953, 0x180fadbce, 0x180fd2ab4, 0x180feec5f, 0x180feed75, 0x181211bbc。
- **其它**：0x180fee770 = OnNotifyKartPhyParam（含字符串 `OnGameStart : OnNotifyKartPhyParam`）；0x18045b720 是 msgid 551/552 的另一个 handler（读 +0x18/+0x1f/+0x23/+0x27）；`szm SetKartPhy %d %d`、`Insert_SetKartPhysParam` 字符串存在但无 RIP 引用；Kart28346/0A.yml 为文本 yml（`ByteY:` 976 hex）；`Kart/163029.yml` 全文已知（2997B，167 行）。
- **布局=按 yml 字段顺序（4 字节一个）已对号**（row0 解码）：`out+0x644`=BaseTurnRate 1090；`out+0x67c`=Gravity -15000；`out+0x684`=AdditionalLocalZSpeed -2660；`out+0x6e4`=StartWec 800；`out+0x4`=150525（疑似 KartID/其他）；`out+0x9`=PhysInfo 计数 4；`out+0x10` stride 0x74 PID=1/2001/2002/99999。据此推定：0x64c VolatileTurnRate、0x654 MaxTurnSpeed、0x65c MinTurnSpeed、0x664 MaxAccuTime、0x66c BaseAccuRate、0x674 MaxAffectSpeed、0x68c StartVec、0x694 EndVecFist、0x69c EndVecSecon、0x6a4 DirKeyForce、0x6ac DirKeyTwist、0x6b4 BannerTwist、0x6bc BannerKeyTwist、0x6c4 BannerVecForce、0x6cc BannerHeadForce、0x6d4 SlidFricForce、0x6dc RollFricForce、0x6ec MaxWec、0x6f4 SuaiJianTwist、0x6fc DirUpKeyForce、0x704 起 AccelStatus[6]；`out+0xed0/0xee0/0xee8/0xef4/0xefc/0xf04/0xf0c/0xf14/0xf1c/0xf24/0xf2c` 解出均为 0。
- **frame 关系**：`0x1805c9030` 的 `lea rbp,[rsp-0x1290]; sub rsp,0x1390` → rbp=rsp+0x100，`[rbp+0xe58]`=out(rsp+0x70)+0xee8（与 0x1805ba590 的 out+0xee8 同 perm，验证一致）。写扫描器时要按 prologue 算 K=rbp-rsp。
- **已得 (偏移→perm 前几项) 表**（row0 解码值）：0x4→[155,219,28,92]=150525；0x9 计数=4；0x10 起 stride 0x74 PID=1/2001/2002/99999；0x644→[111,71,120,91]=1090；0x67c→[18,34,50,66]=-15000；0x684→[69,169,85,52]=-2660；0x6e4→[182,214,155,129]=800；0xed0/0xee0/0xee8/0xef4/0xefc/0xf04/0xf0c/0xf14/0xf1c/0xf24/0xf2c 各 perm 解出=0（其中 0xee8 perm=[0,203,189,38] 与 0x5ba590/0x5c9220/0xada110/0xb90b10 一致）。另 0x180b1a75b 函数里 `rbx` 指向另一结构（[rbx-8],[rbx],[rbx+8],[rbx+0x10]… stride 8，解码后写 [rsi-4],[rsi],[rsi+4]…），不是 out，勿混。
- **下一步**：把 27 个调用点（含它们调用的 helper，如 0x180adb0d0/0x180ada7b0）的解码循环逐个映射到 out 偏移，得到完整 (字段偏移, 变换) 表 → 写 encoder（yml→out）→ 在 my_GetKartPhysParam 里按当前车 id 填 out。工作区已存 `work/scripts/phys_map.py`（frame K 计算 + 偏移映射）。

### 2026-12-30 15:55 物理复查（v161 后）：表A key≠uin → 官方分支在离线包 mode=1 下走不到；下一步要 Windows 只读 dump

- 用户 m05705「那我们继续，把车物理修好」→ 本轮只读复查（未改 VM、未部署新 DLL；`work/tests/archhook.c` / DLL 现状仍为 v161，见 02:28 节）。
- 复查结论（证据：`work/evidence/v160t_archhook.log`、`v161_archhook.log`、`v161_game_plain.log`）：
  1. `cdc+0xaa22/aa24` 在 v160t（用户实跑 3 局）只在 (0,0)↔(1,1) 之间切换 12 次（frames 3234/4184/4315/12450/12607/12696/12779/21640/21787/21870/21955），从未出现 (0x2a,0x0c)（按 id 查表A）或 (0x2a,0x16)（按 0x1803d0f70 查表A）；v161 也只在 frame 2817 由 (0,0)→(1,1)。
  2. 服务端 mode=1 发出的 551 payload（1212B）与 `EncryptKart/0.yml` 的 Data 完全相同；解码后表A 唯一一行的 key=1042431592 ≠ uin 10105 → 即使进入 (0x2a,0x0c) 也匹配不上（key 是该模板原账号的 uin）。v161 日志：`PHYS151 #n id=10105 o22=1 o24=1 rawcnt=6949 cntA=1 match=-1 keys 1042431592`、`PHYS156 fill=1 out4=929abf89`。
  3. 25066 的 3 张 12 行表是 NPC AI 等级物理（`Bot/NPCKartAIPhysParaCfg.yml`），不是逐车物理；通用分支 `0x180728bee` 按 `lev=[player+0x80bc]` 取行，VM 本地玩家 type=0、lev=0（v159 曾见垃圾值 1056730974，被 clamp 到 12）。
  4. → 离线包 mode=1 下所有车只能拿到同一份 0.yml 记录（v156–v161 的 fill 就是把 row0 塞进 out）；要「逐车不同」只有两条路：mode=2 的 Kart28346 路径（服务端 `0x4a4b30` 读 `Kart\%d.yml` 的 PhysInfo → 28346/内层 551 484B，v147 曾实测发出），或 Windows 真机数据。
- 另：`~/Downloads/QQ飞车-Windows抓取-20261227-2/dump_player_user.sql` 的 baseinfo 显示 **Windows DB 的 Uin 也是 10105**（与 VM 相同）→ Windows 的 551 key 同样匹配不上 10105，说明 Windows 也走不到 S1（除非 Windows 的 cdc 状态/lev 不同）。Windows `dreamland.log`（8.28MB）是 `[u32 len][加密块]` 二进制（熵 5.47），未解密。
- **下一步（等用户）**：Windows 只读内存 dump 工具包 `~/Downloads/QQ飞车-Windows侧-物理内存只读dump-20261230/`（README 已写，VM 内已跑通）→ Windows 真机按 README 跑 `lobby`/`race1`/`race2`，回传 `out_*` → 对比 VM 的 cdc 状态 / 表A 行 / player lev 即可确定 Windows 走哪条分支。

### 2026-12-30 08:45 用户怀疑「离线服务端检测代理后不给数据」的核查结论：不成立（`抓包嫌疑` 仅日志）

- **用户问题（m05232）**：Windows 加本地代理后延迟 400+（正常 <10）、点创建房间无响应、切换背包装备没反应；怀疑离线作者加了检测代理/逆向就不加载、不回数据的逻辑。
- **服务端唯一相关逻辑 = 纯日志**：`offline_server_437.exe` 里 `抓包嫌疑` 串（VA 0x6eb770 `[抓包嫌疑:][UIN:{:d}][IP:{:s}]]`）全文件 1 处，唯一引用在 `GameServer::OnClose`（0x5cd0e0–0x5cd3xx，经 `[this.vt+0x24]` 取连接数据 out）：仅当 `out != 0 && out+0x60(uin) > 0x2710 && errcode ∈ {10053, 10054}` 时写这条日志，随后只做 `0x5cac20(out)` 清理（uin<10000 再 free out+0x5f8 + `0x515da0(out,1)`）。**无全局标志、无踢人、无延迟、无扣数据**。服务端无有效 proxy/代理/延迟/Ping/debugger/逆向/WPE/Fiddler 等字符串；导入表里 CreateToolhelp32Snapshot/Process32FirstW/Process32NextW/OpenProcess/CreateProcessW/IsDebuggerPresent 在 .text 里 0 处引用（无调用）。
- **session_A（Windows+代理，`~/Downloads/QQ飞车-Windows抓取-20261227-2`）实测**：流程实际全部完成：17:37:24 登录 → 17:37:47 大厅 → 17:40:33 多人 → 17:41:10 点确定创建 → **17:41:33 已进 6 人房 NO.101**（截图确认）→ 17:41:53 开背包 → 17:42:15 装扮页 → 17:42:37 个人信息 → 17:44:33 退出。所谓「无响应」实为每次约 30s 等待：connections.log conn5(355B MsgID100) 17:37:38.464→17:38:08.355 无 S2C、conn7(371B) 17:40:33.558→17:41:03.358 无 S2C；服务端日志 OnAccept 7=.696/8=.881/9=26.105/10=37.957/11=38.465/12=08.357/13=33.559/14=03.360。**根因是离线服务端换连接时把新连接（67B MsgID20002 辅助 / 355/371B MsgID100）的消息记到旧 ConnID 名下→不回包→客户端 30s 超时再建新主连接**（`login_wait_experiment/README.md`；实验代理 `loopback_proxy_fast.py` 丢弃 67B MsgID101 让主连接复用 pooled upstream 后 30s→0.57s，17:56:29.025 丢 101 → .598 新主连接复用 → 服务端下发 1,852,334B 并关闭 → 17:57:02 截图已进大厅）。VM 直连也有同样 30s 超时（`v160t_game_plain.log` 行 7159 `Socket send some data, but recv no response, time out`，v107b 时期同样）。→ 不是代理检测。
- **背包装备**：session_A 服务端日志（515 行，17:41:53–17:42:38）客户端发了 24028/24251/28346/538/348/421/175/440/24766/28412/28413/122 等，但**全程 0 条 MsgID 130/158/316**（直方图 28346×105、24251×63、538×49…）；对比 VM 直连 `v160t_game_plain.log` 行 27006–27009：点装备立刻 `AvatarNet.cpp:502 RequestChangeItemStatus changeType=0` / `发装备消息，装备个数=2` → `MsgID:130` → 服务端回 527 `CNotifyChangeItemStatusPara(sizeof=7088)` → `OnNotifyChangeItemStatus`。即 Windows 抓包那轮是**客户端没把装备请求发出来**（不是服务端不回）；是否点击落空/客户端状态问题待查。
- **延迟 400+**：代理自身中继很快——session_A `conn_006_*.idx` 时间戳 C2S→下一条 S2C 中位 1.7ms、最小 0.04ms；`loopback_proxy_full.py` 的纯 Python checksum 实测 512B 0.012ms / 4KB 0.095ms / 16KB 0.38ms / 64KB 1.45ms，不会造成 400ms。客户端确有延迟/时间同步机制：TopKart_vm.dll 0x181b597a3 `当前延迟: %d ms`、0x181b66460 `[NetModule]<CsProofreadTime> OnResponseMeasurePing() ... netDelay=%lld, mMinNetDelay=%lld...`、0x181b66670 `OnResLogin() SendPingMsgTimes=%d...`；但 VM 日志无 netDelay/当前延迟 打印；60s 心跳 MsgID 1400 在 VM 与 session_A 都有（VM srvlog 6 次、session_A 5 次），session_A conn_008 idx 17:42:03.411 C2S 58B 后 0.4s 内无 S2C（VM 服务端 exe 无 MeasurePing/ProofreadTime 串）。**400+ 数值来源未证实**，但不是代理中继慢，也没有服务端故意延迟的证据。

### 2026-12-30 07:30 version.dll 逆向分析包（用户 ~/Downloads/version.dll_逆向分析.7z）评估：与车物理无关

- **包内容**（已解到 `/tmp/ver_analysis/version.dll_逆向分析/`，未改工作区）：对象是 Windows 离线版 `QQ飞车单机版\Releasephysx27_64\version.dll`（16,822,272B，sha256 `82bb1933…a8cc3b` = VM `C:\Games\QQSpeed\backup\version.dll.orig`，非 VM 当前 stock `version.dll` 83,576B sha `707d7f46…`）。结论（REPORT.md）：17 个 version 导出转发系统 VERSION.dll；后台线程 inline hook `ws2_32!connect`（首 5 字节 E9 → 私有 RWX 跳板 → version.dll+0x2510 虚拟化 handler）；真实 `Network.dll+0xfd40` 包装函数请求端口 **80/443** 时 handler 解析端口/IPv4 后不调用原 connect 直接返回 `WSAECONNREFUSED=10061`（~1ms），而包装函数只把 `-1` 当失败 → 正错误码被误判成 `true`（HTTP/HTTPS 快速失败伪装成功）；其他端口（47831 实测连通、3074/8080/8443/27015 走原 connect 等待系统结果）不受影响。精确判别谓词仍在虚拟化 handler 内未恢复；无菜单/窗口/热键证据；与 IRML/授权的关系未证实。包内无 28346/551/25066/KartPhys/GetKartPhysParam 任何内容。
- **对当前任务（逐车物理/551/表A/cdc 状态）无直接帮助**：version.dll 只影响 connect() 的 80/443，游戏走 127.0.0.1:27015 的连接不变 → 不能解释/修复 551 表A key≠10105、cdc 一直 (1,1)、25066 三张表是 NPC AI 等级的问题。它**修正了旧交接文档的说法**（`Mac-PD-实机测试交接文档.md` 说 version.dll 是"离线补丁核心/重定向到 127.0.0.1"——实际只是网络兼容代理，不修改游戏逻辑或物理数据）；VM 用 stock version.dll 只少了 80/443 快速失败行为（若有 HTTP(S) 外联会等真实超时，与物理无关）。
- 可借鉴的方法：Frida 隔离探针 + RVA 重建 PE（`unpacked/version_unpacked_rva.exe`）+ Stalker 轨迹分析虚拟化 DLL（`scripts/`、`evidence/`）；若以后查 VM vs Windows 的网络/登录时序差异可参考。

### 2026-12-30 06:25 v160 用户实跑 + 物理数据链新发现（25066 三张 12 行物理表 / 551 逐车 / 表A key）

- **用户实跑（05:46–05:58，v160 DLL，GameApp pid 8824，3 局）**：`work/evidence/v160t_archhook.log`（31MB）、`v160t_game_plain.log`、`v160t_srvlog.bin`（`20261230053622_log.txt`）；解码副本 `/tmp/g160t.txt`、`/tmp/s160t.txt`。3 局车 `db_id=10020 / 113419 / 117936`（`初始化物理车 id=74362/113419/117936 type=6`），`PHYS156` 共 30 次全部 `fill=1 out4=929abf89`、`V153 KPLOAD` 12 次 row0 完全相同 → **所有车仍拿同一份 row0（EncryptKart/0.yml 模板），无逐车差异**。用户 05:49 说"没有游戏大厅"是登录前瞬间（当时停在 startmenu，`Delay Because Not Rec ResponseLogin`），随后正常进大厅并打完 3 局，非故障。
- **551/25066 数据链（服务端+客户端反汇编，已核对）**：
  - 服务端 `0x4a35a0` 读 `.\EncryptKart\%d.yml` 的 `Data`（mode=1），唯一调用 `0x4b9acd`（551 发送路径，`push 0x227`@0x4b9ab4）。`0x4a4b30` 读 `.\Kart\%d.yml` 的 PhysInfo（逐车），调用点 `0x4b9d55`（mode=2 的 551 发送，`push 0x227`@0x4b9e6e）与 `0x4c11f8 / 0x4c1642 / 0x4c1b6f`（25066 构造，`push 0x61ea`@0x4c11bf/0x4c2440/0x4c25fc）。`0x4a3960`（Kart28346 ByteY/ByteP）只被 `0x4a4a01` 调。
  - 客户端 25066 = **CNotifySvrConfig3Para**（wire 14682B → 展开 56001B=0xdac1）。handler `0x1807704ac`（`cmp edx,0x61ea`）：memcpy 到 `(MsgDataCache对象)+0x80549`（**不是 tk+0x80549**，tk+0x80549 是 .text 代码），随后 memcpy 到 tk+0x80549/0x80ebc/0x82ec0、byte tk+0x83833←payload[0x32ea]、tk+0x83834←payload[0x32eb]，再 `0x1807707a5 call 0x18071ef80(SetKartPhysParam, rdx=payload)`。
  - `SetKartPhysParam 0x18071ef80`（唯一调用者 0x1807707a8）填 **3 张物理表，各 12 行，行步长 0x973**：表0 `count[0x18224cdd0]=12` 行 `0x18224cdd4`（模板 payload[0..0x973)+子块 payload[0x973..]）；表B `count[0x182253f38]=max(old,payload[0x32ea])` 行 `0x182253f3c`（模板 payload[0x2977]+子块 payload[0x32eb] 0x2124=12×0x2c3）；表C `count[0x18225b0a0]=payload[0x5d82]` 行 `0x18225b0a4`（模板 payload[0x540f]+子块 payload[0x5d83]）。重置函数 `0x18073a352-0x18073a3c7` 把三表 count 清零并各 memset 0x7164（12×0x973）。
  - `GetKartPhysParam` 分支：`(aa22,aa24)=(0x18,*)`→表0[clamp(lev)-1]；`(0x28,*)`→表C[clamp(lev)-1]（读 0x18225b0a0）；`(0x2a,0x0c)`→按 id 查表A（0x1822055f2 count，行 0x1822055f4 步长 0x1310，key 在行+0xed8，逐字节 `ror5/add62/rol2/查tk+0x1abcf30/sub12/ror6/xor3a/ror1` 后与 id 比）；`(0x2a,0x16)`→同样查表A（按当前玩家）；否则 `0x180728bee`：`edi=clamp(lev,1..countB)`，取表B[lev-1] 原地解码到 out。
  - **VM 内存实测（pid 8824，base 0x7ffb3bba0000，ReadProcessMemory 只读）**：`count0=countB=countC=12`；**36 行互不相同**（md5 各不同），**表B 与表C 12 行完全相同**，表0 与表B 不同；三表所有行前 48B 相同 `000000000401000000640000008d170000080c0000…`；row0 原文见 b95/b96。→ **更正（06:34 查实）**：这 12 行**不是逐车物理，而是 NPC AI 等级 1..12 的物理**——服务端 25066 构造里循环的列表 `[0x720c6c]` 由 `0x49da00` 加载 `.\Bot\NPCKartAIPhysParaCfg.yml` 的 `NPCKartAIPhysParaInfo`（`#NPCAILevel 1..12`，含 ForwardAccel/BackwardAccel/CompensateParam/NpcDriftRate 等）；Bot 目录另有 `NPCPlayerKartAIPhysParaCfg.yml`、`NPCRankedMatchKartAIPhysParaCfg.yml`（对应另外两张表）。VM 的 lev=垃圾值（v160 已改为 fake lev=1）→ 永远只取 NPC AI 等级 1 那一行，**本地玩家的物理仍然不对**；真正的逐车物理应从 551/表A（服务端按车 ID 自动取 `EncryptKart/%d.yml` 或 `Kart/%d.yml`，无需人工映射几千辆车）来。
  - `lev = player+0x80bc`（nAiLev）写入点：`0x180840fc0`（NPC init=1）、`0x180841794`（`movsx eax,word[rdx+0x33a]`，随后置 type=6 调 beta78_NxNpc_NewPosFromUDP）、`0x180842532`（clamp 1..12，调用者 `0x180754995`（NPC 循环）、`0x18084547d`（`movzx edx,byte[rsi+0x21d]`，函数 0x180844ec0）、`0x1808c3c09`、`0x1808c854d`（word [r12+0x33a]/[rsi+0x33a]））→ 人类玩家对象没走到这些写入，所以 lev 是垃圾值。
  - 表A/`so`：`KpLoad 0x180790e50`（唯一调用 0x180791446）从 `so=*(tk+0x22622a8)` 读 count@so+0xad97c、原始行@so+0xad980 步长 0x8ad8，解码进表A。实测 so=0x13449040，raw row0 head `e0fc6f3dfb7f0000…`（含指针），raw [so+0xad980+0x35d4]=`3cd470d4`；KpLoad 变换（`0x180787250` → stageA）得表A row0+0xed8=`8e13f813`；查找分支 stageB 解码得 **0x3e223e68 ≠ 10105**（match0=-1）；stageB 是 stageA 的逆变换（`stageB(stageA(b))==b`，但 `stageB(stageA(t1(b))) != b`）。→ 551 载荷经 KpLoad 得到的唯一一行 key 不是 uin 10105，说明这条 551 数据（EncryptKart/0.yml 模板）本身不是给本地玩家 uin 的记录，或 key 另有含义（未解）。
- **仍未解/下一步**：① 如何让本地玩家按**车 ID**取到 12 行表里对应那行（需要确认 12 行的顺序/来源：服务端 `0x4c11f8/0x4c1642/0x4c1b6f` 三次 `0x4a4b30` 分别读哪个 id、写入哪个 arena 的哪一行；或人类玩家 lev 的真实来源）；② `(0x2a,0x0c)` 状态从未出现、表A key≠uin；③ 用户实测 v160 手感（尚未反馈）。
- 工具：宿主机 `/tmp/disva.py <va_hex> <n>`（反汇编 TopKart_vm.dll）；`/tmp/rd_phys.ps1`、`/tmp/rd2..rd5.ps1`（经 base64→`certutil -decode` 写入 `C:\Windows\Temp\` 后用 `prlctl exec powershell -File` 只读进程内存；函数名别用 `Rd`/`RM`，PowerShell 里是 Remove-Item 别名）。`prlctl exec powershell -EncodedCommand` 长参数会报 "Unable to open new session"，用文件方式。

### 2026-12-30 05:41 v160（当前在用）：本地玩家 lev 垃圾值 1056730974 → `my_PhysLookup` 改为 `lev<=12` 才用真指针，否则 fake lev=1（走官方 row1 表 A 分支）；VM 已重启+登录大厅待用户实测

- **根因（v159 实测）**：`PHYSLOOKUP` 日志 `real=00000000D178E920 lev=1056730974` —— v143 的 `lp && lev>=1` 把真 `CNxPlayer*` 放行，`GetKartPhysParam` 在 `0x180728bee` 把 lev clamp 到表 A count(12) → 用 **row12**（不是 row1），所以 v156 之后车辆物理其实一直是错的 row。`GetKartPhysParam` 官方设计里本地玩家应走 `(cdc+0xaa22=0x2a, aa24=0xc)` 分支（key=uin 查记录），但 VM 的 cdc 状态只有 (0,0)→(1,1)（匹配时），551/25066 到达后也不变。
- **v160 改动**（`work/tests/archhook.c`，备份 `archhook.c.bak_v159`）：`my_PhysLookup` 条件 `lp && lev>=1` → `lp && lev>=1 && lev<=12`（真对象 lev 为垃圾值 1056730974 → 走 `g_physfake`，`*(int*)(g_physfake+0x80bc)=1` → lev=1 → 表 A row1）。`build_archhook_v160.sh` → `work/tests/archhook_new_v160.dll` 562,742B sha256 `2cb07408f16525ddc676b8c14ed18e19d8637528b3259562012df1bbfebe1d59`；`work/scripts/_v160_lobby.ps1`（起服务器+部署+登录+大厅）、`_v160_race.ps1`（=v159 race 脚本 sed v160）。
- **v157–v159 诊断（已过时，仅备查）**：v157 dump 表 A row0 到 `work/evidence/v157_tabA.bin`；v159 加 `PRE159`（fill 前 out）与 `OUT159`（fill 后 out）—— 证明 row0 来自 `0.yml` 静态模板（EncryptKart/0.yml Data 前 2 字节 04 bc + 1212B payload，与 551 payload 同源），与逐车 `Kart/%d.yml`(25066) 无关；`work/evidence/v159_*`。
- **显示问题（重要）**：05:00 之后 VM 显示器休眠/熄屏一次，之后 GameApp 新进程登录进大厅窗口**全白**，`game_plain.log` 出现 `Texture9.cpp:440 CTexture9::getVMem CreateTexture : D3DPOOL_DEFAULT 失败` ×507（D3D9EX 设备纹理创建失败，VM GPU 状态坏了）；`powercfg` 里显示器/睡眠超时都已是 0，原因未定。**`prlctl restart "Windows 11"` 重启 VM 后恢复**（重启后 D3DPOOL 失败 0 次，截屏正常）。
- **当前 VM 状态（05:40）**：VM 05:35 重启；服务端 pid（`点我启动服务器 别乱点.exe` 起，日志 `Logs\20261230053622_log.txt`）监听 27015；GameApp **pid 6860**（v160 DLL，sha 已校验 2CB07408…），05:38:13 点登录，05:39:51 进大厅；截图 `work/evidence/v160c_lobby.png`（正常大厅：多人游戏/等级201/点券660000）。证据 `work/evidence/v160c_*`（archhook 1.17MB、game_plain 590KB、render.log、dbg.log、snap.log、s2c/c2s dump、srvlog 12,167B）。**尚未在 v160 下跑过任何一局**——等用户实测手感；跑完后看 archhook 里 `PHYSLOOKUP ... FAKE lev=1` 与 `PRE159/OUT159`（out4 应为 row1 的 89bf9a92 类值而不是 row0 的 92929292/929abf89）。
- 工具：`work/scripts/_v160_wake.ps1`（SetCursorPos 唤醒+截屏）；`run_owen2.sh` 在 VM 重启后 schtasks /run 没起来（旧 `agent_done.txt` 残留导致返回旧输出）→ 需先 `del agent_done.txt/agent_out.txt` 再 `Start-ScheduledTask -TaskName agent_task_run` 手动触发。

### 2026-12-30 04:20 v155/v156：物理表A row0 注入 out（fill=1，车能开 226km/h）——待用户实测手感

- **v155（只加日志，`archhook.c` 基线= v154；备份 `archhook.c.bak_v154`；DLL `work/tests/archhook_new_v155.dll` 561,718B sha256 `54fe3fe9c2217b19e560ba1bd9c836b423a473d41358638e876eb00a4b0ef823`）**：
  - `my_FrameUpdate` 末尾每帧采样 `cdc=*(tk+0x216b2f0)` 的 `aa22/aa24`，变化才打印 `V155 STATE #n frame= o22= o24= prev=`；`my_IfaceDispatch` 日志上限 30→4000（`IFACE DISPATCH` 全量 type/msgid）。
  - 结果（`work/evidence/v155race_archhook.log`，v155 跑完 c1/c2/c3 进比赛 MapID 372）：**只有两次状态变化**：`#1 frame=1 o22=0 o24=0`（初始）、`#2 frame=15762 o22=1 o24=1`（紧跟 `RGS #169 msgid=1400` 发送"开始匹配"之后）；此后直到 551 到达（`INNER DISPATCH #3 mid=551 len=1212`，`KPSTATE … cdc22=00010001`）和 `PHYS151` 时刻都是 **(1,1)**。→ VM 里 cdc 状态从未变成 (0x2a,0x0c)/(0x2a,0x16)，也从未收到 106/500/12033/11405/1601 这类会改状态的消息（`IFACE DISPATCH` 232 条全是 type=2，最大 msgid 28341/21032，无 106/103/104/500/12033/11405/1601；RGS/GSS 的 msgid=106 是客户端→服务端请求，不是收包）。
- **v156（改动：`my_GetKartPhysParam` 在 `o_GetKartPhysParam` 返回 1 且 out 全 0、且表 A cntA>=1 时，`memcpy(out, tk+0x22055f4, 0x1310)` 把表 A row0 当作 out（=官方 (42,12)+key 命中分支会做的事，绕过 key 1042431592≠10105）；日志 `PHYS156 #n force= fill= ret= out0= out4=`）**：
  - 构建 `work/scripts/build_archhook_v156.sh` → `work/tests/archhook_new_v156.dll` 561,718B sha256 `4b0ace48728f18a78064c29f0746809a7cd5552667d1848bfe944eca8cda164b`；运行脚本 `work/scripts/_v156_race.ps1`（= _v154_race 改版本号）+ `_v152_c1/c2/c3.ps1` 点 创建房间(253,357)→确认(896,588)→开始游戏(210,122) + `_v156_copy.ps1`。
  - 结果（`work/evidence/v156_archhook.log`、`v156race_archhook.log` 10.4MB、`v156race_game_plain.log` 1.2MB、`v156race_srvlog.bin`）：`PHYS156 #1..#5 fill=1 ret=1 out0=00000000 out4=929abf89`（与 row0 dump 一致）；`初始化物理车 id=74362 type=6 db_id=74362` → `InitTecentCar 正常 10105`；无"该车的物理参数未配置"断言；进赛道 MapID 143「轨道23区」画面正常（`v152e.png`）。比赛全程 GetKartPhysParam 被调 30 次，全部 fill=1。
  - **驾驶验证（`work/scripts/_v156_drive2/3.ps1`）**：`keybd_event(0x26 Up)` 无效（含 extended 0x48）；**`keybd_event(0x57 'W', scancode 0x11)` 有效**：按住 4s 后截图 `work/evidence/v156_drive5.png` 显示车速 **226 KM/H**、车已离开起跑线（此前 `v152e.png` 静止 000）。→ v156 的 row0 物理可让车正常加速行驶（与 v143–v147 的 out 全 0 不同）。**注意：该 226km/h 是否等于该车原版值、是否各车有差异仍待用户实测/对比 Windows。**
  - 已知局限：row0 是 `EncryptKart/0.yml` 里唯一那条记录（key=1042431592，不是 10105），所有车都会拿到同一份 row0 数据 → **尚未解决"不同车不同手感"**；真正原版路径应是 (42,12) 状态 + key=uin 的记录（或 lev 表 2），VM 两条路都缺数据。
- **当前 VM 状态（04:19）**：GameApp pid 6036（v156 DLL）在比赛「轨道23区」中（MapID 143，时间已 5 分+），服务端 pid 9084（日志 `Logs\20261230040518_log.txt`），mode28346=1。
- 辅助：`work/scripts/_v156_copy.ps1`（拷贝 Temp 日志到 `work/evidence/v156race_*`）；注意 run_owen2.sh 偶发返回上一次的 agent_out（任务没起来），看到输出是旧的就直接重跑；`_v152_c1/c2/c3.ps1` 是通用点击脚本（与版本号无关）。

### ❗高优先级：正确的进入游戏点击流程（用户 m01580，2026-12-30 02:33 声明）

- **进入大厅后：直接可点击「多人游戏」→「创建房间」→「开始游戏」。这就是正确的进入游戏流程。**
- 前置条件：**需要在大厅等待一段时间（用户目前没精确计算）之后，才能正常创建房间并进入房间**；等太短会点不动/走偏（前几轮 v151 raceA/raceB 就是这样没进比赛的）。
- 后续做 UI 自动化进比赛时一律以本流程为准；不要再绕「跃动大闯关/快速开始」页面去点。

### 🎯 长期目标（用户 m01569，2026-12-30 02:30 追加 — 最高优先）

1. **还原原版游戏的不同赛车的手感！** —— 驾驶操控感受要与 Windows 原版一致，且不同赛车之间保留原版应有的手感差异（不能所有车都用同一套参数）。
2. **对齐原版赛车性能数据！** —— 每辆车的性能数据（速度、氮气速度、加速、漂移/集气等物理参数）要与 Windows 原版对齐。

> 说明：这两条与用户 m00026「做车物理，同时目前的游戏内车的位置不正确」是同一条车物理主线；v151 的 `PHYS151` 诊断 + 表 A/S1 路径就是为此做准备。验收方式：与 Windows 原版逐车对比手感与物理数据。

### 2026-12-30 02:28 ⚠️ 最新状态：v151 物理诊断+表A试验 DLL 已在 VM 运行（用户："这个版本目前没什么大问题，先更新md文件"）

- **本轮背景**：用户 m00026 指令「做车物理，同时目前的游戏内车的位置不正确。」→ 本轮做了只读分析 + v151 诊断/试验 DLL 并实跑 3 轮 → 用户 m01554「这个版本目前没什么大问题，先更新md文件」（即保留 v151 现状，先记档；用户要求"停"过一次后只更新 MD）。
- **当前 VM 在线状态（02:17 结束 raceB 时）**：服务端 `_v151_raceB.ps1` 02:11:25 重启（日志 `Logs\20261230021125_log.txt`，mode28346=1）+ GameApp pid **3468**（加载 **v151** DLL），已登录 U10105（等级201 点券620000），停在**经典大厅 roomsel（快速进入页）**，不在比赛中，无 ps1 任务在跑。旧 pid 9460/5972（v147 回退时）已被 `_v151_*.ps1` 开头杀旧进程步骤替换。
- **v151 改了什么**（`work/tests/archhook.c` = v151 源码；v150 原样备份 `work/tests/archhook.c.bak_v150_pre151`；基底=`archhook.c.bak_v146`）：
  - 新增辅助 `v151_ror8 / v151_rev8 / v151_key_byte / v151_cnt_byte / v151_tabA_find`；`my_GetKartPhysParam` 内打印 `PHYS151 #n id= o22= o24= rawcnt= cntA= match= keys…`；若表 A 里找到同 id 行则临时写 `cdc+0xaa22=0x2a, +0xaa24=0x0c` 调原函数再恢复，打印 `PHYS151 force= ret= out0=`（**注意：该强制分支至今从未实际触发过，表 A 在大厅/登录态为 0 条**）。
  - **RVA 纠正**：表 A count=`tk+0x22055f2`（u16，两字节解码后按 signed short，clamp ≤20；大厅 raw 0x6969→0），20 行×0x1310 从 `tk+0x22055f4` 起，每行 id key dword 在 `tk+0x22064cc+i*0x1310`。**v150 里的 `0x2205f2` 也少了一位（正确 0x22055f2）**；v149 崩在 `libtcmalloc_minimal.dll+0x6ea7` 是 `[rdi+0x82205f2]` 越界。
  - key 字节解码（按 0x180728990 汇编）：`ror8(al,5)→+0x62→rol8(al,2)→tab[tk+0x1abcf30+al]→−0x12→ror8(al,6)→xor 0x3a→ror8(al,1)`。count 字节：`ror4→rev8→ror2→rev8→not→ror4→rev8→−0x5a`（`perm` 表达式=bit-reverse=rev8，已实测验证）。
  - 构建：`bash work/scripts/build_archhook_v151.sh` → `work/tests/archhook_new_v151.dll` 554,995B sha256 `152a675cee3a8371498e05b33ec8ac6f76ba0b208319c1edb6d46c4d51984395`（objdump 核对 DLL 里 `lea 0x22055f2(%r14)`、`movzwl 0x22055f2(%r14)`、`lea 0x22064cc(%r14)` 都在）。
- **静态分析结论（`work/evidence/TopKart_vm.dll`，ImageBase 0x180000000）**：
  - `GetKartPhysParam` tk+0x71f470：`memset(out,0,0x1310)`；`0x1803d0e50(id)`（GetNxNpc，过滤 type∈{5,6}）为空→失败出口 0x18072ffe4；否则 `rdx=player`，`edi=[player+0x80bc]`，`ax=u16[[0x18216b2f0]+0xaa22]`：`==0x18`→表 `0x18224cdd4`(count@0x18224cdd0, stride 0x973)；`==0x28`→表 `0x18225a731`(clamp@0x18225b0a0, 默认字段 0x12c/0xaa/0xf0/0xf0/0xc8/0xbe/0xc8/0xffffffe2)；否则 0x180728844：谓词 `0x180f512d0`（`aa22==0x2a && aa24==0x0c`）→ **S1**：表 A 按传入 id 线性匹配（4 字节 key 解码后 cmp），命中 memcpy(out, row, 0x1310) 返回 al=1，否则 al=0；谓词 `0x180f51570`(`0x2a && 0x16`)→ **S2**：表 A 按 `0x1803d0f70()`（当前激活车 id）匹配；都不满足→**通用表** `0x182253f3c`（count@0x182253f38=12，stride 0x973，idx=min(lev,maxlv)-1）。VM 现状 `aa22/aa24` 一直不满足 → 永远走通用表（v143 的 g_physfake lev=1 取的是它第 1 行）。
  - **表 A 的加载**：`0x180790e50` 启动时从 `[0x1822622a8]`（运行时= `CSSafeCNotifyKartPhysParamPara` 对象 0x13054040，vt/col/tdr 见下）解码：`memset(0x1822055f0,0,0x477d8)`；count 从 `r14+0xad97c`（`0x180783e10`）读，20 行 `0x18078f570(dst=0x1822055f4+i*0x1310, src=r14+0xad980+i*0x8ad8)`；随后还有表 B（count@0x18221d336、行 0x18221d338、src r14+0x15b260/15b268）、表 C（count@0x18223507a、行 0x18223507c、src r14+8/0x10）、以及 0x18224cdbe/c0 起的等级表（r14+0x208b4a…；`r14+0xad8f4` 的 dword 解成 count）。`0x1822622a8` 运行时=0x13054040，RTTI `. ?AVCSSafeCNotifyKartPhysParamPara@@`。
  - **28346 处理链**：TopKart 里 `0x180745218: cmp ebx,0x6eba` → functor `{0x18073f710, edi}` → `0x1807467a0`（`OnServerMessage_NotifyEncryptedMsg` Lua/Task 调用桥）→ Lua `cmd_ForbiddenStartGame`（该 Lua 字符串只在 .tvm0 虚拟化代码被引用）。`0x18073f710` = `jmp 0x182710469`（.tvm0，静态不可读）→ 推测它把负载写进 Safe 对象并被 loader 解码成表 A；服务端 `0x4a4840→0x4f4180` 在开局时发的 28346/内层 551(1212B) 即此包（v148 日志里 4 局 4 次 inner 551）。
  - **运行时只读探测（01:40 大厅，pid 5972/v146）**：`cdc=[0x18216b2f0]=0x3cb3a040`，`cdc+0xaa20: 65 00 01 00 01 00` → **aa22=1, aa24=0**；表 A raw count 0x6969→0（20 槽默认行 `00000000 92929292 000f0000 00000000 a1404040 00000000 4ce7e7e7 00000000 ccf1b2b2 00000000 7f787777 00880000`）；`Safe` 对象 `+0xad970` 全 0xf5（未填）；`[0x18216b590]`=CLevelManager 0x10d87e070，其 uin 数组 `+0x99` 第 2 槽=0x2779(10105)，`+0x9140` 对象 0x10dcb8d40。
  - 其它已查：`GetNxNpc` 只匹配 type 5/6，本地玩家 `CNxPlayer` type=0（v148 DIAG: GetPlayer(10105)=F70F6F60, type=0, lev 不可读/垃圾）；v134 改 call site 到 GetPlayer 拿到 NxPlayer，但 `[player+0x80bc]` 不是有效 lev → v143 起改用 g_physfake(lev=1)。
- **v151 运行记录（3 轮，全部已复制证据到 `work/evidence/`）**：
  1. `_v151_run.ps1`（01:55:58 起）：部署 v151（installed sha=152A675C… 一致）、ASpeedConfig 行 39 恢复 `  mode28346: 1 ##1`、登录成功（game_plain 行 2783 UpdateMoney Exp:100179999 Lvl:201）、无 PHYS151/PHYSGET（未比赛）。
  2. `_v151_raceA.ps1`（02:02:17 起）：登录后大厅（s0 有「任务活动/7日签到」弹窗，点券620000）→ RealClick(1271,246) 关弹窗(s1) → RealClick(512,147) **命中顶栏「跃动大闯关」tab**（`点击上报 index：13120`→LoadLuaFile CRequestHyperSpaceJumboGetCfg → RequestGameServer 24202 → CResponseHyperSpaceJumboGetCfg 58062 → `GotoUIScreen HyperSpaceJumboPreScreen`，s2 显示跃动大闯关页：左「创建房间」右「快速开始」竖条）→ 2.6s 后 RealClick(527,300)（截图裁图核对=快速开始竖条正中）**无任何反应**：game_plain 无点击记录、服务端 02:05:56 后无新请求，10s 后仍停留该页（s3/s4）。证据 `v151r_s0..s4.png` + 覆盖后的 `v151_*` 日志。**教训/线索：v147 时代点这里能进极速航天城 loading（`v147_s8.png`，房间截图 `v147_s9.png`）；v147 当时是先进房间/等待更久（c4→c5 间隔 43s），可能本次点太早（界面刚 OnEnter，`CResponseQuickRPCPara`/RoomList 数据还没到齐）。**
  3. `_v151_raceB.ps1`（02:11:25 起）：这次登录后「任务活动」弹窗**延迟出现**（s0/s1 尚大厅无弹窗），脚本先点的 (1271,246) 落空 → 再点 (512,147) 走到 `点击上报 14001/2001` → `GotoUIScreen roomsel`（经典大厅"快速进入"页）；loop 里等 "HyperSpaceJumboPreScreen+CResponseQuickRPCPara" 25s 超时；随后 (527,300) 单击/双击 与 (550,365) 在 roomsel 上命中了「创建房间」（`点击上报 14010/7002`→LoadLuaFile createroom.luc→CreateRoomDlg `_curPresetOBNum=4`）；s5..s11 期间截图还是大厅+弹窗样式，但 s11（2:17）已显示 roomsel 经典大厅（快速进入/创建房间/荣耀排位… tab + 立即竞速/立即排位，房间列表空）。**三轮都没进比赛 → v151 的 PHYS151/PHYSLOOKUP/PHYSGET 全部 0 条（archhook.log 只有 `KARTPHYS PATCH done(v143) … maxlv=0`、`=== GetKartPhysParam hook … create=0 enable=0` 2 行）。**
  - v151 证据：`work/evidence/v151_archhook.log`(6,333,822B)、`v151_game_plain.log`(1,000,837B, 11,015 行)、`v151_render.log`、`v151_dbg.log`、`v151_snap.log`、`v151_s2c_dump.bin`、`v151_c2s_dump.bin`、`v151_srvlog.bin`(24,465B=20261230021125_log.txt)；截图 `v151b_s0..s11/try1..3.png`(raceB)、`v151r_*`(raceA)、`v151_s*/v151_45.png` 等(早先 flow)。
- **UI 自动化经验（下一位直接用）**：
  - `bash work/scripts/run_owen2.sh <ps1> <timeout_sec>` = 把 ps1 包装后放 `C:\Windows\Temp\agent_task.ps1`，计划任务 `agent_task_run`(owen/HIGHEST/interactive) 运行，轮询 `agent_done.txt` 后 `type agent_out.txt`。**任务一结束 C:\Windows\Temp 会被清空**（GameApp 句柄删了但进程还活着）：日志/截图必须在同一脚本末尾 `Copy-Item` 到 `\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\`。若调度任务卡住：`prlctl exec "Windows 11" powershell -NoProfile -Command "Start-ScheduledTask -TaskName agent_task_run"` 或先杀 `*agent_task.ps1*` 的 powershell。`prlctl exec` 命令里带中文参数易报 `PrlJob_GetRetCode: Invalid argument` → 用 8.3 短名（客户端 `C:\Games\QQSpeed\QQED5E~1\Releasephysx27_64`，服务器 `C:\Games\QQSpeed\3320~1\bin`）或 `-EncodedCommand`(UTF-16LE base64)/run_owen2.sh。
  - **坐标**：RealClick 用逻辑坐标 1920×960 = 3840×1920 物理截图÷2。窗口 GetWindowRect(逻辑)=(157,76)-(1767,911)（标题栏逻辑 x≈161..1762、物理 y≈196，三轮一致）。看 2896×1448 缩略图时 logical≈预览×0.663（若图被显示成 2000 宽再看则 logical≈显示×0.96）。已核实：弹窗 X=(1271,246)（**务必等弹窗真正出现后再点**，弹窗出现时机 20s~40s 不定；可用日志出现 `TaskCenterActivityDlg`/弹窗可见后 Sleep 再点）；跃动大闯关 tab=(512,147)（弹窗已关时命中）；跃动大闯关页「快速开始」竖条中心=(527,300)（物理 (1054,600)，`v151r_s2.png` 裁图确认）；roomsel 页 (527,300)/(550,365) 附近是「创建房间」按钮（命中 `点击上报 14010/7002`）；v135 的旧坐标：多人游戏 tab=(512,147)、创建房间 tab=(665,147)、确定=(913,613)（不同窗口/页面状态未必通用）。
  - 参考脚本：`_ui_v151_flow1.ps1`/`_ui_v151_flow2.ps1`（只导航截图）、`_v151_raceA.ps1`/`_v151_raceB.ps1`（全流程；含 `TailFrom` 读游戏日志、`Shot` 截图、`Get-Process/Activate/RealClick` 与末尾的日志复制 evidence 段）。
  - 已知坑：raceB 里界面/日志可能不同步（日志先 `GotoUIScreen roomsel`，截图稍后才变）；截图时间看右下角任务栏时钟。点某处无反应时先用 PIL 裁图核对物理坐标落在什么控件上，再判断是没点中还是点了没响应。
  - 其它：`/tmp/disva.py`/`/tmp/tkpeek.py`（按 VA 读 TopKart，注意 BSS VA 会误映射到后段 raw 数据）、`work/scripts dis_tk.py`（数据区会 CsError，需 /tmp/dis_tk2.py 的 try/except）、`work/scripts/dis_any.py`/`_findmod.ps1` 等工具仍在（/tmp 可能重启丢）。
- **下一步建议**：① **车物理**：进一局比赛（推荐 roomsel → 创建房间 → 确定/Enter，v135 已证可行；或 HyperSpace 页等数据齐再点快速开始），收集 v151 的 `PHYS151`（rawcnt/cntA/keys/match）判断表 A 是否在收到 28346/551 后被填；若表 A 有数据但 aa22/aa24 非 0x2a/0x0c，看 force 分支是否让 `GetKartPhysParam` 走 S1 拿到真实参数（对比 v148 PHYSGET 通用表数据 `00000000 92929292 000f0000 …`）；若表 A 仍空 → 说明 28346 handler 没填 Safe/表 A（查虚拟化 handler 0x182710469 或服务端 551 内容）。② 用户原话还有「游戏内车的位置不正确」（EnterPhyScene SetPos -0.858072,-2.577467,0.019998 / index 2→2），本轮未动，线索在 `v148`/`v144_live_game.log` 的 `OnNotifyRaceBegin(EnterPhyScene)`/`PostEnterPhyScene` 日志与 TopKart `0x180ff4a03` 区域的起点坐标计算（有 cdc aa22/aa24 分支 0x26/0x2a/0x2c、`idx%6`、`[0x18216b590]+0x9140/+0x638/+0x7f0+(idx%6)*0x34`）。③ 皮肤、宠物 buff 仍未动。**约束：改任何 VM 运行文件前先备份并最好先告知用户；不改 Kart28346 yml；mode28346 保持 1。**

### 2026-12-30 07:39 Windows 侧只读内存 dump 工具包已写好（`~/Downloads/QQ飞车-Windows侧-物理内存只读dump-20261230/`，待用户到 Windows 真机照 README 跑）

- 用户问「物理相关内容是否可以在 Windows 端抓出来」→ 回答可以：①本地代理抓 S2C（复用 12-27 `loopback_proxy_full.py`，12-27 session_A 只到大厅、12-28 进图包没抓包）；②只读进程内存 dump（OpenProcess+ReadProcessMemory，不注入）；③服务端物理文件对比（Windows `服务器\bin\Kart`1973/`Kart28346`2022/`EncryptKart`6/`Bot`4 与 VM 数量大小一致；`Config\ASpeedConfig.yml` mode 待确认）。
- 按用户 m05005 写工具包：`~/Downloads/QQ飞车-Windows侧-物理内存只读dump-20261230/README.md` + `dump_phys_mem.ps1`。脚本读 GameApp 的 Top-Kart.dll（要求 sha256 `82bdcee7…` 与 VM 相同）：`.data` 整段 0x5b4198→`tk_data.bin`；`cdc=*(tk+0x216b2f0)` 的 `+0xaa22/aa24`；表 count（tabA u16@0x22055f2、tabB u32@0x2253f38、tabC u32@0x225b0a0、tabB12 u32@0x224cdd0）；`so=*(tk+0x22622a8)` 的 `so_raw1.bin`（so+0xad980 20×0x8ad8）+ `so_blk2.bin`（so+0x15b260 0x1000）；按 uin=10105 + vtable∈Top-Kart.dll 扫出本地玩家对象→`player_1.bin`（0x9000）。若 ACE 拦截（`OPEN_FAIL`/弹窗/退出）→ 立即停止不走这条路。
- 已在 VM（pid 8824，v160 archhook 在线、停在房间 NO.101）实测跑通：`tkbase=0x7ffb3bba0000`、`cdc=0x407c5040 aa22=1 aa24=1`、`tabA_raw_count=26953 tabB=12 tabC=12 tabB12=12`、`so=0x13449040 ad97c=0x7de20000 15b260=0xd6d60000`、`player_candidates=1 cand=0xf6b7ecb0 vt=0x7ffb3d70e928 type=0 lev=0`（与 archhook.log 最近 PHYSLOOKUP `lp=0xF6B7ECB0 lev=0` 一致）。VM 测试产物已清理。
- 待用户回传：`out_lobby` / `out_race1` / `out_race2`（换车再抓）到 `~/Downloads/`，然后在 Mac 侧解析 `tk_data.bin`（对比 VM：表 A 行/key、表 B/C 内容、cdc 状态、player lev）判断 Windows 走哪条分支。

### 2026-12-30 00:37 历史：按用户指令回退到 v147（v149/v150 作废；**已被 02:28 v151 节取代，文件现状以 v151 节为准**）

- **背景（我改坏了什么）**：v147 之后为查「皮肤不生效 / 宠物 buff」，我改了 archhook 的物理钩子做了 v149（在 `GetKartPhysParam` 调用点前强写 `cdc+0xaa22/aa24` 并读 `tk+0x2205f2` 表）→ 点「立即竞速」进赛道加载（极速航天城/轨道23区）时崩：`libtcmalloc_minimal.dll+0x6ea7 0xc0000005`；v150 只把误写的 `0x82205f2→0x2205f2` 改了，未在任何一局比赛验证过；我还重部署 v150、在房间里反复点 UI。用户明确不满（"你他妈把之前好的又改坏了…"），指令：**「回退，退完把md更新，我换个模型来做」**。
- **已回退（12-30 00:19–00:23，vmrun.sh 跑 `_v147_run.ps1` 320s）**：
  - `_v147_run.ps1` 做的事：`Config\config.yml` SyncTime→30000；`Config\ASpeedConfig.yml` `mode28346: 1→2 ##v147 test: 2=Kart28346`；拷贝 `work\tests\archhook_new_v146.dll`（553,903B sha256 `6DBD65DB…B55E78D`）→ `Releasephysx27_64\libtcmalloc_minimal.dll`（脚本回显 `installed sha=6DBD65DB…` 一致）+ `win0074.bin`(7441B) + `blob_plain.bin`(317329B)；重启服务端；启动 `点这个 别乱点.exe`，WLogin75 填 Edit 1004="1" 点登录。
  - 结果：服务端 pid **9460**（00:19:38 起，监听 27015，日志 `Logs\20261230001938_log.txt`）；GameApp pid **5972**（00:21:04 起）；00:21:24 点登录；登录成功 → 大厅：`[UpdateMoney] Exp:100179999, Lvl:201, 点券:596000`；srvlog/ConnID15 里有 conn2 的 0074 明文（24251/112）与主连接 28346 伴生帧，与 v147 原状一致。
  - 证据（全部被本次运行覆盖重写）：`work/evidence/v147_archhook.log`(2,118,964B)、`v147_game_plain.log`(958,287B)、`v147_s2c_dump.bin`(1,584,074B)、`v147_c2s_dump.bin`(9,053B)、`v147_srvlog.bin`(19,802B=20261230001938_log.txt)、`v147_render/dbg/snap.log`；旧截图 `v147_s1..s9.png`(21:12–21:31 旧跑) 仍在未动。本次新增 `work/evidence/v147_rollback_screen.png`(00:23 宿主机 prlctl capture，带"任务活动/7日签到"弹窗)、`v147_wake.png`(00:34 guest CopyFromScreen，弹窗已关、大厅多人游戏页 等级201 点券596000)、`v147_rb_click*.png`。
- **回退后遇到的异常（已现场处理，原因未定，下一位注意）**：
  - 00:22:58 起 `game_plain.log`/srvlog 停止增长，Process Responding=False，Host `prlctl capture` 黑屏（显示器休眠）；GameApp 主窗口线程 **tid=10616 处于 `Wait/Suspended`**（`SuspendThread` 返回 prev=1、即挂起计数 1），其余线程 10908/3852 等仍在跑；archhook.log 仍在涨，尾部只有 `[524] CALL ResetEvent/SetEvent caller=Top-Kart.dll+0x66af8d/0x66b802 h=0x13DC` —— 这是 v140–v147 所有版本都有的正常噪声（每份日志数百行），**不是**冻死标志。
  - 排查脚本：`work/scripts/_rb147_wake.ps1`（SetCursorPos 唤醒+截屏）、`_rb147_resume_main.ps1`（OpenThread(0x0002,tid)+ResumeThread，恢复后打印 resp/cpu/日志长度）。**对 tid 10616 调一次 ResumeThread（count 1→0）后立即恢复**：resp=True、CPU 212→239→313s、srvlog 续写（00:33:20 `MsgID:112`→`28346`）、main 线程变 `Wait/ExecutionDelay`（正常）。之后 guest 截屏显示大厅干净画面（`v147_wake.png`）。谁的 SuspendThread 未查明（时间上与显示器自动熄屏/空闲重合；`prlctl capture` 之后仍可能黑屏，但 guest CopyFromScreen 有画面）。
  - **当前 VM 在线状态（00:35 核对）**：服务端 pid 9460 + GameApp pid 5972（v146 DLL）已登录 U10105，停在大厅「多人游戏」页、无弹窗、等级 201、点券 596000。
- **文件/配置现状（勿混淆）**：
  - `work/tests/archhook.c` = **v150 源码（作废，未验证）**；副本 `archhook.c.bak_v150`（同内容）。
  - `work/tests/archhook.c.bak_v146`（242,474B，12-29 19:27）：与当前 archhook.c diff 只有 v149 加的 PHYS149 试验块和一处日志阈值（`n<=8`→`n<=30`）→ **≈ v146/v147 运行版本源码**（未重建验证）。
  - 运行二进制=`archhook_new_v146.dll`（sha256 6dbd65db…；与 `archhook_new_v145.dll` 同哈希；**没有** `archhook_new_v147.dll`/`v148.dll`；`v147_run`/`v148_run` 部署的都是 v146 DLL）。`archhook_new_v149.dll`、`archhook_new_v150.dll` 作废勿用。
  - 服务端 cfg 现为 v147 运行态：`SyncTime: 30000 #patched for slow VM loading`、`mode28346: 2 ##v147 test: 2=Kart28346`（`.bak-mode28346`=原版 mode 1）。该 mode=2 下 `Kart28346\%d.yml` 绝大多数数字车 yml 是 PhysInfo 风格（无 ByteY/ByteP）→ 控制台会出现 `bad conversionWriteKartPhysParam28346 Error`（v148 用 mode=1/EncryptKart 时无此错；v148 由 `_v148_run.ps1` 复现，证据 `work/evidence/v148_*`）。**不要再用改名 yml 的办法**。
  - `Kart28346\129099.yml` 已恢复原名原内容；`129099原装适配数据.yml` 仍在。DB 未动（用户用控制台添加的全车/全皮肤仍在：item 2279 行、kartrefit 2088 行等）。
- **下一步（新模型请先问用户，不要擅自改）**：用户要换模型做，待解仍是 ① 车物理数据（源端 28346 包/客户端 `GetKartPhysParam` 真表）；② 皮肤不能应用到车（VM kartrefit 的 ShapeSuitID/SkinSuitID 全 NULL，Windows dump 49 行有值；客户端协议 `RequestSaveShapeRefit(New)` → msgid 316/319 在实测日志中从未出现，v148 日志仅见 `CResponseSaveShapeRefitPara`×2）；③ 宠物 buff 不生效。详见上方 v148 节与 v149/v150 相关摘要（`archhook.c.bak_v150` 里的 PHYS149 代码即失败试验）。**教训：在已验证可玩的 VM 状态上，任何新 DLL/配置改动前先备份并先问用户，别把在用环境当试验场。**

### 2026-12-29 21:09–21:35 v147：改掉 `Kart28346\129099.yml` 后 28346 物理包真正发出（v146 现状，**待用户实测手感**）

- **根因已证（v146 控制台 con146.txt）**：每次 `===== 游戏开始 =====` + `玩家[1] UIN: 10105 车辆ID: 129099` 之后必跟 `bad conversionWriteKartPhysParam28346 Error`（3 局 3 次）→ `0x4a4840` 里 `0x4a3960(129099)` 读到 `.\Kart28346\129099.yml`（PhysInfo/CompensateParam 风格，**没有 ByteY/ByteP**）→ yaml-cpp `as<string>` 抛 BadConversion → 不进 `0x4f4180(player,0x6eba,...)` → 服务端从不发 28346。同目录共 477 文件，其中约 463 个是这种 PhysInfo 风格（都会失败），14 个是 0*.yml 模板（0A.yml ByteY/ByteP 各 976 hex = 488B）。
- **实验改动（可逆）**：VM `C:\Games\QQSpeed\服务器\bin\Kart28346\129099.yml` → `129099.yml.bak_physinfo`（21:09:05）。`work/scripts/_v147_run.ps1`（= _v146 改版本号，DLL 仍 archhook_new_v146.dll + win0074.bin + blob_plain.bin）跑完：21:09:19 服务端起，21:10 GameApp pid=6508，登录成功（Exp:100139999 Lvl:201 点券:540000）。证据 `work/evidence/v147_*`。
- **UI/开局（新大厅）**：登录后是新大厅「多人游戏」页；点 (147,85) 无效（多人游戏页无切换）；点 (512,147) 落到「跃动大闯关」页（页内 创建房间/快速开始 两个竖条）；点「快速开始」logical (550,365) → 进入房间 NO.101「大家一起玩」个人竞速赛-高级频道（画面 v147_s9.png，21:31 回到房间）→ 自动开了一局「极速航天城」。注意：服务器控制台窗口常抢前台，点击前需 ShowWindow(6) 最小化（*服务器*/powershell 窗口）。
- **验证**：`con147.txt` 21:30 版：`游戏开始 - 地图ID: 424 极速航天城` + `玩家[1] UIN: 10105 车辆ID: 129099` 之后**没有任何 bad conversion**。archhook.log(405041 行)：`NET DISPATCH #568 msgid=28346 len=514` → `INNER DISPATCH #4 pkt=CE496040 mid=551 len=484 fl=1`；game_plain 行 19724 `[CGameSocket]OnMyReceive ... ID=28346`，紧接着 19733 `CNotifyRaceBeginPara(511)`/`CountDownTask`。→ 服务端改了 129099 的物理包路径生效：回退到模板（0A/0D 等，长 484B 有效载荷）并随开局下发给客户端。GameApp 21:35 仍活（pid 6508，ws 409MB）。
- **工具**：`/tmp/vmrun.sh <local_ps1> [timeout]`（wrap→copy→hash retry→schtasks /run 每 8s 重试→poll agent_done.txt ticks→打印 agent_out）；host 拷贝的 `_wrapped_task.ps1` 同时可作参考。截图 Shot 存 VM `C:\Windows\Temp\ui_<name>.png` 并拷到 `work/evidence/<name>.png`。服务端控制台实时内容用 `work/scripts/_con147.ps1`（AttachConsole 读屏幕缓冲 → `work/evidence/con147.txt`；缓冲区行数 999，长输出会截断）。
- **待办**：① 请用户实测手感/性能是否变化、皮肤/宠物 buff 是否仍异常；② 若有效，考虑把其余约 463 个 PhysInfo-only 的 Kart28346 yml 一并改名（或服务端打 patch：缺 ByteY 就 fallback）；③ 皮肤不生效/宠物 buff 另需找数据链（服务端 skin 串、KartRefit.SkinSuitID 等已查未解）。

### 2026-12-29 19:32 v145：修「第二局起 UI 覆盖复发」— 触发条件从 gameuiView.lua 加载日志扩展到 `CNotifyRaceBeginPara End`（已部署，待用户实测）

- **用户反馈（m46205）**：「我测试第一场游戏UI覆盖问题没有了，但是比赛结束后回到房间，我退到大厅重建房间在开第二局游戏的时候，UI覆盖问题又出现了。 请先解决这个问题」
- **根因（现场 v144 日志，`work/agent_dumps/v144_live_arch.log` 48.6MB / `v144_live_game.log` 4.1MB=52917 行，由 `work/scripts/_cp_arch144.ps1` 从 `C:\Windows\Temp` 拷出）**：
  - archhook：`GOTO-SCREEN #1 studiologo … #19 room`，`gameui_active=0`；**全程只有 1 次 `GAMEUI-ARM`/`GAMEUI-SWITCH #1`（第一局）**；第 6–19 次 GotoUIScreen（score/room/roomsel/room/…）之间再无 ARM → 2–4 局没有切到 gameui。
  - game_plain：`gameuiView.lua` 全文件只出现 1 次（行 10022，第一局）；本次运行共 4 局（`NotifyGameBeginAsync` MapID 424/143/186/186；`CNotifyRaceBeginPara End` 行 10020/24000/30989/43306）。第 2–4 局开局日志在 `CNotifyRaceBeginPara End` 后直接是 `密友圈 OnShowChumCircleDlg curServerLoginMsgID:100 ModeBase 1`（行 24002/30991/43308）→ `[LoadingBG] OnSelfHide` → `动作 激活:1187, GameStatus&GST_IN_GAME` → `CountDownTask ArrStep[1]` → `Assertion failed! widget not found: UI.gameui`（24043）与 `widget not found: UI.gameui.GameUIMyRecord`（24046）→ 客户端再也不尝试加载 gameuiView/gameuiMediator → v144 的 ARM 条件（日志含 `gameuiView.lua`/`gameuiMediator.lua`）不触发 → room 屏一直盖在比赛上。
- **v145 改动**（`work/tests/archhook.c`，备份 `archhook.c.bak_v144`）：`my_game_log` 内 ARM 条件改为 `strstr(msg,"gameuiView.lua")||strstr(msg,"gameuiMediator.lua")||strstr(msg,"CNotifyRaceBeginPara End")`（该行每局开局打印一次，4/4 局都有）。其余 v144 逻辑不变（`gameui_try_switch` 每帧在 `my_FrameUpdate` 末尾调用；`my_GotoScreen` 维护 `g_gameui_active`）。
- **构建**：`work/scripts/build_archhook_v145.sh` → `work/tests/archhook_new_v145.dll`（553,903B，sha256 `6dbd65db3b7e6754d65129449ae93afc245ea902027b313cf50e63cf4b55e78d`）。
- **部署**：`work/scripts/_v145_run.ps1`（= _v144_run.ps1 改版本号；经 run_owen2.sh 209s 完成，19:31），证据 `work/evidence/v145_*`（archhook 2.2MB、game_plain 495KB、srvlog 17.7KB）。已确认登录进大厅：GOTO-SCREEN #1 studiologo / #2 entry / #3 startmenu；UpdateMoney Exp:100099999, Lvl:201, 点券:530000。
- **待验证（用户实测）**：第一局 → 回房 → 回大厅 → 重建房间 → 第二局（及第三局）：开局后应出现 `GAMEUI-ARM msg=...CNotifyRaceBeginPara End...` → `GAMEUI-SWITCH #n` → gameui 组件加载，比赛中/结算不再叠房间 UI。

### 2026-12-29 19:17 v144 修复「比赛中大厅 UI 覆盖」：加载 gameuiView/gameuiMediator 时自动 GotoUIScreen('gameui')（用户实测通过 ✅）

- **需求来源**：v143b 实测后用户 2026-12-29 18:09 反馈 4 点问题：① 帧率掉（"之前基本能稳定60帧，这次测试掉帧频繁（40-60跳动）"）；② 车的性能不对（"速度/氮气速度等等各方面参数和手感都与我在windows那边的感觉差很多"）；③ UI覆盖问题仍然存在（每局结束后的结算分数画面和游戏内赛车界面重叠）；④ 返回房间后仍不是房主。用户当时指示「优先排查第1点和第3点，先排查原因与我汇报，不要直接去修改」→ 只查不改完成汇报后，用户 m45876：「先修2，修完跟我汇报。注意及时更新MD文件，确保进度有记录可查。」其中「2」= 汇报中的第 2 项 = 第③项 UI 覆盖（gameui 切屏）。
- **根因（v143b 日志分析）**：正常流程比赛开始时应 `GotoUIScreen('gameui')` 并加载 `Res/uires/gameui/View/gameuiView.lua` + `Res/uires/gameui/Mediator/gameuiMediator.lua`；VM 端这两次 `LoadLuaFile ... datalen:{0}`（游戏内比赛 UI 的 gameui 屏幕从未进入，gameui 目录组件完全不加载）→ 比赛中显示的仍是房间 UI（room 屏），结算/返回时结算界面叠在房间 UI 上（覆盖）。v137 曾在 my_LuaDoFile 里 `strstr(b,"gameuiView.lua")` 触发 `GotoUIScreen('gameui')`——但 hook 到的 `b` 参数不是文件名字符串（日志中恒为 0xC9C2F070 类指针），strstr 从未命中（全日志 GAMEUI-LOAD/GAMEUI-SWITCH 0 条）→ v137 实际没生效。
- **v144 改动**（`work/tests/archhook.c`，备份 `archhook.c.bak_v143`）：
  1. 新增 `static volatile LONG g_want_gameui` / `g_gameui_active`；`my_game_log` 输出时若 msg 含 `gameuiView.lua` 或 `gameuiMediator.lua` → 置 g_want_gameui=1 并记 `GAMEUI-ARM msg=...`。
  2. `my_FrameUpdate` 每 100 次（g_state_log_lines%100==0）调 `gameui_try_switch`：`InterlockedCompareExchange(&g_want_gameui,0,1)` 取走请求 → 若 g_gameui_active 则忽略 → tk/root 无效则重新武装 → `o_GotoScreen(root, "gameui")` → 置 g_gameui_active=1 → 日志 `GAMEUI-SWITCH #n root=… cur=…` / `ret=… newcur=…`。
  3. `my_GotoScreen` 调用后按 name 是否为 `gameui` 维护 g_gameui_active，日志 `GOTO-SCREEN #n ret=… gameui_active=…`。
  4. `my_LuaDoFile` 删除 v137 那段 `strstr(b,"gameuiView.lua")` 无效触发（保留 `LUA-FILE` 日志）。
- **构建/部署**：`work/scripts/build_archhook_v144.sh` → `work/tests/archhook_new_v144.dll`（553,903B，sha256 `cbdf4f22c1c8bade0ec5b6603fa227bc5de7e1d1667b1e7eb6072b90b2b32275`）；`work/scripts/_v144_run.ps1`（run_owen2.sh 部署运行，18:58:23 点登录，GameApp pid 9188）。
- **验证（work/agent_dumps/v144_live_arch.log 24.8MB、v144_live_game.log + work/evidence/v144_*）**：
  - `GOTO-SCREEN #1 studiologo / #2 entry / #3 startmenu / #4 roomsel / #5 room`（gameui_active=0）；比赛中 `GAMEUI-ARM msg=[jaafarshi] LoadLuaFile LuaDoFile file:[Res/uires/gameui/View/gameuiView.lua], datalen:{0}` → `GAMEUI-SWITCH #1 root=000000007A5ED040 cur=00000000FCFF7AC0` → `ret=00000000FFFFFFFF newcur=0000000113CB8840`。
  - game_plain 随后正常加载 gameui 子树：`UI.children.gameui.children.CarSkillCountDown`、`TimerChallenge2ND`(6037B)、`ExtremityLevelChallengeWgt`(50496B)、`ObRoot`(8914B)、`GameUIEff`(693B)/`GameUIEffComp`(2980B)、`RobotPanel`(538B)/`RobotCarPanelEffectComp`(4458B)、`GameUIMyRecord`… 并出现 `【内存】监控 event:4 details:gameui.OnInit`。
  - **用户 19:14 实测确认**：「我已经测试了开始游戏-跑到终点-结算-回到房间 这个流程了，目前能正常跑。UI覆盖问题暂时没发现。」
- **仍未处理（用户 18:09 列表剩余项）**：① 帧率掉（40–60 跳动，idle 大厅 tick ~60Hz 而比赛 ~47–57Hz，dbg/log 量大时更慢，见 b1651/b1656 的量化/相关性分析）；② 车的性能/手感与 Windows 不一致（v143 的 g_physfake 用 lev=1 物理参数，可能是主因）；④ 返回房间后不是房主（v143b gp: 回房后 `MySeat.Refresh ... owner=0`，收到 104 CResponseEnterRoomPara 后 owner 归 0）。另：`work/evidence/v144_screen.png` 的宿主 `prlctl capture` 是纯黑（与 v143_screen.png 同哈希），屏幕取证改用 VM 内 3840x1920 `CopyFromScreen`（`work/scripts/_shot144.ps1`、`_gen_ui144.py`；全屏图 `/2` 即逻辑坐标，RealClick 用逻辑坐标）。

### 2026-12-29 12:50–18:05 v137–v143 速记（AGENTS.md 上次更新 12:46 之后、v144 之前，细节见 work/evidence 与对话摘要）

- v137：`my_LuaDoFile` 里 `strstr(b,"gameuiView.lua")` 触发 GotoUIScreen('gameui') → **无效**（b 不是文件名字符串，从未命中；v144 已删）。
- v139：用户实测「能正常启动并沿赛道跑到终点，不再上下跳」；新问题「过终点后不跳转结算和返回房间」。
- v140：在 WrapChk/发送路径见 123 就镜像（MIRROR123）→ 立即误结算。
- v141：改为收到 636（冲线完成上报）后伪造 body 再镜像 123 → 冲线后能结算并能回房（user 确认流程实际执行）。
- v142：服务端 `Config/ASpeedConfig.yml` 的 `OpenPoints` 设为 0（有备份）并重启服务端 → 955 踢线/错误弹窗消失；但随后 用户报「车不能开、初始位置不对」：`初始化物理车 id=129099 type=6 db_id=129099` → `CarMotorControl.cpp:324 Assertion failed! [size >= 2]`、`初始化赛车 InitTecentCar 异常10105`、`[TencentCar]失控`。
- v143：定位 `GetKartPhysParam`（tk+0x71f470）对本地玩家取 `lev=*(player+0x80bc)` 越界得 -1 → 表索引 (lev-1) 出界。新增 `my_PhysLookup(uin)`：`vq_readable(lp+0x80bc) && lev>=1` 用真指针 lp；否则返回静态 `g_physfake[0x9000]`（`*(int*)(g_physfake+0x80bc)=1`）；`patch_kartphys_call(tk)` 把 call site（tk+0x71f4b2，原 `E8 99 19 CB FF` 指向 tk+0x3d0ec0，即 GetPlayer thunk）改为 rel32 指向 `my_PhysLookup`（Rel32 在 ±0x7F000000 内）。构建 `work/tests/archhook_new_v143.dll` 553,901B sha256 `3a8aae3f…`；实测 `[KARTPHYS] PATCH done`、`[PHYSLOOKUP] FAKE lev=1`、PHYSGET ret=1、无 CarMotorControl 断言，车能开（正常跑到终点→结算）。用户随后反馈 4 问题（见 v144 节）。

### 2026-12-29 12:46 v136 修复「登录器点登录没反应」：删除 PDUMP 诊断遍历（崩溃 libtcmalloc_minimal.dll+0x2be2）

- **现象（用户 12:37 报）**：点登录器登录后没反应。查 VM：GameApp 不在进程表；事件日志 12:35:30 Application Error：`GameApp.exe 2.0.200.81` faulting module `libtcmalloc_minimal.dll` (archhook) `c0000005` offset `0x2be2`（WER 12:35:35）。
- **根因**：`0x2be2` = v135 DLL 里 `phys_dump_players`（v132 加的 PDUMP 诊断）：`f218(mgr,10105)` 返回非空但无效指针 → `mov eax,[rax+0x80bc]` 访问违例。是偶发时序（03:26 那轮没触发、12:35 这轮触发了）。PDUMP 只是诊断，不影响功能。
- **v136**：`work/tests/archhook.c`（备份 `archhook.c.bak_v135`）在 `my_FrameUpdate` 里删掉 PDUMP 调用块（`phys_dump_players(tk0,"lobby"/"race")` 整块移除；函数被 -O2 消除，验证 v136 DLL 内已无该函数与调用）；其余 v134/v135 功能不变。构建 `work/scripts/build_archhook_v136.sh` → `work/tests/archhook_new_v136.dll`（549,846B，sha256 `803a8971b67b015afbb8dcbcc59a0ba4f6cb2959d774eeabbd264732d334e3cf`）；运行脚本 `work/scripts/_v136_run.ps1`（= _v135_run.ps1 改版本号）。`/tmp/vmwrap.sh` 已随宿主机重启丢失，改用 `bash work/scripts/run_owen2.sh work/scripts/_v136_run.ps1 400`（208s 完成）。
- **验证（`work/evidence/v136_*`、`v136_s3.png`）**：登录流程脚本点击登录后 GameApp pid 5448 存活（75s 轮询到 ws~3GB，无新崩溃）；`UpdateMoney Exp:99999999, Lvl:201, 点券:470000, 飞车币:0, 消费券:0`（DB 此时 SuperMoney=470000/Money=465030）；archhook `DIRECT100 saved len=818 streamLen=806`、`DBPATCH plain=… nick=U10105 lic=4 exp=99999999 super=470000 money=465030 itemNum=200`、`DBPATCH #1 ok=1`、`BLOB #1/#2 already non-empty`；截图 `v136_s3.png`：大厅已进，右上 等级201 / 点券 470000。archhook 里两条 `EXC #1/#2 c0000005 rip=KERNEL32.DLL+0x7e4a0` 是游戏自己的 first-chance 异常（游戏继续运行，无碍）。
- **注意**：`C:\Windows\Temp` 在计划任务结束（agent_done）后会被清空 —— 日志只能在运行中/结束前拷走（`_v136_run.ps1` 结束前已拷到 `work/evidence/v136_*`）。

### 2026-12-29 03:55 v135 关键突破：用服务端 818B 直发 msg100（DB 值）修补客户端 playerdbinfo → 等级 201 / 点券 345000 / 创建房间成功进房

- **问题本质**：v86 起已确认 Top-Kart `GetMyInfo` 读的是 `net+0x395160` 加密 blob（由 `[net.vt+0x318]`=net+0x3d9e20 解密到 net+0x3479c4），而该 blob 来自 28346/100 模板展开（旧账号 嗨丶你的老狗 / Lv138 / 点券53650）；服务端 818B 直发 msg100 才带 VM DB 值（U10105 / License 4 / Exp 99999999 / SuperMoney 345000 / Money 340030），但被 `NetDispatch` 直接丢弃。v128 曾 hack uin（1223566602→10105）不对。
- **v135 做法（`work/tests/archhook.c`，备份 `archhook.c.bak_v134`；构建 `build_archhook_v135.sh` → `archhook_new_v135.dll` 550,517B sha256 a873fd30…`）**：
  1. `my_NetDispatch`：msgid==100 且 0x27<=len<2048 时把 body 存 `g_direct100[]`（日志 `DIRECT100 saved len=818 streamLen=806`）。
  2. `db_apply_playerbase(plain)`：按仓库 PacketDumpTool-21543 `Msg100LoginPlain.cpp` 的布局解析 818B stream（stream=g_direct100+2；pos=0x25 处 playerBase 记录：recLen=BE16, recLen-2==0x121；17B nick + 2B + 23 个 BE u32→LE + 64B + tailFieldSizes 逐项 BE→LE）写到展开后的 `CResponseLoginPara` plain（plain+0x35 起，即 GetMyInfo 读的 playerdbinfo 偏移）。
  3. `my_NetExpand` 在 v128 PATCHUIN 之后调用 `db_apply_playerbase(pkt)`（日志 `DBPATCH plain=… nick=U10105 lic=4 exp=99999999 super=345000 money=340030 itemNum=200` / `DBPATCH #1 ok=1`）。
  4. `blob_try_fill` state==1 时若 blob 尚未含 patch 过的 plain 则再补一次（实际日志显示 BLOB 已非空：`BLOB #1 key=f57ba2e7 … dec23=00002779 dec35=55313031 → already non-empty`，原生路径已把 patch 后的 plain 加密存进 blob）。
- **验证（`work/evidence/v135_*`、`v135b_*`、`v135c_*`；截图 v135_c9…c15）**：
  - game_plain：`UpdateMoney cmd_Update Exp:99999999, Lvl:201, 点券:345000, 飞车币:0, 消费券:0`（此前模板 7957965/138/53650）；大厅标题显示 U10105；右下角 等级201 / 点券 345000 ✓。
  - **点「多人游戏」→ 切到经典大厅「快速进入」页（含 创建房间 tab）→ 点「创建房间」→ 弹创建房间对话框（名称 大家一起玩/个人竞速赛/传统房间/六人赛）→ 点「确定」→ 不再弹「对不起,当前频道没有服务器」**：game_plain 行 8858 `创建房间，ob位数量是4` → 8859 `RequestGameServer MsgID:103` → 8869 `CResponseCreateRoomPara sizeof=1628` → 8874/8875 `进房间流程监测 CResponseCreateRoomPara ID_CMS_REQUESTCREATEROOM` → 8876 `[TimerChallenge2nd][OnResponseCreateRoom]` → 8877 `OnResponseCreateRoom10105` → 8882 `GotoUIScreen room` → 8904 `MySeat.Refresh() … 房主 qq=10105` → 8907 `Is In Room = 1`；截图 `v135_c13.png`/`v135_c14.png`：房间界面（开始游戏/立即竞速/更换地图/… 6 个空座位、星级房间、查看上局战绩/录像/进场特效）。
  - 仍存在的旧现象：进房前大厅 `CResponseGetRoomListPara sizeof=33880` 后 `LoadRoomData FAILED _UIID_=0..7 num=0`（房间列表为空/显示失败，不影响创建房间）；`FillChannel` 在 v135c 日志中 0 次（成功路径不打）；`GotoUIScreen` 后的长堆栈来自 WinStreakCelebration.HideWinStreakIconByIndex（正常 traceback，不是崩溃）。
- **操作/坐标要点（重要）**：
  - PowerShell/UI 脚本进程是 DPI-unaware：`GetWindowRect`/`SetCursorPos`/`mouse_event` 用**逻辑坐标**（1920x960），而 `prlctl capture` 截图是物理 3840x1920 → **逻辑坐标 = 截图(1500x750)坐标 × 1.28**（此前用物理坐标点，全部点偏/点空，误以为点击无效）。当前游戏窗口 rect（逻辑）= 446,94,1478,893，client=1024x768。
  - 成功点击序列（逻辑坐标）：关闭活动弹窗 X=(1270,243)；多人游戏 tab=(512,147)（点后切到经典大厅：快速进入/创建房间/…）；创建房间 tab=(665,147)；创建房间对话框「确定」=(913,613)。对应 `work/scripts/_ui_v135_close3.ps1`、`_ui_v135_tab3.ps1`、`_ui_v135_create.ps1`、`_ui_v135_ok.ps1`。
  - `vmwrap` 偶发 TIMEOUT（stuck powershell.exe，`prlctl exec … taskkill /F /IM powershell.exe` 后再跑即可）；C:\Windows\Temp 的日志偶尔读不到（用 `prlctl exec` SYSTEM 的 cmd copy 到 \\Mac\Home\… 可读；--current-user 会 Access denied）。
  - v135 第 1 次运行卡在 MainFlow Init:22（偶发启动卡死），重跑即成功。

### 2026-12-29 02:25 v134 重大突破：修复赛车物理参数查找 → `初始化赛车 InitTecentCar 正常`、倒计时 0、进入比赛（kart 物理运行）

- **根因**：Top-Kart `GetKartPhysParam`（`tk+0x71f470`，`(uint uin, void* out, int flag)`，先 `memset(out,0,0x1310)`）第 2 步 `call tk+0x3d0e50`（= `mgr vt[0x78]` `GetNxNpc`，**只匹配 `[player+0x6b5c]` 类型 ∈{5,6}**）→ 本地玩家（`NxPlayer`，类型 0）查不到 → 返回 NULL → 走 `0x18072ffe4` 失败日志（`GetKartPhysParam m_iBoxWidth <= 0 dwUin = %lu nAiLev = %d MaxLv = %d`）→ `[bGet]` 断言（DriftMath.cpp:386 / CarMotorControl.cpp:136 / TencentCar.cpp:1450 / CarMotorControl.cpp:324）→ `初始化赛车 InitTecentCar 异常10105` → 卡丁车永远不创建（之前 v129-v133 日志里的现象）。
  - 静态：`tk+0x3d0e50` 就是 `call [mgr.vt+0x78]`；`tk+0x3d0ec0` = `call [mgr.vt+0x218]`（GetPlayer，不过滤类型）。`GetNxNpc` 0x1808c6e70 遍历 `mgr+0x128` 集合，先 `sub eax,5; cmp eax,1; ja next`。
  - 全 DLL 只有 init `0x18087dfd0` 写 `[rcx+0x6b5c]`（= arg5，来自 `[rbp+0x190]`）；caller：`0x1808417c8` arg=6（`beta78_NxNpc_NewPosFromUDP`）、`0x18086804`=0、`0x1810e5c09`=3、`0x181112ed7`=4、`0x181112f76`=0（.tvm0 无调用者）→ 类型 5 在本 DLL 从未被赋；本地玩家 = type 0，`[player+0x80bc]`（nAiLev）在 v133 时是垃圾值 260145426、v134 时为 0。
  - `v22`=[cdc(0x18216b2f0)+0xaa22]；VM=1。==0x18 走 `0x18071f547`（lev-1 索引）；==0x28 走 `0x180722f54`；其余（含 1）走 `0x180728844`：`call 0x180f512d0`（判断 cdc.aa22==0x2a && aa24==0xc）→ 否 → `0x180728a1d` 再判 `0x180f51570` → 否 → `0x180728bee`：`cmp edi,[0x182253f38]; cmovg edi,[max]`（max 静态值 0x158=344）→ `lea eax,[rdi-1]; imul rcx,rax,0x973; +tk+0x2253f3c` 表项解码写回 out。
- **v134 改动**（`work/tests/archhook.c`，备份 `archhook.c.bak_v133`）：新增 `patch_kartphys_call(tk)`（在 `try_hook_cgamemain` 里 `tk` 就绪后调用）：校验 `tk+0x71f4b2` 原字节 `E8 99 19 CB FF`（call tk+0x3d0e50）→ VirtualProtect 改 rel32 为 `E8 09 1A CB FF`（call tk+0x3d0ec0 = GetPlayer）→ 日志 `KARTPHYS PATCH done tk=... site=... rel=ffcb1a09 maxlv=0`。构建 `work/scripts/build_archhook_v134.sh` → `work/tests/archhook_new_v134.dll`（549,831B，sha256 fb9bea2d28475432627f02218fc59385f3941aea96555c4887fad2742fca74a8）；运行脚本 `work/scripts/_v134_run.ps1`。
- **验证（`work/evidence/v134_*`、`v134b_*`、`v134b_room_kart.png`、`v134b_race.png`）**：
  - archhook：`KARTPHYS PATCH done ... maxlv=0`；`PHYSGET #1..#5 ret=1`（之前全 0），`PHYSGET #1 data 00000000a2969292008f0000000000008a404040...`（非零物理参数）。
  - game_plain（v134b，9550 行）：`8262 TencentCar.cpp:469 初始化物理车: id = 12720, type = 0, db_id = 12720` → `8267 kart.cpp:628 初始化赛车 InitTecentCar 正常 10105, pos(25.124100,-23.401600,0.307997)`（之前 `异常10105`）；`8249/8380/8424/8426 CountDownTask 开局倒计时 3/2/1/0`；`8193 动作 激活:1102 GameStatus&GST_IN_GAME`；之后 `CoreKartActionImpl.cpp` 落地/腾空、`Suspension.cpp` 下落振动、`AssessSkillMgr::OnTrigger`、`NxGamePkgMgr.cpp:4502 _AddRecoverNumToPkg`、`RequestGameServer MsgID:26114`（比赛中位置同步）持续刷屏 → **赛车物理在跑、比赛进行中**。
  - 截图 `v134b_room_kart.png`：房间界面里卡丁车已渲染（之前空/异常）；`v134b_race.png`：比赛场景里卡丁车在赛道上、码表 0-220 显示。
  - 本轮 v134 日志中 **没有** `当前频道没有服务器`、**没有** `FillChannel` 行；`LoadRoomData FAILED _UIID_=0..7`（大厅房间列表空）仍有（5548-5612、6371-6446 等）。
- **注意**：`_v132_run.ps1` 系脚本的 UI 点击坐标是按“非默认窗口”录的，默认窗口（VM 逻辑 1920x960，截图 1400x700 预览，比例 ×1.3714）下要重新取坐标：关闭活动弹窗 X=(1264,240)、多人游戏 tab=(514,137)、创建房间 tab=(651,137)、创建房间对话框 确定=(909,613)、房间内 开始游戏=(509,137)。本轮用 `_ui_def_*.ps1`（生成器：取 `_ui_v127_1.ps1` 头部 W32U 定义 + `RealClick`）。
- **遗留/下一步**：① 让用户实测能否用键盘操控开车、比赛结算/回大厅是否正常；② 等级显示 138（模板数据 exp=7957965）而非 201/DB 值 —— 客户端 playerdbinfo 来自 28346→100 的 expanded 模板（317,329B），需把 DB 值（或 Windows dump 数据）同步；③ `LoadRoomData FAILED` / 房间列表空、个人信息栏“无法连接服务器”仍在；④ `maxlv=0` 是在 try_hook_cgamemain 早期读到的（静态 344），若后续出现越界崩溃需复查 `[tk+0x2253f38]` 运行值。

### 2026-12-28 18:25 v111/v112 原生→Lua 调用探针 + v112 创建房间往返结果 + 联网检索不可用

- **联网检索失败**（已试）：`web_search` → DeepSeek tools/search HTTP 402 Insufficient Balance；`web_fetch` DuckDuckGo → HTTP 404；shell `curl -m 15 https://html.duckduckgo.com/html/?q=...` → 超时（本机无外网）。无法参考网上案例，只能靠本地抓包/实测。
- **v111**（基线 `archhook.c.bak_v90` + 两个新钩子；`work/scripts/build_archhook_v111.sh` → `work/tests/archhook_new_v111.dll` 531,311B sha256 `9085533d…`）：hook `tk+0x43d70`（`my_CallLua`：native 按点路径调用 Lua 的通用函数，日志 `CALLUA #n ctx=.. name=[..] args=..`）与 `tk+0x5a670`（`my_AppEvt`：`UI.children.AppEventHandle.<name>` 助手，日志 `APPEVT`）。均 `create=0 enable=0` 安装成功。因 `OnBgmPlayOverEvent` 刷屏（516 条）把 600 上限吃满，v112 改为跳过该名字、上限 4000/3000（`archhook.c` 当前 = v112，`build_archhook_v112.sh` → `archhook_new_v112.dll` 531,311B sha256 `44b489c1…`；`work/scripts/_v112_run.ps1`、`work/scripts/_v112_flow.ps1`）。
- **v112 实测（`work/evidence/v112_*`、`v112b_*`、`v112c_*`）**：
  - 首次流程点太早：进 roomsel 后马上点创建房间/Enter，`RequestGameServer MsgID:103, gamesocket:0`（GameSocket 还没连好）→ 未发出；随后 socket 超时重连（Type:1 登录），**等 GameSocket 就绪后再点/回车即可**：`MsgID:103, gamesocket:1` → 服务端回 `CResponseCreateRoomPara(1628)` + `CResponseChangeOBStatePara(204)`，客户端 `EnterRoomTask Reset` / `RoomLogic.cpp:166 进房间流程监测 CResponseCreateRoomPara ID_CMS_REQUESTCREATEROOM C++`。**但之后 UI 仍停在 roomsel（快速进入）界面**（截图 `v112_4.png`、`v90_gshot.png`），仅反复 `RequestGameServer MsgID:102` 轮询（9 次）并收到 `CResponseGetRoomListPara(33880)`；无 `GotoUIScreen` 切屏。本轮未再点其它按钮。
  - `CALLUA` 探针显示 native→Lua 调用正常发生：`AppEventHandle.OnPreRequestCreateRoom`、`OnPrepareEnterOtherScreen`、`OnGotoUIScreen`、`OnNotifyChangeItemStatus`、`OnNotifySvrConfig*` 等 200+ 次；但 **`OnResponseLogin2` 在 v112 的 CALLUA/APPEVT 日志里 0 次**（与之前"原生只在 msgid 1185/21210 时调用"一致）。Lua dump（`work/evidence/lua_dump_live/`）里 grep 不到 `OnPreRequestCreateRoom` 字面量，但 `AppEventHandle` 出现于许多 .luc（这些 AppEventHandle.X 处理器多半是运行时动态注册的 C/Lua 闭包）。
  - 对照：Windows 在 103 之后 0.025s 内就发 24465、随后 24028×2、24251/28346 对、24640、373、24640、11216…；VM 在 CResponseCreateRoomPara 之后只发 102/112/24028，没有 24465/538/24640/11216。即 VM 从 103 之后就没有继续走 Windows 的"进房间/大厅动作"消息流——具体是谁在什么条件下发 24465 仍未定位。
  - 另：`v112_flow` 首次 Enter 时窗口焦点在后台时按键无效——`_v112_flow.ps1` 里用 `W32U::Activate` 后 `keybd_event(0x0D)` 才生效（成功截图/日志见 4928-4945 行）。


### 2026-12-28 17:58 v110 复核（自然 v90 流程 + 正确坐标点击）：创建房间 103 往返成功，但客户端仍停 roomsel、不发 24465

- 现象确认：本轮用 v90 自然流程重登（`work/scripts/_v110_run.ps1`，证据 `work/evidence/v110_*`、`v110b_*`），`blob_plain` 用的是旧的 `v86exp_expanded_msg100.bin`（登录后 UpdateMoney 显示 Exp=7957965 Lvl=138，非 201；与 v90 当时一致，换 blob 才能到 201）。
- 坐标坑：GameApp 窗口在 DPI 缩放下 maximize 后实际窗口 2064x1600 物理像素，CreateRoomDlg 会画到屏幕右下角被裁掉、点不中；`MoveWindow(h,0,0,960,480)` 把窗口变为 1920x960 后对话框居中出现（`work/evidence/v110d_0.png`），**此时 确定 按钮在屏幕 (866,632)**（之前点的 (868,608) 落在按钮上方空白）。另：按 **Enter** 等同点确定（日志会打印 `创建房间，ob位数量是4` 并发 103），这是最稳的确认方式；`work/scripts/_v110k_enter.ps1`。
- 用 Enter 确认后的日志（`/tmp/g110j.txt` 行 52390+）：`[v_wencguo]创建房间，ob位数量是4` → `RequestGameServer MsgID:103` → 收 170+50 字节 → `encoder CResponseCreateRoomPara(sizeof=1628)` → `进房间流程监测 EnterRoomTask Reset` → `RoomLogic.cpp:166 CResponseCreateRoomPara ID_CMS_REQUESTCREATEROOM C++` → `CResponseChangeOBStatePara(204)` → 之后每轮 `RequestGameServer MsgID:102` + `CResponseGetRoomListPara(33880)` 循环；**全日志 GotoUIScreen 只有一处（房间列表 roomsel），没有切换到 room 界面**；`work/evidence/v110k_2.png`/`v110m_0.png` 界面停留在「快速进入」界面，对话框已关闭。
- 对照 Windows：conn8 在 103 回包（170B）之后 Windows 客户端 36ms 内发 `24465(21B)`，随后 24028/24251/24640/373/11216/538 并收到 354B+130B 等大包；VM 客户端**从不发 24465**，只循环 102。→ 断点在客户端处理 CResponseCreateRoomPara 之后、发送 24465 之前。
- 工具坑：`vmwrap.sh` 的 `schtasks /run` 偶发不启动任务（agent_done 不出现）→ 用 `prlctl exec "Windows 11" powershell -NoProfile -Command "Start-ScheduledTask -TaskName agent_task_run"` 手动触发；`_v110g/…` 等脚本里须在截图前 `ShowWindow(GetConsoleWindow(),0)` 且枚举 `powershell/cmd/conhost` 的 MainWindowHandle 隐藏，否则计划任务的 PowerShell 窗口会盖住游戏（`GetConsoleWindow` 在 kernel32 不是 user32）。截屏脚本 `work/evidence/v110i_2.png` 等。
- 下一步候选：查 `CResponseCreateRoomPara` 的 C++ 处理（RoomLogic.cpp:166 附近）→ 它有没有回调 Lua 事件（如 CreateRoom 成功）；若 Lua 事件存在，找到它所在 Lua 函数为何没被调用/没执行 GotoUIScreen('room')；或查 24465 请求的 C++ 发送条件（RoomLogic 里在 103 回包后应当发送）。


### 2026-12-29 21:35–22:40（v148）用户反馈「皮肤不能应用到车上 / 宠物 buff 不生效」→ 先回退 v147 改动 + 静态定位皮肤相关协议入口

- **用户反馈（m46936）**："下一步车物理。我已经用服务器控制台命令把所有车和皮肤添加了，问题是皮肤不能应用到实际的车上，这一点应该是有数据没对上，宠物的buff属性仍然也不生效。所以这都会跟车物理有关。" 随后用户贴控制台截图（m47317）：`游戏开始 - 地图ID: 19` / `玩家[1] UIN: 10105 车辆ID: 163029` / `bad conversionWriteKartPhysParam28346 Error`（仍是 v147 改名后的状态），并强烈要求**不要靠改文件名/乱改数据**，要跟原版一致（m47319）。
- **已回退**：VM `C:\Games\QQSpeed\服务器\bin\Kart28346\129099.yml.bak_physinfo` → `129099.yml`（3776B，mtime 12/26 01:13；`dir` 确认有 129099.yml 与 `129099原装适配数据.yml` 3069）；`ASpeedConfig.yml` 第 40 行 `mode28346: 1`（原版默认，1=EncryptKart，2=Kart28346）。**v147 的"改名绕过"作废，不要再做**。
- **`bad conversion` 根因（服务端静态）**：`0x4a4840(player)`（0x4b9bc8 处调用）在 `mode28346==2` 时走 `0x4a3960(id)` 读 `.\Kart28346\%d.yml` 的 `ByteY/ByteP`（yaml-cpp `as<string>` 0x4cdeb0 转换失败→`bad conversion`，catch 后打 `WriteKartPhysParam28346 Error` 0x686484 并经 0x4f4180 发 msgid 0x6eba=28346）。`0x4a3960`：文件不存在 → `0x4a3c41` 按 id 查模板（0A/0B/0D/0S/0T1..）读模板 ByteY/ByteP；文件存在但无 ByteY（= 前缀 `PhysInfo` 类文件，含 129099.yml 共 463 个）→ 抛异常。原版客户端+服务端默认 `mode28346: 1` 走 `.\EncryptKart\%d.yml` 的 `Data`（0x4a35a0），Unicorn 等数据；**所以只要保持 mode=1 + 原文件就与原版一致，不可改文件名**。`Kart28346` 目录 2022 个文件里 4559B×975 / 2414B×210 / 4561B×183 等是 `PhysInfo` 车物理数据（PID 1/2001/2002/99999… + CompensateParam + CollisionBoxParam: BoxLength 300, BoxWidth 170…）；`0A.yml`(1988B)/`0D.yml`(2025B) 有 `ByteY:`(976 hex=488B)/`ByteP:`。服务端读到的 ByteY/ByteP 在数据里随车不同（如 100039 等）。**服务端只有 `0x4a3960`(Kart28346 ByteY/ByteP) 与 `0x4a4b30`(.\Kart\%d.yml 的 `PhysInfo` 表→msgid 551) 两条车物理数据源；0x4a4b30 读的 PhysInfo 文件就是 129099.yml 这类**（yaml 键 PhysInfo 是 list）。
- **v148 运行**：`work/scripts/_v148_run.ps1`（= _v147 改成先还原 mode28346=1）+ `/tmp/vmrun.sh`；登录成功，GameApp pid 10096，客户端 22:00–22:27 一直在线；服务端换新日志 `Logs\20261229215812_log.txt`。证据 `work/evidence/v148_*`，大日志 `work/agent_dumps/a148_{ah,gp,s2c,c2s,srv}`。
- **v148 在 mode=1 下进了一局「极速航天城」(地图 424)**：`con148.txt`：`游戏开始 - 地图ID: 424 极速航天城` / `玩家[1] UIN: 10105 车辆ID: 163029`，**无 bad conversion**。服务端 28346 包：登录时 16194B，开局时 `NET DISPATCH … msgid=28346 len=1242`→`INNER … mid=551 len=1212`→`NET DELIVER`→`CALLUA cmd_ForbiddenStartGame`；客户端 `CNotifyRaceBeginPara 511`，`初始化物理车: id = 163029, type = 6, db_id = 163029`。→ **mode=1 原版路径下开局正常，物理数据经 0x4a4b30→msgid 551→客户端 0x1802956b0→0x180295a70 解析生效**（msgid 551 = `CNotifyRaceBeginPara`/`CResponseForbidden…`? 客户端 `CALLUA cmd_ForbiddenStartGame`）。22:27 后再无用户操作，客户端停在比赛黑屏（now_2227.png 全黑，心跳 28346/1400/20042/11452 正常），无崩溃。
- **用户操作时段（21:24–21:45）服务端日志已查**：v147_srvlog 382KB 中 `MsgID:316`=0、`158`=0、`130`=0、`319`=0；v148 同样全 0；全 evidence 80 个 srvlog 搜 316 也是 0。→ **用户的"应用皮肤"操作没有发出任何皮肤/物品相关请求**（甚至 130/158 都没有）→ 需用户确认操作步骤/是否在别的会话尝试过。
- **服务端皮肤/物品协议入口（静态，dispatcher 映射已建）**：
  - 调度器 `0x4f11c0` 映射法：第一表 `b=byte[0x4f3768+idx]`（idx=msgid-1，0..0xb5，0x37=default）→ dword `[0x4f3688+4*b]`；第二表 `b=byte[0x4f38bc+idx]`（idx=msgid-0xfc，0..209，0x26=default）→ dword `[0x4f3820+4*b]`。映射结果：**158→0x4f1dae（handler 0x5254d0，`RequestUseItem`，日志 `RequestUseItem Error`@0x6b19ac 在 0x5265be 引用）**；**130→0x4f1bf3（handler 0x580f30，`RequestChangeItemStatus`，日志 `RequestChangeItemStatus error`@0x6bda5c @0x582bf3；同函数内 `RequestChangeItemStatus2 error`@0x6bdb54 @0x5834a6）**；**316→0x4f2abb → handler 0x519270（`RequestSaveShapeRefitNew`，日志 0x6b0860 `[玩家切换皮肤][Uin:{:d}][赛车ID:{:d}][外改数量:{:d}]`）**；319→0x4f21bf → handler 0x51a670（传奇皮肤 `ShapeSuitLevel`/`SuitID`，SQL `UPDATE KartRefit SET ShapeSuitID=?,LegendSuitLevelChoice=?,ShapeLegendSuitID=?,SkinSuitID=? WHERE Uin=? and KartID=?`@0x6b0b58 在 0x51bf9d 引用）。其它：90→0x4f19ad，100→0x4f19df，112→0x4f1af2，152→0x4f1d14，271→0x4f1fbc，420→0x4f2cd5，421→0x4f2cee，424→0x4f21d8，461→0x4f20a7。
  - 316 handler 0x519270 入参：`(player, buf, len)`；读 u32、u32、u32=赛车ID[ebp-0xfc]、u8=外改数量[ebp-0xf5]（≤4）、n×u32 到 [ebp+i*4-0x20]（各 >1 则计数 [ebp-0xf6]++）、u32=SuitID[ebp-0xf4]；若 KartID<0x2724(10020) → 失败出口 0x5198e8；日志走 SQL `SELECT 1 FROM KartRefit WHERE Uin = ? AND KartID = ?;`（0x6b08ac）→ 有行置 [ebp-0xf7]=1；数量≥1 → SuitID 置 0 跳 0x519825；否则 0x4e8c80(SuitID,&[ebp-0x78]) 查 Suit 配置（[ebp-0x78]==0→0x51980c）；`SELECT LegendSuitLevelChoice,LegendSuitLevel FROM KartRefit WHERE Uin = ? AND KartID=?;`→按 LegendSuitLevel 值（0x180→7,0x380→8,0x780→9；≤0x180 走 0x519904 跳表 8 项，读 `0x52e2f0(&[ebp-0x40], idx)+0x14` 得 SuitID 覆盖 [ebp-0xf4]）→ 后面（0x5197ee 起未读完）应写 `UPDATE KartRefit SET ShapeSuitID=?,LegendSuitLevelChoice=?,ShapeLegendSuitID=?,SkinSuitID=?` 等。
  - 数据事实：VM `kartrefit` 2088 行全部 ShapeSuitID/SkinSuitID/LegendSuitLevel/Choice 为 NULL；**Windows dump 里 49 行 ShapeSuitID=SkinSuitID=皮肤 item id**（如 11376→153755「暴风雪-世界」、144528「风行者Remake」、168544「S青龙偃月刀-赤兔」、157740「S黑金剃刀Remake」、157739「S黄金剃刀Remake」、158401「追魂者Remake」、158400「逐魂者Remake」、168547「针尖王者-里飞沙」、168663「智慧之神-酷洛米」、132203「终麦-天行」、132204-132208「终麦-天行-冰凌/落霞/炫彩/中阶/高阶」、138418「终极烈焰新星-孔明」），这些 id 在 `itemallnew` 里是 `EAIT_CAR` 且 `Mess=赛车皮肤`；`EAIT_SKIN` 类型的皮肤（110709…126357 等）也存在。VM `item` 表 Uin10105 中皮肤类条目 172 个（用户控制台添加后 item 2279 行、kartrefit/kartstonenew 2088、pet 1、petitem 299、skinitem 0、kartskill 0、mechskinaward 0、itemallnew 103849）。`skinitem` 表 0 行（Windows 也 0）。
  - 客户端 TopKart 皮肤串：`Actions.KartAvatarRefitDlgProxy.OnResponseSaveShapeRefitPara`、`Actions.LegendarySkinWorkshopProxy.OnResponseShapeLegendOperatePara`、`CNxPlayer::CheckKartSkin`、`GetCarSkinID`、`GetColorfulSkinListByKartSkinID`、`RequestSaveShapeRefit`、`RequestShapeRefitKart`、`RequestShapeLegendOperatePara`、`RequestSaveKartShapeRefitInfo`、`m_iShapeSuitID`、`m_iShapeLegendSuitID`、`m_iLegendSuitLevelChoice`；`[CItemDataMgr] CheckEquipedKartChangeToSkinId`、`[CItemDataMgr]CheckOriKartIdFromSkinId`；`[v_gussgu]SC_RequestRoomShareKartAction … KartID:%d, SkinID:%d`。Lua `KartAvatarRefitActions.luc`（L0999 等）里 `[jaafarshi] 赛车皮肤` 文案属 KartAvatarRefit（外改）系统：NeedToSaveRefitItems / OnChooseKartRefitItem(AttachItem/DetachItem/oldItemId) / CheckShowRefitSuitEff(Add/Remove/bFullEff) / RequestSaveShapeRefit / OnResponseSaveShapeRefit。Lua dump 有 144 个 netMsg lua（按需加载），无 EAIT_* 串。
  - **v148 客户端日志里出现过 `CResponseSaveShapeRefitPara`×2**（`/tmp/a148_gp.txt` 中 CResponse 计数：CResponseKartRefitInfoMoreInfoPara 29、CResponseChangeItemStatusPara 24、CResponseHelloPara 21、CResponseQuickRPCPara 8、CResponseGetRoomListPara 6、CResponseCreateRoomPara 3、CResponseSaveShapeRefitPara 2 …）→ 这是普通 `RequestSaveShapeRefit`（不是 New/316）的响应？来源待查（v148 只点了快速开始/进房）。`CRequest*` 名在日志中出现的都是"发送 CRequestLoginPara"之类打印。
- **工具/教训**：`/tmp/vmrun.sh <ps1> [timeout]` 可靠（wrap→copy→hash→schtasks /run 重试→poll done）；`dir`/`findstr` 可直接 `prlctl exec cmd /c`（无 `|`）；宿主机 python 读服务端 exe：`.text` file=VA-0x400c00，`.rdata` file=VA-0x400e00；模拟器里没有代理 pdc 反编译器（只有 rz-asm，无 luac 可解 5.4 字节码）；`work/scripts/dis_srv.py`/`sc_srv.py` 可按 VA 反汇编/带字符串注释。写字符串扫描循环时 `j=seg.find(b'\0',i)` 返回 -1 会导致 `i=j+1=0` 死循环，必须判 -1。

## 0. 最新进展（2026-12-28 03:20，先读）

### 2026-12-28 17:15 v104–v109（方案 A：让 native `CMsgDataCache::OnResponseLogin` 成功路径跑通）— 仍未成功，关键结论

- **背景**：v93 起在 `my_NetSlot8`（Network.dll vtable slot8 探针）看到对 `CMsgDataCache` 的调用 `iface=vtable type=1/2/3 flag=0/2/4`；`my_OnRespNative`（hook `tk+0xda96d0`）记录 `ORNATIVE#n enter self= a= b= flag= g725e8=` → ret。native 的 `a`=type，`b`=返回结果码；`b∈{0,3,7}` 才走成功路径（`WaitForLoadingUI/UILoading End/EnterUILayout`），否则 `b=2` 打 `Login Failed! a = 2` 断言；Lua 回调 `切服 OnResponseLogin entity2 result:<b>` 只看 `b`。
- **v104**（`rewrite type==2 && flag==4` 改 0）：进入 entry 屏，LuaError `TopMenuCfg` nil → Quit。**v105**：加诊断，确认 native 调 slot 时 `b=2`（`my_NetSlot8` 里 flag=2）。**v106**：在 `my_OnRespNative` 把 `b=2` 改写为 0（`ORN106`）→ native 走成功路径（WaitForLoadingUI End / EnterUILayout / newScreen:studiologo）→ 但 Lua 收到 `result:2` 判登录失败 → `GotoUIScreen entry` → `CancelLogin` → `ORNATIVE#3 a=2 b=4` → v104 规则再改写 0 → `result:4` → `OnCancel:kickoff=0` → RequestGameServer 101 失败 → entry LuaError `TopMenuCfg` → 退出。
- **v107/v107b**：`b=2→0`（ORN107）让 native 成功 + 不强制切 entry；结果：成功路径进入 studiologo 后，Lua `切服 OnResponseLogin entity2 result:2` → `GetServerLogin(2)` 判失败 → GotoUIScreen entry → CancelLogin → … → entry → `OnCancel` → Quit（`OnCancel` 可见日志）。**v107b 观察**：每次 run 第二次 `MsgID:100`（Type:2 登录，BodyLen 约 314–333）发出后，服务端日志必有一条 `[OnFullReceive][解密失败][Uin:0][Content:6xx-8xx][Ver:-13998][BodyFlag:1]`（Uin:0），且该 100 请求**无任何回包** → 客户端 30s 超时（`Socket send some data, but recv no response, time out`）→ 重连后 ConnID 新连接 `100(33x)` 才有回包。Windows 服务端日志无“解密失败”。
- **v108**：改在源头 `my_NetSlot8` 把 `type==2 && (flag==2||flag==4)` 改为 `flag=0`（日志 `SLOT8 v108 rewrite type=2 flag=2->0`）。实测：native `ORNATIVE#2 a=2 b=0` → 成功路径 → Lua `切服 OnResponseLogin entity2 result:0` → 加载 `res/uires/login.luc` → `GameLogin ok` → `发送 CRequestLoginPara svrId=110` (Type:2) → `CScriptEvent::OnStartLogin` → `3 OnSend 127.0.0.1:27015 OK` → **紧接着主动退出**（Unload UI Begin → DestroyGameUI → `SpeedMonitor 上报 正常结束 Screen:none Quit:1`；archhook 记 `TerminateProcess caller=Top-Kart.dll+0x49a06e`，栈 Top-Kart+0x49a06e←Top-Kart+0x11e18cd←GameApp.exe+0x34c01…；Windows 事件日志无 Application 1000 → 非崩溃，是正常关闭流程）。
- **v109**：同 v108 但改写为 `flag=3`（`SLOT8 v109 rewrite type=2 flag=2->3`）。实测 `ORNATIVE#2 a=2 b=3` → 成功路径 → `切服 OnResponseLogin entity2 result:3` → login.luc → `GameLogin ok` → `发送 CRequestLoginPara svrId=111` → OnStartLogin → OnSend OK → **同样立刻主动退出**（同一 TerminateProcess 调用链）。
- **结论**：方案 A 走“把失败结果码改成成功值”这条路，在 VM 里会：结果 0/3 → Lua 继续 GameLogin（再发 Type:2 登录）→ 立刻正常退出；结果 4 → OnCancel → entry LuaError→退出；未得到一个能让玩家留在游戏里的状态。**根因仍是 Type:2 登录（`CRequestLoginPara`，100 号帧，svrId 110/111/112/113，长度 ~309–339B 不定）在 VM 上服务端不回包**（伴随 `解密失败 Uin:0` 线），与 Windows 行为不同（Windows 服务端对此每次都正常回包）。下一步应聚焦：为什么 Type:2 的 `100` 请求在服务端被当成 `解密失败`/不回包（对比 Windows 请求体/长度与 VM 的差异，或服务端 handler 对 Type:2 的特殊分支），而不是继续改写返回值。
- **文件**：源码 `work/tests/archhook.c`（当前= v109；备份 `archhook.c.bak_v107`、`archhook.c.bak_v108`）；构建 `work/scripts/build_archhook_v107.sh`/`v108`/`v109`；`work/tests/archhook_new_v108.dll` sha256 `65e795d4f710c6b06da43ddec3fc999b4b9f3bf9ddacd775222ae6fdd344ffc9`；`archhook_new_v109.dll` sha256 `2cd766ec64dd39ac742e97001081a8ec396a4b74b69d4995a98d38211c4d90d1`；运行 `work/scripts/_v107b_run.ps1`、`_v108_run.ps1`、`_v109_run.ps1`；证据 `work/evidence/v107b_*`、`v108_*`、`v109_*`（`v108` 17:09:26、`v109` 17:13:37 到位；日志副本解码在 `/tmp/g107b.txt`、`/tmp/a108.txt`、`/tmp/g108.txt`、`/tmp/s108.txt`、`/tmp/a109.txt`、`/tmp/g109.txt`、`/tmp/s109.txt`）。**注意 `/tmp/vmwrap.sh` 偶尔出现脚本没真正复制（`C:\Windows\Temp\agent_task.ps1` 一度不存在）而静默返回旧输出，下一次会自动跑起来；再遇超时先查 GameApp 进程与 `work/evidence/vNNN_*` 是否出现，不要重复启动多个 run。**
- **Open objectives**：最高优先（用户 m33569）：让游戏在 PD VM 能「创建房间 + 开始游戏」真正跑起来（用户确认当前只是无法创建/进房，游戏本身能起）；此阶段路线=方案 A（m33810）；其它约束照旧（禁查 1223566602、不在 VM 试离线 version.dll、Windows 真机不注入）。


### 2026-12-28 14:50 重大：找到登录完成回调 `AppEventHandle.OnResponseLogin2`（原生只在收到 msgid 1185 / 21210 时调用，VM 从未收到）

- **探针（v91/v92/v93，源码 `work/tests/archhook.c`，备份 `archhook.c.bak_v90/v91/v92`；DLL `archhook_new_v91/v92/v93.dll`，#0x91/#0x92/#0x93 同 _v90_run.ps1）**：`my_GetMyInfo` 里用 `dostr=tk+0x13004f0`、`lctx=*(tk+0x216b2e8)` 跑 Lua 探针。结果（`work/evidence/v92_game_plain.log` 的 `AH91 PROBE` 行，v93 同）：
  - `UI.children.AppEventHandle` 是 table，`OnResponseLogin2` 是 **Lua 函数**（如 `function: 0x…C5E05B60`）；`UIGlobal.OnResponseLogin2` 为 nil。
  - 我们在 GetMyInfo#1..#5（启动早期）手工调用 `f(0)` 报错 `attempt to concatenate a nil value (field 'logintype')`——因为此刻全局 `Param` 还没建（不是函数不存在）。调完我们临时设的 777 未变（handler 没跑到 setfield）。
  - v93 用 `string.dump` 把 handler 字节码写到 `C:\Windows\Temp\ae_onresplogin2.luac`（7,895B）→ 已拷到 `work/evidence/ae_onresplogin2.luac`；反汇编 `/tmp/ae_ora2g.lst`（用 `/tmp/lua54dis_gbk.py`（`work/scripts/lua54dis.py` 的 GBK 解码版）；`/tmp/ae_ora2.lst` 是 UTF-8 乱码版）。helper `/tmp/dis_tk2.py` = 修了 skipdata 崩溃的 `work/scripts/dis_tk.py`（修法：operands 访问套 try/except）。
- **`OnResponseLogin2(loginId)` 字节码逻辑（main，779 条指令，1 参数）**：
  - `DreamlandLog("[jaafarshi] 登录 OnResponseLogin2 loginId:"..tostring(R0).." loginType:"..Param.logintype)`；`Param.loginId = R0`；`cmd_TriggerEvent(UIGlobal.ONRESPONSELOGIN2, Param)`；`Actions.BattlePassProxy.CheckGetTaskListForDataCache()`；`QQSpeedCrypt.ServerVerify / Verify()`；`SwitchesHelper.Request()`；`local scr = Win_GetCurScreen()`；…
  - `if scr == 'startmenu' then DreamlandLog("szm receive Login in startmenu"); UI.children.startmenu._bNeedWaitResponse = false`（SETFIELD）——否则 `startmenu Delay Because Not Rec ResponseLogin--300ms` 会一直刷（VM 正是如此）。
  - `elif scr == 'GoldMedalMatchScreen' then … PlayerRanklistDlg._curPage=…; RequestTopList(…) return`。
  - 否则/之后公共段：`cmd_UpdateExpAndMoneyLable()`；`g_SwitchForCPlusPlus.beta100_MiscellaneousDlg`…；`cmd_AttachEvent(UIGlobal.ONNOTIFYUSEITEMRESULT/ONNOTIFYADDITEM, cmd_UpdateDiamondsNum)`；`RequestGetKeyTranslateInfo()`；`SetAvatarFlag(1)`；**`UIGlobal._lastloginresult = Param.resultid`**（指令 `[006d] SETFIELD R3.'_lastloginresult' = R4`，R4 = `Param.resultid`）；`SetMyOlympicId(Param.m_iOlympicId)`；`SetSpecialActivityIdentity(Param.m_ucSpecialActivityStatus)`；…（后面还有约 650 条指令，未逐条整理）。
  - → 这说明 VM 之前 `UIGlobal._lastloginresult` 恒为 1（`uiglobal.luc` 初始化值）、`startmenu._bNeedWaitResponse` 恒为 true 的根源：这个 Lua handler 从没被原生调用过；v88 直接 `UIGlobal._lastloginresult = 0` 只是绕过，没触发它的其余副作用（UpdateExpAndMoneyLable/AttachEvent/SetAvatarFlag…）。
- **原生调用点（TopKart_vm.dll）**：事件分发大函数（0x180da7a00–0x180da906d 区域，r8d=msgid、rdi=payload、rsi=lua_State）：
  - `.text` 全扫指向 0x180da8393 的分支只有两处：`180da6f5e: cmp r8d, 0x4a1; … 180da6f6b: je 0x180da8393` 和 `180da7769: cmp r8d, 0x52da; … 180da7776: je 0x180da8393` → 即 **msgid 1185 (0x4a1) 或 21210 (0x52da)** 才走 `0x180da8393: mov r9,rdi; mov edx,r8d; call 0x180da96d0`。0x180da96d0 唯一调用者就是 0x180da8399。
  - `0x180da96d0(edx=msgid, r9=payload)`：`mov rbx,r9; mov edi,edx; sub eax,0x62; je 0x180da98bb`（msgid 98：`OnOutdoorSvrLogin`）+ `OnResponseLogin2`；`cmp eax,1; je 0x180da9866`（msgid 99：`OnLoginBorder`）；否则若 payload 非空：`0x180357480(*(0x…), payload)`（把 payload 解析进全局对象/Param），再 `0x18005a670(ctx, "OnResponseLogin2", "%d", edi=msgid)`（即 `UI.children.AppEventHandle.OnResponseLogin2(<msgid>)`），然后 `0x180043d70` 注册/调用 `OnTodayFirstResponseLogin`、`OnInitAllPrivilegeDeadLineRemind`、`OnInitPersonalGardenDeadLineRemind`、`OnInitPersonalGardenDeadLineRemindInGarden`（字符串格式 `UI.children.AppEventHandle.%s`），最后 `call 0x180da0b40`。即 **handler 的 `R0` 实参是 msgid（1185/21210）**，`Param` 由 0x180357480 先填好（含 logintype/resultid）。
- **VM 从未收到 1185 / 21210**：v93 `game_plain.log` 的 `协议ID=` 集合（44 个）：100,112,130,131,228,314,316,347,527,529,549,557,575,596,680,701,760,800,822,862,948,952,1217,10501,11358,13706,13722,20069,20100,20133,20145,21032,24009,24061,24076,24201,24379,24456,24639,24767,24811,25005,25066；无 1185/21210；`OnResponseLogin2` 在 v93/v90 客户端日志 0 命中（handler 日志行 `[jaafarshi] 登录 OnResponseLogin2 loginId:` 从未出现）。
- **服务端 `offline_server_437.exe` .text 线性扫描（capstone skipdata，805,712 条指令）无立即数 `0x4a1` / `0x52da`**（mov/push/cmp/sub/add）→ 服务端代码里没有直接发这两个 msgid 的常量；可能是变量/结构体成员传 msgid、或被离线 `version.dll` 合成（Windows 的 dreamland.log 是二进制/乱码，无法 grep 协议ID；第二份 Windows 抓取包没有 conn_*.bin S2C 字节流）。
- **下一步**：① 找服务端里发 1185/21210 的路径（869行 v85b srvlog 的其它 conn 是否出现过？最直接：VM 端 hook `0x180da96d0`/`0x180da8393`，看是否曾被调用）；② 在 VM 端模拟"登录完成"：等 `Param` 存在后（或自己用 `Param = {...}` 造一个带 resultid/logintype 的表）在合适时机调用 `UI.children.AppEventHandle.OnResponseLogin2(1185)`，看 `_lastloginresult` 是否被设 0、startmenu Delay 是否停止、UI 是否继续推进；③ 若有效，下一步 study 如何在正确时机（收到 msgid 100/130 之后）触发它，替代 v88 的直接写 0。


### 2026-12-28 13:40 v90 补 103 明文帧成功：创建房间被服务端处理、客户端进入 GST_ROOM（但房间 UI 未切屏）；另发现「立即竞速」能进单局流程（Top-Kart+0xf8b3a6 崩溃）

- v90：`w74_on_msg` 对 msgid=103 改为**从头搜、不复用游标**（win0074.bin 里只有 1 条 103 帧，index 42，len 105，body 含 GBK "大家一起玩"）；271/24251/112 仍按游标顺序。
- 13:37 全屏点击复测（`_v90_run.ps1` 重登 → `ShowWindow(h,3)` 最大化 → RealClick）：(100,60) 进 roomsel（无 点击上报 日志但成功）；(300,60) 打开 CreateRoomDlg（日志 `点击上报 14010/7002`、`观战按钮Check…_curPresetOBNum=4`）；(877,661) 点确定 → `RequestGameServer MsgID:103` → 服务端回 `CResponseCreateRoomPara(1628)` + `CResponseChangeOBStatePara(204)` + `CResponseGetRoomListPara(33880)` → 客户端日志 `进房间流程监测 CResponseCreateRoomPara ID_CMS_REQUESTCREATEROOM C++` → `动作 激活:1110/1104/1237, GameStatus=GST_ROOM`。无错误日志。**但 guest 截图 `work/evidence/v90r2_5.png`（以及 `v90r2_1..4.png`：最大化大厅→roomsel→CreateRoomDlg→回 roomsel）显示画面仍停在「快速进入」roomsel 页**，未切到房间界面；此刻 host `prlctl capture` 抓到纯黑（Parallels 抓屏偶发黑屏，本次 guest CopyFromScreen 可用）。→ 待查：CResponseCreateRoomPara 处理后为何没有 GotoUIScreen/房间 UI 切换。
- v90 第二跑（13:12–13:23）期间意外验证了**「立即竞速」可进单局**：客户端发 `MsgID:1400`、`MsgID:20079`（CRequestAddToMatchQueuePara）→ `20081`/548/228/509 → `[MainFlow] 单局流程 NotifyGameBeginAsync BaseMode:1, SubMode:1, GameType:0, MapID:104`（中国城，map thumb `res/uires/mapsel/森林/…中国城.gsa`）→ `ShowedRaceLoading` → `CLevelManager::OnEnter`(2956ms)/`OnPostEnter`/`Enter_0`(6718ms) → `PlayerGameBegined` → `动作 激活:1104, GameStatus&GST_IN_GAME` → **13:23:25 崩溃**（Application 1000：`Top-Kart.dll+0xf8b3a6`, c0000005, pid 11412/0x2C94；最后日志 `CNxPlayer::ProcessOutofSync, OutOfSyncTime[751.786], UID[10105]`）。触发该匹配的具体点击未确认（可能是 RealClick(1000,790)「立即竞速」或 probe2 扫描命中）。
- 工作流注意：GameApp 不存在/已崩溃时不要写裸 `exit`（wrapper 不写 agent_out/agent_done → vmwrap 等满超时无输出）。`_v90_run.ps1` 重跑后窗口是小窗 1226x643@(702,346)，需 `ShowWindow(h,3)` 最大化后按 1920x960 坐标点击（100,60 / 300,60 / 877,661 已验证有效）。
- 13:39 状态：GameApp（线程 12612）在跑，GameStatus=GST_ROOM 但画面停在 roomsel；archhook=v90；服务端在跑；`work/evidence/v90r2_*.png`、`v90_now3_game_plain.log`（→`/tmp/g90s.txt` 4121 行）。

### 2026-12-28 04:50 关键发现：DB 值回包确认 + Network.dll 丢弃 818B msg100 + GetMyInfo 读的 blob 全零

- **服务端 818B msgid 100 回包确实携带 DB 值（已实证）**：把 VM `baseinfo.Experience` 临时改成 123456789 重登，`work/evidence/v85exp_net_msg100.bin` 818B 中 @0x40 从 `05 f5 e0 ff` 变为 `07 5b cd 15`，相邻 @0x44 SuperMoney=80000、@0x48 Money=75030、@0x3f License=04 全部随 DB 变化（改回 99999999 后恢复）。→ 服务端/DB 不是原因。
- **v86 运行证据（`work/evidence/v86_*`，`v86exp_{net_msg100,net_msg28346,inner_msg100,expanded_msg100}.bin`）**：
  - `NET DISPATCH #2 MSGID=100 len=818 extra=CF747040 ... ret=0` → `NET DELIVER` 从未触发。Network.dll `NetDispatch(net+0x1f73c0)` 把这个直发的 818B `CResponseLoginPara(100)` 直接丢弃（`my_NetDispatch` 日志里 `NET DISPATCH msgid=100 ret=0`）。客户端日志里对应的 `ID: 100 DECODE缺少相关协议` 断言 + `CNotifyEncryptedMsgPara(sizeof=32213)` 即此包。
  - 客户端真正走登录流程的 msg100 来自**服务端 S2C msgid 28346 (0x6EBA)**：`NET DISPATCH #3 msgid=28346 len=16194` → `INNER DISPATCH #1 pkt=CF747040 mid=100 len=16164 fl=1` → `NET EXPAND #1` → `NET DELIVER msgid=100` → `INJECT#1 msgid=100 tk_self=3DF18040 pkt=CF747040`。`expanded_msg100.bin`(317,329B) = CF747040 展开后的 `CResponseLoginPara`：+0x35 起是 playerdbinfo 结构（GBK 昵称"嗨丶你的老狗"@0x35、+0x46=0x49、+0x47=02、+0x48 License=4、+0x4c exp=7957965、+0x50 coolmoney=53650、+0x54 money=4206017），与 TopKart `ProcessLogin(0x180751140)` 读同一套偏移 = 旧账号/固定模板数据。
  - TopKart `ProcessLogin` 调用 `0x18074f020`（日志首行 = `CMsgDataCache::ProcessItemInfoOnLogin`，line 2669，读 pkt 的 [pkt+0x23] uin、拷贝 [pkt+0x35] 0x121 字节等）；该函数静态上还没有找到把 playerdbinfo 写到 CMsgDataCache 的位置。
  - **根因定位（新）**：TopKart `GetMyInfo`（`tk+0xdd3b50`）= `r12 = *(tk+0x216b2f8)`（Network.dll 的 net 对象，运行时 vt=Network.dll+0x576F48；`net=0x119D3048`/v86）、`rsi = [r12.vt+0x318]()`、`[r12.vt+0x260]()`，然后 `uin=[rsi+0x23], identity=[rsi+0x27], ltype=[rsi+0x2b], 拷贝 [rsi+0x35] 0x121 字节` → 构建 Lua 表（`0x180506c90` → playerdbinfo 字段由 `0x180355c10` 读取：nickname +0x00, gender +0x11, country +0x12, license +0x13, exp +0x17, coolmoney +0x1b, money +0x1f, coupon +0x57, m_iSpeedCoin +0x119 …）。
  - `[net.vt+0x318]` = **Network.dll+0x3D9E20**：`memcpy(dest=net+0x3479c4, src=[net+0x395160], 0x4d791)` 后调用 **Network.dll+0x3AD160**（4 字节 key 在 `net+0x395158`，逐字节流式 XOR 解密）并返回 `net+0x3479c4`。即 `GetMyInfo` 读的是 `net+0x395158/0x395160` 这份"加密保存的登录数据"的解密拷贝。
  - **v86 archhook 5 次 `GMIOBJ` dump（`/tmp/a86.txt` 5937-6066 行）全部全零**：`net+0x3479c4` 解密后 uin=0、nickname 空、license=0、exp=0、coolmoney=0、money=0、coupon=0、flag4d1b3=0 → 所以 `cmd_Update` 显示 Exp:0 Lvl:1 点券 0 → `FillChannel 等级0` → "当前频道没有服务器"。**GetMyInfo 代码路径正常，是它读的数据源（net+0x395158 key / net+0x395160 加密 blob）没有被填充或为 0**。
  - 静态全 .text 扫描（capstone 1.13M 条指令，非 RIP 内存操作数）Network.dll 中对 `0x395158/0x395160` **只有读引用**（getter 0x3d9e4b/0x3d9e62；0x3dd6ac `add rcx,0x395158`；0x3df5b5；0x3dc1e7；0x3df594 等），无直接写；`net+0x395190` 是锁（Enter/LeaveCriticalSection via 0x454170/0x454168），`+0x395188/18c` 为计数。**谁写 key/blob 未知（待查）**。类似结构也出现在 GameSocket 对象（`+0xca950` key / `+0xca958` blob，见 Network.dll 0x3b4670 = GameSocket.cpp GAMERECEIVE 中 0x3b479f/0x3b47d3 的 decrypt/encrypt）。
  - `/tmp/dis_tk.py` / `work/scripts/dis_tk.py`（TopKart_vm.dll 按 VA 反汇编 + 字符串注释）、`work/scripts/dis_pe64.py`（任意 PE 按 RVA 反汇编）；`work/scripts/_findmod.ps1`（列 GameApp 模块 base：Network.dll=7FFBA7F50000 size 747000、GameAppBase.dll=7FFB99D10000、Top-Kart.dll=7FFB972E0000；fn318=Network.dll+0x3D9E20、fn148=Network.dll+0x3DB880）。
- **下一步**：找 `net+0x395158（key）/net+0x395160（0x4d791 blob）` 的写入者（动态 hook `Network.dll+0x3D9E20` 与 `0x3DF510`（读解密副本做校验的函数）/`0x3DD670`（读+拷到 `this+0x7d134`）看何时被调用、字段是否非零；或在 TopKart 里找写 net 的路径）。若确认是"应写未写"，可考虑在 archhook 里于登录后把正确的 `CResponseLoginPara`（317,329B，即 expanded_msg100 / 或 DB 的 818B 值）写入该存储并设 key（需先弄清 key 算法/存在哪）。
### conn2 明文镜像已打通，但等级/频道仍未恢复；定位到 OnResponseLogin 成功路径未执行

- **v85（当前 `work/evidence/v85_*`、`v85b_*`）**：以 `archhook.c.bak_v83` 为基线（回退 v84 WRAPOVR），在 `my_NetRawSend` 里识别 conn2 socket（msg90 那条）并把它记入 `g_conn2_sock`，对 `GameSockSend`（271/24251/112 等）在原 52c9 包裹帧照常发出的同时，**额外**向 conn2 镜像一帧 `0074` 明文帧（`W74SEND`）。v85b 服务端日志已出现 `271(10,BF0,Ver29696)`、`24251(60,BF0)`、`112(10)` 等明文行并回包（24251 回 25206、271 回 421 等），说明离线 DLL 的「conn2 0074 明文」这一步可以由 archhook 复刻；437 背包补丁仍工作。**但大厅等级仍显示 1、点创建房间仍弹「当前频道没有服务器」** → 缺 0074 帧不是根因（或至少不是全部）。
- **关键定位（`work/evidence/v85b_game_plain.log`、`TopKart_vm.dll` + capstone）**：
  - `CMsgDataCache::OnResponseLogin`（`tk+0x749560`，vtable slot3）只有 `a(edx)==2` 且 `b(r8d)∈{0,3,7}`（`mov eax,0x89; bt eax,ebx; jae fail`）才走成功加载路径（WaitForLoadingUI / EnterUILayout / 加载游戏组件 / 登录后的内存大小）；`b=2` 走断言日志 `[LOGINSUCCESSED(Result)] Login Failed! loginResult a = %u`。完整反汇编 `/tmp/onresplogin.txt`（625 行）。
  - 全 DLL 中唯一直接调 slot3 的地方是 Lua 绑定 `IsChumCircleFrd`（`0x180d6e260`，注册于 `0x180d9a311` 处 `lua_register(L,"IsChumCircleFrd",fn)`）：它调用 `OnResponseLogin(this=[0x18216b2f0]+0x1430d0, edx=参数n, r8d=0)` 后 `lua_pushboolean` 返回。Lua 里它用于玩家信息/密友判定（L1063_PlayerInfoView.luc 等，参数是 uin，所以 n≠2 → 返回 false）。全 DLL 没有其它直接 `call/jmp 0x180749560`。
  - v85b 日志里 `WaitForLoadingUI`/`UILoading End`/`EnterUILayout`/`OnResponseLogin` 计数均为 0；`[L2][MsgDataCache_Funcs.cpp:672] Assertion failed! LOGINSUCCESSED(Result) Login Failed! loginResult a = 2` 出现 1 次（行 2952-2953），发生在 Type:2 登录超时后（见下）。
  - `startmenu.luc` 的 `_bNeedWaitResponse`：Init 时置 false（行 38），`LoginGame(logintype=2)` 前置 true（行 2890），之后计时回调（disasm 行 3862）：`_curStage==0 && _bNeedWaitResponse==true → Win_SetValue(...,300,...) + DreamlandLog "szm startMenu Delay Because Not Rec ResponseLogin--300ms" + return`，否则进 stage1 初始化 UI；Lua 里没有任何把它置回 false 的地方（只能靠重新 Init 或原生路径）。v85b 里该 Delay 行刷屏 800+ 次。
  - `OnResponseLogin2` 是 Lua 事件/中介方法名（18 个 Lua 文件引用，均为观察者/中介，如 CharmDarenObserver/WeRelayObserver/SendCarLottoObserver），`uiglobal.luc` 里有 `ONRESPONSELOGIN2 -> "UIGlobal.OnResponseLogin2"` 的映射（disasm 行 6994-6996），但 UIGlobal 无对应函数定义；与 `CMsgDataCache::OnResponseLogin`（C++）不是同一入口（后者只被 IsChumCircleFrd 调用）。
  - **VM 客户端与 Windows 的请求差异**：同样 Type:2 登录，VM 的 C2S `MsgID:100 BodyLen:309`（第一次 318/324），Windows conn6 为 379（conn3 340、conn5 355）→ VM 的 `CRequestLoginPara` 少约 30~70 字节；VM 收到并解出的 `CResponseLoginPara`（`v84_net_msg100.bin` 818B，含 `#U10105`）里**找不到** DB 的 Experience=100924999(0x0603FE47)/Money=266030/SuperMoney=462776 等值（`License=4` 只出现在头部的 `04` 标志附近，不能确认）→ 猜测：服务端对 msg100 的回包内容依赖请求里的某些字段（版本/渠道/校验/附加信息），VM 请求缺这些字段 → 回包含的是精简版，客户端 playerdbinfo 的 exp=0/lvl=1/钱=0，进而等级 1、频道列表为空。**下一步优先验证**：反汇编服务端 msgid 100 handler（`0x57c5b0` 附近）看它读请求哪些字段、何时把 baseinfo/exp 放进回包；对照 Windows conn3 #1（387B）/conn6 与 VM（371B/…）的请求差异。
  - v85b 服务端日志：Conn17 `MsgID:100 BodyLen:318` → 回包 24028×2/24201/163/13710；02:57:01.838 `271(10,BF0)`+02:57:02.039 `28346(34)`；944；02:57:03.868 `24251(60,BF0)`+`28346(97)`；24028(25)/363/373/24721/151/101；随后同一 ConnID 记到 `MsgID:100 BodyLen:324`（Type:2 登录）**无回包** → 客户端 socket 3 超时（`Socket send some data, but recv no response, time out, now close socket`、`ErrorCode:10060`、`Last Send 151`/`Last Recv 822`、`Unable to connnect to GameServer`）→ 尝试重连 → 30s 后 Conn30 `MsgID:100 BodyLen:309` → 回包 24028/24201/10501/362/177/452/10510/…；之后每 11s `112(10,BF0)+28346(...)` 成对；客户端随后解出大量配置包与 `CResponseGetPlayerItemPara`（185163B）、`CNotifyS2cMyKartAltasPara`（2578007B）、`CResponseGetWareHouseItemListPara`、`CResponseGetRoomListPara`（33880）等，但 `UpdateMoney` 仍 `Exp:0, Lvl:1, 点券:0, 飞车币:0, 消费券:0, myinfo:nil`（行 2668/4950），`GotoUIScreen roomsel`@4917，`FillChannel num 0 …等级0`@4937/4976，`LoadRoomData FAILED` ×16（4968-4991）。
- Open objectives：修复“创建房间/多人游戏提示当前频道没有服务器”（FillChannel num 0 等级0、LoadRoomData num=0）(m20257, m25341)；让角色信息正确读取：等级约 201 而非 1、个人信息栏不再提示无法连接服务器 (m25346)；保持 Windows X86 平台可直接使用 (m16891)；禁查 1223566602 (m28023)；VM 内不再重试离线 version.dll（已终止）。


### 2026-12-28 03:40 服务端 msgid 100 handler 静态分析（方案1，进行中；用户 m30075/m30085）

- **用户指令**：「那就开始1，注意 需要及时返回与我确认关键点，如果用windows实机来跑会更快要尽快告诉我。」→ 方案1 = 静态分析服务端 msgid 100 handler（`0x57c5b0`）。
- **反汇编文件**：`/tmp/srv100.asm`（`0x57c5b0–0x57d541`，1291 行）、`/tmp/s57d740.asm`（`0x57d740–0x57f500`，2172 行）、`/tmp/s571530.asm`（652 行）。`work/evidence/offline_server_437.exe` 可用 capstone CS_MODE_32 直接反汇编（无壳）。
- **writer 原语**（确认）：`0x449360`=写1字节；`0x449380`=写 BE u16（htons）；`0x4493b0`=写 BE u32（htonl）；`0x449330`=读 BE u32；`0x4492d0`=读 u8；`0x449300`=读 u16。
- **0x57c5b0 流程**：解析 `[ebp+0xc]` → `[player+0x60]`=首个 u32 → `0x45b8a0(player+0x50, u32)` → `[player+0x1b4]=[0x7205d0]` → `0x5fa57a(0x34)`→`player+0x430` → `0x4671f0(player, player+0x60, &vec[ebp-0x1cd8])`；`[0x723740]==0` → `0x57d740(player,u32,u32,0,0,1),0x575840,0x57bb00,0x5762e0,0x57bd50` → `0x57d223`；`!=0` → vec 拷 0x24B 记录（≤100 条），记录[+0xc] 且 `0x4dfc00(记录[0])==1` → `player+0x7c=记录[0]`，`==5` → `*(player+0x430)=记录[0]`，`0x56bac0` → `0x57d740(...,count,arr,1),0x57bd50,0x57f500,0x585b40`,逐条 `0x583620`。
- **0x57d740 = 登入回包构造/发送**（writer=`0x44e2d0(0xc8000)`/`0x417610`）：`cmp dword ptr [player+0x58],0` 为 0 → 未登录错误路径（`word[ebp-0x6c]=1`, `[ebp-0x110]=0x6bd2d8` "the password is incorrect"）；非 0 → `0x4712c0(player,&vec)` 从 DB 取行，把 row+0x24..+0x4c 拷到 `player+0x508..+0x534`。序列化（0x57de94 起）：`u16 [ebp-0x6c]`；`byte 0x10`；16B `player+0x64`；`u32 player+0x60`；`u32 [ebp-0x80]`；`u16 word[player+0x50]`；`u32 [ebp+0x10]`；`u32 4`；`0x571530(writer, player+0x60, player)`；`u16 count`；count×0x24B 记录；`0x57e05b` 起继续写 word0/byte0/`0x448cd0(0)`/长度字节+`[ebp-0x110]` 字符串 → `0x473f30(player)` …（未读完）。
- **0x571530 = 子序列化器**：读 row（stride 0xe4，[ebp-0x30]）的 +0x1c/+0x20（字节）、+0x24..+0x7c（dword 拷到本地 -0x60..-0xb8）、+0x80（字符串，经 0x419310）；写 u16 0 后按本地顺序写字节 + `0x4493b0` 系列。
- **msgid 选择 0x57f3ae**：`0x496f80(word[player+0x74])`：`==2`→msgid `98(0x62)`；`==1`→`95(0x5f)`；否则→`100(0x64)`+`0x57d570(player, player+0x60)`。`0x496f80(w)`：`w==[0x720614]=0x190`→2，`w==[0x720674]=0x320`→1，其余 0（这两个全局在 0x496b75/0x496c41 初始化，伴随端口 0x2710 等）。最终 `0x4f4180(player, word[ebp-0x84], body=[ebp-0x178], len=[ebp-0x54], word player+0x50, 4, word player+0x50, 1, 1)` → `0x4a4460(player)`。
- **全 .text 统计**：503 处 `call 0x4f4180`；仅 1 处 `push` 常量 `0x5e89`（`0x50439e`）；无 `push 0x64` 常量（msgid 100 是变量传入）。
- **VM 数据库实测（`mysql -uroot -p123456`，--current-user powershell 单引号 SQL，字符串条件用 hex 字面量避免引号问题）**：`player.baseinfo` 列顺序 Uin,NickName,Gender,Country,License,Experience,SuperMoney,Money,WinNum,…；Uin10105 实际值：`NickName='U10105', Gender=1, Country=1, License=4, Experience=99999999, SuperMoney=80000, Money=75030`（其余基本 0）；`player.player`: VipFlag=263, NobleID=10105, NobleLevel=1, NoblePoint=20；`item` 里 Uin10105 共 **31** 条。**Windows dump 是 Experience=100924999 / SuperMoney=462776 / Money=266030 / item≈4852 / NoblePoint=70 → 两个库内容不同**（此前拿 VM 回包去比 Windows dump 的数值所以"找不到"，属误判）。
- **回包 818B 重新核对**（`work/evidence/v84_net_msg100.bin`）：`0000: 03 26 00 00 10 52 7e 60 40 63 59 59 77 41 62 32 27 3f 78 76 73`；`0010: … 00 00 27 79 00 74 00 0f 00 07 00`；`0020: 00 00 00 00 00 00 04 01 23 55 31 30 31 30 35 00`（`#U10105`@0x28）；`0030: … 49 01 00 00 00 04`；`0040: 05 f5 e0 ff 00 00 3a 98 00 00 27 2e 00 00 00 00` → **@0x40 = BE u32 99999999（=VM Experience）、@0x3f 前有 04（=License）、随后 15000/10030**。猜测：服务端**已**在 msg100 回包里下发 License/Experience；`0x57d740` 写入顺序逐字节对齐尝试（设 buffer 起点 B=2 时 key/uin/[ebp-0x80] 都对上，但 `u32 4` 处对不上）未完成，故**尚未最终确认**。
- 客户端侧：`game_plain.log` 全文搜 `99999999` 0 命中；`UpdateMoney` 仅 2 条均 `Exp:0, Lvl:1`。
- **待用户确认的关键点**：① 是否允许做一次可逆的 DB 改值对照实验（把 VM `baseinfo.Experience` 改成有辨识度的值，再重新登录看 818B 回包是否随之变化，然后改回）；② VM 库与 Windows dump 数据不同（31 件道具 vs 4852、exp 99999999 vs 100924999）是否预期；若希望"等级 201"可能需把 VM 库同步成 Windows dump 的数据；③ 目前看不需要 Windows 真机（无需注入 GameApp），如后续需要会先告知。

---

## 1. 目标与验收标准

**目标**：让 QQ飞车离线单机版在 Mac 的 Parallels Windows 11 ARM64 虚拟机（x64 仿真）里完整可玩，
同时不破坏 Windows x86 真机上原本可直接使用的离线版。

**离线的环境事实（不要再怀疑）**：
- 客户端 `GameApp.exe` + `Top-Kart.dll` + `Network.dll` 是官方原版（VM 与 Windows 同哈希）。
- 本地服务端 `点我启动服务器 别乱点.exe`（原版 3,267,584B sha E02A6591…）+ MySQL（`User.db`，角色 Uin 10105）。
- Windows 上能跑，是因为客户端目录里有 16.8MB 的离线补丁 `version.dll`（离线作者加壳/虚拟化的代理 DLL），
  **不是**因为服务端内容不同。

**验收（VM 里）**：
1. 登录 → 进大厅 → **创建房间 / 多人游戏不提示"对不起,当前频道没有服务器"**。
2. 角色信息正确：等级 201（雷霆车神，DB `License=4`）、个人信息栏不再"无法连接服务器"、魅力/荣誉/点券等正常。
3. 背包、个人资料、赛道/房间列表、进场开局等主要功能可用。
4. Windows 真机保持原样可直接使用。

**当前未解决的核心症状（VM，截至最后一次 v84 测试）**：
- 能登录进大厅（v79 起稳定存活，不再 Lua 崩溃），但点「创建房间」弹「对不起,当前频道没有服务器」。
- `FillChannel num 0 根据驾照等级没有可以打开的频道列表，等级0`、`LoadRoomData FAILED` ×多。
- 大厅右上角显示 `等级 1`；日志 `[jaafarshi][UpdateMoney] cmd_Update Exp:0, Lvl:1, 点券:0, 飞车币:0, 消费券:0, myinfo:nil`。
- `个人信息` 面板提示无法连接服务器。

---

## 2. 硬约束（违反过，别再来）

1. **禁止再追查 QQ 号 `1223566602`**。用户明确说过它只是占位，不要深究；已多次因此惹恼用户。
   客户端日志里的 `登陆Q号与LoginQ号不一致 登陆：10105, login:1223566602`、`Host 1223566602`、
   `UIN:1223566602` 一律忽略，不要写脚本去搜注册表/文件/数据库。（`work/scripts/_find_qq*.ps1` 不要再跑。）
2. **不要做"Windows 真机进程内"操作**。Windows 上 ACE 会拦注入/调试/读内存
   （`VirtualAllocEx` err=5、弹 ACE Center、GameApp 直接退出）。Windows 侧只做过/只能做**网络层代理抓包**。
3. **不要修改 Windows 源主机**；不要发布/上传任何样本、日志、截图。
4. **不要随手杀服务端/MySQL**。服务端启动要 ~90s 才监听 27015/27016；除非你明确要重启它，否则别动
   `点我启动服务器 别乱点.exe`（pid 会变）和 `mysqld`（pid 3172/3632 是常见值）。
5. **别在 VM 里跑无界的长搜索/长脚本**。`run_owen2.sh` 超时后计划任务 `agent_task_run` 还在 VM 里跑，
   必须手动 `prlctl exec "Windows 11" --current-user schtasks /end /tn agent_task_run` 结束（`&` 不要塞进一条 prlctl exec，会报 Invalid argument）。
6. **不要相信客户机里 CopyFromScreen 的截图**（`_gen_ui.py` 生成的截图是陈旧的缓存画面）。权威截图只用宿主机：
   `prlctl capture "Windows 11" --file /tmp/x.png`（3,834×1,918）。
7. 不要因为"想把日志打全"就随手 `LOG_ONLY_BUILD`/改编译选项：
   - `LOG_ONLY_BUILD` 会关掉所有"修复性"补丁（见 §5），v67(LOG_ONLY) 行为与 v79+ 不同。
   - 链接必须用 `work/tests/renderdiag_full.o`（`renderdiag.o` 是过期的 13KB 旧对象，会让客户端在 d3d9 崩）。
   - 必须 `-static` 链接 winpthread；不要 `-g`。
8. **用户已多次说"开始/继续"**，不需要再问"要我先做 X 吗"，直接推进；但改动前先备份 `work/tests/archhook.c`。
9. **不要再试图"让离线 version.dll 在这个 PD VM 里跑起来"**：2026-12-28 凌晨已完成专项调查并确认失败原因在无法绕过的保护壳内部（见 §4 末尾"离线 version.dll 专项调查结论"）。除非换环境或改用内核级/调试器级手段，否则不要再重复 plainver / vtrace / hook 试验。
10. **`version.dll.orig` 不能放在 `C:\Windows\Temp\` 下试验**：Defender 会拦（读取报 "contains a virus or potentially unwanted software"，LoadLibrary 报 err=225/1114）；放 `C:\Games\QQSpeed\vtest\`（排除目录）才可正常加载。

---

## 3. 环境与操作方式

### 3.1 目录
- 宿主机工作目录：`/Users/owen/Downloads/PJs/TXtrash`（下文相对路径都基于此）
- 脚本：`work/scripts/`；插桩源码与 DLL：`work/tests/`；证据/日志：`work/evidence/`（1000+ 文件）；导出包：`work/for_windows/`
- 交付给 Windows 侧的文档/文件在 `~/Downloads/QQ飞车*`：
  - `QQ飞车-Windows抓取-20261227-2/`（任务 A 的抓包，`session_A/conn_*.bin/.idx` 在 `session_A/` 顶层）
  - `QQ飞车-Windows抓取-20261227-3-P0C/`（P0-C：离线 `version.dll.orig` 静态分析）
  - `QQ飞车离线版-Windows侧回复-20261227-任务A完成.md`
  - `QQ飞车-Windows侧所需文件-20261227/version.dll.orig`（Windows 离线补丁副本，sha 82bb1933…）
  - `QQ飞车离线版-Mac侧给Windows侧的数据请求-20261227-2145.md`（我们写给 Windows 侧的 P0-A/B/C 请求）
  - 其他：`QQ飞车离线版-Mac侧给Windows侧的下一步任务与文件清单.md`、`QQ飞车-Windows抓取-20261227/`（第一次不完整抓包）

### 3.2 VM 内关键路径（Windows 11，用户名 owen）
- 客户端：`C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\`
  - 真实启动器是客户端根目录 `点这个 别乱点.exe`，不是 `服务器\bin\点我启动服务器 别乱点.exe`
  - 插桩 DLL 部署位置：`C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\libtcmalloc_minimal.dll`（替换原 302,408B 的那份）
  - 备份：`C:\Games\QQSpeed\backup\`：`libtcmalloc_minimal.dll.orig`、`version.dll.orig`、`server_437patch.exe`、`ACE-Base64.dll.real`、`ACE-Service64.exe.real`、`ace_removed/`
- 服务端：`C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe`、`Config\ASpeedConfig.yml`、`Logs\2026…_log.txt`
  - 服务端日志是 GBK。
- VM 日志（`C:\Windows\Temp\`）：
  - `archhook.log`（GBK，很大，几 MB～几十 MB）、`game_plain.log`（线程日志明文捕获，GBK）、`render.log`、`dbg.log`、`snap.log`
  - `s2c_dump.bin`（v83+ 才有：记录 `[u32 LE len][u32 LE tick_ms][bytes]`，每次 NET TASK 一条）
  - `netbuf_1..3.bin`、`net_msg100.bin`（818B，v84 起）、`net_msg28346.bin`、`inner_msg100.bin`、`expanded_msg100.bin`（`agent_dumps/` 是抓取暂存）
- 共享盘：`Y:\`=本工作目录、`Z:\`=Home、`X:\`=iCloud。SYSTEM 会话看不到映射盘，要用 UNC
  `\\Mac\Home\Downloads\PJs\TXtrash\...`。

### 3.3 宿主机执行 VM 命令
- 简单命令：`prlctl exec "Windows 11" --current-user cmd /c "..."`（带 `&` 的会 `PrlJob_GetResult: Invalid argument`，拆开跑）
- **跑 .ps1 脚本**：`bash work/scripts/run_owen2.sh <work/scripts/xxx.ps1> [timeout秒]`
  - 它把脚本包成计划任务 `agent_task_run`（owen，最高权限）执行，输出写到 `C:\Windows\Temp\agent_out.txt`、
    完成标记 `agent_done.txt`（偶发读不到/读到旧内容，重试即可）。
  - 如果上一次跑超时，先结束任务再跑（见 §2.5）。
- 宿主机截屏：`prlctl capture "Windows 11" --file /tmp/x.png && sips -Z 1500 /tmp/x.png --out work/evidence/x.png`
- 如果只是读 `C:\Windows\Temp` 大文件尾部：写个 PS 脚本用 `FileShare.ReadWrite` 打开，只拷尾部到 `work/evidence/`。
- 拉二进制：`prlctl exec "Windows 11" --current-user cmd /c copy C:\Windows\Temp\xxx "\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\"`

### 3.4 构建/部署 archhook（当前版本 v84）
- 源码：`work/tests/archhook.c`；当前是 **v84**（在 v83 基础上加 WRAPOVR，见 §5/§7）
- 备份：`archhook.c.bak_v83`、`archhook.c.bak_v80`、`archhook.c.bak_v79`、`archhook.c.bak_v78`、`archhook.c.bak_v66`(=`arch_bak66.c`)
- 构建：`WORK/scripts/build_archhook_v84.sh`（参考 v83/v80 脚本：MinGW-w64 `x86_64-w64-mingw32-g++`，obj_v8x，链接 `renderdiag_full.o` + 快照/日志对象 + `def` 导出表 + `-static`）。产物复制/改名成 `work/tests/archhook_new_v84.dll` 后用 `work/scripts/_v84_run.ps1` 部署（该脚本会：杀旧 GameApp/启动器、删旧日志、拷贝 DLL、启动服务器/客户端、用 `Edit id 1004="1"` 填密码并点击登录、轮询、把 `archhook/game_plain/render/dbg/snap/s2c_dump/srvlog` 拷成 `work/evidence/v84_*`。
  注意 `_v84_run.ps1` 里密码框是 `Edit 1004`（不是 1002）。
- 服务器当前是 437 补丁版（sha `6cf67167…`），`ASpeedConfig.yml` 已关 `tcpLimit.on`；原始 exe 在 `backup\server_437patch.exe`（原版也备份 `.orig`）。
- 运行签名/版本速查见 §10。

---

## 4. 当前状态（2026-12-28 00:55）

- **VM 当前应处于**：服务端 pid 1300（437 补丁 + tcpLimit 关）在跑；GameApp pid 6108 已登录（23:56:15）挂着 v84 archhook，日志在 `work/evidence/v84_*`。最新截图 `work/evidence/v84_screen.png` 显示已进大厅（多人游戏页，右上 等级 1、点券 0）。没有新崩溃。
- **v84 实验结论（失败/不可用）**：在 `archhook` 里把 `WrapChk`（`net+0x320630`）对 msgid 271/24251 强制返回 0 → `GameSockSend` 返回 0（失败，HRESULT 0x80004005），消息根本没发出去（`archhook.log` 有 `WRAPOVR #6 msgid=271 orig=1 forced=0` → `GSS-OUT #6 msgid=271 ret=0` → `RGS-OUT #6 msgid=271 ret=80004005`）。服务端 srvlog 里也没有 271/24251/28346。所以"强制不包裹"不是正确改法，**v85 应先回退 WRAPOVR**（以 `archhook.c.bak_v83` 为基线）。
- **VM 里离线版 `version.dll` 加载失败**（`_orig_run.ps1` 实验，用原版 DLL + 原版服务端 exe）：`version.dll` 被加载到 `0x7FFB9EAE0000` 后 DllMain 失败：
  `version.dll+0xbec568` 调 `NtRaiseHardError(status=0x50000018, np=4, mask=3, opt=0, p0='?', p1='version.dll')` → `LdrLoadDll` ret `c0000142` → `LoadLibraryW` err 1114；此前它 `NtOpenSection(\KnownDlls\ntdll.dll)`、`NtMapViewOfSection(base=0x25BF1240000)`、`NtUnmapViewOfSection`。详见 `work/evidence/vtrace2_custom_version_full.txt`（395 行）与 `archhook_hr.log`。
  另外登录器报过 ACE 错误 `(1-1811-0)`、以及"密码错误！你没带脑子吗？"。**注意**：之后 `_v84_run.ps1` 已把服务端 exe 恢复为 437 补丁版、DLL 换回 v84，当前 VM 不是离线 `version.dll` 状态。
- **日志现状（v84 能拿到的东西）**：`v84_archhook.log` 1,570,709B、`v84_game_plain.log` 356,167B、`v84_srvlog.bin` 仅 4,872B（服务端日志在 20:34 后变成了新的 `Logs\20261227203449_log.txt` 且 20:21 后不再写入 — 服务端日志轮转/缓冲问题要注意，抓 srvlog 前先看 `Logs` 目录最新文件与大小/时间）。
- **已拿到的解密数据**：`v84_net_msg100.bin`（818B，登录响应，内含 `#U10105`），`v84_expanded_msg100.bin`（317,329B，含 base64 文本、"的菜鸟司机"等），`v84_inner_msg100.bin`（16,164B）、`v84_net_msg28346.bin`（16,194B）仍是当前变换态（不是明文）。

### 离线 version.dll 专项调查结论（2026-12-28 01:25，**任务已按用户指示终止**）

用户指令（12-28 00:5x）："现在开始专注真实问题：VM 里离线版 version.dll 加载失败。……如果确认 version.dll 没有任何办法在 PD 虚拟机中跑起来，终止任务并更新 AGENTS.md。"

**结论：在 Parallels Win11 ARM64 VM（x64 仿真）里，用户态没有办法让离线 `version.dll`（16,822,272B，sha `82BB1933…`）的 DllMain 成功初始化。该路线终止。**

证据（全部在 `work/evidence/`）：
1. **无任何 hook 的最小复现**（`work/tests/plainver.c` → `work/tests/plainver.exe`）：只 `LoadLibraryExW("version.dll")` → 线程数从 4→3→1、CPU 冻结、`LoadLibraryExW` 永不返回；8 秒后系统窗口 `pid=6312 cls=#32770 title=[version.dll]`，子窗口 `Static=[?]`、`Button=[OK]`（pid 2180 的模块含 `xtajit64se.dll` 与 `version.dll` 26MB）。→ 不是我们的 MinHook/archhook 引起的，DllMain 自己弹硬错误。
2. **vtrace3 完整参数**（`work/evidence/vtrace3.out`，`vtrace3 --trap C:\Games\QQSpeed\vtest\version.dll`）：
   `NtRaiseHardError caller=version.dll+0xbec568 status=50000018 np=4 mask=3 opt=0`；params：`[0] UNICODE_STRING len=2 max=4 = "?" (buf 3f 00)`、`[1] "version.dll"`、`[2] 0x10`、`[3] 0xFFFFFFFF`；返回后 `LdrLoadDll ret=c0000142`、`LoadLibraryW err=1114`。`calls=353 faults=13`。
3. **硬错误之前 version.dll 只做了（API 级可见）**：`NtOpenSection(\KnownDlls\ntdll.dll)` → `NtMapViewOfSection`（size 0x443000，18 节，导出 2528 个；.text 里是 x64 syscall stub 如 `4c 8b d1 b8 37 00 00 00 f6 04 25 08 03 fe 7f 01 75 03 0f 05 c3 cd 2e c3`）→ 解析导出表 → `NtUnmapViewOfSection`（version.dll+0x14d241d）→ 3 次 `LdrGetDllHandle`（VCRUNTIME140 / api-ms-win-crt-runtime-l1-1-0 / api-ms-win-crt-heap-l1-1-0，loader 解析导入）→ `NtRaiseHardError`。**没有任何文件/注册表/网络/调试检测 API 调用**，可见的时间都花在受保护的 `.Ep` 代码内部 → 判定是壳内部的检测（极可能是 CPUID/虚拟机品牌类反 VM），不是缺文件/缺 DLL。
4. **环境指纹（`work/tests/cpuidprobe.exe` 结果）**：`ext max=80000008`；CPU brand = `"                          Virtual CPU @ 3.20GHz"`（典型虚机串）；hypervisor leaf 0x40000000 = `eax=7 ebx=0x340 ecx=0x340 edx=0`；`KUSER_SHARED_DATA` NativeArch=23、NtBuild=26300；尝试 `VirtualProtect` 改 KUSER 页失败（err=87）。注册表 `HKLM\HARDWARE\DESCRIPTION\System\CentralProcessor\0` 的 `ProcessorNameString="Apple Silicon"`、`Identifier="ARMv8 (64-bit) Family 8 Model 0 Revision 0"`；键下大量 `CP 40xx/58xx` REG_QWORD 是 x64 仿真环境的 CPUID 缓存值（由 xtajit 查询，不要误以为可改）。
5. **API 层 spoof 无效**：vtrace3 加 `--spoof --s0 --trap`（强制 IsWow64Process2 报 x64、NtMapViewOfSection 返回成功）结果完全相同（LoadLibraryW err=1114、同参数 NtRaiseHardError）→ 它不查这些 API，走的是 CPUID/内部路径，用户态无法拦截/伪造 CPUID。
6. **静态不可逆**：`.text/.rdata/.data/.pdata/.cTS` raw=0（运行时解包），`.Ep` 16MB 高熵（7.76）虚拟化代码（EP 0xA1C5A5 是 VM 入口 stub），无字符串线索（UTF-16 字符串 0 条，ASCII 关键词仅 5 条噪声）。要绕过只能在 `.Ep` 虚拟化代码里找失败分支并 patch，成本极高、成功率低，不值得继续。
7. **对照**：同样的 `version.dll` 在用户的真实 Windows x64 上可用（离线版本来就能跑）；VM 与 Windows 的 `Network.dll`/`Top-Kart.dll` 哈希相同；所以失败是 VM/仿真环境特有。12-26 的 `archhook_hr.log`/`archhook_hr2.log` 里 `LdrLoadDll version.dll -> st=0` 是已经换回 stock version.dll（83,576B）之后的运行，**不能**当作离线 version.dll 在 VM 加载成功过的证据。
8. 常用工具：`work/scripts/run_plainver.ps1`、`run_plainver2.ps1`、`run_vtrace3.ps1`、`run_vtrace3_spoof.ps1`、`/tmp/vmwrap.sh`（本地把 PS1 包成计划任务跑；`prlctl exec` 里别带 `&`）。

**因此**：VM 上"继续补协议/离线模拟"的路线（见 §6.3 的差异）是否重开由用户决定；当前没有在进行中的后台任务（`agent_task_run` 已结束；VM 里服务端 pid 1300 + GameApp pid 6108 + v84 仍挂着，未清理）。

---

## 5. 已完成的修复（历史，不要破坏，也别重做）

| 版本/项 | 问题 | 修复 |
|---|---|---|
| v48 | 大厅黑屏/无 UI（UI 图像 worker 线程以 `CREATE_SUSPENDED` 创建后从未 ResumeThread） | 注入 worker 里 `ResumeThread(manager+0x58)` |
| v54 | 大厅浮窗/按钮不显示（`CGUIImpl::OnMessage` 里 `[this+0x91]` 锁） | 在 `CGUIImpl::OnMessage` hook 中解锁该标志 |
| 服务端限流 | 反复重连触发 `IP 127.0.0.1 指定时间1000毫秒内超过限制次数：3 次` 并加防火墙规则 `Speed127.0.0.1` | `服务器\bin\Config\ASpeedConfig.yml` 里 `tcpLimit.on` 1→0；删 `Speed*` 防火墙规则；重启服务端。（原始备份 `.bak-tcplimit`） |
| v62/v63 + 服务端 437 补丁 | 背包提示"正在为您更新背包数据，请稍后重试"：客户端 `player+0x1431e0` 标志需等 msgid 437 响应；437 被 Network.dll builder 包成 `CNotifyEncryptedMsgPara(0x6EBA)`，离线服务端没有 0x6EBA 处理器 | ① archhook 在编码器入口 `net+0x2ed140` hook，把内层 437 改写为明文 437（`my_Enc437_C`）；② 服务端 `work/scripts/patch_srv_437.py`：代码洞 VA `0x661d6a` 写 85 字节 stub，分发器 `0x4f11c0` slot38（VA `0x4f38b8`）原指 `0x4f35b4` 改为指向 `0x661d6a`，构造 `[BE u16 total=8][BE u32 uin=player+0x50][BE u16 count=0]`，再由 `0x4f4180(player,0x1b5,…)` 发包。补丁后 exe sha `6cf67167…`，备份 `.bak-437`。**实测背包可打开** |
| v64 | archhook `UiGate` 里 `seen[2048]` 越界/崩溃 | 加边界检查并去重 |
| v68 | `LOG_ONLY_BUILD` 开关（关闭所有修复性修改：msgid130 跳过、INJECT、FORCE flag4cf20/flag3951c8、Enc437_C 透传、req 重定向等；`AH_REDIRECT_ENABLED 0`） | 仅用于抓日志；**不是修复版本** |
| v79 | v78 在进大厅后 Lua 崩（`RecommandMenu` 为 nil / `attempt to call a nil value`，崩溃在 ucrtbase `abort`→`0xc0000409`）：`CreateOtherModule` 执行时另一线程仍在异步加载 Lua 包，导致 Lua 状态不一致 | `my_CreateOther` 中等待 Lua 加载稳定（`g_lua_load_calls` 静默 1.5s，最多 3s，日志 `CREATEOTHER WAIT-DONE`）；v79 起进大厅后稳定不掉线 |
| v80 | 排查 `myinfo:nil` 误判 | 加 `my_GetMyInfo` 钩 `tk+0xdd3b50` 记录 `net/netvt/fn148/rva/g2/g2vt/ret`（最终证明这条日志是 `cmd_Update` 的**入参 R0** 为 nil，不是 `GetMyInfo` 失败，见 §6.3） |
| v83 | 抓全量 S2C/日志 | `my_NetTask` 写 `s2c_dump.bin`（`[len][tick][data]`）；`NET TASK`/`NET DELIVER` 日志阈值放宽到 n<=400 |
| v84 | 试图让 271/24251 不包裹（错误方向） | `WRAPOVR` 强制 `WrapChk→0` → **GSS 失败，消息发不出，已证伪**（应回退） |

`LOG_ONLY_BUILD` 与非 LOG_ONLY 的差异（v67/v79 都由此不同）：见 `work/tests/archhook.c` 里所有 `#ifndef LOG_ONLY_BUILD`（`my_NetDeliver`、`my_NetExpand` 的 FORCE flag4cf20=1 / 清 bit3、`my_ReqGameSrv` 的 FORCE `[self+0x3951c8]=1`、`my_WrapChk`、`my_Enc437_C`、`lobby_patch_buf` 注入、req 重定向等）。

---

## 6. 关键发现（按主题；每条都有证据文件）

### 6.1 服务端 / 数据库
- 服务端是**同一个 exe**（Windows 与 VM 都用 `点我启动服务器 别乱点.exe`，原版 sha `E02A6591…`；不存在 `offline_server.exe`）。
- 数据在 MySQL `User.db`（Windows 上导出的 `QQ飞车-Windows抓取-20261227-2/dump_player_user.sql`、`mysql_summary.txt`）：
  - `player.baseinfo` Uin 10105：`NickName='U10105'`, `Gender=1`, `Country=1`, **`License=4`**, **`Experience=100924999`**, `SuperMoney=462776`, `Money=266030`；
  - `player.player` 10105：`VipFlag=263, NobleID=10105, NobleLevel=1, NoblePoint=70`；`item` 约 4852 条（Uin 10105）；`itemallnew` 103849 条；`user` 账号 `1/1`；`1223566602` 在 dump 中出现 0 次（不要追）。
  - Windows 上显示等级 **201**（雷霆车神），VM 显示 **1** → 说明 VM 客户端没拿到/没应用角色信息，不是 DB 缺数据。
- 服务端是"离线模拟器"，很多包有专门 handler；但 **`0x6EBA` (28346) 在分发器 `0x4f11c0` 的 switch 中不存在，落 default（只记日志不处理）**。
- 服务端收包链：`0x5ccdf0..0x5cd0be`（TCP 4 字节大端长度前缀拆包循环，0x2000 缓冲）→ `0x4f4410`（长度<0x12 丢弃；`头长=0x12+byte[buf+0x11]`；剩余<0x10 丢弃；`msgid=ntohs(word[dec])`、`flags=ntohs(word[dec+0xe])`；`[0x723738]==1 && msgid!=0x99` 时打 `[OnRecvFromClient]` 日志，调 `0x52d430`；再 `call 0x4f11c0(player,msgid,body,flags)`）→ `0x4f11c0` 巨型 switch（多个跳转表）。
- 服务端存在 **ConnID 错记 bug**（Windows/VM 都有）：`0x4f44f2..0x4f4543` 把新连接记到旧 ConnID（`0x5c6ed0` 按 player+0x5c 查，找到旧 player 后覆盖其 `+0x54`），所以 Windows 日志里新连接的 20002/100 记在 ConnID9 下。**不影响主流程分析**。
- 服务端 `0x4a4460` / `0x4a4840` 附近有 `push 0x6eba; call 0x4f4180`，是服务端 → 客户端方向发 0x6EBA（不是收包解包）。

### 6.2 登录 / 大厅流程（VM 已通的部分）
- 启动链路：`点这个 别乱点.exe`（登录器，账号密码对话框，Edit 1004 = 密码，Edit 1002 在 `_login_probe` 输出里是空字段；`_v7x/_v8x_run.ps1` 用 `Edit 1004="1"` 点登录）→ `GameApp.exe`。
  - `_login_probe.ps1`/`_login_fix.ps1`：两个 Edit 都填 `"1"` 时登录器仍回"密码错误！你没带脑子吗？"（=原版 + 原服务端 exe 的实验）；**切回 437 补丁服务端 + v8x DLL 后，仅填 1004="1" 即可正常登录**。
- VM 客户端（v79/v83 日志 `game_plain.log`）主流程：`LoginGame` → `LoginGameServer IDC[1] ServerID[110]` → `收到 CResponseLoginPara(100) logintype=0` → `ProcessLogin Begin` → `SetChannel 1 1` → `ProcessLogin End` → `[SC]脚本层调用LoginGame() nLoginType=2` → `startmenu.Init LoginGame(logintype=2)` → 第二次 `收到 CResponseLoginPara(100)` → `ProcessLogin Begin` → `SetChannel 1 4` → `ProcessLogin End`。
  - 返回头里 `Flag`（0x2ca87d）=0 时客户端会延迟 30s 再建主连接（Windows 也有 30s 现象）。v84 的 srvlog 只有 4.8KB，未细看。
- Hook 名/ID 速查（客户端 `Network.dll` base `0x180000000`，`Top-Kart.dll` base `0x180000000`）：
  - `RequestGameServer` `net+0x3e4de0`：`if gamesocket==1 && byte[this+0x3951c8]==0 → return 1`（不发包）。
  - `GameSockSend` `net+0x3b5d10`；builder `0x1802f3720`（结构化消息走 wrap 检查 `net+0x320630`，wrap map `0x1805b79f8`）；编码器 `net+0x2ed140`。
  - `NetDispatch` `net+0x1f73c0`；`NetDeliver` `net+0x3aed00`；`NetExpand` `net+0x331710`；`NetDecode` `net+0x3523c0`（flag4cf20：wire 0xbe→1、0xbd→0，`self+0x2f6231`）。
  - `CGameSocket::OnMyReceive` `net+0x3b4700`；`my_TkRecv` `tk+0x73e210`；`TkMsg100` `tk+0x751140`；`Tk437` `tk+0x759250`；`CGameMain::Msg` `tk+0x4a8060`；`CTopKart::OnMessage` `tk+0x11e1f20`；`CWndProcManager::OnMessage` `tk+0x4b0af0`；
  - `CreateOtherModule` `tk+0x497120`；`MaybeOpenStartMenu` `tk+0x1365b80`（被 CGameMain 覆盖正常）；`GotoUIScreen` `tk+0x12b0968`；Lua 加载 `LuaBufLoad tk+0xdbcec0`、`LuaDoFile tk+0xdbd540`、`LuaLoad tk+0x188ea70`；`luaD_throw tk+0x1895fe0`；`GetMyInfo` 入口 `tk+0xdd3b50`（Lua 注册于 `0x180ded5de`，实现 `0x180dd3b50`；`0x180dd4635` 是 nil 分支）。
  - 服务端 `0x4f4180` 组包（14B头+body；arg9!=0 走加密 `0x565ac0`）；分发器 `0x4f11c0`。
- `myinfo:nil` **不是** `GetMyInfo` 失败：`uicmd.luc` 的 `cmd_Update(R0)` 是 `myinfo = myinfo or GetMyInfo()`；日志行 `cmd_Update Exp:..., myinfo:` 打印的是参数 `R0`（调用方没传参所以 nil），后面打印的 Exp/Lvl 来自 `R1.playerdbinfo`；GetMyInfo 返回 2 个值（table + number）。`GetMyInfo` 的 `[net.vt+0x148]` = `net+0xc0cb880`（`lea rax,[rcx+0x7d110]; ret`，恒非空）；`[0x18216b2f0]` 指向 `CMsgDataCache`（vtable RTTI `.?AV?$CComObject@VCMsgDataCache@@@ATL@@`，`0x7FFB98EFD398`）。所以不要再往"myinfo nil / GetMyInfo 失败"上追。
- 频道/房间：`uiroot.luc` 里 `if UIGlobal._lastloginresult == 0 then Win_ShowMsgBox("对不起,当前频道没有服务器"); return end`；`UIGlobal._lastloginresult` 初始化为 1，无 Lua 写点，`OnResponseLogin2` 不在 Lua。`FillChannel`、`根据驾照等级`、`LoadRoomData` 都不在磁盘 `.luc`（来自保护/虚拟化的 Top-Kart 运行时）。
- `FillChannel` 日志：`[jaafarshi] 房间信息异常跟进 FillChannel num 0 根据驾照等级没有可以打开的频道列表，等级0`，然后 `LoadRoomData FAILED _UIID_=0..7`（×2 轮）。

### 6.3 Windows 正常 vs VM 差异（协议层，**当前主战场**）
证据：`~/Downloads/QQ飞车-Windows抓取-20261227-2/session_A/`（`conn_001..008_C2S/S2C.bin/.idx`、`connections.log`、`server_log_20261227172914_log.txt`、`timeline.txt`、`capture_summary.json`、`README_抓取说明.md`）与 `work/evidence/v7x/v8x_*`、`work/evidence/srvlog_v79.bin` 等。

**抓包文件格式（已验证）**：
- `conn_XXX_C2S.bin/.idx`：`.bin` = 重复记录 `[u8 magic=0x37,0xcc,0xda,0x41][u32 LE rec_len][u32 BE rec_len][payload rec_len]`；`.idx` 是文本行 `<epoch秒> <rec_len> <offset_in_bin>`（`offset = 16 + 之前 rec_len 之和`）。
- `conn_XXX_S2C.bin/.idx`：`.bin` = 重复记录 `[u32 rec_len][payload rec_len]`（无 0x37ccda41 magic）；同样 `.idx` 文本。
- 共 8 条 TCP 连接（`connections.log`，17:37:24.693–17:41:03）：
  - conn1 58844：启动器登录，单帧 58B。
  - **conn2 58848（第二连接/辅助连接）**：首帧 251B（`52 c9 ff ff 00 00 00 01 00 00 27 79 01 01 31…`，msg90），服务端回一帧 1154B；之后客户端持续发 **`0074` 明文帧**，直到 17:44:32。这是 Windows 独有的关键差异。
  - conn3 58850：**登录主连接**（42 帧 C2S 4,078B；S2C 196 帧 1,042,368B），17:37:26.108–37.961。
  - conn4 55095：`52 c9 …` 67B（msg20002，被服务端错记到 ConnID9）。
  - conn5 55100：`52 c9 …` 355B；conn6 51163：108 帧 C2S 11,668B / S2C 341 帧 1,029,576B（大厅主连接，17:38:08.36–17:40:33）；conn7 59567：371B；conn8 59590：172 帧 C2S 20,465B / S2C 405 帧 1,223,846B（房间主连接，17:41:03）。
- **`52 c9` 帧**（主连接常见）：wire = `[BE32 N 整帧长][52 c9][u16: msg100 用 ff ff，普通帧 Windows 用 00 09、VM 用 00 00][BE32 seq][00 00][27 79 (uin 10105)][01][00/01]…`（加密 payload，seq 从 2 起递增；msg100 的第二个标志位为 01）。
- **`0074` 明文帧**（conn2 用；VM 从不发）：`[BE32 N][00 74][u16 00 00][u32 ff ff ff ff][u16 00 00][u16 27 79][u16 00 00][u16 msgid][u16 00 00][u32 ff ff ff ff][u16 00 01][u16 029a][u16 029a]` + body（**body 从偏移 32 开始**，`BodyLen = N - 32`，body 首 2 字节大端 = 内层长度）；**body 是明文**。
  - Windows conn2 帧例：271（body 10B `00 0a 00 00 27 79 08 f8 69 78`）、112（`00 0a 00 00 27 79 08 f8 fe 94`，约每 11s 一次心跳）、24251（body 含 `Co.Beta97_Battle_Pass_TaskInfo`、`Co.Beta83_ClientVerify`、`Co.DaZaoWorkshop_OpenMainDlg` 等 UI/上报字符串）、103（GBK "版本一起玩"）、99…
  - 从 conn2 的 94 帧里能读出的 msgid 分布：271/24251/112 为主（还有 103、99）。
- **关键结论（01:25 修正）**：Windows 的 271/24251/112 等有**两份**同时发出：
  1. conn2 上的 `0074` **明文**帧 —— 这才是服务端真正处理/记日志的来源（服务器日志把 ConnID 记成 9 是 player+0x5c 错记；时间与 conn2 帧完全对齐：271@17:37:30.244、24251×9@30.392..31.420，BodyLen 与 conn2 帧 body 长度（N-32）逐一相等：60,52,60,59,79,76,69,79,61）。
  2. 主连接 conn3 上同时还有 `0x6EBA`(28346) 帧（与 conn2 同一毫秒左右发出，如 conn3 #8=74B@30.244 → 日志 28346 BodyLen 26@30.276；Windows 共 10 条 28346，BodyLen=26,110,92,97,93,110,103,102,101,101）。
  - **服务端并没有解包 28346**：ConnID9 的 54 行 = conn3 的 42 条（含 10 条 28346）+ conn2 明文 10 条（271×1、24251×9）+ 末尾错记 2 条（20002/100）；若服务端真解包 28346，内层行应出现约 20 次而非 10 次。`0x6EBA` 在 `0x4f11c0` 没有 handler（落 default）→ conn3 的 28346 是"无效果伴生帧"。
- **VM 只有第 2 份**：v79/v83/v84 的 VM 客户端发出 28346 帧（271→34B；24251→106B；112→122/106B 等），**但 conn2 上除首帧 msg90 之外一帧都没有**（v79/v83 服务端日志 ConnID118 只有 msg90；全日志没有任何 271/24251/112 行）→ 服务端从未收到/处理 271/24251/112 → 缺数据。
  - Windows 28346 外层长度与 VM 也不同（271: 26 vs 34；24251: 110 vs 106 等）→ 两侧包裹内容不同（来源未查明，不影响"服务端不解 28346"的结论）。
- **服务端回的 C2S/S2C 序列对照（Windows conn3，42 帧 C2S vs 54 行日志 = 42 + conn2 的 10 条内层 + 2 条错记）**：
  - C2S（conn3 wire 42 帧，按 seq 2..35,37..44）：100(387), 538(266), 24028(74), 24201(58), 163(58), 152(58), 13710(58), → 28346(74), 944(58), → 28346(154), 28346(138), 28346(146), 24028(74), 24215(58), 24265(58), 24029(58), 1401(66), → 28346(138), 28346(154), 28346(146), 348(74), 24851(58), 24851(58), 348(74), 10929(58), 24028(82), 177(210), 452(58), 145(58), 135(58), 28346(146), 28346(146), 28346(146), 24028(74), 187(66), 145(66), 135(58), 363(58), 373(66), 24721(58), 151(58), 101(67)。
  - **VM v83/v84 实际 RGS 序列**（v83 日志）：24028,24028,24201,163,13710,**271→28346**,944,**24251→28346**,24028,363,373,24721,151,24251(gs=0 未发),20042×5(未发),11452(未发),24028,24028,24201,10501,362,24028,177,452,10510,**112×3→28346**。缺 538、152、24215、24265、24029、1401、348、24851、10929、187、145、135、以及后面的 101 等；271/24251/112 被包裹成 28346 发往主连接（服务端不处理），并且没有在 conn2 上发明文 0074 帧。
  - **Windows S2C（conn3，196 帧，1,042,368B）** 尺寸序列（部分）：`1274,16226,5066,58,5066,5066,58×10,5066,5066,58,…`（含 6002×28, 5058×24, 14338×17, 21714×5, 31874, 29290, 23130, 22962, 22218 等大帧）；时间线：前 144 帧在 msg100 后 +0.018~+0.132s 内到达，之后静默到 +3.999s（正好在 C2S 538 @+3.969 之后）服务端才回 130(0x82)，接着 1450/82/66/6018/6002×28…。
  - **VM v83 S2C（s2c_dump.bin，81 帧 210,218B）** 尺寸：`850,16226,834,58,58,58,58,58,850,16226,834,58×10,834,82,66,170,58,362,162,794,58,2578,578,14714,642,194,258,2202,106,506,634,74,690,818,90,22218,23130,22962,946,7898,386,794,22962,58,586,186,90,802,1114,5994,242,90,58,914,82,154,130,482,538,186,1010,130,74,31874,58,58,130,130,130,58,74,130`；帧头 `00 74 XX YY ff ff` 的 XXYY 每帧不同（`014d`×65、`013f`×8、`0000`×5、`0071`×3）。**v79 与 v83 的 VM S2C 又不一样**（v79 首帧 29650 vs v83 850 vs Windows 1274）→ VM 每次运行 S2C 都不稳定。
  - VM 收到的业务协议 ID（v83 日志）：`100 529 130×5 100 529 130×10 131 130 316 948 596 760 701 11358 800 822 25066 20133 13722 314 347 680 952 20069 20145 24076 24639 21032×9 24811 24009 24456 24061 549 862 24767 24379 228 557 13706 25005 575 20100 1217 527 527 527 24201 10501 527`。
- 抓包元数据：`capture_summary.json` 有每个 conn 的 C2S/S2C 字节数/记录数/时间范围；`proxy_loopback_proxy_full.py`（187 行）只写 pcap/log，`conn_*.bin/.idx` 是另一版未包含在交付中的代理写出来的（不用去找脚本，格式已逆向，见上）。

### 6.4 离线版 `version.dll`（Windows 离线补丁）
- 文件：`~/Downloads/QQ飞车-Windows侧所需文件-20261227/version.dll.orig`（16,822,272B，sha256 `82bb1933…`；VM 备份在 `C:\Games\QQSpeed\backup\version.dll.orig`）。VM 当前用的是系统原版 `version.dll`（83,576B，sha `707d7f46…`）。
- PE：x64，9 节，`ImageBase 0x180000000`，`EntryPoint RVA 0xA1C5A5`（在 `.Ep`）；`.text/.rdata/.data/.pdata/.cTS` 的 raw size 均为 0（运行时解包/内存中）；`.cTS` 虚拟 0x9ed7e9（~10MB），`.Ep` 虚拟 0x100a500 且 raw 0x100a600（~16MB，入口壳）；`.Oc&`(va 0x9f8000)、`.rsrc`、`.reloc` 有 raw。
- 导入 6 个：KERNEL32!VirtualProtect、MSVCP140 ?_Xlength_error、WS2_32 #15、VCRUNTIME140 _CxxThrowException、api-ms-win-crt-runtime _configure_narrow_argv、api-ms-win-crt-heap _callnewh。导出 17 个标准 version API（GetFileVersionInfoA 等，RVA 0x44C0..0x4520 每 6 字节 `jmp qword [rip+x]`）。
- **静态直接反编译出源码不可能**（壳 + 虚拟化）；P0-C 文档 `QQ飞车-Windows抓取-20261227-3-P0C/README.md` 有静态摘要；不要重复静态分析。
- **VM 加载失败事实**（见 §4）：`NtRaiseHardError(0x50000018, np=4, mask=3, p0='?', p1='version.dll')`，`LdrLoadDll` 返回 `c0000142`。失败原因未定位（反虚拟机？x64 仿真下缺导出/行为不同？）。VM 里没有 ACE，是唯一可继续动态排查 `version.dll` 的地方。
- Windows 侧：ACE 拦截注入/调试 → 无法在 Windows 上 dump/hook；只能网络抓包、或跑我们给的小工具（未尝试）。

### 6.5 客户端其它已知事（别重查）
- `work/tests/archhook.c` 的 `my_GetMyInfo` 钩子、`s2c_dump.bin`、`net_msg100.bin`/`net_msg28346.bin`/`inner_msg100.bin`/`expanded_msg100.bin` 导出（`my_NetDispatch`/`my_InnerDispatch`/`my_NetExpand`）都是现成的。
- VM 客户端崩溃历史：`ucrtbase 0xc0000409 @0x161b7c`（= Lua `luaD_throw` errcode 2 无 errorJmp 时 `abort()`→`__fastfail(7)`）。v79 的静默等待修掉了"RecommandMenu nil / attempt to call a nil value"（根因：`CreateOtherModule` 与 Lua 异步加载竞态）。若再现，先看 `v8x_archhook.log` 的 `LUATHROW`/`LUASTK`。
- 服务端日志轮转：`服务器\bin\Logs\` 最新可能是个 100B 的新文件（如 `20261227203449_log.txt`），旧文件是 `20261227152153_log.txt`；抓 `srvlog` 脚本要取"最新且有内容"的文件并注意 GBK 解码。
- VM 截图 `prlctl capture` 权威；旧 `prlctl capture` 输出在 `/tmp`，需要时重拍。
- 已知 VM 的 `Network.dll` sha256 `0ae482ce…`、`Top-Kart.dll` `82bdcee7…` 与 Windows 相同 → 差异只能来自 `version.dll`、服务端 exe 补丁、或运行时状态/时序。

---

## 7. 已证伪 / 死胡同（不要再做）

- ❌ 追查 `1223566602`（用户已多次制止）。
- ❌ 在 Windows 真机上注入/调试/dump（ACE 拦）。
- ❌ "myinfo:nil 说明 GetMyInfo 返回 nil" → 误读（见 §6.2）。
- ❌ 用 `myinfo:nil`、`Exp:0 Lvl:1` 判断是 GetMyInfo 失败；GetMyInfo 正常返回。
- ❌ 靠改 `TopKart+0x2402da0` 模式串（"Regist"/"entry"）或 5 分钟超时/RTG 切换/UI flags bit7 解决大厅（这些是 v24 黑屏时代的旧方向，已被 v48/v54/v79 取代）。
- ❌ 直接搜 `mov reg,0x21a`（538）当 msgid：Top-Kart 里 106 处命中都是日志行号/`mov eax,0x21a; ret` getter thunk（`0x177f5a8` 等），不是发送点。
- ❌ 在服务端找 0x6EBA 收包处理器：`0x6EBA` 在 `0x4f11c0` 的 switch 中不存在，只有 default；`0x4a4460/0x4a4840` 的 `push 0x6eba` 是服务端发包。Windows 日志里的内层 271/24251 行其实来自 conn2 的 0074 明文帧（见 §6.3 修正），不是服务端解包 28346。
- ❌ 强行让 `WrapChk` 对 271/24251 返回 0（v84）：`GameSockSend` 返回 0，消息发不出去（GSS-OUT ret=0，RGS-OUT ret=80004005）。
- ❌ 把 538 当成服务端未处理/未实现：服务端日志里 Windows 有 538(218) 记录；问题是 VM 客户端没发 538。
- ❌ `LOG_ONLY_BUILD` 当作等同于修复版：它会关闭所有修复性 patch。
- ❌ 用 `work/tests/renderdiag.o`（旧 13010B）链接 archhook：会在 d3d9 崩；必须 `renderdiag_full.o`。
- ❌ 直接看 `work/context.md` 前半部分当现状（v24 旧结论）。
- ❌ 在 VM 中用 CopyFromScreen 截图当证据（缓存）。
- ❌ 在 `prlctl exec` 的单条 cmd 里用 `&` 串联命令。

---

## 8. 关键文件索引

- 本文件：`AGENTS.md`（最新事实）
- 历史：`Mac-PD-实机测试交接文档.md`（环境/路径/早期原理）、`work/context.md`（前半过时）
- 抓包（Windows）：`~/Downloads/QQ飞车-Windows抓取-20261227-2/session_A/`（`conn_*.bin/.idx`、`connections.log`、`server_log_*.txt`、`timeline.txt`、`capture_summary.json`、`README_抓取说明.md`）、`session_A_incomplete_port_redirect/`
- 离线补丁静态报告：`~/Downloads/QQ飞车-Windows抓取-20261227-3-P0C/`（README.md、version.dll.static/exports/strings/entry_tls、windows_client_files.txt）
- 我们给 Windows 侧的数据请求：`~/Downloads/QQ飞车离线版-Mac侧给Windows侧的数据请求-20261227-2145.md`
- 当前插桩源码/产物：`work/tests/archhook.c`（v84）、`work/tests/archhook.c.bak_v83`（回退基线）、`work/tests/archhook_new_v8{0,3,4}.dll`、`work/tests/renderdiag_full.o`、`work/tests/archhook_full.def`
- 构建脚本：`work/scripts/build_archhook_v77..v84.sh`；部署/运行：`work/scripts/_v79..v84_run.ps1`、`work/scripts/_orig_run.ps1`、`work/scripts/_login_fix.ps1`、`work/scripts/_login_probe.ps1`、`work/scripts/_gen_ui.py`（生成鼠标/键盘/截屏 PS 脚本）
- 服务端补丁：`work/scripts/patch_srv_437.py`、`work/scripts/_fix_tcplimit_off.ps1`
- 最近日志（VM）：`work/evidence/v84_{archhook,game_plain,render,dbg,snap}.log`、`v84_srvlog.bin`、`v84_s2c_dump.bin`、`v84_net_msg100.bin`、`v84_net_msg28346.bin`、`v84_inner_msg100.bin`、`v84_expanded_msg100.bin`、`v83_archhook.log`、`v83_s2c_dump.bin`、`srvlog_v79.bin`/`srvlog_v79_latest.bin`、`v79b_game_plain.log`、`v67_full`/`srvlog_v67_full.txt`
- Windows 侧对照证据：`work/evidence/vtrace2_custom_version_full.txt`（离线 version.dll 加载 trace）、`archhook_hr.log`
- 交付包给 Windows：`work/for_windows/`、`~/Downloads/QQ飞车-Windows侧所需文件-20261227/`
- DB 导出：`~/Downloads/QQ飞车-Windows抓取-20261227-2/dump_player_user.sql`、`mysql_summary.txt`

---

## 9. 下一步（按优先级，给接手 Agent）

**2026-12-28 01:25 更新：用户指定的"version.dll 专项"已按指令终止（结论见 §4）。以下旧条目保留作背景；除非用户要求，不要自动重开。**

1. **回退 v84 的 WRAPOVR**：以 `work/tests/archhook.c.bak_v83` 为基线做 v85。
2. ~~在 VM 里定位/绕过离线 `version.dll` 的 DllMain 失败~~ —— **已终止（见 §4 专项结论）；不要再重复。** 如果用户将来换了非 VM 的 ARM64 设备或真实 x64 Windows，可以再把 `version.dll.orig` 放回 `Releasephysx27_64\version.dll` 试（Windows 真机原本就能用）；在 PD VM 里不要再试 plainver/vtrace。
3. **若路线 2 短期走不通，再考虑协议层补齐**（在 archhook 中做）：
   - 目标：让 VM 客户端像 Windows 一样在 **conn2** 上发 `0074` 明文帧（271/24251/112/103/99…），并让服务端能处理主连接的 28346（或不再发 28346）。
   - 已知（01:25 修正）：服务端**不解** 28346（`0x6EBA` 无 handler，落 default）；Windows 日志里的内层 271/24251 行来自 **conn2 的 0074 明文帧**（时间/条数/BodyLen 三者与 conn2 记录完全对齐，见 §6.3）。所以待解问题是：VM 为什么不在 conn2 上发 0074 明文帧（271/24251/112/103/99…），以及 Windows 上是谁发的（很可能是离线 `version.dll` 的效果——它 hook 了发送路径把内层消息再以 0074 明文发到 conn2；VM 加载不了它所以没有这一步）。若要做，可在 archhook 里模仿：把 `GameSockSend`/`WrapChk` 拦到的 271/24251/112 消息**额外**以 0074 帧发到 conn2 那个 socket 上（不要阻断原来的 28346 发送，v84 已证伪）。
   - 另一个方向：对照 Windows `session_A/conn_003_C2S` 第 1 帧（387B）与 VM 登录帧（371B）的差异（差 16B，可能是"版本/渠道/服务器列表"之类字段），以及 S2C 首帧 1274 vs VM 850 的差异——客户端在登录前被 `version.dll` 注入了不同参数的可能性需要验证（没有 version.dll 时无从复现，所以还是路线 2 优先）。
4. **每次改动后**：部署 → 跑 `_v8x_run.ps1` → 拷 `work/evidence/v8x_*` → 对照 `srvlog`（GBK）看 MsgID 是否出现 Windows 的 42 帧集合 → 截图确认大厅/创建房间/个人信息。

### 2026-12-28 03:07 v85 完成并验证：conn2 0074 明文镜像帧生效（**当前最新状态**）

- **源码/构建**：`work/tests/archhook.c`（当前 = v85，基线 `archhook.c.bak_v83`，v84 备份为 `archhook.c.bak_v84`）；构建 `work/scripts/build_archhook_v85.sh` → `work/tests/archhook_new_v85.dll`（524,382B，sha256 `1b9db0f4c182ebf4f2bf61f22e3974c44cae3391410625a598e0f12ccd44ace6`）。
- **v85 做了什么**：从 Windows 抓包 `session_A/conn_002_C2S.bin` 提取 93 条 `0074` 明文帧（msgid 271×4 / 24251×54 / 112×34 / 103×1，共 7441B）保存为 `work/tests/win0074.bin`（记录格式 `[u16 LE msgid][u16 LE len][payload]`，sha256 `f1b982b0…67ac8`），部署到 VM `C:\Games\QQSpeed\vtest\win0074.bin`。archhook 里：`my_NetRawSend` 捕获 len=251 的 msg90 帧所在 socket 作为 conn2 的 self（日志 `CONN2 SELF captured self=...`）；`my_WrapChk` 在真 WrapChk 返回非 0 且 msgid∈{271,24251,112} 时调用 `w74_on_msg()`：按 `win0074.bin` 顺序（游标前向匹配同 msgid）取出 Windows 原帧，用 `o_NetRawSend(conn2_self, 帧, len, 0)` 补发到 conn2，**不影响原有 28346 包裹发送**。日志标签 `W74 loaded n=93`、`W74SEND #n msgid=.. idx=.. len=.. ret=..`、`W74 EXHAUSTED msgid=.. cursor=..`。
- **运行**：`bash work/scripts/run_owen2.sh work/scripts/_v85_run.ps1 320`（注意：run_owen2.sh 有时因 SYSTEM 无法从 UNC 读 wrapped 脚本而静默返回旧输出，用 `/tmp/vmwrap.sh` 更可靠）。日志副本：`work/evidence/v85_*`、`v85b_*`（v85b = 点击创建房间/确定之后抓的）。

**结果（已核实，v85 有效）**
1. 补发的 3 种帧全部被服务端收到并正常解析（BodyFlag:0、Ver:29696、Uin:10105、BodyLen=帧长−32，与 Windows 一致）：
   - `02:57:01.838 MsgID:271 BodyLen:10`、`02:57:03.868 MsgID:24251 BodyLen:60`、`02:57:43.980 MsgID:112 BodyLen:10`（原 28346 帧仍同刻发出，如 28346(34)/(97)/(77)）。
   - 服务端随后对客户端有响应：VM 客户端日志收到 `协议ID=24251`、`协议ID=271`、`协议ID=25206 ×5`、`协议ID=28412`、`协议ID=421` 等（见 `v85b_game_plain.log` 4579-4620 行），并解码出 `CNotifyPreGetCommonBoxAwardMorePara`、`CResponseDoBagItemShowOperatePara`、`CResponseGetWareHouseItemListPara`、`CResponseHelloPara` 等。→ 说明补发 0074 帧确实让服务端按 Windows 一样响应，不只是"收到"。
2. **UI 有进展**：用 `work/scripts/_gen_ui.py` 生成真实鼠标点击脚本（`_ui_v85_click.ps1` / `_ui_v85_ok.ps1`，经 `/tmp/vmwrap.sh` 执行），点「创建房间」标签（虚拟坐标 271,54）→ **弹出正常的「创建房间」对话框**（名称 大家一起玩 / 标签 / 类型 个人竞速赛 / 场景 传统房间 / 观战勾选 / 六人赛 / 确定·取消），截图 `work/evidence/v85_afterclick.png`；点「确定」（875,622）后仍出「系统消息：对不起,当前频道没有服务器」（`v85_now2.png` / `v85_room2.png`）。点确定后客户端日志：`[MainFlow] szm GotoUIScreen roomsel` → `FillChannel num 0 根据驾照等级没有可以打开的频道列表，等级0` → `UpdateMoney ... Exp:0, Lvl:1 ...` → `LoadRoomData FAILED _UIID_=0..7`（两轮）→ `SysMsgbox.OnCancel`。**即：进入创建房间对话框这一步通了，但房间列表/频道（等级0）仍失败。**
3. 点击创建房间时客户端发出的请求显著变多：`437（收到回包）、24028、24251、271、420、24465、28412、28413、24766、440、175、421…`（`v85b_game_plain.log` 4479-4579 行）。同时客户端仍报 `ID: 24465 DECODE缺少相关协议`、`体验背包 timeout (ReqBeta_97_ExpBagInfo)`、`rpc请求超时 (DaZaoWorkshop_OpenMainDlg)` 等（部分 S2C msgid 无对应 Lua/解码器，属历史已有问题）。
4. 局限：`win0074.bin` 里 271 只有 4 条、24251 54 条、112 34 条；v85b 运行中游标用完后日志 `W74 EXHAUSTED msgid=271 cursor=63 n=93`，之后同类 WRAPCHK 不再补发（24251/112 还可能继续耗尽）。后续若需持续补发，需要循环复用/重复相同心跳帧（112、271 帧内容按场景可能固定），或按需构造。
5. 与 v83 对比：v85 `s2c_dump.bin` 98 帧 217,100B（v83 81 帧 210,218B，多了第二次登录等）；仍未出现 Windows 的那些大帧（5066/6002×28/14338×17 等），`UpdateMoney` 仍 Exp:0 Lvl:1，等级显示 1。

**v85 之后的下一步（建议顺序）**
- A. 继续查「等级0 / 频道列表为空」的数据来源：Windows 客户端在 100 之后第 +3.97s 发出的 **538**（0x21a，BodyLen 20）+ 152 等，服务端对 538 的回包正是 Windows 独有的大帧群（6002×28、14338×17…）。VM 客户端从不发 538/152。需定位 VM 为何不发 538：候选切入点 ① 对比 Windows 与 VM 的 msg100 请求帧长度（Windows 387B / VM v83 371B / v85 363B，每次不同）与 S2C 首帧（Windows 1274 vs VM 850）；② VM startmenu.luc 里 `UI.children.startmenu._bNeedWaitResponse`（true 时等待，日志 "startMenu Delay Because Not Rec ResponseLogin--300ms"），该标志只在 Lua 初始化置 false、设为 true 于 startmenu.luc 第 2890 行附近，**Lua 无置 false 处 → 由原生/回调设置**，可 hook `CreateOtherModule`/`Win_SetValue` 或反查谁应触发；③ 继续 hook `RequestGameServer`/`GameSockSend` 看 538/152 的发送者是否被某条件挡住。
- B. 让 W74 补发更持久：耗尽后循环 use（271/112 心跳帧复用），或把 Windows conn2 其余帧（103/99）也纳入。
- C. 若需要更多 Windows 证据：Windows 侧可继续用独立进程探针（`hookprobe2`）观察离线 version.dll 的 `base+0x2510` 处理逻辑（虚拟化），但不启动 GameApp（ACE×）。


---

## 10. 版本日志（archhook）

| 版本 | 日期 | 关键改动 | 结果 |
|---|---|---|---|
| v48 | 12-26 | ResumeThread UI image worker | 大厅出现 |
| v54 | 12-26 | 解锁 `CGUIImpl::OnMessage [this+0x91]` | 按钮/浮窗正常 |
| v62/v63 | 12-27 | ENC437 hook + 服务端 437 补丁 | 背包可打开 |
| v64 | 12-27 | UiGate 边界 | 稳定 |
| v65 / v67 | 12-27 | LOG_ONLY 日志版（v65 全量/v67 精简） | 用于抓日志；非修复版 |
| v77/v78 | 12-27 | 完整日志插桩 + `my_LuaThrow`/abort 诊断 | 发现 Lua 崩溃原因（竞态） |
| v79 | 12-27 19:53 | `my_CreateOther` 等 Lua 加载静默 1.5s（最多 3s） | 进大厅稳定，无 Lua 崩溃；`UpdateMoney myinfo:nil` 仍在但已证实是误读 |
| v80 | 12-27 20:16 | `my_GetMyInfo` 记录 `net/vt/fn148/g2` | 证实 GetMyInfo 正常 |
| v83 | 12-27 21:02 | `s2c_dump.bin`；`NET TASK`/`NET DELIVER` 阈值 400 | 抓到 81 帧 S2C、RGS 全序列 |
| v84 | 12-27 23:53 | `WRAPOVR` 强制 WrapChk(271/24251)→0 | ❌ GSS 失败消息发不出；v85 回退 |
| v85 | 12-28 02:57 | conn2 0074 明文帧镜像补发（271/24251/112，win0074.bin，不回退 28346） | ✅ 服务端按明文收到并回包（24251/271/25206/421）；点“创建房间”弹出对话框；点“确定”仍报“当前频道没有服务器”(FillChannel 等级0) |
| v134 | 12-29 02:25 | patch_kartphys_call：GetKartPhysParam 内 GetNxNpc→GetPlayer（tk+0x3d0ec0 thunk） | 找到本地 player（type=0），但 lev=-1 仍越界 → 物理参数异常 |
| v135 | 12-29 03:55 | 818B 直发 msg100 修补 playerdbinfo（db_apply_playerbase）+ blob_try_fill | ✅ 等级 201 / 点券 345000 / 创建房间成功进房 |
| v136 | 12-29 12:46 | 删掉 PDUMP 诊断遍历（登录崩溃 archhook+0x2be2） | 登录不再偶发崩溃 |
| v137 | 12-29 ~13:xx | my_LuaDoFile strstr(b,"gameuiView.lua") 触发 GotoUIScreen('gameui') | ❌ b 不是文件名，从未命中（v144 删除） |
| v139–v141 | 12-29 ~15–16 | 结算/回房：v140 见 123 即镜像→误结算；v141 改为 636 后伪造 body 镜像 123 | ✅ 冲线后能结算并回房 |
| v142 | 12-29 ~16:5x | OpenPoints=0（服务端 yml）+ 重启 | 弹窗消失；但车不能开（InitTecentCar 异常/离奇失控） |
| v143 | 12-29 ~17:00 | my_PhysLookup：真 lev>=1 用真指针，否则静态 g_physfake（lev=1）；call site 重定向 | ✅ 车能开、能跑到终点并结算；车手感/性能与 Windows 有差 |
| v144 | 12-29 19:1x | 比赛加载 gameuiView/gameuiMediator 时自动 GotoUIScreen('gameui')（GAMEUI-ARM/GAMEUI-SWITCH） | ✅ 比赛 UI 加载，用户实测开局→终点→结算→回房正常，UI 覆盖不再出现 |
| v145 | 12-29 19:32 | GAMEUI ARM 条件加 `CNotifyRaceBeginPara End`（每局开局一行） | 已部署（待用户实测第二局起 UI 覆盖是否修复）|

---

## 11. 本次会话相关用户原话（约束来源）

- "`1223566602 只是占位，不要深究`"（12-27）
- "`能不能别去纠结账号问题了？当前的问题不是跟服务端连接不全吗？吗，到底要做什么？`"（12-27）
- "`Windows那边会被ace拦掉，前面不是已经有结论了吗？`"（12-28 00:32）
- "`为什么还在查找QQ 1223566602 这个？？`"（12-28 00:48）
- "`现在先在工作目录里面写一个AGENTS.md，把目标和已经做过的内容以及关键发现都写进去，避免重复做无用功，先写`"（12-28 00:51）
- "`现在开始专注真实问题：VM 里离线版 version.dll 加载失败。有关键发现和任务进度都同步更新AGENTS.md。……如果确认version.dll 没有任何办法在PD虚拟机中跑起来，终止任务并更新AGENTS.md。`"（12-28 00:5x）
### 2026-12-28 15:45 v97–v100：模拟 `AppEventHandle.OnResponseLogin2` 成功，但客户端随后自退（MsgID 101 → WM_QUIT）

- **v97**（`archhook.c.bak_v96` → built `archhook_new_v97.dll`）尝试补 `PlayerEventProc._pullAllPeriod`，无效；错误仍是 `attempt to compare number with nil`（实测运行时 `_pullAllPeriod = -1`）。
- **v98**：`eh` 增加 `debug.getlocal` 打印 + dump 被调用 handler（`C:/Windows/Temp/f98.luac`，与 `work/evidence/ae_onresplogin2.luac` md5 一致 `7b229685…`）；确认错误帧不是 handler 本体。
- **v99**（`archhook.c.bak_v98` → `archhook_new_v99.dll` 533,130B sha `26c2c36c…`）：`eh` 打印 `debug.getinfo(2,'Sfn')` 并 dump 出错帧 → `work/evidence/v99b_f99err.luac` 360B。反汇编（`work/scripts/lua54dis.py`，JMP 24 位有符号偏移修正）确认出错函数是 **`UI.children.SysLoginMsgbox.OnResponseLogin2`**（lines 150-161）：`if Param.resultid == 127 then ...`；`if Param.reasonlen > 127 then Win_SetText('UI.SysLoginMsgbox.sentence', Param.reason) end`；`if Param.resultid == 127 then UI.children.SysLoginMsgbox._usefullicenceLevel = GetLicenceLevel() end`。`Param.reasonlen` 为 nil → GTI flip → "attempt to compare number with nil"。
- **v100**（`archhook.c.bak_v99` → `archhook_new_v100.dll` 533,130B sha `a6cb825d2e4f516a60fd0278e21d86cb720874f3b2758d0d8c79198abe892b7e`；`work/scripts/_v100_run.ps1`，日志 `work/evidence/v100b_*`、`/tmp/g100b.txt` 4114 行）：k_sim95 在调 handler 前补 `Param.reasonlen=0`、`Param.reason=''`（`Param.logintype=2/resultid=0/loginId=1185` 原有）。结果 **`SIM95post ok=true err=nil ... wait=false`**（handler 完整跑完；日志出现 `[jaafarshi] 登录 OnResponseLogin2 loginId:1185 loginType:2`、`devinguo测试协议时间 OnResponseLogin2 MsgId=1185,logintype=2`、`szm receive Login in startmenu`、`[PlayerINfoView][OnResponseLogin2]m_ucPersonalPanelSelectRankedMatchFrameTag == nil` 等），`startMenu Delay` 只剩 2 次。
- **但 v100 流程随后仍与 v93 不同**：startmenu Init 在 Type:2 登录响应到达前就跑完；15:39:10 左右 Type:2 登录超时（`Login Failed! loginResult a = 2`）→ 重连 → 15:39:16 收到 CResponseLoginPara(100) type 0（SetChannel 1 2，加载 127871B 道具等）→ 收到 112 心跳 → `RequestGameServer MsgID:24028 / 101 / 24251` → `W74SEND #8 msgid=24251 idx=34` → `PEEK OTHER msg=0012`（WM_QUIT）→ `GUIImpl Unload UI Begin / startmenu.OnDenit / SpeedMonitor 上报 正常结束 Quit:1 / TerminateProcess`，GameApp 退出（tasklist 无 GameApp）。对比 v93：无 SIM 调用时客户端留在大厅不退出（g90/v93 日志无 101、无退出）。
- 服务端 v100b 日志（`work/evidence/v100b_srvlog.bin` → `/tmp/s100b.txt` 9970 行）：ConnID 583：15:38:46.655 MsgID 100(315) → 24028/24201/10501/362/24028/177/24251(BF0,从W74)/28346(112)/452/10510；每 ~11s 112+28346；15:39:16.623 112、16.786 24028(29)、16.790 24251(69, W74)、16.801 **MsgID:101 BodyLen:18**、16.808 28346/100，之后无。客户端 s2c 收到 822(546B)→CResponseXxx、25066(14682B)→加载大量 Lua（RedPacket/TrackCollection/GlobalModel/RoomChatModel 等）。
- **结论**：在 `my_GetMyInfo` 钩子里强制调用 handler 的时机（startmenu Init 中、日志 n 计数到达时）不对，即使补全 Param 让它成功返回也会使客户端最终 101+退出；这条“手工模拟 OnResponseLogin2”思路暂不采用（v93 基线行为更稳）。待查：为什么 VM 里原生调用从不触发 handler（1185 事件）、以及 103 → CResponseGetRoomListPara 后停在 `state = false, flag = 20` 不切房间 UI。
- 另存：`/tmp/onresp.lst`（handler 完整反汇编，779 条）、`/tmp/f99err.lst`、`/tmp/g94–g100b.txt`、`/tmp/a100b.txt`；`work/evidence/v94_*`（SIM=160，含 101/退出，印证 sim→退出现象）、v97b/v98b/v99b/v100b_*。

---

### 2026-12-29 01:27 v128–v130：进入赛道后「初始化赛车 InitTecentCar 异常10105」根因定位到 GetKartPhysParam 返回 0（551 被 Network.dll 丢弃）

- **v127**（`archhook.c.bak_v126` → `archhook_new_v127.dll`）：修掉 CCountDownTask 倒计时崩溃（`CDSKIP` 跳过 `0x180facbd0` 调用）后，开始游戏→倒计时→OnCountDownEnd 正常，客户端进入 `GST_IN_GAME`，但玩家车是空的：日志 `初始化物理车: id=12720, type=0, db_id=12720` 后 `DriftMath.cpp:386 [bGet]`、`CarMotorControl.cpp:136 [bGet]`、`TencentCar.cpp:1450 [0] InitCarMotor`、`TencentCar.cpp:907 [bGet]`、`CarMotorControl.cpp:324 [size >= 2]`、`初始化赛车 InitTecentCar 异常10105`、`pKart=0`、`pKart->GetVehicle()` 刷屏；约 1 分钟后 Top-Kart+0x893074 崩。
- **v128**（`archhook_new_v128.dll`）：在 `my_NetExpand` 里用直发 818B msg100 的 uin（`pkt+0x17` 的 BE16 = 10105，`REALUIN`）把 28346 模板登录数据（317,329B，`expanded_msg100.bin`）里所有 `0x48ee250a` 小端 u32（原占位 1223566602）替换为 10105（`PATCHUIN`，23 处）。之后客户端 `ProcessItemInfoOnLogin m_unUin:10105`，赛道内 `玩家参数不对 找不到玩家:10105` 消失。
- **v129**：加 `GetKartPhysParam`（TopKart+0x71f470）入口 hook（`PHYSGET`）。用户实机测试（`work/evidence/v129_live_*`，01:06–01:14）：进赛道后 5 次 `PHYSGET id=10105 flag=0 ret=0`（#1-#4 紧跟 511 OnNotifyRaceBegin/EnterPhyScene，#5 稍后），`v22`（cdc+0xaa22 状态字）=1 → 函数走 generic 表 `0x2253f3c + (min(edi,[0x182253f38])-1)*0x973` 路径却仍返回 0 → 车物理参数全 0 → 上述断言 → 无车可玩。会话末尾（用户退出/切出时）客户端自身崩溃：EXC #37 `rip=Top-Kart.dll+0x893074 addr=0xADB8120`。
- **静态结论（v129 期间）**：Network.dll 对 28346 内层 `mid==551(0x227)` 直接 `return 1` 丢弃（`0x180343e9b`）；`NetDispatch` 无 551 case（default 返回 0）；28346 unpack `0x1802f46c0` 也把 551 跳过（`0x1802f4a83`）。所以服务端在开局时用 28346 包着下发的 `CNotifyKartPhysParam(551)`（v128 live 日志 `NET DISPATCH #246 msgid=28346 len=1242 → INNER DISPATCH #3 mid=551 len=1212 → NET DELIVER msgid=28346 ret=1`，客户端只有 `协议ID=28346 CNotifyEncryptedMsgPara` 一条）永远不会到 TopKart → 客户端车物理参数只能靠本地 `GetKartPhysParam` 表。
- **v130**（当前 VM 中运行的版本，`archhook_new_v130.dll` 547,587B sha256 `f74cfb2c…1894`，`work/scripts/build_archhook_v130.sh` / `_v130_run.ps1`）：在 `PHYSGET` 日志里加 `ra=tk+0x%x`（调用点 RVA，可对回 27 个调用点之一）、`po`（`0x1803d0e50(uin)` 返回的 player 指针）、`lev=[po+0x80bc]`（generic 表索引 = lev-1，怀疑为 0 导致表索引 -1），并 dump out 48 字节。01:17 部署后客户端已登录进大厅（pid 12144，v130 日志 `v130_*`；`work/evidence/v129_live_*` 为实时 peek 副本），**尚未再次开局**，等下次开局看 `PHYSGET #N ... ret=? po=? lev=? ra=tk+0x...` 即可定位失败分支。
- **其它线索**：`cdc+0xaa22` 状态字：1（登录后/大厅）→ 0x18/0x28/0x2a(子态 0xc/0x16) 等分支各有专用参数表；写入点有 0x180e7a6b8(=1)、0x180767ccb(=0x1a/0x10025)、0x1811386d5(=0x64) 及多处寄存器拷贝。`GetKartPhysParam` 末尾失败路径 `0x18072ffe4` 会读表 `0x1822064cc`（stride 0x1310，≤0x14 条）匹配后 `al=1`，否则 `al=0`。
- **下一步**：用户在 v130 会话里再点一次「开始游戏」，看 `PHYSGET` 的 `ra/po/lev`；若 `lev==0` 则修 `po+0x80bc`（或按 Windows 行为补 551 处理）；若 `po==0` 查 `0x182134038` 玩家表为何没有 10105。
