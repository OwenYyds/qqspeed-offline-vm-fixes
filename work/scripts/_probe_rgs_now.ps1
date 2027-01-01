$ErrorActionPreference='SilentlyContinue'
$o=@()
$ap='C:\Windows\Temp\archhook.log'
$f=Get-Item $ap
$o += ("arch size=" + $f.Length + " mtime=" + $f.LastWriteTime.ToString('HH:mm:ss'))
$m=Select-String -Path $ap -Pattern 'RGS #|RGS-OUT|GSS #|GSS-OUT|FORCE flag|WRAPCHK|ENC437|label=' -Encoding ascii
$o += ("matched=" + $m.Count)
$m | ForEach-Object { $_.Line } | Select-Object -First 60 | ForEach-Object { $o += $_ }
$o | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\probe_rgs_now.txt' -Encoding UTF8
