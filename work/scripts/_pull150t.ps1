$ErrorActionPreference='Continue'
function TailCopy($path,$dest,$tailByte){
  try { $fs=[IO.File]::Open($path,'Open','Read','ReadWrite'); $len=$fs.Length; $start=[Math]::Max(0,$len-$tailByte); [void]$fs.Seek($start,'Begin'); $buf=New-Object byte[] ($len-$start); $read=0; while($read -lt $buf.Length){ $n=$fs.Read($buf,$read,$buf.Length-$read); if($n -le 0){break}; $read+=$n }; $fs.Close(); [IO.File]::WriteAllBytes($dest,$buf); "tail $path len=$len"}
  catch { "tail fail $path : " + $_.Exception.Message }
}
TailCopy 'C:\Windows\Temp\archhook.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\t150_ah.log' 600000
TailCopy 'C:\Windows\Temp\game_plain.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\t150_gp.log' 400000
Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))"`
  + " ah=$((Get-Item C:\Windows\Temp\archhook.log).Length) mt=$((Get-Item C:\Windows\Temp\archhook.log).LastWriteTime.ToString('HH:mm:ss'))"`
  + " gp=$((Get-Item C:\Windows\Temp\game_plain.log).Length) mt=$((Get-Item C:\Windows\Temp\game_plain.log).LastWriteTime.ToString('HH:mm:ss'))" }
