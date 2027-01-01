$ErrorActionPreference='Continue'
Get-Process -Name Procmon64a,Procmon64,Procmon,procmonc64a -ErrorAction SilentlyContinue | ForEach-Object { "stop proc $($_.ProcessName) pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
"--- reg PROCMON26 ---"
$k='HKLM:\SYSTEM\CurrentControlSet\Services\PROCMON26'
if(Test-Path $k){
  $p=Get-ItemProperty $k
  "ImagePath=[$($p.ImagePath)] Type=[$($p.Type)] Start=[$($p.Start)] Altitude=[$($p.Altitude)]"
  "children: " + ((Get-ChildItem $k -ErrorAction SilentlyContinue | ForEach-Object { $_.PSChildName }) -join ',')
  Get-ItemProperty "$k\Instances\*" -ErrorAction SilentlyContinue | ForEach-Object { "inst: Altitude=$($_.Altitude) Flags=$($_.Flags) Instances=$($_.Instances) Name=$($_.Name)" }
} else { "no reg key PROCMON26" }
"--- fltmc before ---"
& fltmc.exe filters 2>&1 | Select-String -Pattern 'PROCMON'
"--- unload ---"
& fltmc.exe unload PROCMON26 2>&1 | Out-String
"--- sc delete ---"
& sc.exe delete PROCMON26 2>&1 | Out-String
"--- driver files ---"
Get-ChildItem 'C:\Windows\System32\drivers','C:\Windows\System32','C:\Windows' -Filter 'PROCMON*' -ErrorAction SilentlyContinue | ForEach-Object { "$($_.FullName) size=$($_.Length)"; Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue }
Get-ChildItem 'C:\Windows\System32\drivers' -Filter 'PROCMON*' -ErrorAction SilentlyContinue | ForEach-Object { "STILL $($_.FullName)" }
"--- reg after ---"
"exists=" + (Test-Path $k)
& fltmc.exe filters 2>&1 | Select-String -Pattern 'PROCMON'
"--- Sysinternals keys ---"
Remove-Item 'HKCU:\Software\Sysinternals\Process Monitor' -Recurse -Force -ErrorAction SilentlyContinue
"done"
