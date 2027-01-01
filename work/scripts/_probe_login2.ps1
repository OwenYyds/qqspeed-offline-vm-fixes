Write-Output "=== GameApp cmdline"
Get-CimInstance Win32_Process -Filter "Name='GameApp.exe' OR Name='点这个 别乱点.exe' OR Name='QQSpeedMonitor.exe'" | ForEach-Object { Write-Output ($_.ProcessId.ToString() + " | " + $_.ExecutablePath + " | " + $_.CommandLine) }
Write-Output "=== HKCU Tencent tree"
Get-ChildItem -Path 'HKCU:\Software\Tencent' -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
  $k=$_; $p=Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
  $vals=@(); if($p){ $p.PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' } | ForEach-Object { $v=$_.Value; if($v -is [byte[]]){ $v='HEX:'+([BitConverter]::ToString($v)) }; $vals += ($_.Name + "=" + $v) } }
  Write-Output ($k.Name + " :: " + ($vals -join ' ; '))
}
Write-Output "=== HKCU QQSpeed keys"
Get-ChildItem -Path 'HKCU:\Software' -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'QQ|Speed|Tencent|飞车' } | ForEach-Object { Write-Output $_.Name }
Write-Output "=== copy files to host"
$dst='C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence'
Copy-Item -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\点这个 别乱点.exe' -Destination "$dst\launcher_qidian.exe" -Force -ErrorAction SilentlyContinue
Copy-Item -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\说明.txt' -Destination "$dst\readme_cn.txt" -Force -ErrorAction SilentlyContinue
Copy-Item -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\DirSvrInfo1.ini' -Destination "$dst\DirSvrInfo1.ini" -Force -ErrorAction SilentlyContinue
Copy-Item -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Userdata\addconfig.ini' -Destination "$dst\addconfig.ini" -Force -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $dst -Filter 'launcher_qidian.exe' | ForEach-Object { Write-Output ("copied " + $_.Length) }
