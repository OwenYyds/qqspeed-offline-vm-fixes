$ErrorActionPreference='Continue'
function TailCopy($src,$dst,$n){
  try{
    $fs=[IO.File]::Open($src,'Open','Read','ReadWrite')
    $len=$fs.Length; $start=[Math]::Max(0,$len-$n)
    $fs.Seek($start,'Begin')|Out-Null
    $buf=New-Object byte[] ($len-$start)
    $r=0; while($r -lt $buf.Length){ $k=$fs.Read($buf,$r,$buf.Length-$r); if($k -le 0){break}; $r+=$k }
    $fs.Close()
    [IO.File]::WriteAllBytes($dst,$buf)
    "$dst $($buf.Length)"
  }catch{ "ERR $src : $_" }
}
TailCopy 'C:\Windows\Temp\archhook.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\now_ah.log' 3000000
TailCopy 'C:\Windows\Temp\game_plain.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\now_gp.log' 1500000
TailCopy 'C:\Windows\Temp\s2c_dump.bin' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\now_s2c.bin' 400000
Copy-Item -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs\20261229215812_log.txt' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\now_srv.bin' -Force
'copied'
