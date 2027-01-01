$fi=Get-Item 'C:\Windows\Temp\archhook.log' -ErrorAction SilentlyContinue
if($fi){ Write-Output ("archhook.log size=" + $fi.Length + " mtime=" + $fi.LastWriteTime.ToString('HH:mm:ss')) } else { Write-Output "no archhook.log" }
$fs=[IO.File]::Open('C:\Windows\Temp\archhook.log','Open','Read','ReadWrite')
$fs.Seek(-6000,[IO.SeekOrigin]::End) | Out-Null
$buf=New-Object byte[] 6000; $n=$fs.Read($buf,0,6000); $fs.Close()
$txt=[Text.Encoding]::ASCII.GetString($buf,0,$n)
($txt -split "`n" | Select-Object -Last 40) | ForEach-Object { Write-Output ("A " + $_.Substring(0,[Math]::Min(170,$_.Length))) }
