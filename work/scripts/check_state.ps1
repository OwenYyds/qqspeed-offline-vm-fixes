$ErrorActionPreference='Continue'
"now=$(Get-Date -Format 'HH:mm:ss.fff')"
$procs = Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|点这个 别乱点|点我启动服务器' }
foreach ($p in $procs) {
  "{0} pid={1} parent={2} wsMB={3}" -f $p.Name,$p.ProcessId,$p.ParentProcessId,[int]($p.WorkingSetSize/1MB)
  if ($p.Name -match 'GameApp') {
    try {
      $gp = Get-Process -Id $p.ProcessId -ErrorAction Stop
      $mods = @($gp.Modules)
      "  threads=$($gp.Threads.Count) responding=$($gp.Responding) nmods=$($mods.Count) mainTitle=[$($gp.MainWindowTitle)]"
      $sel = $mods | Where-Object { $_.ModuleName -match 'Top-Kart|Network|Aurora|version|tcstub|libtcmalloc|GameApp|TenProtect|d3d|PhysX|fmodex|GCloud' } | ForEach-Object { $_.ModuleName }
      "  sel=[" + ($sel -join ', ') + "]"
      foreach ($t in $gp.Threads) { "  tid=$($t.Id) state=$($t.ThreadState) wait=$($t.WaitReason) cpu=$([math]::Round($t.TotalProcessorTime.TotalSeconds,3))" }
    } catch { "  ERR: $_" }
  }
}
"--- windows ---"
Get-Process | Where-Object { $_.MainWindowTitle -ne '' } | ForEach-Object { "{0} pid={1} title=[{2}]" -f $_.ProcessName,$_.Id,$_.MainWindowTitle }
"--- popups/errors last 5 min ---"
Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-5)} -ErrorAction SilentlyContinue | Select-Object -First 6 | ForEach-Object { "{0} id={1} {2}" -f $_.TimeCreated,$_.Id,$_.Message }
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-5)} -ErrorAction SilentlyContinue | Select-Object -First 4 | ForEach-Object { "{0} id={1} {2}" -f $_.TimeCreated,$_.Id,($_.Message -replace '\s+',' ').Substring(0,[Math]::Min(300,($_.Message -replace '\s+',' ').Length)) }
"--- game logs last 5 min ---"
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版\Logs' -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-5) } | Select-Object FullName,Length,LastWriteTime | Format-Table -AutoSize | Out-String
