$roots = @('C:\Games\QQSpeed\QQ飞车单机版','C:\Games\QQSpeed\服务器')
foreach($r in $roots){
  Write-Output ("=== root " + $r)
  Get-ChildItem -LiteralPath $r -Force | ForEach-Object { Write-Output ($_.Mode + " " + $_.Length + " " + $_.LastWriteTime.ToString('MM-dd HH:mm') + " " + $_.Name) }
}
Write-Output "=== search 1223566602 in text-ish files (<=2MB) under QQSpeed"
$pat = '1223566602'
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed' -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Length -le 2097152 -and $_.Extension -notin '.dll','.exe','.luc','.dds','.png','.jpg','.pdb','.tga','.mp3','.ogg','.bik','.7z','.zip','.rar' } | ForEach-Object {
  try { $b = [System.IO.File]::ReadAllBytes($_.FullName); $s = [System.Text.Encoding]::ASCII.GetString($b); if($s.Contains($pat)){ Write-Output ("HIT " + $_.FullName) } } catch {}
}
Write-Output "=== processes"
Get-Process | Where-Object { $_.ProcessName -match 'Game|QQ|Speed|server|offline|点' } | ForEach-Object { Write-Output ($_.Id.ToString() + " " + $_.ProcessName + " " + $_.MainWindowTitle) }
