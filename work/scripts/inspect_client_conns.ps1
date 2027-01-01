$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
$g=Get-Process GameApp -ErrorAction SilentlyContinue|Sort StartTime -Descending|Select -First 1
if($g){"GameApp pid=$($g.Id) start=$($g.StartTime)"; Get-NetTCPConnection -OwningProcess $g.Id -ErrorAction SilentlyContinue | ForEach-Object { "client {0}:{1}->{2}:{3} {4}" -f $_.LocalAddress,$_.LocalPort,$_.RemoteAddress,$_.RemotePort,$_.State }}
"--- connect to 27025 ---"
Get-NetTCPConnection -RemotePort 27025 -ErrorAction SilentlyContinue | ForEach-Object { $p=Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue; "{0}:{1}->27025 {2} pid={3} {4}" -f $_.LocalAddress,$_.LocalPort,$_.State,$_.OwningProcess,$p.ProcessName }
"--- netsh portproxy ---"; netsh interface portproxy show all
"--- proxy env/start evidence ---"; Get-CimInstance Win32_Process -Filter "Name='tcpproxy.exe'" | Select-Object ProcessId,ParentProcessId,CreationDate,ExecutablePath,CommandLine | Format-List
