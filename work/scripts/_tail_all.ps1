$ErrorActionPreference='Continue'
Write-Output ("now=" + (Get-Date -Format 'HH:mm:ss'))
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ("GameApp pid=" + $_.Id + " ws=" + [int]($_.WorkingSet64/1MB) + "MB cpu=" + $_.CPU + " threads=" + $_.Threads.Count + " title=[" + $_.MainWindowTitle + "]") }
$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,$enc)
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
Write-Output ("plain lines=" + $lines.Count)
$lines | Select-Object -Last 18 | ForEach-Object { Write-Output ("PLAIN| " + $_.Substring(0,[Math]::Min(170,$_.Length))) }
$fs=[IO.File]::Open('C:\Windows\Temp\archhook.log','Open','Read','ReadWrite')
$len=$fs.Length; $start=[Math]::Max(0,$len-3000); $fs.Position=$start
$buf=New-Object byte[] ($len-$start); [void]$fs.Read($buf,0,$buf.Length); $fs.Close()
Write-Output ("archhook size=" + $len)
([Text.Encoding]::UTF8.GetString($buf) -split "`n") | Select-Object -Last 6 | ForEach-Object { Write-Output ("ARCH| " + $_.Substring(0,[Math]::Min(150,$_.Length))) }
