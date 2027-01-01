$src="C:\Windows\Temp\archhook.log"
$dst="\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\v144_live_arch.log"
$fs=New-Object System.IO.FileStream($src,[System.IO.FileMode]::Open,[System.IO.FileAccess]::Read,[System.IO.FileShare]::ReadWrite)
$out=[System.IO.File]::Create($dst)
$buf=New-Object byte[] 1048576
while(($n=$fs.Read($buf,0,$buf.Length)) -gt 0){ $out.Write($buf,0,$n) }
$out.Close(); $fs.Close()
"copied " + (Get-Item $src).Length
