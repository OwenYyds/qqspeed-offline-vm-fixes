function CopyTail([string]$src,[string]$dst,[int]$n){
  try{
    $fs=[IO.File]::Open($src,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
    $len=$fs.Length; $start=[Math]::Max(0,$len-$n); $fs.Seek($start,'Begin') | Out-Null
    $buf=New-Object byte[] ($len-$start); $read=0
    while($read -lt $buf.Length){ $r=$fs.Read($buf,$read,$buf.Length-$read); if($r -le 0){break}; $read+=$r }
    $fs.Close()
    [IO.File]::WriteAllBytes($dst,$buf)
    "$src len=$len copied=$read"
  } catch { "ERR $src $_" }
}
CopyTail 'C:\Windows\Temp\game_plain.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\tail_game_plain_v79.bin' 400000
CopyTail 'C:\Windows\Temp\archhook.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\tail_archhook_v79.bin' 400000
(Get-Date -Format 'HH:mm:ss')
