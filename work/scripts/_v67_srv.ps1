$ErrorActionPreference='SilentlyContinue'
$d='C:\Games\QQSpeed\服务器\bin\Logs'
$f=Get-ChildItem $d -Filter '*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 3
$o=@()
$f | ForEach-Object { $o += ("FILE " + $_.Name + " size=" + $_.Length + " mtime=" + $_.LastWriteTime.ToString('HH:mm:ss')) }
$newest=$f | Select-Object -First 1
if($newest){ Copy-Item $newest.FullName '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\srvlog_v67_full.txt' -Force; $o += ("COPIED " + $newest.Name + " " + $newest.Length) }
$o | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v67_srvfiles.txt' -Encoding UTF8
