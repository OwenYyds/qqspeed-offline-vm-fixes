$p='C:\Windows\Temp\game_plain.log'
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$t -split "`r?`n"
$g=[regex]::Match($t,'\[(\d+)\]\[L\d\]\[GameAppImpl\.cpp:710\] CGameAppImpl::InitDTDataVFS'); "pid_hint=$($g.Groups[1].Value)"
"total=$($lines.Count) mtime=$((Get-Item $p).LastWriteTime.ToString('HH:mm:ss'))"
$key = $lines | Where-Object { $_ -match 'FillChannel|频道|背包|ResponseLogin|CResponseLoginPara|CreateOtherModule|TopListMgr::Create|startMenu|LoadRoomData|OnMyReceive|DECODE' }
"keylines=$($key.Count)"
$key | Select-Object -Last 30 | ForEach-Object { $_.Substring(0,[Math]::Min(200,$_.Length)) }
"=== server log: rate limit / 抓包 / msgid summary ==="
$f = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' | Sort-Object LastWriteTime | Select-Object -Last 1
$fs=[IO.File]::Open($f.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $sl=($sr.ReadToEnd() -split "`r?`n"); $sr.Close(); $fs.Close()
"srvlines=$($sl.Count)"
"rate-limit lines: " + (($sl | Where-Object { $_ -match '限制|超过|封禁' }).Count)
"抓包 lines: " + (($sl | Where-Object { $_ -match '抓包' }).Count)
$sl | Where-Object { $_ -match 'MsgID:(90|100|101|1)\]' -and $_ -match '10105' } | Select-Object -Last 12
"=== firewall rules ==="
(Get-NetFirewallRule -DisplayName 'Speed*' -ErrorAction SilentlyContinue | Measure-Object).Count
"=== game window ==="
Get-Process GameApp | ForEach-Object { "pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB title=$($_.MainWindowTitle) hwnd=$($_.MainWindowHandle)" }
