$out=@()
foreach($id in 6768,7932,7808,11136){
  $p=Get-CimInstance Win32_Process -Filter "ProcessId=$id" -ErrorAction SilentlyContinue
  if($p){ $pp=Get-CimInstance Win32_Process -Filter "ProcessId=$($p.ParentProcessId)" -ErrorAction SilentlyContinue
    $out += ("pid={0} name={1} ppid={2}({3}) created={4} exe={5}" -f $p.ProcessId,$p.Name,$p.ParentProcessId,$pp.Name,$p.CreationDate,$p.ExecutablePath)
    $out += ("   cmd=" + $p.CommandLine)
  }
}
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|consent' } | ForEach-Object { $out += ("PROC pid={0} name={1} ppid={2} exe={3}" -f $_.ProcessId,$_.Name,$_.ParentProcessId,$_.ExecutablePath) }
$out | Set-Content 'Y:\work\evidence\proc_info.txt' -Encoding UTF8
