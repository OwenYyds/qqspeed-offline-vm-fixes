$keys = Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services' -ErrorAction SilentlyContinue
foreach($k in $keys){
  $ip = (Get-ItemProperty $k.PSPath -Name ImagePath -ErrorAction SilentlyContinue).ImagePath
  if($ip -and ($ip -match 'ACE|AntiCheat|SGuard|QQSpeed|QQ飞车' -or $k.PSChildName -match 'ACE|AntiCheat|SGuard')){
    $t=(Get-ItemProperty $k.PSPath -ErrorAction SilentlyContinue)
    "$($k.PSChildName) | Type=$($t.Type) Start=$($t.Start) | $ip"
  }
}
"--- files in Program Files AntiCheatExpert ---"
Get-ChildItem 'C:\Program Files\AntiCheatExpert' -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) size=$($_.Length) sha=$((Get-FileHash $_.FullName -Algorithm SHA256).Hash) mtime=$($_.LastWriteTime.ToString('HH:mm:ss'))" }
"--- drivers ACE files ---"
Get-ChildItem 'C:\Windows\System32\drivers' -Filter 'ACE*' -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) size=$($_.Length) mtime=$($_.LastWriteTime.ToString('HH:mm:ss'))" }
"--- run fake service manually test? ---"
if(Test-Path 'C:\Windows\Temp\fakeace.log'){ Get-Content 'C:\Windows\Temp\fakeace.log' } else { 'fakeace.log missing' }
"--- System 7000/7009/7045 last 5 min ---"
try { Get-WinEvent -FilterHashtable @{LogName='System'; Id=7000,7009,7045; StartTime=(Get-Date).AddMinutes(-5)} -ErrorAction SilentlyContinue | Where-Object { $_.Message -match 'ACE|AntiCheat' } | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) id=$($_.Id) $($_.Message -replace '\r?\n',' ')" } } catch {}
