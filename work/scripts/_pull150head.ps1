$ErrorActionPreference='Continue'
$fs=[System.IO.File]::Open('C:\Windows\Temp\archhook.log','Open','Read','ReadWrite')
$buf=New-Object byte[] 3000000
$n=$fs.Read($buf,0,$buf.Length); $fs.Close()
[System.IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\t150_ah_head.log',$buf[0..($n-1)])
"head n=$n"
