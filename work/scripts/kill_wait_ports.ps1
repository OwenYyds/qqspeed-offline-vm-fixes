Get-Process -Name GameApp,QQSpeedMonitor,QQDownloadAssistant -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like '*点这个 别乱点.exe' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
for($i=0;$i -lt 30;$i++){
 $p=Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016 }
 if($p){ "READY at $i sec: " + (($p|%{"$($_.LocalPort)=$($_.OwningProcess)"}) -join ' '); break }
 Start-Sleep -Seconds 2
}
if(!$p){ "NOT READY" }
