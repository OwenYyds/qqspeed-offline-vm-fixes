$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
$p='C:\Windows\Temp\archhook.cfg'; if(Test-Path $p){Get-Content $p}else{'NO_CFG'}
'--- env ARCHHOOK_CFG'; [Environment]::GetEnvironmentVariable('ARCHHOOK_CFG')
'--- proxy process'; Get-CimInstance Win32_Process -Filter "Name='tcpproxy.exe'" | Select ProcessId,ParentProcessId,CreationDate,ExecutablePath | Format-List
