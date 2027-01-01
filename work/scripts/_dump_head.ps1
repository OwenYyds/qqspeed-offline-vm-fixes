$ErrorActionPreference='Stop'
$f='C:\Games\QQSpeed\dumps\GameApp.exe.10444.dmp'
$src=[IO.File]::Open($f,'Open','Read','ReadWrite')
$n=[Math]::Min([long]67108864,[long]$src.Length)
$buf=New-Object byte[] $n
$done=0
while($done -lt $n){ $r=$src.Read($buf,$done,$n-$done); if($r -le 0){break}; $done+=$r }
$src.Close()
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\dump10444_head64m.bin',$buf)
Write-Output ("copied " + $done + " bytes")
