function CopyTail($src,$dst,$nbytes){
  try{
    $fs=[IO.File]::Open($src,'Open','Read','ReadWrite')
    $len=$fs.Length; $start=[Math]::Max(0,$len-$nbytes)
    $fs.Seek($start,'Begin')|Out-Null
    $buf=New-Object byte[] ($len-$start)
    $fs.Read($buf,0,$buf.Length)|Out-Null
    $fs.Close()
    [IO.File]::WriteAllBytes($dst,$buf)
    "ok $dst from $start of $len"
  }catch{ "ERR $src " + $_.Exception.Message }
}
$hd='\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps'
CopyTail 'C:\Windows\Temp\game_plain.log' "$hd\t148_gp.bin" 300000
CopyTail 'C:\Windows\Temp\archhook.log' "$hd\t148_ah.bin" 300000
$lg=Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
CopyTail $lg.FullName "$hd\t148_srv.bin" 200000
"$($lg.Name) $($lg.Length)"
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))" }
