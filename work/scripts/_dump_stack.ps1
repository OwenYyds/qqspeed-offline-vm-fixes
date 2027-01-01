$ErrorActionPreference='Stop'
$f='C:\Games\QQSpeed\dumps\GameApp.exe.10444.dmp'
$src=[IO.File]::Open($f,'Open','Read','ReadWrite')
$off=[long]0x20764a7d
$n=0x8000
$buf=New-Object byte[] $n
[void]$src.Seek($off,'Begin')
$done=0
while($done -lt $n){ $r=$src.Read($buf,$done,$n-$done); if($r -le 0){break}; $done+=$r }
$src.Close()
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\dump10444_stack.bin',$buf)
Write-Output ("copied " + $done + " stack bytes")
