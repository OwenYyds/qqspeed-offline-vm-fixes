Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddMinutes(-10)} -ErrorAction SilentlyContinue | Where-Object { $_.Message -match 'GameApp|QQSpeed' } | Select-Object -First 4 TimeCreated,Id,ProviderName,@{n='msg';e={$_.Message.Substring(0,[Math]::Min(500,$_.Message.Length))}} | Format-List | Out-String -Width 300
'--- mem ---'
$os=Get-CimInstance Win32_OperatingSystem
"freeMB=$([int]($os.FreePhysicalMemory/1024)) commitMB=$([int](($os.TotalVirtualMemorySize-$os.FreeVirtualMemory)/1024))"
'--- game_plain tail ---'
$b=[System.IO.File]::ReadAllBytes('C:\Windows\Temp\game_plain.log'); $s=[System.Text.Encoding]::GetEncoding(936).GetString($b); ($s -split "`n" | Select-Object -Last 12) -join "`n"
