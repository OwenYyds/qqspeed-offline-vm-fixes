function CopyTail($src,$dst,$max){
  $fs=[IO.File]::Open($src,'Open','Read','ReadWrite')
  $len=$fs.Length; $start=[Math]::Max(0,$len-$max)
  $fs.Seek($start,'Begin')|Out-Null
  $buf=New-Object byte[] ($len-$start)
  $fs.Read($buf,0,$buf.Length)|Out-Null; $fs.Close()
  [IO.File]::WriteAllBytes($dst,$buf)
  "$(Split-Path $src -Leaf) len=$len copied=$($buf.Length)"
}
CopyTail 'C:\Windows\Temp\game_plain.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\t148b_gp.bin' 400000
CopyTail 'C:\Windows\Temp\archhook.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\t148b_ah.bin' 400000
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB start=$($_.StartTime.ToString('HH:mm:ss'))" }
Get-Date -Format 'HH:mm:ss'
