$ErrorActionPreference='Continue'
Write-Output ("now=" + (Get-Date -Format 'HH:mm:ss'))
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ("GameApp pid=" + $_.Id + " ws=" + [int]($_.WorkingSet64/1MB) + "MB cpu=" + $_.CPU + " threads=" + $_.Threads.Count + " responding=" + $_.Responding + " title=[" + $_.MainWindowTitle + "]") }
$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,$enc)
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
Write-Output ("plain lines=" + $lines.Count)
$lines | Select-Object -Last 12 | ForEach-Object { Write-Output ("PLAIN| " + $_.Substring(0,[Math]::Min(190,$_.Length))) }
Write-Output "=== archhook tail ==="
try {
  $fs=[IO.File]::Open('C:\Windows\Temp\archhook.log','Open','Read','ReadWrite')
  $len=$fs.Length
  Write-Output ("archhook size=" + $len)
  $start=[Math]::Max(0,$len-20000)
  $fs.Position=$start
  $buf=New-Object byte[] ($len-$start)
  [void]$fs.Read($buf,0,$buf.Length); $fs.Close()
  $at=[Text.Encoding]::UTF8.GetString($buf)
  $al=$at -split "`n"
  $al | Select-Object -Last 25 | ForEach-Object { Write-Output ("ARCH| " + $_.Substring(0,[Math]::Min(180,$_.Length))) }
} catch { Write-Output ("archhook read err: " + $_.Exception.Message) }
